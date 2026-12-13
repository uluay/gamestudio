class_name ArenaView
extends Node3D
## Presentation of a BattleSim: placeholder 3D boxes, ortho camera, light.
## Read-only with respect to the simulation. Mapping: sim x -> world X,
## sim y (lane depth) -> world Z, sim z (height) -> world Y, scale 0.01.

const SCALE := 0.01
const CAMERA_MARGIN := 0.3
const HERO_SIZE := Vector3(0.45, 0.9, 0.3)
const OX_SIZE := Vector3(0.5, 0.8, 0.35)
const RHINO_SIZE := Vector3(0.8, 1.0, 0.45)

var _sim: BattleSim
var _views: Dictionary = {}
var _slash: MeshInstance3D
var _ring: MeshInstance3D
var _camera: Camera3D
var _world: Node3D
var _arena: Dictionary
var _special_radius: float = 0.0


## Builds the static scene (floor, walls, light, camera) for the arena in [param combat].
func build(combat: Dictionary) -> void:
	_arena = combat["arena"]
	var left: float = float(_arena["left"]) * SCALE
	var right: float = float(_arena["right"]) * SCALE
	var top: float = float(_arena["lane_top"]) * SCALE
	var bottom: float = float(_arena["lane_bottom"]) * SCALE
	var depth: float = bottom - top + 1.2
	var mid_z: float = (top + bottom) * 0.5

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.09, 0.1, 0.15)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.85)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -25.0, 0.0)
	sun.light_energy = 0.9
	add_child(sun)

	_world = Node3D.new()
	add_child(_world)
	_add_box(_world, Vector3((left + right) * 0.5, -0.05, mid_z), Vector3(right - left + 0.4, 0.1, depth), Color(0.22, 0.24, 0.32))
	_add_box(_world, Vector3(left - 0.1, 0.5, mid_z), Vector3(0.2, 1.0, depth), Color(0.5, 0.2, 0.2))
	_add_box(_world, Vector3(right + 0.1, 0.5, mid_z), Vector3(0.2, 1.0, depth), Color(0.5, 0.2, 0.2))

	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	var width: float = CameraRules.visible_width_for_arena(left, right, CAMERA_MARGIN)
	_camera.size = width
	var cx: float = CameraRules.camera_x_for_arena(left, CAMERA_MARGIN, width)
	add_child(_camera)
	_camera.look_at_from_position(Vector3(cx, 5.5, mid_z + 6.5), Vector3(cx, 0.2, mid_z), Vector3.UP)
	_camera.current = true

	_slash = _add_box(self, Vector3.ZERO, Vector3(0.45, 0.2, 0.3), Color(1, 1, 1))
	_slash.visible = false
	var ring := CylinderMesh.new()
	ring.top_radius = 1.0
	ring.bottom_radius = 1.0
	ring.height = 0.05
	_ring = MeshInstance3D.new()
	_ring.mesh = ring
	_ring.material_override = _flat_material(Color(1.0, 0.9, 0.4, 0.45), true)
	_ring.visible = false
	add_child(_ring)


## Binds the view to [param sim], discarding views of a previous battle.
func bind(sim: BattleSim, hero_defs: Dictionary) -> void:
	for id in _views:
		_views[id]["root"].queue_free()
	_views.clear()
	_sim = sim
	_special_radius = 0.0
	for h in sim.heroes:
		var sp: Dictionary = hero_defs[String(h.kind)].get("special", {})
		_special_radius = maxf(_special_radius, float(sp.get("radius", 0.0)))


## Copies the simulation state onto the scene. Call once per rendered frame.
func update_view() -> void:
	_slash.visible = false
	_ring.visible = false
	for h in _sim.heroes:
		_sync(h)
	for e in _sim.enemies:
		_sync(e)


func _sync(f: Fighter) -> void:
	if not _views.has(f.id):
		_views[f.id] = _make_view(f)
	var v: Dictionary = _views[f.id]
	var root: Node3D = v["root"]
	root.visible = not f.dead
	if f.dead:
		return
	root.position = Vector3(f.pos.x * SCALE, f.z * SCALE, f.pos.y * SCALE)
	var nose: Node3D = v["nose"]
	nose.position.x = f.facing * (v["size"] as Vector3).x * 0.5
	(v["mat"] as StandardMaterial3D).albedo_color = _state_color(f, v["base"])
	if not f.is_hero:
		var bar: Node3D = v["bar"]
		bar.scale.x = maxf(0.001, f.hp / f.max_hp)
	elif f.state == BattleSim.S_ATTACK and f.hit_done:
		var st: Dictionary = f.def["combo"][f.stage - 1]
		if f.timer < float(st["hit_time"]) + 0.12:
			_slash.visible = true
			_slash.global_position = root.global_position + Vector3(f.facing * 0.5, 0.5, 0.0)
	elif f.state == BattleSim.S_SPECIAL and f.hit_done and _special_radius > 0.0:
		_ring.visible = true
		_ring.scale = Vector3(_special_radius * SCALE, 1.0, _special_radius * SCALE)
		_ring.global_position = root.global_position + Vector3(0.0, 0.03, 0.0)


func _state_color(f: Fighter, base: Color) -> Color:
	match f.state:
		BattleSim.S_TELE:
			return Color(1.0, 0.9, 0.2)
		BattleSim.S_STUNNED:
			return Color(0.5, 0.5, 1.0)
		BattleSim.S_CHARGE:
			return base.lightened(0.3)
		BattleSim.S_HIT:
			return Color(1.0, 0.45, 0.45)
		BattleSim.S_HELD, BattleSim.S_THROWN:
			return base.darkened(0.35)
	return base


func _make_view(f: Fighter) -> Dictionary:
	var size: Vector3 = HERO_SIZE
	var base := Color(0.3, 0.75, 0.4)
	if not f.is_hero:
		size = OX_SIZE if f.kind == &"ox" else RHINO_SIZE
		base = Color(0.65, 0.45, 0.25) if f.kind == &"ox" else Color(0.6, 0.6, 0.65)
	var root := Node3D.new()
	_world.add_child(root)
	var mat := _flat_material(base, false)
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	body.mesh = bm
	body.material_override = mat
	body.position.y = size.y * 0.5
	root.add_child(body)
	var nose := _add_box(root, Vector3(0.0, size.y * 0.8, 0.0), Vector3(0.1, 0.1, 0.1), Color.WHITE)
	var shadow := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = size.x * 0.6
	cyl.bottom_radius = size.x * 0.6
	cyl.height = 0.01
	shadow.mesh = cyl
	shadow.material_override = _flat_material(Color(0, 0, 0, 0.4), true)
	shadow.position.y = 0.01
	root.add_child(shadow)
	var view: Dictionary = {"root": root, "mat": mat, "nose": nose, "size": size, "base": base}
	if not f.is_hero:
		var bar_root := Node3D.new()
		bar_root.position = Vector3(0.0, size.y + 0.15, 0.0)
		root.add_child(bar_root)
		_add_box(bar_root, Vector3.ZERO, Vector3(0.5, 0.05, 0.05), Color(0.9, 0.1, 0.1))
		view["bar"] = bar_root
	# The shadow stays on the ground while the body jumps.
	return view


func _add_box(parent: Node, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _flat_material(color, false)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _flat_material(color: Color, transparent: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
