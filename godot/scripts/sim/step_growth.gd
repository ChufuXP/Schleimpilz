extends RefCounted
## Wachstum (`growth`), Tick-Schritt 7 (Simulationsplan Abschnitt 4).
##
## - Kandidaten: begehbare Felder neben dem Pilz, ohne Pilz. Ins Trockene nur
##   mit Lockwolke (F156; Wolken folgen in S8, bis dahin nie). Ebenso Felder
##   mit Schleimspur, die der Pilz vor Kurzem verlassen hat (F214).
## - Die Ausbreitungsrate ist eine Höchstgeschwindigkeit (F158). Sie füllt ein
##   Wachstumsguthaben (`budget`) auf; je volle Einheit darf ein Feld wachsen.
## - Gewählt wird der Kandidat mit der stärksten Spur (Geruch + Spur, F179).
##   Gleichstände entscheidet ein eigener Zufallsstrom (Plan 7).
## - Ein neues Feld bekommt 1 B von dem Nachbar-Pilzfeld mit der meisten
##   Biomasse; dieses muss danach noch die Mindestdicke haben. Fehlt Biomasse,
##   steht die Front still (F158).
## - [V] Das neue Feld bekommt außerdem Nahrung für seine Reserve vom Elternfeld
##   mit, soweit dieses Nahrung hat, damit es im nächsten Tick nicht hungert.
## - [V] Die Pilzfelder hinter den TIPS besten Kandidaten bilden die Front
##   (FLAG_FRONT). Sie bekommen eine höhere Zieldicke, damit der Nachschub
##   dorthin fließt (F136), und gelten nie als ungenutzt.

const SimConfig := preload("res://scripts/sim/sim_config.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")
const StepResources := preload("res://scripts/sim/step_resources.gd")

const UNIT := SimConfig.UNIT
## Guthaben höchstens für so viele Felder [V].
const BUDGET_CAP_CELLS := 3
## Zufallsanteil der Wertung, damit Gleichstände gestreut werden [V].
const TIE_BREAK := 64
## Zahl der Wachstumsspitzen, zu denen der Nachschub fließt [V].
const TIPS := 3
## Zug eines Nahrungsfeldes in Spur-Einheiten [V] (v9: scoreFood).
const FOOD_PULL := 10_000


static func growth(sim) -> void:
	var state: SimState = sim.state
	var biomass := state.biomass
	var flags := state.flags
	var neighbors := state.grid.neighbors
	var front := SimState.FLAG_FRONT

	# Kandidaten und Frontfelder bestimmen (nur Pilzfelder und ihre Nachbarn, F210)
	var candidates := {}
	var cells: PackedInt32Array = sim.slime_cells
	for i in cells:
		flags[i] &= ~front
		var base := i * 6
		for d in 6:
			var nb := neighbors[base + d]
			if nb < 0 or biomass[nb] > 0 or state.is_wall(nb):
				continue
			if state.moisture_of(nb) == SimState.MOISTURE_DRY and not sim.is_lured(nb):
				continue
			if state.residue[nb] > 0 and not sim.is_lured(nb):
				continue   # Schleimspur: nur gelockt (F214)
			candidates[nb] = true
	if candidates.is_empty():
		return

	# Guthaben auffüllen (Rate ohne Wolke, F122; mit Wolke ab S8)
	var rate: int = sim.mods.get_rate("spread_free").global_value
	sim.growth_budget = mini(sim.growth_budget + rate, BUDGET_CAP_CELLS * UNIT)

	var keys: Array = candidates.keys()
	keys.sort()
	var scores := PackedInt64Array()
	scores.resize(keys.size())
	var rng = sim.rng_growth
	for k in keys.size():
		var c: int = keys[k]
		var pull := state.scent[c] + state.trail[c]
		if state.food[c] > 0:
			pull += FOOD_PULL   # Nahrungsfeld selbst: immer zuerst bewachsen [v9]
		scores[k] = pull * TIE_BREAK + rng.next_int(TIE_BREAK)

	# Wachstumsspitzen: die TIPS besten Kandidaten. Ihre Pilz-Nachbarn sind die
	# Front und bekommen den Nachschub (F136) [V].
	var order := range(keys.size())
	order.sort_custom(func(a, b): return scores[a] > scores[b])
	for k in mini(TIPS, order.size()):
		var c: int = keys[order[k]]
		for d in 6:
			var nb := neighbors[c * 6 + d]
			if nb >= 0 and biomass[nb] > 0:
				flags[nb] |= front

	while sim.growth_budget >= UNIT:
		var best := -1
		for k in keys.size():
			if scores[k] >= 0 and (best < 0 or scores[k] > scores[best]):
				best = k
		if best < 0:
			break
		var cell: int = keys[best]
		scores[best] = -1
		var parent := _parent_for(state, cell)
		if parent < 0:
			continue   # kein Nachbar mit genug Biomasse: dieser Kandidat wartet
		_grow(sim, parent, cell)
		sim.growth_budget -= UNIT


## Nachbar-Pilzfeld mit der meisten Biomasse, das nach der Abgabe noch die
## Mindestdicke hat; bei Gleichstand die kleinste Nummer. −1 = keins.
static func _parent_for(state: SimState, cell: int) -> int:
	var best := -1
	var need := SimConfig.MIN_BIOMASS + SimConfig.NEW_CELL_COST
	for d in 6:
		var nb := state.grid.neighbors[cell * 6 + d]
		if nb < 0 or state.biomass[nb] < need:
			continue
		if best < 0 or state.biomass[nb] > state.biomass[best] or (state.biomass[nb] == state.biomass[best] and nb < best):
			best = nb
	return best


static func _grow(sim, parent: int, cell: int) -> void:
	var state: SimState = sim.state
	state.biomass[parent] -= SimConfig.NEW_CELL_COST
	sim.add_slime(cell, SimConfig.NEW_CELL_COST)
	var reserve := StepResources.reserve_of(sim, cell)
	var given := mini(state.food[parent], reserve)
	state.food[parent] -= given
	state.food[cell] += given
	sim.cells_grown += 1
