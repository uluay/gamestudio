class_name BattleSim
extends RefCounted
## Fixed-step battle simulation (ADR-0001). Contains no engine input or node
## access: it is driven only by a Dictionary {hero_id: Intent} per tick.
## All numbers come from the data dictionary passed to the constructor.
## Rules: design/gdd/mvp-combat-core.md

const S_FREE := &"free"
const S_DASH := &"dash"
const S_ATTACK := &"attack"
const S_SPECIAL := &"special"
const S_RECOVER := &"recover"
const S_HOLD := &"hold"
const S_HIT := &"hit"
const S_DEAD := &"dead"
const S_IDLE := &"idle"
const S_TELE := &"tele"
const S_CHARGE := &"charge"
const S_STUNNED := &"stunned"
const S_HELD := &"held"
const S_THROWN := &"thrown"
## Enemy that does nothing (tests and scripted scenes).
const S_PASSIVE := &"passive"

var tick: int = 0
var dt: float = 1.0 / 60.0
var heroes: Array[Fighter] = []
var enemies: Array[Fighter] = []
## Events produced during the last step(): {"tick": int, "type": StringName, ...}.
var events: Array[Dictionary] = []
## When true, every event is also appended to [member log] (for tests).
var keep_log: bool = false
var log: Array[Dictionary] = []
var damage_dealt: float = 0.0
var damage_taken: float = 0.0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _combat: Dictionary
var _hero_defs: Dictionary
var _enemy_defs: Dictionary
var _next_enemy_id: int = 1000
var _idle_intent: Intent = Intent.new()
var _left: float
var _right: float
var _lane_top: float
var _lane_bottom: float


## [param data] is the dictionary from GameData.load_all() (keys: combat, heroes, enemies).
func _init(data: Dictionary, seed_value: int = 1) -> void:
	_combat = data["combat"]
	_hero_defs = data["heroes"]
	_enemy_defs = data["enemies"]
	dt = 1.0 / float(_combat["tick_rate"])
	var arena: Dictionary = _combat["arena"]
	_left = arena["left"]
	_right = arena["right"]
	_lane_top = arena["lane_top"]
	_lane_bottom = arena["lane_bottom"]
	rng.seed = seed_value


## Adds a hero of definition [param def_id] (a key in heroes.json).
func add_hero(hero_id: int, def_id: StringName, pos: Vector2,
		controller_kind: StringName = &"player") -> Fighter:
	var f := Fighter.new()
	f.id = hero_id
	f.kind = def_id
	f.is_hero = true
	f.controller_kind = controller_kind
	f.def = _hero_defs[String(def_id)]
	f.pos = pos
	f.max_hp = f.def["max_hp"]
	f.hp = f.max_hp
	f.state = S_FREE
	heroes.append(f)
	return f


## Adds an enemy of [param kind] (a key in enemies.json).
func add_enemy(kind: StringName, pos: Vector2, state: StringName = S_IDLE) -> Fighter:
	var f := Fighter.new()
	f.id = _next_enemy_id
	_next_enemy_id += 1
	f.kind = kind
	f.def = _enemy_defs[String(kind)]
	f.pos = pos
	f.max_hp = f.def["max_hp"]
	f.hp = f.max_hp
	f.state = state
	f.facing = -1
	f.cooldown = 0.5
	enemies.append(f)
	return f


## Advances the simulation by exactly one fixed tick.
func step(intents: Dictionary) -> void:
	tick += 1
	events.clear()
	for h in heroes:
		var it: Intent = intents.get(h.id)
		_update_hero(h, it if it != null else _idle_intent)
	for e in enemies:
		if not e.dead:
			_update_enemy(e)


## True when every enemy is dead and at least one hero lives.
func is_victory() -> bool:
	for e in enemies:
		if not e.dead:
			return false
	return not is_defeat()


## True when every hero is dead.
func is_defeat() -> bool:
	for h in heroes:
		if not h.dead:
			return false
	return not heroes.is_empty()


## True if an event of [param type] happened in the last step (or ever, with keep_log).
func has_event(type: StringName, in_log: bool = false) -> bool:
	for ev in (log if in_log else events):
		if ev["type"] == type:
			return true
	return false


func _emit(type: StringName, extra: Dictionary = {}) -> void:
	var ev: Dictionary = {"tick": tick, "type": type}
	ev.merge(extra)
	events.append(ev)
	if keep_log:
		log.append(ev)


# ------------------------------------------------------------------ heroes
func _update_hero(h: Fighter, it: Intent) -> void:
	if h.dead:
		return
	h.special_cd = maxf(0.0, h.special_cd - dt)
	if h.is_airborne():
		h.vz -= float(_combat["gravity"]) * dt
		h.z += h.vz * dt
		if h.z <= 0.0:
			h.z = 0.0
			h.vz = 0.0
			h.air_used = false
	match h.state:
		S_FREE:
			_hero_free(h, it)
		S_DASH:
			h.pos.x += h.facing * float(h.def["dash"]["speed"]) * dt
			h.timer -= dt
			if h.timer <= 0.0:
				h.state = S_RECOVER
				h.timer = h.def["dash"]["recovery"]
		S_ATTACK:
			_hero_attack(h, it)
		S_SPECIAL:
			_hero_special(h)
		S_RECOVER:
			h.timer -= dt
			if h.timer <= 0.0:
				h.state = S_FREE
				_emit(&"hero_free", {"id": h.id})
		S_HOLD:
			h.timer += dt
			if it.attack or it.grab:
				_throw(h)
			elif h.timer > float(_combat["grab"]["max_hold_time"]) or h.held == null or h.held.dead:
				_release(h)
		S_HIT:
			h.pos.x += h.vel_x * dt
			h.vel_x *= 0.9
			h.timer -= dt
			if h.timer <= 0.0:
				h.state = S_FREE
	h.pos.x = clampf(h.pos.x, _left, _right)
	h.pos.y = clampf(h.pos.y, _lane_top, _lane_bottom)


func _hero_free(h: Fighter, it: Intent) -> void:
	h.pos += Vector2(it.move.x * float(h.def["walk_speed"]), it.move.y * float(h.def["depth_speed"])) * dt
	if absf(it.move.x) > 0.1:
		h.facing = 1 if it.move.x > 0.0 else -1
	if it.dash != 0 and not h.is_airborne():
		h.state = S_DASH
		h.timer = h.def["dash"]["duration"]
		h.facing = it.dash
		_emit(&"dash", {"id": h.id})
	elif it.jump and not h.is_airborne():
		h.vz = h.def["jump_velocity"]
	elif it.special and not h.is_airborne() and h.def.has("special") and h.special_cd <= 0.0:
		var sp: Dictionary = h.def["special"]
		h.state = S_SPECIAL
		h.timer = 0.0
		h.hit_done = false
		h.special_cd = sp["cooldown"]
		_emit(&"special_start", {"id": h.id})
	elif it.grab and not h.is_airborne() and _try_grab(h):
		pass  # Grab wins over attack on the same tick when a target is in reach.
	elif it.attack:
		if h.is_airborne():
			if not h.air_used:
				h.air_used = true
				var air: Dictionary = h.def["air_attack"]
				_hero_strike(h, air["damage"], air["reach"], air["knockback"])
		else:
			_start_attack(h, 1)


func _start_attack(h: Fighter, stage: int) -> void:
	h.state = S_ATTACK
	h.stage = stage
	h.timer = 0.0
	h.queued = false
	h.hit_done = false


func _hero_attack(h: Fighter, it: Intent) -> void:
	var combo: Array = h.def["combo"]
	var st: Dictionary = combo[h.stage - 1]
	h.timer += dt
	if not h.hit_done and h.timer >= float(st["hit_time"]):
		h.hit_done = true
		_hero_strike(h, st["damage"], st["reach"], st["knockback"])
	if it.attack:
		h.queued = true
	if h.timer >= float(st["duration"]):
		if h.queued and h.stage < combo.size():
			_start_attack(h, h.stage + 1)
		else:
			h.state = S_RECOVER
			h.timer = h.def["recovery_after_combo"] if h.stage == combo.size() else h.def["recovery_after_stage"]
			_emit(&"attack_end", {"id": h.id, "stage": h.stage})


func _hero_special(h: Fighter) -> void:
	var sp: Dictionary = h.def["special"]
	h.timer += dt
	if not h.hit_done and h.timer >= float(sp["startup"]):
		h.hit_done = true
		var radius: float = sp["radius"]
		for e in enemies:
			if e.dead or e.state == S_HELD:
				continue
			var d: Vector2 = e.pos - h.pos
			if d.length() <= radius:
				var dir: float = signf(d.x) if d.x != 0.0 else float(h.facing)
				_damage_enemy(e, sp["damage"], dir * float(sp["knockback"]))
	if h.timer >= float(sp["startup"]) + float(sp["recovery"]):
		h.state = S_FREE


func _hero_strike(h: Fighter, dmg: float, reach: float, kb: float) -> void:
	var tol: float = _combat["lane_tolerance"]
	for e in enemies:
		if e.dead or e.state == S_HELD:
			continue
		var dx: float = (e.pos.x - h.pos.x) * h.facing
		if dx > -10.0 and dx < reach and absf(e.pos.y - h.pos.y) <= tol:
			_damage_enemy(e, dmg, h.facing * kb)


## Starts a grab on the nearest grabbable enemy in front of [param h].
## Returns false (and does nothing) when there is none.
func _try_grab(h: Fighter) -> bool:
	var g: Dictionary = _combat["grab"]
	var tol: float = _combat["lane_tolerance"]
	var best: Fighter = null
	var best_dx: float = INF
	for e in enemies:
		if e.dead or e.state == S_HELD or e.state == S_THROWN:
			continue
		if e.def["armored"] and e.stun <= 0.3:
			continue
		var dx: float = (e.pos.x - h.pos.x) * h.facing
		if dx > -10.0 and dx < float(g["reach"]) and absf(e.pos.y - h.pos.y) <= tol and dx < best_dx:
			best = e
			best_dx = dx
	if best != null:
		h.state = S_HOLD
		h.timer = 0.0
		h.held = best
		best.state = S_HELD
		_emit(&"grab", {"id": h.id, "target": best.id})
		return true
	return false


func _throw(h: Fighter) -> void:
	var t: Dictionary = _combat["thrown"]
	var e: Fighter = h.held
	e.state = S_THROWN
	e.vel_x = h.facing * float(t["speed"])
	e.timer = t["duration"]
	e.thrown_hits = []
	h.held = null
	h.state = S_RECOVER
	h.timer = _combat["grab"]["throw_recovery"]
	_emit(&"throw", {"id": h.id, "target": e.id})


func _release(h: Fighter) -> void:
	if h.held != null and not h.held.dead:
		h.held.state = S_IDLE
	h.held = null
	h.state = S_RECOVER
	h.timer = _combat["grab"]["release_recovery"]


# ------------------------------------------------------------------ enemies
## Applies damage to an enemy. Armored enemies only take damage while stunned.
func _damage_enemy(e: Fighter, dmg: float, kb_x: float) -> void:
	if e.def["armored"] and e.stun <= 0.0:
		_emit(&"clank", {"target": e.id})
		return
	e.hp -= dmg
	damage_dealt += dmg
	_emit(&"enemy_hit", {"target": e.id, "kind": e.kind, "damage": dmg})
	if e.hp <= 0.0:
		e.dead = true
		_emit(&"enemy_dead", {"target": e.id, "kind": e.kind})
		return
	if e.state != S_STUNNED and e.state != S_THROWN and e.state != S_PASSIVE:
		e.state = S_HIT
		e.timer = e.def["hurt_time"]
		e.vel_x = kb_x
	elif e.state == S_PASSIVE:
		e.pos.x += kb_x * 0.15


func _update_enemy(e: Fighter) -> void:
	e.cooldown -= dt
	match e.state:
		S_HELD:
			var owner: Fighter = _holder_of(e)
			if owner != null:
				e.pos = owner.pos + Vector2(owner.facing * float(_combat["grab"]["held_offset"]), 0.0)
			if e.def["armored"]:
				e.stun -= dt
				if e.stun <= 0.0:
					e.state = S_IDLE
					if owner != null:
						owner.held = null
						owner.state = S_RECOVER
						owner.timer = _combat["grab"]["release_recovery"]
		S_THROWN:
			_enemy_thrown(e)
		S_STUNNED:
			e.stun -= dt
			if e.stun <= 0.0:
				e.state = S_IDLE
		S_HIT:
			e.pos.x += e.vel_x * dt
			e.vel_x *= 0.9
			e.timer -= dt
			if e.timer <= 0.0:
				e.state = S_IDLE
		S_IDLE:
			_enemy_idle(e)
		S_TELE:
			e.timer -= dt
			if e.timer <= 0.0:
				e.state = S_CHARGE
				e.timer = e.def["charge_duration"]
				e.hit_hero = false
		S_CHARGE:
			_enemy_charge(e)
		S_RECOVER:
			e.timer -= dt
			if e.timer <= 0.0:
				e.state = S_IDLE
				e.cooldown = e.def["cooldown"]
	e.pos.x = clampf(e.pos.x, _left, _right)
	e.pos.y = clampf(e.pos.y, _lane_top, _lane_bottom)


func _holder_of(e: Fighter) -> Fighter:
	for h in heroes:
		if h.held == e:
			return h
	return null


func _enemy_thrown(e: Fighter) -> void:
	var t: Dictionary = _combat["thrown"]
	e.pos.x += e.vel_x * dt
	e.timer -= dt
	for other in enemies:
		if other == e or other.dead or other.state == S_THROWN or e.thrown_hits.has(other):
			continue
		if absf(other.pos.x - e.pos.x) < float(t["collision_x"]) and absf(other.pos.y - e.pos.y) < float(t["collision_lane"]):
			e.thrown_hits.append(other)
			_damage_enemy(other, t["collision_damage"], e.vel_x * 0.3)
	if e.pos.x <= _left or e.pos.x >= _right:
		e.pos.x = clampf(e.pos.x, _left, _right)
		_wall_slam(e)
	elif e.timer <= 0.0:
		e.state = S_STUNNED
		e.stun = t["end_stun"]


func _wall_slam(e: Fighter) -> void:
	var slam: Dictionary = _combat["wall_slam"]
	_emit(&"wall_slam", {"target": e.id, "kind": e.kind})
	e.hp -= float(slam["damage"])
	damage_dealt += float(slam["damage"])
	if e.hp <= 0.0:
		e.dead = true
		_emit(&"enemy_dead", {"target": e.id, "kind": e.kind})
		return
	e.state = S_STUNNED
	e.stun = _stun_for(e)
	e.vel_x = 0.0


func _stun_for(e: Fighter) -> float:
	var s: float = e.def["wall_stun"]
	return s if s > 0.0 else float(_combat["wall_slam"]["stun_default"])


func _nearest_hero(e: Fighter) -> Fighter:
	var best: Fighter = null
	var best_d: float = INF
	for h in heroes:
		if h.dead:
			continue
		var d: float = absf(h.pos.x - e.pos.x) + absf(h.pos.y - e.pos.y)
		if d < best_d:
			best = h
			best_d = d
	return best


func _enemy_idle(e: Fighter) -> void:
	var target: Fighter = _nearest_hero(e)
	if target == null:
		return
	var dx: float = target.pos.x - e.pos.x
	e.facing = 1 if dx > 0.0 else -1
	e.pos.y = move_toward(e.pos.y, target.pos.y, float(e.def["depth_speed"]) * dt)
	if absf(dx) > float(e.def["aggro_range"]):
		e.pos.x += e.facing * float(e.def["walk_speed"]) * dt
	elif e.cooldown <= 0.0:
		e.state = S_TELE
		e.timer = e.def["telegraph"]
		e.lock = Vector2(e.facing, e.pos.y)
		_emit(&"telegraph", {"target": e.id, "kind": e.kind})


func _enemy_charge(e: Fighter) -> void:
	e.pos.x += e.lock.x * float(e.def["charge_speed"]) * dt
	for h in heroes:
		_enemy_contact(e, h)
	e.timer -= dt
	if e.pos.x <= _left or e.pos.x >= _right:
		e.pos.x = clampf(e.pos.x, _left, _right)
		if float(e.def["wall_stun"]) > 0.0:
			e.state = S_STUNNED
			e.stun = e.def["wall_stun"]
			var self_dmg: float = e.def["wall_self_damage"]
			e.hp -= self_dmg
			damage_dealt += self_dmg
			_emit(&"charge_wall_stun", {"target": e.id, "kind": e.kind})
			if e.hp <= 0.0:
				e.dead = true
				_emit(&"enemy_dead", {"target": e.id, "kind": e.kind})
		else:
			e.state = S_RECOVER
			e.timer = e.def["wall_recover"]
		return
	if e.timer <= 0.0:
		e.state = S_RECOVER
		e.timer = e.def["recover"]


func _enemy_contact(e: Fighter, h: Fighter) -> void:
	var ov: Dictionary = _combat["enemy_hit_overlap"]
	if e.hit_hero or h.dead or h.z > float(ov["max_height"]) or h.state == S_HIT:
		return
	if absf(h.pos.x - e.pos.x) < float(ov["x"]) and absf(h.pos.y - e.pos.y) < float(ov["lane"]):
		e.hit_hero = true
		var dmg: float = e.def["contact_damage"]
		h.hp -= dmg
		damage_taken += dmg
		if h.held != null:
			if h.held.state == S_HELD:
				h.held.state = S_IDLE
			h.held = null
		_emit(&"hero_hit", {"id": h.id, "by": e.kind, "damage": dmg})
		if h.hp <= 0.0:
			h.hp = 0.0
			h.dead = true
			h.state = S_DEAD
			_emit(&"hero_dead", {"id": h.id})
			return
		h.state = S_HIT
		h.timer = _combat["hero_hurt_time"]
		h.vel_x = e.lock.x * float(_combat["hero_hurt_knockback"])
