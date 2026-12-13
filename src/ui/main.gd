extends Control
## Uygulama koku: temayi kurar, guvenli alani (centik) uygular, menu ve oyun ekrani arasinda gecis yapar.

var _data: RaconData
var _margin: MarginContainer
var _current: Control


func _ready() -> void:
	theme = RaconTheme.build()
	var bg := ColorRect.new()
	bg.color = RaconTheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_margin = MarginContainer.new()
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)
	_data = RaconData.load_default()
	var errors := _data.validate()
	if not errors.is_empty():
		var l := Label.new()
		l.text = "Veri hatası:\n" + "\n".join(errors)
		_margin.add_child(l)
		return
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	_show_menu()


## Centik ve sistem cubuklari icin kenar boslugu: ekran guvenli alani viewport koordinatlarina cevrilir.
func _apply_safe_area() -> void:
	var pad := 16
	var left := pad
	var top := pad
	var right := pad
	var bottom := pad
	if OS.has_feature("mobile"):
		var screen := DisplayServer.screen_get_size()
		var safe := DisplayServer.get_display_safe_area()
		var vp := get_viewport_rect().size
		if screen.x > 0 and screen.y > 0:
			var sx := vp.x / screen.x
			var sy := vp.y / screen.y
			left += int(safe.position.x * sx)
			top += int(safe.position.y * sy)
			right += int((screen.x - safe.end.x) * sx)
			bottom += int((screen.y - safe.end.y) * sy)
	_margin.add_theme_constant_override("margin_left", left)
	_margin.add_theme_constant_override("margin_top", top)
	_margin.add_theme_constant_override("margin_right", right)
	_margin.add_theme_constant_override("margin_bottom", bottom)


func _swap(screen: Control) -> void:
	if _current:
		_current.queue_free()
	_current = screen
	_margin.add_child(screen)


func _show_menu() -> void:
	var menu := RaconMenuScreen.new(_data)
	menu.start_requested.connect(_start_game)
	_swap(menu)


func _start_game(setup: Dictionary) -> void:
	var screen := RaconGameScreen.new(_data, setup)
	screen.menu_requested.connect(_show_menu)
	_swap(screen)
