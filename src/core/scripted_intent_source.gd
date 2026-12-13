class_name ScriptedIntentSource
extends IntentSource
## Plays back pre-recorded intents. Used by tests and replays.

var _frames: Dictionary = {}
var _kind: StringName = &"replay"


func _init(kind_name: StringName = &"replay") -> void:
	_kind = kind_name


## Registers [param intent] to be returned at [param tick].
func set_frame(tick: int, intent: Intent) -> void:
	_frames[tick] = intent


func get_intent(_hero_id: int, tick: int) -> Intent:
	var found: Variant = _frames.get(tick)
	return found if found != null else Intent.new()


func kind() -> StringName:
	return _kind
