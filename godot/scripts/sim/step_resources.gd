extends RefCounted
## Ressourcenkette (`resources`), Tick-Schritte 1–5 (Simulationsplan Abschnitt 4):
## Verdauung, Transport, Umwandlung, Verbrauch, Recycling.
##
## Alle Funktionen bekommen die Simulation `sim` und arbeiten nur auf den
## Pilzfeldern `sim.slime_cells` (F210). Schritte, in denen Felder sich
## gegenseitig beeinflussen (Transport), rechnen erst alle Änderungen und
## wenden sie dann gemeinsam an (Plan Abschnitt 4, Grundregel).

const SimConfig := preload("res://scripts/sim/sim_config.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")

const UNIT := SimConfig.UNIT
## Zieldicke: zusätzliche B je N Durchfluss pro Tick (v9: 1 B je 1 E pro Prototyp-Tick).
const TARGET_FACTOR := SimConfig.TARGET_B_PER_FLOW * SimConfig.TICKS_PER_SECOND / SimConfig.PROTOTYPE_TICKS_PER_SECOND
## Unter diesem Durchfluss gilt ein Feld als ungenutzt (v9: 0,05 E je Prototyp-Tick).
const IDLE_FLOW := UNIT * 5 / 100 * SimConfig.PROTOTYPE_TICKS_PER_SECOND / SimConfig.TICKS_PER_SECOND
## Glättung des Durchflusses in Prozent (v9: 0,3).
const FLOW_SMOOTHING := 30

## Hilfs-Arrays für den Transport, einmal angelegt und wiederverwendet.
static var _delta := PackedInt64Array()
static var _moved := PackedInt64Array()
static var _pressure := PackedInt64Array()


## Reserve eines Feldes: Energie für RESERVE_TICKS Ticks Verbrauch (Plan 5.4).
static func reserve_of(sim, i: int) -> int:
	var state: SimState = sim.state
	var tc: int = state.terrain_class[i]
	var cost: int = sim.mods.get_rate("upkeep").value(tc) * state.biomass[i] / UNIT
	if state.light_of(i) == SimState.LIGHT_BRIGHT:
		cost += sim.mods.get_rate("bright_cost").value(tc)
	return cost * SimConfig.ticks(SimConfig.RESERVE_TICKS)


## Zieldicke eines Feldes: 1 B + Durchfluss × Faktor (Plan Schritt 3, v9).
static func target_of(state: SimState, i: int) -> int:
	return SimConfig.MIN_BIOMASS + state.flow[i] * TARGET_FACTOR


## Energiebedarf eines Feldes: fehlende Reserve plus fehlende Dicke (1 E → 1 B).
static func energy_need(sim, i: int) -> int:
	var state: SimState = sim.state
	var need := maxi(0, reserve_of(sim, i) - state.energy[i])
	need += maxi(0, target_of(state, i) - state.biomass[i])
	return need


# --- 1 Verdauung -----------------------------------------------------------------

## N → E, 1 : 1 ohne Verlust (F202), höchstens die Verdauungsrate (F111).
## [V] Verdaut wird nur so viel, wie das Feld an Energie braucht. Der Rest
## bleibt Nahrung und kann weiterfließen (siehe Plan, Frage F212).
static func digestion(sim) -> void:
	var state: SimState = sim.state
	var food := state.food
	var energy := state.energy
	var rate: PackedInt64Array = sim.mods.get_rate("digestion").by_class
	var tclass := state.terrain_class
	var total := 0
	for i in sim.slime_cells:
		var n := food[i]
		if n <= 0:
			continue
		var d := mini(n, rate[tclass[i]])
		d = mini(d, energy_need(sim, i))
		if d <= 0:
			continue
		food[i] -= d
		energy[i] += d
		total += d
	sim.stats["digested"] += total


# --- 2 Transport -------------------------------------------------------------------

## Nur Nahrung fließt (F110). Druck je Feld = Nahrung − Bedarf (F136).
## Über jede Kante fließt die Hälfte des Druckunterschieds, höchstens
## Transportrate × Biomasse des dünneren Feldes (v9) und höchstens ein Sechstel
## der Nahrung des abgebenden Feldes [V] (damit nie mehr abgeht, als da ist).
static func transport(sim) -> void:
	var state: SimState = sim.state
	var n := state.grid.cell_count
	if _delta.size() != n:
		_delta.resize(n)
		_moved.resize(n)
		_pressure.resize(n)
		_delta.fill(0)
		_moved.fill(0)
	var food := state.food
	var biomass := state.biomass
	var flow := state.flow
	var idle := state.idle
	var tclass := state.terrain_class
	var neighbors := state.grid.neighbors
	var rate: PackedInt64Array = sim.mods.get_rate("transport").by_class
	var cells: PackedInt32Array = sim.slime_cells
	for i in cells:
		_pressure[i] = food[i] - energy_need(sim, i)
	for i in cells:
		var base := i * 6
		for d in 6:
			var nb := neighbors[base + d]
			if nb <= i or biomass[nb] <= 0:
				continue
			var diff := _pressure[i] - _pressure[nb]
			if diff == 0:
				continue
			var amount := diff >> 1 if diff > 0 else -((-diff) >> 1)
			var cap := mini(rate[tclass[i]], rate[tclass[nb]]) * mini(biomass[i], biomass[nb]) / UNIT
			if amount > 0:
				amount = mini(amount, mini(cap, food[i] / 6))
			else:
				amount = -mini(-amount, mini(cap, food[nb] / 6))
			if amount == 0:
				continue
			_delta[i] -= amount
			_delta[nb] += amount
			var moved := absi(amount)
			_moved[i] += moved
			_moved[nb] += moved
	for i in cells:
		food[i] += _delta[i]
		# Durchfluss: was durch das Feld geht, zählt halb hinein und halb hinaus.
		var raw := _moved[i] >> 1
		flow[i] += (raw - flow[i]) * FLOW_SMOOTHING / 100
		if flow[i] < IDLE_FLOW and food[i] == 0:
			idle[i] += 1
		else:
			idle[i] = 0
		_delta[i] = 0
		_moved[i] = 0


# --- 3 Umwandlung ------------------------------------------------------------------

## E → B, 1 : 1, für Felder unter ihrer Zieldicke. Verwendet wird nur Energie
## über der Reserve [V], damit ein Feld sich nicht selbst aushungert.
static func conversion(sim) -> void:
	var state: SimState = sim.state
	var energy := state.energy
	var biomass := state.biomass
	var rate: PackedInt64Array = sim.mods.get_rate("conversion").by_class
	var tclass := state.terrain_class
	for i in sim.slime_cells:
		var missing := target_of(state, i) - biomass[i]
		if missing <= 0:
			continue
		var spare := energy[i] - reserve_of(sim, i)
		if spare <= 0:
			continue
		var c := mini(rate[tclass[i]], mini(spare, missing))
		energy[i] -= c
		biomass[i] += c


# --- 4 Verbrauch -------------------------------------------------------------------

## Grundverbrauch je B (F180a), Aufschlag im Hellen (F114a), Verlust im
## Trockenen (F156). Fehlt Energie, wird das Feld zum Abbau vorgemerkt (F201).
static func upkeep(sim) -> void:
	var state: SimState = sim.state
	var energy := state.energy
	var biomass := state.biomass
	var flags := state.flags
	var tclass := state.terrain_class
	var upkeep_rate: PackedInt64Array = sim.mods.get_rate("upkeep").by_class
	var bright_rate: PackedInt64Array = sim.mods.get_rate("bright_cost").by_class
	var dry_rate: PackedInt64Array = sim.mods.get_rate("dry_loss").by_class
	var spent := 0
	var dry_lost := 0
	for i in sim.slime_cells:
		var tc := tclass[i]
		flags[i] &= ~SimState.FLAG_RETRACT
		var cost := upkeep_rate[tc] * biomass[i] / UNIT
		if state.light_of(i) == SimState.LIGHT_BRIGHT:
			cost += bright_rate[tc]
		if energy[i] >= cost:
			energy[i] -= cost
			spent += cost
		else:
			spent += energy[i]
			energy[i] = 0
			flags[i] |= SimState.FLAG_RETRACT
		if state.moisture_of(i) == SimState.MOISTURE_DRY:
			var loss := mini(dry_rate[tc], biomass[i] - SimConfig.MIN_BIOMASS)
			if loss > 0:
				biomass[i] -= loss
				dry_lost += loss
	sim.stats["upkeep"] += spent
	sim.stats["dry"] += dry_lost


# --- 5 Recycling -------------------------------------------------------------------

## Abbau vorgemerkter Felder: B → N mit 20 % Verlust (F146, F150).
## Vorgemerkt: Felder ohne Energie (F201) und Felder ohne Durchfluss seit
## IDLE_TICKS (v9). Nie: Anker und ihre Verbindung (F120).
## Würde der Abbau das Netz zerteilen: ungenutzte Felder bleiben stehen,
## Felder ohne Energie sterben, und ihre Biomasse geht verloren (F201).
static func recycling(sim) -> void:
	var state: SimState = sim.state
	var biomass := state.biomass
	var food := state.food
	var flags := state.flags
	var idle := state.idle
	var tclass := state.terrain_class
	var rate: PackedInt64Array = sim.mods.get_rate("recycling").by_class
	var idle_limit := SimConfig.ticks(SimConfig.IDLE_TICKS)
	var protect := SimState.FLAG_ANCHOR | SimState.FLAG_ANCHOR_LINK
	var lost := 0
	var to_remove := PackedInt32Array()
	for i in sim.slime_cells:
		if flags[i] & protect:
			continue
		var starving: bool = flags[i] & SimState.FLAG_RETRACT != 0
		if not starving and idle[i] < idle_limit:
			continue
		if not sim.is_locally_removable(i):
			if starving:
				to_remove.append(i)   # stirbt (F201)
			continue
		var r := mini(rate[tclass[i]], biomass[i])
		var gained := r * SimConfig.RECYCLING_YIELD_PERCENT / 100
		biomass[i] -= r
		food[i] += gained
		lost += r - gained
		if biomass[i] == 0:
			to_remove.append(i)
	sim.stats["recycling_loss"] += lost
	for i in to_remove:
		sim.remove_slime(i)
