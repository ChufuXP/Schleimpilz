extends RefCounted
## Nahrung (`food`): Vorkommen und Geruch (Simulationsplan Abschnitt 4, Schritt 0b;
## Abschnitt 6.3). Bakterien folgen in S12.
##
## Ein Vorkommen (`food source`) besteht aus zusammenhängenden feinen Feldern,
## auf denen beim Levelstart Nahrung liegt. Sein Geruch (`scent`) breitet sich
## nur durch begehbare Felder aus (wie im Prototyp), Radius = Zahl der groben
## Felder des Vorkommens × Rasterfeinheit (Plan 5.4). Er ist zur Quelle hin
## stärker und verschwindet, wenn das Vorkommen leer ist oder der Pilz es
## erreicht hat [V] (dann zieht er sich auf die Nahrung zusammen, statt die
## ganze Geruchsfläche zu bewachsen).

const SimConfig := preload("res://scripts/sim/sim_config.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")


class FoodSource:
	var cells := PackedInt32Array()
	var coarse_count := 0
	var scent_cells := PackedInt32Array()
	var scent_strength := PackedInt32Array()
	var active := true
	## Der Pilz berührt das Vorkommen (`connected`): Dann lockt sein Geruch nicht mehr [V].
	var connected := false


## Findet die Vorkommen und berechnet ihren Geruch (einmal beim Start).
static func build_sources(state: SimState) -> Array:
	var grid := state.grid
	var seen := PackedByteArray()
	seen.resize(grid.cell_count)
	var sources: Array = []
	for start in grid.cell_count:
		if state.food[start] <= 0 or seen[start] or state.biomass[start] > 0:
			continue
		var src := FoodSource.new()
		var queue := PackedInt32Array([start])
		seen[start] = 1
		var coarse := {}
		var k := 0
		while k < queue.size():
			var i := queue[k]
			k += 1
			src.cells.append(i)
			coarse[state.coarse_index[i]] = true
			for d in 6:
				var nb := grid.neighbors[i * 6 + d]
				if nb >= 0 and not seen[nb] and state.food[nb] > 0 and state.biomass[nb] == 0:
					seen[nb] = 1
					queue.append(nb)
		src.cells.sort()
		src.coarse_count = coarse.size()
		_compute_scent(state, src)
		sources.append(src)
	return sources


# --- Bakterien (S12) ------------------------------------------------------------

## Bakterien (F104, F151, F225–F227), Schritt 0b: Eingekreiste werden gefressen,
## die anderen ziehen alle BACTERIUM_MOVE_EVERY auf ein zufälliges freies Feld.
## Gefressen: Die Nahrung geht in sein Feld; der Pilz wächst dorthin (Nahrung
## zieht das Wachstum stark an) [V]. Das zählt als Aufnahme (F222).
static func bacteria(sim) -> void:
	var state: SimState = sim.state
	if state.bact_cell.is_empty():
		return
	var map: PackedByteArray = sim.bact_map
	var move: bool = state.tick % SimConfig.ticks(SimConfig.BACTERIUM_MOVE_EVERY) == 0
	var free := PackedInt32Array()
	for k in state.bact_cell.size():
		if state.bact_food[k] <= 0:
			continue
		var c := state.bact_cell[k]
		free.resize(0)
		for d in 6:
			var nb := state.grid.neighbors[c * 6 + d]
			# Türfelder meidet ein Bakterium, auch offene [V]; sie zählen wie Wand.
			if nb >= 0 and state.terrain[nb] & (SimState.TERRAIN_WALL | SimState.TERRAIN_DOOR) == 0 \
					and state.biomass[nb] == 0 and map[nb] == 0:
				free.append(nb)
		if free.is_empty():
			# eingekreist (F226): gefressen
			state.food[c] += state.bact_food[k]
			state.bact_food[k] = 0
			map[c] = 0
			sim.intake = true
			sim.bacteria_dirty = true
			sim.commands.event(state.tick, "Bakterium %d gefressen (%d N)" % [k + 1, SimConfig.BACTERIUM_FOOD])
			continue
		if move:
			var to := free[sim.rng_bacteria.next_int(free.size())]
			map[c] = 0
			map[to] = 1
			state.bact_cell[k] = to
			sim.bacteria_dirty = true


## Geruch der Bakterien (F227): wie ein Vorkommen aus 1 grobem Feld.
static func _add_bacteria_scent(sim, percent: int) -> void:
	var state: SimState = sim.state
	var radius := SimConfig.GRID_SCALE
	for k in state.bact_cell.size():
		if state.bact_food[k] <= 0:
			continue
		var start := state.bact_cell[k]
		var cells := PackedInt32Array([start])
		var dist := PackedInt32Array([0])
		var seen := {start: true}
		var j := 0
		while j < cells.size():
			var i := cells[j]
			var di := dist[j]
			j += 1
			state.scent[i] += (radius + 1 - di) * SimConfig.SCENT_PER_STEP * percent / 100
			if di >= radius:
				continue
			for d in 6:
				var nb := state.grid.neighbors[i * 6 + d]
				if nb >= 0 and not seen.has(nb) and not state.is_wall(nb):
					seen[nb] = true
					cells.append(nb)
					dist.append(di + 1)


## Geruch eines Vorkommens neu berechnen, z. B. nach einer Türänderung (S10).
static func recompute_scent(state: SimState, src: FoodSource) -> void:
	src.scent_cells = PackedInt32Array()
	src.scent_strength = PackedInt32Array()
	_compute_scent(state, src)


## Breitensuche durch begehbare Felder bis zum Geruchsradius.
static func _compute_scent(state: SimState, src: FoodSource) -> void:
	var grid := state.grid
	var radius := src.coarse_count * SimConfig.GRID_SCALE
	var dist := {}
	var queue := PackedInt32Array()
	for i in src.cells:
		dist[i] = 0
		queue.append(i)
	var k := 0
	while k < queue.size():
		var i := queue[k]
		k += 1
		var di: int = dist[i]
		if di >= radius:
			continue
		for d in 6:
			var nb := grid.neighbors[i * 6 + d]
			if nb >= 0 and not dist.has(nb) and not state.is_wall(nb):
				dist[nb] = di + 1
				queue.append(nb)
	var ordered := queue.duplicate()
	ordered.sort()
	for i in ordered:
		src.scent_cells.append(i)
		src.scent_strength.append((radius + 1 - int(dist[i])) * SimConfig.SCENT_PER_STEP)


## Summe des Geruchs aller aktiven Vorkommen in `state.scent`.
## Ein Vorkommen gilt als leer, wenn auf seinen Feldern keine Nahrung mehr liegt [V].
static func update_scent(sim, force := false) -> void:
	var state: SimState = sim.state
	var changed := force
	var deposit_food := 0
	for src in sim.food_sources:
		if not src.active:
			continue
		var left := 0
		var touched := false
		for i in src.cells:
			left += state.food[i]
			if state.biomass[i] > 0:
				touched = true
		deposit_food += left
		if left <= 0:
			src.active = false
			changed = true
		if touched != src.connected:
			src.connected = touched
			changed = true
	# Aufnahme von außen (F222): Nahrung in den Vorkommen hat abgenommen.
	if deposit_food < sim.deposit_food_last:
		sim.intake = true
	sim.deposit_food_last = deposit_food
	if sim.bacteria_dirty:
		changed = true
		sim.bacteria_dirty = false
	if not changed:
		return
	var percent: int = SimConfig.SCENT_END_PERCENT if sim.light_neutral else 100
	state.scent.fill(0)
	for src in sim.food_sources:
		for i in src.cells:
			if src.active:
				state.flags[i] |= SimState.FLAG_DEPOSIT
			else:
				state.flags[i] &= ~SimState.FLAG_DEPOSIT
		if not src.active or src.connected:
			continue
		for k in src.scent_cells.size():
			state.scent[src.scent_cells[k]] += src.scent_strength[k] * percent / 100
	_add_bacteria_scent(sim, percent)
