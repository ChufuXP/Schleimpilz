extends RefCounted
## Werkzeuge (`tools`), Simulationsplan Abschnitt 4, Schritt 8, und Befehle
## aus Abschnitt 10.1.
##
## - Lockwolke (F117–F119): breitet sich wie Geruch nur durch begehbare Felder
##   aus, Reichweite als Weg (F118). Zur Mitte hin stärker, verfliegt linear
##   über ihre Dauer [V]. Wirkt nur auf Pilzteile in Reichweite.
## - Abschreckwolke (F168, F199): gleiche Ausbreitung; Pilzfelder darin werden
##   abgebaut, auch mit Durchfluss; kein Wachstum hinein [v9]; Spur dort 0 [V].
## - Anker (F120): hält sein Feld; der Pilz hält eine Verbindung vom dicksten
##   Feld seines Teils zum Anker [V] (FLAG_ANCHOR_LINK). Anker und Verbindung
##   werden nie abgebaut, nur ausgedünnt (minimale Dicke erlaubt, F120b).
## - Expansionsdrang (F122, F130): Stufe wirkt nach der Übergangszeit.
## - Happen (F169): berührt der Pilz das Feld, kommt die Nahrung einmal hinzu.

const SimConfig := preload("res://scripts/sim/sim_config.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")

const UNIT := SimConfig.UNIT
## Lockstärke je Feld näher an der Mitte, in Spur-Einheiten [V]; deutlich
## stärker als Geruch (SCENT_PER_STEP), damit Locken Vorrang hat (v9).
const LURE_PER_STEP := 1_000
const DRIVE_NAMES := ["niedrig", "mittel", "hoch"]


# --- Befehle -----------------------------------------------------------------------

## Führt einen Werkzeug-Befehl aus. Rückgabe: leer = ausgeführt, sonst Grund.
static func execute(sim, name: String, args: PackedStringArray) -> String:
	var state: SimState = sim.state
	match name:
		"lock", "abschreck":
			var cell := _cell_arg(state, args[0])
			if cell < 0:
				return "Feld „%s“ liegt außerhalb der Karte" % args[0]
			if state.is_wall(cell):
				return "Feld ist eine Wand"
			var lure := name == "lock"
			var centers := state.lure_center if lure else state.repel_center
			var limit: int = sim.mods.get_rate("lure_count" if lure else "repel_count").global_value
			if centers.size() >= limit:
				return "schon %d von %d Wolken gesetzt" % [centers.size(), limit]
			if lure:
				state.lure_center.append(cell)
				state.lure_age.append(0)
			else:
				state.repel_center.append(cell)
				state.repel_age.append(0)
			update_clouds(sim)
		"lock_weg", "abschreck_weg":
			var lure := name == "lock_weg"
			var centers := state.lure_center if lure else state.repel_center
			var k := _number_arg(args[0], centers.size())
			if k < 0:
				return "keine Wolke Nummer %s" % args[0]
			_remove_cloud(state, lure, k)
			update_clouds(sim)
		"anker":
			var cell := _cell_arg(state, args[0])
			if cell < 0:
				return "Feld „%s“ liegt außerhalb der Karte" % args[0]
			if not state.is_slime(cell):
				return "Anker nur auf ein Pilzfeld [V]"
			if cell in state.anchors:
				return "dort ist schon ein Anker"
			var limit: int = sim.mods.get_rate("anchor_count").global_value
			if state.anchors.size() >= limit:
				return "schon %d von %d Ankern gesetzt" % [state.anchors.size(), limit]
			state.anchors.append(cell)
			sim.anchors_dirty = true
		"anker_weg":
			var k := _number_arg(args[0], state.anchors.size())
			if k < 0:
				return "kein Anker Nummer %s" % args[0]
			state.anchors.remove_at(k)
			sim.anchors_dirty = true
		"drang":
			var level := DRIVE_NAMES.find(args[0])
			if level < 0:
				return "Stufe muss niedrig, mittel oder hoch sein"
			state.drive_pending = level
			state.drive_switch_tick = state.tick + SimConfig.ticks(SimConfig.DRIVE_TRANSITION)
		_:
			return "kein Werkzeug-Befehl"
	return ""


## „x,y“ (fein) → Feldnummer, −1 = ungültig.
static func _cell_arg(state: SimState, text: String) -> int:
	var parts := text.split(",")
	if parts.size() != 2 or not parts[0].strip_edges().is_valid_int() or not parts[1].strip_edges().is_valid_int():
		return -1
	var col := parts[0].strip_edges().to_int()
	var row := parts[1].strip_edges().to_int()
	if not state.grid.in_bounds(col, row):
		return -1
	return state.grid.index(col, row)


## Nummer ab 1 → Index, −1 = ungültig.
static func _number_arg(text: String, count: int) -> int:
	if not text.is_valid_int():
		return -1
	var k := text.to_int() - 1
	return k if k >= 0 and k < count else -1


static func _remove_cloud(state: SimState, lure: bool, k: int) -> void:
	if lure:
		state.lure_center.remove_at(k)
		state.lure_age.remove_at(k)
	else:
		state.repel_center.remove_at(k)
		state.repel_age.remove_at(k)


# --- Schritt 8 ---------------------------------------------------------------------

static func step(sim) -> void:
	var state: SimState = sim.state
	# Wolken altern und verfliegen (F119b)
	var changed := false
	for lure in [true, false]:
		var ages := state.lure_age if lure else state.repel_age
		var duration: int = sim.mods.get_rate("lure_duration" if lure else "repel_duration").global_value
		for k in range(ages.size() - 1, -1, -1):
			ages[k] += 1
			if ages[k] >= duration:
				_remove_cloud(state, lure, k)
				sim.commands.event(state.tick, "%s verflogen" % ("Lockwolke" if lure else "Abschreckwolke"))
			changed = true
	if changed:
		update_clouds(sim)
	_update_drive(sim)
	_update_anchor_links(sim)
	_pick_up_items(sim)


## Berechnet die Felder `state.lure` und `state.repel` neu.
static func update_clouds(sim) -> void:
	var state: SimState = sim.state
	for i in sim.lure_cells:
		state.lure[i] = 0
	for i in sim.repel_cells:
		state.repel[i] = 0
	sim.lure_cells = PackedInt32Array()
	sim.repel_cells = PackedInt32Array()
	var lure_range: int = sim.mods.get_rate("lure_range").global_value
	var lure_duration: int = sim.mods.get_rate("lure_duration").global_value
	for k in state.lure_center.size():
		var remaining := maxi(0, lure_duration - state.lure_age[k])
		var reach := _reach(state, state.lure_center[k], lure_range)
		var cells: PackedInt32Array = reach[0]
		var dist: PackedInt32Array = reach[1]
		for j in cells.size():
			var i := cells[j]
			var strength := (lure_range + 1 - dist[j]) * LURE_PER_STEP * remaining / lure_duration
			if state.lure[i] == 0 and strength > 0:
				sim.lure_cells.append(i)
			state.lure[i] += strength
	var repel_range: int = sim.mods.get_rate("repel_range").global_value
	for k in state.repel_center.size():
		var reach := _reach(state, state.repel_center[k], repel_range)
		for i in reach[0]:
			if state.repel[i] == 0:
				state.repel[i] = 1
				sim.repel_cells.append(i)


## Breitensuche durch begehbare Felder bis `radius` (F118). Rückgabe [Felder, Abstände].
static func _reach(state: SimState, center: int, radius: int) -> Array:
	var neighbors := state.grid.neighbors
	var cells := PackedInt32Array([center])
	var dist := PackedInt32Array([0])
	var seen := {center: true}
	var k := 0
	while k < cells.size():
		var i := cells[k]
		var di := dist[k]
		k += 1
		if di >= radius:
			continue
		for d in 6:
			var nb := neighbors[i * 6 + d]
			if nb >= 0 and not seen.has(nb) and not state.is_wall(nb):
				seen[nb] = true
				cells.append(nb)
				dist.append(di + 1)
	return [cells, dist]


## Expansionsdrang (F130): niedrig = weniger Ausbreitung und Grundverbrauch,
## hoch = mehr; neue Stufe erst nach der Übergangszeit (F130b).
static func _update_drive(sim) -> void:
	var state: SimState = sim.state
	if state.drive_pending == state.drive or state.tick < state.drive_switch_tick:
		return
	state.drive = state.drive_pending
	apply_drive(sim)
	sim.commands.event(state.tick, "Expansionsdrang jetzt %s" % DRIVE_NAMES[state.drive])


static func apply_drive(sim) -> void:
	var state: SimState = sim.state
	var spread := 0
	var upkeep := 0
	if state.drive == 0:
		spread = SimConfig.DRIVE_LOW_SPREAD
		upkeep = SimConfig.DRIVE_LOW_UPKEEP
	elif state.drive == 2:
		spread = SimConfig.DRIVE_HIGH_SPREAD
		upkeep = SimConfig.DRIVE_HIGH_UPKEEP
	for id in ["spread", "spread_free", "upkeep"]:
		var rate = sim.mods.get_rate(id)
		var percent := upkeep if id == "upkeep" else spread
		if percent == 0:
			rate.remove_bonus("Expansionsdrang")
		else:
			rate.set_bonus("Expansionsdrang", percent)


## Anker und ihre Verbindung (F120b). Neu berechnet, wenn sich das Netz oder
## die Anker geändert haben.
static func _update_anchor_links(sim) -> void:
	var state: SimState = sim.state
	if not sim.anchors_dirty and sim.net_version == sim.links_version:
		return
	sim.anchors_dirty = false
	sim.links_version = sim.net_version
	var flags := state.flags
	for i in sim.link_cells:
		flags[i] &= ~(SimState.FLAG_ANCHOR | SimState.FLAG_ANCHOR_LINK)
	sim.link_cells = PackedInt32Array()
	var neighbors := state.grid.neighbors
	var biomass := state.biomass
	for a in state.anchors:
		if biomass[a] <= 0:
			continue
		flags[a] |= SimState.FLAG_ANCHOR
		sim.link_cells.append(a)
		# Breitensuche vom Anker durch den Pilz; Ziel: dickstes Feld des Teils [V]
		var parent := {a: -1}
		var queue := PackedInt32Array([a])
		var hub := a
		var k := 0
		while k < queue.size():
			var i := queue[k]
			k += 1
			if biomass[i] > biomass[hub] or (biomass[i] == biomass[hub] and i < hub):
				hub = i
			for d in 6:
				var nb := neighbors[i * 6 + d]
				if nb >= 0 and biomass[nb] > 0 and not parent.has(nb):
					parent[nb] = i
					queue.append(nb)
		var x: int = hub
		while x != a and x >= 0:
			flags[x] |= SimState.FLAG_ANCHOR_LINK
			sim.link_cells.append(x)
			x = parent[x]


## Happen (F169): berührt der Pilz das Feld, kommt die Nahrung hinzu.
static func _pick_up_items(sim) -> void:
	var state: SimState = sim.state
	for k in state.item_cell.size():
		var i := state.item_cell[k]
		if state.item_value[k] <= 0 or state.biomass[i] <= 0:
			continue
		if state.item_kind[k] == "snack":
			state.food[i] += state.item_value[k] * UNIT
			sim.commands.event(state.tick, "Happen aufgenommen (%d N)" % state.item_value[k])
		state.item_value[k] = 0
