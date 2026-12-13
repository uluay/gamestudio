class_name IntentSource
extends RefCounted
## Base class for anything that can control a hero: player input, bot AI,
## network peer, replay. The simulation never knows which one it is talking to.


## Returns the intent for [param hero_id] at simulation [param tick].
## Called exactly once per hero per tick. Override in subclasses.
func get_intent(_hero_id: int, _tick: int) -> Intent:
	return Intent.new()


## One of &"player", &"bot", &"network", &"replay", &"none".
func kind() -> StringName:
	return &"none"
