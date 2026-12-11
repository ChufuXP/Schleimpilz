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
	var target := SimConfig.MIN_BIOMASS + state.flow[i] * TARGET_FACTOR
	if state.flags[i] & SimState.FLAG_FRONT:
		target += SimConfig.NEW_CELL_COST   # Front: Biomasse für das nächste Feld (F136)
	return target


## Energiebedarf eines Feldes: fehlende Reserve plus fehlende Dicke (1 E → 1 B).
static func energy_need(sim, i: int) -> int:
	var state: SimState = sim.state
	var wanted := reserve_of(sim, i) + maxi(0, target_of(state, i) - state.biomass[i])
	return maxi(0, wanted - state.energy[i])


## Bedarf für den Transport [V]: Fehlende Reserve zählt RESERVE_WEIGHT-fach,
## fehlende Dicke einfach. So kommt Nahrung zuerst zu hungernden Feldern und
## wird nicht schon unterwegs vollständig zum Verdicken verbraucht.
const RESERVE_WEIGHT := 8

static func transport_need(sim, i: int) -> int:
	var state: SimState = sim.state
	var e := state.energy[i]
	var reserve := reserve_of(sim, i)
	var thickness := maxi(0, target_of(state, i) - state.biomass[i])
	var reserve_missing := maxi(0, reserve - e)
	var spare := maxi(0, e - reserve)
	return reserve_missing * RESERVE_WEIGHT + maxi(0, thickness - spare)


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
## Über jede Kante fließt ein Achtel des Druckunterschieds [V] (stabil auch bei
## sechs Nachbarn, kein Hin- und Herschwappen), höchstens Transportrate ×
## Biomasse des dünneren Feldes (v9). Will ein Feld insgesamt mehr abgeben, als
## es Nahrung hat, werden alle seine Abgaben anteilig gekürzt [V].
const EDGE_SHARE := 8

static var _edge_from := PackedInt32Array()
static var _edge_to := PackedInt32Array()
static var _edge_amount := PackedInt64Array()
static var _out := PackedInt64Array()

static func transport(sim) -> void:
	var state: SimState = sim.state
	var n := state.grid.cell_count
	if _delta.size() != n:
		_delta.resize(n)
		_moved.resize(n)
		_pressure.resize(n)
		_out.resize(n)
		_delta.fill(0)
		_moved.fill(0)
		_out.fill(0)
	var food := state.food
	var biomass := state.biomass
	var flow := state.flow
	var idle := state.idle
	var flags := state.flags
	var tclass := state.terrain_class
	var neighbors := state.grid.neighbors
	var rate: PackedInt64Array = sim.mods.get_rate("transport").by_class
	var cells: PackedInt32Array = sim.slime_cells
	for i in cells:
		_pressure[i] = food[i] - transport_need(sim, i)
	# Durchgang 1: gewünschte Mengen je Kante (immer vom höheren zum niedrigeren Druck)
	_edge_from.resize(0)
	_edge_to.resize(0)
	_edge_amount.resize(0)
	for i in cells:
		var base := i * 6
		for d in 6:
			var nb := neighbors[base + d]
			if nb <= i or biomass[nb] <= 0:
				continue
			var src := i
			var dst := nb
			var diff := _pressure[i] - _pressure[nb]
			if diff < 0:
				src = nb
				dst = i
				diff = -diff
			var amount := diff / EDGE_SHARE
			var cap := mini(rate[tclass[i]], rate[tclass[nb]]) * mini(biomass[i], biomass[nb]) / UNIT
			amount = mini(amount, mini(cap, food[src]))
			if amount <= 0:
				continue
			_edge_from.append(src)
			_edge_to.append(dst)
			_edge_amount.append(amount)
			_out[src] += amount
	# Durchgang 2: anteilig kürzen, wo mehr abgehen soll, als da ist
	for k in _edge_amount.size():
		var src := _edge_from[k]
		var amount := _edge_amount[k]
		if _out[src] > food[src]:
			amount = amount * food[src] / _out[src]
		if amount <= 0:
			continue
		var dst := _edge_to[k]
		_delta[src] -= amount
		_delta[dst] += amount
		_moved[src] += amount
		_moved[dst] += amount
	for i in cells:
		food[i] += _delta[i]
		# Durchfluss: was durch das Feld geht, zählt halb hinein und halb hinaus.
		var raw := _moved[i] >> 1
		flow[i] += (raw - flow[i]) * FLOW_SMOOTHING / 100
		# [V] Frontfelder gelten nie als ungenutzt: Abgebaut wird hinten,
		# das Material fließt nach vorne (Wandern, F158).
		if flow[i] < IDLE_FLOW and food[i] < IDLE_FLOW and not (flags[i] & SimState.FLAG_FRONT):
			idle[i] += 1
		else:
			idle[i] = 0
		_delta[i] = 0
		_moved[i] = 0
		_out[i] = 0


# --- 3 Umwandlung ------------------------------------------------------------------

## E → B, 1 : 1, bis zur Umwandlungsrate. Verwendet wird nur Energie über der
## Reserve [V], damit ein Feld sich nicht selbst aushungert.
static func conversion(sim) -> void:
	var state: SimState = sim.state
	var energy := state.energy
	var biomass := state.biomass
	var rate: PackedInt64Array = sim.mods.get_rate("conversion").by_class
	var upkeep_rate: PackedInt64Array = sim.mods.get_rate("upkeep").by_class
	var reserve_ticks := SimConfig.ticks(SimConfig.RESERVE_TICKS)
	var tclass := state.terrain_class
	for i in sim.slime_cells:
		# [V] Auch über der Zieldicke wird überschüssige Energie zu Biomasse:
		# Energie fließt nicht (F110), Biomasse lässt sich später recyceln (F150).
		var missing := maxi(target_of(state, i) - biomass[i], rate[tclass[i]])
		var spare := energy[i] - reserve_of(sim, i)
		if spare <= 0:
			continue
		# Mehr Biomasse braucht mehr Reserve: so viel umwandeln, dass die Reserve
		# auch für die neue Dicke reicht.
		var reserve_per_b: int = upkeep_rate[tclass[i]] * reserve_ticks
		var affordable := spare * UNIT / (UNIT + reserve_per_b)
		var c := mini(rate[tclass[i]], mini(affordable, missing))
		if c <= 0:
			continue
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

## Ausdünnen erst, wenn die Dicke so weit über dem Ziel liegt [V].
const THIN_MARGIN := UNIT / 2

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
			# [V] Ausdünnen: Liegt die Dicke deutlich über dem Ziel (Ader wird
			# nicht mehr gebraucht), wird der Überschuss recycelt und fließt
			# dorthin, wo Nahrung gebraucht wird (z. B. zur Front).
			if flags[i] & SimState.FLAG_FRONT:
				continue
			var excess := biomass[i] - target_of(state, i) - THIN_MARGIN
			if excess <= 0:
				continue
			var t := mini(rate[tclass[i]], excess)
			var t_gained := t * SimConfig.RECYCLING_YIELD_PERCENT / 100
			biomass[i] -= t
			food[i] += t_gained
			lost += t - t_gained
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
