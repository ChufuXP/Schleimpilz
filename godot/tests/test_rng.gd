extends "res://tests/test_case.gd"
## Tests für den Zufallsgenerator (`rng.gd`).

const Rng := preload("res://scripts/sim/rng.gd")


func test_same_seed_same_sequence() -> void:
	var a := Rng.new(42)
	var b := Rng.new(42)
	for k in 1000:
		check_eq(a.next_u32(), b.next_u32(), "Zahl %d" % k)


func test_streams_differ() -> void:
	var a := Rng.new(42, 0)
	var b := Rng.new(42, 1)
	var same := 0
	for _k in 100:
		if a.next_u32() == b.next_u32():
			same += 1
	check(same < 3, "verschiedene Ströme laufen verschieden (%d gleiche)" % same)


func test_range() -> void:
	var r := Rng.new(7)
	var seen := {}
	for _k in 6000:
		var v := r.next_int(6)
		check(v >= 0 and v < 6, "Wert im Bereich")
		seen[v] = seen.get(v, 0) + 1
	check_eq(seen.size(), 6, "alle sechs Richtungen kommen vor")
	for v in seen:
		check(seen[v] > 850 and seen[v] < 1150, "Richtung %d etwa gleich oft (%d)" % [v, seen[v]])


func test_known_values() -> void:
	# Festgeschriebene Werte: Weicht ein anderes Gerät ab, schlägt dieser Test fehl (F188).
	var r := Rng.new(1)
	var values := []
	for _k in 5:
		values.append(r.next_u32())
	check_eq(values, GOLDEN, "erste fünf Zahlen bei Seed 1")


const GOLDEN := [2594770875, 3499651220, 265905649, 1334696962, 1974544004]
