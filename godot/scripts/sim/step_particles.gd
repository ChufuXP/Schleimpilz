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


## Aktive Fläche als Rechteck [min_col, min_row, max_col, max_row]; leer ohne Pilz.
static func active_rect(sim) -> PackedInt32Array:
	var state: SimState = sim.state
	var grid = state.grid
	var cells: PackedInt32Array = sim.slime_cells
	if cells.is_empty():
		return PackedInt32Array()
	var w: int = grid.width
	var min_c := w
	var max_c := -1
	var min_r: int = cells[0] / w
	var max_r: int = cells[cells.size() - 1] / w
	for i in cells:
		var c := i % w
		min_c = mini(min_c, c)
		max_c = maxi(max_c, c)
	var m := SimConfig.ACTIVE_MARGIN
	return PackedInt32Array([maxi(0, min_c - m), maxi(0, min_r - m),
		mini(w - 1, max_c + m), mini(grid.height - 1, max_r + m)])


static func step(sim) -> void:
	var state: SimState = sim.state
	var n: int = state.grid.cell_count
	if _deposit.size() != n:
		_deposit.resize(n)
		_deposit.fill(0)
		_next.resize(n)
		_next.fill(0)
	var rect := active_rect(sim)
	_clear_outside(sim, rect)
	sim.trail_rect = rect
	if rect.is_empty():
		state.particle_cell.resize(0)
		state.particle_dir.resize(0)
		return
	_add_influences(sim, rect)
	_adjust_count(sim)
	_move(sim)
	_spread_and_fade(sim, rect)


## Spur außerhalb der neuen aktiven Fläche löschen (vorher aktiv, jetzt nicht).
static func _clear_outside(sim, rect: PackedInt32Array) -> void:
	var old: PackedInt32Array = sim.trail_rect
	if old.is_empty():
		return
	var state: SimState = sim.state
	var w: int = state.grid.width
	for r in range(old[1], old[3] + 1):
		for c in range(old[0], old[2] + 1):
			if rect.is_empty() or c < rect[0] or c > rect[2] or r < rect[1] or r > rect[3]:
				state.trail[r * w + c] = 0


static func _add_influences(sim, rect: PackedInt32Array) -> void:
	var state: SimState = sim.state
	var w: int = state.grid.width
	var dark: PackedInt64Array = sim.mods.get_rate("trail_dark").by_class
	var tclass := state.terrain_class
	var trail := state.trail
	for r in range(rect[1], rect[3] + 1):
		for c in range(rect[0], rect[2] + 1):
			var i := r * w + c
			if state.light_of(i) == SimState.LIGHT_DARK and not state.is_wall(i):
				trail[i] += dark[tclass[i]]


## 1 Partikel je CELLS_PER_PARTICLE Pilzfelder, mindestens 1, höchstens MAX_PARTICLES.
## Neue Partikel starten auf einem zufälligen Pilzfeld; überzählige fallen hinten weg.
static func _adjust_count(sim) -> void:
	var state: SimState = sim.state
	var cells: PackedInt32Array = sim.slime_cells
	var wanted := clampi(cells.size() / SimConfig.CELLS_PER_PARTICLE, 1, SimConfig.MAX_PARTICLES)
	var have := state.particle_cell.size()
	if have > wanted:
		state.particle_cell.resize(wanted)
		state.particle_dir.resize(wanted)
		return
	var rng = sim.rng_particles
	for k in wanted - have:
		state.particle_cell.append(cells[rng.next_int(cells.size())])
		state.particle_dir.append(rng.next_int(6))


## Darf ein Partikel auf Feld `i`? Pilzfelder und der Saum (FRINGE = 1) [V].
static func _allowed(state: SimState, i: int) -> bool:
	if i < 0 or state.is_wall(i):
		return false
	if state.biomass[i] > 0:
		return true
	var neighbors := state.grid.neighbors
	for d in 6:
		var nb := neighbors[i * 6 + d]
		if nb >= 0 and state.biomass[nb] > 0:
			return true
	return false


## Tast-Wert: Spur + Geruch im Tastabstand in Richtung `d`.
static func _sense(state: SimState, i: int, d: int) -> int:
	var neighbors := state.grid.neighbors
	var c := i
	for s in SimConfig.SENSOR_DISTANCE:
		c = neighbors[c * 6 + d]
		if c < 0 or state.is_wall(c):
			return BLOCKED
	return state.trail[c] + state.scent[c]


static func _move(sim) -> void:
	var state: SimState = sim.state
	var rng = sim.rng_particles
	var neighbors := state.grid.neighbors
	var cells: PackedInt32Array = sim.slime_cells
	var pc := state.particle_cell
	var pd := state.particle_dir
	var deposit: int = sim.mods.get_rate("trail_deposit").global_value
	var touched := PackedInt32Array()
	for k in pc.size():
		var i := pc[k]
		# Nach einem Abbau außerhalb: auf ein zufälliges Pilzfeld versetzen (Plan 6.2).
		if not _allowed(state, i):
			i = cells[rng.next_int(cells.size())]
			pc[k] = i
		var d: int = pd[k]
		var left := (d + 1) % 6
		var right := (d + 5) % 6
		var f := _sense(state, i, d)
		var l := _sense(state, i, left)
		var r := _sense(state, i, right)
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
		if _allowed(state, nb):
			i = nb
		else:
			d = rng.next_int(6)
		pc[k] = i
		pd[k] = d
		if _deposit[i] == 0:
			touched.append(i)
		_deposit[i] += deposit
	var trail := state.trail
	for i in touched:
		trail[i] += _deposit[i]
		_deposit[i] = 0


## Jedes Feld gibt TRAIL_SPREAD % an seine begehbaren Nachbarn ab (je 1/6;
## der Anteil zu Wänden und aus der Fläche hinaus bleibt), dann verblasst es.
static func _spread_and_fade(sim, rect: PackedInt32Array) -> void:
	var state: SimState = sim.state
	var w: int = state.grid.width
	var neighbors := state.grid.neighbors
	var trail := state.trail
	var tclass := state.terrain_class
	var spread: int = sim.mods.get_rate("trail_spread").global_value
	var fade: PackedInt64Array = sim.mods.get_rate("trail_fade").by_class
	var c0 := rect[0]
	var c1 := rect[2]
	var r0 := rect[1]
	var r1 := rect[3]
	for r in range(r0, r1 + 1):
		for c in range(c0, c1 + 1):
			_next[r * w + c] = 0
	for r in range(r0, r1 + 1):
		for c in range(c0, c1 + 1):
			var i := r * w + c
			var t := trail[i]
			if t <= 0:
				continue
			var share := t * spread / 600
			var kept := t
			if share > 0:
				for d in 6:
					var nb := neighbors[i * 6 + d]
					if nb < 0 or state.is_wall(nb):
						continue
					var nc := nb % w
					var nr := nb / w
					if nc < c0 or nc > c1 or nr < r0 or nr > r1:
						continue
					_next[nb] += share
					kept -= share
			_next[i] += kept
	for r in range(r0, r1 + 1):
		for c in range(c0, c1 + 1):
			var i := r * w + c
			var t := _next[i]
			trail[i] = t - t * fade[tclass[i]] / 100
