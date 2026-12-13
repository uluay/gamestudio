class_name CameraRules
extends RefCounted
## Pure camera/layout math for the right-hand touch-button strip rule:
## the playfield (walls, pillars, bell, boss) fits in the left 78% of the view.
## See design/gdd/touch-controls.md section 3.6.

const STRIP_FRACTION: float = 0.22
const PLAYFIELD_FRACTION: float = 1.0 - STRIP_FRACTION


## World width the camera must show so that an arena [param left]..[param right]
## plus [param margin] on both sides occupies [param playfield_fraction] of the view.
static func visible_width_for_arena(left: float, right: float, margin: float,
		playfield_fraction: float = PLAYFIELD_FRACTION) -> float:
	return (right - left + 2.0 * margin) / playfield_fraction


## Camera centre x for a locked arena: the arena's left wall (minus margin)
## sits on the left edge of the view.
static func camera_x_for_arena(left: float, margin: float, visible_width: float) -> float:
	return left - margin + visible_width * 0.5


## Where [param world_x] lands on screen, 0 = left edge, 1 = right edge.
static func screen_fraction(world_x: float, camera_x: float, visible_width: float) -> float:
	return (world_x - (camera_x - visible_width * 0.5)) / visible_width
