class_name RaconGameScreen
extends Control
## Oyun ekrani: tahta, oyuncu paneli, karar dugmeleri, el, olay gunlugu.
## Dikey ekranda tahta ustte, yatay ekranda solda. Oyun durumunu yalnizca RaconGame API'si ile surer
## (advance/submit); kendi basina kural uygulamaz.

signal menu_requested

const BASE_DELAY := 0.55  # bot adimlari arasi saniye (hiz carpanina bolunur)
const SPEEDS: Array[float] = [1.0, 2.0, 4.0]

var game: RaconGame
var _split: BoxContainer
var _board_box: AspectRatioContainer
var _board: RaconBoardView
var _players_box: VBoxContainer
var _prompt: Label
var _options: GridContainer
var _hand: HFlowContainer
var _log: RichTextLabel
var _speed_button: Button
var _overlay: Control
var _speed_index: int = 0
var _wait: float = 0.0
var _shown_pending: Dictionary = {}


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
	_board.game = game
	_board.square_tapped.connect(_on_square_tapped)
	_board_box.add_child(_board)

	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_split.add_child(side)

	_players_box = VBoxContainer.new()
	_players_box.add_theme_constant_override("separation", 4)
	side.add_child(_players_box)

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

	resized.connect(_relayout)
	_relayout()
	_refresh()


func _relayout() -> void:
	var portrait := size.y >= size.x
	_split.vertical = portrait
	_board_box.size_flags_stretch_ratio = 1.25 if portrait else 1.1
	_options.columns = 2


func _process(delta: float) -> void:
	if game.is_over() or not game.pending.is_empty():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	# Gorunur bir olay cikana ya da karar gerekene kadar ilerle.
	for _i in 50:
		var events := game.advance()
		var visible := _apply_events(events)
		if not game.pending.is_empty() or game.is_over():
			break
		if visible:
			_wait = BASE_DELAY / SPEEDS[_speed_index]
			break
	_refresh()


func _apply_events(events: Array[Dictionary]) -> bool:
	var visible := false
	for e in events:
		match String(e["type"]):
			"roll":
				_board.last_dice = e["dice"]
			"attack_result":
				_board.last_dice = [e["attack_roll"], e["defense_roll"]]
			"game_over":
				_show_game_over()
		var text := RaconEventText.describe(game, e)
		if text == "":
			continue
		visible = true
		var color := RaconTheme.TEXT
		if e.has("player"):
			color = RaconBoardView.player_color(int(e["player"]))
		var hex := color.to_html(false)
		if e["type"] == "turn_start":
			_log.append_text("\n[color=#%s][b]%s[/b][/color]\n" % [hex, text])
		else:
			_log.append_text("[color=#%s]%s[/color]\n" % [hex, text])
			_board.center_text = text
	return visible


func _submit(option_id: String) -> void:
	var events := game.submit(option_id)
	_apply_events(events)
	_wait = BASE_DELAY / SPEEDS[_speed_index]
	_refresh()


func _refresh() -> void:
	_refresh_players()
	_refresh_action()
	_board.highlight = -1
	if not game.pending.is_empty() and game.pending["context"].has("street"):
		_board.highlight = int(game.pending["context"]["street"])
	_board.queue_redraw()


func _refresh_players() -> void:
	for c in _players_box.get_children():
		c.queue_free()
	for p in game.players:
		var row := HBoxContainer.new()
		var strip := ColorRect.new()
		strip.color = RaconBoardView.player_color(p.id) if not p.eliminated else Color("555555")
		strip.custom_minimum_size = Vector2(16, 0)
		row.add_child(strip)
		var label := Label.new()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var turn_mark := "» " if p.id == game.current and not game.is_over() else ""
		var kind := "bot" if p.is_bot else "sen"
		var status := "İFLAS" if p.eliminated else "%s · %d sokak · %d kart" % [
			RaconEventText.money(p.money), game.streets.streets_of(p.id).size(), p.hand.size()]
		label.text = "%s%s (%s)  %s" % [turn_mark, RaconEventText.player_name(game, p.id), kind, status]
		label.clip_text = true
		label.add_theme_font_size_override("font_size", 30)
		row.add_child(label)
		_players_box.add_child(row)


func _refresh_action() -> void:
	if game.pending == _shown_pending and not game.pending.is_empty():
		return
	_shown_pending = game.pending
	for c in _options.get_children():
		c.queue_free()
	for c in _hand.get_children():
		c.queue_free()
	if game.is_over():
		_prompt.text = "Oyun bitti."
		return
	if game.pending.is_empty():
		_prompt.text = "%s oynuyor..." % RaconEventText.player_name(game, game.current)
		_show_hand(_first_human())
		return
	var pid := int(game.pending["player"])
	_prompt.text = _prompt_text(game.pending)
	var first: Button = null
	for o: Dictionary in game.pending["options"]:
		var b := RaconTheme.big_button(String(o["label"]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_submit.bind(String(o["id"])))
		_options.add_child(b)
		if first == null:
			first = b
	if first:
		first.grab_focus.call_deferred()
	_show_hand(game.players[pid])


func _first_human() -> PlayerState:
	for p in game.players:
		if not p.is_bot and not p.eliminated:
			return p
	return null


func _show_hand(p: PlayerState) -> void:
	if p == null:
		return
	var title := Label.new()
	title.text = "%s'ın eli:" % RaconEventText.player_name(game, p.id) if not p.hand.is_empty() else "Elde kart yok."
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", RaconTheme.MUTED)
	_hand.add_child(title)
	for cid in p.hand:
		var card := _card_info(cid)
		var chip := PanelContainer.new()
		var box := StyleBoxFlat.new()
		box.bg_color = Color("8c2f39") if card["type"] == "loud" else Color("2f6f8c")
		box.set_corner_radius_all(10)
		box.content_margin_left = 12
		box.content_margin_right = 12
		box.content_margin_top = 6
		box.content_margin_bottom = 6
		chip.add_theme_stylebox_override("panel", box)
		var l := Label.new()
		l.text = "%s · %s" % [card["name"], "Gürültülü" if card["type"] == "loud" else "Kibar"]
		l.add_theme_font_size_override("font_size", 24)
		chip.add_child(l)
		chip.tooltip_text = String(card.get("text", ""))
		_hand.add_child(chip)


func _card_info(cid: String) -> Dictionary:
	for c: Dictionary in game.data.cards["kultur"]:
		if c["id"] == cid:
			return c
	return {"name": cid, "type": ""}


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
			return "%s: %s, %s'ın sokağı. Kira öde ya da saldır.\nKazanırsan fiyatın yarısını (%s) öder, sokağı alırsın; kaybedersen %s ceza." % [
				who, game.board.square_name(s), RaconEventText.player_name(game, int(ctx["owner"])),
				RaconEventText.money(game.streets.price(s) / 2), RaconEventText.money(game.streets.rent(s) * 2)]
		"defend":
			var s := int(ctx["street"])
			return "%s: %s, %s'a saldırıyor! Saldırı +%d, savunman +%d. Kart açacak mısın?" % [
				who, RaconEventText.player_name(game, int(ctx["attacker"])), game.board.square_name(s),
				int(ctx["attack_power"]), int(ctx["defense_base"])]
		"karakol":
			return "%s: Karakol. %s ceza öde ya da bir tur bekle." % [who, RaconEventText.money(int(ctx["fine"]))]
		"dolmus":
			return "%s: Dolmuş. %s ödeyip %s'a geçmek ister misin?" % [
				who, RaconEventText.money(int(ctx["fee"])), game.board.square_name(int(ctx["to"]))]
		"choose_street_tek_down":
			return "%s: tekinsizliği 1 azalacak sokağını seç." % who
		"choose_street_tek_up":
			return "%s: tekinsizliği 1 artacak sokağı seç." % who
		"choose_street_himaye":
			return "%s: himaye jetonunu koyacağın sokağı seç." % who
	return who


func _region_name(s: int) -> String:
	return String((game.data.board["regions"] as Dictionary)[game.board.region_of(s)]["name"])


func _on_square_tapped(i: int) -> void:
	var t := game.board.square_type(i)
	if t != "street":
		_board.center_text = game.board.square_name(i)
	else:
		var owner_id := game.streets.owner_of(i)
		var owner := "sahipsiz" if owner_id == RaconStreets.NO_OWNER else RaconEventText.player_name(game, owner_id)
		_board.center_text = "%s · %s\nTekinsizlik %d · fiyat %s · kira %s · %s" % [
			game.board.square_name(i), _region_name(i), game.streets.tekinsizlik(i),
			RaconEventText.money(game.streets.price(i)), RaconEventText.money(game.streets.rent(i)), owner]
	_board.queue_redraw()


func _cycle_speed() -> void:
	_speed_index = (_speed_index + 1) % SPEEDS.size()
	_update_speed_label()


func _update_speed_label() -> void:
	_speed_button.text = "Hız ×%d" % int(SPEEDS[_speed_index])


func _show_game_over() -> void:
	if _overlay:
		return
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
			var regs: Array[String] = game.streets.agha_regions(game.winner)
			var names: Array[String] = []
			for r in regs:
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
