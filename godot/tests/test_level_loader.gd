extends "res://tests/test_case.gd"
## Tests für den Level-Lader (`level_loader.gd`).

const LevelLoader := preload("res://scripts/sim/level_loader.gd")
const SimConfig := preload("res://scripts/sim/sim_config.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")

const MINI := """# Mini
name = Mini
seed = 3
size = 5 x 4
start = 1, 1
start_b = 24
fruit_min_b = 100

[walls]   # Kommentar
#####
#...#
#...#
#####

[light]
.....
..h..
...d.
.....

[objects]
food 3,2 480   # klein
"""


func _load(text: String) -> LevelLoader:
	var loader := LevelLoader.new()
	loader.source_name = "mini"
	loader.parse_text(text)
	return loader


func test_mini_level() -> void:
	var loader := _load(MINI)
	check_eq(loader.errors, PackedStringArray(), "keine Fehler")
	if not loader.errors.is_empty():
		return
	var state := loader.build_state()
	check_eq(state.grid.width, 10, "feine Breite")
	check_eq(state.grid.height, 8, "feine Höhe")
	check_eq(SimState.total(state.food), (480 + SimConfig.START_FOOD) * SimConfig.UNIT, "Nahrung und Startnahrung vollständig verteilt")
	check_eq(SimState.total(state.biomass), 24 * SimConfig.UNIT, "Startbiomasse vollständig")
	check_eq(SimState.total(state.energy), 0, "keine Start-Energie (Startnahrung statt Energie)")
	check(not state.is_wall(state.start_cell), "Startfeld ist Boden")
	var bright := 0
	var dark := 0
	for i in state.grid.cell_count:
		if state.light_of(i) == SimState.LIGHT_BRIGHT:
			bright += 1
		if state.light_of(i) == SimState.LIGHT_DARK:
			dark += 1
	check(bright >= 3 and bright <= 5, "helles grobes Feld ergibt etwa 4 feine (%d)" % bright)
	check(dark >= 3 and dark <= 5, "dunkles grobes Feld ergibt etwa 4 feine (%d)" % dark)


func test_errors_have_line_numbers() -> void:
	var broken := MINI.replace("#...#\n#...#", "#...#\n#..x#").replace("food 3,2 480", "food 3,2 viel")
	var loader := _load(broken)
	check_eq(loader.errors.size(), 2, "zwei Fehler gemeldet: %s" % str(loader.errors))
	check(str(loader.errors).contains("Zeile 12"), "Kartenfehler mit Zeile 12")
	check(str(loader.errors).contains("Zeile 22"), "Objektfehler mit Zeile 22")


func test_wrong_row_length() -> void:
	var loader := _load(MINI.replace("#...#\n#####\n\n[light]", "#..#\n#####\n\n[light]"))
	check(str(loader.errors).contains("hat 4 Zeichen, erwartet 5"), "falsche Zeilenlänge erkannt")


func test_missing_header() -> void:
	var loader := _load(MINI.replace("start_b = 24\n", ""))
	check(str(loader.errors).contains("„start_b“ fehlt"), "fehlender Kopf erkannt")


func test_project_levels_load() -> void:
	for path in ["res://levels/t1_freiflaeche.txt", "res://levels/t8_prototyp_level1.txt"]:
		var loader := LevelLoader.new()
		check(loader.load_file(path), "%s lädt fehlerfrei: %s" % [path, str(loader.errors)])
		if loader.errors.is_empty():
			var state := loader.build_state()
			check(SimState.total(state.food) > 0, "%s hat Nahrung" % path)


func test_t8_size() -> void:
	var loader := LevelLoader.new()
	if not loader.load_file("res://levels/t8_prototyp_level1.txt"):
		check(false, str(loader.errors))
		return
	var state := loader.build_state()
	check_eq(state.grid.cell_count, 10_004, "T8 hat 122 × 82 feine Felder")


func test_same_level_same_checksum() -> void:
	var a := LevelLoader.new()
	var b := LevelLoader.new()
	a.load_file("res://levels/t8_prototyp_level1.txt")
	b.load_file("res://levels/t8_prototyp_level1.txt")
	check_eq(a.build_state().checksum(), b.build_state().checksum(), "zweimal geladen, gleiche Prüfsumme")
