extends RefCounted
## Hexraster (`hex grid`) im Format „odd-r“ wie im Prototyp: ungerade Zeilen
## sind um ein halbes Feld nach rechts versetzt. Ein Feld (`cell`) wird über
## seine Nummer `i = row * width + col` angesprochen.
##
## Richtungen (`direction`) 0–5: Ost, Nordost, Nordwest, West, Südwest, Südost.
## Nach links drehen = +1, nach rechts = +5, Gegenrichtung = +3 (jeweils mod 6).
##
## Mittelpunkte werden in ganzzahligen Einheiten (`center units`) angegeben:
## x in halben Feldbreiten, y in halben Radien. Der echte Abstand zum Quadrat
## ist dann proportional zu 3·dx² + dy². So kommt keine Kommazahl vor (F188).

const DIRECTIONS := 6

const EVEN_ROW_OFFSETS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]
const ODD_ROW_OFFSETS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 1),
]

var width: int
var height: int
var cell_count: int
## Nachbartabelle (`neighbors`): Eintrag `i * 6 + Richtung`, −1 = außerhalb.
var neighbors: PackedInt32Array


func _init(grid_width: int, grid_height: int) -> void:
	width = grid_width
	height = grid_height
	cell_count = width * height
	neighbors = PackedInt32Array()
	neighbors.resize(cell_count * DIRECTIONS)
	for row in height:
		var offsets: Array[Vector2i] = ODD_ROW_OFFSETS if row & 1 else EVEN_ROW_OFFSETS
		for col in width:
			var i := row * width + col
			for d in DIRECTIONS:
				var c := col + offsets[d].x
				var r := row + offsets[d].y
				neighbors[i * DIRECTIONS + d] = r * width + c if in_bounds(c, r) else -1


func in_bounds(col: int, row: int) -> bool:
	return col >= 0 and col < width and row >= 0 and row < height


func index(col: int, row: int) -> int:
	return row * width + col


func col_of(i: int) -> int:
	return i % width


@warning_ignore("integer_division")
func row_of(i: int) -> int:
	return i / width


## Nachbar von Feld `i` in Richtung `direction`, −1 = außerhalb.
func neighbor(i: int, direction: int) -> int:
	return neighbors[i * DIRECTIONS + direction]


## Abstand in Feldern (Hex-Schritte), wie `hexDist` im Prototyp.
func distance(a: int, b: int) -> int:
	return offset_distance(col_of(a), row_of(a), col_of(b), row_of(b))


@warning_ignore("integer_division")
static func offset_distance(col_a: int, row_a: int, col_b: int, row_b: int) -> int:
	var ax := col_a - (row_a - (row_a & 1)) / 2
	var bx := col_b - (row_b - (row_b & 1)) / 2
	var dx := ax - bx
	var dz := row_a - row_b
	var dy := -dx - dz
	return maxi(absi(dx), maxi(absi(dy), absi(dz)))


## Mittelpunkt eines Feldes in ganzzahligen Einheiten (siehe oben).
static func center_units(col: int, row: int) -> Vector2i:
	return Vector2i(2 * col + (row & 1), 3 * row)


## Grobes Feld (`coarse cell`), in dem der Mittelpunkt eines feinen Feldes liegt.
## `scale` = feine Felder je Richtung pro grobem Feld (F196).
## Bei Gleichstand gewinnt das grobe Feld mit der kleineren Zeile, dann Spalte.
@warning_ignore("integer_division")
static func coarse_of_fine(fine_col: int, fine_row: int, scale: int, coarse_width: int, coarse_height: int) -> Vector2i:
	var fine_center := center_units(fine_col, fine_row)
	var best := Vector2i(-1, -1)
	var best_distance := -1
	var base_row := fine_row / scale
	var base_col := fine_col / scale
	for r in range(base_row - 1, base_row + 2):
		if r < 0 or r >= coarse_height:
			continue
		for c in range(base_col - 1, base_col + 2):
			if c < 0 or c >= coarse_width:
				continue
			var coarse_center := center_units(c, r) * scale
			var dx := fine_center.x - coarse_center.x
			var dy := fine_center.y - coarse_center.y
			var d := 3 * dx * dx + dy * dy
			if best_distance < 0 or d < best_distance:
				best_distance = d
				best = Vector2i(c, r)
	return best


## Feines Feld, dessen Mittelpunkt genau auf dem Mittelpunkt eines groben Feldes liegt.
## Gilt für gerade `scale` (derzeit 2).
@warning_ignore("integer_division")
static func fine_of_coarse_center(coarse_col: int, coarse_row: int, scale: int) -> Vector2i:
	return Vector2i(scale * coarse_col + (scale / 2) * (coarse_row & 1), scale * coarse_row)
