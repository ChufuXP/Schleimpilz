extends RefCounted
## Grundlage für alle Tests (Testfall, `test case`).
## Jede Testdatei `test_*.gd` erbt hiervon. Jede Methode, deren Name mit
## `test_` beginnt, ist ein einzelner Test.

## Fehlermeldungen des gerade laufenden Tests.
var failures: Array[String] = []


## Wird vor jedem einzelnen Test aufgerufen.
func reset() -> void:
	failures.clear()


## Prüft, ob eine Bedingung wahr ist.
func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


## Prüft, ob zwei Werte gleich sind.
func check_eq(actual: Variant, expected: Variant, message: String) -> void:
	if actual != expected:
		failures.append("%s (erwartet: %s, erhalten: %s)" % [message, str(expected), str(actual)])
