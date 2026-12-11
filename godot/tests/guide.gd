extends SceneTree
## Führt den Pilz mit Lockwolken zu Zielen und schreibt die Befehlsliste
## (Werkzeug für Test-Level, Vorstufe des Test-Spielers, F192).
##
## Aufruf: godot --headless --path godot -s res://tests/guide.gd -- LEVEL ZIELE TICKS AUSGABE [EXTRA …]
## ZIELE: feine Koordinaten, mehrere mit „;“ getrennt (x,y;x,y). Ist ein Ziel
## erreicht (Pilz auf dem Feld), gilt das nächste. Alle EVERY Ticks wird die
## Lockwolke STEP Felder vor das zielnächste Pilzfeld gesetzt (Weg um Wände,
## Türen gelten als begehbar).
## EXTRA: zusätzliche Befehle, „WANN:befehl:argument“. WANN ist ein Tick, „Zk“
## (wenn Ziel k erreicht ist) oder „Zk+n“ (n Ticks danach). Alte Form für den
## Anker: „X,Y@TICK“.

const LevelLoader := preload("res://scripts/sim/level_loader.gd")
const Simulation := preload("res://scripts/sim/simulation.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")

const EVERY := 40
const STEP := 8


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 4:
		print("Aufruf: … -s res://tests/guide.gd -- LEVEL ZIELE TICKS AUSGABE [WANN:befehl:argument …]")
		quit(1)
		return
	var loader := LevelLoader.new()
	if not loader.load_file(args[0]):
		print(loader.errors)
		quit(1)
		return
	var state := loader.build_state()
	var sim := Simulation.new(state)
	var g := state.grid
	var targets := PackedInt32Array()
	for t_text in args[1].split(";", false):
		var xy := t_text.split(",")
		targets.append(g.index(xy[0].to_int(), xy[1].to_int()))
	var ticks := args[2].to_int()
	# Zusatzbefehle: [tick oder -1, ziel_nr oder 0, verzögerung, befehl, argument]
	var extras: Array = []
	for k in range(4, args.size()):
		var e := args[k]
		if e.contains("@"):
			extras.append([e.get_slice("@", 1).to_int(), 0, 0, "anker", e.get_slice("@", 0)])
			continue
		var when := e.get_slice(":", 0)
		var entry := [-1, 0, 0, e.get_slice(":", 1), e.get_slice(":", 2)]
		if when.begins_with("Z"):
			entry[1] = when.substr(1).get_slice("+", 0).to_int()
			entry[2] = when.get_slice("+", 1).to_int() if when.contains("+") else 0
		else:
			entry[0] = when.to_int()
		extras.append(entry)
	var goal := 0
	var reached_at := PackedInt32Array()
	reached_at.resize(targets.size())
	reached_at.fill(-1)
	var dist := _distances(state, targets[0])
	var lines := PackedStringArray(["level = " + args[0], "seed = %d" % state.seed_value, "ticks = %d" % ticks])
	var lure_at := -1
	for t in ticks:
		for e in extras:
			var due: bool = e[0] == t
			if e[1] > 0 and reached_at[e[1] - 1] >= 0 and reached_at[e[1] - 1] + e[2] == t:
				due = true
			if due:
				var cmd_args := PackedStringArray([e[4]]) if e[4] != "" else PackedStringArray()
				sim.commands.add(t, e[3], cmd_args)
				lines.append(("%d %s %s" % [t, e[3], e[4]]).strip_edges())
		if goal < targets.size() and t % EVERY == 0:
			var front := -1
			for i in sim.slime_cells:
				if dist[i] >= 0 and (front < 0 or dist[i] < dist[front]):
					front = i
			if front >= 0:
				var c := front
				for _s in STEP:
					var best := c
					for d in 6:
						var nb := g.neighbors[c * 6 + d]
						if nb >= 0 and dist[nb] >= 0 and dist[nb] < dist[best]:
							best = nb
					c = best
				if c != lure_at:
					if lure_at >= 0 and state.lure_center.size() > 0:
						sim.commands.add(t, "lock_weg", PackedStringArray(["1"]))
						lines.append("%d lock_weg 1" % t)
					var pos := "%d,%d" % [g.col_of(c), g.row_of(c)]
					sim.commands.add(t, "lock", PackedStringArray([pos]))
					lines.append("%d lock %s" % [t, pos])
					lure_at = c
		sim.tick()
		while goal < targets.size() and state.biomass[targets[goal]] > 0:
			reached_at[goal] = t
			print("Ziel %d erreicht bei Tick %d" % [goal + 1, t])
			goal += 1
			if goal < targets.size():
				dist = _distances(state, targets[goal])
	var f := FileAccess.open(args[3], FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	print("Ziele erreicht: %s; Pilzfelder am Ende %d; Biomasse %.1f B; Phase %s; Sporen %d; Sterne %d" % [str(reached_at), sim.slime_cells.size(), SimState.total(state.biomass) / 10000.0, state.phase(), state.spores, state.stars])
	for e in sim.commands.events:
		var text: String = e["text"]
		if not text.begins_with("Befehl: lock") and not text.contains("verflogen") and not text.contains("Teil") and not text.contains("Netz zerrissen"):
			print("  Tick %d: %s" % [e["tick"], text])
	quit(0)


## Weg zum Ziel um Wände; Türfelder gelten als begehbar.
static func _distances(state: SimState, target: int) -> PackedInt32Array:
	var dist := PackedInt32Array()
	dist.resize(state.grid.cell_count)
	dist.fill(-1)
	dist[target] = 0
	var queue := PackedInt32Array([target])
	var k := 0
	while k < queue.size():
		var i := queue[k]
		k += 1
		for d in 6:
			var nb := state.grid.neighbors[i * 6 + d]
			if nb >= 0 and dist[nb] < 0 and (not state.is_wall(nb) or state.terrain[nb] & SimState.TERRAIN_DOOR):
				dist[nb] = dist[i] + 1
				queue.append(nb)
	return dist
