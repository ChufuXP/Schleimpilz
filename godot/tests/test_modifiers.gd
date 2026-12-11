extends "res://tests/test_case.gd"
## Tests für das Modifikator-System (`modifiers.gd`) und die Startwerte (`sim_config.gd`).

const Modifiers := preload("res://scripts/sim/modifiers.gd")
const SimConfig := preload("res://scripts/sim/sim_config.gd")


func test_example_from_f159() -> void:
	# Konzept v2, F159: Basis 10, +50 %, +20 % → 17
	var m := Modifiers.new()
	var r := m.add("test", "Test", 10)
	r.set_bonus("dunkel", 50)
	r.set_bonus("Bonus", 20)
	check_eq(r.global_value, 17, "Ergebnis")
	check_eq(r.breakdown(), "Basis 10, dunkel +50 %, Bonus +20 % = 17", "Aufschlüsselung")


func test_floor_ten_percent() -> void:
	# F163: mindestens 10 % der Basis
	var r := Modifiers.Rate.new("test", "Test", 100)
	r.set_bonus("Nachteil", -95)
	check_eq(r.global_value, 10, "Untergrenze greift")
	check(r.breakdown().ends_with("(Untergrenze 10 %)"), "Untergrenze wird angezeigt: " + r.breakdown())


func test_rounding_is_downward() -> void:
	check_eq(Modifiers.apply(15, 50), 22, "15 + 7,5 → 22")
	check_eq(Modifiers.apply(15, -50), 7, "15 − 7,5 → 7 (abwärts, nicht 8)")
	check_eq(Modifiers.floor_div(-7, 2), -4, "−3,5 → −4")


func test_replace_and_remove() -> void:
	var r := Modifiers.Rate.new("test", "Test", 10)
	r.set_bonus("A", 50)
	r.set_bonus("A", 20)
	check_eq(r.global_value, 12, "gleiche Quelle ersetzt")
	r.remove_bonus("A")
	check_eq(r.global_value, 10, "entfernt")


func test_terrain_bonus_only_where_it_applies() -> void:
	var r := Modifiers.Rate.new("test", "Test", 100)
	r.set_bonus("dunkel", 50, Modifiers.classes_with_light(2))
	r.set_bonus("Mutation", 10)
	for tc in Modifiers.TERRAIN_CLASSES:
		var expected := 160 if tc >= 6 else 110
		check_eq(r.value(tc), expected, "Geländekombination %d" % tc)
	check_eq(r.global_value, 110, "ohne Gelände")
	check_eq(r.breakdown(6), "Basis 100, dunkel +50 %, Mutation +10 % = 160", "Aufschlüsselung im Dunkeln")


func test_classes_helpers() -> void:
	check_eq(Modifiers.classes_with_light(1), PackedInt32Array([3, 4, 5]), "hell")
	check_eq(Modifiers.classes_with_moisture(2), PackedInt32Array([2, 5, 8]), "nass")


func test_config_start_values() -> void:
	# Plan 5.4, je feinem Feld und Tick bei 10 Ticks pro Sekunde
	var m := SimConfig.create_modifiers()
	var u := SimConfig.UNIT
	check_eq(m.get_rate("digestion").global_value, 25_000, "Verdauung 2,5 N")
	check_eq(m.get_rate("conversion").global_value, 5_000, "Umwandlung 0,5 B [V]")
	check_eq(m.get_rate("conversion").value(6), 7_500, "Umwandlung im Dunkeln +50 %")
	check_eq(m.get_rate("spread").global_value, 2 * u, "Ausbreitung 2 Felder")
	check_eq(m.get_rate("spread").value(2), 3 * u, "Ausbreitung im Nassen +50 %")
	check_eq(m.get_rate("spread_free").global_value, u, "ohne Wolke halb so schnell")
	check_eq(m.get_rate("recycling").global_value, 5_000, "Recycling 0,5 B")
	check_eq(m.get_rate("transport").global_value, 5_000, "Transport 0,5 N je B")
	check_eq(m.get_rate("upkeep").global_value, 15, "Grundverbrauch 0,0015 E je B")
	check_eq(m.get_rate("bright_cost").global_value, 2_500, "hell 0,25 E")
	check_eq(m.get_rate("dry_loss").global_value, 500, "trocken 0,05 B")
	check_eq(m.get_rate("lure_range").global_value, 12, "Reichweite 12 feine Felder")
	check_eq(m.get_rate("lure_duration").global_value, 300, "Dauer 300 Ticks")
	check_eq(SimConfig.ticks(SimConfig.DRIVE_TRANSITION), 40, "Übergang Expansionsdrang 40 Ticks")
	check_eq(SimConfig.ticks(SimConfig.SPORULATION), 100, "Sporenbildung 100 Ticks (F203)")
	check_eq(m.get_rate("digestion").breakdown(-1, u), "Basis 2,5 = 2,5", "Anzeige mit Komma")
