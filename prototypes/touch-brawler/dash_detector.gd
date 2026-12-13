# PROTOTYPE - NOT FOR PRODUCTION
# Question: Does a double push of the floating joystick give a reliable dash without accidental triggers?
# Date: 2026-12-13
extends RefCounted

const PUSH_THRESHOLD := 0.8   # fraction of joystick radius
const NEUTRAL := 0.2          # at or below this = neutral
const WINDOW := 0.25          # seconds between push starts

var _pushed: bool = false
var _push_dir: int = 0
var _last_push_t: float = -10.0
var _last_dir: int = 0
var _neutral_since: bool = false

# v: joystick vector (length 0..1), t: seconds. Returns -1, 0, 1.
func update(v: Vector2, t: float) -> int:
	var horizontal: bool = absf(v.x) >= PUSH_THRESHOLD and absf(v.x) > absf(v.y)
	var result: int = 0
	if horizontal:
		var dir: int = 1 if v.x > 0.0 else -1
		if (not _pushed) or dir != _push_dir:
			_pushed = true
			_push_dir = dir
			if _neutral_since and dir == _last_dir and t - _last_push_t <= WINDOW:
				result = dir
				_last_dir = 0
			else:
				_last_dir = dir
			_last_push_t = t
			_neutral_since = false
	else:
		_pushed = false
		if v.length() <= NEUTRAL:
			_neutral_since = true
	return result
