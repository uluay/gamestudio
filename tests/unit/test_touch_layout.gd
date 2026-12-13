extends GutTest


func _cfg() -> Dictionary:
	return GameData.load_all()["input"]


func _layout(w: float, h: float, ppd: float = 1.0) -> Dictionary:
	return TouchLayout.compute(Vector2(w, h), ppd, _cfg())


func test_cluster_fits_right_strip_on_modern_phones() -> void:
	for size in [Vector2(800, 360), Vector2(915, 412), Vector2(851, 393)]:
		var lay: Dictionary = _layout(size.x, size.y)
		assert_lt(lay["strip_fraction"], 0.22, "strip on %s" % size)


func test_buttons_do_not_overlap() -> void:
	var lay: Dictionary = _layout(800, 360)
	var names: Array = ["attack", "jump", "grab", "special"]
	for i in names.size():
		for j in range(i + 1, names.size()):
			var a: Dictionary = lay[names[i]]
			var b: Dictionary = lay[names[j]]
			var d: float = (a["center"] as Vector2).distance_to(b["center"])
			assert_gte(d, float(a["radius"]) + float(b["radius"]), "%s vs %s" % [names[i], names[j]])


func test_touch_targets_are_at_least_48dp() -> void:
	for ppd in [1.0, 2.0, 2.75]:
		var lay: Dictionary = _layout(800 * ppd, 360 * ppd, ppd)
		for b in ["attack", "jump", "grab", "special"]:
			assert_gte(float(lay[b]["touch_radius"]) * 2.0, 48.0 * ppd - 0.001, "%s at %s" % [b, ppd])


func test_buttons_respect_24dp_edge_margin() -> void:
	var lay: Dictionary = _layout(800, 360)
	for b in ["attack", "jump", "grab", "special"]:
		var c: Vector2 = lay[b]["center"]
		var r: float = lay[b]["radius"]
		assert_lte(c.x + r, 800.0 - 24.0 + 0.001, b)
		assert_lte(c.y + r, 360.0 - 24.0 + 0.001, b)
		assert_gte(c.x - r, 0.0, b)
		assert_gte(c.y - r, 0.0, b)


func test_attack_is_bottom_right_and_largest() -> void:
	var lay: Dictionary = _layout(800, 360)
	for b in ["jump", "grab", "special"]:
		assert_gt(float(lay["attack"]["radius"]), float(lay[b]["radius"]))
		assert_gt((lay["attack"]["center"] as Vector2).y, (lay[b]["center"] as Vector2).y - 0.001 - 100.0)


func test_larger_ui_scale_keeps_buttons_apart_and_on_screen() -> void:
	var cfg: Dictionary = _cfg()
	cfg["ui_scale"] = 1.4
	var lay: Dictionary = TouchLayout.compute(Vector2(800, 360), 1.0, cfg)
	var names: Array = ["attack", "jump", "grab", "special"]
	for i in names.size():
		var c: Vector2 = lay[names[i]]["center"]
		assert_gte(c.x - float(lay[names[i]]["radius"]), 0.0)
		for j in range(i + 1, names.size()):
			var d: float = c.distance_to(lay[names[j]]["center"])
			assert_gte(d, float(lay[names[i]]["radius"]) + float(lay[names[j]]["radius"]))
	assert_gt(lay["strip_fraction"], 0.22, "bigger buttons widen the strip, camera must account for it")


func test_joystick_zone_is_left_half() -> void:
	var zone: Rect2 = _layout(800, 360)["joystick_zone"]
	assert_eq(zone.position.x, 0.0)
	assert_almost_eq(zone.size.x, 400.0, 0.01)
