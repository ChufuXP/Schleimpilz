extends "res://tests/test_case.gd"
## Tests für die Werkzeuge (S8): Lockwolke, Abschreckwolke, Anker,
## Expansionsdrang, Happen.

const LevelLoader := preload("res://scripts/sim/level_loader.gd")
const Simulation := preload("res://scripts/sim/simulation.gd")
const SimConfig := preload("res://scripts/sim/sim_config.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")

const U := SimConfig.UNIT


func _t1() -> Simulation:
	var loader := LevelLoader.new()
	loader.load_file("res://levels/t1_freiflaeche.txt")
	return Simulation.new(loader.build_state())


func _cmd(sim: Simulation, text: String) -> void:
	var parts := text.split(" ", false)
	sim.commands.add(sim.state.tick, parts[0], parts.slice(1))


func _max_col(sim: Simulation) -> int:
	var m := -1
	for i in sim.slime_cells:
		m = maxi(m, sim.state.grid.col_of(i))
	return m


func _last_event(sim: Simulation) -> String:
	var ev := sim.commands.events
	return ev[ev.size() - 1]["text"] if not ev.is_empty() else ""


func test_lure_pulls_growth() -> void:
	var sim := _t1()
	var before := _max_col(sim)
	_cmd(sim, "lock 19,20")
	for _t in 250:
		sim.tick()
	check(sim.is_lured(sim.state.grid.index(19, 20)), "Mitte der Wolke ist gelockt")
	check(_max_col(sim) >= before + 6, "Pilz wächst zur Lockwolke (Spalte %d → %d)" % [before, _max_col(sim)])


func test_lure_count_limited() -> void:
	var sim := _t1()
	_cmd(sim, "lock 19,20")
	_cmd(sim, "lock 12,12")
	sim.tick()
	check_eq(sim.state.lure_center.size(), 1, "nur eine Lockwolke (F119a)")
	check(_last_event(sim).contains("abgelehnt"), "zweite Wolke abgelehnt")
	_cmd(sim, "lock_weg 1")
	sim.tick()
	check_eq(sim.state.lure_center.size(), 0, "Wolke entfernt")
	check(not sim.is_lured(sim.state.grid.index(19, 20)), "nicht mehr gelockt")


func test_cloud_fades_and_expires() -> void:
	var sim := _t1()
	_cmd(sim, "lock 19,20")
	sim.tick()
	var center := sim.state.grid.index(19, 20)
	var strong := sim.state.lure[center]
	for _t in 100:
		sim.tick()
	check(sim.state.lure[center] < strong, "Wolke wird schwächer (F119b)")
	var duration: int = sim.mods.get_rate("lure_duration").global_value
	for _t in duration:
		sim.tick()
	check_eq(sim.state.lure_center.size(), 0, "Wolke verflogen")
	check_eq(sim.state.lure[center], 0, "keine Lockstärke mehr")


func test_cloud_does_not_pass_walls() -> void:
	var sim := _t1()
	_cmd(sim, "lock 2,2")
	sim.tick()
	var g := sim.state.grid
	check_eq(sim.state.lure[g.index(0, 0)], 0, "Wand bekommt keine Lockstärke")


func test_repel_retracts() -> void:
	var sim := _t1()
	for _t in 60:
		sim.tick()
	var g := sim.state.grid
	var start := sim.state.start_cell
	var cells_before := sim.slime_cells.size()
	_cmd(sim, "abschreck %d,%d" % [g.col_of(start), g.row_of(start)])
	for _t in 80:
		sim.tick()
	check(sim.slime_cells.size() < cells_before, "Pilz baut in der Abschreckwolke ab (%d → %d)" % [cells_before, sim.slime_cells.size()])


func test_anchor_holds_cell() -> void:
	var sim := _t1()
	sim.tick()
	var g := sim.state.grid
	var start := sim.state.start_cell
	_cmd(sim, "anker %d,%d" % [g.col_of(start), g.row_of(start)])
	_cmd(sim, "abschreck %d,%d" % [g.col_of(start), g.row_of(start)])
	for _t in 120:
		sim.tick()
	check(sim.state.biomass[start] > 0, "Ankerfeld bleibt trotz Abschreckwolke (F120a)")
	check(sim.state.flags[start] & SimState.FLAG_ANCHOR != 0, "Ankerfeld markiert")


func test_anchor_only_on_slime() -> void:
	var sim := _t1()
	_cmd(sim, "anker 40,30")
	sim.tick()
	check_eq(sim.state.anchors.size(), 0, "kein Anker auf leerem Feld")


func test_drive_switches_after_transition() -> void:
	var sim := _t1()
	var base: int = sim.mods.get_rate("spread_free").global_value
	_cmd(sim, "drang hoch")
	sim.tick()
	check_eq(sim.mods.get_rate("spread_free").global_value, base, "wirkt noch nicht sofort (F130b)")
	for _t in SimConfig.ticks(SimConfig.DRIVE_TRANSITION):
		sim.tick()
	check(sim.mods.get_rate("spread_free").global_value > base, "wirkt nach der Übergangszeit")
	check(sim.mods.get_rate("upkeep").breakdown().contains("Expansionsdrang"), "Grundverbrauch zeigt den Bonus")


func test_snack_is_picked_up() -> void:
	var loader := LevelLoader.new()
	loader.load_file("res://levels/t1_freiflaeche.txt")
	var state := loader.build_state()
	var g := state.grid
	var cell := g.index(g.col_of(state.start_cell) + 1, g.row_of(state.start_cell))
	state.item_cell.append(cell)
	state.item_kind.append("snack")
	state.item_value.append(50)
	var sim := Simulation.new(state)
	var food_before := SimState.total(state.food)
	for _t in 3:
		sim.tick()
	check_eq(state.item_value[0], 0, "Happen aufgebraucht (F169)")
	check(SimState.total(state.food) + SimState.total(state.energy) > food_before, "Nahrung kam hinzu")


func test_unknown_item_rejected() -> void:
	var loader := LevelLoader.new()
	var text := FileAccess.get_file_as_string("res://levels/t1_freiflaeche.txt") + "item schatz 5,5\n"
	check(not loader.parse_text(text), "unbekannte Fundstück-Art wird abgelehnt")
