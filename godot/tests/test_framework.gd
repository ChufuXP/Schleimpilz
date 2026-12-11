extends "res://tests/test_case.gd"
## Prüft das Testgerüst selbst.


func test_check_records_failures() -> void:
	var probe: RefCounted = load("res://tests/test_case.gd").new()
	probe.check(true, "darf nicht erscheinen")
	probe.check(false, "erwarteter Fehler")
	probe.check_eq(1, 2, "erwarteter Vergleichsfehler")
	check_eq(probe.failures.size(), 2, "Zahl der erfassten Fehler")


func test_integers_are_64_bit() -> void:
	# Die Simulation rechnet nur mit Ganzzahlen (F188); Summen brauchen 64 Bit.
	var big := 9_000_000_000_000
	check_eq(big + 1 - 1, big, "64-Bit-Ganzzahl")
