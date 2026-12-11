extends "res://tests/test_case.gd"
## Test-Level mit Lösung als Befehlsliste (Plan 9.2, Abschluss S8):
## T2 Labyrinth und T5 Steg müssen per Befehlsliste lösbar sein.

const Commands := preload("res://scripts/sim/commands.gd")
const LevelLoader := preload("res://scripts/sim/level_loader.gd")
const Simulation := preload("res://scripts/sim/simulation.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")


## Lädt Befehlsliste und Level und gibt die Simulation zurück (noch nicht gelaufen).
func _load(path: String) -> Simulation:
	var cmds := Commands.new()
	if not cmds.parse_text(FileAccess.get_file_as_string(path), path):
		for e in cmds.errors:
			check(false, e)
		return null
	var loader := LevelLoader.new()
	if not loader.load_file(cmds.level_path):
		for e in loader.errors:
			check(false, e)
		return null
	loader.seed_value = cmds.seed_value
	var sim := Simulation.new(loader.build_state())
	sim.commands = cmds
	return sim


func _rejected(sim: Simulation) -> int:
	var n := 0
	for e in sim.commands.events:
		if e["text"].contains("abgelehnt"):
			n += 1
	return n


func test_t2_solution_reaches_goal() -> void:
	var sim := _load("res://levels/t2_loesung.txt")
	if sim == null:
		return
	var goal := sim.state.grid.index(55, 35)
	var reached := -1
	for t in sim.commands.ticks:
		sim.tick()
		if sim.state.biomass[goal] > 0:
			reached = t
			break
	check(reached >= 0, "Pilz erreicht das Ziel im Labyrinth")
	check_eq(_rejected(sim), 0, "kein Befehl abgelehnt")


func test_t5_solution_moves_over_bridge() -> void:
	var sim := _load("res://levels/t5_loesung.txt")
	if sim == null:
		return
	for _t in sim.commands.ticks:
		sim.tick()
	var g := sim.state.grid
	var anchor := g.index(52, 20)
	check(sim.state.biomass[anchor] > 0, "Ankerfeld lebt")
	var left := 0
	for i in sim.slime_cells:
		if g.col_of(i) < 21:
			left += 1
	check_eq(left, 0, "Startraum ist geräumt")
	check(sim.slime_cells.size() > 20, "Pilz lebt im neuen Raum (%d Felder)" % sim.slime_cells.size())
	check_eq(_rejected(sim), 0, "kein Befehl abgelehnt")
