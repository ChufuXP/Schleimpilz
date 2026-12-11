extends RefCounted
## Zustand der Simulation (`sim state`), Simulationsplan Abschnitt 3.
## Alle Felddaten liegen in Arrays mit der Feldnummer als Index.
## Dieser Stand enthält die Daten, die Schritt S2 braucht.

const HexGrid := preload("res://scripts/sim/hex_grid.gd")

## Bits im Gelände (`terrain`).
const TERRAIN_WALL := 1
const TERRAIN_DOOR := 2
const LIGHT_SHIFT := 2      # Bits 2–3: Helligkeit
const MOISTURE_SHIFT := 4   # Bits 4–5: Feuchte
const FIELD_MASK := 3

## Helligkeit (`light`) und Feuchte (`moisture`).
const LIGHT_NORMAL := 0
const LIGHT_BRIGHT := 1
const LIGHT_DARK := 2
const MOISTURE_NORMAL := 0
const MOISTURE_DRY := 1
const MOISTURE_WET := 2

var grid: HexGrid
## Grobes Raster des Levels (Prototyp-Raster).
var coarse_width: int
var coarse_height: int
## Grobes Feld je feinem Feld (Nummer im groben Raster).
var coarse_index: PackedInt32Array

var terrain: PackedByteArray
## Geländekombination 0–8 = Helligkeit × 3 + Feuchte.
var terrain_class: PackedByteArray

## Nahrung (`food`), Energie (`energy`), Biomasse (`biomass`), in UNIT.
var food: PackedInt64Array
var energy: PackedInt64Array
var biomass: PackedInt64Array

var start_cell: int = -1
var tick: int = 0
var seed_value: int = 0


func _init(fine_width: int, fine_height: int) -> void:
	grid = HexGrid.new(fine_width, fine_height)
	var n := grid.cell_count
	coarse_index = PackedInt32Array()
	coarse_index.resize(n)
	terrain = PackedByteArray()
	terrain.resize(n)
	terrain_class = PackedByteArray()
	terrain_class.resize(n)
	food = PackedInt64Array()
	food.resize(n)
	energy = PackedInt64Array()
	energy.resize(n)
	biomass = PackedInt64Array()
	biomass.resize(n)


func is_wall(i: int) -> bool:
	return terrain[i] & TERRAIN_WALL != 0


func light_of(i: int) -> int:
	return (terrain[i] >> LIGHT_SHIFT) & FIELD_MASK


func moisture_of(i: int) -> int:
	return (terrain[i] >> MOISTURE_SHIFT) & FIELD_MASK


## Summe eines Mengen-Arrays.
static func total(values: PackedInt64Array) -> int:
	var sum := 0
	for v in values:
		sum += v
	return sum


## Prüfsumme (`checksum`) über den ganzen Zustand, Plan Abschnitt 3.6.
## SHA-256 über die Bytes aller Arrays; gleich auf allen Geräten.
func checksum() -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var header := PackedInt64Array([grid.width, grid.height, tick, seed_value, start_cell])
	ctx.update(header.to_byte_array())
	ctx.update(terrain)
	ctx.update(food.to_byte_array())
	ctx.update(energy.to_byte_array())
	ctx.update(biomass.to_byte_array())
	return ctx.finish().hex_encode()
