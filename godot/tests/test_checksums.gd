extends "res://tests/test_case.gd"
## Referenz-Prüfsummen (S13): Alle Test-Level laufen, und jede Prüfsumme stimmt
## mit `tests/pruefsummen.txt` überein. Die Datei stammt von Linux; stimmen die
## Werte unter Windows, ist „Prüfsumme Windows = Linux“ erfüllt (Plan 3.6).

const Cases := preload("res://tests/checksum_cases.gd")


func test_reference_checksums() -> void:
	var reference := Cases.load_reference()
	check(not reference.is_empty(), "tests/pruefsummen.txt vorhanden")
	for path in Cases.CASES:
		var r := Cases.run(path)
		check(r[1] >= 0, "%s läuft (%s)" % [path, r[0] if r[1] < 0 else "ok"])
		check_eq(r[0], reference.get(path, "fehlt"), "Prüfsumme %s" % path.get_file())
