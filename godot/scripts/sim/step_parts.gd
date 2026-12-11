extends RefCounted
## Zusammenhalt (`parts`), Tick-Schritt 10 (Teil) und Wiederanschluss.
## Simulationsplan Abschnitt 4, Konzept v2 F134, F138, F154, F198, F216, F218.
##
## - Teile (`parts`): zusammenhängende Pilzfelder, neu bestimmt, wenn sich das
##   Netz geändert hat.
## - Hauptteil (`main part`): Gibt es Teile mit Anker, ist es der Teil mit den
##   meisten Ankern, bei Gleichstand der mit der meisten Biomasse (F216, F218).
##   Sonst wird er beim Zerreißen bestimmt: unter den Stücken des bisherigen
##   Hauptteils das mit der meisten Biomasse (F138, F198) [V: zwischen zwei
##   Zerreißen bleibt der Hauptteil derselbe, auch wenn ein anderer Teil wächst].
## - Bleibt vom bisherigen Hauptteil nichts übrig, ist das Level verloren (F134).
## - Wiederanschluss (F138): Jeder andere Teil wächst auf kürzestem Weg (um
##   Wände, nicht durch Abschreckwolken) zum Hauptteil zurück, 1 Feld je Tick,
##   aus eigener Biomasse [V]. Schleimspur hält ihn dabei nicht auf [V].
##   Fehlt Biomasse, wandert der Teil (hinten abbauen, F158).

const SimConfig := preload("res://scripts/sim/sim_config.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")
const StepResourcesRef := preload("res://scripts/sim/step_resources.gd")

const UNIT := SimConfig.UNIT


static func update(sim) -> void:
	var state: SimState = sim.state
	if sim.net_version == sim.parts_version and not sim.anchors_changed_for_parts:
		return
	sim.parts_version = sim.net_version
	sim.anchors_changed_for_parts = false
	var n: int = state.grid.cell_count
	if sim.part_of.size() != n:
		sim.part_of.resize(n)
		sim.part_of.fill(-1)
	var part_of: PackedInt32Array = sim.part_of
	var cells: PackedInt32Array = sim.slime_cells
	for i in sim.part_cells_flat:
		part_of[i] = -1
	var neighbors := state.grid.neighbors
	var biomass := state.biomass
	var flags := state.flags
	var parts: Array = []   # je Teil: {cells, biomass, anchors, overlap}
	for start in cells:
		if part_of[start] >= 0:
			continue
		var id := parts.size()
		var list := PackedInt32Array([start])
		part_of[start] = id
		var k := 0
		var b := 0
		var anchors := 0
		var overlap := 0
		while k < list.size():
			var i := list[k]
			k += 1
			b += biomass[i]
			if flags[i] & SimState.FLAG_ANCHOR:
				anchors += 1
			if state.main_mark[i]:
				overlap += 1
			for d in 6:
				var nb := neighbors[i * 6 + d]
				if nb >= 0 and biomass[nb] > 0 and part_of[nb] < 0:
					part_of[nb] = id
					list.append(nb)
		parts.append({"cells": list, "biomass": b, "anchors": anchors, "overlap": overlap})
	sim.part_cells_flat = cells.duplicate()
	var had_main: bool = sim.main_part >= 0 or _any_mark(sim)
	# Hauptteil wählen
	var main := -1
	for id in parts.size():
		var p: Dictionary = parts[id]
		if p["anchors"] > 0 and (main < 0 or _better_anchored(p, parts[main])):
			main = id
	if main < 0:
		for id in parts.size():
			var p: Dictionary = parts[id]
			if had_main and p["overlap"] == 0:
				continue
			if main < 0 or p["biomass"] > parts[main]["biomass"]:
				main = id
	var old_count: int = sim.part_count
	sim.part_count = parts.size()
	sim.parts = parts
	# Markierung neu setzen
	for i in sim.main_cells:
		state.main_mark[i] = 0
	sim.main_cells = PackedInt32Array()
	sim.main_part = main
	if main >= 0:
		sim.main_cells = parts[main]["cells"]
		for i in sim.main_cells:
			state.main_mark[i] = 1
	elif had_main and not state.lost:
		state.lost = true
		sim.commands.event(state.tick, "Hauptteil gestorben: Level verloren (F134)")
	if parts.size() > old_count and parts.size() > 1:
		sim.commands.event(state.tick, "Netz zerrissen: %d Teile, Hauptteil %d Felder" % [parts.size(), sim.main_cells.size()])
	elif parts.size() < old_count and old_count > 1:
		sim.commands.event(state.tick, "Teile wieder verbunden: %d Teil(e)" % parts.size())
	sim.reconnect_dist_valid = false


static func _better_anchored(a: Dictionary, b: Dictionary) -> bool:
	if a["anchors"] != b["anchors"]:
		return a["anchors"] > b["anchors"]
	return a["biomass"] > b["biomass"]


static func _any_mark(sim) -> bool:
	return not sim.main_cells.is_empty()


## Weg von jedem begehbaren Feld zum Hauptteil (um Wände und Abschreckwolken).
static func _reconnect_distances(sim) -> void:
	var state: SimState = sim.state
	var n: int = state.grid.cell_count
	if sim.reconnect_dist.size() != n:
		sim.reconnect_dist.resize(n)
	var dist: PackedInt32Array = sim.reconnect_dist
	dist.fill(-1)
	var queue := PackedInt32Array()
	for i in sim.main_cells:
		dist[i] = 0
		queue.append(i)
	var neighbors := state.grid.neighbors
	var k := 0
	while k < queue.size():
		var i := queue[k]
		k += 1
		for d in 6:
			var nb := neighbors[i * 6 + d]
			if nb >= 0 and dist[nb] < 0 and not state.is_wall(nb) and state.repel[nb] == 0:
				dist[nb] = dist[i] + 1
				queue.append(nb)
	sim.reconnect_dist_valid = true


## Wiederanschluss (F138): jeder Nebenteil wächst 1 Feld zum Hauptteil.
static func reconnect(sim) -> void:
	if sim.part_count < 2 or sim.main_part < 0:
		return
	var state: SimState = sim.state
	if not sim.reconnect_dist_valid:
		_reconnect_distances(sim)
	var dist: PackedInt32Array = sim.reconnect_dist
	var neighbors := state.grid.neighbors
	var biomass := state.biomass
	var terrain := state.terrain
	var moist_mask := 3 << SimState.MOISTURE_SHIFT
	var dry_bits := SimState.MOISTURE_DRY << SimState.MOISTURE_SHIFT
	var need := SimConfig.MIN_BIOMASS + SimConfig.NEW_CELL_COST
	for id in sim.parts.size():
		if id == sim.main_part:
			continue
		var cells: PackedInt32Array = sim.parts[id]["cells"]
		# bester Kandidat: freies Nachbarfeld mit kürzestem Weg zum Hauptteil
		var best := -1
		for i in cells:
			for d in 6:
				var nb := neighbors[i * 6 + d]
				if nb < 0 or biomass[nb] > 0 or dist[nb] < 0 or sim.bact_map[nb]:
					continue
				if terrain[nb] & moist_mask == dry_bits and state.lure[nb] == 0:
					continue   # ins Trockene nur gelockt (F156)
				if best < 0 or dist[nb] < dist[best] or (dist[nb] == dist[best] and nb < best):
					best = nb
		if best < 0:
			continue   # kein Weg (z. B. Tür zu): der Teil lebt weiter (F173)
		# Elternfeld: Nachbar im Teil mit der meisten Biomasse, mindestens 2 B
		var parent := -1
		for d in 6:
			var nb := neighbors[best * 6 + d]
			if nb >= 0 and biomass[nb] > 0 and sim.part_of[nb] == id:
				state.flags[nb] |= SimState.FLAG_FRONT   # Nachschub dorthin (F136)
				if biomass[nb] >= need and (parent < 0 or biomass[nb] > biomass[parent]):
					parent = nb
		if parent >= 0:
			biomass[parent] -= SimConfig.NEW_CELL_COST
			sim.add_slime(best, SimConfig.NEW_CELL_COST)
			var given := mini(state.food[parent], StepResourcesRef.reserve_of(sim, best))
			state.food[parent] -= given
			state.food[best] += given
			sim.cells_grown += 1
		else:
			_migrate_part(sim, cells, best)


## Wandern eines Nebenteils (F158): das Feld am weitesten vom Kandidaten abbauen.
static func _migrate_part(sim, cells: PackedInt32Array, toward: int) -> void:
	var state: SimState = sim.state
	var skip := SimState.FLAG_FRONT | SimState.FLAG_DEPOSIT | SimState.FLAG_ANCHOR | SimState.FLAG_MIGRATE
	var far := -1
	var far_d := -1
	for i in cells:
		if state.flags[i] & skip:
			continue
		var d: int = state.grid.distance(i, toward)
		if d > far_d and sim.is_locally_removable(i):
			far = i
			far_d = d
	if far >= 0:
		state.flags[far] |= SimState.FLAG_MIGRATE
		sim.migrate_cells.append(far)

