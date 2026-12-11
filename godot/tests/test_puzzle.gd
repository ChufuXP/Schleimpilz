extends "res://tests/test_case.gd"
## Tests für Türen und Schalter (S10): Stromkreis-Tür (F172, F173, B4),
## Schalter-Tür mit einmaligen Schaltern (F124c, F219, F220), Level-Prüfung.

const LevelLoader := preload("res://scripts/sim/level_loader.gd")
const Simulation := preload("res://scripts/sim/simulation.gd")
const SimConfig := preload("res://scripts/sim/sim_config.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")
const StepPuzzle := preload("res://scripts/sim/step_puzzle.gd")

const U := SimConfig.UNIT

const MAP := """# Test
name = Tür
seed = 1
size = 9 x 5
start = 1, 2
start_b = 24
fruit_min_b = 2000

[walls]
#########
#...D...#
#...D...#
#...D...#
#########

[objects]
"""


func _sim(objects: String, keep_food := false) -> Simulation:
	var loader := LevelLoader.new()
	if not loader.parse_text(MAP + objects):
		for e in loader.errors:
			check(false, e)
		return null
	var state := loader.build_state()
	state.biomass.fill(0)
	if not keep_food:
		state.food.fill(0)
	else:   # Startvorrat links der Tür entfernen, nur Level-Vorkommen bleiben
		for i in state.grid.cell_count:
			if state.grid.col_of(i) < 8:
				state.food[i] = 0
	state.energy.fill(0)
	return Simulation.new(state)


func _errors(objects: String) -> String:
	var loader := LevelLoader.new()
	loader.parse_text(MAP + objects)
	return " | ".join(loader.errors)


func _add(sim: Simulation, col: int, row: int) -> void:
	sim.add_slime(sim.state.grid.index(col, row), 2 * U)


func _remove(sim: Simulation, col: int, row: int) -> void:
	var i := sim.state.grid.index(col, row)
	sim.state.biomass[i] = 0
	sim.remove_slime(i)


## Schritt 9 allein, ohne den Rest des Ticks.
func _step(sim: Simulation) -> void:
	sim._refresh_slime_cells()
	StepPuzzle.step(sim)
	sim._refresh_slime_cells()


func _texts(sim: Simulation) -> PackedStringArray:
	var out := PackedStringArray()
	for e in sim.commands.events:
		out.append(e["text"])
	return out


func test_circuit_door_opens_and_closes() -> void:
	var sim := _sim("door 1 felder 4,1 4,2 4,3 a 2,1 b 2,3\n")
	if sim == null:
		return
	var state := sim.state
	var g := state.grid
	var door_cell := g.index(8, 4)
	check(state.is_wall(door_cell), "Tür ist anfangs zu (Wand)")
	# Strang von A (2,1 → fein 5,2) nach B (2,3 → fein 5,6)
	for row in range(2, 7):
		_add(sim, 5, row)
	_step(sim)
	check_eq(state.door_open[0], 1, "A und B verbunden: Tür auf (F172)")
	check(not state.is_wall(door_cell), "Türfeld ist begehbar")
	# Pilz wächst in die Tür
	_add(sim, 6, 4)
	_add(sim, 7, 4)
	_add(sim, 8, 4)
	_step(sim)
	# Strang unterbrechen
	_remove(sim, 5, 3)
	var before := SimState.total(state.biomass)
	_step(sim)
	check_eq(state.door_open[0], 0, "Stromkreis unterbrochen: Tür zu (F173)")
	check(state.is_wall(door_cell), "Türfeld ist wieder Wand")
	check_eq(state.biomass[door_cell], 0, "kein Pilz mehr in der Tür")
	check_eq(SimState.total(state.biomass), before, "Biomasse der Tür ging an die Nachbarn (B4)")
	check(state.biomass[g.index(7, 4)] > 2 * U, "Nachbarfeld hat die Biomasse bekommen")
	var texts := _texts(sim)
	check("Tür 1 auf" in texts and "Tür 1 zu" in texts, "Ereignisse Tür auf und zu")


func test_switch_fires_once_after_leaving() -> void:
	var sim := _sim("door 1 felder 4,1 4,2 4,3\nswitch 2,1 door 1 open\nswitch 2,3 door 1 close\n")
	if sim == null:
		return
	var state := sim.state
	_add(sim, 5, 2)
	_step(sim)
	check_eq(state.switch_state[0], 1, "Schalter 1 berührt")
	check_eq(state.door_open[0], 0, "nur Berühren schaltet noch nicht (F124c)")
	_remove(sim, 5, 2)
	_step(sim)
	check_eq(state.switch_state[0], 2, "Schalter 1 ausgelöst und verbraucht")
	check_eq(state.door_open[0], 1, "Schalter 1 öffnet die Tür")
	_add(sim, 5, 2)
	_step(sim)
	_remove(sim, 5, 2)
	_step(sim)
	check_eq(state.door_open[0], 1, "verbrauchter Schalter wirkt nicht mehr (F220)")
	_add(sim, 5, 6)
	_step(sim)
	_remove(sim, 5, 6)
	_step(sim)
	check_eq(state.door_open[0], 0, "Schalter 2 schließt die Tür dauerhaft")
	var fired := 0
	for t in _texts(sim):
		if t.begins_with("Schalter 1 ausgelöst"):
			fired += 1
	check_eq(fired, 1, "Schalter 1 löst genau einmal aus")


func test_switch_door_can_start_open() -> void:
	var sim := _sim("door 1 felder 4,1 4,2 4,3 offen\n")
	if sim == null:
		return
	check_eq(sim.state.door_open[0], 1, "Schalter-Tür startet offen")
	check(not sim.state.is_wall(sim.state.grid.index(8, 4)), "Türfeld begehbar")


func test_closed_door_blocks_scent() -> void:
	var sim := _sim("door 1 felder 4,1 4,2 4,3 offen\nfood 5,1 300\nfood 5,2 300\nfood 5,3 300\nswitch 2,1 door 1 close\n", true)
	if sim == null:
		return
	var state := sim.state
	var left := state.grid.index(7, 4)   # links der Tür, Riechweite 6 feine Felder
	var open_scent := state.scent[left]
	_add(sim, 5, 2)
	_step(sim)
	_remove(sim, 5, 2)
	_step(sim)
	check_eq(state.door_open[0], 0, "Tür zu")
	check(open_scent > 0, "bei offener Tür riecht man das Vorkommen links (%d)" % open_scent)
	check_eq(state.scent[left], 0, "bei geschlossener Tür kein Geruch links")


func test_level_errors() -> void:
	check(_errors("door 1 felder 4,1 4,2 4,3 a 2,1\n").contains("braucht a und b"), "Stromkreis-Tür ohne b")
	check(_errors("door 1 felder 4,1 4,2\n").contains("gehört zu keiner door-Zeile"), "D ohne Tür")
	check(_errors("door 1 felder 4,1 4,2 4,3 a 2,1 b 2,3\nswitch 6,2 door 1 open\n").contains("Stromkreis-Tür"), "Schalter auf Stromkreis-Tür")
	check(_errors("door 1 felder 4,1 4,2 4,3\nswitch 6,2 door 2 open\n").contains("gibt es nicht"), "Schalter auf fehlende Tür")
	check(_errors("door 1 felder 4,1 4,2 4,3\nswitch 6,2 door 1 toggle\n").contains("open|close"), "umschalten gibt es nicht (F220)")
	check(_errors("door 1 felder 3,1 4,2 4,3 4,1\n").contains("kein D"), "Türfeld ohne D")
