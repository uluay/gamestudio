extends GutTest


func test_all_data_files_load_and_validate() -> void:
	var data: Dictionary = GameData.load_all()
	assert_false(data.is_empty(), "data files must load")
	assert_eq(GameData.validate(data).size(), 0, str(GameData.validate(data)))


func test_validate_reports_missing_key() -> void:
	var data: Dictionary = GameData.load_all()
	(data["combat"] as Dictionary).erase("gravity")
	var errs: PackedStringArray = GameData.validate(data)
	assert_true(errs.size() > 0)
	assert_string_contains(errs[0], "gravity")


func test_validate_reports_unknown_enemy_in_encounter() -> void:
	var data: Dictionary = GameData.load_all()
	data["encounter_mvp"]["spawns"].append({"kind": "dragon", "x": 1, "y": 1})
	var errs: PackedStringArray = GameData.validate(data)
	assert_true(errs.size() > 0)
	assert_string_contains(errs[0], "dragon")


func test_missing_directory_returns_empty() -> void:
	assert_true(GameData.load_all("res://does_not_exist/").is_empty())
	assert_push_error("GameData: missing file res://does_not_exist/combat.json")
