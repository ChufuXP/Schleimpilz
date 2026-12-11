extends SceneTree
## Führt den Pilz mit Lockwolken zu einem Ziel und schreibt die Befehlsliste
## (Werkzeug für Test-Level, Vorstufe des Test-Spielers, F192).
##
## Aufruf: godot --headless --path godot -s res://tests/guide.gd -- LEVEL ZIEL_X,ZIEL_Y TICKS AUSGABE [ANKER_X,ANKER_Y@TICK]
## ZIEL in feinen Koordinaten. Alle EVERY Ticks wird die Lockwolke STEP Felder
## vor das zielnächste Pilzfeld gesetzt (Weg um Wände).

const LevelLoader := preload("res://scripts/sim/level_loader.gd")
const Simulation := preload("res://scripts/sim/simulation.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")

const EVERY := 40
const STEP := 8


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 4:
		print("Aufruf: … -s res://tests/guide.gd -- LEVEL ZIEL_X,ZIEL_Y TICKS AUSGABE [ANKER_X,ANKER_Y@TICK]")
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
	var xy := args[1].split(",")
	var target := g.index(xy[0].to_int(), xy[1].to_int())
	var ticks := args[2].to_int()
	var anchor_tick := -1
	var anchor_text := ""
	if args.size() >= 5:
		anchor_text = args[4].get_slice("@", 0)
		anchor_tick = args[4].get_slice("@", 1).to_int()
	var dist := _distances(state, target)
	var lines := PackedStringArray(["level = " + args[0], "seed = %d" % state.seed_value, "ticks = %d" % ticks])
	var lure_at := -1
	var reached := -1
	for t in ticks:
		if t == anchor_tick:
			sim.commands.add(t, "anker", PackedStringArray([anchor_text]))
			lines.append("%d anker %s" % [t, anchor_text])
		if t % EVERY == 0:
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
					if lure_at >= 0:
						sim.commands.add(t, "lock_weg", PackedStringArray(["1"]))
						lines.append("%d lock_weg 1" % t)
					var pos := "%d,%d" % [g.col_of(c), g.row_of(c)]
					sim.commands.add(t, "lock", PackedStringArray([pos]))
					lines.append("%d lock %s" % [t, pos])
					lure_at = c
		sim.tick()
		if reached < 0 and state.biomass[target] > 0:
			reached = t
	var f := FileAccess.open(args[3], FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	print("Ziel erreicht bei Tick %d; Pilzfelder am Ende %d; Biomasse %.1f B" % [reached, sim.slime_cells.size(), SimState.total(state.biomass) / 10000.0])
	for e in sim.commands.events:
		if e["text"].contains("abgelehnt") or e["text"].contains("Happen") or e["text"].contains("anker"):
			print("  Tick %d: %s" % [e["tick"], e["text"]])
	quit(0)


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
			if nb >= 0 and dist[nb] < 0 and not state.is_wall(nb):
				dist[nb] = dist[i] + 1
				queue.append(nb)
	return dist
