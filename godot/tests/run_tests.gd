extends SceneTree
## Startet alle Tests ohne Fenster.
## Aufruf: godot --headless --path godot -s res://tests/run_tests.gd
## Rückgabewert: 0 = alle bestanden, 1 = mindestens ein Test fehlgeschlagen.
##
## Auch Skriptfehler zählen als Fehler: Ein eigener Logger (`ErrorCounter`)
## zählt jede Fehlermeldung von Godot während eines Tests.

const TEST_DIR := "res://tests/"


class ErrorCounter extends Logger:
	var count := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String,
			_rationale: String, _editor_notify: bool, _error_type: int,
			_script_backtraces: Array[ScriptBacktrace]) -> void:
		count += 1

	func _log_message(_message: String, _error: bool) -> void:
		pass


func _initialize() -> void:
	var errors := ErrorCounter.new()
	OS.add_logger(errors)
	var total := 0
	var failed := 0
	for file in _test_files():
		var before_load := errors.count
		var script: GDScript = load(TEST_DIR + file)
		if script == null or not script.can_instantiate() or errors.count > before_load:
			total += 1
			failed += 1
			print("  FEHLER  %s :: Datei lässt sich nicht laden (Skriptfehler, siehe oben)" % file)
			continue
		var suite: RefCounted = script.new()
		for method in script.get_script_method_list():
			var test_name: String = method.name
			if not test_name.begins_with("test_"):
				continue
			total += 1
			suite.reset()
			var before := errors.count
			suite.call(test_name)
			if errors.count > before:
				suite.failures.append("%d Skriptfehler während des Tests (siehe oben)" % (errors.count - before))
			if suite.failures.is_empty():
				print("  ok      %s :: %s" % [file, test_name])
			else:
				failed += 1
				print("  FEHLER  %s :: %s" % [file, test_name])
				for message in suite.failures:
					print("          - " + message)
	OS.remove_logger(errors)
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
