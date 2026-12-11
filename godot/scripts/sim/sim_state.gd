extends RefCounted
## Zustand der Simulation (`sim state`), Simulationsplan Abschnitt 3.
## Alle Felddaten liegen in Arrays mit der Feldnummer als Index.
## Dieser Stand enthält die Daten bis Schritt S5.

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

## Geglätteter Durchfluss an Nahrung je Tick (`flow`), in UNIT.
var flow: PackedInt64Array
## Ticks ohne nennenswerten Durchfluss (`idle`).
var idle: PackedInt32Array
## Abbaugrenze für `idle` je Feld (`idle_limit`), je nach Art des Feldes.
var idle_limit: PackedInt32Array
## Bitfeld je Feld (`flags`), siehe FLAG_*.
var flags: PackedByteArray

const FLAG_RETRACT := 1     # zum Abbau vorgemerkt
const FLAG_ANCHOR := 2      # Anker (S8)
const FLAG_ANCHOR_LINK := 4 # ungenutzt: keine Ankerverbindung (F216)
const FLAG_SEEN := 8        # vom Pilz gesehen (Nebel)
const FLAG_FRONT := 16      # Pilzfeld an der Wachstumsfront
const FLAG_DEPOSIT := 32    # Feld eines Nahrungsvorkommens, das noch Nahrung hat
const FLAG_MIGRATE := 64    # wird zum Wandern abgebaut (F158)

## Geruch der Nahrungsvorkommen (`scent`), Plan 6.3.
var scent: PackedInt64Array
## Spur der Partikel (`trail`), Plan 6.3 (ab S6).
var trail: PackedInt64Array
## Schleimspur (`residue`, F214): verbleibende Ticks, in denen ein verlassenes
## Feld nur mit Lockwolke wieder bewachsen wird. Nicht zu verwechseln mit der
## Partikelspur `trail`.
var residue: PackedInt32Array
## Werkzeuge (S8, Plan Schritt 8). Wolken: Mittelpunkt und Alter in Ticks.
var lure_center := PackedInt32Array()
var lure_age := PackedInt32Array()
var repel_center := PackedInt32Array()
var repel_age := PackedInt32Array()
## Stärke der Lockwolken je Feld (`lure`), 0 = nicht gelockt.
var lure: PackedInt64Array
## In einer Abschreckwolke (`repel`): 1, sonst 0.
var repel: PackedByteArray
## Anker (`anchors`): Felder.
var anchors := PackedInt32Array()
## Expansionsdrang (`drive`): 0 niedrig, 1 mittel, 2 hoch; gewünschte Stufe und
## Tick, ab dem sie wirkt (F130b).
var drive := 1
var drive_pending := 1
var drive_switch_tick := 0
## Fundstücke (`items`): Feld, Art, Wert (0 = aufgebraucht).
var item_cell := PackedInt32Array()
var item_kind := PackedStringArray()
var item_value := PackedInt64Array()
## Hauptteil (`main_part`, F138, F198, F216, F218): 1 = Feld gehört zum Hauptteil.
var main_mark: PackedByteArray
## Level verloren, weil der Hauptteil gestorben ist (F134).
var lost := false
## Levelende (S11): Mindestbiomasse im Licht (ganze B) und Mindestzahl Sporen
## aus dem Level; Hunger-Zähler, Phasen, Sporen, Sterne, Ergebnis.
var fruit_min_b := 0
var min_spores := 0
var hunger_ticks := 0
var hungry := false
var prepared := false
var can_fruit := false
var sporulating := false
var spore_paused := false
var spore_ticks := 0
var spores := 0
var stars := 0
var result := 0
const RESULT_RUNNING := 0
const RESULT_WON := 1
const RESULT_FAILED := 2   # zu wenig Sporen (F142)
## Türen (F172, F219): Nummer aus dem Level, Felder, Stromkreis-Tür ja/nein,
## Anschlusspunkte A und B (feine Felder), offen ja/nein.
var door_id := PackedInt32Array()
var door_cells: Array[PackedInt32Array] = []
var door_circuit := PackedByteArray()
var door_a: Array[PackedInt32Array] = []
var door_b: Array[PackedInt32Array] = []
var door_open := PackedByteArray()
## Schalter (F124, F220): Felder, Ziel-Tür (Stelle in door_*), 1 = öffnet,
## 0 = schließt; Zustand 0 unberührt, 1 berührt, 2 ausgelöst (verbraucht).
var switch_cells: Array[PackedInt32Array] = []
var switch_door := PackedInt32Array()
var switch_opens := PackedByteArray()
var switch_state := PackedByteArray()
## Bakterien (F104, F225–F227): Feld und Nahrung (0 = gefressen).
var bact_cell := PackedInt32Array()
var bact_food := PackedInt64Array()
## Partikel (Plan 6.2): Feld und Richtung (0–5) je Partikel.
var particle_cell := PackedInt32Array()
var particle_dir := PackedByteArray()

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
	flow = PackedInt64Array()
	flow.resize(n)
	idle = PackedInt32Array()
	idle.resize(n)
	idle_limit = PackedInt32Array()
	idle_limit.resize(n)
	flags = PackedByteArray()
	flags.resize(n)
	scent = PackedInt64Array()
	scent.resize(n)
	trail = PackedInt64Array()
	trail.resize(n)
	residue = PackedInt32Array()
	residue.resize(n)
	lure = PackedInt64Array()
	lure.resize(n)
	repel = PackedByteArray()
	repel.resize(n)
	main_mark = PackedByteArray()
	main_mark.resize(n)


func is_slime(i: int) -> bool:
	return biomass[i] > 0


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


## Level zu Ende (gewonnen, nicht geschafft oder verloren)?
func finished() -> bool:
	return lost or result != RESULT_RUNNING


## Phase als Text (Plan 3.1): normal, Hunger, vorbereitet, Sporenbildung, gewonnen,
## nicht geschafft, verloren.
func phase() -> String:
	if lost:
		return "verloren"
	if result == RESULT_WON:
		return "gewonnen"
	if result == RESULT_FAILED:
		return "nicht geschafft"
	if sporulating:
		return "Sporenbildung"
	if prepared:
		return "vorbereitet"
	if hungry:
		return "Hunger"
	return "normal"


## Öffnet oder schließt Tür `k` im Gelände (Wand-Bit der Türfelder).
func set_door(k: int, open: bool) -> void:
	door_open[k] = 1 if open else 0
	for i in door_cells[k]:
		if open:
			terrain[i] &= ~TERRAIN_WALL
		else:
			terrain[i] |= TERRAIN_WALL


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
	ctx.update(flow.to_byte_array())
	ctx.update(idle.to_byte_array())
	ctx.update(idle_limit.to_byte_array())
	ctx.update(flags)
	ctx.update(scent.to_byte_array())
	ctx.update(trail.to_byte_array())
	ctx.update(residue.to_byte_array())
	ctx.update(lure.to_byte_array())
	ctx.update(repel)
	ctx.update(main_mark)
	var tools := PackedInt64Array([drive, drive_pending, drive_switch_tick, 1 if lost else 0,
		fruit_min_b, min_spores, hunger_ticks, int(hungry), int(prepared), int(can_fruit),
		int(sporulating), int(spore_paused), spore_ticks, spores, stars, result])
	for arr in [lure_center, lure_age, repel_center, repel_age, anchors, item_cell]:
		tools.append(arr.size())
		for v in arr:
			tools.append(v)
	tools.append_array(item_value)
	for arr in [door_open, switch_state, bact_cell, bact_food]:
		tools.append(arr.size())
		for v in arr:
			tools.append(v)
	ctx.update(tools.to_byte_array())
	var counts := PackedInt64Array([particle_cell.size()])
	ctx.update(counts.to_byte_array())
	if not particle_cell.is_empty():   # leere Arrays nimmt HashingContext nicht an
		ctx.update(particle_cell.to_byte_array())
		ctx.update(particle_dir)
	return ctx.finish().hex_encode()
