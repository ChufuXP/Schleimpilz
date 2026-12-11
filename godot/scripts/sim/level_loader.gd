extends RefCounted
## Level-Lader (`level loader`), Simulationsplan Abschnitt 9 (F191).
##
## Liest eine Level-Datei im groben Prototyp-Raster und baut daraus den
## Startzustand im feinen Raster (F196). Fehler werden mit Zeilennummer in
## `errors` gesammelt; ist die Liste nicht leer, gibt es keinen Zustand.
##
## Aufbau der Datei:
## - Kopf: Zeilen `schlüssel = wert`; Zeilen, die mit `#` beginnen, sind Kommentare.
## - Abschnitte `[walls]`, `[light]`, `[moisture]`: je ein Zeichen pro grobem Feld.
##   Hinter dem Abschnittsnamen darf ein Kommentar stehen. In den Karten ist `#`
##   eine Wand und kein Kommentar. `[light]` und `[moisture]` sind freiwillig.
## - Abschnitt `[objects]`: eine Zeile je Objekt, Kommentare mit `#`.

const SimConfig := preload("res://scripts/sim/sim_config.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")
const HexGrid := preload("res://scripts/sim/hex_grid.gd")

const MAP_SECTIONS := ["walls", "light", "moisture"]
const WALL_CHARS := {".": 0, "#": 1, "D": 2}
const LIGHT_CHARS := {".": SimState.LIGHT_NORMAL, "h": SimState.LIGHT_BRIGHT, "d": SimState.LIGHT_DARK}
const MOISTURE_CHARS := {".": SimState.MOISTURE_NORMAL, "t": SimState.MOISTURE_DRY, "n": SimState.MOISTURE_WET}
const OBJECT_TYPES := ["food", "bacteria", "item", "door", "switch"]
## Fundstück-Arten (F125b): snack = Happen, Nahrung auf einmal (F169).
const ITEM_KINDS := ["snack"]

var errors: PackedStringArray = []
var source_name := ""

# Gelesene Werte
var level_name := ""
var seed_value := 0
var coarse_width := 0
var coarse_height := 0
var start := Vector2i(-1, -1)
var start_biomass := 0
var fruit_min_biomass := 0
var min_spores := 0
var maps := {}            # Abschnittsname → Array[String]
var map_lines := {}       # Abschnittsname → Zeilennummer des Abschnitts
## Objekte: je ein Dictionary mit `type`, `line` und den gelesenen Werten.
var objects: Array[Dictionary] = []


## Liest eine Datei. Gibt true zurück, wenn sie fehlerfrei ist.
func load_file(path: String) -> bool:
	source_name = path
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		errors.append("%s: Datei nicht lesbar (%s)" % [path, error_string(FileAccess.get_open_error())])
		return false
	return parse_text(file.get_as_text())


## Liest den Text einer Level-Datei. Gibt true zurück, wenn er fehlerfrei ist.
func parse_text(text: String) -> bool:
	var section := ""
	var header := {}
	var lines := text.replace("\r\n", "\n").split("\n")
	for n in lines.size():
		var line_no := n + 1
		var raw: String = lines[n]
		var stripped := raw.strip_edges()
		if stripped.begins_with("["):
			var close := stripped.find("]")
			if close < 0:
				_error(line_no, "Abschnittsname ohne „]“")
				continue
			section = stripped.substr(1, close - 1).strip_edges()
			if section in MAP_SECTIONS:
				if maps.has(section):
					_error(line_no, "Abschnitt [%s] doppelt" % section)
				maps[section] = []
				map_lines[section] = line_no
			elif section != "objects":
				_error(line_no, "unbekannter Abschnitt [%s]" % section)
			continue
		if section in MAP_SECTIONS:
			var row := raw.strip_edges(false, true)
			if row.is_empty():
				continue
			maps[section].append(row)
			continue
		if stripped.is_empty() or stripped.begins_with("#"):
			continue
		if section == "objects":
			_parse_object(_strip_comment(stripped), line_no)
		elif section == "":
			var eq := stripped.find("=")
			if eq < 0:
				_error(line_no, "Kopfzeile ohne „=“")
				continue
			header[stripped.substr(0, eq).strip_edges()] = [_strip_comment(stripped.substr(eq + 1)).strip_edges(), line_no]
	_read_header(header)
	_check_maps()
	_check_objects()
	return errors.is_empty()


## Baut den Startzustand im feinen Raster. Nur aufrufen, wenn das Lesen fehlerfrei war.
func build_state() -> SimState:
	var scale := SimConfig.GRID_SCALE
	var state := SimState.new(coarse_width * scale, coarse_height * scale)
	state.coarse_width = coarse_width
	state.coarse_height = coarse_height
	state.seed_value = seed_value
	state.fruit_min_b = fruit_min_biomass
	state.min_spores = min_spores
	var grid := state.grid
	var light_rows: Array = maps.get("light", [])
	var moisture_rows: Array = maps.get("moisture", [])
	for i in grid.cell_count:
		var coarse := HexGrid.coarse_of_fine(grid.col_of(i), grid.row_of(i), scale, coarse_width, coarse_height)
		state.coarse_index[i] = coarse.y * coarse_width + coarse.x
		var wall_code: int = WALL_CHARS[maps["walls"][coarse.y][coarse.x]]
		var light := SimState.LIGHT_NORMAL
		if not light_rows.is_empty():
			light = LIGHT_CHARS[light_rows[coarse.y][coarse.x]]
		var moisture := SimState.MOISTURE_NORMAL
		if not moisture_rows.is_empty():
			moisture = MOISTURE_CHARS[moisture_rows[coarse.y][coarse.x]]
		var bits := 0
		if wall_code == 1:
			bits |= SimState.TERRAIN_WALL
		elif wall_code == 2:
			bits |= SimState.TERRAIN_WALL | SimState.TERRAIN_DOOR
		bits |= light << SimState.LIGHT_SHIFT
		bits |= moisture << SimState.MOISTURE_SHIFT
		state.terrain[i] = bits
		state.terrain_class[i] = light * 3 + moisture
	_place_food(state)
	_place_start(state)
	_place_items(state)
	_place_doors(state)
	_place_bacteria(state)
	return state


## Bakterien auf die Mitte ihres groben Feldes, je BACTERIUM_FOOD N (F104).
func _place_bacteria(state: SimState) -> void:
	for obj in objects:
		if obj["type"] != "bacteria":
			continue
		var pos: Vector2i = obj["pos"]
		var fine := HexGrid.fine_of_coarse_center(pos.x, pos.y, SimConfig.GRID_SCALE)
		state.bact_cell.append(state.grid.index(fine.x, fine.y))
		state.bact_food.append(SimConfig.BACTERIUM_FOOD * SimConfig.UNIT)


## Türen und Schalter (F172, F219, F220). Reihenfolge wie in der Datei;
## Schalter verweisen auf die Stelle der Tür in `state.door_*`.
func _place_doors(state: SimState) -> void:
	var by_coarse := {}
	for i in state.grid.cell_count:
		var c: int = state.coarse_index[i]
		if not by_coarse.has(c):
			by_coarse[c] = PackedInt32Array()
		by_coarse[c].append(i)
	var slot := {}
	for obj in objects:
		if obj["type"] != "door":
			continue
		var cells := PackedInt32Array()
		for p in obj["cells"]:
			cells.append_array(by_coarse.get(p.y * coarse_width + p.x, PackedInt32Array()))
		cells.sort()
		slot[obj["id"]] = state.door_id.size()
		state.door_id.append(obj["id"])
		state.door_cells.append(cells)
		state.door_circuit.append(1 if obj["circuit"] else 0)
		state.door_open.append(0)
		if obj["circuit"]:
			state.door_a.append(by_coarse.get(obj["a"].y * coarse_width + obj["a"].x, PackedInt32Array()))
			state.door_b.append(by_coarse.get(obj["b"].y * coarse_width + obj["b"].x, PackedInt32Array()))
		else:
			state.door_a.append(PackedInt32Array())
			state.door_b.append(PackedInt32Array())
		if obj["open"]:
			state.set_door(state.door_id.size() - 1, true)
	var number := 0
	for obj in objects:
		if obj["type"] != "switch":
			continue
		number += 1
		var pos: Vector2i = obj["pos"]
		state.switch_cells.append(by_coarse.get(pos.y * coarse_width + pos.x, PackedInt32Array()))
		state.switch_door.append(slot[obj["door"]])
		state.switch_opens.append(1 if obj["action"] == "open" else 0)
		state.switch_state.append(0)


## Fundstücke auf die Mitte ihres groben Feldes (F125b, F169).
func _place_items(state: SimState) -> void:
	for obj in objects:
		if obj["type"] != "item":
			continue
		var pos: Vector2i = obj["pos"]
		var fine := HexGrid.fine_of_coarse_center(pos.x, pos.y, SimConfig.GRID_SCALE)
		state.item_cell.append(state.grid.index(fine.x, fine.y))
		state.item_kind.append(obj["kind"])
		var value: int = obj["value"]
		if obj["kind"] == "snack" and value == 0:
			value = SimConfig.SNACK_FOOD
		state.item_value.append(value)


# --- Kopf -------------------------------------------------------------------

func _read_header(header: Dictionary) -> void:
	for key in header:
		if not key in ["name", "seed", "size", "start", "start_b", "fruit_min_b", "min_spores"]:
			_error(header[key][1], "unbekannter Schlüssel „%s“" % key)
	level_name = _header_text(header, "name")
	seed_value = _header_int(header, "seed")
	var size := _header_pair(header, "size", "x")
	coarse_width = size.x
	coarse_height = size.y
	start = _header_pair(header, "start", ",")
	start_biomass = _header_int(header, "start_b")
	fruit_min_biomass = _header_int(header, "fruit_min_b")
	# freiwillig, Standard aus sim_config (Plan Abschnitt 5) [V]
	min_spores = _header_int(header, "min_spores") if header.has("min_spores") else SimConfig.MIN_SPORES


func _header_text(header: Dictionary, key: String) -> String:
	if not header.has(key):
		_error(0, "Kopf: „%s“ fehlt" % key)
		return ""
	return header[key][0]


func _header_int(header: Dictionary, key: String) -> int:
	var text := _header_text(header, key)
	if text.is_empty():
		return 0
	if not text.is_valid_int():
		_error(header[key][1], "„%s“ ist keine ganze Zahl" % key)
		return 0
	return text.to_int()


func _header_pair(header: Dictionary, key: String, separator: String) -> Vector2i:
	var text := _header_text(header, key)
	if text.is_empty():
		return Vector2i(-1, -1)
	var pair := _parse_pair(text, separator)
	if pair.x < 0:
		_error(header[key][1], "„%s“ erwartet zwei Zahlen, getrennt durch „%s“" % [key, separator])
	return pair


# --- Karten -----------------------------------------------------------------

func _check_maps() -> void:
	if not maps.has("walls"):
		_error(0, "Abschnitt [walls] fehlt")
		return
	if coarse_width <= 0 or coarse_height <= 0:
		return
	var allowed := {"walls": WALL_CHARS, "light": LIGHT_CHARS, "moisture": MOISTURE_CHARS}
	for section in maps:
		var rows: Array = maps[section]
		var first_line: int = map_lines[section] + 1
		if rows.size() != coarse_height:
			_error(map_lines[section], "[%s] hat %d Zeilen, erwartet %d" % [section, rows.size(), coarse_height])
		for r in rows.size():
			var row: String = rows[r]
			if row.length() != coarse_width:
				_error(first_line + r, "[%s] Zeile %d hat %d Zeichen, erwartet %d" % [section, r + 1, row.length(), coarse_width])
			for c in row.length():
				if not allowed[section].has(row[c]):
					_error(first_line + r, "[%s] unbekanntes Zeichen „%s“ in Spalte %d" % [section, row[c], c + 1])
					break
	if errors.is_empty() and start.x >= 0:
		if not _inside(start):
			_error(0, "Start liegt außerhalb der Karte")
		elif maps["walls"][start.y][start.x] != ".":
			_error(0, "Start liegt nicht auf Boden")


# --- Objekte ----------------------------------------------------------------

## Schreibweise:
##   food x,y menge              Nahrung auf einem groben Feld (ganze N)
##   bacteria x,y
##   item art x,y [wert]
##   door nummer felder x,y x,y … a x,y b x,y   Stromkreis-Tür (F172, F219)
##   door nummer felder x,y x,y … [offen]        Schalter-Tür (F219), Start zu
##   switch x,y door nummer open|close           einmaliger Schalter (F220)
func _parse_object(text: String, line_no: int) -> void:
	var parts := text.split(" ", false)
	var type := parts[0]
	if not type in OBJECT_TYPES:
		_error(line_no, "unbekanntes Objekt „%s“" % type)
		return
	var obj := {"type": type, "line": line_no}
	match type:
		"food":
			if parts.size() != 3 or not parts[2].is_valid_int():
				_error(line_no, "food erwartet: food x,y menge")
				return
			obj["pos"] = _pos(parts[1], line_no)
			obj["amount"] = parts[2].to_int()
		"bacteria":
			if parts.size() != 2:
				_error(line_no, "bacteria erwartet: bacteria x,y")
				return
			obj["pos"] = _pos(parts[1], line_no)
		"item":
			if parts.size() < 3 or parts.size() > 4:
				_error(line_no, "item erwartet: item art x,y [wert]")
				return
			if not parts[1] in ITEM_KINDS:
				_error(line_no, "unbekannte Fundstück-Art „%s“ (bekannt: %s)" % [parts[1], ", ".join(ITEM_KINDS)])
				return
			obj["kind"] = parts[1]
			obj["pos"] = _pos(parts[2], line_no)
			obj["value"] = parts[3].to_int() if parts.size() == 4 else 0
		"door":
			_parse_door(parts, obj, line_no)
		"switch":
			if parts.size() != 5 or parts[2] != "door" or not parts[3].is_valid_int() or not parts[4] in ["open", "close"]:
				_error(line_no, "switch erwartet: switch x,y door nummer open|close")
				return
			obj["pos"] = _pos(parts[1], line_no)
			obj["door"] = parts[3].to_int()
			obj["action"] = parts[4]
	objects.append(obj)


func _parse_door(parts: PackedStringArray, obj: Dictionary, line_no: int) -> void:
	if parts.size() < 2 or not parts[1].is_valid_int():
		_error(line_no, "door erwartet: door nummer felder x,y … [a x,y b x,y | offen]")
		return
	obj["id"] = parts[1].to_int()
	obj["open"] = false
	var cells: Array[Vector2i] = []
	var mode := ""
	for k in range(2, parts.size()):
		var word := parts[k]
		if word == "offen":
			obj["open"] = true
			mode = ""
			continue
		if word in ["felder", "a", "b"]:
			mode = word
			continue
		match mode:
			"felder":
				cells.append(_pos(word, line_no))
			"a":
				obj["a"] = _pos(word, line_no)
			"b":
				obj["b"] = _pos(word, line_no)
			_:
				_error(line_no, "door: „%s“ an unerwarteter Stelle" % word)
	obj["cells"] = cells
	obj["circuit"] = obj.has("a") or obj.has("b")
	if cells.is_empty():
		_error(line_no, "door braucht felder")
	elif obj.has("a") != obj.has("b"):
		_error(line_no, "Stromkreis-Tür braucht a und b (F172)")
	elif obj["circuit"] and obj["open"]:
		_error(line_no, "Stromkreis-Tür kann nicht offen starten; offen nur für Schalter-Türen (F219)")


func _check_objects() -> void:
	if not errors.is_empty():
		return
	for obj in objects:
		var positions: Array = []
		if obj.has("pos"):
			positions.append(obj["pos"])
		if obj["type"] == "door":
			positions.append_array(obj["cells"])
			if obj["circuit"]:
				positions.append(obj["a"])
				positions.append(obj["b"])
		var inside := true
		for p in positions:
			if not _inside(p):
				_error(obj["line"], "%s: Feld %d,%d liegt außerhalb der Karte" % [obj["type"], p.x, p.y])
				inside = false
		if not inside:
			continue
		if obj["type"] in ["food", "switch", "bacteria"] and maps["walls"][obj["pos"].y][obj["pos"].x] != ".":
			_error(obj["line"], "%s liegt nicht auf Boden" % obj["type"])
		if obj["type"] == "door":
			for p in obj["cells"]:
				if maps["walls"][p.y][p.x] != "D":
					_error(obj["line"], "door %d: Feld %d,%d ist in [walls] kein D" % [obj["id"], p.x, p.y])
			if obj["circuit"]:
				for p in [obj["a"], obj["b"]]:
					if maps["walls"][p.y][p.x] != ".":
						_error(obj["line"], "door %d: Anschlusspunkt %d,%d liegt nicht auf Boden" % [obj["id"], p.x, p.y])
	_check_doors()


## Jede Tür hat eine eigene Nummer; jedes D gehört zu genau einer Tür;
## Schalter zielen auf eine Schalter-Tür (F219).
func _check_doors() -> void:
	var doors := {}
	var owner := {}
	for obj in objects:
		if obj["type"] != "door":
			continue
		if doors.has(obj["id"]):
			_error(obj["line"], "door %d gibt es schon" % obj["id"])
		doors[obj["id"]] = obj
		for p in obj["cells"]:
			if owner.has(p):
				_error(obj["line"], "Feld %d,%d gehört schon zu door %d" % [p.x, p.y, owner[p]])
			owner[p] = obj["id"]
	for y in coarse_height:
		for x in coarse_width:
			if maps["walls"][y][x] == "D" and not owner.has(Vector2i(x, y)):
				_error(0, "D bei %d,%d gehört zu keiner door-Zeile" % [x, y])
	for obj in objects:
		if obj["type"] != "switch":
			continue
		if not doors.has(obj["door"]):
			_error(obj["line"], "switch: door %d gibt es nicht" % obj["door"])
		elif doors[obj["door"]]["circuit"]:
			_error(obj["line"], "switch: door %d ist eine Stromkreis-Tür; Schalter wirken nur auf Schalter-Türen (F219)" % obj["door"])




# --- Startzustand -----------------------------------------------------------

## Verteilt die Nahrung jedes groben Feldes gleichmäßig auf seine feinen Felder.
## Der Rest der Teilung geht an die Felder mit der kleinsten Nummer.
func _place_food(state: SimState) -> void:
	var fine_cells := _fine_cells_by_coarse(state)
	for obj in objects:
		if obj["type"] != "food":
			continue
		var coarse: int = obj["pos"].y * coarse_width + obj["pos"].x
		var cells: Array = fine_cells.get(coarse, [])
		var total: int = obj["amount"] * SimConfig.UNIT
		@warning_ignore("integer_division")
		var share := total / cells.size()
		var rest := total - share * cells.size()
		for k in cells.size():
			state.food[cells[k]] += share + (1 if k < rest else 0)


## Startfeld und Ring bekommen Startbiomasse und Startnahrung zu gleichen Teilen
## (F186, Plan 5.4). Der Rest der Teilung geht an das Startfeld.
func _place_start(state: SimState) -> void:
	var grid := state.grid
	var fine := HexGrid.fine_of_coarse_center(start.x, start.y, SimConfig.GRID_SCALE)
	var center := grid.index(fine.x, fine.y)
	state.start_cell = center
	var cells: Array[int] = [center]
	for d in HexGrid.DIRECTIONS:
		var nb := grid.neighbor(center, d)
		if nb >= 0 and not state.is_wall(nb):
			cells.append(nb)
	_spread(state.biomass, cells, start_biomass * SimConfig.UNIT)
	_spread(state.food, cells, SimConfig.START_FOOD * SimConfig.UNIT)


@warning_ignore("integer_division")
func _spread(values: PackedInt64Array, cells: Array[int], total: int) -> void:
	var share := total / cells.size()
	for c in cells:
		values[c] += share
	values[cells[0]] += total - share * cells.size()


func _fine_cells_by_coarse(state: SimState) -> Dictionary:
	var result := {}
	for i in state.grid.cell_count:
		if state.is_wall(i):
			continue
		var c: int = state.coarse_index[i]
		if not result.has(c):
			result[c] = []
		result[c].append(i)
	return result


# --- Hilfen -----------------------------------------------------------------

func _pos(text: String, line_no: int) -> Vector2i:
	var p := _parse_pair(text, ",")
	if p.x < 0:
		_error(line_no, "„%s“ ist keine Koordinate x,y" % text)
	return p


static func _parse_pair(text: String, separator: String) -> Vector2i:
	var parts := text.split(separator)
	if parts.size() != 2:
		return Vector2i(-1, -1)
	var a := parts[0].strip_edges()
	var b := parts[1].strip_edges()
	if not a.is_valid_int() or not b.is_valid_int():
		return Vector2i(-1, -1)
	return Vector2i(a.to_int(), b.to_int())


static func _strip_comment(text: String) -> String:
	var hash_pos := text.find("#")
	return text if hash_pos < 0 else text.substr(0, hash_pos)


func _inside(p: Vector2i) -> bool:
	return p.x >= 0 and p.x < coarse_width and p.y >= 0 and p.y < coarse_height


func _error(line_no: int, message: String) -> void:
	if line_no > 0:
		errors.append("%s, Zeile %d: %s" % [source_name, line_no, message])
	else:
		errors.append("%s: %s" % [source_name, message])
