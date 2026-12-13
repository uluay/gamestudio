class_name SimHelpers
extends RefCounted
## Shared test utilities.

const DT := 1.0 / 60.0


static func data() -> Dictionary:
	return GameData.load_all()


## New simulation with Bao (hero 0) at [param hero_pos] facing right.
static func make_sim(hero_pos: Vector2 = Vector2(200.0, 400.0)) -> BattleSim:
	var sim := BattleSim.new(data(), 1)
	sim.keep_log = true
	sim.add_hero(0, &"bao", hero_pos)
	return sim


static func press(sim: BattleSim, field: String, hero_id: int = 0) -> void:
	var it := Intent.new()
	it.set(field, true)
	sim.step({hero_id: it})


static func run(sim: BattleSim, seconds: float, intent: Intent = null) -> void:
	var n: int = int(seconds * 60.0 + 0.5)
	for i in n:
		sim.step({0: intent} if intent != null else {})


static func moving(x: float, y: float) -> Intent:
	var it := Intent.new()
	it.move = Vector2(x, y)
	return it
