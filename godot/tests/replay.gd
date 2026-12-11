extends SceneTree
## Spielt eine Befehlsliste ohne Grafik ab und schreibt die Auswertung
## (Simulationsplan Abschnitt 10.2, 10.3).
## Aufruf: godot --headless --path godot -s res://tests/replay.gd -- BEFEHLSLISTE AUSGABEORDNER
## Ergebnis im Ausgabeordner: verlauf.csv (alle 10 Ticks), ergebnis.txt, ende.png

const Commands := preload("res://scripts/sim/commands.gd")
const LevelLoader := preload("res://scripts/sim/level_loader.gd")
const Simulation := preload("res://scripts/sim/simulation.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")
const SimConfig := preload("res://scripts/sim/sim_config.gd")
const SnapshotImage := preload("res://tests/snapshot_image.gd")

const CSV_EVERY := 10


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		print("Aufruf: … -s res://tests/replay.gd -- BEFEHLSLISTE AUSGABEORDNER")
		quit(1)
		return
	var file := FileAccess.open(args[0], FileAccess.READ)
	if file == null:
		print("Befehlsliste nicht lesbar: " + args[0])
		quit(1)
		return
	var cmds := Commands.new()
	if not cmds.parse_text(file.get_as_text(), args[0]):
		for e in cmds.errors:
			print(e)
		quit(1)
		return
	var loader := LevelLoader.new()
	if not loader.load_file(cmds.level_path):
		for e in loader.errors:
			print(e)
		quit(1)
		return
	loader.seed_value = cmds.seed_value
	var sim := Simulation.new(loader.build_state())
	sim.commands = cmds
	DirAccess.make_dir_recursive_absolute(args[1])
	var csv := FileAccess.open(args[1].path_join("verlauf.csv"), FileAccess.WRITE)
	csv.store_line("tick;pilzfelder;nahrung;energie;biomasse;verdaut;gewachsen;phase;sporen")
	var t0 := Time.get_ticks_usec()
	for _t in cmds.ticks:
		sim.tick()
		if sim.state.tick % CSV_EVERY == 0:
			csv.store_line(_row(sim))
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	csv.close()
	var lines := PackedStringArray([
		"Level: " + cmds.level_path,
		"Seed: %d" % cmds.seed_value,
		"Ticks: %d" % sim.state.tick,
		"Ergebnis: %s" % sim.state.phase(),
		"Sporen: %d · Sterne: %d" % [sim.state.spores, sim.state.stars],
		"Pilzfelder: %d" % sim.slime_cells.size(),
		"Biomasse: %s B" % _u(SimState.total(sim.state.biomass)),
		"Prüfsumme: " + sim.state.checksum(),
		"Rechenzeit: %.1f ms (%.2f ms je Tick)" % [ms, ms / maxi(1, cmds.ticks)],
		"",
		"Ereignisse:",
	])
	for e in cmds.events:
		lines.append("  Tick %d: %s" % [e["tick"], e["text"]])
	var out := FileAccess.open(args[1].path_join("ergebnis.txt"), FileAccess.WRITE)
	out.store_string("\n".join(lines) + "\n")
	out.close()
	SnapshotImage.render(sim.state).save_png(args[1].path_join("ende.png"))
	print("\n".join(lines))
	quit(0)


func _row(sim) -> String:
	var s: SimState = sim.state
	return "%d;%d;%s;%s;%s;%s;%d;%s;%d" % [s.tick, sim.slime_cells.size(), _u(SimState.total(s.food)),
		_u(SimState.total(s.energy)), _u(SimState.total(s.biomass)), _u(sim.totals["digested"]), sim.cells_grown,
		s.phase(), s.spores]


## Menge in ganzen Einheiten mit Komma (für Excel).
func _u(amount: int) -> String:
	return ("%.2f" % (amount / float(SimConfig.UNIT))).replace(".", ",")
