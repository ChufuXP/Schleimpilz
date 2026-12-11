extends RefCounted
## Türen und Schalter (`puzzle`), Tick-Schritt 9.
## Simulationsplan Abschnitt 4, Konzept v2 F124, F124c, F172, F173, B4, F219, F220.
##
## - Schalter (F220): löst aus, wenn der Pilz sein Feld berührt und wieder ganz
##   verlassen hat (F124c), einmalig; danach verbraucht. Er öffnet oder schließt
##   eine Schalter-Tür dauerhaft.
## - Stromkreis-Tür (F172): offen, solange ein zusammenhängendes Stück Pilz ein
##   Feld von A und ein Feld von B berührt. Sonst zu.
## - Schließt eine Tür, wird sie zur Wand. Biomasse und Nahrung der Pilzfelder in
##   der Tür gehen an die Pilz-Nachbarn außerhalb der Tür (B4) [V: zu gleichen
##   Teilen, Rest an das Feld mit der kleinsten Nummer]. Energie geht verloren
##   (F110). Ohne Pilz-Nachbarn stirbt das Feld. Anker in der Tür entfallen [V].

const SimConfig := preload("res://scripts/sim/sim_config.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")
const StepFood := preload("res://scripts/sim/step_food.gd")


static func step(sim) -> void:
	var state: SimState = sim.state
	if state.door_id.is_empty():
		return
	var changed := false
	# Schalter (F124c, F220)
	for s in state.switch_state.size():
		var st: int = state.switch_state[s]
		if st == 2:
			continue
		var touched := false
		for i in state.switch_cells[s]:
			if state.biomass[i] > 0:
				touched = true
				break
		if st == 0 and touched:
			state.switch_state[s] = 1
			sim.commands.event(state.tick, "Schalter %d berührt" % (s + 1))
		elif st == 1 and not touched:
			state.switch_state[s] = 2
			var k: int = state.switch_door[s]
			var open: bool = state.switch_opens[s] == 1
			sim.commands.event(state.tick, "Schalter %d ausgelöst: Tür %d %s" % [s + 1, state.door_id[k], "öffnet" if open else "schließt"])
			if (state.door_open[k] == 1) != open:
				_switch_door(sim, k, open)
				changed = true
	# Stromkreis-Türen (F172, F173): nur neu prüfen, wenn sich etwas geändert hat
	if changed or sim.net_version != sim.circuit_version:
		for k in state.door_id.size():
			if state.door_circuit[k] == 0:
				continue
			var connected := _connected(sim, state.door_a[k], state.door_b[k])
			if connected != (state.door_open[k] == 1):
				_switch_door(sim, k, connected)
				changed = true
		sim.circuit_version = sim.net_version
	if changed:
		walls_changed(sim)


## Öffnet oder schließt Tür `k` (F173, B4).
static func _switch_door(sim, k: int, open: bool) -> void:
	var state: SimState = sim.state
	if not open:
		_clear_door_cells(sim, state.door_cells[k])
	state.set_door(k, open)
	sim.commands.event(state.tick, "Tür %d %s" % [state.door_id[k], "auf" if open else "zu"])


## Räumt die Pilzfelder in einer schließenden Tür (B4).
static func _clear_door_cells(sim, cells: PackedInt32Array) -> void:
	var state: SimState = sim.state
	var in_door := {}
	for i in cells:
		in_door[i] = true
	var neighbors := state.grid.neighbors
	for i in cells:
		state.trail[i] = 0
		state.residue[i] = 0
		var a := state.anchors.find(i)
		if a >= 0:
			state.anchors.remove_at(a)
			state.flags[i] &= ~SimState.FLAG_ANCHOR
			sim.anchors_dirty = true
			sim.anchors_changed_for_parts = true
			sim.commands.event(state.tick, "Anker in der Tür entfällt")
		if state.biomass[i] <= 0:
			continue
		var targets := PackedInt32Array()
		for d in 6:
			var nb := neighbors[i * 6 + d]
			if nb >= 0 and state.biomass[nb] > 0 and not in_door.has(nb):
				targets.append(nb)
		if not targets.is_empty():
			targets.sort()
			for values in [state.biomass, state.food]:
				var total: int = values[i]
				@warning_ignore("integer_division")
				var share: int = total / targets.size()
				for t in targets:
					values[t] += share
				values[targets[0]] += total - share * targets.size()
				values[i] = 0
		sim.remove_slime(i)
		state.residue[i] = 0


## Verbindet ein zusammenhängendes Stück Pilz ein Feld aus `a` mit einem aus `b`?
static func _connected(sim, a: PackedInt32Array, b: PackedInt32Array) -> bool:
	var state: SimState = sim.state
	var biomass := state.biomass
	var targets := {}
	for i in b:
		if biomass[i] > 0:
			targets[i] = true
	if targets.is_empty():
		return false
	var seen := {}
	var queue := PackedInt32Array()
	for i in a:
		if biomass[i] > 0:
			if targets.has(i):
				return true
			seen[i] = true
			queue.append(i)
	var neighbors := state.grid.neighbors
	var k := 0
	while k < queue.size():
		var i := queue[k]
		k += 1
		for d in 6:
			var nb := neighbors[i * 6 + d]
			if nb >= 0 and biomass[nb] > 0 and not seen.has(nb):
				if targets.has(nb):
					return true
				seen[nb] = true
				queue.append(nb)
	return false


## Nach einer Türänderung: Geruch, Wolken und Wege neu berechnen.
static func walls_changed(sim) -> void:
	var state: SimState = sim.state
	for src in sim.food_sources:
		StepFood.recompute_scent(state, src)
	StepFood.update_scent(sim, true)
	sim.update_clouds()
	sim.reconnect_dist_valid = false
	sim.mark_slime_dirty()
