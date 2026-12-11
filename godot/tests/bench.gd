extends SceneTree
## Leistungsmessung (`bench`), Simulationsplan Abschnitt 8.
## Stand S2: Vorab-Messung. Sie misst, wie lange GDScript für einen typischen
## Durchlauf über alle Felder braucht (jedes Feld liest seine 6 Nachbarn und
## schreibt ein Ergebnis), noch ohne echte Simulationsregeln.
## Aufruf: godot --headless --path godot -s res://tests/bench.gd

const LevelLoader := preload("res://scripts/sim/level_loader.gd")
const HexGrid := preload("res://scripts/sim/hex_grid.gd")

const LEVEL := "res://levels/t8_prototyp_level1.txt"
const ROUNDS := 200
const TICK_BUDGET_MS := 5.0   # Ziel am PC je Tick (Plan 8.1)


func _initialize() -> void:
	var t0 := Time.get_ticks_usec()
	var loader := LevelLoader.new()
	if not loader.load_file(LEVEL):
		print(loader.errors)
		quit(1)
		return
	var state := loader.build_state()
	var load_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var grid := state.grid
	var n := grid.cell_count
	var neighbors := grid.neighbors
	var values := PackedInt64Array()
	values.resize(n)
	for i in n:
		values[i] = (i * 7919) % 10_000
	var result := PackedInt64Array()
	result.resize(n)

	# Durchlauf A: alle Felder, 6 Nachbarn lesen (z. B. Spur verteilen)
	var t1 := Time.get_ticks_usec()
	for _r in ROUNDS:
		for i in n:
			var base := i * 6
			var sum := values[i] * 2
			for d in 6:
				var nb := neighbors[base + d]
				if nb >= 0:
					sum += values[nb]
			result[i] = sum >> 3
		var swap := values
		values = result
		result = swap
	var pass_all_ms := (Time.get_ticks_usec() - t1) / 1000.0 / ROUNDS

	# Durchlauf B: nur jedes vierte Feld (z. B. nur Pilzfelder bei 25 % Bedeckung)
	var active := PackedInt32Array()
	for i in range(0, n, 4):
		active.append(i)
	var t2 := Time.get_ticks_usec()
	for _r in ROUNDS:
		for i in active:
			var base := i * 6
			var sum := values[i] * 2
			for d in 6:
				var nb := neighbors[base + d]
				if nb >= 0:
					sum += values[nb]
			result[i] = sum >> 3
	var pass_active_ms := (Time.get_ticks_usec() - t2) / 1000.0 / ROUNDS

	print("Vorab-Messung (S2), Level T8: %d Felder" % n)
	print("  Laden und Aufbauen:                %7.1f ms (einmalig)" % load_ms)
	print("  Durchlauf alle Felder, 6 Nachbarn: %7.3f ms" % pass_all_ms)
	print("  Durchlauf 25 %% der Felder:          %7.3f ms" % pass_active_ms)
	print("  Ziel je Tick am PC:                %7.1f ms" % TICK_BUDGET_MS)
	print("  → Durchläufe über alle Felder je Tick im Ziel: %.1f" % (TICK_BUDGET_MS / pass_all_ms))
	quit(0)
