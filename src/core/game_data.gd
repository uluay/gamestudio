class_name GameData
extends RefCounted
## Loads and validates the external gameplay data (assets/data/*.json).
## No gameplay value is hardcoded in code; see docs/architecture/adr-0001.

const DEFAULT_DIR := "res://assets/data/"
const FILES: Array[String] = ["combat", "heroes", "enemies", "input", "encounter_mvp"]


## Loads every data file into one dictionary keyed by file name.
## Returns an empty dictionary (and logs errors) if any file is unreadable.
static func load_all(dir: String = DEFAULT_DIR) -> Dictionary:
	var out: Dictionary = {}
	for name in FILES:
		var parsed: Variant = _read_json(dir + name + ".json")
		if parsed == null:
			return {}
		out[name] = parsed
	return out


## Returns human readable problems in [param data]; empty array means valid.
static func validate(data: Dictionary) -> PackedStringArray:
	var errs := PackedStringArray()
	for name in FILES:
		if not data.has(name):
			errs.append("missing data file: %s" % name)
	if not errs.is_empty():
		return errs
	var combat: Dictionary = data["combat"]
	for key in ["tick_rate", "arena", "gravity", "lane_tolerance", "grab", "thrown", "wall_slam",
			"hero_hurt_time", "hero_hurt_knockback", "enemy_hit_overlap"]:
		if not combat.has(key):
			errs.append("combat.json: missing '%s'" % key)
	for hero_id in data["heroes"]:
		var h: Dictionary = data["heroes"][hero_id]
		for key in ["max_hp", "walk_speed", "depth_speed", "jump_velocity", "dash", "combo",
				"recovery_after_stage", "recovery_after_combo", "air_attack"]:
			if not h.has(key):
				errs.append("heroes.json[%s]: missing '%s'" % [hero_id, key])
		if h.has("combo") and (h["combo"] as Array).is_empty():
			errs.append("heroes.json[%s]: combo is empty" % hero_id)
	for enemy_id in data["enemies"]:
		var e: Dictionary = data["enemies"][enemy_id]
		for key in ["max_hp", "armored", "walk_speed", "depth_speed", "aggro_range", "telegraph",
				"charge_speed", "charge_duration", "contact_damage", "recover", "wall_recover",
				"wall_stun", "wall_self_damage", "cooldown", "hurt_time"]:
			if not e.has(key):
				errs.append("enemies.json[%s]: missing '%s'" % [enemy_id, key])
	for spawn in data["encounter_mvp"].get("spawns", []):
		if not data["enemies"].has(spawn.get("kind", "")):
			errs.append("encounter_mvp.json: unknown enemy kind '%s'" % spawn.get("kind", ""))
	return errs


static func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("GameData: missing file %s" % path)
		return null
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed == null:
		push_error("GameData: invalid JSON in %s" % path)
	return parsed
