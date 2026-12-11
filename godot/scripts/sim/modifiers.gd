extends RefCounted
## Modifikator-System (`modifiers`), Simulationsplan Abschnitt 5, Konzept v2 Abschnitt 4.
##
## Jede Rate (`Rate`) hat einen Basiswert und Boni. Ein Bonus hat eine Quelle
## (`source`, z. B. „dunkel“), einen Prozentwert und gilt entweder überall oder nur
## für bestimmte Geländekombinationen (`terrain_class` 0–8).
##
## Ergebnis = Basis + Basis × Summe der Boni ÷ 100, abwärts gerundet (F159),
## mindestens 10 % der Basis (F163).
##
## Leistung (Plan 5.3): Die Werte für alle 9 Geländekombinationen werden nach
## jeder Änderung einmal berechnet; im Tick ist der Zugriff ein Array-Lesen.

const TERRAIN_CLASSES := 9
## Untergrenze jeder Rate in Prozent der Basis (F163).
const FLOOR_PERCENT := 10


## Abwärts runden auch bei negativen Zahlen (GDScript schneidet sonst Richtung 0 ab).
static func floor_div(a: int, b: int) -> int:
	return Rate.floor_div(a, b)


## Ergebnis aus Basis und Bonus-Summe in Prozent, mit Untergrenze.
static func apply(base: int, bonus_percent: int) -> int:
	return Rate.apply(base, bonus_percent)


class Bonus:
	var source: String
	var percent: int
	## Geländekombinationen, für die der Bonus gilt; leer = überall.
	var classes: PackedInt32Array

	func _init(bonus_source: String, bonus_percent: int, bonus_classes: PackedInt32Array) -> void:
		source = bonus_source
		percent = bonus_percent
		classes = bonus_classes

	func applies_to(terrain_class: int) -> bool:
		return classes.is_empty() or terrain_class in classes


class Rate:
	var id: String
	var label: String
	var base: int
	var bonuses: Array[Bonus] = []
	## Fertige Werte je Geländekombination (Plan 5.3).
	var by_class := PackedInt64Array()
	## Wert ohne Geländeboni (für Raten, die für den ganzen Pilz gelten).
	var global_value: int

	@warning_ignore("integer_division")
	static func floor_div(a: int, b: int) -> int:
		if a >= 0:
			return a / b
		return -((-a + b - 1) / b)

	static func apply(base_value: int, bonus_percent: int) -> int:
		var result := base_value + floor_div(base_value * bonus_percent, 100)
		return maxi(result, floor_div(base_value * FLOOR_PERCENT, 100))

	func _init(rate_id: String, rate_label: String, base_value: int) -> void:
		id = rate_id
		label = rate_label
		base = base_value
		by_class.resize(TERRAIN_CLASSES)
		recompute()

	## Setzt einen Bonus; ein vorhandener Bonus derselben Quelle wird ersetzt.
	func set_bonus(source: String, percent: int, classes := PackedInt32Array()) -> void:
		remove_bonus(source)
		bonuses.append(Bonus.new(source, percent, classes))
		recompute()

	func remove_bonus(source: String) -> void:
		for k in range(bonuses.size() - 1, -1, -1):
			if bonuses[k].source == source:
				bonuses.remove_at(k)
		recompute()

	## Wert für ein Feld mit dieser Geländekombination.
	func value(terrain_class: int) -> int:
		return by_class[terrain_class]

	func recompute() -> void:
		var global_sum := 0
		for b in bonuses:
			if b.classes.is_empty():
				global_sum += b.percent
		global_value = apply(base, global_sum)
		for tc in TERRAIN_CLASSES:
			var sum := 0
			for b in bonuses:
				if b.applies_to(tc):
					sum += b.percent
			by_class[tc] = apply(base, sum)

	## Aufschlüsselung für Tooltips, z. B. „Basis 10, dunkel +50 %, Bonus +20 % = 17“.
	## `terrain_class` = −1: nur Boni, die überall gelten.
	## `unit`: Teiler für die Anzeige (z. B. UNIT, damit 25 000 als 2,5 erscheint).
	func breakdown(terrain_class := -1, unit := 1) -> String:
		var parts: PackedStringArray = ["Basis " + _format(base, unit)]
		var sum := 0
		for b in bonuses:
			var counts := b.classes.is_empty() or (terrain_class >= 0 and b.applies_to(terrain_class))
			if counts:
				parts.append("%s %s%d %%" % [b.source, "+" if b.percent >= 0 else "−", absi(b.percent)])
				sum += b.percent
		var result := apply(base, sum)
		var text := ", ".join(parts) + " = " + _format(result, unit)
		if result != base + floor_div(base * sum, 100):
			text += " (Untergrenze %d %%)" % FLOOR_PERCENT
		return text

	static func _format(amount: int, unit: int) -> String:
		if unit == 1:
			return str(amount)
		var whole := floor_div(amount, unit)
		var rest := amount - whole * unit
		if rest == 0:
			return str(whole)
		var digits := str(rest + unit).substr(1).rstrip("0")
		return "%d,%s" % [whole, digits]


## Alle Raten eines Spiels, nach `id`.
var rates := {}


func add(id: String, label: String, base: int) -> Rate:
	var rate := Rate.new(id, label, base)
	rates[id] = rate
	return rate


func get_rate(id: String) -> Rate:
	return rates[id]


## Geländekombinationen mit einer bestimmten Helligkeit (0–2).
static func classes_with_light(light: int) -> PackedInt32Array:
	return PackedInt32Array([light * 3, light * 3 + 1, light * 3 + 2])


## Geländekombinationen mit einer bestimmten Feuchte (0–2).
static func classes_with_moisture(moisture: int) -> PackedInt32Array:
	return PackedInt32Array([moisture, 3 + moisture, 6 + moisture])
