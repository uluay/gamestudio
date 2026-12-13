# PROTOTYPE - NOT FOR PRODUCTION
# Question: Do the dash detector and the combat sim behave as the GDDs specify?
# Date: 2026-12-13
# Run: godot --headless --path prototypes/touch-brawler --script test.gd
extends SceneTree

const Sim = preload("res://sim.gd")
const Dash = preload("res://dash_detector.gd")
const DT := 1.0 / 60.0

var fails: int = 0


func check(name: String, ok: bool, info: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + name + ("  [" + info + "]" if info != "" else ""))
	if not ok:
		fails += 1


func run_steps(sim, secs: float, it: Dictionary = {}) -> void:
	for i in int(secs * 60.0 + 0.5):
		sim.step(DT, it)


func press(sim, key: String) -> void:
	sim.step(DT, {key: true})


func dash_seq(frames: Array) -> int:
	var d = Dash.new()
	var out: int = 0
	for fr in frames:
		var r: int = d.update(fr[1], fr[0])
		if r != 0:
			out = r
	return out


func _init() -> void:
	# ---------- T1 dash detector (examples from touch-controls.md)
	check("dash: push, neutral, push at 220ms -> dash",
		dash_seq([[0.0, Vector2(1, 0)], [0.10, Vector2(0, 0)], [0.22, Vector2(1, 0)]]) == 1)
	check("dash: second push at 400ms -> no dash",
		dash_seq([[0.0, Vector2(1, 0)], [0.10, Vector2(0, 0)], [0.40, Vector2(1, 0)]]) == 0)
	check("dash: left dash",
		dash_seq([[0.0, Vector2(-1, 0)], [0.10, Vector2(0, 0)], [0.20, Vector2(-1, 0)]]) == -1)
	check("dash: opposite directions -> no dash",
		dash_seq([[0.0, Vector2(1, 0)], [0.10, Vector2(0, 0)], [0.20, Vector2(-1, 0)]]) == 0)
	check("dash: no neutral between pushes -> no dash",
		dash_seq([[0.0, Vector2(1, 0)], [0.10, Vector2(0.5, 0)], [0.20, Vector2(1, 0)]]) == 0)
	check("dash: below 80% threshold -> no dash",
		dash_seq([[0.0, Vector2(0.7, 0)], [0.10, Vector2(0, 0)], [0.20, Vector2(0.7, 0)]]) == 0)
	check("dash: vertical push -> no dash",
		dash_seq([[0.0, Vector2(0, 1)], [0.10, Vector2(0, 0)], [0.20, Vector2(0, 1)]]) == 0)
	var held: Array = []
	for i in 30:
		held.append([i * DT, Vector2(1, 0)])
	check("dash: holding right 0.5s -> no accidental dash", dash_seq(held) == 0)
	var d2 = Dash.new()
	d2.update(Vector2(1, 0), 0.0)
	d2.update(Vector2(0, 0), 0.10)
	var first: int = d2.update(Vector2(1, 0), 0.20)
	d2.update(Vector2(0, 0), 0.30)
	var third: int = d2.update(Vector2(1, 0), 0.40)
	check("dash: third push does not re-trigger", first == 1 and third == 0)

	# ---------- T2 combo + recovery (Bao weakness)
	var s = Sim.new()
	s.hero.pos = Vector2(200, 400)
	s.hero.facing = 1
	var ox = s.spawn("ox", Vector2(240, 400), "dummy")
	press(s, "attack")
	run_steps(s, 0.20)
	press(s, "attack")
	run_steps(s, 0.30)
	press(s, "attack")
	run_steps(s, 1.5)
	check("combo: 3 hits deal 8+8+14=30", is_equal_approx(s.dmg_dealt, 30.0) and is_equal_approx(ox.hp, 10.0),
		"dealt=%s ox.hp=%s" % [s.dmg_dealt, ox.hp])
	var t_end: float = -1.0
	var t_free: float = -1.0
	for ev in s.events:
		if ev[1] == "attack_end":
			t_end = ev[0]
		if ev[1] == "free_again":
			t_free = ev[0]
	check("weakness: Bao recovers >= 0.4s after a full combo", t_free - t_end >= 0.4,
		"recover=%.2fs" % (t_free - t_end))

	# ---------- T3 grab + throw into wall
	s = Sim.new()
	s.hero.pos = Vector2(870, 400)
	s.hero.facing = 1
	var ox2 = s.spawn("ox", Vector2(905, 400), "dummy")
	press(s, "grab")
	run_steps(s, 0.1)
	press(s, "attack")
	run_steps(s, 0.5)
	check("throw: grab then throw into wall slams (15 dmg + stun)",
		s.has_event("grab") and s.has_event("throw") and s.has_event("wall_slam_ox")
		and is_equal_approx(ox2.hp, 25.0) and ox2.st == "stunned",
		"hp=%s st=%s" % [ox2.hp, ox2.st])

	# ---------- T4 thrown ox hits another ox
	s = Sim.new()
	s.hero.pos = Vector2(300, 400)
	s.hero.facing = 1
	var a = s.spawn("ox", Vector2(340, 400), "dummy")
	var b = s.spawn("ox", Vector2(420, 400), "dummy")
	press(s, "grab")
	run_steps(s, 0.1)
	press(s, "attack")
	run_steps(s, 0.3)
	check("throw: thrown ox bowls into the next ox (10 dmg)", is_equal_approx(b.hp, 30.0), "b.hp=%s" % b.hp)

	# ---------- T5 rhino armor
	s = Sim.new()
	s.hero.pos = Vector2(200, 400)
	s.hero.facing = 1
	var rh = s.spawn("rhino", Vector2(240, 400), "dummy")
	press(s, "attack")
	run_steps(s, 0.2)
	press(s, "attack")
	run_steps(s, 1.0)
	check("rhino: frontal combo does no damage", is_equal_approx(rh.hp, 80.0) and s.has_event("clank"))

	# ---------- T6 rhino charge: dodge by changing lane -> wall stun -> punish
	s = Sim.new()
	s.hero.pos = Vector2(130, 400)
	s.hero.facing = -1
	var rh2 = s.spawn("rhino", Vector2(700, 400), "idle")
	var phase: String = "wait"
	var t_stun: float = -1.0
	var t_last: float = 0.0
	var taken_at_stun: float = -1.0
	var steps: int = 0
	while steps < 60 * 14 and not rh2.dead:
		steps += 1
		var it: Dictionary = {}
		if phase == "wait" and s.has_event("tele_rhino"):
			phase = "dodge"
		if phase == "dodge":
			it["move"] = Vector2(0, -1)
			if s.hero.pos.y <= 325.0:
				phase = "hold_lane"
		if phase == "hold_lane" and s.has_event("rhino_wall_stun"):
			phase = "punish"
			t_stun = s.time
			taken_at_stun = s.hero_dmg_taken
		if phase == "punish":
			var dy: float = rh2.pos.y - s.hero.pos.y
			var dxx: float = absf(rh2.pos.x - s.hero.pos.x)
			if absf(dy) > 8.0:
				it["move"] = Vector2(0, signf(dy))
			elif dxx > 50.0:
				it["move"] = Vector2(-1, 0)
			elif s.time - t_last > 0.0 and s.hero.st == "free":
				it["attack"] = true
				t_last = s.time
			elif s.hero.st == "attack":
				it["attack"] = s.hero.stage < 3 and s.hero.t > 0.15
		s.step(DT, it)
	check("rhino: dodging by lane avoids the charge", taken_at_stun == 0.0, "taken at stun=%s" % taken_at_stun)
	check("rhino: charge into wall -> stun", s.has_event("rhino_wall_stun"), "t=%.2fs" % t_stun)
	check("rhino: punish during stun deals damage", rh2.hp < 70.0, "rhino.hp=%s" % rh2.hp)

	# ---------- T7 rhino charge hits if hero stays in lane
	s = Sim.new()
	s.hero.pos = Vector2(130, 400)
	s.hero.facing = -1
	s.spawn("rhino", Vector2(700, 400), "idle")
	run_steps(s, 6.0)
	check("rhino: standing in lane takes 20 damage", s.hero_dmg_taken == 20.0, "taken=%s" % s.hero_dmg_taken)

	# ---------- T8 dash cost
	s = Sim.new()
	s.hero.pos = Vector2(300, 400)
	s.step(DT, {"dash": 1})
	var t0: float = s.time
	var moved_x: float = s.hero.pos.x
	while s.hero.st != "free" and s.time - t0 < 2.0:
		s.step(DT, {})
	check("dash: travels ~76px and locks out ~0.43s", s.hero.pos.x - 300.0 > 60.0 and s.time - t0 > 0.38,
		"dist=%.0fpx lockout=%.2fs" % [s.hero.pos.x - 300.0, s.time - t0])

	# ---------- T9 sim cost (container CPU, NOT a device number)
	s = Sim.new()
	for i in 8:
		s.spawn("ox", Vector2(300 + i * 70, 320 + (i % 4) * 50), "idle")
	s.spawn("rhino", Vector2(800, 400), "idle")
	var u0: int = Time.get_ticks_usec()
	for i in 6000:
		s.step(DT, {"move": Vector2(0.3, 0.1)})
	var us: float = float(Time.get_ticks_usec() - u0) / 6000.0
	print("INFO  sim step with 1 hero + 9 foes: %.1f us/step (container CPU)" % us)

	print("")
	print("RESULT  %s  (%d failed)" % ["ALL PASS" if fails == 0 else "FAILURES", fails])
	quit(1 if fails > 0 else 0)
