extends "res://tests/test_case.gd"
## Tests für die Ressourcenkette (S4): fester Pilz ohne Wachstum.

const LevelLoader := preload("res://scripts/sim/level_loader.gd")
const Simulation := preload("res://scripts/sim/simulation.gd")
const SimConfig := preload("res://scripts/sim/sim_config.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")
const StepResources := preload("res://scripts/sim/step_resources.gd")

const U := SimConfig.UNIT


## T1 mit einem Pilzstrang in Zeile 20, der im mittleren Nahrungsvorkommen
## (um Spalte 50) hängt und 16 Felder nach links reicht. Der Startpilz wird
## entfernt, sonst wäre der Strang ein getrennter Teil und wüchse ab S9 zum
## Hauptteil zurück (F138).
const LINE_FROM := 34
const LINE_TO := 52

func _line_sim() -> Simulation:
	var loader := LevelLoader.new()
	loader.load_file("res://levels/t1_freiflaeche.txt")
	var state := loader.build_state()
	state.biomass.fill(0)
	state.energy.fill(0)
	var sim := Simulation.new(state)
	var g := sim.state.grid
	for col in range(LINE_FROM, LINE_TO + 1):
		var i := g.index(col, 20)
		if sim.state.biomass[i] == 0:
			sim.add_slime(i, U, U)   # mit 1 E Startenergie
	sim.tick()   # Liste der Pilzfelder abgleichen
	return sim


func _run(sim: Simulation, ticks: int) -> void:
	for _t in ticks:
		sim.tick()


func test_mass_balance() -> void:
	var sim := _line_sim()
	var before := sim.total_mass()
	for key in sim.totals:
		sim.totals[key] = 0
	_run(sim, 400)
	var t := sim.totals
	var lost: int = t["upkeep"] + t["dry"] + t["recycling_loss"] + t["removed"] + t["died"]
	check_eq(before - sim.total_mass(), lost, "Was verschwindet, ist genau Verbrauch und Verluste")
	check(t["digested"] > 0, "es wurde verdaut")


func test_food_reaches_far_end() -> void:
	# Kürzer als die Wartezeit der erfolglosen Front (v9: 20 Prototyp-Ticks):
	# Solange die Linie steht, wird sie bis zum Ende versorgt.
	var sim := _line_sim()
	var g := sim.state.grid
	_run(sim, 30)
	for col in range(LINE_FROM, LINE_TO + 1):
		var i := g.index(col, 20)
		check(sim.state.biomass[i] > 0, "Feld in Spalte %d lebt" % col)
		check(sim.state.energy[i] > 0, "Feld in Spalte %d hat Energie" % col)
		check(sim.state.flags[i] & SimState.FLAG_RETRACT == 0, "Feld in Spalte %d hungert nicht" % col)
	var far := g.index(LINE_FROM, 20)
	check(sim.state.flow[far] > 0, "Nahrung kommt am fernen Ende an")


func test_dead_end_retracts_to_food() -> void:
	# v9 „Konzentration“: Hängt der Pilz an Nahrung, zieht sich eine Sackgasse
	# ohne Geruch zurück; der Teil an der Nahrung bleibt.
	var sim := _line_sim()
	var g := sim.state.grid
	_run(sim, 600)
	check(sim.state.biomass[g.index(LINE_FROM, 20)] == 0, "fernes Ende ist abgebaut")
	check(sim.state.biomass[g.index(LINE_TO, 20)] > 0, "Feld an der Nahrung lebt")


func test_vein_thickens_near_food() -> void:
	var sim := _line_sim()
	var g := sim.state.grid
	_run(sim, 600)
	var near := g.index(46, 20)
	check(sim.state.flow[near] > 0, "Durchfluss nahe der Nahrung")
	check(sim.state.biomass[near] > U, "Ader nahe der Nahrung ist dicker als 1 B (%d)" % sim.state.biomass[near])


func test_starving_group_shrinks() -> void:
	var loader := LevelLoader.new()
	loader.load_file("res://levels/t1_freiflaeche.txt")
	var state := loader.build_state()
	state.biomass.fill(0)
	state.energy.fill(0)
	var sim := Simulation.new(state)
	var g := state.grid
	for col in range(20, 26):
		sim.add_slime(g.index(col, 30), 2 * U)
	sim.tick()
	var b0 := SimState.total(state.biomass)
	for key in sim.totals:
		sim.totals[key] = 0
	var m0 := sim.total_mass()
	_run(sim, 2000)
	check(SimState.total(state.biomass) < b0, "ohne Nahrung baut der Pilz ab")
	var t := sim.totals
	var lost: int = t["upkeep"] + t["dry"] + t["recycling_loss"] + t["removed"] + t["died"]
	check_eq(m0 - sim.total_mass(), lost, "Mengenbilanz beim Hungern")


func test_local_removability() -> void:
	var loader := LevelLoader.new()
	loader.load_file("res://levels/t1_freiflaeche.txt")
	var state := loader.build_state()
	state.biomass.fill(0)
	var sim := Simulation.new(state)
	var g := state.grid
	var a := g.index(20, 30)
	var b := g.index(21, 30)
	var c := g.index(22, 30)
	for i in [a, b, c]:
		sim.add_slime(i, U)
	check(sim.is_locally_removable(a), "Ende eines Strangs darf weg")
	check(not sim.is_locally_removable(b), "Mitte eines Strangs darf nicht weg")
	# Ring um b schließen: dann darf b weg (Loch statt Trennung)
	for d in 6:
		var nb := g.neighbor(b, d)
		if state.biomass[nb] == 0:
			sim.add_slime(nb, U)
	check(sim.is_locally_removable(b), "Feld mitten in einer Fläche darf weg")


func test_same_run_same_checksum() -> void:
	var a := _line_sim()
	var b := _line_sim()
	for _t in 200:
		a.tick()
		b.tick()
	check_eq(a.state.checksum(), b.state.checksum(), "gleicher Lauf, gleiche Prüfsumme")
