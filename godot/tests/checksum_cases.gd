extends RefCounted
## Fälle für die Referenz-Prüfsummen (S13: Prüfsumme Windows = Linux, Plan 3.6).
## Jeder Fall: ein Level ohne Befehle (feste Tickzahl) oder eine Befehlsliste.
## `tests/checksums.gd` schreibt die Werte nach `tests/pruefsummen.txt`,
## `test_checksums.gd` vergleicht sie.

const Commands := preload("res://scripts/sim/commands.gd")
const LevelLoader := preload("res://scripts/sim/level_loader.gd")
const Simulation := preload("res://scripts/sim/simulation.gd")

const FILE := "res://tests/pruefsummen.txt"
const LEVEL_TICKS := 300

const CASES := [
	"res://levels/t1_freiflaeche.txt",
	"res://levels/t3_gelaende.txt",
	"res://levels/t8_prototyp_level1.txt",
	"res://levels/t2_loesung.txt",
	"res://levels/t4_loesung.txt",
	"res://levels/t5_loesung.txt",
	"res://levels/t6_loesung.txt",
	"res://levels/t7_loesung.txt",
]


## Lässt einen Fall laufen. Rückgabe: [Prüfsumme, Ticks] oder [Fehlertext, -1].
static func run(path: String) -> Array:
	var text := FileAccess.get_file_as_string(path)
	var cmds := Commands.new()
	var level := path
	var ticks := LEVEL_TICKS
	if text.contains("level ="):
		if not cmds.parse_text(text, path):
			return [" ".join(cmds.errors), -1]
		level = cmds.level_path
		ticks = cmds.ticks
	var loader := LevelLoader.new()
	if not loader.load_file(level):
		return [" ".join(loader.errors), -1]
	if text.contains("level ="):
		loader.seed_value = cmds.seed_value
	var sim := Simulation.new(loader.build_state())
	sim.commands = cmds
	for _t in ticks:
		sim.tick()
	return [sim.state.checksum(), ticks]


## Gespeicherte Werte: Pfad → Prüfsumme.
static func load_reference() -> Dictionary:
	var result := {}
	if not FileAccess.file_exists(FILE):
		return result
	for line in FileAccess.get_file_as_string(FILE).split("\n", false):
		if line.begins_with("#"):
			continue
		var parts := line.split(" ", false)
		if parts.size() >= 2:
			result[parts[0]] = parts[parts.size() - 1]
	return result
