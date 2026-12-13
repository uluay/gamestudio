extends GutTest
## Combat rules: design/gdd/mvp-combat-core.md. Values come from assets/data/*.json.

const H = preload("res://tests/helpers/sim_helpers.gd")


func test_three_hit_combo_deals_30_and_locks_bao_for_recovery() -> void:
	var sim := H.make_sim()
	var ox := sim.add_enemy(&"ox", Vector2(240, 400), BattleSim.S_PASSIVE)
	H.press(sim, "attack")
	H.run(sim, 0.20)
	H.press(sim, "attack")
	H.run(sim, 0.30)
	H.press(sim, "attack")
	H.run(sim, 1.5)
	assert_almost_eq(sim.damage_dealt, 30.0, 0.001)
	assert_almost_eq(ox.hp, 10.0, 0.001)
	var t_end: int = -1
	var t_free: int = -1
	for ev in sim.log:
		if ev["type"] == &"attack_end":
			t_end = ev["tick"]
		elif ev["type"] == &"hero_free":
			t_free = ev["tick"]
	assert_gte(float(t_free - t_end) * sim.dt, 0.4, "Bao recovers slowly after a full combo")


func test_attack_misses_target_in_other_lane() -> void:
	var sim := H.make_sim()
	var ox := sim.add_enemy(&"ox", Vector2(240, 460), BattleSim.S_PASSIVE)
	H.press(sim, "attack")
	H.run(sim, 0.5)
	assert_eq(ox.hp, ox.max_hp)


func test_grab_and_throw_into_wall_slams_and_stuns() -> void:
	var sim := H.make_sim(Vector2(690, 400))
	var ox := sim.add_enemy(&"ox", Vector2(725, 400), BattleSim.S_PASSIVE)
	H.press(sim, "grab")
	H.run(sim, 0.1)
	H.press(sim, "attack")
	H.run(sim, 0.5)
	assert_true(sim.has_event(&"grab", true) and sim.has_event(&"throw", true))
	assert_true(sim.has_event(&"wall_slam", true))
	assert_almost_eq(ox.hp, 25.0, 0.001)
	assert_eq(ox.state, BattleSim.S_STUNNED)


func test_thrown_ox_hits_next_ox() -> void:
	var sim := H.make_sim(Vector2(300, 400))
	sim.add_enemy(&"ox", Vector2(340, 400), BattleSim.S_PASSIVE)
	var b := sim.add_enemy(&"ox", Vector2(420, 400), BattleSim.S_PASSIVE)
	H.press(sim, "grab")
	H.run(sim, 0.1)
	H.press(sim, "attack")
	H.run(sim, 0.3)
	assert_almost_eq(b.hp, 30.0, 0.001)


func test_rhino_ignores_frontal_attacks() -> void:
	var sim := H.make_sim()
	var rhino := sim.add_enemy(&"rhino", Vector2(240, 400), BattleSim.S_PASSIVE)
	H.press(sim, "attack")
	H.run(sim, 0.2)
	H.press(sim, "attack")
	H.run(sim, 1.0)
	assert_eq(rhino.hp, rhino.max_hp)
	assert_true(sim.has_event(&"clank", true))


func test_cannot_grab_unstunned_rhino() -> void:
	var sim := H.make_sim()
	sim.add_enemy(&"rhino", Vector2(240, 400), BattleSim.S_PASSIVE)
	H.press(sim, "grab")
	H.run(sim, 0.2)
	assert_false(sim.has_event(&"grab", true))


func test_rhino_standing_in_lane_takes_20_damage() -> void:
	var sim := H.make_sim(Vector2(130, 400))
	sim.add_enemy(&"rhino", Vector2(640, 400))
	H.run(sim, 6.0)
	assert_almost_eq(sim.damage_taken, 20.0, 0.001)


func test_rhino_dodge_by_lane_then_wall_stun_then_punish() -> void:
	var sim := H.make_sim(Vector2(130, 400))
	sim.heroes[0].facing = -1
	var rhino := sim.add_enemy(&"rhino", Vector2(640, 400))
	var phase: String = "wait"
	var taken_at_stun: float = -1.0
	var steps: int = 0
	while steps < 60 * 14 and not rhino.dead:
		steps += 1
		var it := Intent.new()
		var hero: Fighter = sim.heroes[0]
		if phase == "wait" and sim.has_event(&"telegraph", true):
			phase = "dodge"
		if phase == "dodge":
			it.move = Vector2(0, -1)
			if hero.pos.y <= 325.0:
				phase = "hold"
		if phase == "hold" and sim.has_event(&"charge_wall_stun", true):
			phase = "punish"
			taken_at_stun = sim.damage_taken
		if phase == "punish":
			var dy: float = rhino.pos.y - hero.pos.y
			if absf(dy) > 8.0:
				it.move = Vector2(0, signf(dy))
			elif absf(rhino.pos.x - hero.pos.x) > 50.0:
				it.move = Vector2(-1, 0)
			elif hero.state == BattleSim.S_FREE:
				it.attack = true
			elif hero.state == BattleSim.S_ATTACK:
				it.attack = hero.stage < 3 and hero.timer > 0.15
		sim.step({0: it})
	assert_eq(taken_at_stun, 0.0, "changing lane avoids the charge")
	assert_true(sim.has_event(&"charge_wall_stun", true))
	assert_lt(rhino.hp, 70.0, "stunned rhino takes damage from the punish combo")


func test_dash_moves_and_costs_recovery() -> void:
	var sim := H.make_sim(Vector2(300, 400))
	var it := Intent.new()
	it.dash = 1
	sim.step({0: it})
	var start_tick: int = sim.tick
	while sim.heroes[0].state != BattleSim.S_FREE and sim.tick - start_tick < 120:
		sim.step({})
	assert_gt(sim.heroes[0].pos.x - 300.0, 60.0)
	assert_gt(float(sim.tick - start_tick) * sim.dt, 0.38)


func test_dash_is_ignored_while_airborne() -> void:
	var sim := H.make_sim()
	H.press(sim, "jump")
	H.run(sim, 0.1)
	var it := Intent.new()
	it.dash = 1
	sim.step({0: it})
	assert_ne(sim.heroes[0].state, BattleSim.S_DASH)


func test_special_hits_all_enemies_in_radius_and_respects_cooldown() -> void:
	var sim := H.make_sim()
	var a := sim.add_enemy(&"ox", Vector2(250, 400), BattleSim.S_PASSIVE)
	var b := sim.add_enemy(&"ox", Vector2(120, 420), BattleSim.S_PASSIVE)
	var far := sim.add_enemy(&"ox", Vector2(500, 400), BattleSim.S_PASSIVE)
	H.press(sim, "special")
	H.run(sim, 0.8)
	assert_almost_eq(a.hp, 34.0, 0.001)
	assert_almost_eq(b.hp, 34.0, 0.001)
	assert_eq(far.hp, far.max_hp)
	var dealt: float = sim.damage_dealt
	H.press(sim, "special")
	H.run(sim, 0.8)
	assert_eq(sim.damage_dealt, dealt, "special is on cooldown")
	assert_gt(sim.heroes[0].special_cd, 4.0)


func test_super_attack_intent_has_no_effect_in_mvp() -> void:
	var sim := H.make_sim()
	var ox := sim.add_enemy(&"ox", Vector2(240, 400), BattleSim.S_PASSIVE)
	H.press(sim, "super_attack")
	H.run(sim, 0.5)
	assert_eq(ox.hp, ox.max_hp)


func test_victory_when_last_enemy_dies() -> void:
	var sim := H.make_sim()
	var ox := sim.add_enemy(&"ox", Vector2(240, 400), BattleSim.S_PASSIVE)
	ox.hp = 1.0
	H.press(sim, "attack")
	H.run(sim, 0.3)
	assert_true(ox.dead)
	assert_true(sim.is_victory())
	assert_false(sim.is_defeat())


func test_defeat_when_hero_dies() -> void:
	var sim := H.make_sim()
	sim.heroes[0].hp = 5.0
	sim.add_enemy(&"ox", Vector2(300, 400))
	H.run(sim, 3.0)
	assert_true(sim.heroes[0].dead)
	assert_true(sim.is_defeat())
	assert_true(sim.has_event(&"hero_dead", true))


func test_hero_hit_drops_held_enemy() -> void:
	var sim := H.make_sim(Vector2(300, 400))
	var held := sim.add_enemy(&"ox", Vector2(340, 400), BattleSim.S_PASSIVE)
	H.press(sim, "grab")
	H.run(sim, 0.1)
	assert_eq(sim.heroes[0].state, BattleSim.S_HOLD)
	sim.add_enemy(&"ox", Vector2(470, 400))
	H.run(sim, 1.5)
	assert_true(sim.has_event(&"hero_hit", true), "the charging ox reaches Bao")
	assert_null(sim.heroes[0].held)
	assert_ne(held.state, BattleSim.S_HELD)


func test_grab_beats_attack_when_target_in_reach() -> void:
	var sim := H.make_sim()
	sim.add_enemy(&"ox", Vector2(240, 400), BattleSim.S_PASSIVE)
	var it := Intent.new()
	it.grab = true
	it.attack = true
	sim.step({0: it})
	assert_eq(sim.heroes[0].state, BattleSim.S_HOLD)


func test_attack_happens_when_grab_has_no_target() -> void:
	var sim := H.make_sim()
	var it := Intent.new()
	it.grab = true
	it.attack = true
	sim.step({0: it})
	assert_eq(sim.heroes[0].state, BattleSim.S_ATTACK)


func test_simulation_runs_with_no_intents() -> void:
	var sim := H.make_sim()
	sim.add_enemy(&"ox", Vector2(500, 400))
	H.run(sim, 5.0)
	assert_eq(sim.tick, 300)
