extends "res://tests/test_case.gd"
## Tests für die Gelände-Wirkungen (S13) am Level T3: hell, dunkel, trocken,
## nass (Konzept v2, 5.2; Plan 5.2).

const LevelLoader := preload("res://scripts/sim/level_loader.gd")
const Simulation := preload("res://scripts/sim/simulation.gd")
const SimConfig := preload("res://scripts/sim/sim_config.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")
const StepResources := preload("res://scripts/sim/step_resources.gd")
const StepGrowth := preload("res://scripts/sim/step_growth.gd")

const U := SimConfig.UNIT
# feine Felder in den Bereichen von T3
const NORMAL := Vector2i(30, 4)
const BRIGHT := Vector2i(10, 6)
const DARK := Vector2i(50, 6)
const DRY := Vector2i(10, 30)
const WET := Vector2i(50, 30)


## T3 ohne Startpilz und ohne Nahrung.
func _t3() -> Simulation:
	var loader := LevelLoader.new()
	loader.load_file("res://levels/t3_gelaende.txt")
	var state := loader.build_state()
	state.biomass.fill(0)
	state.food.fill(0)
	state.energy.fill(0)
	return Simulation.new(state)


func _i(sim: Simulation, p: Vector2i) -> int:
	return sim.state.grid.index(p.x, p.y)


func test_zones_loaded() -> void:
	var sim := _t3()
	var s := sim.state
	check_eq(s.light_of(_i(sim, BRIGHT)), SimState.LIGHT_BRIGHT, "oben links hell")
	check_eq(s.light_of(_i(sim, DARK)), SimState.LIGHT_DARK, "oben rechts dunkel")
	check_eq(s.moisture_of(_i(sim, DRY)), SimState.MOISTURE_DRY, "unten links trocken")
	check_eq(s.moisture_of(_i(sim, WET)), SimState.MOISTURE_WET, "unten rechts nass")
	check_eq(s.terrain_class[_i(sim, NORMAL)], SimState.LIGHT_NORMAL * 3 + SimState.MOISTURE_NORMAL, "Mitte oben normal")


func test_rate_bonuses_by_terrain() -> void:
	var sim := _t3()
	var s := sim.state
	var normal: int = s.terrain_class[_i(sim, NORMAL)]
	var dark: int = s.terrain_class[_i(sim, DARK)]
	var wet: int = s.terrain_class[_i(sim, WET)]
	var bright: int = s.terrain_class[_i(sim, BRIGHT)]
	var m := sim.mods
	check_eq(m.get_rate("conversion").value(dark) * 2, m.get_rate("conversion").value(normal) * 3, "dunkel: Umwandlung +50 %")
	check_eq(m.get_rate("transport").value(wet) * 2, m.get_rate("transport").value(normal) * 3, "nass: Transport +50 %")
	check_eq(m.get_rate("spread").value(wet) * 2, m.get_rate("spread").value(normal) * 3, "nass: Ausbreitung +50 %")
	check_eq(m.get_rate("trail_fade").value(bright), m.get_rate("trail_fade").value(normal) * 2, "hell: Spur verblasst doppelt so schnell")
	check(m.get_rate("trail_dark").value(dark) > 0, "dunkel: Spur wird gestärkt")


func test_bright_costs_energy() -> void:
	var sim := _t3()
	var a := _i(sim, NORMAL)
	var b := _i(sim, BRIGHT)
	for i in [a, b]:
		sim.add_slime(i, 2 * U, 10 * U)
	sim._refresh_slime_cells()
	StepResources.upkeep(sim)
	var spent_normal: int = 10 * U - sim.state.energy[a]
	var spent_bright: int = 10 * U - sim.state.energy[b]
	var bright_class: int = sim.state.terrain_class[b]
	check_eq(spent_bright - spent_normal, sim.mods.get_rate("bright_cost").value(bright_class), "hell: Energie-Aufschlag (F114a)")


func test_dry_loses_biomass() -> void:
	var sim := _t3()
	var d := _i(sim, DRY)
	sim.add_slime(d, 3 * U, 10 * U)
	sim._refresh_slime_cells()
	StepResources.upkeep(sim)
	var loss: int = sim.mods.get_rate("dry_loss").value(sim.state.terrain_class[d])
	check(loss > 0, "Verlust im Trockenen > 0")
	check_eq(sim.state.biomass[d], 3 * U - loss, "trocken: Biomasse geht verloren (F156)")


func _dry_edge(sim: Simulation) -> int:
	var s := sim.state
	for col in range(s.grid.width):
		var i := s.grid.index(col, 30)
		if s.is_wall(i) or s.moisture_of(i) != SimState.MOISTURE_NORMAL:
			continue
		for d in 6:
			var nb := s.grid.neighbors[i * 6 + d]
			if nb >= 0 and s.moisture_of(nb) == SimState.MOISTURE_DRY:
				return i
	return -1


func test_dry_only_when_lured() -> void:
	# Pilzfeld am Rand des trockenen Bereichs: normales Feld in Zeile 30 mit trockenem Nachbarn
	var sim := _t3()
	var s := sim.state
	var edge := _dry_edge(sim)
	check_eq(s.moisture_of(edge), SimState.MOISTURE_NORMAL, "Randfeld normal")
	sim.add_slime(edge, 6 * U, 10 * U)
	sim._refresh_slime_cells()
	sim.growth_budget = 4 * U
	StepGrowth.growth(sim)
	sim._refresh_slime_cells()
	for i in sim.slime_cells:
		check(s.moisture_of(i) != SimState.MOISTURE_DRY, "ohne Lockwolke nicht ins Trockene")
	var sim2 := _t3()
	var edge2 := _dry_edge(sim2)
	sim2.add_slime(edge2, 6 * U, 10 * U)
	sim2.commands.add(0, "lock", PackedStringArray(["20,30"]))
	sim2.tick()
	var dry_cells := 0
	for _t in 20:
		sim2.tick()
	for i in sim2.slime_cells:
		if sim2.state.moisture_of(i) == SimState.MOISTURE_DRY:
			dry_cells += 1
	check(dry_cells > 0, "mit Lockwolke wächst er ins Trockene (%d Felder)" % dry_cells)


func test_wet_growth_is_cheaper() -> void:
	# Gleiches Guthaben: ins Nasse wachsen kostet 1 / 1,5 Feld (F114d) [V]
	var budgets := []
	for p in [Vector2i(30, 30), Vector2i(48, 30)]:
		var sim := _t3()
		var parent := sim.state.grid.index(p.x, p.y)
		sim.add_slime(parent, 6 * U, 10 * U)
		sim._refresh_slime_cells()
		var wet_neighbors := 0
		for d in 6:
			var nb := sim.state.grid.neighbors[parent * 6 + d]
			if sim.state.moisture_of(nb) == SimState.MOISTURE_WET:
				wet_neighbors += 1
		budgets.append([wet_neighbors, sim])
	check_eq(budgets[0][0], 0, "erstes Feld hat keine nassen Nachbarn")
	check_eq(budgets[1][0], 6, "zweites Feld ist ganz von Nässe umgeben")
	var left := []
	for entry in budgets:
		var sim: Simulation = entry[1]
		# Guthaben so setzen, dass nach dem Auffüllen genau 1 Feld möglich ist
		sim.growth_budget = U - sim.mods.get_rate("spread_free").global_value
		StepGrowth.growth(sim)
		left.append(sim.growth_budget)
	check_eq(left[0], 0, "normal: ein Feld kostet das ganze Guthaben")
	check(left[1] > 0, "nass: es bleibt Guthaben übrig (%d)" % left[1])
