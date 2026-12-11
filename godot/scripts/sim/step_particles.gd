extends RefCounted
## Partikel und Spur (`particles`, `trail`), Tick-Schritt 6 (Simulationsplan Abschnitt 6).
##
## Die Felder sind die Wahrheit; die Partikel bestimmen nur, wohin der Pilz
## bevorzugt wächst (Plan 6.1). Die übrige Simulation sieht nur die Spurkarte
## `state.trail` (Plan 6.5); ein späterer Umbau auf feine Positionen (F189)
## betrifft nur diese Datei.
##
## Ablauf je Tick:
## 1. Einflüsse: dunkle Felder bekommen etwas Spur (F162). Der Nahrungsgeruch
##    ist eine eigene Ebene (`scent`) und wird beim Tasten addiert [V].
## 2. Partikelzahl an die Pilzgröße anpassen (Plan 6.2).
## 3. Jedes Partikel: tasten, drehen, Schritt, Spur legen. Alle tasten die Spur
##    vom Anfang des Schritts; die gelegte Spur wird danach gemeinsam addiert
##    (Plan 4, Grundregel).
## 4. Spur verteilen und verblassen, nur in der aktiven Fläche (Rechteck um den
##    Pilz plus Rand). Was beim Schrumpfen aus der Fläche fällt, wird gelöscht [V].

const SimConfig := preload("res://scripts/sim/sim_config.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")

## Ungültige Tast-Stelle (Wand, Rand): schlechter als jede Spur.
const BLOCKED := -1

static var _deposit := PackedInt64Array()
static var _next := PackedInt64Array()


static func step(sim) -> void:
	var state: SimState = sim.state
	var n: int = state.grid.cell_count
	if _deposit.size() != n:
		_deposit.resize(n)
		_deposit.fill(0)
		_next.resize(n)
		_next.fill(0)
	if sim.trail_active_map.size() != n:
		sim.trail_active_map.resize(n)
	var t := Time.get_ticks_usec() if sim.profiling else 0
	_mark_allowed(sim)
	_build_active(sim)
	if sim.slime_cells.is_empty():
		state.particle_cell.resize(0)
		state.particle_dir.resize(0)
		return
	_add_influences(sim)
	_adjust_count(sim)
	if sim.profiling: t = sim._lap("6a Fläche, Einflüsse", t)
	_move(sim)
	if sim.profiling: t = sim._lap("6b Partikel bewegen", t)
	_spread_and_fade(sim)
	if sim.profiling: t = sim._lap("6c Spur verteilen", t)


## Aktive Fläche [V]: Pilzfelder, Saum und SENSOR_DISTANCE weitere Ringe, also
## alle Felder, die ein Partikel ertasten kann. Nur dort lebt die Spur; was aus
## der Fläche fällt, wird gelöscht. (Plan 6.3 sah ein Rechteck vor; die Ringe
## sind bei verzweigten Netzen viel kleiner, Plan 8.)

static func _build_active(sim) -> void:
	var state: SimState = sim.state
	var neighbors := state.grid.neighbors
	var terrain := state.terrain
	var wall := SimState.TERRAIN_WALL
	var trail := state.trail
	var _active_map: PackedByteArray = sim.trail_active_map
	var old: PackedInt32Array = sim.trail_active
	for i in old:
		_active_map[i] = 2   # war aktiv
	var list := PackedInt32Array()
	for i in _allowed_list:
		_active_map[i] = 1
		list.append(i)
	var from := 0
	for _ring in SimConfig.SENSOR_DISTANCE:
		var to := list.size()
		for k in range(from, to):
			var base := list[k] * 6
			for d in 6:
				var nb := neighbors[base + d]
				if nb >= 0 and _active_map[nb] != 1 and terrain[nb] & wall == 0:
					_active_map[nb] = 1
					list.append(nb)
		from = to
	for i in old:
		if _active_map[i] == 2:
			trail[i] = 0
			_active_map[i] = 0
	sim.trail_active = list


static func _add_influences(sim) -> void:
	var state: SimState = sim.state
	var dark: PackedInt64Array = sim.mods.get_rate("trail_dark").by_class
	var tclass := state.terrain_class
	var trail := state.trail
	var terrain := state.terrain
	var mask := 3 << SimState.LIGHT_SHIFT
	var dark_bits := SimState.LIGHT_DARK << SimState.LIGHT_SHIFT
	var list: PackedInt32Array = sim.trail_active
	for i in list:
		if terrain[i] & mask == dark_bits:
			trail[i] += dark[tclass[i]]
	# Abschreckwolke: dort verschwindet die Spur [V] (F179: schwächt sie)
	for i in sim.repel_cells:
		trail[i] = 0


## 1 Partikel je CELLS_PER_PARTICLE Pilzfelder, mindestens 1, höchstens MAX_PARTICLES.
## Neue Partikel starten auf einem zufälligen Pilzfeld; überzählige fallen hinten weg.
static func _adjust_count(sim) -> void:
	var state: SimState = sim.state
	var cells: PackedInt32Array = sim.slime_cells
	var wanted := clampi(cells.size() / SimConfig.CELLS_PER_PARTICLE, 1, SimConfig.MAX_PARTICLES)
	if sim.particle_count_override >= 0:
		wanted = sim.particle_count_override
	var have := state.particle_cell.size()
	if have > wanted:
		state.particle_cell.resize(wanted)
		state.particle_dir.resize(wanted)
		return
	var rng = sim.rng_particles
	for k in wanted - have:
		state.particle_cell.append(cells[rng.next_int(cells.size())])
		state.particle_dir.append(rng.next_int(6))


## Erlaubte Felder (Pilzfelder und Saum, FRINGE = 1) [V] als Karte; wird je
## Tick aus der Liste der Pilzfelder neu markiert (Leistung, Plan 8).
static var _allowed_map := PackedByteArray()
static var _allowed_list := PackedInt32Array()

static func _mark_allowed(sim) -> void:
	var state: SimState = sim.state
	var n := state.grid.cell_count
	if _allowed_map.size() != n:
		_allowed_map.resize(n)
		_allowed_map.fill(0)
		_allowed_list.resize(0)   # Liste gehörte zu einem anderen Raster (anderes Level)
	for i in _allowed_list:
		_allowed_map[i] = 0
	_allowed_list.resize(0)
	var neighbors := state.grid.neighbors
	var terrain := state.terrain
	var wall := SimState.TERRAIN_WALL
	var cells: PackedInt32Array = sim.slime_cells
	for i in cells:
		if _allowed_map[i] == 0:
			_allowed_map[i] = 1
			_allowed_list.append(i)
		var base := i * 6
		for d in 6:
			var nb := neighbors[base + d]
			if nb >= 0 and _allowed_map[nb] == 0 and terrain[nb] & wall == 0:
				_allowed_map[nb] = 1
				_allowed_list.append(nb)


static func _move(sim) -> void:
	var state: SimState = sim.state
	var allowed := _allowed_map
	var rng = sim.rng_particles
	var neighbors := state.grid.neighbors
	var terrain := state.terrain
	var wall := SimState.TERRAIN_WALL
	var trail := state.trail
	var scent := state.scent
	var lure := state.lure
	var cells: PackedInt32Array = sim.slime_cells
	var pc := state.particle_cell
	var pd := state.particle_dir
	var deposit: int = sim.mods.get_rate("trail_deposit").global_value
	var touched := PackedInt32Array()
	var steps := SimConfig.SENSOR_DISTANCE
	var sensed := PackedInt64Array([0, 0, 0])
	for k in pc.size():
		var i := pc[k]
		# Nach einem Abbau außerhalb: auf ein zufälliges Pilzfeld versetzen (Plan 6.2).
		if allowed[i] == 0:
			i = cells[rng.next_int(cells.size())]
			pc[k] = i
		var d: int = pd[k]
		var left := (d + 1) % 6
		var right := (d + 5) % 6
		# Tasten: Spur + Geruch im Tastabstand; Wand oder Rand = BLOCKED.
		var dirs := [d, left, right]
		for s_idx in 3:
			var c := i
			var dir: int = dirs[s_idx]
			var v := BLOCKED
			for _s in steps:
				c = neighbors[c * 6 + dir]
				if c < 0 or terrain[c] & wall:
					c = -1
					break
			if c >= 0:
				v = trail[c] + scent[c] + lure[c]
			sensed[s_idx] = v
		var f := sensed[0]
		var l := sensed[1]
		var r := sensed[2]
		# Drehen zur stärksten Stelle; Gleichstand: geradeaus, sonst Zufall.
		if f >= l and f >= r:
			pass
		elif l > r:
			d = left
		elif r > l:
			d = right
		else:
			d = left if rng.next_int(2) == 0 else right
		var nb := neighbors[i * 6 + d]
		if nb >= 0 and allowed[nb]:
			i = nb
		else:
			d = rng.next_int(6)
		pc[k] = i
		pd[k] = d
		if _deposit[i] == 0:
			touched.append(i)
		_deposit[i] += deposit
	for i in touched:
		trail[i] += _deposit[i]
		_deposit[i] = 0


## Jedes Feld gibt TRAIL_SPREAD % an seine Nachbarn in der aktiven Fläche ab
## (je 1/6; der Anteil zu Wänden und aus der Fläche hinaus bleibt), dann
## verblasst es.
static func _spread_and_fade(sim) -> void:
	var state: SimState = sim.state
	var neighbors := state.grid.neighbors
	var trail := state.trail
	var tclass := state.terrain_class
	var spread: int = sim.mods.get_rate("trail_spread").global_value
	var fade: PackedInt64Array = sim.mods.get_rate("trail_fade").by_class
	var list: PackedInt32Array = sim.trail_active
	var amap: PackedByteArray = sim.trail_active_map
	for i in list:
		_next[i] = 0
	for i in list:
		var t := trail[i]
		if t <= 0:
			continue
		var share := t * spread / 600
		var kept := t
		if share > 0:
			var base := i * 6
			for d in 6:
				var nb := neighbors[base + d]
				if nb >= 0 and amap[nb] == 1:
					_next[nb] += share
					kept -= share
		_next[i] += kept
	for i in list:
		var t := _next[i]
		trail[i] = t - t * fade[tclass[i]] / 100
