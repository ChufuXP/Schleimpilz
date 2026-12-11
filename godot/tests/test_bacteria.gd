extends "res://tests/test_case.gd"
## Tests für Bakterien (S12): Bewegung auf freie Felder (F225), Einkreisen und
## Fressen auch an der Wand (F151, F226), Geruch (F227), Aufnahme (F222).

const LevelLoader := preload("res://scripts/sim/level_loader.gd")
const Simulation := preload("res://scripts/sim/simulation.gd")
const SimConfig := preload("res://scripts/sim/sim_config.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")
const StepFood := preload("res://scripts/sim/step_food.gd")
const StepGrowth := preload("res://scripts/sim/step_growth.gd")

const U := SimConfig.UNIT

const MAP := """# Test
name = Bakterien
seed = 1
size = 11 x 7
start = 1, 1
start_b = 24
fruit_min_b = 2000

[walls]
###########
#.........#
#.........#
#.........#
#.........#
#.........#
###########

[objects]
"""


## Leere Karte ohne Startpilz mit den angegebenen Objekten.
func _sim(objects: String) -> Simulation:
	var loader := LevelLoader.new()
	if not loader.parse_text(MAP + objects):
		for e in loader.errors:
			check(false, e)
		return null
	var state := loader.build_state()
	state.biomass.fill(0)
	state.food.fill(0)
	state.energy.fill(0)
	return Simulation.new(state)


func _surround(sim: Simulation, c: int) -> void:
	for d in 6:
		var nb := sim.state.grid.neighbors[c * 6 + d]
		if nb >= 0 and not sim.state.is_wall(nb):
			sim.add_slime(nb, 2 * U, U)
	sim._refresh_slime_cells()


func test_loaded() -> void:
	var sim := _sim("bacteria 5,3\nbacteria 2,2\n")
	if sim == null:
		return
	check_eq(sim.state.bact_cell.size(), 2, "zwei Bakterien")
	check_eq(sim.state.bact_food[0], SimConfig.BACTERIUM_FOOD * U, "Nahrung je Bakterium")
	check_eq(sim.bact_map[sim.state.bact_cell[0]], 1, "Feld als besetzt markiert")


func test_moves_only_to_free_cells() -> void:
	var sim := _sim("bacteria 5,3\n")
	if sim == null:
		return
	var state := sim.state
	var every := SimConfig.ticks(SimConfig.BACTERIUM_MOVE_EVERY)
	var moves := 0
	var last := state.bact_cell[0]
	for t in 30 * every:
		state.tick = t
		StepFood.bacteria(sim)
		var c := state.bact_cell[0]
		if c != last:
			moves += 1
			check(t % every == 0, "zieht nur alle %d Ticks" % every)
			check(state.grid.distance(c, last) == 1, "1 Feld weit")
			check(not state.is_wall(c), "nie auf eine Wand")
			last = c
	check(moves >= 20, "zieht regelmäßig (%d Mal)" % moves)
	check_eq(sim.bact_map.count(1), 1, "genau ein besetztes Feld")


func test_surrounded_is_eaten() -> void:
	var sim := _sim("bacteria 5,3\n")
	if sim == null:
		return
	var state := sim.state
	var c := state.bact_cell[0]
	_surround(sim, c)
	state.tick = 1   # kein Zug-Tick
	StepFood.bacteria(sim)
	check_eq(state.bact_food[0], 0, "eingekreist: gefressen (F151)")
	check_eq(state.food[c], SimConfig.BACTERIUM_FOOD * U, "Nahrung liegt in seinem Feld")
	check(sim.intake, "zählt als Aufnahme (F222)")
	check_eq(sim.bact_map[c], 0, "Feld frei")
	var ok := false
	for e in sim.commands.events:
		if e["text"].begins_with("Bakterium 1 gefressen"):
			ok = true
	check(ok, "Ereignis „Bakterium gefressen“")


func test_wall_counts_as_enclosure() -> void:
	var sim := _sim("bacteria 1,1\n")
	if sim == null:
		return
	var state := sim.state
	var c := state.bact_cell[0]
	var walls := 0
	for d in 6:
		var nb := state.grid.neighbors[c * 6 + d]
		if nb < 0 or state.is_wall(nb):
			walls += 1
	check(walls > 0, "Bakterium steht an der Wand (%d Wandnachbarn)" % walls)
	var corner := c
	_surround(sim, corner)
	state.tick = 1
	StepFood.bacteria(sim)
	check_eq(state.bact_food[0], 0, "an der Wand eingekreist: gefressen (F226)")


func test_one_free_cell_escapes() -> void:
	var sim := _sim("bacteria 5,3\n")
	if sim == null:
		return
	var state := sim.state
	var c := state.bact_cell[0]
	_surround(sim, c)
	var gap := state.grid.neighbors[c * 6 + 0]
	state.biomass[gap] = 0
	sim.remove_slime(gap)
	state.tick = 0   # Zug-Tick
	StepFood.bacteria(sim)
	check(state.bact_food[0] > 0, "mit einer Lücke nicht gefressen")
	check_eq(state.bact_cell[0], gap, "flieht durch die Lücke")


func test_scent_moves_with_bacterium() -> void:
	var sim := _sim("bacteria 5,3\n")
	if sim == null:
		return
	var state := sim.state
	StepFood.update_scent(sim)
	var c := state.bact_cell[0]
	check_eq(state.scent[c], 3 * SimConfig.SCENT_PER_STEP, "Geruch am Bakterium (Reichweite 2, F227)")
	var far := state.grid.index(2, 2)
	check_eq(state.scent[far], 0, "weit weg kein Geruch")
	state.tick = 0
	StepFood.bacteria(sim)
	StepFood.update_scent(sim)
	check_eq(state.scent[state.bact_cell[0]], 3 * SimConfig.SCENT_PER_STEP, "Geruch zieht mit")


func test_growth_avoids_bacterium_cell() -> void:
	var sim := _sim("bacteria 5,3\n")
	if sim == null:
		return
	var state := sim.state
	var c := state.bact_cell[0]
	_surround(sim, c)
	for nb_d in 6:
		var nb := state.grid.neighbors[c * 6 + nb_d]
		state.biomass[nb] = 4 * U
	for _t in 5:
		StepGrowth.growth(sim)
	check_eq(state.biomass[c], 0, "Pilz wächst nicht auf das Bakterium")
