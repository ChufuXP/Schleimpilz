extends "res://tests/test_case.gd"
## Tests für Wachstum, Geruch und Befehle (S5).

const LevelLoader := preload("res://scripts/sim/level_loader.gd")
const Simulation := preload("res://scripts/sim/simulation.gd")
const SimConfig := preload("res://scripts/sim/sim_config.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")
const Commands := preload("res://scripts/sim/commands.gd")

const U := SimConfig.UNIT


func _t1() -> Simulation:
	var loader := LevelLoader.new()
	loader.load_file("res://levels/t1_freiflaeche.txt")
	return Simulation.new(loader.build_state())


## T1 ohne Startpilz, dafür ein kleiner Pilz an `col,row` mit Vorrat.
func _t1_with_blob(col: int, row: int) -> Simulation:
	var loader := LevelLoader.new()
	loader.load_file("res://levels/t1_freiflaeche.txt")
	var state := loader.build_state()
	for i in state.grid.cell_count:
		if state.biomass[i] > 0:
			state.food[i] = 0
			state.biomass[i] = 0
	var sim := Simulation.new(state)
	var center := state.grid.index(col, row)
	sim.add_slime(center, 4 * U)
	state.food[center] = 40 * U
	for d in 6:
		sim.add_slime(state.grid.neighbor(center, d), 3 * U)
	return sim


func test_scent_exists_around_food() -> void:
	var sim := _t1()
	var g := sim.state.grid
	check(sim.food_sources.size() == 2, "zwei Vorkommen in T1 (%d)" % sim.food_sources.size())
	var at_food := g.index(50, 20)
	check(sim.state.scent[at_food] > 0, "Geruch auf dem Vorkommen")
	check(sim.state.scent[g.index(30, 20)] == 0, "kein Geruch weit weg")


func test_grows_into_food() -> void:
	var sim := _t1_with_blob(43, 20)
	var g := sim.state.grid
	var reached := -1
	for t in 400:
		sim.tick()
		if sim.state.biomass[g.index(50, 20)] > 0:
			reached = t
			break
	check(reached >= 0, "Pilz erreicht das Vorkommen innerhalb von 400 Ticks")


func test_no_growth_without_biomass() -> void:
	var loader := LevelLoader.new()
	loader.load_file("res://levels/t1_freiflaeche.txt")
	var state := loader.build_state()
	state.biomass.fill(0)
	state.food.fill(0)
	var sim := Simulation.new(state)
	var c := state.grid.index(20, 30)
	sim.add_slime(c, U, U)
	for _t in 50:
		sim.tick()
	check_eq(sim.cells_grown, 0, "ohne überschüssige Biomasse wächst nichts (F158)")


func test_mass_balance_with_growth() -> void:
	var sim := _t1()
	sim.tick()
	for key in sim.totals:
		sim.totals[key] = 0
	var before := sim.total_mass()
	for _t in 500:
		sim.tick()
	var t := sim.totals
	var lost: int = t["upkeep"] + t["dry"] + t["recycling_loss"] + t["removed"] + t["died"]
	check_eq(before - sim.total_mass(), lost, "Mengenbilanz mit Wachstum")
	check(sim.cells_grown > 0, "es ist etwas gewachsen (%d)" % sim.cells_grown)


func test_same_run_same_checksum() -> void:
	var a := _t1()
	var b := _t1()
	for _t in 500:
		a.tick()
		b.tick()
	check_eq(a.state.checksum(), b.state.checksum(), "gleicher Lauf mit Wachstum, gleiche Prüfsumme")


func test_different_seed_differs() -> void:
	var a := _t1()
	var loader := LevelLoader.new()
	loader.load_file("res://levels/t1_freiflaeche.txt")
	loader.seed_value = 2
	var b := Simulation.new(loader.build_state())
	for _t in 300:
		a.tick()
		b.tick()
	check(a.state.checksum() != b.state.checksum(), "anderer Seed, anderer Ablauf")


func test_command_list_parsing() -> void:
	var c := Commands.new()
	var ok := c.parse_text("level = res://levels/t1_freiflaeche.txt\nseed = 4\nticks = 100\n0 drang hoch\nfalsch\n50 lock 3,4\n")
	check(not ok, "Fehler erkannt")
	check(str(c.errors).contains("Zeile 5"), "Fehler mit Zeilennummer: %s" % str(c.errors))
	check_eq(c.seed_value, 4, "Seed gelesen")
	check_eq(c.queue.size(), 2, "zwei Befehle")


func test_commands_are_reported() -> void:
	var sim := _t1()
	sim.commands.add(2, "vorbereiten", PackedStringArray())
	sim.commands.add(1, "tanzen", PackedStringArray())
	for _t in 4:
		sim.tick()
	check_eq(sim.commands.events.size(), 2, "zwei Ereignisse")
	if sim.commands.events.size() == 2:
		check_eq(sim.commands.events[0]["tick"], 1, "nach Tick sortiert")
		check(sim.commands.events[0]["text"].contains("unbekannter Befehl"), "unbekannter Befehl gemeldet")
		check_eq(sim.commands.events[1]["text"], "Befehl: vorbereiten", "Fruchtung vorbereiten ausgeführt (S11)")
