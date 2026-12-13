class_name RaconGameScreen
extends Control
## Oyun ekrani: tahta, oyuncu paneli, karar dugmeleri, el, olay gunlugu.
## Dikey ekranda tahta ustte, yatay ekranda solda. Oyun durumunu yalnizca RaconGame API'si ile surer
## (advance/submit); kendi basina kural uygulamaz. Tahta animasyonu bitmeden oyun ilerletilmez.

signal menu_requested

const SPEEDS: Array[float] = [1.0, 2.0, 4.0]
const BOT_BOOST := 1.6  # bot turlari insan turundan bu kadar hizli akar
## Olay sonrasi bekleme (saniye, x1 hizda). Listede olmayan olaylar beklemesiz akar.
const PAUSES := {
	"buy": 0.45, "rent": 0.4, "capture": 0.5, "attack_penalty": 0.4, "dedikodu": 1.3, "otogar": 0.3,
	"to_karakol": 0.4, "bankrupt": 1.0, "forced_sale": 0.4, "tek_change": 0.4, "himaye": 0.5, "skip_turn": 0.5,
}

var game: RaconGame
var _split: BoxContainer
var _board_box: AspectRatioContainer
var _board: RaconBoardView
var _rows: Array[RaconPlayerRow] = []
var _prompt: Label
var _options: GridContainer
var _hand: HFlowContainer
var _log: RichTextLabel
var _speed_button: Button
var _overlay: Control
var _speed_index: int = 0
var _wait: float = 0.0
var _shown_pending: Dictionary = {}
var _hand_key: String = "-"
var _last_attack_card: String = ""
var _taken: Dictionary = {}      # sokak -> {"by", "from", "round"}: son saldiriyla el degistirme
var _digest: Dictionary = {}     # insan oyuncu id -> Array[Dictionary] (son turundan beri onu etkileyenler)
var _snap: Dictionary = {}       # insan oyuncu id -> {money, streets, cards} (son ozet anindaki durum)
var _card_popup: Control         # acik kart bilgi penceresi
var _summary: Control            # acik ozet penceresi


func _init(game_data: RaconData, setup: Dictionary) -> void:
	game = RaconGame.new(game_data, setup)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_split = BoxContainer.new()
	_split.set_anchors_preset(Control.PRESET_FULL_RECT)
	_split.add_theme_constant_override("separation", 12)
	add_child(_split)

	_board_box = AspectRatioContainer.new()
	_board_box.ratio = 1.0
	_board_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_split.add_child(_board_box)
	_board = RaconBoardView.new()
	_board.setup(game)
	_board.square_tapped.connect(_on_square_tapped)
	_board.center_text = "İpucu: karelere ve kartlarına dokun, ne işe yaradıklarını gör."
	_board_box.add_child(_board)

	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_split.add_child(side)

	var players_box := VBoxContainer.new()
	players_box.add_theme_constant_override("separation", 4)
	side.add_child(players_box)
	for p in game.players:
		var row := RaconPlayerRow.new()
		row.game = game
		row.pid = p.id
		players_box.add_child(row)
		_rows.append(row)

	var action := PanelContainer.new()
	side.add_child(action)
	var action_col := VBoxContainer.new()
	action.add_child(action_col)
	_prompt = Label.new()
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action_col.add_child(_prompt)
	_options = GridContainer.new()
	_options.columns = 2
	_options.add_theme_constant_override("h_separation", 12)
	_options.add_theme_constant_override("v_separation", 12)
	action_col.add_child(_options)
	_hand = HFlowContainer.new()
	action_col.add_child(_hand)

	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.custom_minimum_size = Vector2(0, 120)
	side.add_child(_log)

	var bar := HBoxContainer.new()
	side.add_child(bar)
	_speed_button = RaconTheme.big_button("")
	_speed_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_speed_button.pressed.connect(_cycle_speed)
	bar.add_child(_speed_button)
	var menu := RaconTheme.big_button("Menü")
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.pressed.connect(func() -> void: menu_requested.emit())
	bar.add_child(menu)
	_update_speed_label()

	for p in game.players:
		if not p.is_bot:
			_digest[p.id] = []
			_snap[p.id] = _snapshot(p)
	resized.connect(_relayout)
	_relayout()
	_refresh()


func _relayout() -> void:
	var portrait := size.y >= size.x
	_split.vertical = portrait
	_board_box.size_flags_stretch_ratio = 1.25 if portrait else 1.1


## Gecerli hiz: secilen carpan, bot turunda ek hizlanma.
func _speed() -> float:
	var bot_turn := game.players[game.current].is_bot and game.pending.is_empty()
	return SPEEDS[_speed_index] * (BOT_BOOST if bot_turn else 1.0)


func _process(delta: float) -> void:
	_board.speed = _speed()
	if _board.is_busy():
		return
	if _wait > 0.0:
		_wait -= delta
		return
	if game.is_over():
		_show_game_over()
		return
	if _summary or _card_popup:
		return
	if not game.pending.is_empty():
		var h := int(game.pending["player"])
		if game.pending["kind"] == "roll" and _digest.has(h) and not (_digest[h] as Array).is_empty():
			_show_summary(h)
			return
		if _shown_pending != game.pending:
			_refresh()
		return
	# Gosterilecek bir sey cikana ya da karar gerekene kadar ilerle.
	for _i in 50:
		var pause := _apply_events(game.advance())
		if pause > 0.0 or _board.is_busy() or not game.pending.is_empty() or game.is_over():
			_wait = pause / _speed()
			break
	_refresh()


## Olaylari tahtaya ve gunluge isler; beklenecek sureyi (x1) dondurur.
func _apply_events(events: Array[Dictionary]) -> float:
	var pause := 0.0
	for e in events:
		var type := String(e["type"])
		pause = maxf(pause, float(PAUSES.get(type, 0.0)))
		var pid := int(e.get("player", -1))
		match type:
			"roll":
				_board.last_dice = e["dice"]
			"move":
				_board.queue_walk(pid, int(e["from"]), int(e["steps"]))
			"dolmus":
				_board.queue_jump(pid, int(e["to"]))
			"to_karakol":
				_board.queue_jump(pid, game.board.first_of_type("karakol"))
			"buy":
				_taken.erase(int(e["street"]))
				_board.flash(int(e["street"]), RaconBoardView.player_color(pid))
				if not game.players[pid].is_bot:
					_board.toast("%s artık SENİN!" % game.board.square_name(int(e["street"])), RaconBoardView.player_color(pid))
			"rent":
				_board.flash(int(e["street"]), Color("ef233c"))
				if _involves_human([pid, int(e["owner"])]):
					var note := RaconEventText.rent_note(game, _taken, int(e["street"]), pid)
					_board.toast("%s, %s sokağı için %s'a %s kira ödedi%s" % [RaconEventText.player_name(game, pid),
						game.board.square_name(int(e["street"])), RaconEventText.player_name(game, int(e["owner"])),
						RaconEventText.money(int(e["amount"])), "" if note == "" else "\n" + note], Color("ef233c"))
			"attack":
				_last_attack_card = String(e["card"])
			"attack_result":
				var d := e.duplicate()
				d["attack_card"] = _last_attack_card
				_board.show_duel(d)
			"capture":
				_taken[int(e["street"])] = {"by": pid, "from": int(e["from"]), "round": game.round_number}
				_board.flash(int(e["street"]), RaconBoardView.player_color(pid))
			"bankrupt":
				_board.sync_positions()
			"game_over":
				_board.center_text = RaconEventText.describe(game, e)
		for h: int in _digest:
			var line := RaconEventText.personal(game, e, h)
			if line.is_empty():
				continue
			if type == "rent" and pid == h:
				var rn := RaconEventText.rent_note(game, _taken, int(e["street"]), h)
				if rn != "":
					line["text"] = String(line["text"]) + " " + rn
			(_digest[h] as Array).append(line)
			# baskasinin yaptigi ve senden bir sey goturen olay: hemen goster
			if line["kind"] == RaconEventText.LOSS and pid != h and type in ["attack_result", "card_stolen"]:
				_board.toast(String(line["text"]), Color("ef233c"))
				pause = maxf(pause, 0.6)
			elif type in ["card_discarded", "forced_sale"] and pid == h:
				_board.toast(String(line["text"]), Color("ef233c"))
		var text := RaconEventText.describe(game, e)
		if text == "":
			continue
		var hex := (RaconBoardView.player_color(pid) if pid >= 0 else RaconTheme.TEXT).to_html(false)
		if type == "turn_start":
			_log.append_text("\n[color=#%s][b]%s[/b][/color]\n" % [hex, text])
		else:
			_log.append_text("[color=#%s]%s[/color]\n" % [hex, text])
			if type not in ["roll", "attack", "attack_result"]:
				_board.center_text = text
	return pause


func _involves_human(pids: Array) -> bool:
	for pid: int in pids:
		if pid >= 0 and not game.players[pid].is_bot:
			return true
	return false


func _submit(option_id: String) -> void:
	_board.skip_effects()
	var pause := _apply_events(game.submit(option_id))
	_wait = pause / _speed()
	_refresh()


func _refresh() -> void:
	for row in _rows:
		row.queue_redraw()
	_refresh_action()
	_board.highlight = -1
	if not game.pending.is_empty() and (game.pending["context"] as Dictionary).has("street"):
		_board.highlight = int(game.pending["context"]["street"])
	_board.queue_redraw()


func _refresh_action() -> void:
	var viewer := _first_human()
	if not game.pending.is_empty() and not game.players[int(game.pending["player"])].is_bot:
		viewer = game.players[int(game.pending["player"])]
	_refresh_hand(viewer)
	if game.pending == _shown_pending and not game.pending.is_empty():
		return
	_shown_pending = game.pending
	for c in _options.get_children():
		c.queue_free()
	if game.is_over():
		_prompt.text = "Oyun bitti."
		return
	if game.pending.is_empty():
		_prompt.text = "%s oynuyor..." % RaconEventText.player_name(game, game.current)
		return
	_prompt.text = _prompt_text(game.pending)
	var first: Button = null
	for o: Dictionary in game.pending["options"]:
		var b := RaconTheme.big_button(String(o["label"]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_submit.bind(String(o["id"])))
		_options.add_child(b)
		if first == null:
			first = b
	_options.columns = 1 if (game.pending["options"] as Array).size() > 2 else 2
	if first:
		first.grab_focus.call_deferred()


func _first_human() -> PlayerState:
	for p in game.players:
		if not p.is_bot and not p.eliminated:
			return p
	return null


func _refresh_hand(p: PlayerState) -> void:
	var key := "-" if p == null else "%d:%s" % [p.id, ",".join(p.hand)]
	if key == _hand_key:
		return
	_hand_key = key
	for c in _hand.get_children():
		c.queue_free()
	if p == null:
		return
	var title := Label.new()
	title.text = "%s'ın kartları (bilgi için dokun):" % RaconEventText.player_name(game, p.id) if not p.hand.is_empty() else "Elde kart yok."
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", RaconTheme.MUTED)
	_hand.add_child(title)
	for cid in p.hand:
		var loud := game.card_type(cid) == "loud"
		var chip := Button.new()
		chip.text = "%s · %s" % [game.card_name(cid), "Gürültülü" if loud else "Kibar"]
		chip.add_theme_font_size_override("font_size", 24)
		chip.custom_minimum_size = Vector2(0, 56)
		var base := Color("8c2f39") if loud else Color("2f6f8c")
		for state in ["normal", "hover", "pressed", "focus"]:
			var box := StyleBoxFlat.new()
			box.bg_color = base.lightened(0.15) if state in ["hover", "pressed"] else base
			box.set_corner_radius_all(10)
			box.content_margin_left = 14
			box.content_margin_right = 14
			box.content_margin_top = 6
			box.content_margin_bottom = 6
			if state == "focus":
				box.draw_center = false
				box.border_color = Color.WHITE
				box.set_border_width_all(2)
			chip.add_theme_stylebox_override(state, box)
		chip.pressed.connect(_show_card_info.bind(p.id, cid))
		_hand.add_child(chip)


func _prompt_text(pending: Dictionary) -> String:
	var who := RaconEventText.player_name(game, int(pending["player"]))
	var ctx: Dictionary = pending["context"]
	match String(pending["kind"]):
		"roll":
			return "%s, sıra sende: zarı at." % who
		"move_adjust":
			return "%s, yetenek: zar toplamı %d. Hareketi ayarlamak ister misin?" % [who, int(ctx["total"])]
		"buy":
			var s := int(ctx["street"])
			return "%s: %s (%s, tekinsizlik %d)\nFiyat %s · kira %s. Satın alınsın mı?" % [
				who, game.board.square_name(s), _region_name(s), game.streets.tekinsizlik(s),
				RaconEventText.money(int(ctx["price"])), RaconEventText.money(game.streets.rent(s))]
		"rent_or_attack":
			var s := int(ctx["street"])
			return "%s: %s, %s'ın sokağı. Kira öde ya da kart açıp saldır.\nKazanırsan %s öder, sokağı alırsın; kaybedersen %s ceza." % [
				who, game.board.square_name(s), RaconEventText.player_name(game, int(ctx["owner"])),
				RaconEventText.money(game.streets.price(s) / 2), RaconEventText.money(game.streets.rent(s) * 2)] + _former_note(s, int(pending["player"]))
		"defend":
			var s := int(ctx["street"])
			return "%s: %s, «%s» kartıyla %s'na saldırıyor! Saldırı +%d, savunman +%d. Kart açacak mısın?" % [
				who, RaconEventText.player_name(game, int(ctx["attacker"])), game.card_name(_last_attack_card),
				game.board.square_name(s), int(ctx["attack_power"]), int(ctx["defense_base"])]
		"karakol":
			return "%s: Karakol. %s ceza öde ya da bir tur bekle." % [who, RaconEventText.money(int(ctx["fine"]))]
		"dolmus":
			return "%s: Dolmuş. %s ödeyip %s'na geçmek ister misin?" % [
				who, RaconEventText.money(int(ctx["fee"])), game.board.square_name(int(ctx["to"]))]
		"choose_street_tek_down":
			return "%s: tekinsizliği 1 azalacak sokağını seç." % who
		"choose_street_tek_up":
			return "%s: tekinsizliği 1 artacak sokağı seç." % who
		"choose_street_himaye":
			return "%s: himaye jetonunu koyacağın sokağı seç." % who
	return who


## Insan oyuncu kira/saldiri secerken: sokak eskiden onunsa kimin ne zaman aldigini soyler.
func _former_note(s: int, payer: int) -> String:
	var note := RaconEventText.rent_note(game, _taken, s, payer)
	return "" if note == "" else "\n" + note


func _region_name(s: int) -> String:
	return String((game.data.board["regions"] as Dictionary)[game.board.region_of(s)]["name"])


func _on_square_tapped(i: int) -> void:
	_show_square_info(i)


func _cycle_speed() -> void:
	_speed_index = (_speed_index + 1) % SPEEDS.size()
	_update_speed_label()


func _update_speed_label() -> void:
	_speed_button.text = "Hız ×%d" % int(SPEEDS[_speed_index])


func _show_game_over() -> void:
	if _overlay:
		return
	_refresh()
	_overlay = ColorRect.new()
	(_overlay as ColorRect).color = Color(0, 0, 0, 0.6)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(700, 0)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 24)
	panel.add_child(col)
	var title := Label.new()
	title.text = "%s KAZANDI!" % RaconEventText.player_name(game, game.winner).to_upper()
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", RaconBoardView.player_color(game.winner))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var reason := Label.new()
	reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	match game.win_reason:
		"agha":
			var names: Array[String] = []
			for r in game.streets.agha_regions(game.winner):
				names.append(String((game.data.board["regions"] as Dictionary)[r]["name"]))
			reason.text = "%s Ağası oldu. (%d tur)" % [", ".join(names), game.round_number]
		"last":
			reason.text = "Mahallede ayakta kalan son kişi. (%d tur)" % game.round_number
		_:
			reason.text = "En zengin oyuncu. (%d tur)" % game.round_number
	col.add_child(reason)
	var again := RaconTheme.big_button("Yeni oyun")
	again.pressed.connect(func() -> void: menu_requested.emit())
	col.add_child(again)
	again.grab_focus.call_deferred()


# --------------------------------------------------------------------- tur ozeti

func _snapshot(p: PlayerState) -> Dictionary:
	return {"money": p.money, "streets": game.streets.streets_of(p.id).size(), "cards": p.hand.size()}


func _signed(v: int, suffix: String = "") -> String:
	if v == 0:
		return "değişmedi"
	return ("+%d%s" % [v, suffix]) if v > 0 else ("−%d%s" % [-v, suffix])


## h oyuncusunun son turundan beri olanlari tek pencerede gosterir; Tamam'a basinca oyun devam eder.
func _show_summary(h: int) -> void:
	var p := game.players[h]
	var before: Dictionary = _snap[h]
	var now := _snapshot(p)
	var lines: Array = _digest[h]
	_summary = ColorRect.new()
	(_summary as ColorRect).color = Color(0, 0, 0, 0.55)
	_summary.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_summary)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	_summary.add_child(margin)
	var center := CenterContainer.new()
	margin.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(minf(size.x - 80, 980), 0)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	panel.add_child(col)

	var head := HBoxContainer.new()
	col.add_child(head)
	var icon := RaconPawnIcon.new()
	icon.character_id = p.character_id
	icon.color = RaconBoardView.player_color(h)
	icon.custom_minimum_size = Vector2(96, 96)
	head.add_child(icon)
	var title := Label.new()
	title.text = "%s, son turundan beri olanlar" % RaconEventText.player_name(game, h)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", RaconBoardView.player_color(h).lerp(Color.WHITE, 0.3))
	head.add_child(title)

	var totals := Label.new()
	totals.text = "Para: %s → %s (%s)\nSokak: %d (%s)   ·   Kart: %d (%s)" % [
		RaconEventText.money(int(before["money"])), RaconEventText.money(now["money"]),
		_signed(int(now["money"]) - int(before["money"]), " TL"),
		now["streets"], _signed(int(now["streets"]) - int(before["streets"])),
		now["cards"], _signed(int(now["cards"]) - int(before["cards"]))]
	totals.add_theme_font_size_override("font_size", 32)
	col.add_child(totals)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, minf(size.y * 0.5, 120 + lines.size() * 70))
	col.add_child(scroll)
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_font_size_override("normal_font_size", 30)
	var colors := {RaconEventText.GAIN: "7bd88f", RaconEventText.LOSS: "ff7b7b", RaconEventText.INFO: "edf2f4"}
	var marks := {RaconEventText.GAIN: "[+]", RaconEventText.LOSS: "[−]", RaconEventText.INFO: "[i]"}
	for line: Dictionary in lines:
		text.append_text("[color=#%s][b]%s[/b] %s[/color]\n" % [colors[line["kind"]], marks[line["kind"]], line["text"]])
	scroll.add_child(text)

	var ok := RaconTheme.big_button("Tamam")
	ok.pressed.connect(_close_summary.bind(h))
	col.add_child(ok)
	ok.grab_focus.call_deferred()


## Elindeki karta dokununca: adi, turu, aciklamasi ve hangi sokakta kac guc verdigi.
func _show_card_info(pid: int, cid: String) -> void:
	var street := -1
	if not game.pending.is_empty() and int(game.pending["player"]) == pid \
			and (game.pending["context"] as Dictionary).has("street"):
		street = int(game.pending["context"]["street"])
	var info := RaconEventText.card_info(game, game.players[pid], cid, street)
	var col := Color("e85d75") if game.card_type(cid) == "loud" else Color("4ea8de")
	_open_info_popup("«%s»" % String(info["name"]), "Kültür Şoku · %s" % String(info["type_name"]), col,
		String(info["text"]), info["lines"])


## Tahtadaki bir kareye dokununca: ne ise yaradigi (sokaksa fiyat, kira, sahip, savunma).
func _show_square_info(i: int) -> void:
	var info := RaconEventText.square_info(game, i)
	var col := RaconTheme.MUTED
	if game.board.square_type(i) == "street":
		var o := game.streets.owner_of(i)
		col = RaconTheme.TEXT if o == RaconStreets.NO_OWNER else RaconBoardView.player_color(o)
	_open_info_popup(String(info["name"]), String(info["kind"]), col, "", info["lines"])


## Ortak bilgi penceresi; acikken oyun bekler, disina ya da "Kapat"a dokununca kapanir.
func _open_info_popup(title: String, subtitle: String, accent: Color, flavour: String, lines: Array) -> void:
	_close_card_info()
	_card_popup = ColorRect.new()
	(_card_popup as ColorRect).color = Color(0, 0, 0, 0.55)
	_card_popup.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card_popup.gui_input.connect(func(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed) \
				or (ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed):
			_close_card_info())
	add_child(_card_popup)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_popup.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(minf(size.x - 80, 760), 0)
	var box := StyleBoxFlat.new()
	box.bg_color = RaconTheme.PANEL
	box.border_color = accent
	box.set_border_width_all(4)
	box.set_corner_radius_all(18)
	box.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", box)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	panel.add_child(col)
	var name_l := Label.new()
	name_l.text = title
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_l.add_theme_font_size_override("font_size", 44)
	col.add_child(name_l)
	var type_l := Label.new()
	type_l.text = subtitle
	type_l.add_theme_font_size_override("font_size", 28)
	type_l.add_theme_color_override("font_color", accent)
	col.add_child(type_l)
	if flavour != "":
		var flav := Label.new()
		flav.text = flavour
		flav.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		flav.add_theme_font_size_override("font_size", 30)
		flav.add_theme_color_override("font_color", RaconTheme.MUTED)
		col.add_child(flav)
	col.add_child(HSeparator.new())
	for line: String in lines:
		var l := Label.new()
		l.text = line
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 28)
		col.add_child(l)
	var ok := RaconTheme.big_button("Kapat")
	ok.pressed.connect(_close_card_info)
	col.add_child(ok)
	ok.grab_focus.call_deferred()


func _close_card_info() -> void:
	if _card_popup:
		_card_popup.queue_free()
		_card_popup = null


func _close_summary(h: int) -> void:
	_digest[h] = []
	_snap[h] = _snapshot(game.players[h])
	if _summary:
		_summary.queue_free()
		_summary = null
	_refresh()
