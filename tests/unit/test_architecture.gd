extends GutTest
## ADR-0001: src/core must not depend on engine input, scene tree or global randomness.

const FORBIDDEN := [
	"\\bInput\\b", "InputEvent", "get_tree", "get_viewport", "DisplayServer",
	"\\bNode\\b", "\\bNode2D\\b", "\\bNode3D\\b", "\\brandf\\(", "\\brandi\\(", "\\brandomize\\(",
	"\\bOS\\.", "preload\\(\"res://src/(gameplay|ui)",
]


func _core_files() -> PackedStringArray:
	var out := PackedStringArray()
	var dir := DirAccess.open("res://src/core")
	if dir == null:
		return out
	for f in dir.get_files():
		if f.ends_with(".gd"):
			out.append("res://src/core/" + f)
	return out


func test_core_has_no_forbidden_engine_dependencies() -> void:
	var files: PackedStringArray = _core_files()
	assert_gt(files.size(), 5, "core files found")
	for pattern in FORBIDDEN:
		var re := RegEx.create_from_string(pattern)
		for path in files:
			for line in FileAccess.get_file_as_string(path).split("\n"):
				var code: String = line.split("#")[0]
				assert_null(re.search(code), "%s must not match %s: %s" % [path, pattern, line])


func test_core_does_not_reference_prototypes() -> void:
	for path in _core_files():
		assert_false("prototypes/" in FileAccess.get_file_as_string(path), path)
