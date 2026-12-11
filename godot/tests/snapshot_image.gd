extends RefCounted
## Zustandsbild (`snapshot`) als Bild, Simulationsplan Abschnitt 10.4.
## Keine Spielgrafik, sondern ein Prüfbild: Jedes feine Feld ist ein kleines
## Rechteck; ungerade Zeilen sind wie im Raster um ein halbes Feld versetzt.

const SimState := preload("res://scripts/sim/sim_state.gd")

const CELL_W := 6   # Pixel je Feld waagrecht (gerade Zahl wegen des Versatzes)
const CELL_H := 5   # Pixel je Feld senkrecht

const COLOR_WALL := Color8(40, 36, 34)
const COLOR_FLOOR := Color8(92, 70, 48)
const COLOR_FOOD := Color8(70, 190, 80)
const COLOR_SLIME := Color8(250, 215, 40)
const COLOR_START := Color8(230, 40, 40)


static func render(state: SimState) -> Image:
	var grid := state.grid
	var image := Image.create_empty(grid.width * CELL_W + CELL_W / 2, grid.height * CELL_H, false, Image.FORMAT_RGB8)
	image.fill(Color.BLACK)
	for i in grid.cell_count:
		var col := grid.col_of(i)
		var row := grid.row_of(i)
		var x := col * CELL_W + (CELL_W / 2 if row & 1 else 0)
		image.fill_rect(Rect2i(x, row * CELL_H, CELL_W, CELL_H), _cell_color(state, i))
	return image


static func _cell_color(state: SimState, i: int) -> Color:
	if state.is_wall(i):
		return COLOR_WALL
	var c := COLOR_FLOOR
	match state.light_of(i):
		SimState.LIGHT_BRIGHT:
			c = c.lightened(0.55)
		SimState.LIGHT_DARK:
			c = c.darkened(0.5)
	match state.moisture_of(i):
		SimState.MOISTURE_WET:
			c = c.lerp(Color8(60, 110, 200), 0.45)
		SimState.MOISTURE_DRY:
			c = c.lerp(Color8(220, 200, 150), 0.45)
	if state.residue[i] > 0:
		c = c.lerp(Color8(150, 120, 210), 0.6)   # Schleimspur (F214), wie v9 violett
	if state.food[i] > 0:
		c = COLOR_FOOD
	if state.biomass[i] > 0:
		# Dicke sichtbar machen: 1 B blass, ab 4 B kräftig (Adern).
		var b := clampf(float(state.biomass[i]) / 10_000.0, 1.0, 4.0)
		c = COLOR_SLIME.lerp(Color8(255, 250, 200), (4.0 - b) / 3.0 * 0.8)
	if i == state.start_cell:
		c = COLOR_START
	return c
