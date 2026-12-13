class_name TouchIntentSource
extends IntentSource
## Turns touch controls (and a keyboard fallback for desktop testing) into Intents.
## Keyboard: arrows move, J attack, K jump, L grab, U special.

const KEYS := {KEY_J: "attack", KEY_K: "jump", KEY_L: "grab", KEY_U: "special"}

var _controls: TouchControls
var _cfg: Dictionary
var _dash: DashDetector
var _tick_dt: float
var _intent: Intent = Intent.new()
var _key_prev: Dictionary = {}


## [param input_cfg] is input.json, [param tick_rate] the simulation rate.
func _init(controls: TouchControls, input_cfg: Dictionary, tick_rate: float) -> void:
	_controls = controls
	_cfg = input_cfg
	_dash = DashDetector.from_config(input_cfg["dash"])
	_tick_dt = 1.0 / tick_rate


## The returned Intent is reused: it is only valid until the next call.
func get_intent(_hero_id: int, tick: int) -> Intent:
	_intent.reset()
	var v: Vector2 = _controls.joystick_vector()
	if v == Vector2.ZERO:
		v = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	_intent.dash = _dash.update(v, float(tick) * _tick_dt)
	var dz: float = float(_cfg["joystick_deadzone_dp"]) / float(_cfg["joystick_radius_dp"])
	var mag: float = v.length()
	if mag > dz:
		_intent.move = v.normalized() * ((mag - dz) / (1.0 - dz))
	_intent.attack = _edge("attack")
	_intent.jump = _edge("jump")
	_intent.grab = _edge("grab")
	_intent.special = _edge("special")
	return _intent


func kind() -> StringName:
	return &"player"


func _edge(button: String) -> bool:
	var pressed: bool = _controls.take_edge(button)
	for key in KEYS:
		if KEYS[key] == button:
			var down: bool = Input.is_key_pressed(key)
			if down and not _key_prev.get(key, false):
				pressed = true
			_key_prev[key] = down
	return pressed
