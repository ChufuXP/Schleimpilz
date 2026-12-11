# Glossar: Begriffe im Konzept ↔ Namen im Code

Stand: 2026-12-11 · gehört zu `../Schleimpilz-Simulationsplan.md` (F205, F207)

Die Konzepte sind deutsch, die Namen im Code englisch, Kommentare und Ausgaben deutsch (F205). Diese Tabelle ordnet beides einander zu. Sie wird bei jedem Umsetzungsschritt ergänzt.

**Spalte „Stand“:** *geplant* = Name ist festgelegt, Code gibt es noch nicht · *im Code* = so im Code vorhanden.

## Raster und Gelände

| Begriff | Name im Code | Bedeutung | Stand |
|---|---|---|---|
| Hexraster | `hex_grid.gd` | Raster aus Sechseckfeldern („odd-r“) | im Code |
| Feld (fein) | `cell` | ein Feld des feinen Rasters, Nummer `i` | im Code |
| grobes Feld | `coarse_cell` | Feld des Prototyp-Rasters, im Level-Format | im Code |
| Rasterfeinheit | `GRID_SCALE` | feine Felder **je Richtung** pro grobem Feld (2, also 4 je Fläche, F196) | im Code |
| Nachbar | `neighbor` | eines der 6 angrenzenden Felder | im Code |
| Gelände | `terrain` | feste Werte eines Feldes aus dem Level | im Code |
| Wand | `wall` | nicht begehbar | im Code |
| Helligkeit: hell / normal / dunkel | `light`: `BRIGHT` / `NORMAL` / `DARK` | | im Code |
| Feuchte: trocken / normal / nass | `moisture`: `DRY` / `NORMAL` / `WET` | | im Code |
| Geländekombination | `terrain_class` | eine von 9 Kombinationen Helligkeit × Feuchte | im Code |
| Nebel | `fog` | | geplant |
| gesehen | `seen` | Feld wurde vom Pilz schon gesehen | geplant |
| Lichtzone | `light_zone` | helle Felder, in denen gefruchtet wird | geplant |

## Ressourcen und Raten

| Begriff | Name im Code | Bedeutung | Stand |
|---|---|---|---|
| Nahrung (N) | `food` | | im Code |
| Energie (E) | `energy` | | im Code |
| Biomasse (B) | `biomass` | Dicke des Pilzes in einem Feld | im Code |
| Einheit | `UNIT` | 1 N, E oder B = 10 000 (F195) | im Code |
| Rate | `Rate` | Wert mit Basis, Boni und Untergrenze | im Code |
| Basiswert | `base` | | im Code |
| Bonus | `bonus` | Prozentwert mit Quelle | im Code |
| Quelle eines Bonus | `source` | z. B. „dunkel“, „Mutation X“ | im Code |
| Untergrenze | `FLOOR_PERCENT` | mindestens 10 % der Basis (F163) | im Code |
| Modifikator-System | `modifiers.gd` | | im Code |
| Aufschlüsselung | `breakdown()` | Zusammensetzung einer Rate für Tooltips | im Code |
| Verdauung | `digestion` | N → E | im Code |
| Umwandlung | `conversion` | E → B | im Code |
| Ausbreitung | `spread` | neue Felder je Tick | im Code |
| Recycling | `recycling` | B → N mit Verlust | im Code |
| Transport | `transport` | Fluss der Nahrung | im Code |
| Grundverbrauch | `upkeep` | E-Verbrauch je B | im Code |
| Ausbreitung ohne Wolke | `spread_free` | eigene Rate mit −50 % und Expansionsdrang | im Code |
| Energie im Hellen | `bright_cost` | | im Code |
| Verlust im Trockenen | `dry_loss` | | im Code |
| Recycling-Ausbeute | `RECYCLING_YIELD_PERCENT` | 80 % (F146) | im Code |
| Tickrate | `TICKS_PER_SECOND` | 10 (F187) | im Code |
| Umrechnung je Tick | `per_tick()` | Menge je Prototyp-Tick → je Tick (F197) | im Code |
| Umrechnung Dauer | `ticks()` | Prototyp-Ticks → Ticks (F197) | im Code |
| Durchfluss | `flow` | geglättete Nahrungsmenge durch ein Feld | im Code |
| Bedarf | `energy_need()` | fehlende Reserve + fehlende Dicke; bestimmt, wohin Nahrung fließt (F136) | im Code |
| Reserve | `reserve_of()` | Energie, unter der ein Feld Bedarf meldet | im Code |
| Zieldicke | `target_of()` | 1 B + Durchfluss × 2 | im Code |
| Ader | `vein` | Felder mit Durchfluss | im Code |
| Startwerte | `sim_config.gd` | alle Basiswerte | im Code |

## Pilz und Wachstum

| Begriff | Name im Code | Bedeutung | Stand |
|---|---|---|---|
| Pilzfeld | `is_slime()` (Feld mit `biomass > 0`) | | im Code |
| Teil (zusammenhängend) | `parts`, `part_of`, `step_parts.gd` | zusammenhängende Pilzfelder; neu bestimmt, wenn sich das Netz ändert | im Code |
| Hauptteil | `main_part`, `main_mark`, `main_cells` | Teil mit den meisten Ankern (F216, F218), sonst beim Zerreißen das Stück des bisherigen Hauptteils mit der meisten Biomasse (F138, F198) | im Code |
| Nebenteil | – | jeder andere Teil; wächst zum Hauptteil zurück | im Code |
| Wachstum | `growth`, `step_growth.gd` | Tick-Schritt 7 | im Code |
| Front | `FLAG_FRONT` | Pilzfelder hinter den 3 besten Kandidaten; bekommen Nachschub | im Code |
| Vorkommen | `FoodSource` | zusammenhängende Felder mit Nahrung | im Code |
| Wachstumsguthaben | `growth_budget` | füllt sich mit der Ausbreitungsrate; je 1 B darf ein Feld wachsen | im Code |
| Startvorrat | `START_FOOD` | Nahrung beim Start | im Code |
| Ausdünnen | `THIN_MARGIN` | Abbau von Biomasse über der Zieldicke | im Code |
| Wiederanschluss | `StepParts.reconnect()`, `reconnect_dist` | Nebenteil wächst 1 Feld je Tick auf kürzestem Weg zum Hauptteil (F138); fehlt Biomasse, wandert er | im Code |
| Wandern | `FLAG_MIGRATE`, `migrate_cells` | hinten abbauen, damit vorn Biomasse frei wird (F158) | im Code |
| Abbau | `FLAG_RETRACT`, `recycling()`, `is_retracting()` | Feld wird zurückgebaut (Recycling) | im Code |
| Abbaugrenze | `idle_limit` | Ticks bis zum Abbau, je nach Art (ungenutzt, Parallelfeld, erfolglose Front) | im Code |
| Schleimspur | `residue` | verlassenes Feld, nur gelockt wieder bewachsen (F214) | im Code |
| Versorgungsbaum | `transport()` | Nahrung fließt von Quellen zum Bedarf | im Code |
| Quelle | `SOURCE_MIN` | Feld mit Nahrung über dem eigenen Bedarf | im Code |
| Vorkommen-Feld | `FLAG_DEPOSIT` | Feld eines Vorkommens mit Nahrung | im Code |
| Feld aufgeben | `remove_slime()` | | im Code |
| ungenutzt | `idle` | Ticks ohne Durchfluss | im Code |
| darf weg, ohne zu trennen | `is_locally_removable()` | örtliche Prüfung (Plan Abschnitt 4) | im Code |
| echte Brücke | `bridge_map`, `update_bridges()` | Feld, dessen Wegfall seinen Teil wirklich trennt (netzweit, Tarjan) | im Code |
| darf weg (F228) | `may_remove()`, `may_remove_now()` | örtlich abbaubar oder keine echte Brücke; netzweit erlaubt höchstens 1 Feld je Tick, und nur vor jedem anderen Wegfall | im Code |
| Ressourcenkette | `step_resources.gd` | Schritte 1–5 | im Code |
| Pilzfelder (Liste) | `slime_cells` | aktive Felder, sortiert (F210) | im Code |
| Mengenbilanz | `stats`, `totals`, `total_mass()` | | im Code |
| Absterben | `stats["died"]` | Feld stirbt, Biomasse geht verloren (F201) | im Code |

## Partikel und Spur

| Begriff | Name im Code | Bedeutung | Stand |
|---|---|---|---|
| Partikel | `particle_cell`, `particle_dir`, `step_particles.gd` | Feld und Richtung je Partikel | im Code |
| Spur | `trail` | Spurkarte | im Code |
| Tastabstand | `SENSOR_DISTANCE` | | im Code |
| Saum | `FRINGE`, `_allowed()` | erlaubter Rand von 1 Feld um den Pilz | im Code |
| Spur verteilen | `trail_spread` | | im Code |
| Spur verblassen | `trail_fade` | | im Code |
| Spur legen | `trail_deposit` | | im Code |
| Spur im Dunkeln | `trail_dark` | | im Code |
| aktive Fläche | `trail_active`, `trail_active_map` | Pilz, Saum und 2 Ringe (U18) | im Code |

## Nahrungsquellen

| Begriff | Name im Code | Bedeutung | Stand |
|---|---|---|---|
| Nahrungsvorkommen | `FoodSource` | | im Code |
| angebunden | `connected` | Pilz berührt das Vorkommen; Geruch lockt nicht mehr | im Code |
| Geruch | `scent`, `step_food.gd` | eigene Ebene, wird zur Spur addiert | im Code |
| Bakterium | `bact_cell`, `bact_food`, `StepFood.bacteria()` | bewegliche Nahrung (120 N); im Level-Format `bacteria x,y`; zieht alle 10 Ticks zufällig auf ein freies Feld (F225) | im Code |
| Bakterien-Feld | `sim.bact_map` | 1 = Feld trägt ein Bakterium; der Pilz wächst dort nicht hinein | im Code |
| eingekreist | – | kein freies Nachbarfeld mehr (Pilz, Wand, Tür): gefressen (F151, F226) | im Code |
| Bakterien-Geruch | `_add_bacteria_scent()` | wie ein Vorkommen aus 1 grobem Feld, zieht mit (F227) | im Code |
| Fundstück | `item_cell`, `item_kind`, `item_value` | im Level-Format `item` | im Code |
| Happen | `snack` | Fundstück mit Nahrung | im Code |

## Werkzeuge

| Begriff | Name im Code | Bedeutung | Stand |
|---|---|---|---|
| Werkzeuge | `step_tools.gd` | Tick-Schritt 8 und Werkzeug-Befehle | im Code |
| Lockwolke | `lure_center`, `lure_age`, `lure` | Mittelpunkte, Alter, Lockstärke je Feld | im Code |
| Abschreckwolke | `repel_center`, `repel_age`, `repel` | Mittelpunkte, Alter, 1 = in der Wolke | im Code |
| gelockt | `is_lured()` | Feld liegt in einer Lockwolke | im Code |
| Reichweite | `lure_range`, `repel_range` | Rate, Weg um Wände | im Code |
| Dauer | `lure_duration`, `repel_duration` | Rate in Ticks | im Code |
| Anker | `anchors`, `FLAG_ANCHOR` | hält nur sein Feld (F216) | im Code |
| ~~Ankerverbindung~~ | ~~`anchor_link`~~ | entfällt (F216) | – |
| Expansionsdrang | `drive`, `drive_pending`, `drive_switch_tick` | Stufen 0 niedrig, 1 mittel, 2 hoch | im Code |
| Übergangszeit | `DRIVE_TRANSITION` | | im Code |
| Wandern | `_migrate()`, `FLAG_MIGRATE` | hinten abbauen, vorn wachsen (F158) | im Code |
| angebunden (an Nahrung) | `fed` | ein Pilzfeld liegt auf einem Vorkommen | im Code |
| Führung | `guide.gd` | Lockwolken-Führung zu einem oder mehreren Zielen, schreibt eine Befehlsliste | im Code |

## Rätsel

| Begriff | Name im Code | Bedeutung | Stand |
|---|---|---|---|
| Türen und Schalter | `step_puzzle.gd` | Tick-Schritt 9 | im Code |
| Tür | `door_*`, `set_door()` | Wand, die sich öffnen kann; zu = Wand-Bit gesetzt | im Code |
| Stromkreis-Tür | `door_circuit` = 1 | offen, solange der Pilz A und B verbindet (F172, F219) | im Code |
| Schalter-Tür | `door_circuit` = 0 | nur Schalter öffnen/schließen sie; im Level `offen` möglich (F219) | im Code |
| Anschlusspunkt A / B | `door_a` / `door_b` | feine Felder des groben Feldes A bzw. B | im Code |
| Stromkreis | `circuit`, `_connected()` | A und B durch ein zusammenhängendes Stück Pilz verbunden | im Code |
| Schalter | `switch_*` | löst nach Berühren und Verlassen einmal aus, `open` oder `close` (F124c, F220) | im Code |
| Schalter-Zustand | `switch_state` | 0 unberührt, 1 berührt, 2 ausgelöst (verbraucht) | im Code |
| Steg | `bridge` | schmaler Gang | geplant |

## Levelende

| Begriff | Name im Code | Bedeutung | Stand |
|---|---|---|---|
| Levelende | `step_fruiting.gd` | Hunger, Fruchtung, Sporen, Sterne (Teil von Schritt 10) | im Code |
| Hunger (natürlicher) | `hungry`, `hunger_ticks` | nach 600 Ticks ohne Aufnahme von außen (F222); endet mit der nächsten Aufnahme (B3) | im Code |
| Aufnahme von außen | `sim.intake` | Nahrung aus Vorkommen, Happen oder Bakterium aufgenommen | im Code |
| Fruchtung vorbereiten | `prepared`, Befehl `vorbereiten` | endgültig (F166) | im Code |
| Licht neutral | `sim.light_neutral` | kein Meiden, kein Energie-Aufschlag im Hellen (F221); Geruch −50 % | im Code |
| Fruchten | Befehl `fruchten`, `can_fruit` | möglich bei Hunger/vorbereitet und genug Biomasse im Licht (F223) | im Code |
| Biomasse im Licht | `light_biomass()` | nur Hauptteil (F224) | im Code |
| Sporenbildung | `sporulating`, `spore_ticks`, `spore_paused` | feste Dauer (F203), pausiert unter der Mindestbiomasse (F204) | im Code |
| Mindestbiomasse im Licht | `fruit_min_b` (Level-Kopf) | in ganzen B | im Code |
| Mindestzahl Sporen | `min_spores` (Level-Kopf, freiwillig) | Standard 50 | im Code |
| Sporen | `spores` | 1 je 40 B im Licht am Ende | im Code |
| Sterne | `stars` | Schwellen 100 / 150 / 200 % der Mindestzahl | im Code |
| Ergebnis | `result`, `RESULT_WON`, `RESULT_FAILED`, `finished()` | gewonnen, nicht geschafft (F142); danach bleibt der Zustand stehen | im Code |
| Phase | `phase()` | normal, Hunger, vorbereitet, Sporenbildung, gewonnen, nicht geschafft, verloren | im Code |
| verloren (Hauptteil tot) | `state.lost` | bleibt vom Hauptteil nichts übrig, ist das Level verloren (F134) | im Code |


## Ablauf und Tests

| Begriff | Name im Code | Bedeutung | Stand |
|---|---|---|---|
| Simulation | `simulation.gd` | | im Code |
| Tick | `tick` | | im Code |
| Zufallsgenerator | `rng.gd` | Xorshift32, nur Ganzzahlen | im Code |
| Seed | `seed` | | im Code |
| Prüfsumme | `checksum` | SHA-256 über den ganzen Zustand | im Code |
| Referenz-Prüfsummen | `tests/pruefsummen.txt`, `checksum_cases.gd`, `checksums.gd` | gespeicherte Prüfsummen aller Test-Level; Vergleich Windows = Linux | im Code |
| Befehl | `command`, `commands.gd` | wird in Schritt 0 ausgeführt oder mit Grund abgelehnt | im Code |
| Befehlsliste | `command list`, `replay.gd` | Textdatei, wird ohne Grafik abgespielt | im Code |
| Level-Lader | `level_loader.gd` | liest Level-Dateien, baut den Startzustand | im Code |
| Zustand | `sim_state.gd` | alle Felddaten | im Code |
| Startfeld | `start_cell` | | im Code |
| grobes Feld je feinem Feld | `coarse_index` | | im Code |
| Zustandsbild | `snapshot.gd`, `snapshot_image.gd` | Prüfbild als PNG | im Code |
| Leistungsmessung | `bench.gd`, `profiling`, `profile` | Zeit je Schritt des Ticks | im Code |
| Testfall | `test_case.gd` | Grundlage jeder Testdatei: `check`, `check_eq` | im Code |
| Testlauf | `run_tests.gd` | startet alle Dateien `test_*.gd`; zählt auch Skriptfehler (`ErrorCounter`) | im Code |
| Fehler (im Test) | `failures` | Meldungen eines fehlgeschlagenen Tests | im Code |
