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



## Reserve eines Feldes: Energie für RESERVE_TICKS Ticks Verbrauch (Plan 5.4).
static func reserve_of(sim, i: int) -> int:
	return reserve_for(sim, i, sim.state.biomass[i])


## Reserve eines Feldes bei Biomasse `b`.
static func reserve_for(sim, i: int, b: int) -> int:
	var state: SimState = sim.state
	var tc: int = state.terrain_class[i]
	var cost: int = sim.mods.get_rate("upkeep").value(tc) * b / UNIT
	if state.light_of(i) == SimState.LIGHT_BRIGHT and not sim.light_neutral:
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
	if is_retracting(state, i):
		return 0   # wird abgebaut: kein Nachschub, keine Verdickung [V]
	# Reserve für die Dicke, die das Feld erreichen soll, sonst bleibt es knapp darunter.
	var b := state.biomass[i]
	var target := target_of(state, i)
	var wanted := reserve_for(sim, i, maxi(b, target)) + maxi(0, target - b)
	return maxi(0, wanted - state.energy[i])


## Energiebedarf aller Pilzfelder auf einmal in `_needs` (wie `energy_need`, aber
## ohne Funktionsaufrufe je Feld; Leistung, Plan 8).
static var _needs := PackedInt64Array()
static var _upkeep_cls := PackedInt64Array()
static var _bright_cls := PackedInt64Array()

static func _load_cost_tables(sim) -> void:
	var up: PackedInt64Array = sim.mods.get_rate("upkeep").by_class
	var br: PackedInt64Array = sim.mods.get_rate("bright_cost").by_class
	_upkeep_cls = up.duplicate()
	_bright_cls = br.duplicate()
	for tc in _bright_cls.size():
		if tc / 3 != SimState.LIGHT_BRIGHT or sim.light_neutral:   # F221
			_bright_cls[tc] = 0


static func fill_needs(sim) -> void:
	var state: SimState = sim.state
	if _needs.size() != state.grid.cell_count:
		_needs.resize(state.grid.cell_count)
	_load_cost_tables(sim)
	var up := _upkeep_cls
	var br := _bright_cls
	var rt := SimConfig.ticks(SimConfig.RESERVE_TICKS)
	var biomass := state.biomass
	var energy := state.energy
	var flow := state.flow
	var flags := state.flags
	var idle := state.idle
	var limit := state.idle_limit
	var tclass := state.terrain_class
	var front := SimState.FLAG_FRONT
	var min_b := SimConfig.MIN_BIOMASS
	var cost_new := SimConfig.NEW_CELL_COST
	for i in sim.slime_cells:
		var id := idle[i]
		if id > 0 and id >= limit[i]:
			_needs[i] = 0
			continue
		var b := biomass[i]
		var t := min_b + flow[i] * TARGET_FACTOR
		if flags[i] & front:
			t += cost_new
		var tc := tclass[i]
		var wanted := (up[tc] * maxi(b, t) / UNIT + br[tc]) * rt + maxi(0, t - b)
		_needs[i] = maxi(0, wanted - energy[i])


## Bedarf eines Feldes für den Transport: was ihm an Energie fehlt und nicht
## schon als Nahrung im Feld liegt, höchstens die Verdauungsrate je Tick.
static func supply_need(sim, i: int, digest_rate: int) -> int:
	var state: SimState = sim.state
	return clampi(energy_need(sim, i) - state.food[i], 0, digest_rate)


## Wird das Feld gerade als ungenutzt abgebaut? Dann verdaut und verdickt es
## nicht mehr, sonst baut es den recycelten Teil gleich wieder auf [V].
static func is_retracting(state: SimState, i: int) -> bool:
	var idle := state.idle[i]
	return idle > 0 and idle >= state.idle_limit[i]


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
	fill_needs(sim)
	for i in sim.slime_cells:
		var n := food[i]
		if n <= 0:
			continue
		var d := mini(n, rate[tclass[i]])
		d = mini(d, _needs[i])
		if d <= 0:
			continue
		food[i] -= d
		energy[i] += d
		total += d
	sim.stats["digested"] += total


# --- 2 Transport -------------------------------------------------------------------

## Nur Nahrung fließt (F110), und nur dorthin, wo Bedarf ist (F136) [v9, umgebaut]:
##
## 1. Quellen sind Felder mit Nahrung über dem eigenen Bedarf (mindestens
##    SOURCE_MIN), z. B. Felder auf einem Vorkommen.
## 2. Breitensuche von allen Quellen durch den Pilz. Jedes Feld hängt an einem
##    Nachbarn, der eine Stufe näher an einer Quelle liegt; davon am dicksten
##    (Gleichstand: kleinste Nummer). So entsteht ein Versorgungsbaum.
## 3. Von außen nach innen: Jedes Feld meldet seinen Bedarf plus den Bedarf
##    aller Felder dahinter an sein Elternfeld, höchstens so viel, wie die Kante
##    tragen kann (Transportrate × Biomasse des dünneren Feldes, v9).
## 4. Von innen nach außen: Die Quellen geben ab, höchstens ihren Überschuss.
##    Reicht es nicht, bekommen alle anteilig weniger.
##
## Nahrung bleibt so auf dem Vorkommen liegen, bis sie gebraucht wird, und der
## Durchfluss sammelt sich auf wenigen dicken Wegen: Daraus werden Adern;
## Felder ohne Durchfluss werden abgebaut. Überschuss wird nicht verteilt.
const SOURCE_MIN := UNIT / 4

static var _order := PackedInt32Array()
static var _parent := PackedInt32Array()
static var _dist := PackedInt32Array()
static var _need := PackedInt64Array()
static var _agg := PackedInt64Array()
static var _got := PackedInt64Array()
static var _surplus := PackedInt64Array()
static var _root := PackedInt32Array()


static func transport(sim) -> void:
	var state: SimState = sim.state
	var n := state.grid.cell_count
	if _parent.size() != n:
		_parent.resize(n)
		_dist.resize(n)
		_need.resize(n)
		_agg.resize(n)
		_got.resize(n)
		_surplus.resize(n)
		_root.resize(n)
		_dist.fill(-1)
	var food := state.food
	var biomass := state.biomass
	var flow := state.flow
	var tclass := state.terrain_class
	var neighbors := state.grid.neighbors
	var rate: PackedInt64Array = sim.mods.get_rate("transport").by_class
	var digest: PackedInt64Array = sim.mods.get_rate("digestion").by_class
	var cells: PackedInt32Array = sim.slime_cells

	# 1 Bedarf und Quellen
	fill_needs(sim)
	_order.resize(0)
	for i in cells:
		var own := _needs[i]
		_need[i] = clampi(own - food[i], 0, digest[tclass[i]])
		_agg[i] = 0
		_got[i] = 0
		_surplus[i] = 0
		_parent[i] = -1
		_dist[i] = -1
		if food[i] - own >= SOURCE_MIN:
			_surplus[i] = food[i] - own
			_need[i] = 0
			_dist[i] = 0
			_order.append(i)

	# 2 Versorgungsbaum (Breitensuche, Felder in aufsteigender Reihenfolge)
	var k := 0
	while k < _order.size():
		var i := _order[k]
		k += 1
		var base := i * 6
		for d in 6:
			var nb := neighbors[base + d]
			if nb < 0 or biomass[nb] <= 0 or _dist[nb] >= 0:
				continue
			_dist[nb] = _dist[i] + 1
			_order.append(nb)
	for idx in range(_order.size()):
		var i := _order[idx]
		if _dist[i] == 0:
			continue
		var best := -1
		var base := i * 6
		for d in 6:
			var nb := neighbors[base + d]
			if nb < 0 or biomass[nb] <= 0 or _dist[nb] != _dist[i] - 1:
				continue
			if best < 0 or biomass[nb] > biomass[best] or (biomass[nb] == biomass[best] and nb < best):
				best = nb
		_parent[i] = best

	# 3 Bedarf nach innen melden
	for idx in range(_order.size() - 1, -1, -1):
		var i := _order[idx]
		_agg[i] += _need[i]
		var p := _parent[i]
		if p < 0:
			continue
		var cap := mini(rate[tclass[i]], rate[tclass[p]]) * mini(biomass[i], biomass[p]) / UNIT
		_agg[i] = mini(_agg[i], cap)
		_agg[p] += _agg[i]

	# 4 Nach außen liefern. _got = was ein Feld für sich und die Felder dahinter bekommt.
	for idx in range(_order.size()):
		var i := _order[idx]
		var p := _parent[i]
		if p < 0:
			# Quelle: gibt höchstens ihren Überschuss. Abgezogen wird bei der
			# Lieferung, damit durch Abrunden keine Nahrung verloren geht.
			_root[i] = i
			_got[i] = mini(_surplus[i], _agg[i])
			flow[i] += (_got[i] - flow[i]) * FLOW_SMOOTHING / 100
			continue
		_root[i] = _root[p]
		# Anteil am Elternfeld: was die Eltern bekommen haben, anteilig zu ihrem Bedarf
		var parent_agg := _agg[p]
		var share := _agg[i]
		if parent_agg > 0 and _got[p] < parent_agg:
			share = _agg[i] * _got[p] / parent_agg
		_got[i] = share
		var own := _need[i]
		if _agg[i] > 0 and share < _agg[i]:
			own = _need[i] * share / _agg[i]
		food[i] += own
		food[_root[i]] -= own
		flow[i] += (share - flow[i]) * FLOW_SMOOTHING / 100
	# Felder, die keine Quelle erreichen, haben keinen Durchfluss.
	for i in cells:
		if _dist[i] < 0:
			flow[i] -= flow[i] * FLOW_SMOOTHING / 100
	update_idle(sim)


## Zähler für ungenutzte Felder (`idle`), wie Version 9:
## - Felder eines Vorkommens zählen nie.
## - Randfelder (mit freiem Nachbarn): nur wenn der Pilz an Nahrung hängt, das
##   Feld nichts trägt und weder es noch ein Nachbar Geruch hat („erfolglose
##   Front“, Abbau nach FRONT_GIVE_UP).
## - Übrige Felder: Durchfluss unter IDLE_FLOW (Abbau nach IDLE_TICKS) oder
##   unter PARALLEL_PERCENT des stärksten Nachbarn („Parallelfeld“, Abbau nach
##   PARALLEL_TICKS; bündelt Flächen zu Adern).
## Die Abbaugrenze je Feld steht danach in `state.idle_limit`.

static func update_idle(sim) -> void:
	var state: SimState = sim.state
	var idle_limit := state.idle_limit
	var flow := state.flow
	var idle := state.idle
	var flags := state.flags
	var biomass := state.biomass
	var scent := state.scent
	var neighbors := state.grid.neighbors
	var cells: PackedInt32Array = sim.slime_cells
	var fed := false
	for i in cells:
		if flags[i] & SimState.FLAG_DEPOSIT:
			fed = true
			break
	sim.fed = fed
	# Wandern endet, sobald der Pilz an Nahrung hängt; Nebenteile, die zum
	# Hauptteil zurückwandern, behalten ihre Markierung (F138) [V].
	if fed and not sim.migrate_cells.is_empty():
		var keep := PackedInt32Array()
		var several: bool = sim.part_count > 1
		for i in sim.migrate_cells:
			if several and state.main_mark[i] == 0 and state.biomass[i] > 0:
				keep.append(i)
			else:
				flags[i] &= ~SimState.FLAG_MIGRATE
		sim.migrate_cells = keep
	sim.update_bridges()
	var unused_limit := SimConfig.ticks(SimConfig.IDLE_TICKS)
	var parallel_limit := SimConfig.ticks(SimConfig.PARALLEL_TICKS)
	var front_limit := SimConfig.ticks(SimConfig.FRONT_GIVE_UP)
	for i in cells:
		if flags[i] & (SimState.FLAG_ANCHOR):
			idle[i] = 0
			continue
		if state.repel[i] or flags[i] & SimState.FLAG_MIGRATE:
			# Abschreckwolke (F199) oder Wandern (F158): sofort zum Abbau, auch mit Durchfluss
			idle[i] += 1
			idle_limit[i] = 1
			_hold_if_needed(sim, i)
			continue
		if flags[i] & SimState.FLAG_DEPOSIT:
			idle[i] = 0
			continue
		var edge := false
		var targeted: bool = scent[i] > 0 or sim.is_lured(i)
		var max_nb := 0
		var base := i * 6
		for d in 6:
			var nb := neighbors[base + d]
			if nb < 0:
				continue
			if biomass[nb] > 0:
				max_nb = maxi(max_nb, flow[nb])
			elif not state.is_wall(nb):
				edge = true
				if scent[nb] > 0 or state.food[nb] > 0 or sim.is_lured(nb):
					targeted = true
		var counts := false
		if edge:
			counts = fed and not targeted and flow[i] < 2 * IDLE_FLOW
			idle_limit[i] = front_limit
		elif flow[i] < IDLE_FLOW:
			counts = true
			idle_limit[i] = unused_limit
		elif max_nb > 4 * IDLE_FLOW and flow[i] * 100 < max_nb * SimConfig.PARALLEL_PERCENT:
			counts = true
			idle_limit[i] = parallel_limit
		idle[i] = idle[i] + 1 if counts else 0
		_hold_if_needed(sim, i)


## F228: Ein Feld, dessen Abbau seinen Teil wirklich trennen würde (echte
## Brücke), gilt nicht als „im Abbau“. Es bleibt knapp unter der Grenze, wird
## weiter versorgt und hält die Verbindung als dünne Ader.
static func _hold_if_needed(sim, i: int) -> void:
	var state: SimState = sim.state
	var limit := state.idle_limit[i]
	if state.idle[i] >= limit and not sim.may_remove(i):
		state.idle[i] = limit - 1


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
		if is_retracting(state, i):
			continue
		# [V] Auch über der Zieldicke wird überschüssige Energie zu Biomasse:
		# Energie fließt nicht (F110), Biomasse lässt sich später recyceln (F150).
		var tc := tclass[i]
		var b := biomass[i]
		var t := SimConfig.MIN_BIOMASS + state.flow[i] * TARGET_FACTOR
		if state.flags[i] & SimState.FLAG_FRONT:
			t += SimConfig.NEW_CELL_COST
		var missing := maxi(t - b, rate[tc])
		var spare := energy[i] - (_upkeep_cls[tc] * b / UNIT + _bright_cls[tc]) * reserve_ticks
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
	var neutral: bool = sim.light_neutral   # Licht neutral (F221)
	var spent := 0
	var dry_lost := 0
	for i in sim.slime_cells:
		var tc := tclass[i]
		flags[i] &= ~SimState.FLAG_RETRACT
		var cost := upkeep_rate[tc] * biomass[i] / UNIT
		if state.light_of(i) == SimState.LIGHT_BRIGHT and not neutral:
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
## IDLE_TICKS (v9). Nie: Ankerfelder (F120a, F216).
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
	var limits := state.idle_limit
	var protect := SimState.FLAG_ANCHOR
	var lost := 0
	var to_remove := PackedInt32Array()
	for i in sim.slime_cells:
		var starving: bool = flags[i] & SimState.FLAG_RETRACT != 0
		# Ankerfeld: nie abbauen, nur ausdünnen (F120a, F216)
		var held: bool = flags[i] & protect != 0
		if held or (not starving and (idle[i] == 0 or idle[i] < limits[i])):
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
		if not sim.may_remove_now(i):
			if starving and sim.bridge_map[i] != 0:
				to_remove.append(i)   # echte Brücke ohne Energie: stirbt (F201)
			continue
		var r := mini(rate[tclass[i]], biomass[i])
		var gained := r * SimConfig.RECYCLING_YIELD_PERCENT / 100
		biomass[i] -= r
		food[i] += gained
		lost += r - gained
		if biomass[i] == 0:
			to_remove.append(i)
			sim.removed_tick = state.tick
	sim.stats["recycling_loss"] += lost
	for i in to_remove:
		sim.remove_slime(i)
