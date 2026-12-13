class_name UiMetrics
extends RefCounted
## Converts density-independent pixels (dp) to viewport pixels.


## Viewport pixels per dp. On mobile it follows the real screen density;
## on desktop it assumes a 360 dp tall landscape screen (typical phone).
static func px_per_dp(viewport_size: Vector2) -> float:
	if OS.has_feature("mobile"):
		var window_h: float = maxf(1.0, float(DisplayServer.window_get_size().y))
		return float(DisplayServer.screen_get_dpi()) / 160.0 * (viewport_size.y / window_h)
	return viewport_size.y / 360.0
