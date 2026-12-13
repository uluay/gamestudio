extends Node
## Entry point of the MVP first playable: Bao vs 3 Ox + 1 Rhino.
## Wires data -> simulation -> control assignment -> presentation.

const MAX_STEPS_PER_FRAME := 5

var _data: Dictionary = {}
var _sim: BattleSim
var _assignment: ControlAssignment
var _view: ArenaView
var _hud: Hud
var _controls: TouchControls
var _source: TouchIntentSource
var _intents: Dictionary = {}
var _hero_ids: Array = []
var _acc: float = 0.0


func _ready() -> void:
	_data = GameData.load_all()
	var errors: PackedStringArray = GameData.validate(_data) if not _data.is_empty() else PackedStringArray(["data not loaded"])
	if not errors.is_empty():
		for msg in errors:
			push_error("GameData: " + msg)
		return
	_view = ArenaView.new()
	add_child(_view)
	_view.build(_data["combat"])
	var ui := CanvasLayer.new()
	add_child(ui)
	_controls = TouchControls.new()
	ui.add_child(_controls)
	_controls.setup(_data["input"])
	_hud = Hud.new()
	add_child(_hud)
	_source = TouchIntentSource.new(_controls, _data["input"], float(_data["combat"]["tick_rate"]))
	_start_battle()


func _start_battle() -> void:
	_sim = BattleSim.new(_data, 1)
	var enc: Dictionary = _data["encounter_mvp"]
	var hero: Dictionary = enc["hero"]
	_sim.add_hero(0, StringName(hero["def"]), Vector2(hero["x"], hero["y"]))
	for s in enc["spawns"]:
		_sim.add_enemy(StringName(s["kind"]), Vector2(s["x"], s["y"]))
	_assignment = ControlAssignment.new()
	_assignment.assign(0, _source)
	_hero_ids = [0]
	_acc = 0.0
	_view.bind(_sim, _data["heroes"])


func _process(delta: float) -> void:
	if _sim == null:
		return
	_acc += delta
	var steps: int = 0
	while _acc >= _sim.dt and steps < MAX_STEPS_PER_FRAME:
		_assignment.gather_into(_intents, _hero_ids, _sim.tick)
		_sim.step(_intents)
		_acc -= _sim.dt
		steps += 1
	if steps == MAX_STEPS_PER_FRAME:
		_acc = 0.0
	_view.update_view()
	_hud.update_from(_sim)


func _unhandled_input(event: InputEvent) -> void:
	if _sim == null or not (_sim.is_victory() or _sim.is_defeat()):
		return
	var tapped: bool = event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed
	var key_r: bool = event is InputEventKey and (event as InputEventKey).pressed \
		and (event as InputEventKey).keycode == KEY_R
	if tapped or key_r:
		_start_battle()
