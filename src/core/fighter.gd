class_name Fighter
extends RefCounted
## Simulation state of one hero or enemy. Plain data, no engine nodes.

var id: int = 0
var kind: StringName = &""
var is_hero: bool = false
## For heroes: &"player", &"bot", ... (mirrors the IntentSource kind).
var controller_kind: StringName = &"player"
var def: Dictionary = {}

## Ground position: x = along the lane, y = depth (lane axis).
var pos: Vector2 = Vector2.ZERO
## Height above the ground and vertical velocity.
var z: float = 0.0
var vz: float = 0.0
var vel_x: float = 0.0
var hp: float = 0.0
var max_hp: float = 0.0
var facing: int = 1
var state: StringName = &"free"
var timer: float = 0.0
var stage: int = 0
var queued: bool = false
var hit_done: bool = false
var air_used: bool = false
var held: Fighter = null
var lock: Vector2 = Vector2.ZERO
var stun: float = 0.0
var cooldown: float = 0.5
var special_cd: float = 0.0
var dead: bool = false
var hit_hero: bool = false
var thrown_hits: Array = []


## True while off the ground.
func is_airborne() -> bool:
	return z > 0.0 or vz > 0.0
