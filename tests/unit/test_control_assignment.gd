extends GutTest

const H = preload("res://tests/helpers/sim_helpers.gd")


func _attack_source(kind: StringName, tick: int) -> ScriptedIntentSource:
	var s := ScriptedIntentSource.new(kind)
	var it := Intent.new()
	it.attack = true
	s.set_frame(tick, it)
	return s


func test_gather_returns_one_intent_per_hero() -> void:
	var ca := ControlAssignment.new()
	ca.assign(0, _attack_source(&"player", 1))
	ca.assign(1, ScriptedIntentSource.new(&"bot"))
	var out: Dictionary = ca.gather([0, 1], 1)
	assert_true((out[0] as Intent).attack)
	assert_true((out[1] as Intent).is_idle())


func test_unassigned_hero_gets_idle_intent() -> void:
	var out: Dictionary = ControlAssignment.new().gather([7], 1)
	assert_true((out[7] as Intent).is_idle())


func test_bot_super_attack_is_stripped() -> void:
	var bot := ScriptedIntentSource.new(&"bot")
	var it := Intent.new()
	it.super_attack = true
	bot.set_frame(1, it)
	var ca := ControlAssignment.new()
	ca.assign(0, bot)
	assert_false((ca.gather([0], 1)[0] as Intent).super_attack)


func test_player_super_attack_passes_through() -> void:
	var src := ScriptedIntentSource.new(&"player")
	var it := Intent.new()
	it.super_attack = true
	src.set_frame(1, it)
	var ca := ControlAssignment.new()
	ca.assign(0, src)
	assert_true((ca.gather([0], 1)[0] as Intent).super_attack)


func test_swap_exchanges_sources() -> void:
	var ca := ControlAssignment.new()
	var player := ScriptedIntentSource.new(&"player")
	var bot := ScriptedIntentSource.new(&"bot")
	ca.assign(0, player)
	ca.assign(1, bot)
	ca.swap(0, 1)
	assert_eq(ca.source_of(0), bot)
	assert_eq(ca.source_of(1), player)


func test_gather_into_reuses_dictionary() -> void:
	var ca := ControlAssignment.new()
	ca.assign(0, ScriptedIntentSource.new(&"player"))
	var out: Dictionary = {}
	ca.gather_into(out, [0], 1)
	ca.gather_into(out, [0], 2)
	assert_eq(out.size(), 1)


func test_swapping_control_mid_attack_lets_the_action_finish() -> void:
	# Hero 0 starts a combo under the player; control moves to a bot after 5 ticks.
	var sim := BattleSim.new(H.data(), 1)
	sim.keep_log = true
	sim.add_hero(0, &"bao", Vector2(200, 400), &"player")
	sim.add_hero(1, &"bao", Vector2(600, 330), &"bot")
	var ca := ControlAssignment.new()
	ca.assign(0, _attack_source(&"player", 1))
	ca.assign(1, ScriptedIntentSource.new(&"bot"))
	for t in 5:
		sim.step(ca.gather([0, 1], sim.tick + 1))
	assert_eq(sim.heroes[0].state, BattleSim.S_ATTACK)
	ca.swap(0, 1)
	for t in 60:
		sim.step(ca.gather([0, 1], sim.tick + 1))
	assert_true(sim.has_event(&"attack_end", true), "the running attack completes under the new source")
	assert_ne(sim.heroes[0].state, BattleSim.S_ATTACK)
