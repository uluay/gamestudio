class_name DashDetector
extends RefCounted
## Detects a dash: two pushes of the joystick in the same horizontal direction
## within a time window, with a return to neutral in between.
## Rules: design/gdd/touch-controls.md section 3.2 and 4.

var push_threshold: float = 0.8
var neutral: float = 0.2
var window: float = 0.25

var _pushed: bool = false
var _push_dir: int = 0
var _last_push_t: float = -10.0
var _last_dir: int = 0
var _neutral_since: bool = false


## Builds a detector from the "dash" dictionary in input.json.
static func from_config(cfg: Dictionary) -> DashDetector:
	var d := DashDetector.new()
	d.push_threshold = cfg.get("push_threshold", d.push_threshold)
	d.neutral = cfg.get("neutral", d.neutral)
	d.window = cfg.get("window", d.window)
	return d


## Feeds the joystick vector [param v] (length 0..1) at time [param t] seconds.
## Returns -1 or 1 on the update that completes a dash, otherwise 0.
func update(v: Vector2, t: float) -> int:
	var horizontal: bool = absf(v.x) >= push_threshold and absf(v.x) > absf(v.y)
	var result: int = 0
	if horizontal:
		var dir: int = 1 if v.x > 0.0 else -1
		if (not _pushed) or dir != _push_dir:
			_pushed = true
			_push_dir = dir
			if _neutral_since and dir == _last_dir and t - _last_push_t <= window:
				result = dir
				_last_dir = 0
			else:
				_last_dir = dir
			_last_push_t = t
			_neutral_since = false
	else:
		_pushed = false
		if v.length() <= neutral:
			_neutral_since = true
	return result
