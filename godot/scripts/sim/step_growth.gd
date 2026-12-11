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
## Höchstens so viele Kandidaten je Tick prüfen [V] (Leistung: ohne Grenze
## wird bei fehlender Biomasse jeder Kandidat durchsucht).
const MAX_TRIES := 8
## Wandern: Felder je Tick, die hinten abgebaut werden (v9: 2 je Prototyp-Tick).
const MIGRATE_PER_TICK := 1
## Zug eines Nahrungsfeldes in Spur-Einheiten [V] (v9: scoreFood).
const FOOD_PULL := 10_000


static var _cand_map := PackedByteArray()

static func growth(sim) -> void:
	var state: SimState = sim.state
	var biomass := state.biomass
	var flags := state.flags
	var neighbors := state.grid.neighbors
	var terrain := state.terrain
	var residue := state.residue
	var lure := state.lure
	var repel := state.repel
	var bact: PackedByteArray = sim.bact_map
	var lured := false
	var front := SimState.FLAG_FRONT
	var wall := SimState.TERRAIN_WALL
	var moist_mask := 3 << SimState.MOISTURE_SHIFT
	var dry_bits := SimState.MOISTURE_DRY << SimState.MOISTURE_SHIFT
	var n := state.grid.cell_count
	if _cand_map.size() != n:
		_cand_map.resize(n)
		_cand_map.fill(0)

	# Kandidaten und Frontfelder bestimmen (nur Pilzfelder und ihre Nachbarn, F210)
	var keys := PackedInt32Array()
	var cells: PackedInt32Array = sim.slime_cells
	for i in cells:
		flags[i] &= ~front
		if lure[i] > 0:
			lured = true
		var base := i * 6
		for d in 6:
			var nb := neighbors[base + d]
			if nb < 0 or _cand_map[nb] or biomass[nb] > 0 or terrain[nb] & wall or bact[nb]:
				continue   # Bakterium: Feld besetzt (F225) [V]
			if (terrain[nb] & moist_mask == dry_bits or residue[nb] > 0) and lure[nb] == 0:
				continue   # trocken (F156) oder Schleimspur (F214): nur gelockt
			if repel[nb]:
				continue   # Abschreckwolke: nicht hinein [v9]
			_cand_map[nb] = 1
			keys.append(nb)
	for c in keys:
		_cand_map[c] = 0
	if keys.is_empty():
		return

	# Guthaben auffüllen
	# Ausbreitung: mit Wolke volle Rate, ohne Wolke verringert (F122). Gilt, wenn
	# ein Pilzfeld in der Lockwolke liegt (nur Teile in Reichweite folgen ihr).
	var spread_rate = sim.mods.get_rate("spread" if lured else "spread_free")
	var rate: int = spread_rate.global_value
	var by_class: PackedInt64Array = spread_rate.by_class
	sim.growth_budget = mini(sim.growth_budget + rate, BUDGET_CAP_CELLS * UNIT)

	keys.sort()
	var count := keys.size()
	var scores := PackedInt64Array()
	scores.resize(count)
	var rng = sim.rng_growth
	var scent := state.scent
	var trail := state.trail
	var food := state.food
	for k in count:
		var c := keys[k]
		var pull := scent[c] + trail[c] + lure[c]
		if food[c] > 0:
			pull += FOOD_PULL   # Nahrungsfeld selbst: immer zuerst bewachsen [v9]
		scores[k] = pull * TIE_BREAK + rng.next_int(TIE_BREAK)

	# Wachstumsspitzen: die TIPS besten Kandidaten (bei Gleichstand der erste).
	# Ihre Pilz-Nachbarn sind die Front und bekommen den Nachschub (F136) [V].
	var chosen := PackedInt32Array()
	for _t in mini(TIPS, count):
		var best := -1
		for k in count:
			if k in chosen:
				continue
			if best < 0 or scores[k] > scores[best]:
				best = k
		chosen.append(best)
		var c := keys[best]
		for d in 6:
			var nb := neighbors[c * 6 + d]
			if nb >= 0 and biomass[nb] > 0:
				flags[nb] |= front

	var tries := 0
	var blocked := false
	while sim.growth_budget >= UNIT and tries < MAX_TRIES:
		tries += 1
		var best := -1
		for k in count:
			if scores[k] >= 0 and (best < 0 or scores[k] > scores[best]):
				best = k
		if best < 0:
			break
		var cell := keys[best]
		scores[best] = -1
		var parent := _parent_for(state, cell)
		if parent < 0:
			blocked = true
			continue   # kein Nachbar mit genug Biomasse: dieser Kandidat wartet
		_grow(sim, parent, cell)
		# Geländebonus (nass +50 %, F114d): ein Feld kostet dort entsprechend weniger [V]
		sim.growth_budget -= UNIT * rate / maxi(1, by_class[state.terrain_class[cell]])
		blocked = false
	if blocked and not sim.fed:
		_migrate(sim)


## Wandern (F158, v9): Steht die Front still, weil Biomasse fehlt, und hängt
## der Pilz nicht an Nahrung („ohne Nahrung wandert der Pilz“), werden hinten Randfelder
## abgebaut; ihre Nahrung fließt nach vorn. Hinten = am weitesten von der
## Front entfernt (Weg durch den Pilz). Höchstens MIGRATE_PER_TICK Felder je
## Tick; nie Ankerfelder, Vorkommen, Felder mit Durchfluss oder Felder,
## deren Abbau das Netz zerteilen würde.
static func _migrate(sim) -> void:
	var state: SimState = sim.state
	var biomass := state.biomass
	var flags := state.flags
	var neighbors := state.grid.neighbors
	var still := PackedInt32Array()
	for i in sim.migrate_cells:
		if biomass[i] > 0:
			still.append(i)
	sim.migrate_cells = still
	var dist := {}
	var queue := PackedInt32Array()
	for i in sim.slime_cells:
		if flags[i] & SimState.FLAG_FRONT:
			dist[i] = 0
			queue.append(i)
	if queue.is_empty():
		return
	var k := 0
	while k < queue.size():
		var i := queue[k]
		k += 1
		for d in 6:
			var nb := neighbors[i * 6 + d]
			if nb >= 0 and biomass[nb] > 0 and not dist.has(nb):
				dist[nb] = int(dist[i]) + 1
				queue.append(nb)
	var skip := SimState.FLAG_FRONT | SimState.FLAG_DEPOSIT | SimState.FLAG_ANCHOR | SimState.FLAG_MIGRATE
	var marked := 0
	# Breitensuche-Reihenfolge rückwärts = weiteste zuerst
	for idx in range(queue.size() - 1, -1, -1):
		if marked >= MIGRATE_PER_TICK:
			break
		var i := queue[idx]
		if flags[i] & skip or state.flow[i] >= 2 * StepResources.IDLE_FLOW:
			continue
		if not _is_edge(state, i) or not sim.is_locally_removable(i):
			continue
		flags[i] |= SimState.FLAG_MIGRATE
		sim.migrate_cells.append(i)
		marked += 1


static func _is_edge(state: SimState, i: int) -> bool:
	for d in 6:
		var nb := state.grid.neighbors[i * 6 + d]
		if nb >= 0 and state.biomass[nb] == 0 and not state.is_wall(nb):
			return true
	return false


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
