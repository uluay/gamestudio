extends GutTest
## Right 22% of the screen belongs to the touch buttons (touch-controls.md 3.6).


func test_arena_right_wall_stays_in_left_78_percent() -> void:
	var left: float = 0.4
	var right: float = 7.4
	var margin: float = 0.3
	var w: float = CameraRules.visible_width_for_arena(left, right, margin)
	var cx: float = CameraRules.camera_x_for_arena(left, margin, w)
	var frac: float = CameraRules.screen_fraction(right, cx, w)
	assert_lt(frac, 0.78)
	assert_almost_eq(CameraRules.screen_fraction(right + margin, cx, w), 0.78, 0.0001)


func test_left_wall_near_left_edge() -> void:
	var w: float = CameraRules.visible_width_for_arena(0.4, 7.4, 0.3)
	var cx: float = CameraRules.camera_x_for_arena(0.4, 0.3, w)
	assert_almost_eq(CameraRules.screen_fraction(0.4 - 0.3, cx, w), 0.0, 0.0001)


func test_visible_width_example() -> void:
	# (7.4 - 0.4 + 2 * 0.3) / 0.78 = 9.7436
	assert_almost_eq(CameraRules.visible_width_for_arena(0.4, 7.4, 0.3), 9.7436, 0.001)
