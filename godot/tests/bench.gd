extends SceneTree
## Leistungsmessung (`bench`), Simulationsplan Abschnitt 8.
##
## Aufruf: godot --headless --path godot -s res://tests/bench.gd [-- vorab] [-- AUSGABEDATEI]
##
## Standard (S7): Level T8 (≈ 10 000 Felder), Pilz auf etwa 30 % der begehbaren
## Fläche, 2 000 Partikel (Plan 8.1). Gemessen wird die Zeit je Schritt des
## Ticks, Mittelwert und Höchstwert über 1 000 Ticks (Plan 8.2).
## Die Lockwolke aus 8.1 fehlt noch (kommt in S8).
##
## „vorab“: die Vorab-Messung aus S2 (reine Schleife über alle Felder).

const LevelLoader := preload("res://scripts/sim/level_loader.gd")
const Simulation := preload("res://scripts/sim/simulation.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")
const StepResources := preload("res://scripts/sim/step_resources.gd")

const LEVEL := "res://levels/t8_prototyp_level1.txt"
const COVER_PERCENT := 30
const PARTICLES := 2_000
const WARMUP := 50
const TICKS := 1_000
const TICK_BUDGET_MS := 5.0   # Ziel am PC je Tick (Plan 8.1)
const U := 10_000


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "vorab" in args:
		_pre_measurement()
		quit(0)
		return
	var out_path := ""
	for a in args:
		if a != "vorab":
			out_path = a
	var lines := _measure(false)
	lines.append("")
	lines.append_array(_measure(true))
	for l in lines:
		print(l)
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f == null:
			print("Datei nicht schreibbar: " + out_path)
		else:
			f.store_string("\n".join(lines) + "\n")
	quit(0)


## Pilz auf COVER_PERCENT der begehbaren Felder, ab dem Startfeld in die Breite.
func _setup() -> Simulation:
	var loader := LevelLoader.new()
	if not loader.load_file(LEVEL):
		print(loader.errors)
		return null
	var state := loader.build_state()
	var grid := state.grid
	var walkable := 0
	for i in grid.cell_count:
		if not state.is_wall(i):
			walkable += 1
	var wanted := walkable * COVER_PERCENT / 100
	var sim := Simulation.new(state)
	var seen := PackedByteArray()
	seen.resize(grid.cell_count)
	var queue := PackedInt32Array([state.start_cell])
	seen[state.start_cell] = 1
	var k := 0
	var placed := 0
	while k < queue.size() and placed < wanted:
		var i := queue[k]
		k += 1
		if state.biomass[i] == 0:
			sim.add_slime(i, U * 3 / 2, U / 2)
		placed += 1
		for d in 6:
			var nb := grid.neighbors[i * 6 + d]
			if nb >= 0 and not seen[nb] and not state.is_wall(nb):
				seen[nb] = 1
				queue.append(nb)
	sim.particle_count_override = PARTICLES
	return sim


## full = false: ein Lauf über TICKS Ticks nach Vorlauf; der Pilz baut dabei
## ungenutzte Felder ab und schrumpft.
## full = true: viele kurze Läufe (je FULL_TICKS Ticks direkt nach dem Aufbau),
## damit die volle Abdeckung von COVER_PERCENT gemessen wird.
const FULL_TICKS := 25

func _measure(full: bool) -> PackedStringArray:
	var lines := PackedStringArray()
	var sim := _setup()
	if sim == null:
		return lines
	if not full:
		for _t in WARMUP:
			sim.tick()
	sim.profiling = true
	var sum := {}
	var peak := {}
	var total_sum := 0
	var total_peak := 0
	var cells_min := 1 << 30
	var cells_max := 0
	var cells_sum := 0
	for tick_no in TICKS:
		if full and tick_no > 0 and tick_no % FULL_TICKS == 0:
			sim = _setup()
			sim.profiling = true
		var t0 := Time.get_ticks_usec()
		sim.tick()
		var dt := Time.get_ticks_usec() - t0
		total_sum += dt
		total_peak = maxi(total_peak, dt)
		for key in sim.profile:
			sum[key] = sum.get(key, 0) + sim.profile[key]
			peak[key] = maxi(peak.get(key, 0), sim.profile[key])
		var c := sim.slime_cells.size()
		cells_min = mini(cells_min, c)
		cells_max = maxi(cells_max, c)
		cells_sum += c
	if full:
		lines.append("Volle Abdeckung: T8 (%d Felder), %d Ticks in Läufen zu je %d Ticks direkt nach dem Aufbau" % [sim.state.grid.cell_count, TICKS, FULL_TICKS])
	else:
		lines.append("Dauerlauf: T8 (%d Felder), %d Ticks nach %d Ticks Vorlauf" % [sim.state.grid.cell_count, TICKS, WARMUP])
	lines.append("Pilzfelder: Mittel %d, kleinste %d, größte %d · Partikel %d · Lockwolke: fehlt noch (S8)" % [cells_sum / TICKS, cells_min, cells_max, sim.state.particle_cell.size()])
	lines.append("")
	lines.append("| Schritt | Mittel ms | Höchst ms |")
	lines.append("|---|---:|---:|")
	var keys: Array = sum.keys()
	keys.sort()
	for key in keys:
		lines.append("| %s | %.3f | %.3f |" % [key, sum[key] / 1000.0 / TICKS, peak[key] / 1000.0])
	lines.append("| **Tick gesamt** | **%.3f** | **%.3f** |" % [total_sum / 1000.0 / TICKS, total_peak / 1000.0])
	lines.append("")
	lines.append("Ziel am PC: %.1f ms je Tick (Plan 8.1)" % TICK_BUDGET_MS)
	return lines


## Vorab-Messung (S2): ein Durchlauf über alle Felder bzw. 25 %, je Feld 6 Nachbarn.
func _pre_measurement() -> void:
	const ROUNDS := 200
	var t0 := Time.get_ticks_usec()
	var loader := LevelLoader.new()
	if not loader.load_file(LEVEL):
		print(loader.errors)
		return
	var state := loader.build_state()
	var load_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var n := state.grid.cell_count
	var neighbors := state.grid.neighbors
	var values := PackedInt64Array()
	values.resize(n)
	for i in n:
		values[i] = (i * 7919) % 10_000
	var result := PackedInt64Array()
	result.resize(n)
	var t1 := Time.get_ticks_usec()
	for _r in ROUNDS:
		_pass(range(n), values, result, neighbors)
	var pass_all_ms := (Time.get_ticks_usec() - t1) / 1000.0 / ROUNDS
	var t2 := Time.get_ticks_usec()
	for _r in ROUNDS:
		_pass(range(0, n, 4), values, result, neighbors)
	var pass_active_ms := (Time.get_ticks_usec() - t2) / 1000.0 / ROUNDS
	print("Vorab-Messung (S2), Level T8: %d Felder" % n)
	print("  Laden und Aufbauen:                %7.1f ms (einmalig)" % load_ms)
	print("  Durchlauf alle Felder, 6 Nachbarn: %7.3f ms" % pass_all_ms)
	print("  Durchlauf 25 %% der Felder:          %7.3f ms" % pass_active_ms)
	print("  Ziel je Tick am PC:                %7.1f ms" % TICK_BUDGET_MS)


func _pass(cells: Array, values: PackedInt64Array, result: PackedInt64Array, neighbors: PackedInt32Array) -> void:
	for i in cells:
		var base: int = i * 6
		var sum := values[i] * 2
		for d in 6:
			var nb := neighbors[base + d]
			if nb >= 0:
				sum += values[nb]
		result[i] = sum >> 3
