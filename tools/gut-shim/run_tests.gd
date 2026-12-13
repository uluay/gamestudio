extends SceneTree
## YALNIZCA yerel dogrulama: res://tests altindaki test_*.gd dosyalarini calistirir.

func _init() -> void:
	var files: Array[String] = []
	_collect("res://tests", files)
	files.sort()
	var total := 0
	var failed := 0
	var checks := 0
	for path in files:
		var script: GDScript = load(path)
		if script == null:
			print("YUKLENEMEDI: ", path)
			failed += 1
			continue
		for m in script.get_script_method_list():
			var mname: String = m["name"]
			if not mname.begins_with("test_"):
				continue
			var t: GutTest = script.new()
			t.before_each()
			t.call(mname)
			t.after_each()
			total += 1
			checks += t.checks
			if t.failures.is_empty():
				print("  ok   ", path.get_file(), " :: ", mname)
			else:
				failed += 1
				print("  FAIL ", path.get_file(), " :: ", mname)
				for f in t.failures:
					print("         ", f)
	print("\n%d test, %d kontrol, %d basarisiz" % [total, checks, failed])
	quit(1 if failed > 0 else 0)


func _collect(dir_path: String, out: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for d in dir.get_directories():
		_collect(dir_path + "/" + d, out)
	for f in dir.get_files():
		if f.begins_with("test_") and f.ends_with(".gd"):
			out.append(dir_path + "/" + f)
