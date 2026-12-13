class_name RaconMenuScreen
extends Control
## Ana menu: oyuncu sayisi, her koltuk icin karakter ve insan/bot secimi.
## Basla'ya basilinca start_requested(setup) yayar; setup RaconGame.new ile uyumludur.

signal start_requested(setup: Dictionary)

var data: RaconData
var _count: int = 4
var _rows: VBoxContainer
var _count_buttons: Array[Button] = []
var _char_ids: Array[String] = []
var _seat_chars: Array[OptionButton] = []
var _seat_bots: Array[CheckButton] = []


func _init(game_data: RaconData) -> void:
	data = game_data
	for k: String in data.characters:
		_char_ids.append(k)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(900, 0)
	col.add_theme_constant_override("separation", 24)
	center.add_child(col)

	var title := Label.new()
	title.text = "RACON"
	title.add_theme_font_size_override("font_size", 120)
	title.add_theme_color_override("font_color", RaconTheme.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var sub := Label.new()
	sub.text = "Mahalle Senin mi?"
	sub.add_theme_font_size_override("font_size", 48)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	var goal := Label.new()
	goal.text = "Bir bölgenin üç sokağını da al, o bölgenin Ağası ol, oyunu kazan. " \
			+ "Rakip sokağına inersen kira öde ya da Kültür Şoku kartıyla saldır: zar konuşsun!"
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goal.add_theme_color_override("font_color", RaconTheme.MUTED)
	col.add_child(goal)

	var count_label := Label.new()
	count_label.text = "Oyuncu sayısı"
	col.add_child(count_label)
	var counts := HBoxContainer.new()
	col.add_child(counts)
	for n in range(int(data.rules["players_min"]), int(data.rules["players_max"]) + 1):
		var b := RaconTheme.big_button(str(n))
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_set_count.bind(n))
		counts.add_child(b)
		_count_buttons.append(b)

	_rows = VBoxContainer.new()
	col.add_child(_rows)

	var start := RaconTheme.big_button("BAŞLA")
	start.custom_minimum_size = Vector2(0, 120)
	start.add_theme_font_size_override("font_size", 48)
	start.add_theme_stylebox_override("normal", RaconTheme._box(RaconTheme.ACCENT, 14))
	start.pressed.connect(_on_start)
	col.add_child(start)
	_set_count(_count)
	start.grab_focus.call_deferred()


func _set_count(n: int) -> void:
	_count = n
	var first := int(data.rules["players_min"])
	for i in _count_buttons.size():
		_count_buttons[i].button_pressed = (i + first == n)
	_build_rows()


func _build_rows() -> void:
	var keep_chars: Array[int] = []
	var keep_bots: Array[bool] = []
	for i in _seat_chars.size():
		keep_chars.append(_seat_chars[i].selected)
		keep_bots.append(_seat_bots[i].button_pressed)
	for c in _rows.get_children():
		c.queue_free()
	_seat_chars.clear()
	_seat_bots.clear()
	for i in _count:
		var row := HBoxContainer.new()
		var icon := RaconPawnIcon.new()
		icon.color = RaconBoardView.player_color(i)
		row.add_child(icon)
		var opt := OptionButton.new()
		opt.custom_minimum_size = Vector2(0, 88)
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for k in _char_ids:
			opt.add_item(_char_label(k))
		opt.selected = keep_chars[i] if i < keep_chars.size() else i % _char_ids.size()
		icon.character_id = _char_ids[opt.selected]
		opt.item_selected.connect(func(idx: int) -> void: icon.character_id = _char_ids[idx])
		row.add_child(opt)
		var bot := CheckButton.new()
		bot.text = "Bot"
		bot.custom_minimum_size = Vector2(180, 88)
		bot.button_pressed = keep_bots[i] if i < keep_bots.size() else i > 0
		row.add_child(bot)
		_rows.add_child(row)
		_seat_chars.append(opt)
		_seat_bots.append(bot)


func _char_label(k: String) -> String:
	var c: Dictionary = data.characters[k]
	var ab: Dictionary = c["ability"]
	var desc := ""
	match String(ab["type"]):
		"card_bonus":
			desc = "%s kartlara +%d" % ["Gürültülü" if ab["card_type"] == "loud" else "Kibar", int(ab["value"])]
		"move_adjust":
			desc = "her %d turda hareket ±%d" % [int(ab.get("every", 1)), int(ab["value"])]
		"defense_bonus":
			desc = "savunmada +%d" % int(ab["value"])
		"reduce_opponent_card":
			desc = "rakip kartına -%d" % int(ab["value"])
	return "%s (%s)" % [c["name"], desc]


func _on_start() -> void:
	var chars: Array = []
	var bots: Array = []
	for i in _count:
		chars.append(_char_ids[_seat_chars[i].selected])
		bots.append(_seat_bots[i].button_pressed)
	start_requested.emit({"characters": chars, "bots": bots, "seed": int(Time.get_unix_time_from_system())})
