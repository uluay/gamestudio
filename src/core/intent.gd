class_name Intent
extends RefCounted
## One hero's requests for a single simulation tick (see ADR-0001).
##
## Pure data. Event-type fields (dash, attack, jump, grab, special, super_attack)
## are only set on the tick they trigger; held-button state lives in the source.

## Movement request, length <= 1 (deadzone and curve already applied by the source).
var move: Vector2 = Vector2.ZERO
## -1, 0 or 1. Set only on the tick a dash is triggered.
var dash: int = 0
var attack: bool = false
var jump: bool = false
## Grab / pick up / throw (context sensitive).
var grab: bool = false
var special: bool = false
## Super attack. Ignored for bot-controlled heroes.
var super_attack: bool = false


## Returns true when this intent requests nothing.
func is_idle() -> bool:
	return move == Vector2.ZERO and dash == 0 and not attack and not jump \
		and not grab and not special and not super_attack


## Clears every request so the object can be reused for the next tick
## (sources reuse one Intent to avoid per-tick allocations).
func reset() -> void:
	move = Vector2.ZERO
	dash = 0
	attack = false
	jump = false
	grab = false
	special = false
	super_attack = false
