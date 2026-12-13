class_name TouchLayout
extends RefCounted
## Pure layout math for the touch controls (design/gdd/touch-controls.md 3.1, 3.6).
## The attack button sits in the bottom-right corner; jump, grab and special
## are arranged around it so the whole cluster stays inside the right strip.

const _GAP_DP := 6.0
## Satellite buttons: [name, angle in degrees (0 = right, 90 = up), diameter key].
const _SATELLITES := [
	["jump", 180.0, "jump_dp"],
	["grab", 125.0, "grab_dp"],
	["special", 70.0, "special_dp"],
]


## Computes button placement for a viewport of [param viewport] pixels.
## Returns {"attack"|"jump"|"grab"|"special": {center, radius, touch_radius},
## "joystick_zone": Rect2, "strip_fraction": float}.
## [param cfg] is the parsed input.json. Example:
## [code]TouchLayout.compute(Vector2(1280, 720), 2.0, cfg)[/code]
static func compute(viewport: Vector2, px_per_dp: float, cfg: Dictionary) -> Dictionary:
	var lay: Dictionary = cfg["layout"]
	var s: float = px_per_dp * float(cfg.get("ui_scale", 1.0))
	var margin: float = float(lay["edge_margin_dp"]) * px_per_dp
	var gap: float = _GAP_DP * s
	var attack_r: float = float(lay["attack_dp"]) * 0.5 * s
	var rel: Dictionary = {"attack": Vector2.ZERO}
	var radii: Dictionary = {"attack": attack_r}
	for sat in _SATELLITES:
		var r: float = float(lay[sat[2]]) * 0.5 * s
		var dist: float = attack_r + r + gap
		var a: float = deg_to_rad(sat[1])
		rel[sat[0]] = Vector2(cos(a), -sin(a)) * dist
		radii[sat[0]] = r
	var min_x: float = INF
	var max_x: float = -INF
	var max_y: float = -INF
	for key in rel:
		min_x = minf(min_x, rel[key].x - radii[key])
		max_x = maxf(max_x, rel[key].x + radii[key])
		max_y = maxf(max_y, rel[key].y + radii[key])
	var anchor := Vector2(viewport.x - margin - max_x, viewport.y - margin - max_y)
	var min_touch_r: float = float(lay["min_touch_dp"]) * 0.5 * px_per_dp
	var out: Dictionary = {}
	for key in rel:
		var r2: float = radii[key]
		out[key] = {
			"center": anchor + rel[key],
			"radius": r2,
			"touch_radius": maxf(r2 * float(lay["touch_area_scale"]), min_touch_r),
		}
	out["joystick_zone"] = Rect2(0.0, viewport.y * 0.2, viewport.x * 0.5, viewport.y * 0.8)
	out["strip_fraction"] = (viewport.x - (anchor.x + min_x)) / viewport.x
	return out
