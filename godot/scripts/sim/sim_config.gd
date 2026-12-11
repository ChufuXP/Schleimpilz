extends RefCounted
## Startwerte der Simulation (`sim config`), Simulationsplan Abschnitt 5.4.
##
## Einheiten:
## - Mengen sind Ganzzahlen in Zehntausendsteln (F195): 1 N, E oder B = UNIT.
## - Werte „je Tick“ sind hier in **Prototyp-Ticks** angegeben und werden mit
##   `per_tick()` auf die eingestellte Tickrate umgerechnet; Dauern mit `ticks()`
##   (F197). So bleibt die Tickrate eine Stellschraube (F187, F210).
## - Werte „je Feld“ gelten je feinem Feld; Gesamtmengen sind schon × 4 (F196).
##
## Alle Werte sind Balance-Werte (Konzept v2, 13.2).

const Modifiers := preload("res://scripts/sim/modifiers.gd")

## Eine ganze Einheit Nahrung, Energie oder Biomasse (F195).
const UNIT := 10_000

## Tickrate (F187) und Tempo des Prototyps (Version 9, Teil D3).
const TICKS_PER_SECOND := 10
const PROTOTYPE_TICKS_PER_SECOND := 5

## Rasterfeinheit (F196): feine Felder je Richtung pro grobem Feld.
const GRID_SCALE := 2

# --- Start (F186) -------------------------------------------------------------

## Startnahrung des Plasmodiums in ganzen N (Version 9: Start-Energie 90 E × 4).
## [V] Als Nahrung statt Energie, weil Energie nicht fließt (F110): So kann der
## Vorrat zur Wachstumsfront wandern.
const START_FOOD := 360
## Zahl der Startfelder: Startfeld und sein Ring.
const START_CELLS := 7

# --- Raten: Basiswerte je feinem Feld und Prototyp-Tick, in UNIT ---------------

const DIGESTION := 5 * UNIT              # N → E je Feld (v9: 5 E je B bei 1 B)
const CONVERSION := UNIT                 # E → B je Feld [V] (v9: Adern 0,1 B; Wachstum dort unbegrenzt 1 E → 1 B)
const SPREAD := 4 * UNIT                 # neue Felder je Tick, ganzer Pilz (v9: 1 grobes Feld = 4 feine)
const RECYCLING := UNIT                  # B je Feld (v9: Rückzug 1 B)
const TRANSPORT := UNIT                  # N je ganzem B des dünneren Feldes und Kante (v9: 1 E je B)
const UPKEEP := 30                       # E je ganzem B (v9: 0,003 E)
const BRIGHT_COST := UNIT / 2            # zusätzliche E je Feld im Hellen (v9: Gefahrenzone 0,5 E)
const DRY_LOSS := UNIT / 10              # B-Verlust je Feld im Trockenen [V] (0,05 B nach Umrechnung)

## Recycling-Ausbeute in Prozent (F146: 1 B → 0,8 N).
const RECYCLING_YIELD_PERCENT := 80

# --- Geländeboni in Prozent (Konzept v2, 5.2) ----------------------------------

const DARK_CONVERSION_BONUS := 50        # [V]
const WET_TRANSPORT_BONUS := 50          # [V]
const WET_SPREAD_BONUS := 50             # [V]

# --- Ausbreitung ohne Wolke und Expansionsdrang (F122, F130a) -----------------

const NO_CLOUD_SPREAD_BONUS := -50       # v9: ohne Lockpunkt halb so schnell
const DRIVE_LOW_SPREAD := -50            # [V]
const DRIVE_LOW_UPKEEP := -20            # [V]
const DRIVE_HIGH_SPREAD := 50            # [V]
const DRIVE_HIGH_UPKEEP := 20            # [V]
const DRIVE_TRANSITION := 20             # Prototyp-Ticks (F130b)

# --- Adern, Reserve, Abbau -----------------------------------------------------

const MIN_BIOMASS := UNIT                # Mindestdicke je Feld (F180a)
const NEW_CELL_COST := UNIT              # Biomasse für ein neues Feld (F158)
const TARGET_B_PER_FLOW := 1             # Zieldicke = 1 B + Durchfluss × Faktor (v9)
const RESERVE_TICKS := 100               # Prototyp-Ticks Grundverbrauch (v9)
const IDLE_TICKS := 15                   # Prototyp-Ticks ohne Durchfluss bis Abbau (v9)
const PARALLEL_PERCENT := 20             # Parallelfeld: Durchfluss unter 20 % des stärksten Nachbarn (v9)
const PARALLEL_TICKS := 8                # … wird nach 8 Prototyp-Ticks abgebaut, Bündelung zu Adern (v9)
const FRONT_GIVE_UP := 20                # erfolglose Front zieht sich nach 20 Prototyp-Ticks zurück (v9)
const RESIDUE_TICKS := 50               # Schleimspur verblasst nach 50 Prototyp-Ticks (F214, v9-Code)

# --- Werkzeuge (Konzept v2, Abschnitt 6) ---------------------------------------

const CLOUD_RANGE := 6                   # grobe Felder (F117, F168b); fein: × GRID_SCALE
const CLOUD_COUNT := 1                   # F119a, F168b
const CLOUD_DURATION := 150              # Prototyp-Ticks [V] (= 30 s)
const ANCHOR_COUNT := 1                  # F120c

# --- Nahrung --------------------------------------------------------------------

const FOOD_SMALL := 480                  # ganze N je Vorkommen (v9: 120 × 4)
const FOOD_MEDIUM := 6_000               # v9: Testempfehlung 1 500 × 4
const FOOD_LARGE := 120_000              # v9: 30 000 × 4
const BACTERIUM_FOOD := 120              # ganze N [V]
const BACTERIUM_MOVE_EVERY := 5          # Prototyp-Ticks [V] (= 1 s)
const SNACK_FOOD := 200                  # ganze N (v9: 50 × 4)

# --- Levelende -------------------------------------------------------------------

const HUNGER_AFTER := 300                # Prototyp-Ticks ohne Aufnahme von außen [V] (= 60 s, F222)
const SCENT_END_PERCENT := 50            # Geruch bei Hunger/vorbereitet in % (F165 „lockt weniger“) [V]
const SPORE_BIOMASS := 40                # ganze B im Licht je Spore [V]
const SPORULATION := 50                  # Prototyp-Ticks (F203: 10 s)
const MIN_SPORES := 50                   # [V]
const STAR_PERCENT: Array[int] = [100, 150, 200]   # Sternschwellen in % der Mindestzahl [V]

# --- Partikel (Plan 6.2) -----------------------------------------------------------

const CELLS_PER_PARTICLE := 10           # [V]
const MAX_PARTICLES := 2_000             # [V]
const SENSOR_DISTANCE := 2               # feine Felder [V]
const FRINGE := 1                        # feine Felder [V]

# --- Spur (Plan 6.3) ----------------------------------------------------------------

const TRAIL_DEPOSIT := 100               # Spur je Partikel und Tick [V]
const TRAIL_DARK := 20                   # Spur je Tick auf dunklen Feldern, weniger als Geruch (F162) [V]
const TRAIL_FADE := 5                    # Verblassen in % je Tick [V]
const BRIGHT_FADE_BONUS := 100           # hell: Verblassen +100 % [V]
const TRAIL_SPREAD := 20                 # Anteil in %, den ein Feld je Tick an die Nachbarn abgibt [V]

# --- Geruch (Plan 6.3) --------------------------------------------------------------

const SCENT_PER_STEP := 100              # Spur-Einheiten je Feld näher an der Quelle [V]


## Menge je Prototyp-Tick → Menge je Tick bei der eingestellten Tickrate (F197).
@warning_ignore("integer_division")
static func per_tick(amount_per_prototype_tick: int) -> int:
	return amount_per_prototype_tick * PROTOTYPE_TICKS_PER_SECOND / TICKS_PER_SECOND


## Dauer in Prototyp-Ticks → Dauer in Ticks bei der eingestellten Tickrate (F197).
@warning_ignore("integer_division")
static func ticks(prototype_ticks: int) -> int:
	return prototype_ticks * TICKS_PER_SECOND / PROTOTYPE_TICKS_PER_SECOND


## Legt alle Raten mit Basiswerten und Geländeboni an (Plan 5.1, 5.2).
## Werte je Tick sind bereits auf die Tickrate umgerechnet.
static func create_modifiers() -> Modifiers:
	var m := Modifiers.new()
	m.add("digestion", "Verdauung", per_tick(DIGESTION))
	m.add("conversion", "Umwandlung", per_tick(CONVERSION)).set_bonus(
		"dunkel", DARK_CONVERSION_BONUS, Modifiers.classes_with_light(2))
	m.add("spread", "Ausbreitung", per_tick(SPREAD)).set_bonus(
		"nass", WET_SPREAD_BONUS, Modifiers.classes_with_moisture(2))
	var free := m.add("spread_free", "Ausbreitung ohne Wolke", per_tick(SPREAD))
	free.set_bonus("nass", WET_SPREAD_BONUS, Modifiers.classes_with_moisture(2))
	free.set_bonus("ohne Wolke", NO_CLOUD_SPREAD_BONUS)
	m.add("recycling", "Recycling", per_tick(RECYCLING))
	m.add("transport", "Transport", per_tick(TRANSPORT)).set_bonus(
		"nass", WET_TRANSPORT_BONUS, Modifiers.classes_with_moisture(2))
	m.add("upkeep", "Grundverbrauch", per_tick(UPKEEP))
	m.add("bright_cost", "Energie im Hellen", per_tick(BRIGHT_COST))
	m.add("dry_loss", "Verlust im Trockenen", per_tick(DRY_LOSS))
	m.add("lure_range", "Reichweite Lockwolke", CLOUD_RANGE * GRID_SCALE)
	m.add("lure_count", "Anzahl Lockwolken", CLOUD_COUNT)
	m.add("lure_duration", "Dauer Lockwolke", ticks(CLOUD_DURATION))
	m.add("repel_range", "Reichweite Abschreckwolke", CLOUD_RANGE * GRID_SCALE)
	m.add("repel_count", "Anzahl Abschreckwolken", CLOUD_COUNT)
	m.add("repel_duration", "Dauer Abschreckwolke", ticks(CLOUD_DURATION))
	m.add("anchor_count", "Anzahl Anker", ANCHOR_COUNT)
	m.add("trail_deposit", "Spur je Partikel", TRAIL_DEPOSIT)
	m.add("trail_dark", "Spur im Dunkeln", TRAIL_DARK)
	m.add("trail_fade", "Verblassen der Spur (%)", TRAIL_FADE).set_bonus(
		"hell", BRIGHT_FADE_BONUS, Modifiers.classes_with_light(1))
	m.add("trail_spread", "Verteilen der Spur (%)", TRAIL_SPREAD)
	return m
