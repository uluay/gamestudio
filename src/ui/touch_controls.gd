class_name TouchControls
extends Control
## On-screen floating joystick and action buttons (design/gdd/touch-controls.md).
## Collects raw touch state only; TouchIntentSource turns it into an Intent.

const LABELS := {"attack": "SALDIR", "jump": "ZIPLA", "grab": "YAKALA", "special": "ÖZEL"}
const BUTTONS: Array[String] = ["attack", "jump", "grab", "special"]

var _cfg: Dictionary = {}
var _layout: Dictionary = {}
var _ppd: float = 2.0
var _joy_id: int = -1
var _joy_origin: Vector2 = Vector2.ZERO
var _joy_pos: Vector2 = Vector2.ZERO
var _edges: Dictionary = {"attack": false, "jump": false, "grab": false, "special": false}
var _touch_button: Dictionary = {}


## Must be called once with the parsed input.json before use.
func setup(input_cfg: Dictionary) -> void:
	_cfg = input_cfg
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_relayout)
	_relayout()


## Joystick vector, length 0..1 (zero when no finger is on the stick).
func joystick_vector() -> Vector2:
	if _joy_id == -1:
		return Vector2.ZERO
	var radius: float = float(_cfg["joystick_radius_dp"]) * _ppd
	return ((_joy_pos - _joy_origin) / radius).limit_length(1.0)


## Returns true if [param button] was pressed since the last call, and clears it.
func take_edge(button: String) -> bool:
	var pressed: bool = _edges[button]
	_edges[button] = false
	return pressed


func _relayout() -> void:
	var vp: Vector2 = get_viewport_rect().size
	_ppd = UiMetrics.px_per_dp(vp)
	_layout = TouchLayout.compute(vp, _ppd, _cfg)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if _layout.is_empty():
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			var hit: String = _button_at(t.position)
			if hit != "":
				_edges[hit] = true
				_touch_button[t.index] = hit
			elif _joy_id == -1 and (_layout["joystick_zone"] as Rect2).has_point(t.position):
				_joy_id = t.index
				_joy_origin = t.position
				_joy_pos = t.position
		else:
			_touch_button.erase(t.index)
			if t.index == _joy_id:
				_joy_id = -1
		queue_redraw()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _joy_id:
			_joy_pos = d.position
			queue_redraw()


func _button_at(p: Vector2) -> String:
	for b in BUTTONS:
		var info: Dictionary = _layout[b]
		if p.distance_to(info["center"]) <= float(info["touch_radius"]):
			return b
	return ""


func _draw() -> void:
	if _layout.is_empty():
		return
	var font: Font = ThemeDB.fallback_font
	for b in BUTTONS:
		var info: Dictionary = _layout[b]
		var c: Vector2 = info["center"]
		var r: float = info["radius"]
		var down: bool = _touch_button.values().has(b)
		draw_circle(c, r, Color(1, 1, 1, 0.35 if down else 0.15))
		draw_arc(c, r, 0.0, TAU, 40, Color(1, 1, 1, 0.6), 2.0)
		var fs: int = int(r * 0.42)
		var size: Vector2 = font.get_string_size(LABELS[b], HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
		draw_string(font, c + Vector2(-size.x * 0.5, fs * 0.35), LABELS[b], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	if _joy_id != -1:
		var radius: float = float(_cfg["joystick_radius_dp"]) * _ppd
		draw_arc(_joy_origin, radius, 0.0, TAU, 40, Color(1, 1, 1, 0.5), 3.0)
		draw_circle(_joy_origin + (_joy_pos - _joy_origin).limit_length(radius), radius * 0.35, Color(1, 1, 1, 0.5))
