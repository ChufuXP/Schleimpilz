extends RefCounted
## Eigener Zufallsgenerator (`rng`) nur mit Ganzzahlen (F188, Plan Abschnitt 7).
## Verfahren: Xorshift32. Der Zustand bleibt immer unter 2^32, daher kommt es
## in den 64-Bit-Ganzzahlen von GDScript nie zu einem Überlauf.
## Je Zweck (Partikel, Bakterien, Gleichstände) wird ein eigener Generator angelegt.

const MASK_32 := 0xFFFF_FFFF

var state: int


func _init(seed_value: int, stream: int = 0) -> void:
	# Seed und Strom mischen, damit verschiedene Ströme verschieden laufen.
	state = (seed_value * 0x9E37 + stream * 0x79B9 + 0x2545) & MASK_32
	if state == 0:
		state = 0x1234_5678
	for _i in 8:
		next_u32()


## Nächste Zufallszahl im Bereich 0 … 2^32 − 1.
func next_u32() -> int:
	var x := state
	x ^= (x << 13) & MASK_32
	x ^= x >> 17
	x ^= (x << 5) & MASK_32
	state = x
	return x


## Zufallszahl im Bereich 0 … limit − 1 (limit > 0).
func next_int(limit: int) -> int:
	return next_u32() % limit
