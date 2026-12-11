extends RefCounted
## Hauptklasse der Simulation (`simulation`), Simulationsplan Abschnitt 4.
##
## Ein Aufruf von `tick()` rechnet einen Tick in fester Reihenfolge.
## Bearbeitet werden nur aktive Felder (F210): die Liste der Pilzfelder
## `slime_cells`, aufsteigend nach Feldnummer (Determinismus, Plan 7).
##
## Stand S8: Befehle (0), Nahrung (0b), Ressourcenkette (1–5), Partikel und
## Spur (6), Wachstum und Wiederanschluss (7), Werkzeuge (8), Türen und
## Schalter (9), Teile (10).

const SimConfig := preload("res://scripts/sim/sim_config.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")
const Modifiers := preload("res://scripts/sim/modifiers.gd")
const StepResources := preload("res://scripts/sim/step_resources.gd")
const StepFood := preload("res://scripts/sim/step_food.gd")
const StepGrowth := preload("res://scripts/sim/step_growth.gd")
const StepParticles := preload("res://scripts/sim/step_particles.gd")
const StepTools := preload("res://scripts/sim/step_tools.gd")
const StepParts := preload("res://scripts/sim/step_parts.gd")
const StepPuzzle := preload("res://scripts/sim/step_puzzle.gd")
const StepFruiting := preload("res://scripts/sim/step_fruiting.gd")
const Rng := preload("res://scripts/sim/rng.gd")
const Commands := preload("res://scripts/sim/commands.gd")

## Zufallsströme (Plan 7)
const STREAM_PARTICLES := 1
const STREAM_BACTERIA := 2
const STREAM_GROWTH := 3

var state: SimState
var mods: Modifiers
var rng_growth: Rng
var rng_particles: Rng
var rng_bacteria: Rng
## Aktive Fläche der Spur (Plan 6.3, U18): Liste und Karte (1 = aktiv).
var trail_active := PackedInt32Array()
var trail_active_map := PackedByteArray()
var food_sources: Array = []
## Wachstumsguthaben in UNIT (je volle Einheit ein neues Feld).
var growth_budget := 0
var cells_grown := 0
## Befehle (Plan 10.1) und Ereignisse (Plan 10.3).
var commands: Commands

## Werkzeuge (S8): Felder in Wolken, markierte Ankerfelder (`link_cells`), Änderungszähler des Netzes.
var lure_cells := PackedInt32Array()
var repel_cells := PackedInt32Array()
var link_cells := PackedInt32Array()
var anchors_dirty := false
var net_version := 0
var links_version := -1

## Hängt der Pilz an Nahrung (ein Pilzfeld auf einem Vorkommen)? Und Felder,
## die zum Wandern abgebaut werden (F158).
var fed := false
var migrate_cells := PackedInt32Array()

## Teile und Hauptteil (S9, step_parts.gd).
var part_of := PackedInt32Array()
var part_cells_flat := PackedInt32Array()
var parts: Array = []
var part_count := 0
var main_part := -1
var main_cells := PackedInt32Array()
var parts_version := -1
var anchors_changed_for_parts := false
var reconnect_dist := PackedInt32Array()
var reconnect_dist_valid := false
## Levelende (S11): Aufnahme von außen in diesem Tick (F222), Nahrung in den
## Vorkommen beim letzten Tick, Licht neutral (F221).
var intake := false
## Bakterien (S12): 1 = Feld trägt ein Bakterium; Geruch neu berechnen.
var bact_map := PackedByteArray()
var bacteria_dirty := false
var deposit_food_last := 0
var light_neutral := false
## Stand des Netzes bei der letzten Stromkreis-Prüfung (S10).
var circuit_version := -1

## Feste Partikelzahl für Messungen (−1 = nach Pilzgröße, Plan 6.2).
var particle_count_override := -1

## Felder mit Schleimspur (F214), für das Verblassen ohne Durchlauf aller Felder (F210).
var residue_cells := PackedInt32Array()

## Pilzfelder, aufsteigend sortiert.
var slime_cells := PackedInt32Array()
var _slime_dirty := false
## Seit dem letzten Abgleich neu entstandene Pilzfelder.
var _new_cells := PackedInt32Array()

## Zähler für die Mengenbilanz (Plan, S4): alles, was die Kette verlässt, in UNIT.
var stats := {
	"digested": 0,          # N → E in diesem Tick
	"upkeep": 0,            # verbrauchte E (Grundverbrauch)
	"bright": 0,            # verbrauchte E im Hellen
	"dry": 0,               # verlorene B im Trockenen
	"recycling_loss": 0,    # Verlust beim Recycling (20 %)
	"removed": 0,           # N und E, die mit einem aufgegebenen Feld verschwinden
	"died": 0,              # Biomasse abgestorbener Felder (F201)
}
## Summen über alle Ticks.
var totals := stats.duplicate()


func _init(start_state: SimState) -> void:
	state = start_state
	mods = SimConfig.create_modifiers()
	rng_growth = Rng.new(state.seed_value, STREAM_GROWTH)
	rng_particles = Rng.new(state.seed_value, STREAM_PARTICLES)
	rng_bacteria = Rng.new(state.seed_value, STREAM_BACTERIA)
	bact_map.resize(state.grid.cell_count)
	for k in state.bact_cell.size():
		if state.bact_food[k] > 0:
			bact_map[state.bact_cell[k]] = 1
	bacteria_dirty = not state.bact_cell.is_empty()
	commands = Commands.new()
	for i in state.grid.cell_count:
		if state.biomass[i] > 0:
			slime_cells.append(i)
	food_sources = StepFood.build_sources(state)
	StepFood.update_scent(self, true)
	StepParts.update(self)


## Rechnet einen Tick (Plan Abschnitt 4).
func tick() -> void:
	if state.finished():
		return   # Level zu Ende: Zustand bleibt stehen [V]
	for key in stats:
		stats[key] = 0
	var t := Time.get_ticks_usec() if profiling else 0
	_refresh_slime_cells()              # Felder, die außerhalb des Ticks dazukamen
	commands.apply_due(self)            # 0
	StepFood.bacteria(self)             # 0b Bakterien
	StepFood.update_scent(self)         # 0b
	if profiling: t = _lap("0 Befehle, Nahrung", t)
	StepResources.digestion(self)       # 1
	if profiling: t = _lap("1 Verdauung", t)
	StepResources.transport(self)       # 2
	if profiling: t = _lap("2 Transport", t)
	StepResources.conversion(self)      # 3
	if profiling: t = _lap("3 Umwandlung", t)
	StepResources.upkeep(self)          # 4
	if profiling: t = _lap("4 Verbrauch", t)
	StepResources.recycling(self)       # 5
	_refresh_slime_cells()
	if profiling: t = _lap("5 Recycling", t)
	StepParticles.step(self)            # 6
	if profiling: t = _lap("6 Partikel und Spur", t)
	StepGrowth.growth(self)             # 7
	StepParts.reconnect(self)           # 7 Wiederanschluss (F138)
	if profiling: t = _lap("7 Wachstum", t)
	_refresh_slime_cells()
	_fade_residue()
	if profiling: t = _lap("7b Liste, Schleimspur", t)
	StepTools.step(self)                # 8
	if profiling: t = _lap("8 Werkzeuge", t)
	StepPuzzle.step(self)               # 9 Türen und Schalter
	_refresh_slime_cells()
	if profiling: t = _lap("9 Türen, Schalter", t)
	StepParts.update(self)              # 10 Teile, Hauptteil, Niederlage
	StepFruiting.step(self)             # 10 Hunger, Fruchtung, Sporen
	if profiling: t = _lap("10 Prüfungen", t)
	state.tick += 1
	for key in stats:
		totals[key] += stats[key]


## Zeitmessung je Schritt (Plan 8.2), nur wenn `profiling` an ist.
## `profile[name]` = Mikrosekunden dieses Ticks.
var profiling := false
var profile := {}

func _lap(name: String, since: int) -> int:
	var now := Time.get_ticks_usec()
	profile[name] = now - since
	return now


## Macht ein Feld zum Pilzfeld (für Wachstum und Tests).
func add_slime(i: int, biomass: int, energy: int = 0) -> void:
	if state.biomass[i] == 0:
		_slime_dirty = true
		_new_cells.append(i)
	state.biomass[i] += biomass
	state.energy[i] += energy


## Gibt ein Pilzfeld auf. Biomasse muss vorher abgebaut sein oder wird als
## abgestorben gezählt. Restliche Nahrung geht an das Nachbar-Pilzfeld mit der
## kleinsten Nummer [V]; Energie bleibt im Feld (F110) und geht verloren.
func remove_slime(i: int) -> void:
	var grid := state.grid
	var target := -1
	for d in 6:
		var nb := grid.neighbors[i * 6 + d]
		if nb >= 0 and state.biomass[nb] > 0 and (target < 0 or nb < target):
			target = nb
	if target >= 0:
		state.food[target] += state.food[i]
	else:
		stats["removed"] += state.food[i]
	stats["removed"] += state.energy[i]
	stats["died"] += state.biomass[i]
	state.food[i] = 0
	state.energy[i] = 0
	state.biomass[i] = 0
	state.flow[i] = 0
	state.idle[i] = 0
	state.idle_limit[i] = 0
	state.flags[i] &= SimState.FLAG_DEPOSIT
	if state.residue[i] == 0:
		residue_cells.append(i)
	state.residue[i] = SimConfig.ticks(SimConfig.RESIDUE_TICKS)
	_slime_dirty = true


## Liste der Pilzfelder beim nächsten Abgleich neu aufbauen.
func mark_slime_dirty() -> void:
	_slime_dirty = true


## Lock- und Abschreckwolken neu ausbreiten (nach Türänderung).
func update_clouds() -> void:
	StepTools.update_clouds(self)


## Liegt Feld `i` in einer Lockwolke? (F117)
func is_lured(i: int) -> bool:
	return state.lure[i] > 0


## Summe aller Mengen N + E + B (für die Mengenbilanz).
func total_mass() -> int:
	return SimState.total(state.food) + SimState.total(state.energy) + SimState.total(state.biomass)


## Echte Brücken (`articulation points`): Felder, deren Wegfall ihren Teil
## wirklich trennt. Netzweit bestimmt (Tarjan, ohne Rekursion), wenn sich das
## Netz geändert hat. Grund: Die örtliche Prüfung hält in Netzen mit Maschen
## jedes Feld für unverzichtbar (F228).
var bridge_map := PackedByteArray()
var _bridge_version := -1
var _disc := PackedInt32Array()
var _low := PackedInt32Array()
var _up := PackedInt32Array()
var _iter := PackedByteArray()
## Je Tick darf höchstens ein Feld weg, das nur die netzweite Prüfung erlaubt [V].
var global_removal_tick := -1
## Tick, in dem zuletzt ein Feld beim Recycling auf 0 B gefallen ist.
var removed_tick := -1


func update_bridges() -> void:
	if _bridge_version == net_version:
		return
	_bridge_version = net_version
	var n := state.grid.cell_count
	if bridge_map.size() != n:
		bridge_map.resize(n)
		_disc.resize(n)
		_low.resize(n)
		_up.resize(n)
		_iter.resize(n)
		_disc.fill(-1)
	var biomass := state.biomass
	var neighbors := state.grid.neighbors
	bridge_map.fill(0)
	for i in slime_cells:
		_disc[i] = -1
		_iter[i] = 0
	var time := 0
	var stack := PackedInt32Array()
	var visited := PackedInt32Array()
	for root in slime_cells:
		if _disc[root] >= 0:
			continue
		_disc[root] = time
		_low[root] = time
		time += 1
		_up[root] = -1
		visited.append(root)
		var root_children := 0
		stack.resize(0)
		stack.append(root)
		while not stack.is_empty():
			var v := stack[stack.size() - 1]
			var d := _iter[v]
			if d < 6:
				_iter[v] = d + 1
				var w := neighbors[v * 6 + d]
				if w < 0 or biomass[w] <= 0:
					continue
				if _disc[w] < 0:
					_up[w] = v
					_iter[w] = 0
					visited.append(w)
					_disc[w] = time
					_low[w] = time
					time += 1
					if v == root:
						root_children += 1
					stack.append(w)
				elif w != _up[v]:
					_low[v] = mini(_low[v], _disc[w])
			else:
				stack.resize(stack.size() - 1)
				var p := _up[v]
				if p >= 0:
					_low[p] = mini(_low[p], _low[v])
					if p != root and _low[v] >= _disc[p]:
						bridge_map[p] = 1
		if root_children > 1:
			bridge_map[root] = 1
	for i in visited:
		_disc[i] = -1


## Darf Feld `i` grundsätzlich weg, ohne seinen Teil zu trennen? (F228)
## Örtlich abbaubar oder keine echte Brücke. `update_bridges()` vorher aufrufen.
func may_remove(i: int) -> bool:
	return is_locally_removable(i) or bridge_map[i] == 0


## Darf Feld `i` in diesem Tick abgebaut werden? Örtlich abbaubare Felder immer;
## sonst nur, wenn es keine echte Brücke ist und in diesem Tick noch kein
## anderes Feld nur netzweit erlaubt wurde [V] (zwei solche Abbauten zusammen
## könnten eine Masche durchtrennen).
func may_remove_now(i: int) -> bool:
	if is_locally_removable(i):
		return true
	# Die Brückenkarte stammt vom Anfang des Schritts; ist seither ein Feld
	# weggefallen, kann sie falsch sein.
	if bridge_map[i] != 0 or global_removal_tick == state.tick or removed_tick == state.tick:
		return false
	global_removal_tick = state.tick
	return true


## Darf Feld `i` abgebaut werden, ohne das Netz zu zerteilen? (Plan Abschnitt 4)
## Örtliche Prüfung: Die Pilz-Nachbarn bilden rundherum höchstens einen Bogen.
func is_locally_removable(i: int) -> bool:
	var neighbors := state.grid.neighbors
	var biomass := state.biomass
	var arcs := 0
	var base := i * 6
	var prev_nb := neighbors[base + 5]
	var prev := prev_nb >= 0 and biomass[prev_nb] > 0
	for d in 6:
		var nb := neighbors[base + d]
		var here := nb >= 0 and biomass[nb] > 0
		if here and not prev:
			arcs += 1
		prev = here
	return arcs <= 1


## Schleimspur verblasst um einen Tick; bewachsene Felder verlieren sie sofort.
func _fade_residue() -> void:
	var kept := PackedInt32Array()
	for i in residue_cells:
		if state.biomass[i] > 0:
			state.residue[i] = 0
			continue
		state.residue[i] -= 1
		if state.residue[i] > 0:
			kept.append(i)
	residue_cells = kept


func _refresh_slime_cells() -> void:
	if not _slime_dirty:
		return
	var biomass := state.biomass
	var kept := PackedInt32Array()
	for i in slime_cells:
		if biomass[i] > 0:
			kept.append(i)
	for i in _new_cells:
		if biomass[i] > 0:
			kept.append(i)
	kept.sort()
	# doppelte entfernen (Feld in diesem Tick aufgegeben und neu bewachsen)
	var out := PackedInt32Array()
	var last := -1
	for i in kept:
		if i != last:
			out.append(i)
			last = i
	slime_cells = out
	_new_cells.clear()
	_slime_dirty = false
	net_version += 1
