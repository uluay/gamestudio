extends GutTest
## Examples are taken from design/gdd/touch-controls.md section 4.


func _seq(frames: Array) -> int:
	var d := DashDetector.new()
	var out: int = 0
	for fr in frames:
		var r: int = d.update(fr[1], fr[0])
		if r != 0:
			out = r
	return out


func test_push_neutral_push_within_window_dashes() -> void:
	assert_eq(_seq([[0.0, Vector2(1, 0)], [0.10, Vector2.ZERO], [0.22, Vector2(1, 0)]]), 1)


func test_second_push_after_window_does_not_dash() -> void:
	assert_eq(_seq([[0.0, Vector2(1, 0)], [0.10, Vector2.ZERO], [0.40, Vector2(1, 0)]]), 0)


func test_left_dash() -> void:
	assert_eq(_seq([[0.0, Vector2(-1, 0)], [0.10, Vector2.ZERO], [0.20, Vector2(-1, 0)]]), -1)


func test_opposite_directions_do_not_dash() -> void:
	assert_eq(_seq([[0.0, Vector2(1, 0)], [0.10, Vector2.ZERO], [0.20, Vector2(-1, 0)]]), 0)


func test_no_return_to_neutral_does_not_dash() -> void:
	assert_eq(_seq([[0.0, Vector2(1, 0)], [0.10, Vector2(0.5, 0)], [0.20, Vector2(1, 0)]]), 0)


func test_below_threshold_does_not_dash() -> void:
	assert_eq(_seq([[0.0, Vector2(0.7, 0)], [0.10, Vector2.ZERO], [0.20, Vector2(0.7, 0)]]), 0)


func test_vertical_push_does_not_dash() -> void:
	assert_eq(_seq([[0.0, Vector2(0, 1)], [0.10, Vector2.ZERO], [0.20, Vector2(0, 1)]]), 0)


func test_holding_joystick_never_dashes() -> void:
	var frames: Array = []
	for i in 60:
		frames.append([i / 60.0, Vector2(1, 0)])
	assert_eq(_seq(frames), 0)


func test_third_push_does_not_retrigger() -> void:
	var d := DashDetector.new()
	d.update(Vector2(1, 0), 0.0)
	d.update(Vector2.ZERO, 0.10)
	assert_eq(d.update(Vector2(1, 0), 0.20), 1)
	d.update(Vector2.ZERO, 0.30)
	assert_eq(d.update(Vector2(1, 0), 0.40), 0)


func test_from_config_reads_window() -> void:
	var d := DashDetector.from_config({"push_threshold": 0.8, "neutral": 0.2, "window": 0.1})
	d.update(Vector2(1, 0), 0.0)
	d.update(Vector2.ZERO, 0.05)
	assert_eq(d.update(Vector2(1, 0), 0.20), 0, "0.2s is outside a 0.1s window")
