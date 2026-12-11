extends RefCounted
## Levelende (`fruiting`): natürlicher Hunger, Fruchtung vorbereiten, Fruchten,
## Sporenbildung, Sporen und Sterne. Teil von Tick-Schritt 10 (Prüfungen).
## Simulationsplan Abschnitt 4 und 5, Konzept v2 Abschnitt 2.3 und 2.4.
##
## - Natürlicher Hunger (B2, F222): nach HUNGER_AFTER ohne Aufnahme von außen
##   (Vorkommen, Happen, Bakterium). Jede Aufnahme beendet ihn (B3).
## - Fruchtung vorbereiten (F165, F166): endgültig.
## - Bei Hunger, nach dem Vorbereiten und während der Sporenbildung ist Licht
##   neutral (F155, F221): kein Meiden, kein Energie-Aufschlag. Nahrung lockt
##   weniger (F165) [V: Geruch −50 %].
## - „Fruchten“ ist möglich bei Hunger oder nach dem Vorbereiten, wenn der
##   Hauptteil genug Biomasse im Licht hat (F164, F223, F224).
## - Sporenbildung (F203, F204): feste Dauer, pausiert unter der Mindestbiomasse.
##   Am Ende 1 Spore je SPORE_BIOMASS B im Licht (Hauptteil). Unter der
##   Mindestzahl ist das Level nicht geschafft (F142), sonst 1–3 Sterne (F145).

const SimConfig := preload("res://scripts/sim/sim_config.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")
const StepFood := preload("res://scripts/sim/step_food.gd")
const Modifiers := preload("res://scripts/sim/modifiers.gd")

const UNIT := SimConfig.UNIT


## Befehle `vorbereiten` und `fruchten` (Schritt 0). Rückgabe: leer oder Grund.
static func execute(sim, name: String) -> String:
	var state: SimState = sim.state
	match name:
		"vorbereiten":
			if state.prepared:
				return "Fruchtung ist schon vorbereitet (F166)"
			state.prepared = true
			_update_neutral(sim)
		"fruchten":
			if state.sporulating:
				return "Sporenbildung läuft schon"
			if not state.hungry and not state.prepared:
				return "erst Fruchtung vorbereiten oder Hunger (F223)"
			if light_biomass(sim) < state.fruit_min_b * UNIT:
				return "zu wenig Biomasse im Licht (%d von %d B)" % [light_biomass(sim) / UNIT, state.fruit_min_b]
			state.sporulating = true
			state.spore_ticks = 0
			sim.commands.event(state.tick, "Sporenbildung beginnt (%d Ticks, F203)" % SimConfig.ticks(SimConfig.SPORULATION))
			_update_neutral(sim)
	return ""


## Biomasse des Hauptteils auf hellen Feldern (F224).
static func light_biomass(sim) -> int:
	var state: SimState = sim.state
	var sum := 0
	for i in sim.main_cells:
		if state.light_of(i) == SimState.LIGHT_BRIGHT:
			sum += state.biomass[i]
	return sum


static func step(sim) -> void:
	var state: SimState = sim.state
	if state.finished():
		return
	# Natürlicher Hunger (B2, B3, F222)
	if sim.intake:
		state.hunger_ticks = 0
		if state.hungry:
			state.hungry = false
			sim.commands.event(state.tick, "Hunger vorbei: Nahrung aufgenommen (B3)")
			_update_neutral(sim)
	else:
		state.hunger_ticks += 1
		if not state.hungry and state.hunger_ticks >= SimConfig.ticks(SimConfig.HUNGER_AFTER):
			state.hungry = true
			sim.commands.event(state.tick, "Natürlicher Hunger (B2)")
			_update_neutral(sim)
	sim.intake = false
	var light := light_biomass(sim)
	var enough: bool = light >= state.fruit_min_b * UNIT
	# Freigabe „Fruchten“ (F164, F223) als Ereignis
	var can: bool = not state.sporulating and (state.hungry or state.prepared) and enough
	if can != state.can_fruit:
		state.can_fruit = can
		if not state.sporulating:
			sim.commands.event(state.tick, "Fruchten %s" % ("möglich" if can else "nicht mehr möglich"))
	if not state.sporulating:
		return
	# Sporenbildung (F203, F204)
	if not enough:
		if not state.spore_paused:
			state.spore_paused = true
			sim.commands.event(state.tick, "Sporenbildung pausiert: zu wenig Biomasse im Licht (F204)")
		return
	if state.spore_paused:
		state.spore_paused = false
		sim.commands.event(state.tick, "Sporenbildung läuft weiter")
	state.spore_ticks += 1
	if state.spore_ticks < SimConfig.ticks(SimConfig.SPORULATION):
		return
	state.spores = light / (SimConfig.SPORE_BIOMASS * UNIT)
	state.stars = 0
	for pct in SimConfig.STAR_PERCENT:
		if state.spores * 100 >= state.min_spores * pct:
			state.stars += 1
	state.sporulating = false
	if state.stars == 0:
		state.result = SimState.RESULT_FAILED
		sim.commands.event(state.tick, "Nicht geschafft: %d Sporen, mindestens %d nötig (F142)" % [state.spores, state.min_spores])
	else:
		state.result = SimState.RESULT_WON
		sim.commands.event(state.tick, "Gewonnen: %d Sporen, %d Stern(e)" % [state.spores, state.stars])


## Licht neutral (F155, F221) und Nahrung lockt weniger (F165), solange der
## Pilz hungert, vorbereitet ist oder Sporen bildet.
static func _update_neutral(sim) -> void:
	var state: SimState = sim.state
	var neutral: bool = state.hungry or state.prepared or state.sporulating
	if neutral == sim.light_neutral:
		return
	sim.light_neutral = neutral
	var fade = sim.mods.get_rate("trail_fade")
	if neutral:
		fade.remove_bonus("hell")
	else:
		fade.set_bonus("hell", SimConfig.BRIGHT_FADE_BONUS, Modifiers.classes_with_light(SimState.LIGHT_BRIGHT))
	StepFood.update_scent(sim, true)
