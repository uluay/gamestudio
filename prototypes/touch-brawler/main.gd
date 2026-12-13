# PROTOTYPE - NOT FOR PRODUCTION
# Question: Does the floating-joystick + 3-button + double-push-dash layout feel playable on a phone?
# Date: 2026-12-13
# Play: touch (or mouse = emulated touch). Keyboard: arrows move, J attack, K jump, L grab, R restart.
extends Node2D

const Sim = preload("res://sim.gd")
const Dash = preload("res://dash_detector.gd")

const JOY_RADIUS := 64.0
const DEADZONE := 12.0
const BUTTONS := {
	"attack": [Vector2(860, 440), 56.0, "SALDIR"],
	"jump": [Vector2(750, 475), 38.0, "ZIPLA"],
	"grab": [Vector2(780, 385), 38.0, "YAKALA"],
}

var sim = Sim.new()
var det = Dash.new()
var clock: float = 0.0
var joy_id: int = -1
var joy_origin: Vector2 = Vector2.ZERO
var joy_pos: Vector2 = Vector2.ZERO
var pend: Dictionary = {"attack": false, "jump": false, "grab": false}
var btn_down: Dictionary = {}
var last_dash_t: float = -10.0


func _ready() -> void:
	_reset()


func _reset() -> void:
	sim = Sim.new()
	sim.spawn("ox", Vector2(560, 360))
	sim.spawn("ox", Vector2(640, 440))
	sim.spawn("ox", Vector2(720, 330))
	sim.spawn("rhino", Vector2(860, 400))


func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		var p: Vector2 = ev.position
		if ev.pressed:
			var hit: bool = false
			for k in BUTTONS:
				if p.distance_to(BUTTONS[k][0]) <= BUTTONS[k][1] * 1.15:
					pend[k] = true
					btn_down[ev.index] = k
					hit = true
			if not hit and p.x < 480.0 and joy_id == -1:
				joy_id = ev.index
				joy_origin = p
				joy_pos = p
		else:
			btn_down.erase(ev.index)
			if ev.index == joy_id:
				joy_id = -1
	elif ev is InputEventScreenDrag:
		if ev.index == joy_id:
			joy_pos = ev.position
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_J:
			pend["attack"] = true
		elif ev.keycode == KEY_K:
			pend["jump"] = true
		elif ev.keycode == KEY_L:
			pend["grab"] = true
		elif ev.keycode == KEY_R:
			_reset()


func _joy_vec() -> Vector2:
	var v: Vector2 = Vector2.ZERO
	if joy_id != -1:
		v = (joy_pos - joy_origin) / JOY_RADIUS
	else:
		v = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if v.length() > 1.0:
		v = v.normalized()
	return v


func _process(delta: float) -> void:
	clock += delta
	var v: Vector2 = _joy_vec()
	var dsh: int = det.update(v, clock)
	if dsh != 0:
		last_dash_t = clock
	var mv: Vector2 = Vector2.ZERO
	var dz: float = DEADZONE / JOY_RADIUS
	if v.length() > dz:
		mv = v.normalized() * ((v.length() - dz) / (1.0 - dz))
	var intent: Dictionary = {
		"move": mv, "dash": dsh,
		"attack": pend["attack"], "jump": pend["jump"], "grab": pend["grab"],
	}
	pend = {"attack": false, "jump": false, "grab": false}
	sim.step(delta, intent)
	if sim.all_dead():
		_reset()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 540), Color(0.12, 0.14, 0.2))
	draw_rect(Rect2(Sim.L - 10, Sim.LANE_T - 40, Sim.R - Sim.L + 20, Sim.LANE_B - Sim.LANE_T + 80), Color(0.2, 0.22, 0.3))
	draw_rect(Rect2(0, Sim.LANE_T - 40, Sim.L - 10, 300), Color(0.5, 0.2, 0.2))
	draw_rect(Rect2(Sim.R + 10, Sim.LANE_T - 40, 40, 300), Color(0.5, 0.2, 0.2))
	var ents: Array = [sim.hero]
	for f in sim.foes:
		if not f.dead:
			ents.append(f)
	ents.sort_custom(func(a, b): return a.pos.y < b.pos.y)
	for e in ents:
		_draw_ent(e)
	# HUD
	draw_string(ThemeDB.fallback_font, Vector2(16, 28), "Bao HP %d   dash: %s" % [sim.hero.hp, "!" if clock - last_dash_t < 0.3 else "-"], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	# joystick
	if joy_id != -1:
		draw_arc(joy_origin, JOY_RADIUS, 0.0, TAU, 32, Color(1, 1, 1, 0.5), 3.0)
		draw_circle(joy_pos if joy_pos.distance_to(joy_origin) <= JOY_RADIUS else joy_origin + (joy_pos - joy_origin).normalized() * JOY_RADIUS, 22.0, Color(1, 1, 1, 0.5))
	# buttons
	for k in BUTTONS:
		var b: Array = BUTTONS[k]
		draw_circle(b[0], b[1], Color(1, 1, 1, 0.18))
		draw_arc(b[0], b[1], 0.0, TAU, 32, Color(1, 1, 1, 0.6), 2.0)
		draw_string(ThemeDB.fallback_font, b[0] + Vector2(-b[1] * 0.7, 5), b[2], HORIZONTAL_ALIGNMENT_CENTER, b[1] * 1.4, 13, Color.WHITE)


func _draw_ent(e) -> void:
	var col: Color = Color(0.3, 0.75, 0.4)
	var size: Vector2 = Vector2(36, 64)
	if e.kind == "ox":
		col = Color(0.65, 0.45, 0.25)
	elif e.kind == "rhino":
		col = Color(0.6, 0.6, 0.65)
		size = Vector2(54, 72)
	if e.st == "tele":
		col = Color(1, 0.9, 0.2)
	elif e.st == "stunned":
		col = Color(0.5, 0.5, 1.0)
	elif e.st == "charge":
		col = col.lightened(0.3)
	var base: Vector2 = Vector2(e.pos.x, e.pos.y - e.z)
	draw_ellipse_shadow(e.pos)
	draw_rect(Rect2(base - Vector2(size.x * 0.5, size.y), size), col)
	draw_rect(Rect2(base + Vector2(e.facing * size.x * 0.5 - 4, -size.y + 12), Vector2(8, 8)), Color.WHITE)
	if e.st == "attack":
		draw_rect(Rect2(base + Vector2(e.facing * 30 - 15, -size.y * 0.6), Vector2(30, 14)), Color(1, 1, 1, 0.8))
	if e.kind != "hero":
		var w: float = size.x * clampf(e.hp / (40.0 if e.kind == "ox" else 80.0), 0.0, 1.0)
		draw_rect(Rect2(base + Vector2(-size.x * 0.5, -size.y - 8), Vector2(w, 4)), Color.RED)


func draw_ellipse_shadow(p: Vector2) -> void:
	draw_circle(p, 16.0, Color(0, 0, 0, 0.35))
