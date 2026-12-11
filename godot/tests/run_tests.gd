extends SceneTree
## Startet alle Tests ohne Fenster.
## Aufruf: godot --headless --path godot -s res://tests/run_tests.gd
## Rückgabewert: 0 = alle bestanden, 1 = mindestens ein Test fehlgeschlagen.

const TEST_DIR := "res://tests/"


func _initialize() -> void:
	var total := 0
	var failed := 0
	for file in _test_files():
		var script: GDScript = load(TEST_DIR + file)
		var suite: RefCounted = script.new()
		for method in script.get_script_method_list():
			var test_name: String = method.name
			if not test_name.begins_with("test_"):
				continue
			total += 1
			suite.reset()
			suite.call(test_name)
			if suite.failures.is_empty():
				print("  ok      %s :: %s" % [file, test_name])
			else:
				failed += 1
				print("  FEHLER  %s :: %s" % [file, test_name])
				for message in suite.failures:
					print("          - " + message)
	print("")
	if failed == 0:
		print("%d Tests, bestanden" % total)
	else:
		print("%d Tests, %d fehlgeschlagen" % [total, failed])
	quit(0 if failed == 0 else 1)


## Alle Dateien `test_*.gd` im Testordner, alphabetisch sortiert.
func _test_files() -> PackedStringArray:
	var result := PackedStringArray()
	for file in DirAccess.get_files_at(TEST_DIR):
		if file.begins_with("test_") and file.ends_with(".gd") and file != "test_case.gd":
			result.append(file)
	result.sort()
	return result
