extends "res://tests/test_case.gd"
## Tests für Zusammenhalt und Wiederanschluss (S9): getrenntes Netz,
## Hauptteil, Anker, Niederlage.

const LevelLoader := preload("res://scripts/sim/level_loader.gd")
const Simulation := preload("res://scripts/sim/simulation.gd")
const SimConfig := preload("res://scripts/sim/sim_config.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")

const U := SimConfig.UNIT
const ROW := 30


## Leere Freifläche mit einem Strang in Zeile 30, Spalten from..to, je 3 B
## und 3 N Vorrat, damit ein abgetrennter Teil aus eigener Biomasse wachsen kann.
func _line(from: int, to: int) -> Simulation:
	var loader := LevelLoader.new()
	loader.load_file("res://levels/t1_freiflaeche.txt")
	var state := loader.build_state()
	state.biomass.fill(0)
	state.energy.fill(0)
	state.food.fill(0)
	var sim := Simulation.new(state)
	for col in range(from, to + 1):
		var i := state.grid.index(col, ROW)
		sim.add_slime(i, 3 * U, U)
		state.food[i] = 3 * U
	sim.tick()
	return sim


## Entfernt die Felder from..to der Zeile 30 (zählt als abgestorben).
func _cut(sim: Simulation, from: int, to: int) -> void:
	for col in range(from, to + 1):
		var i := sim.state.grid.index(col, ROW)
		sim.state.biomass[i] = 0
		sim.remove_slime(i)


func _main_has(sim: Simulation, col: int) -> bool:
	return sim.state.main_mark[sim.state.grid.index(col, ROW)] == 1


func _has_event(sim: Simulation, text: String) -> bool:
	for e in sim.commands.events:
		if String(e["text"]).begins_with(text):
			return true
	return false


func test_single_net_is_main() -> void:
	var sim := _line(20, 30)
	check_eq(sim.part_count, 1, "ein Teil")
	check(_main_has(sim, 20) and _main_has(sim, 30), "der ganze Strang ist Hauptteil")
	check(not sim.state.lost, "nicht verloren")


func test_cut_makes_two_parts_bigger_is_main() -> void:
	var sim := _line(20, 40)
	_cut(sim, 34, 37)
	sim.tick()
	# Ein frisch gewachsenes Feld neben der Schnittstelle kann ein dritter Teil sein.
	check(sim.part_count >= 2, "mindestens zwei Teile nach dem Zerreißen (%d)" % sim.part_count)
	check(_main_has(sim, 20), "das größere Stück ist Hauptteil (F138)")
	check(not _main_has(sim, 40), "das kleinere Stück ist Nebenteil")
	check(_has_event(sim, "Netz zerrissen"), "Ereignis „Netz zerrissen“")


func test_anchor_makes_smaller_part_main() -> void:
	# F216: Der Teil mit dem Anker ist Hauptteil, auch wenn er kleiner ist.
	var sim := _line(20, 40)
	sim.commands.add(sim.state.tick, "anker", ["40,%d" % ROW])
	sim.tick()
	_cut(sim, 34, 37)
	sim.tick()
	check(sim.part_count >= 2, "mindestens zwei Teile (%d)" % sim.part_count)
	check(_main_has(sim, 40), "der kleinere Teil mit Anker ist Hauptteil")
	check(not _main_has(sim, 20), "der größere Teil ohne Anker ist Nebenteil")


func test_more_anchors_win() -> void:
	# F218: mehrere Anker – der Teil mit den meisten Ankern ist Hauptteil.
	var sim := _line(20, 40)
	sim.mods.get_rate("anchor_count").set_bonus("Test", 200)   # 3 Anker
	for cell in ["20", "40", "39"]:
		sim.commands.add(sim.state.tick, "anker", ["%s,%d" % [cell, ROW]])
	sim.tick()
	_cut(sim, 34, 37)
	sim.tick()
	check(_main_has(sim, 40), "zwei Anker schlagen einen")


func test_side_part_reconnects() -> void:
	var sim := _line(20, 40)
	_cut(sim, 34, 37)
	sim.tick()
	var back := false
	for _t in 40:
		sim.tick()
		if sim.part_count == 1:
			back = true
			break
	check(back, "Nebenteil ist wieder angeschlossen (F138)")
	check(_has_event(sim, "Teile wieder verbunden"), "Ereignis „Teile wieder verbunden“")
	check(not sim.state.lost, "nicht verloren")


func test_main_part_dies_level_lost() -> void:
	var sim := _line(20, 40)
	_cut(sim, 34, 37)
	sim.tick()
	for i in sim.main_cells:   # der ganze Hauptteil stirbt
		sim.state.biomass[i] = 0
		sim.remove_slime(i)
	sim.tick()
	check(sim.state.lost, "Hauptteil gestorben: verloren (F134)")
	check(_has_event(sim, "Hauptteil gestorben"), "Ereignis „Hauptteil gestorben“")


func test_parts_deterministic() -> void:
	var a := _line(20, 40)
	var b := _line(20, 40)
	for sim in [a, b]:
		_cut(sim, 34, 37)
		for _t in 30:
			sim.tick()
	check_eq(a.state.checksum(), b.state.checksum(), "gleiche Prüfsumme")
