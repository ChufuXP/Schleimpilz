extends "res://tests/test_case.gd"
## Test-Level mit Lösung als Befehlsliste (Plan 9.2, Abschluss S8):
## T2 Labyrinth, T5 Steg (S8), T6 Tür und Schalter (S10), T4 Lichtung (S11) und
## T7 Bakterien (S12)
## müssen per Befehlsliste lösbar bzw. gewinnbar sein.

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


func test_t6_solution_doors_and_switches() -> void:
	var sim := _load("res://levels/t6_loesung.txt")
	if sim == null:
		return
	var goal := sim.state.grid.index(52, 20)
	var reached := -1
	for t in sim.commands.ticks:
		sim.tick()
		if reached < 0 and sim.state.biomass[goal] > 0:
			reached = t
	var texts := PackedStringArray()
	for e in sim.commands.events:
		texts.append(e["text"])
	check(reached >= 0, "Pilz erreicht das Ziel hinter beiden Türen")
	check("Tür 1 auf" in texts, "Stromkreis-Tür 1 öffnet (A und B verbunden)")
	check("Schalter 1 ausgelöst: Tür 2 öffnet" in texts, "Schalter 1 öffnet Tür 2")
	check("Tür 2 auf" in texts, "Tür 2 ist aufgegangen")
	check(not "Schalter 2 berührt" in texts, "Schalter 2 nie berührt")
	check(sim.state.biomass[goal] > 0, "Ankerfeld am Ziel lebt am Ende")
	check(not sim.state.lost, "nicht verloren")
	check_eq(_rejected(sim), 0, "kein Befehl abgelehnt")


func test_t4_solution_wins() -> void:
	var sim := _load("res://levels/t4_loesung.txt")
	if sim == null:
		return
	for _t in sim.commands.ticks:
		sim.tick()
	var texts := PackedStringArray()
	for e in sim.commands.events:
		texts.append(e["text"])
	check("Fruchten möglich" in texts, "Fruchten wurde möglich")
	check_eq(sim.state.result, SimState.RESULT_WON, "T4 gewonnen (Phase %s)" % sim.state.phase())
	check(sim.state.stars >= 1, "mindestens 1 Stern (%d)" % sim.state.stars)
	check_eq(_rejected(sim), 0, "kein Befehl abgelehnt")


func test_t7_solution_eats_all_bacteria() -> void:
	var sim := _load("res://levels/t7_loesung.txt")
	if sim == null:
		return
	for _t in sim.commands.ticks:
		sim.tick()
	var eaten := 0
	for e in sim.commands.events:
		if e["text"].begins_with("Bakterium") and e["text"].contains("gefressen"):
			eaten += 1
	check_eq(eaten, 3, "alle drei Bakterien gefressen")
	for k in sim.state.bact_food.size():
		check_eq(sim.state.bact_food[k], 0, "Bakterium %d ist weg" % (k + 1))
	check_eq(_rejected(sim), 0, "kein Befehl abgelehnt")
