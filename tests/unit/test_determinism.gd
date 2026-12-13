extends GutTest
## ADR-0001: the same intent sequence must produce the same simulation state.

const H = preload("res://tests/helpers/sim_helpers.gd")


func _run_encounter() -> Array:
	var data: Dictionary = H.data()
	var sim := BattleSim.new(data, 42)
	var enc: Dictionary = data["encounter_mvp"]
	sim.add_hero(0, &"bao", Vector2(enc["hero"]["x"], enc["hero"]["y"]))
	for s in enc["spawns"]:
		sim.add_enemy(StringName(s["kind"]), Vector2(s["x"], s["y"]))
	for t in 1200:
		var it := Intent.new()
		it.move = Vector2(sin(t * 0.02), cos(t * 0.013))
		it.attack = t % 37 == 0
		it.jump = t % 211 == 0
		it.grab = t % 53 == 0
		it.special = t % 400 == 0
		sim.step({0: it})
	var snap: Array = [sim.tick, snappedf(sim.damage_dealt, 0.001), snappedf(sim.damage_taken, 0.001),
		sim.heroes[0].pos, sim.heroes[0].hp, sim.heroes[0].state]
	for e in sim.enemies:
		snap.append([e.pos, e.hp, e.state, e.dead])
	return snap


func test_same_intents_same_result() -> void:
	assert_eq(_run_encounter(), _run_encounter())
