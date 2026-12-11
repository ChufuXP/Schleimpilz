extends "res://tests/test_case.gd"
## Tests für das Hexraster (`hex_grid.gd`).

const HexGrid := preload("res://scripts/sim/hex_grid.gd")


func test_size() -> void:
	var g := HexGrid.new(122, 82)
	check_eq(g.cell_count, 10_004, "Zahl der Felder bei 122 × 82")


func test_neighbors_are_mutual() -> void:
	# Ist b Nachbar von a in Richtung d, dann ist a Nachbar von b in Gegenrichtung.
	var g := HexGrid.new(9, 7)
	for i in g.cell_count:
		for d in HexGrid.DIRECTIONS:
			var nb := g.neighbor(i, d)
			if nb >= 0:
				check_eq(g.neighbor(nb, (d + 3) % 6), i, "Gegenrichtung von Feld %d, Richtung %d" % [i, d])
				check_eq(g.distance(i, nb), 1, "Abstand zum Nachbarn")


func test_inner_cell_has_six_neighbors() -> void:
	var g := HexGrid.new(9, 7)
	for row in [2, 3]:
		var i := g.index(4, row)
		var count := 0
		for d in HexGrid.DIRECTIONS:
			if g.neighbor(i, d) >= 0:
				count += 1
		check_eq(count, 6, "Nachbarn eines inneren Feldes in Zeile %d" % row)


func test_distance_examples() -> void:
	# Werte wie hexDist im Prototyp (odd-r).
	check_eq(HexGrid.offset_distance(0, 0, 3, 0), 3, "gleiche Zeile")
	check_eq(HexGrid.offset_distance(0, 0, 0, 2), 2, "zwei Zeilen tiefer")
	check_eq(HexGrid.offset_distance(0, 0, 0, 1), 1, "ungerade Zeile: direkt unten rechts")
	check_eq(HexGrid.offset_distance(0, 0, 1, 1), 2, "ungerade Zeile: ein Feld weiter rechts")
	check_eq(HexGrid.offset_distance(1, 0, 0, 1), 1, "schräg links unten")
	check_eq(HexGrid.offset_distance(2, 3, 7, 8), 7, "weiter Abstand (wie hexDist im Prototyp)")


func test_coarse_centers_map_to_themselves() -> void:
	# Der Mittelpunkt eines groben Feldes liegt genau auf einem feinen Feld.
	for r in 6:
		for c in 6:
			var f := HexGrid.fine_of_coarse_center(c, r, 2)
			check_eq(HexGrid.coarse_of_fine(f.x, f.y, 2, 6, 6), Vector2i(c, r), "Mittelpunkt von grob %d,%d" % [c, r])
			check_eq(HexGrid.center_units(f.x, f.y), HexGrid.center_units(c, r) * 2, "gleiche Lage")


func test_every_coarse_cell_gets_fine_cells() -> void:
	# Bei 2 je Richtung bekommt jedes innere grobe Feld etwa 4 feine Felder.
	var cw := 12
	var ch := 10
	var counts := {}
	for fr in ch * 2:
		for fc in cw * 2:
			var c := HexGrid.coarse_of_fine(fc, fr, 2, cw, ch)
			counts[c] = counts.get(c, 0) + 1
	check_eq(counts.size(), cw * ch, "jedes grobe Feld kommt vor")
	for r in range(1, ch - 1):
		for c in range(1, cw - 1):
			var n: int = counts[Vector2i(c, r)]
			check(n >= 3 and n <= 5, "inneres grobes Feld %d,%d hat %d feine Felder" % [c, r, n])
