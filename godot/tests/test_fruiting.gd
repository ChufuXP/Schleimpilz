extends "res://tests/test_case.gd"
## Tests für das Levelende (S11): natürlicher Hunger, Fruchtung vorbereiten,
## Licht neutral, Fruchten, Sporenbildung, Sporen und Sterne.

const LevelLoader := preload("res://scripts/sim/level_loader.gd")
const Simulation := preload("res://scripts/sim/simulation.gd")
const SimConfig := preload("res://scripts/sim/sim_config.gd")
const SimState := preload("res://scripts/sim/sim_state.gd")
const StepFruiting := preload("res://scripts/sim/step_fruiting.gd")
const StepResources := preload("res://scripts/sim/step_resources.gd")

const U := SimConfig.UNIT
const LIGHT_ROW := 20   # feine Zeile mitten in der Lichtung von T4
const LIGHT_FROM := 38
const LIGHT_TO := 52


## T4 ohne Startpilz; der Hauptteil ist ein Strang in der Lichtung (fein 38..52, Zeile 20).
func _t4_light(b_per_cell: int) -> Simulation:
	var loader := LevelLoader.new()
	loader.load_file("res://levels/t4_lichtung.txt")
	var state := loader.build_state()
	state.biomass.fill(0)
	state.energy.fill(0)
	var sim := Simulation.new(state)
	for col in range(LIGHT_FROM, LIGHT_TO + 1):
		var i := state.grid.index(col, LIGHT_ROW)
		sim.add_slime(i, b_per_cell, 5 * U)
	sim._refresh_slime_cells()
	sim.StepParts.update(sim)
	return sim


func _cmd(sim: Simulation, name: String) -> String:
	return StepFruiting.execute(sim, name)


func _texts(sim: Simulation) -> PackedStringArray:
	var out := PackedStringArray()
	for e in sim.commands.events:
		out.append(e["text"])
	return out


func test_light_line_is_bright() -> void:
	var sim := _t4_light(10 * U)
	check(sim.state.light_of(sim.state.grid.index(44, LIGHT_ROW)) == SimState.LIGHT_BRIGHT, "Lichtung ist hell")
	check_eq(StepFruiting.light_biomass(sim), 15 * 10 * U, "Biomasse im Licht = 15 Felder × 10 B")


func test_natural_hunger_and_end() -> void:
	var sim := _t4_light(2 * U)
	var after := SimConfig.ticks(SimConfig.HUNGER_AFTER)
	for _t in after - 1:
		StepFruiting.step(sim)
	check(not sim.state.hungry, "vor Ablauf kein Hunger")
	StepFruiting.step(sim)
	check(sim.state.hungry, "nach %d Ticks ohne Aufnahme: Hunger (B2, F222)" % after)
	check(sim.light_neutral, "bei Hunger ist Licht neutral (F155)")
	sim.intake = true
	StepFruiting.step(sim)
	check(not sim.state.hungry, "Aufnahme beendet den Hunger (B3)")
	check(not sim.light_neutral, "Licht wieder normal")
	check_eq(sim.state.hunger_ticks, 0, "Zähler zurückgesetzt")


func test_intake_from_deposit_detected() -> void:
	var loader := LevelLoader.new()
	loader.load_file("res://levels/t4_lichtung.txt")
	var sim := Simulation.new(loader.build_state())
	sim.commands.add(0, "lock", PackedStringArray(["19,20"]))   # zum Vorkommen locken
	var got := false
	for _t in 120:
		sim.tick()
		if sim.state.hunger_ticks == 0 and sim.state.tick > 5:
			got = true
	check(got, "Verbrauch aus dem Vorkommen zählt als Aufnahme (F222)")


func test_prepare_is_final_and_neutral() -> void:
	var sim := _t4_light(2 * U)
	var fade = sim.mods.get_rate("trail_fade")
	var bright_class := SimState.LIGHT_BRIGHT * 3 + SimState.MOISTURE_NORMAL
	var fade_before: int = fade.value(bright_class)
	check_eq(_cmd(sim, "vorbereiten"), "", "vorbereiten angenommen")
	check(_cmd(sim, "vorbereiten").contains("schon"), "zweites Mal abgelehnt (F166)")
	check(sim.light_neutral, "Licht neutral (F221)")
	check(fade.value(bright_class) < fade_before, "Spur verblasst im Hellen nicht mehr schneller")
	# kein Energie-Aufschlag im Hellen (F221)
	var i := sim.state.grid.index(44, LIGHT_ROW)
	var e0 := sim.state.energy[i]
	StepResources.upkeep(sim)
	var spent := e0 - sim.state.energy[i]
	var base: int = sim.mods.get_rate("upkeep").value(bright_class) * sim.state.biomass[i] / U
	check_eq(spent, base, "nur Grundverbrauch, kein Aufschlag im Hellen")


func test_fruiting_needs_phase_and_light() -> void:
	var sim := _t4_light(2 * U)   # 30 B im Licht, Level verlangt 80 B
	check(_cmd(sim, "fruchten").contains("erst Fruchtung vorbereiten"), "ohne Vorbereiten/Hunger abgelehnt (F223)")
	_cmd(sim, "vorbereiten")
	check(_cmd(sim, "fruchten").contains("zu wenig Biomasse"), "zu wenig im Licht abgelehnt (F164)")
	var sim2 := _t4_light(10 * U)   # 150 B im Licht
	_cmd(sim2, "vorbereiten")
	StepFruiting.step(sim2)
	check(sim2.state.can_fruit, "Fruchten möglich")
	check("Fruchten möglich" in _texts(sim2), "Ereignis „Fruchten möglich“")
	check_eq(_cmd(sim2, "fruchten"), "", "fruchten angenommen")
	check(sim2.state.sporulating, "Sporenbildung läuft")


func test_sporulation_pauses_and_counts() -> void:
	var sim := _t4_light(12 * U)   # 180 B im Licht → 4 Sporen
	_cmd(sim, "vorbereiten")
	_cmd(sim, "fruchten")
	var total := SimConfig.ticks(SimConfig.SPORULATION)
	for _t in 10:
		StepFruiting.step(sim)
	# Biomasse im Licht unter die Mindestmenge senken: pausiert (F204)
	var saved := sim.state.biomass.duplicate()
	for col in range(LIGHT_FROM, LIGHT_TO + 1):
		sim.state.biomass[sim.state.grid.index(col, LIGHT_ROW)] = 2 * U
	for _t in 20:
		StepFruiting.step(sim)
	check_eq(sim.state.spore_ticks, 10, "Fortschritt pausiert unter der Mindestmenge")
	check(sim.state.spore_paused, "pausiert gemeldet")
	sim.state.biomass = saved
	for _t in total - 10:
		StepFruiting.step(sim)
	check_eq(sim.state.result, SimState.RESULT_WON, "gewonnen")
	check_eq(sim.state.spores, 4, "180 B / 40 B = 4 Sporen")
	check_eq(sim.state.stars, 3, "4 Sporen bei Mindestzahl 2 = 3 Sterne (× 2)")
	var checksum := sim.state.checksum()
	sim.tick()
	check_eq(sim.state.checksum(), checksum, "nach dem Ende bleibt der Zustand stehen")


func test_too_few_spores_not_passed() -> void:
	var sim := _t4_light(6 * U)   # 90 B → 2 Sporen
	sim.state.min_spores = 3
	_cmd(sim, "vorbereiten")
	_cmd(sim, "fruchten")
	for _t in SimConfig.ticks(SimConfig.SPORULATION):
		StepFruiting.step(sim)
	check_eq(sim.state.spores, 2, "2 Sporen")
	check_eq(sim.state.result, SimState.RESULT_FAILED, "unter der Mindestzahl: nicht geschafft (F142)")
	check_eq(sim.state.phase(), "nicht geschafft", "Phase")
