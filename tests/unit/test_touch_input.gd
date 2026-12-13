extends GutTest
## Touch events -> TouchControls -> TouchIntentSource -> Intent (ADR-0001 input path).

const TICK_RATE := 60.0

var _cfg: Dictionary
var _controls: TouchControls
var _source: TouchIntentSource
var _layout: Dictionary
var _tick: int = 0


func before_each() -> void:
	_cfg = GameData.load_all()["input"]
	_controls = TouchControls.new()
	add_child_autofree(_controls)
	_controls.setup(_cfg)
	_source = TouchIntentSource.new(_controls, _cfg, TICK_RATE)
	var vp: Vector2 = _controls.get_viewport_rect().size
	_layout = TouchLayout.compute(vp, UiMetrics.px_per_dp(vp), _cfg)
	_tick = 0


func _touch(index: int, pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = pos
	ev.pressed = pressed
	_controls._input(ev)


func _drag(index: int, pos: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = pos
	_controls._input(ev)


func _next() -> Intent:
	_tick += 1
	return _source.get_intent(0, _tick)


func _stick_radius_px() -> float:
	var vp: Vector2 = _controls.get_viewport_rect().size
	return float(_cfg["joystick_radius_dp"]) * UiMetrics.px_per_dp(vp)


func test_pressing_a_button_gives_one_edge() -> void:
	_touch(5, _layout["attack"]["center"], true)
	assert_true(_next().attack)
	assert_false(_next().attack, "edge fires once")
	_touch(5, _layout["attack"]["center"], false)


func test_each_button_maps_to_its_intent_field() -> void:
	for pair in [["jump", "jump"], ["grab", "grab"], ["special", "special"]]:
		_touch(1, _layout[pair[0]]["center"], true)
		var it: Intent = _next()
		assert_true(it.get(pair[1]), pair[0])
		_touch(1, _layout[pair[0]]["center"], false)


func test_floating_joystick_moves_right() -> void:
	var origin := Vector2(200, 400)
	_touch(0, origin, true)
	_drag(0, origin + Vector2(_stick_radius_px(), 0.0))
	var it: Intent = _next()
	assert_gt(it.move.x, 0.9)
	assert_almost_eq(it.move.y, 0.0, 0.01)
	_touch(0, origin, false)
	assert_eq(_next().move, Vector2.ZERO)


func test_inside_deadzone_does_not_move() -> void:
	var origin := Vector2(200, 400)
	_touch(0, origin, true)
	_drag(0, origin + Vector2(_stick_radius_px() * 0.1, 0.0))
	assert_eq(_next().move, Vector2.ZERO)
	_touch(0, origin, false)


func test_touch_in_right_half_does_not_start_joystick() -> void:
	_touch(0, Vector2(900, 200), true)
	_drag(0, Vector2(900 + _stick_radius_px(), 200))
	assert_eq(_next().move, Vector2.ZERO)


func test_two_fingers_stick_and_button_work_together() -> void:
	var origin := Vector2(200, 400)
	_touch(0, origin, true)
	_drag(0, origin + Vector2(0.0, -_stick_radius_px()))
	_touch(1, _layout["attack"]["center"], true)
	var it: Intent = _next()
	assert_lt(it.move.y, -0.9)
	assert_true(it.attack)


func test_double_push_of_the_stick_gives_one_dash() -> void:
	var origin := Vector2(200, 400)
	var r: float = _stick_radius_px()
	var dashes: int = 0
	_touch(0, origin, true)
	# push out, back to neutral, push out again, all within ~0.2 s (12 ticks)
	var script: Array = [r, r, 0.0, 0.0, r, r]
	for x in script:
		_drag(0, origin + Vector2(x, 0.0))
		var it: Intent = _next()
		if it.dash != 0:
			dashes += 1
			assert_eq(it.dash, 1)
	assert_eq(dashes, 1)


func test_intent_object_is_reused_between_ticks() -> void:
	assert_same(_next(), _next())
