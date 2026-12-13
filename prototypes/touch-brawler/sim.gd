# PROTOTYPE - NOT FOR PRODUCTION
# Question: Can Bao beat Ox herds and an armored Rhino (wall-slam) with touch-style intents, readably and fairly?
# Date: 2026-12-13
extends RefCounted

const L := 40.0
const R := 920.0
const LANE_T := 300.0
const LANE_B := 500.0
const GRAV := 1500.0
const HERO_SPEED := 130.0

class E:
	var kind: String = ""
	var pos: Vector2 = Vector2.ZERO
	var z: float = 0.0
	var vz: float = 0.0
	var vel: Vector2 = Vector2.ZERO
	var hp: float = 0.0
	var facing: int = 1
	var st: String = "free"
	var t: float = 0.0
	var stage: int = 0
	var queued: bool = false
	var hit_done: bool = false
	var air_used: bool = false
	var held: E = null
	var lock: Vector2 = Vector2.ZERO
	var stun: float = 0.0
	var cool: float = 0.5
	var dead: bool = false
	var hit_hero: bool = false
	var thrown_hits: Array = []

var hero: E
var foes: Array = []
var time: float = 0.0
var events: Array = []
var dmg_dealt: float = 0.0
var hero_dmg_taken: float = 0.0


func _init() -> void:
	hero = E.new()
	hero.kind = "hero"
	hero.hp = 100.0
	hero.pos = Vector2(200.0, 400.0)


func spawn(kind: String, pos: Vector2, state: String = "idle") -> E:
	var e := E.new()
	e.kind = kind
	e.pos = pos
	e.hp = 40.0 if kind == "ox" else 80.0
	e.st = state
	e.facing = -1
	foes.append(e)
	return e


func all_dead() -> bool:
	for f in foes:
		if not f.dead:
			return false
	return true


func has_event(name: String) -> bool:
	for ev in events:
		if ev[1] == name:
			return true
	return false


func step(dt: float, it: Dictionary) -> void:
	time += dt
	_hero(dt, it)
	for f in foes:
		if not f.dead:
			_foe(f, dt)


# ---------------------------------------------------------------- hero
func _hero(dt: float, it: Dictionary) -> void:
	var h: E = hero
	if h.z > 0.0 or h.vz > 0.0:
		h.vz -= GRAV * dt
		h.z += h.vz * dt
		if h.z <= 0.0:
			h.z = 0.0
			h.vz = 0.0
			h.air_used = false
	var mv: Vector2 = it.get("move", Vector2.ZERO)
	var atk: bool = it.get("attack", false)
	var jmp: bool = it.get("jump", false)
	var grb: bool = it.get("grab", false)
	var dsh: int = it.get("dash", 0)
	match h.st:
		"free":
			h.pos += Vector2(mv.x * HERO_SPEED, mv.y * 90.0) * dt
			if absf(mv.x) > 0.1:
				h.facing = 1 if mv.x > 0.0 else -1
			if dsh != 0 and h.z == 0.0:
				h.st = "dash"
				h.t = 0.18
				h.facing = dsh
				events.append([time, "dash"])
			elif jmp and h.z == 0.0:
				h.vz = 520.0
			elif atk:
				if h.z > 0.0:
					if not h.air_used:
						h.air_used = true
						_hero_hit(10.0, 70.0, 120.0)
				else:
					_start_attack(1)
			elif grb and h.z == 0.0:
				_try_grab()
		"dash":
			h.pos.x += h.facing * 420.0 * dt
			h.t -= dt
			if h.t <= 0.0:
				h.st = "recover"
				h.t = 0.25
		"attack":
			h.t += dt
			if not h.hit_done and h.t >= 0.10:
				h.hit_done = true
				if h.stage < 3:
					_hero_hit(8.0, 70.0, 80.0)
				else:
					_hero_hit(14.0, 70.0, 260.0)
			if atk:
				h.queued = true
			if h.t >= 0.30:
				if h.queued and h.stage < 3:
					_start_attack(h.stage + 1)
				else:
					h.st = "recover"
					h.t = 0.45 if h.stage == 3 else 0.30
					events.append([time, "attack_end"])
		"recover":
			h.t -= dt
			if h.t <= 0.0:
				h.st = "free"
				events.append([time, "free_again"])
		"hold":
			h.t += dt
			if atk or grb:
				_throw()
			elif h.t > 3.0 or h.held == null or h.held.dead:
				_release()
		"hit":
			h.pos.x += h.vel.x * dt
			h.vel.x *= 0.9
			h.t -= dt
			if h.t <= 0.0:
				h.st = "free"
	h.pos.x = clampf(h.pos.x, L, R)
	h.pos.y = clampf(h.pos.y, LANE_T, LANE_B)


func _start_attack(stage: int) -> void:
	hero.st = "attack"
	hero.stage = stage
	hero.t = 0.0
	hero.queued = false
	hero.hit_done = false


func _hero_hit(dmg: float, reach: float, kb: float) -> void:
	for f in foes:
		if f.dead or f.st == "held":
			continue
		var dx: float = (f.pos.x - hero.pos.x) * hero.facing
		if dx > -10.0 and dx < reach and absf(f.pos.y - hero.pos.y) <= 28.0:
			_damage(f, dmg, hero.facing * kb)


func _damage(f: E, dmg: float, kb: float) -> void:
	if f.kind == "rhino" and f.stun <= 0.0:
		events.append([time, "clank"])
		return
	f.hp -= dmg
	dmg_dealt += dmg
	events.append([time, "hit_" + f.kind])
	if f.hp <= 0.0:
		f.dead = true
		return
	if f.st != "stunned" and f.st != "thrown" and f.st != "dummy":
		f.st = "hit"
		f.t = 0.3
		f.vel.x = kb
	elif f.st == "dummy":
		f.pos.x += kb * 0.15


func _try_grab() -> void:
	var best: E = null
	var bd: float = 9999.0
	for f in foes:
		if f.dead or f.st == "held" or f.st == "thrown":
			continue
		if f.kind == "rhino" and f.stun <= 0.3:
			continue
		var dx: float = (f.pos.x - hero.pos.x) * hero.facing
		if dx > -10.0 and dx < 60.0 and absf(f.pos.y - hero.pos.y) <= 28.0 and dx < bd:
			best = f
			bd = dx
	if best != null:
		hero.st = "hold"
		hero.t = 0.0
		hero.held = best
		best.st = "held"
		events.append([time, "grab"])


func _throw() -> void:
	var f: E = hero.held
	f.st = "thrown"
	f.vel = Vector2(hero.facing * 420.0, 0.0)
	f.t = 0.8
	f.thrown_hits = []
	hero.held = null
	hero.st = "recover"
	hero.t = 0.30
	events.append([time, "throw"])


func _release() -> void:
	if hero.held != null and not hero.held.dead:
		hero.held.st = "idle"
	hero.held = null
	hero.st = "recover"
	hero.t = 0.2


# ---------------------------------------------------------------- foes
func _foe(f: E, dt: float) -> void:
	f.cool -= dt
	match f.st:
		"held":
			f.pos = hero.pos + Vector2(hero.facing * 38.0, 0.0)
			if f.kind == "rhino":
				f.stun -= dt
				if f.stun <= 0.0:
					f.st = "idle"
					if hero.held == f:
						hero.held = null
						hero.st = "recover"
						hero.t = 0.2
		"thrown":
			f.pos += f.vel * dt
			f.t -= dt
			for g in foes:
				if g == f or g.dead or g.st == "thrown" or f.thrown_hits.has(g):
					continue
				if absf(g.pos.x - f.pos.x) < 40.0 and absf(g.pos.y - f.pos.y) < 28.0:
					f.thrown_hits.append(g)
					_damage(g, 10.0, f.vel.x * 0.3)
			if f.pos.x <= L or f.pos.x >= R:
				f.pos.x = clampf(f.pos.x, L, R)
				_slam(f)
			elif f.t <= 0.0:
				f.st = "stunned"
				f.stun = 0.6
		"stunned":
			f.stun -= dt
			if f.stun <= 0.0:
				f.st = "idle"
		"hit":
			f.pos.x += f.vel.x * dt
			f.vel.x *= 0.9
			f.t -= dt
			if f.t <= 0.0:
				f.st = "idle"
		"idle":
			_foe_idle(f, dt)
		"tele":
			f.t -= dt
			if f.t <= 0.0:
				f.st = "charge"
				f.t = 0.9 if f.kind == "ox" else 1.6
				f.hit_hero = false
		"charge":
			_foe_charge(f, dt)
		"recover":
			f.t -= dt
			if f.t <= 0.0:
				f.st = "idle"
				f.cool = 1.0
	f.pos.x = clampf(f.pos.x, L, R)
	f.pos.y = clampf(f.pos.y, LANE_T, LANE_B)


func _slam(f: E) -> void:
	events.append([time, "wall_slam_" + f.kind])
	f.hp -= 15.0
	dmg_dealt += 15.0
	if f.hp <= 0.0:
		f.dead = true
		return
	f.st = "stunned"
	f.stun = 2.0 if f.kind == "rhino" else 1.5
	f.vel = Vector2.ZERO


func _foe_idle(f: E, dt: float) -> void:
	var dx: float = hero.pos.x - f.pos.x
	f.facing = 1 if dx > 0.0 else -1
	var ox: bool = f.kind == "ox"
	f.pos.y = move_toward(f.pos.y, hero.pos.y, (50.0 if ox else 35.0) * dt)
	var near: float = 220.0 if ox else 420.0
	if absf(dx) > near:
		f.pos.x += f.facing * (70.0 if ox else 50.0) * dt
	elif f.cool <= 0.0:
		f.st = "tele"
		f.t = 0.5 if ox else 0.7
		f.lock = Vector2(f.facing, f.pos.y)
		events.append([time, "tele_" + f.kind])


func _foe_charge(f: E, dt: float) -> void:
	var ox: bool = f.kind == "ox"
	f.pos.x += f.lock.x * (300.0 if ox else 360.0) * dt
	_foe_hits_hero(f, 12.0 if ox else 20.0)
	f.t -= dt
	if f.pos.x <= L or f.pos.x >= R:
		f.pos.x = clampf(f.pos.x, L, R)
		if ox:
			f.st = "recover"
			f.t = 0.7
		else:
			f.st = "stunned"
			f.stun = 2.0
			f.hp -= 10.0
			dmg_dealt += 10.0
			events.append([time, "rhino_wall_stun"])
		return
	if f.t <= 0.0:
		f.st = "recover"
		f.t = 0.6 if ox else 0.9


func _foe_hits_hero(f: E, dmg: float) -> void:
	if f.hit_hero or hero.z > 30.0 or hero.st == "hit":
		return
	if absf(hero.pos.x - f.pos.x) < 34.0 and absf(hero.pos.y - f.pos.y) < 24.0:
		f.hit_hero = true
		hero.hp -= dmg
		hero_dmg_taken += dmg
		if hero.held != null:
			if hero.held.st == "held":
				hero.held.st = "idle"
			hero.held = null
		hero.st = "hit"
		hero.t = 0.4
		hero.vel.x = f.lock.x * 260.0
		events.append([time, "hero_hit_" + f.kind])
