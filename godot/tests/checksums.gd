extends SceneTree
## Schreibt die Referenz-Prüfsummen neu (Plan 3.6, S13).
## Aufruf: godot --headless --path godot -s res://tests/checksums.gd
## Nur nach einer gewollten Änderung der Simulation neu schreiben und dann
## auf beiden Systemen (Windows, Linux) die Tests laufen lassen.

const Cases := preload("res://tests/checksum_cases.gd")


func _initialize() -> void:
	var lines := PackedStringArray(["# Referenz-Prüfsummen: Pfad Ticks Prüfsumme (erzeugt mit tests/checksums.gd)"])
	for path in Cases.CASES:
		var r := Cases.run(path)
		lines.append("%s %d %s" % [path, r[1], r[0]])
		print(lines[lines.size() - 1])
	var f := FileAccess.open(Cases.FILE, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	quit(0)
