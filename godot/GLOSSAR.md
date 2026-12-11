# Glossar: Begriffe im Konzept ↔ Namen im Code

Stand: 2026-12-11 · gehört zu `../Schleimpilz-Simulationsplan.md` (F205, F207)

Die Konzepte sind deutsch, die Namen im Code englisch, Kommentare und Ausgaben deutsch (F205). Diese Tabelle ordnet beides einander zu. Sie wird bei jedem Umsetzungsschritt ergänzt.

**Spalte „Stand“:** *geplant* = Name ist festgelegt, Code gibt es noch nicht · *im Code* = so im Code vorhanden.

## Raster und Gelände

| Begriff | Name im Code | Bedeutung | Stand |
|---|---|---|---|
| Hexraster | `HexGrid`, `hex_grid.gd` | Raster aus Sechseckfeldern („odd-r“) | geplant |
| Feld (fein) | `cell` | ein Feld des feinen Rasters, Nummer `i` | geplant |
| grobes Feld | `coarse_cell` | Feld des Prototyp-Rasters, im Level-Format | geplant |
| Rasterfeinheit | `cells_per_coarse` | feine Felder je grobem Feld (4, F196) | geplant |
| Nachbar | `neighbor` | eines der 6 angrenzenden Felder | geplant |
| Gelände | `terrain` | feste Werte eines Feldes aus dem Level | geplant |
| Wand | `wall` | nicht begehbar | geplant |
| Helligkeit: hell / normal / dunkel | `light`: `BRIGHT` / `NORMAL` / `DARK` | | geplant |
| Feuchte: trocken / normal / nass | `moisture`: `DRY` / `NORMAL` / `WET` | | geplant |
| Geländekombination | `terrain_class` | eine von 9 Kombinationen Helligkeit × Feuchte | geplant |
| Nebel | `fog` | | geplant |
| gesehen | `seen` | Feld wurde vom Pilz schon gesehen | geplant |
| Lichtzone | `light_zone` | helle Felder, in denen gefruchtet wird | geplant |

## Ressourcen und Raten

| Begriff | Name im Code | Bedeutung | Stand |
|---|---|---|---|
| Nahrung (N) | `food` | | geplant |
| Energie (E) | `energy` | | geplant |
| Biomasse (B) | `biomass` | Dicke des Pilzes in einem Feld | geplant |
| Einheit | `UNIT` | 1 N, E oder B = 10 000 (F195) | geplant |
| Rate | `Rate` | Wert mit Basis, Boni und Untergrenze | geplant |
| Basiswert | `base` | | geplant |
| Bonus | `bonus` | Prozentwert mit Quelle | geplant |
| Quelle eines Bonus | `source` | z. B. „dunkel“, „Mutation X“ | geplant |
| Untergrenze | `floor_percent` | mindestens 10 % der Basis (F163) | geplant |
| Modifikator-System | `modifiers.gd` | | geplant |
| Aufschlüsselung | `breakdown()` | Zusammensetzung einer Rate für Tooltips | geplant |
| Verdauung | `digestion` | N → E | geplant |
| Umwandlung | `conversion` | E → B | geplant |
| Ausbreitung | `spread` | neue Felder je Tick | geplant |
| Recycling | `recycling` | B → N mit Verlust | geplant |
| Transport | `transport` | Fluss der Nahrung | geplant |
| Grundverbrauch | `upkeep` | E-Verbrauch je B | geplant |
| Durchfluss | `flow` | geglättete Nahrungsmenge durch ein Feld | geplant |
| Bedarf | `demand` | wohin Nahrung fließen soll (F136) | geplant |
| Reserve | `reserve` | Energie, unter der ein Feld Bedarf meldet | geplant |
| Zieldicke | `target_biomass` | | geplant |
| Ader | `vein` | Felder mit Durchfluss | geplant |
| Startwerte | `sim_config.gd` | alle Basiswerte | geplant |

## Pilz und Wachstum

| Begriff | Name im Code | Bedeutung | Stand |
|---|---|---|---|
| Pilzfeld | `slime cell` (Feld mit `biomass > 0`) | | geplant |
| Teil (zusammenhängend) | `part`, `part_id` | | geplant |
| Hauptteil | `main_part` | Teil mit der meisten Biomasse (F198) | geplant |
| Wachstum | `growth` | | geplant |
| Front | `front` | Felder, an denen der Pilz wächst | geplant |
| Wandern | `migration` | hinten abbauen, vorne aufbauen (F158) | geplant |
| Wiederanschluss | `reconnect` | abgetrennte Teile wachsen zurück | geplant |
| Abbau | `retract` | Feld wird zurückgebaut (Recycling) | geplant |
| Absterben | `die` | Feld stirbt, Biomasse geht verloren (F201) | geplant |

## Partikel und Spur

| Begriff | Name im Code | Bedeutung | Stand |
|---|---|---|---|
| Partikel | `particle` | | geplant |
| Spur | `trail` | Spurkarte | geplant |
| Tastabstand | `sensor_distance` | | geplant |
| Saum | `fringe` | erlaubter Rand von 1 Feld um den Pilz | geplant |
| Spur verteilen | `diffuse` | | geplant |
| Spur verblassen | `decay` | | geplant |
| aktive Fläche | `active_area` | Rechteck um den Pilz plus Rand | geplant |

## Nahrungsquellen

| Begriff | Name im Code | Bedeutung | Stand |
|---|---|---|---|
| Nahrungsvorkommen | `food_source` | | geplant |
| Geruch | `scent` | | geplant |
| Bakterium | `bacterium` | bewegliche Nahrung | geplant |
| Fundstück | `pickup` | | geplant |
| Happen | `snack` | Fundstück mit Nahrung | geplant |

## Werkzeuge

| Begriff | Name im Code | Bedeutung | Stand |
|---|---|---|---|
| Lockwolke | `lure_cloud` | | geplant |
| Abschreckwolke | `repel_cloud` | | geplant |
| Reichweite | `range` | | geplant |
| Dauer | `duration` | | geplant |
| Anker | `anchor` | | geplant |
| Ankerverbindung | `anchor_link` | geschützter Weg vom Hauptteil zum Anker | geplant |
| Expansionsdrang | `expansion_drive` | Stufen `LOW` / `MEDIUM` / `HIGH` | geplant |
| Übergangszeit | `transition_ticks` | | geplant |

## Rätsel

| Begriff | Name im Code | Bedeutung | Stand |
|---|---|---|---|
| Tür | `door` | | geplant |
| Anschlusspunkt A / B | `terminal_a` / `terminal_b` | | geplant |
| Stromkreis | `circuit` | A und B durch Pilz verbunden | geplant |
| Schalter | `switch` | | geplant |
| Steg | `bridge` | schmaler Gang | geplant |

## Levelende

| Begriff | Name im Code | Bedeutung | Stand |
|---|---|---|---|
| Hunger (natürlicher) | `hunger` | | geplant |
| Fruchtung vorbereiten | `prepare_fruiting` | | geplant |
| Fruchten | `fruit` | | geplant |
| Sporenbildung | `sporulation` | feste Dauer (F203) | geplant |
| Mindestbiomasse im Licht | `fruit_min_biomass` | | geplant |
| Sporen | `spores` | | geplant |
| Sterne | `stars` | | geplant |
| Phase | `phase` | normal, Hunger, vorbereitet, Sporenbildung, gewonnen, verloren | geplant |

## Ablauf und Tests

| Begriff | Name im Code | Bedeutung | Stand |
|---|---|---|---|
| Simulation | `Simulation`, `simulation.gd` | | geplant |
| Tick | `tick` | | geplant |
| Zufallsgenerator | `Rng`, `rng.gd` | | geplant |
| Seed | `seed` | | geplant |
| Prüfsumme | `checksum` | | geplant |
| Befehl | `command` | | geplant |
| Befehlsliste | `command list`, `replay.gd` | | geplant |
| Level-Lader | `LevelLoader`, `level_loader.gd` | | geplant |
| Zustandsbild | `snapshot`, `snapshot.gd` | Prüfbild als PNG | geplant |
| Leistungsmessung | `bench.gd` | | geplant |
| Testfall | `test_case.gd` | Grundlage jeder Testdatei: `check`, `check_eq` | im Code |
| Testlauf | `run_tests.gd` | startet alle Dateien `test_*.gd` | im Code |
| Fehler (im Test) | `failures` | Meldungen eines fehlgeschlagenen Tests | im Code |
