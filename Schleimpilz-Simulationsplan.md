# Schleimpilz – Simulationsplan (F184)

Stand: 2026-12-11 (26. Fassung) · **freigegeben (F206)** · Umsetzung: S1–S13 fertig (Windows-Prüfsumme offen)

Dieser Plan beschreibt, wie die Simulation in Godot gebaut wird (Schritt 4 der Reihenfolge R5). Grundlage sind `Schleimpilz-Konzept_v2_Entscheidungen.md` (kurz: **Konzept v2**) und, wo Konzept v2 nichts festlegt, `Schleimpilz-Spiel_Konzept.md` (kurz: **Version 9**).

**Kennzeichnung:** **[V]** = Vorschlag von Claude, nicht ausdrücklich freigegeben. **[v9]** = aus Version 9 übernommen und umgerechnet.

---

## Entscheidungen zu diesem Plan

| Nr. | Entscheidung |
|---|---|
| F185 | Gliederung des Plans wie unten (12 Abschnitte) |
| F186 | Das **Amöben-Stadium** kommt später. Die Simulation startet mit einem Plasmodium an Startpunkt und mit Startbiomasse aus der Level-Datei. |
| F187 | **Tickrate** ist ein Einstellwert, Startwert **10 Ticks pro Sekunde**. Die Grafik läuft davon getrennt. |
| F188 | Die Simulation rechnet **nur mit Ganzzahlen**, auch bei den Partikeln. |
| F189 | Die Partikel **springen von Hexfeld zu Hexfeld** (6 Richtungen). Später wird geprüft, ob ein Umbau auf feine Positionen nötig ist. Die Bewegung ist dafür in einem eigenen Baustein gekapselt. |
| F190 | Die Leistung wird **vorerst nur am PC** gemessen. Das Handy kommt erst mit dem Android-Export (Schritt 6). |
| F191 | **Level-Format:** Textdatei im groben Prototyp-Raster; beim Laden wird auf das feine Raster umgerechnet. Der Generator schreibt später dasselbe Format, generierte Level lassen sich von Hand nachbearbeiten. |
| F192 | **Test-Spieler:** In diesem Plan nur die Grundlage (Befehlslisten, Abspielen ohne Grafik, Auswertung). Der selbstständige Test-Spieler wird später geplant. |
| F193 | **Startwerte:** Werte aus Version 9 werden übernommen und umgerechnet, Lücken bekommen einen gekennzeichneten Vorschlag; alles gesammelt in einer Tabelle (Abschnitt 5.4). |
| F194 | Der Plan liegt direkt im Repo (Hauptordner, Arbeitszweig `ccr-ef08d994-y230yg`). |
| F195 | **Rechengenauigkeit:** Mengen in **Zehntausendsteln** (1 B = 10 000), weiterhin nur Ganzzahlen (F188). |
| F196 | **Rasterfeinheit: 4 feine Felder pro Prototyp-Feld** (2 je Richtung, ≈ 10 000 Felder). **Ersetzt F182** (10 Felder). Grund: Leistung, und der Faktor geht je Richtung glatt auf. |
| F197 | **Zeitumrechnung:** Alle Tick-Angaben aus Version 9 und Konzept v2 gelten als Prototyp-Ticks (≈ 5 je Sekunde): Mengen je Tick werden halbiert, Dauern verdoppelt. |
| F198 | **Hauptteil** (F138) ist der zusammenhängende Teil mit der **meisten Biomasse**. |
| F199 | **Abschreckwolke:** schwächt die Spur **und** merkt Pilzfelder in ihr zum Abbau vor, auch Adern mit Durchfluss. Ausgenommen: Anker mit ihrer Verbindung (F120a) und Felder, deren Abbau das Netz zerteilen würde. |
| F200 | **Sporenbildung:** Fällt die Biomasse im Licht unter die Mindestmenge, **pausiert** der Fortschritt, bis sie wieder erreicht ist. |
| F201 | **Feld ohne Energie:** wird geordnet abgebaut (Recycling). Würde der Abbau das Netz zerteilen, **stirbt** das Feld, und seine Biomasse geht verloren (wie Version 9). |
| F202 | **Verdauung ohne Verlust:** 1 N → 1 E. Einziger Verlust in der Kette bleibt das Recycling (F146). |
| F203 | **Sporenbildung mit fester Dauer:** Nach „Fruchten“ läuft eine feste Zeit ab (Startwert 10 s = 100 Ticks, Balance-Wert). Die Sporenzahl richtet sich nach der Biomasse im Licht **am Ende**. Der Spieler kann währenddessen noch Biomasse nachschieben. **Ersetzt F148** (Dauer abhängig von der Biomasse). |
| F204 | Die feste Zeit der Sporenbildung (F203) **pausiert**, solange die Biomasse im Licht unter der Mindestmenge liegt (bestätigt F200). |
| F205 | **Code-Sprache:** Bezeichner (Variablen, Funktionen, Dateien) englisch, Kommentare und Ausgaben deutsch. |
| F206 | Der Plan ist **freigegeben**. Die Umsetzung (S1) beginnt erst nach einer eigenen Freigabe. |
| F207 | **Glossar:** eigene Datei `godot/GLOSSAR.md` ordnet deutsche Begriffe den englischen Namen im Code zu; wird bei jedem Umsetzungsschritt gepflegt. Kommentare nennen beim ersten Auftreten beide Namen, z. B. „Biomasse (`biomass`)“. |
| F210 | Nach der Vorab-Messung (8.2a): **F190 bleibt** (Messung vorerst nur am PC). Von Anfang an eingebaut werden: nur aktive Felder bearbeiten, Simulation in einem **eigenen Thread**, Tickrate als Stellschraube (F187). Über weitere Schritte (u. a. C++, O9) wird bei S7 entschieden. |
| F211 | Umsetzung bis S7 selbstständig; fachliche Lücken werden einzeln gefragt, technische Details mit [V] gekennzeichnet. |
| F212 | **Verdauung nach Bedarf:** Ein Feld verdaut nur so viel, wie es an Energie braucht (fehlende Reserve + Energie zum Verdicken), höchstens die Verdauungsrate. Der Rest bleibt Nahrung und fließt weiter. Ergänzt F109. |
| F213 | **Pilz ohne Geruch bleibt blind:** Nahrung außerhalb der Geruchsreichweite findet er nicht von selbst. Der Spieler führt ihn mit der Lockwolke. Die Partikel erkunden nicht über den Saum hinaus (6.2). |
| F214 | **Schleimspur (v9) übernommen:** Wo sich der Pilz zurückgezogen hat, wächst er nur gelockt wieder hin. Die Spur verblasst nach 50 Prototyp-Ticks (≈ 10 s, Balance-Wert). |
| F215 | Nach S7: **erst mit S8 weitermachen**; die Messung am PC des Nutzers folgt später, danach Entscheidung über weitere Leistungsmaßnahmen (8.3, O9). |
| F216 | **Anker hält nur sein Feld.** Der Pilz zieht sich von dort nie zurück (kein Abbau, Wandern, Abschrecken, Hunger). Eine Verbindung wird **nicht** gehalten. Reißt das Netz, ist der Teil mit dem Anker der **Hauptteil**, auch wenn er kleiner ist; so legt der Spieler den Hauptteil fest. Im Extrem zieht sich der Pilz ganz auf das Ankerfeld zurück oder bedeckt die ganze Karte. **Ersetzt F120b** und ergänzt F198. |
| F217 | Nach S8: **selbstständig weiter bis S13** wie bei F211 (Spielfragen einzeln, kurze Meldung nach jedem Schritt, Halt nach S13). |
| F218 | **Mehrere Anker in verschiedenen Teilen:** Hauptteil ist der Teil mit den **meisten Ankern**, bei Gleichstand der mit der meisten Biomasse. |
| F219 | **Zwei Türarten:** Eine **Stromkreis-Tür** hat Anschlusspunkte A und B und reagiert nur auf den Pilz (F172). Eine **Schalter-Tür** hat keine A/B-Punkte, nur Schalter öffnen oder schließen sie, dauerhaft (F124). |
| F220 | **Schalter wirken einmalig:** Im Level steht je Schalter „öffnen“ oder „schließen“. Er löst beim ersten Berühren und Verlassen aus und ist danach verbraucht. |
| F221 | **Licht neutral** (bei Hunger und nach „Fruchtung vorbereiten“, F155): Das Meiden **und** der Energie-Aufschlag im Hellen fallen weg. |
| F222 | **Natürlicher Hunger:** Der Zähler läuft, solange der Pilz **keine Nahrung von außen aufnimmt** (Vorkommen, Happen, Bakterium). Jede Aufnahme setzt ihn zurück und beendet den Hunger (B3). Ersetzt „ohne Verdauung“ in Abschnitt 5. |
| F223 | **„Fruchten“ aktiv** nur, wenn der Pilz hungert oder vorbereitet ist **und** genug Biomasse im Licht liegt. |
| F224 | **Biomasse im Licht** (Freigabe „Fruchten“, Halten, Sporenzahl) zählt **nur im Hauptteil**. |
| F225 | **Bakterium bewegt sich zufällig**, nur auf freie Felder (nie auf Pilz oder Wand), alle 10 Ticks 1 Feld. Fliehen vor dem Pilz ist eine mögliche spätere Steigerung. |
| F226 | **Eingekreist** ist ein Bakterium, wenn es **nirgends mehr hinziehen kann**: Jedes Nachbarfeld ist Pilz oder Wand (auch geschlossene Tür). Dann wird es gefressen (F151). |
| F227 | **Bakterien riechen schwach:** wie ein Vorkommen aus 1 grobem Feld (2 feine Felder weit); der Geruch zieht mit. |
| F228 | **Ungenutztes Aderfeld, dessen Abbau das Netz zerteilen würde:** gilt nicht als „im Abbau“, bleibt versorgt und hält die Verbindung als dünne Ader (statt zu verhungern und zu sterben, F201). Ersetzt U13 für diese Felder. Umgesetzt mit netzweiter Brückenprüfung (U45). |

---

## 1. Ziel und Abgrenzung

**Ziel:** Eine Simulation, die alle Regeln von Konzept v2 für das **Plasmodium-Stadium** und das **Levelende** abbildet, ohne Grafik läuft und bei gleichem Seed und gleichen Eingaben immer exakt dasselbe Ergebnis liefert.

**Enthalten:**

- Gelände (Wände, Helligkeit, Feuchte), Nahrungsvorkommen, Bakterien als bewegliche Nahrung
- Ressourcenkette N → E → B → N mit den sechs Raten und dem Modifikator-System
- Partikel und Spur als Wachstumslogik (Jones-Einfluss)
- Werkzeuge: Lockwolke, Abschreckwolke, Anker, Expansionsdrang, Happen (als Fundstück)
- Zusammenhalt des Netzes, Hauptteil, Niederlage
- Türen mit Stromkreis, Schalter
- Fruchtung vorbereiten, natürlicher Hunger, Fruchten, Sporen, Sterne
- Nebel nur als Zustand „gesehen ja/nein“ je Feld; die Darstellung kommt in Schritt 5
- Befehlsschnittstelle, Abspielen von Befehlslisten, Auswertung, Leistungsmessung
- Test-Level von Hand (F174)

**Nicht enthalten:**

- Amöben-Stadium (F186)
- Darstellung, Bedienung, Partikel-Optik (Schritt 5)
- Mutationen im Einzelnen (F181), Kampagne, Speicherstand
- Level-Generator (baut später auf dem Level-Format auf)
- selbstständiger Test-Spieler (F192)
- Messung auf dem Handy (F190)

**Was das für dich bedeutet:** Am Ende von Schritt 4 gibt es noch nichts zu sehen, das „Spiel“ heißen könnte. Prüfen lässt sich die Simulation über Textausgaben, Kennzahlen und Zustandsbilder (PNG, Abschnitt 10.4).

---

## 2. Dateien und Klassen

Alles liegt in `godot/`. Die Simulation besteht aus **reinen Skripten ohne Szenen und ohne Nodes** (`RefCounted`). Dadurch läuft sie in Godot ohne Fenster (`--headless`) und lässt sich später von der Darstellung nur auslesen.

### 2.1 Simulation (`scripts/sim/`)

| Datei | Inhalt |
|---|---|
| `hex_grid.gd` | Hexraster: Größe, Feldnummern, Nachbartabelle, Abstände, Umrechnung grob ↔ fein |
| `sim_state.gd` | alle Zustandsdaten (Abschnitt 3), Prüfsumme |
| `modifiers.gd` | Modifikator-System: Raten, Boni, Untergrenze, Aufschlüsselung für Tooltips |
| `sim_config.gd` | alle Basiswerte an einer Stelle (Abschnitt 5.4), umgerechnet in Ganzzahlen |
| `rng.gd` | eigener Zufallsgenerator mit Ganzzahlen und festem Seed |
| `level_loader.gd` | liest das Level-Format (Abschnitt 9) und baut den Startzustand |
| `simulation.gd` | Hauptklasse: `tick()`, Befehle annehmen, Ereignisse melden |
| `step_food.gd` | Nahrungsvorkommen, Geruch, Bakterien |
| `step_resources.gd` | Verdauung, Transport, Umwandlung, Verbrauch, Recycling |
| `step_particles.gd` | Partikel und Spur (gekapselt wegen F189) |
| `step_growth.gd` | Wachstum, Wandern, Wiederanschluss |
| `step_tools.gd` | Lock- und Abschreckwolke, Anker, Expansionsdrang, Fundstücke |
| `step_puzzle.gd` | Türen, Stromkreis, Schalter |
| `step_checks.gd` | Zusammenhang, Hauptteil, Hunger, Fruchtung, Sieg und Niederlage, Nebel |

### 2.2 Tests und Werkzeuge (`tests/`, neu)

| Datei | Inhalt |
|---|---|
| `run_tests.gd` | startet alle Tests, gibt „bestanden/fehlgeschlagen“ aus |
| `test_*.gd` | einzelne Tests (Raster, Modifikatoren, Ressourcen, Determinismus …) |
| `bench.gd` | Leistungsmessung (Abschnitt 8) |
| `replay.gd` | spielt eine Befehlsliste ab und schreibt die Auswertung (Abschnitt 10) |
| `snapshot.gd` | schreibt ein Zustandsbild als PNG |
| `snapshot_image.gd` | zeichnet das Zustandsbild (von `snapshot.gd` und später von Tests genutzt) |

**Aufruf (Beispiel Windows):** `Godot_v4.7-stable_win64_console.exe --headless --path godot -s res://tests/run_tests.gd`. Die genaue Anleitung kommt mit dem Code, Schritt für Schritt.

**Code-Sprache (F205):** Bezeichner englisch, Kommentare und Ausgaben deutsch. Die Zuordnung steht in `godot/GLOSSAR.md` (F207).

**Hinweis:** Godot ließ sich in dieser Claude-Umgebung jetzt herunterladen (Version 4.7 geprüft, Stand heute). Claude kann die Tests dann selbst ohne Fenster laufen lassen. Ob Godot hier tatsächlich läuft, ist **noch nicht geprüft**.

---

## 3. Datenstrukturen

### 3.1 Raster

- **Hexraster „odd-r“** wie im Prototyp: ungerade Zeilen sind um ein halbes Feld versetzt.
- **Feines Raster:** 4 Felder pro Prototyp-Feld (F196). Je Richtung Faktor 2. Aus 61 × 41 groben Feldern werden **122 × 82 = 10 004 feine Felder**.
- Der Faktor steht als Wert in `sim_config.gd` **[V]**, damit er sich ohne Umbau ändern lässt.
- Jedes Feld hat eine **Nummer** `i = Zeile × Breite + Spalte`. Alle Felddaten liegen in Arrays mit dieser Nummer.
- **Nachbartabelle:** einmal beim Laden berechnet, 6 Einträge je Feld (−1 = Rand). So muss im Tick nie gerechnet werden, wer Nachbar ist.
- **Umrechnung grob → fein:** Für jedes feine Feld wird sein Mittelpunkt bestimmt und das grobe Feld gesucht, in dem er liegt. Das feine Feld übernimmt dessen Gelände.
- **Längen** aus dem Konzept (Reichweiten, Radien) werden verdoppelt; **Flächen und Mengen je Prototyp-Feld** werden auf 4 feine Felder verteilt (Abschnitt 5.4).

### 3.2 Mengen als Ganzzahlen (F188)

- Alle Mengen (N, E, B, Spur) sind Ganzzahlen in **Zehntausendsteln**: 1 B = 10 000 (F195).
- Prozent-Boni sind ganze Prozent.
- Gerundet wird immer **abwärts** (einheitlich, damit es überall gleich ist).
- Grund für Zehntausendstel: Der Grundverbrauch ist sehr klein (umgerechnet 0,0015 E je B und Tick). Bei Tausendsteln wäre der Rundungsfehler bis zu einem Drittel gewesen; jetzt sind es 15 Einheiten je B ohne Fehler.

### 3.3 Felddaten (feste Werte aus dem Level)

| Array | Inhalt |
|---|---|
| `terrain` | Bitfeld: begehbar/Wand, Tür (mit Nummer), Helligkeit (hell/normal/dunkel), Feuchte (trocken/normal/nass) |
| `terrain_class` | eine von 9 Kombinationen Helligkeit × Feuchte, für den schnellen Zugriff auf die Modifikatoren |

### 3.4 Felddaten (veränderlich)

| Array | Inhalt |
|---|---|
| `N` | Nahrung. Auf Feldern ohne Pilz ist das die liegende Nahrung eines Vorkommens, auf Pilzfeldern die Nahrung im Pilz **[V]** |
| `E` | Energie (nur Pilzfelder; bleibt im Feld, F110) |
| `B` | Biomasse; 0 = kein Pilz, sonst mindestens 1 B |
| `flow` | geglätteter Durchfluss an Nahrung (für Adern und Abbau) |
| `idle` | Ticks ohne Durchfluss |
| `flags` | Bitfeld: Anker, Ankerverbindung, gesehen, Schalter berührt, Abbau vorgemerkt |
| `part_id` | Nummer des zusammenhängenden Teils (Hauptteil oder abgetrennt) |
| `trail` | Spurkarte der Partikel (Abschnitt 6) |

Arrays sind `PackedInt32Array` bzw. `PackedByteArray`; das ist in GDScript die schnellste Form.

### 3.5 Weitere Zustände

| Objekt | Inhalt |
|---|---|
| Partikel | Feldnummer und Richtung (0–5) je Partikel, zwei Arrays |
| Nahrungsvorkommen | Felder, Größe in groben Feldern (bestimmt den Geruchsradius), vorberechnete Geruchsfläche |
| Bakterien | Feld, Nahrungsmenge, eigener Zufallsstrom |
| Wolken | Art (Lock/Abschreck), Mittelpunkt, Restdauer, vorberechnete Reichweitenfläche |
| Anker | Feld, Verbindungsweg zum Hauptteil |
| Türen | Felder, Anschlusspunkte A und B, offen/zu |
| Schalter | Feld, Ziel-Tür, Wirkung, Zustand |
| Fundstücke | Feld, Art (z. B. Happen), Wert |
| Spielzustand | Tick, Phase (normal / Hunger / vorbereitet / Sporenbildung / gewonnen / verloren), Expansionsdrang mit Übergang, Hunger-Zähler, Sporen-Fortschritt |
| Aktive Fläche | Rechteck um Pilz plus Rand; nur hier laufen Spur und Partikel (Leistung) |

### 3.6 Prüfsumme

Nach jedem Tick lässt sich eine Prüfsumme über alle Arrays bilden. Zwei Läufe mit gleichem Seed und gleichen Befehlen müssen dieselbe Prüfsumme haben (Abschnitt 7).

---

## 4. Tick-Ablauf

Ein Tick läuft immer in derselben Reihenfolge. Die Schritte 1–10 entsprechen Abschnitt 14.3 des Konzepts; Schritt 0 und die Nahrungsbewegung sind ergänzt **[V]**.

**Grundregel [V]:** Schritte, in denen Felder sich gegenseitig beeinflussen (Transport, Spur), rechnen erst alle Änderungen in ein Hilfs-Array und wenden sie danach gemeinsam an. Dann hängt das Ergebnis nicht davon ab, in welcher Reihenfolge die Felder bearbeitet werden.

| Schritt | Name | Was passiert |
|---|---|---|
| 0 | **Befehle** [V] | Befehle für diesen Tick übernehmen: Wolke setzen/löschen, Anker setzen/löschen, Expansionsdrang, Fruchtung vorbereiten, Fruchten. Ungültige Befehle werden mit Grund abgelehnt. |
| 0b | **Nahrung** [V] | Bakterien bewegen sich (eigener Zufallsstrom). Ein Bakterium, das ringsum von Pilz umgeben ist, wird gefressen: seine Nahrung geht in sein Feld, das Feld wird Pilz (F151). Leere Vorkommen verlieren ihren Geruch. |
| 1 | **Verdauung** | Jedes Pilzfeld mit N wandelt bis zur Verdauungsrate N in E um, 1 N → 1 E (F202). Unabhängig von der Dicke (F111). **Nur so viel, wie das Feld an Energie braucht** (fehlende Reserve + fehlende Dicke); der Rest bleibt Nahrung und fließt weiter (F212). |
| 2 | **Transport** | Nur Nahrung fließt (F110). Jedes Feld hat einen **Bedarf** (Wachstumsfront, Energie unter Reserve, Dicke unter Zieldicke; F136). Über jede Kante zwischen zwei Pilzfeldern fließt N vom Feld mit mehr Überschuss zum Feld mit mehr Bedarf, höchstens `Transportrate × Biomasse des dünneren Feldes` **[v9]**. Der Durchfluss je Feld wird gemessen und geglättet. |
| 3 | **Umwandlung** | Felder unter ihrer **Zieldicke** (1 B + Durchfluss, **[v9]**) und Felder an der Front, die ein neues Feld anlegen wollen, wandeln E in B um, bis zur Umwandlungsrate, 1 E → 1 B **[v9]**. |
| 4 | **Verbrauch** | Grundverbrauch je B (F180a), Aufschlag im Hellen (F114a), Biomasseverlust im Trockenen (F156). Hat ein Feld keine Energie mehr, wird es zum Abbau vorgemerkt; würde der Abbau das Netz zerteilen, stirbt es mit Verlust der Biomasse (F201). |
| 5 | **Recycling** | Vorgemerkte Felder bauen bis zur Recyclingrate B ab und gewinnen daraus N mit Verlust (F146, F150). Vorgemerkt werden: Felder ohne Durchfluss seit einer Wartezeit **[v9]**, hungernde Felder, das Ende beim Wandern (F158), Felder in einer Abschreckwolke, auch mit Durchfluss (F199). **Nie** abgebaut werden: Anker und ihre Verbindung (F120), Felder, deren Abbau das Netz zerteilen würde **[v9]**. Fällt ein Feld auf 0 B, geht seine restliche Nahrung an ein Nachbar-Pilzfeld **[V]**. |
| 6 | **Partikel und Spur** | Einflüsse auf die Spur (Nahrungsgeruch, dunkel, Lockwolke stärken; hell, Abschreckwolke schwächen; F179), dann Partikel bewegen und Spur legen, dann Spur verteilen und verblassen lassen (Abschnitt 6). |
| 7 | **Wachstum** | Kandidaten sind begehbare Felder neben dem Pilz. Ausgeschlossen: Wände, geschlossene Türen, trockene Felder ohne Lockwolke (F156). Es wachsen die Kandidaten mit der stärksten Spur, höchstens so viele, wie die Ausbreitungsrate erlaubt (F158). Ein neues Feld bekommt 1 B von einem Nachbar-Pilzfeld, das genug B hat **[V]**. Fehlt B, steht die Front still. Abgetrennte Teile wachsen zurück zum Hauptteil (F138). |
| 8 | **Werkzeuge** | Wolken altern und verfallen (F119b). Verbindungswege der Anker werden erneuert, wenn sich das Netz verändert hat (F120b). Der Expansionsdrang läuft durch seine Übergangszeit (F130b). Fundstücke, die der Pilz berührt, wirken (F169). |
| 9 | **Türen und Schalter** | Schalter lösen aus, wenn der Pilz ihr Feld berührt und wieder verlassen hat (F124c). Eine Tür ist offen, solange der Pilz A und B verbindet (F172). Schließt sie, wird sie zur Wand, und die Biomasse in der Tür geht an die Nachbarfelder (B4, F173). |
| 10 | **Prüfungen** | Zusammenhängende Teile bestimmen, wenn sich das Netz verändert hat; der mit der meisten Biomasse ist der Hauptteil (F138, F198). Stirbt er, ist das Level verloren (F134). Hunger-Zähler (B2, B3), Freigabe von „Fruchten“ (F164), Fortschritt der Sporenbildung (F112, F200, F203), Nebel „gesehen“, Prüfsumme. |

**Regeln für Abbau und Zusammenhalt [V]:** Ob ein Abbau das Netz zerteilt, wird **örtlich** geprüft. Bilden die Pilz-Nachbarn eines Feldes rundherum einen einzigen zusammenhängenden Bogen, zerteilt sein Abbau nichts. Das ist schnell und sicher; es verbietet manchmal einen Abbau, der eigentlich erlaubt wäre.

---

## 5. Modifikator-System

### 5.1 Aufbau

Ein gemeinsamer Baustein für **alle Raten und Werkzeugwerte** (Konzept v2, Abschnitt 4):

- Jede Rate hat einen **Basiswert** und eine Liste von **Boni**. Jeder Bonus hat eine **Quelle** (z. B. „dunkel“, „Mutation X“, „Expansionsdrang hoch“) und einen Prozentwert.
- **Ergebnis = Basis + Basis × Summe der Boni ÷ 100** (F159), abwärts gerundet.
- **Untergrenze:** mindestens 10 % der Basis (F163).
- **Aufschlüsselung:** Jede Rate kann ihre Zusammensetzung als Liste ausgeben, z. B. „Basis 10, dunkel +50 %, Bonus +20 % = 17“. Die Oberfläche nutzt das später für die Tooltips.

### 5.2 Ebenen der Boni

| Ebene | Beispiele | Gilt für |
|---|---|---|
| global | Mutationen, Expansionsdrang | den ganzen Pilz |
| Gelände | hell, dunkel, trocken, nass | einzelne Felder (9 Kombinationen) |
| befristet | Fundstücke | den ganzen Pilz, solange sie wirken |

### 5.3 Rechenweg für Leistung [V]

Ändert sich ein Bonus, werden für jede Rate die **9 Geländekombinationen** einmal vorausberechnet und in einer kleinen Tabelle gespeichert. Im Tick liest jedes Feld seinen Wert nur aus der Tabelle (`rate[terrain_class[i]]`). Der Aufwand je Feld ist dadurch ein einziger Zugriff.

### 5.4 Startwerte

**Umrechnung:**

- **Zeit:** Der Prototyp lief bei Tempo 5 mit etwa 5 Ticks pro Sekunde (abgeleitet aus Version 9, Teil D3). Neu sind es 10 Ticks pro Sekunde. Damit sich das Spiel gleich schnell anfühlt, werden **alle Mengen je Tick halbiert** und **alle Dauern in Ticks verdoppelt**. Das gilt auch für Tick-Angaben in Konzept v2, z. B. die 20 Ticks Übergangszeit (F197).
- **Fläche:** Ein Prototyp-Feld wird zu 4 feinen Feldern. Werte **je Feld** (Mindestdicke, Raten je Feld, Verbrauch je B) bleiben **je feinem Feld** gleich. **Gesamtmengen** (Nahrungsvorkommen, Startbiomasse, Mindestbiomasse im Licht) werden **mit 4 multipliziert**. So hat dieselbe Fläche dieselben Verhältnisse wie im Prototyp.
- **Länge:** Reichweiten und Radien × 2.

**Raten (Basiswerte, je feinem Feld und Tick bei 10 Ticks/s):**

| Rate | Startwert | Herkunft |
|---|---|---|
| Verdauung (N → E) | 2,5 N je Feld | [v9] Aufnahme 5 E je B bei 1 B, halbiert; neu unabhängig von der Dicke |
| Umwandlung (E → B) | 0,05 B je Feld | [v9] Adern 0,1 B je Tick, halbiert |
| Ausbreitung | 2 neue Felder je Tick (ganzer Pilz) | [v9] 1 Prototyp-Feld je Tick = 4 feine Felder, halbiert |
| Recycling (B → N) | 0,5 B je Feld, ergibt 0,4 N | [v9] Rückzug 1 B je Tick, halbiert; Verlust 20 % aus F146 |
| Transport | 0,5 N je B des dünneren Feldes und Kante | [v9] 1 E je B, halbiert |
| Grundverbrauch | 0,0015 E je B | [v9] 0,003 E je B, halbiert |

**Weitere Werte:**

| Wert | Startwert | Herkunft |
|---|---|---|
| Mindestdicke | 1 B je Feld | F180a |
| Kosten eines neuen Feldes | 1 B | F158, [v9] |
| Zieldicke einer Ader | 1 B + 1 B je 0,5 N Durchfluss | [v9] `targetPerFlow` 1, umgerechnet |
| Reserve (Bedarf meldet sich darunter) | Energie für 200 Ticks Grundverbrauch | [v9] 100 Ticks, verdoppelt |
| Abbau ohne Durchfluss nach | 30 Ticks | [v9] 15 Ticks, verdoppelt |
| Untergrenze jeder Rate | 10 % der Basis | F163 |
| hell: Energie-Aufschlag | 0,25 E je Feld und Tick | [v9] Gefahrenzone 0,5 E, halbiert |
| dunkel: Bonus Umwandlung | +50 % | [V] |
| trocken: Biomasseverlust | 0,05 B je Feld und Tick | [V] |
| nass: Bonus Transport und Ausbreitung | je +50 % | [V] |
| Ausbreitung ohne Wolke | −50 % | [v9] ohne Lockpunkt halb so schnell |
| Expansionsdrang niedrig | Ausbreitung ohne Wolke −50 %, Grundverbrauch −20 % | [V] |
| Expansionsdrang hoch | Ausbreitung ohne Wolke +50 %, Grundverbrauch +20 % | [V] |
| Übergangszeit Expansionsdrang | 40 Ticks | F130b (20), verdoppelt |
| Lock-/Abschreckwolke: Reichweite | 12 feine Felder | F117, F168b (6) × 2 |
| Lock-/Abschreckwolke: Anzahl | je 1 | F119a, F168b |
| Lock-/Abschreckwolke: Dauer | 300 Ticks (30 s) | [V] |
| Anker: Anzahl | 1 | F120c |
| Natürlicher Hunger nach | 600 Ticks ohne Aufnahme von außen (60 s, F222) | [V] |
| Startbiomasse | 24 B auf 7 Feldern (Startfeld und Ring) | [v9] Basis 6 B × 4; Verteilung [V] |
| Start-Energie | 360 E, auf die Startfelder verteilt | [v9] 90 E × 4 |
| Nahrung klein (1 grobes Feld) | 480 N | [v9] 120 E × 4 |
| Nahrung mittel (2–5 grobe Felder) | 6 000 N | [v9] Testempfehlung `foodMid` 1 500 × 4 |
| Nahrung groß (6 grobe Felder) | 120 000 N | [v9] 30 000 E × 4 |
| Geruchsradius | Zahl der groben Felder des Vorkommens × 2 | [v9] |
| Bakterium | 120 N, bewegt sich alle 10 Ticks um 1 Feld | [V] |
| Happen (Fundstück) | 200 N | [v9] 50 E × 4 |
| Mindestbiomasse im Licht | 2 000 B, je Level einstellbar | [v9] Eigenbedarf der Basis 500 B × 4 |
| Sporen | 1 Spore je 40 B im Licht am Ende der Sporenbildung (F203) | [V] |
| Dauer der Sporenbildung | 100 Ticks (10 s), fest | F203 |
| Mindestzahl Sporen | 50 | [V] |
| Sternschwellen | 1 Stern = Mindestzahl; 2 Sterne = × 1,5; 3 Sterne = × 2 | [V], je Level einstellbar |

Alle Werte sind Balance-Werte (Konzept v2, Abschnitt 13.2) und stehen gesammelt in `sim_config.gd`.

---

## 6. Partikel und Spur

### 6.1 Rolle

Die **Felder sind die Wahrheit** (Konzept v2, Abschnitt 9). Die Partikel bestimmen nur, **wohin** der Pilz bevorzugt wächst: Das Wachstum wählt Nachbarfelder mit starker Spur.

### 6.2 Bewegung (F189: von Feld zu Feld)

Jedes Partikel hat ein Feld und eine Richtung (eine von 6). In jedem Tick:

1. **Tasten:** Die Spur wird an drei Stellen gelesen, schräg links vorn, geradeaus und schräg rechts vorn, jeweils im **Tastabstand** (Startwert 2 Felder **[V]**).
2. **Drehen:** zur stärksten Stelle. Bei Gleichstand geradeaus; sind links und rechts gleich stark, entscheidet der Zufall.
3. **Schritt:** ein Feld in die neue Richtung, wenn das Feld erlaubt ist. Sonst wählt das Partikel zufällig eine neue Richtung.
4. **Spur legen:** Das Partikel erhöht die Spur in seinem Feld.

**Erlaubte Felder [V]:** Pilzfelder und ein **Saum** von 1 Feld rund um den Pilz. Über den Saum tragen die Partikel die Spur an die Front, und das Wachstum folgt ihr. Partikel, die nach einem Abbau außerhalb liegen, werden auf ein zufälliges Pilzfeld versetzt.

**Zahl [V]:** 1 Partikel je 10 Pilzfelder, höchstens 2 000 (Startwert; die Leistungsmessung entscheidet).

### 6.3 Spur

- **Einflüsse** (F179), jeweils ein Basiswert mit Boni:
  - Nahrungsgeruch: Spur kommt hinzu, stärker zur Quelle hin. Er breitet sich nur durch offene Gänge aus; die Fläche wird beim Laden einmal vorberechnet.
  - dunkel: etwas Spur kommt hinzu, weniger als bei Nahrung (F162)
  - Lockwolke: Spur kommt hinzu, innerhalb der Reichweite und nur durch offene Gänge (F118)
  - hell und Abschreckwolke: Spur verblasst dort zusätzlich
- **Verteilen:** Jedes Feld gibt einen Teil seiner Spur an die Nachbarn ab.
- **Verblassen:** Die Spur nimmt jeden Tick um einen festen Anteil ab.
- Spur verteilen und verblassen laufen nur in der **aktiven Fläche** (Rechteck um den Pilz plus Rand).

### 6.4 Feste Regeln neben der Spur

- Ins Trockene wächst der Pilz nur, wenn eine Lockwolke wirkt (F156).
- Anker halten unabhängig von der Spur (F120).

### 6.5 Gekapselt für einen späteren Umbau

Die übrige Simulation sieht nur die **Spurkarte**. Ein späterer Wechsel auf feine Positionen (F189) betrifft deshalb nur `step_particles.gd`.

---

## 7. Determinismus

| Regel | Umsetzung |
|---|---|
| Nur Ganzzahlen (F188) | keine Kommazahlen in der Simulation, auch nicht in Zwischenrechnungen |
| Eigener Zufall [V] | ein einfacher Ganzzahl-Zufallsgenerator in `rng.gd`; keine Godot-Zufallsfunktionen, die mit Kommazahlen arbeiten |
| Getrennte Zufallsströme [V] | je einer für Partikel, Bakterien und Gleichstände beim Wachstum. So ändert eine Änderung bei den Bakterien nicht die Partikelbahnen. |
| Feste Reihenfolge | Felder immer nach Nummer, Partikel immer nach Nummer, Hilfs-Arrays bei gegenseitiger Beeinflussung (Abschnitt 4) |
| Keine Uhrzeit | Die Simulation kennt nur Ticks, nie die echte Zeit. |
| Befehle mit Tick | Jede Eingabe wird mit ihrem Tick gespeichert. Level + Seed + Befehlsliste ergeben immer denselben Ablauf. |

**Tests:**

1. Zweimal derselbe Lauf → gleiche Prüfsumme nach jedem Tick.
2. Derselbe Lauf auf **deinem Windows-PC und in der Claude-Umgebung (Linux)** → gleiche Prüfsumme am Ende. Das prüft F188 direkt.

---

## 8. Leistungsmessung

### 8.1 Ziel

| Punkt | Wert |
|---|---|
| Messort | PC (F190) |
| Testfall | Level der Prototyp-Größe (≈ 10 000 Felder), Pilz auf etwa 30 % der Fläche, 2 000 Partikel, 1 Lockwolke |
| Ziel am PC [V] | **höchstens 5 ms je Tick** |
| Begründung [V] | Bei 10 Ticks pro Sekunde darf die Simulation auf dem Handy etwa 30 % der Rechenzeit nehmen, also rund 30 ms je Tick. Ein Handy ist grob 4- bis 6-mal langsamer als ein PC (**Schätzung, nicht geprüft**). Daraus folgen etwa 5 ms am PC. |

### 8.2 Messung

- Zeit **je Schritt** des Ticks (Abschnitt 4), damit sichtbar wird, wo die Zeit hängt
- Mittelwert und Höchstwert über 1 000 Ticks
- Ausgabe als Tabelle in der Konsole und als Datei
- Eine erste **Vorab-Messung** gleich zu Beginn: eine reine Schleife über 10 000 Felder. Sie zeigt früh, wie schnell GDScript auf deinem PC ist.

### 8.2a Ergebnis der Vorab-Messung (S2, 2026-12-11)

Gemessen in der Claude-Umgebung (Linux, Intel Xeon 2,3 GHz), Level T8 mit 10 004 Feldern, Godot 4.7:

| Messung | Zeit |
|---|---|
| ein Durchlauf über **alle** Felder, je Feld 6 Nachbarn lesen | **≈ 3,0 ms** |
| derselbe Durchlauf über 25 % der Felder | ≈ 0,75 ms |
| Laden und Aufbauen des Levels (einmalig) | ≈ 51 ms |

**Bewertung:** Im Ziel von 5 ms je Tick passen nur **knapp 2 Durchläufe über alle Felder**. Der Tick braucht aber mehrere solche Durchläufe (Transport, Spur verteilen, Verdauung …). Gegenmaßnahme 1 aus 8.3 (nur aktive Felder bearbeiten) ist damit **von Anfang an Pflicht**, nicht erst nach S7. Wie schnell dein PC im Vergleich ist, zeigt dieselbe Messung bei dir (**noch offen**).

### 8.2c Ergebnis der Messung S7 (2026-12-11)

Gemessen in der Claude-Umgebung (Linux, Intel Xeon 2,3 GHz, Godot 4.7, ohne Fenster), Level T8 (10 004 Felder), Pilz zu Beginn auf 30 % der begehbaren Fläche, 2 000 Partikel. Die Lockwolke fehlt noch (S8). Aufruf: `-s res://tests/bench.gd`.

| Schritt | Dauerlauf (Mittel ≈ 480 Pilzfelder) | volle Abdeckung (≈ 1 860 Pilzfelder) |
|---|---:|---:|
| 0 Befehle, Nahrung | 0,04 ms | 0,07 ms |
| 1 Verdauung | 0,19 ms | 0,89 ms |
| 2 Transport | 1,49 ms | 6,67 ms |
| 3 Umwandlung | 0,22 ms | 1,06 ms |
| 4 Verbrauch | 0,19 ms | 0,76 ms |
| 5 Recycling | 0,27 ms | 0,87 ms |
| 6 Partikel und Spur | 3,53 ms | 5,68 ms |
| 7 Wachstum (inkl. Listen) | 0,67 ms | 1,36 ms |
| **Tick gesamt, Mittel** | **6,6 ms** | **17,4 ms** |
| Tick gesamt, Höchstwert | 12,7 ms | 30,8 ms |

**Ziel 5 ms je Tick: nicht erreicht**, bei voller Abdeckung um den Faktor 3,5. Die Zeit wächst etwa mit der Zahl der Pilzfelder (≈ 9 µs je Pilzfeld und Tick) plus ≈ 1 µs je Partikel. Ohne Lenkung schrumpft der Pilz im Dauerlauf auf ≈ 480 Felder (Abbau ungenutzter Felder).

Bereits umgesetzt (Gegenmaßnahme 1 und Kleinarbeit): nur Pilzfelder und ihre Umgebung bearbeiten; Raten je Tick einmal laden; Bedarf aller Felder in einem Durchlauf; aktive Fläche der Spur als Ringe um den Pilz statt Rechteck (U18); Wachstum prüft höchstens 8 Kandidaten je Tick (U19). Damit sank der Dauerlauf von 17,8 ms auf 6,6 ms.

Wie schnell dein PC im Vergleich ist, ist **noch offen** (gleiche Messung bei dir).

### 8.2b Grundbauweise für die Leistung (F210)

- **Aktive Felder:** Jeder Schritt arbeitet mit Listen der Pilzfelder und der Front, nie mit der ganzen Karte. Spur und Partikel nur in der aktiven Fläche.
- **Eigener Thread:** Die Simulation läuft später neben der Grafik in einem eigenen Thread. Sie greift dafür nie auf Szenen oder Nodes zu (ist schon so geplant, Abschnitt 2). Die Grafik liest nur fertige Zwischenstände. Gleiche Abläufe (F188) bleiben erhalten, weil die Simulation selbst nur in **einem** Thread rechnet.
- **Tickrate als Stellschraube:** Alle Mengen je Tick hängen an einem Wert, sodass 5 statt 10 Ticks pro Sekunde ohne Umbau möglich sind.

### 8.3 Wenn das Ziel nicht erreicht wird

Gegenmaßnahmen in dieser Reihenfolge:

1. nur aktive Felder bearbeiten (Pilz, Front, aktive Fläche) statt der ganzen Karte
2. teure Schritte seltener rechnen, z. B. Spur verteilen nur jeden 2. Tick
3. weniger Partikel
4. Tickrate senken (Einstellwert, F187)
5. die rechenintensivsten Teile in C++ auslagern (GDExtension). Das macht den Aufbau deutlich aufwendiger und wäre eine **eigene Entscheidung** (siehe O9).

---

## 9. Test-Level (F174, F191)

### 9.1 Format

Eine Textdatei je Level in `godot/levels/`, im **groben Prototyp-Raster**. Sie hat mehrere **Ebenen** mit je einem Zeichen pro grobem Feld. Dadurch lässt sie sich gut lesen, von Hand ändern und vom Generator schreiben.

```
# Schleimpilz-Level
name = Test 1 – Freifläche
seed = 1
size = 61 x 41
start = 10, 20
start_b = 24
fruit_min_b = 2000
min_spores = 50   # freiwillig, Standard 50

[walls]          # . Boden   # Wand   D Tür
#############...
#...........#...

[light]          # . normal  h hell   d dunkel
.............

[moisture]       # . normal  t trocken  n nass
.............

[objects]        # eine Zeile je Objekt, Koordinaten grob
food    30,12  6000
food    31,12  6000
bacteria 20,8
item    happen 40,30
door    1  felder 25,10 25,11  a 22,10  b 28,12   # Stromkreis-Tür
door    2  felder 40,5 40,6  offen                 # Schalter-Tür (Start offen; ohne „offen“ zu)
switch  44,5   door 2  close                         # open oder close, einmalig (F220)
```

- Koordinaten in der Level-Datei sind **grob**, die Simulation rechnet um.
- Mehrere `food`-Zeilen mit benachbarten Feldern bilden ein Vorkommen.
- Die genaue Schreibweise wird beim Bau festgelegt. Ein Prüfprogramm meldet Fehler mit Zeilennummer.
- **Grenze:** Nichts kann feiner sein als ein grobes Feld (siehe O7).

### 9.2 Erste Test-Level [V]

| Nr. | Name | Prüft |
|---|---|---|
| T1 | Freifläche | Verdauung, Transport, Adern, Wachstum, Spur ohne Werkzeuge |
| T2 | Labyrinth | Geruch durch Gänge, Wandern ohne Nahrung, Lockwolke (angelegt, Lösung `t2_loesung.txt`) |
| T3 | Gelände | hell, dunkel, trocken, nass und ihre Wirkungen (angelegt; Tests in `test_terrain.gd`) |
| T4 | Lichtung | Hunger, Fruchtung vorbereiten, Fruchten, Sporen, Sterne (angelegt, Lösung `t4_loesung.txt`; Testwerte `fruit_min_b = 80`, `min_spores = 2`) |
| T5 | Steg | Anker (F216), Umzug über einen schmalen Gang, Abschreckwolke (angelegt, Lösung `t5_loesung.txt`) |
| T6 | Tür und Schalter | Stromkreis, Tür schließt und trennt, Schalter, Abschreckwolke (angelegt, Lösung `t6_loesung.txt`) |
| T7 | Bakterien | bewegliche Nahrung, Einschließen und Fressen (angelegt, Lösung `t7_loesung.txt`) |
| T8 | Prototyp Level 1 | umgewandelte Karte aus dem Prototyp; volle Größe für die Leistungsmessung |

Die Test-Level werden nicht ausgeliefert (F174).

---

## 10. Test-Spieler: Grundlage (F192)

### 10.1 Befehlsschnittstelle

Die Simulation nimmt Eingaben **nur als Befehle** an. Die spätere Oberfläche nutzt dieselben Befehle wie der Test-Spieler.

| Befehl | Bedeutung |
|---|---|
| `lock x,y` / `lock_weg n` | Lockwolke setzen / entfernen |
| `abschreck x,y` / `abschreck_weg n` | Abschreckwolke setzen / entfernen |
| `anker x,y` / `anker_weg n` | Anker setzen / entfernen |
| `drang niedrig/mittel/hoch` | Expansionsdrang umschalten |
| `vorbereiten` | Fruchtung vorbereiten (endgültig, F166) |
| `fruchten` | Fruchten auslösen (wenn freigegeben, F164) |

### 10.2 Befehlsliste

Eine Textdatei: Level, Seed, Zahl der Ticks, dann je Zeile `Tick Befehl`.

```
level = res://levels/t2_labyrinth.txt
seed  = 1
ticks = 3000
0     drang hoch
120   lock 34,18
400   lock_weg 1
```

Koordinaten in Befehlslisten sind **fein**, weil die Oberfläche später auch fein setzt.

### 10.3 Auswertung

- **Verlauf** als CSV alle 10 Ticks: Pilzfelder, Summe N, E, B, Hauptteil, Phase, Sporen. Die Datei lässt sich in Excel öffnen.
- **Ergebnis:** gewonnen/verloren, Tick, Sporen, Sterne, Prüfsumme
- **Ereignisse** mit Tick: Tür auf/zu, Schalter, Netz getrennt, Befehl abgelehnt

### 10.4 Zustandsbild

`snapshot.gd` schreibt den Zustand als PNG (Gelände, Pilzdicke, Spur, Partikel). Das ist **keine Spielgrafik**, sondern ein Prüfbild für dich und für Claude, bis Schritt 5 steht.

---

## 11. Reihenfolge der Umsetzung

Jeder Schritt endet mit einem Test, der ohne Fenster läuft. Nach jedem Schritt wird committet.

| Nr. | Inhalt | Fertig, wenn |
|---|---|---|
| S1 | Godot ohne Fenster in der Claude-Umgebung und bei dir; Testlauf-Gerüst | `run_tests.gd` meldet „0 Tests, bestanden“ an beiden Orten |
| S2 | Hexraster, Zufall, Level-Lader, T1 und T8; Vorab-Messung | Raster-Tests bestehen; T8 wird geladen; Zustandsbild sieht aus wie die Prototyp-Karte |
| S3 | Modifikator-System, `sim_config.gd` | Rechenbeispiel aus F159 (10, +50 %, +20 % → 17) und Untergrenze bestehen |
| S4 | Ressourcenkette (Schritte 1–5) an einem festen Pilz ohne Wachstum | Mengenbilanz geht auf: Was verschwindet, ist genau Verbrauch und Recyclingverlust |
| S5 | Wachstum, zuerst nur mit Geruch als Spur; Befehle und Abspielen | Pilz wächst in Geruchsreichweite ins Vorkommen; Determinismus-Test besteht (T1 vom Start aus erst mit Lockwolke, F213) |
| S6 | Partikel und Spur | Netz bildet Adern statt Flächen (Zustandsbild) |
| S7 | **Leistungsmessung** mit T8 | Messtabelle liegt vor; Entscheidung, ob Gegenmaßnahmen nötig sind |
| S8 | Werkzeuge: Wolken, Anker, Expansionsdrang, Fundstücke | T2 und T5 per Befehlsliste lösbar |
| S9 | Zusammenhalt, Hauptteil, Wandern, Wiederanschluss | Tests mit getrenntem Netz bestehen |
| S10 | Türen und Schalter | T6 per Befehlsliste lösbar |
| S11 | Hunger, Fruchtung, Sporen, Sterne | T4 per Befehlsliste gewinnbar |
| S12 | Bakterien | T7 |
| S13 | Gelände-Wirkungen vollständig, T3 | alle Test-Level laufen; Prüfsumme Windows = Linux |

**Freigaben:** Nach S7 (Leistung) und nach S13 (Ende Schritt 4) halte ich an und berichte mit Zahlen.

### 11.1 Festlegungen während der Umsetzung (S4–S13) [V]

Diese Punkte hat Claude beim Bauen festgelegt, damit die Simulation läuft. Alle sind **[V]** und können geändert werden.

| Nr. | Festlegung | Grund |
|---|---|---|
| U1 | Startvorrat ist **Nahrung** (`START_FOOD` = 360 N), nicht Energie | Energie fließt nicht (F110); Nahrung verteilt sich von selbst |
| U2 | Umwandlung: Energie über der Reserve wird immer zu Biomasse, auch über der Zieldicke | sonst bleibt Energie in inneren Feldern liegen; Biomasse lässt sich recyceln (F150) |
| U3 | Umwandlungsrate 1 B je Feld und Prototyp-Tick (statt 0,1 B) | mit 0,1 B wuchs die Front zu langsam nach |
| U4 | Die Pilzfelder hinter den **3 besten Kandidaten** sind die Front: Zieldicke + 1 B, gelten nie als ungenutzt | Nachschub fließt gezielt zu den Spitzen statt an den ganzen Rand (F136) |
| U5 | Transport: fehlende Reserve zählt 8-fach im Bedarf | Nahrung kommt zuerst zu hungernden Feldern |
| U6 | ~~Transport als Druckausgleich~~ → ersetzt durch U11 | |
| U7 | **Ausdünnen:** liegt ein Feld mehr als 0,5 B über seiner Zieldicke, baut es den Überschuss mit Recyclingrate ab (20 % Verlust) | sonst bleibt Biomasse in dicken Innenfeldern stecken, und die Front steht still |
| U8 | Ein neues Feld bekommt vom Elternfeld Nahrung für seine Reserve mit | sonst hungert es im nächsten Tick |
| U9 | Ein Vorkommen gilt als leer, wenn keines seiner Felder mehr Nahrung hat; dann verliert es den Geruch | |
| U10 | Geruch ist eine eigene Ebene und wird bei der Wahl der Kandidaten zur Spur addiert; Reichweite = Größe des Vorkommens in groben Feldern × 2 feine Felder | |
| U11 | **Transport als Versorgungsbaum** (wie v9): Quellen sind Felder mit Nahrung über dem eigenen Bedarf. Jedes Feld hängt am dicksten Nachbarn eine Stufe näher an einer Quelle. Bedarf wird nach innen gemeldet (je Kante höchstens Transportrate × Dicke), Nahrung nach außen geliefert; reicht sie nicht, anteilig. Überschuss bleibt liegen. | Beim Druckausgleich verteilte sich die Nahrung über alles, jedes Feld hatte Durchfluss, nichts wurde abgebaut: Flächen statt Adern |
| U12 | Abbau ungenutzter Felder wie v9: Durchfluss unter der Grenze (15 Prototyp-Ticks), **Parallelfeld** unter 20 % des stärksten Nachbarn (8 Prototyp-Ticks), **erfolglose Front** (Randfeld, Pilz hängt an Nahrung, kein Geruch, kein Durchfluss; 20 Prototyp-Ticks). Felder eines Vorkommens werden nie als ungenutzt abgebaut. | Bündelung zu Adern, Konzentration |
| U13 | Ein Feld im Abbau verdaut und verdickt nicht mehr | sonst baut es das Recycelte sofort wieder auf (Kreislauf mit 20 % Verlust) |
| U14 | Ein Feld fordert die Reserve für seine **Zieldicke** an, nicht für die aktuelle | sonst bleibt die Front knapp unter 2 B stehen und wächst nie |
| U15 | Hat der Pilz ein Vorkommen erreicht, lockt dessen Geruch nicht mehr; die Nahrungsfelder selbst ziehen das Wachstum stark an | sonst bewächst er die ganze Geruchsfläche statt sich auf die Nahrung zusammenzuziehen |
| U16 | Partikel: Tast-Wert = Spur + Geruch; Spur 100 je Partikel und Tick, dunkel +20 je Tick, verblasst 5 % je Tick (hell 10 %), verteilt 20 % je Tick; aktive Fläche = Rechteck um den Pilz + 5 Felder | Startwerte |
| U17 | Ein Feld mit 0 B behält nur noch die Markierung „Vorkommen“ | |
| U18 | Aktive Fläche der Spur = Pilzfelder, Saum und 2 weitere Ringe (alles, was ein Partikel ertasten kann), statt Rechteck um den Pilz | Leistung; außerhalb wird die Spur gelöscht |
| U19 | Wachstum prüft höchstens 8 Kandidaten je Tick | Leistung: Ohne Grenze wurden bei fehlender Biomasse alle Kandidaten durchsucht |
| U20 | Lockwolke: Stärke je Feld = (Reichweite + 1 − Weg) × 1 000 Spur-Einheiten (10-mal Geruch), nimmt über die Dauer linear ab; Reichweite 12 feine Felder (6 grobe), Dauer 300 Ticks | Locken hat Vorrang (v9) |
| U21 | Liegt ein Pilzfeld in einer Lockwolke, gilt die volle Ausbreitungsrate (ohne „ohne Wolke −50 %“) | F122 |
| U22 | Abschreckwolke: kein Wachstum hinein (v9), Spur dort 0; Pilzfelder darin werden sofort abgebaut, wenn das örtlich erlaubt ist (F199) | |
| U23 | Anker nur auf ein Pilzfeld; Befehle `lock_weg n` usw. zählen ab 1 | |
| U24 | **Wandern ohne Nahrung** (F158, v9): Steht die Front still, weil Biomasse fehlt, und hängt der Pilz an keiner Nahrung, wird je Tick 1 Randfeld abgebaut, das am weitesten von der Front entfernt ist (nie Anker, Vorkommen, Felder mit Durchfluss, nie zerteilend) | ohne diese Regel verhungert ein Pilz ohne Nahrung als lange Linie |
| U25 | Fundstück-Art `snack` (Happen): Wert in ganzen N, Standard 200; wird beim ersten Berühren aufgenommen | F169 |
| U26 | Teile werden nur neu bestimmt, wenn sich das Netz oder die Anker geändert haben (Tick-Schritt 10). Ohne Anker bleibt der Hauptteil zwischen zwei Zerreißen derselbe, auch wenn ein anderer Teil größer wird | F138, F198; Leistung |
| U27 | Wiederanschluss: Jeder Nebenteil wächst je Tick 1 Feld (zusätzlich zum normalen Wachstum) auf das freie Nachbarfeld mit dem kürzesten Weg zum Hauptteil (um Wände, nicht durch Abschreckwolken). Kosten wie normales Wachstum aus dem dicksten angrenzenden Feld (≥ 2 B). Schleimspur hält ihn nicht auf, Trockenes nur gelockt. Hat kein angrenzendes Feld genug Biomasse, wird das am weitesten entfernte Feld abgebaut (Wandern). Ohne Weg (z. B. Tür zu) lebt der Teil weiter | F138, F158, F173 |
| U28 | Wandern endet bei Nahrung nur für den Hauptteil; Nebenteile wandern weiter, bis sie angeschlossen sind | sonst bleibt ein abgetrennter Teil ohne Biomasse liegen |
| U29 | Level-Format: Stromkreis-Tür = `door n felder … a x,y b x,y`; Schalter-Tür = `door n felder …` (zu) oder mit `offen`; `switch x,y door n open|close`. Jedes `D` muss zu genau einer Tür gehören; Schalter nur auf Schalter-Türen | F219, F220 |
| U30 | Ein Schalter gilt als berührt, wenn eines der feinen Felder seines groben Feldes Pilz trägt, als verlassen, wenn keines mehr Pilz trägt | F124c |
| U31 | Stromkreis: ein zusammenhängendes Stück Pilz berührt ein feines Feld von A und eines von B; geprüft, wenn sich das Netz oder eine Tür geändert hat. Der Weg darf durch die offene Tür selbst führen | F172 |
| U32 | Schließt eine Tür: Biomasse und Nahrung jedes Pilzfeldes in der Tür gehen zu gleichen Teilen an seine Pilz-Nachbarn außerhalb der Tür (Rest an das Feld mit der kleinsten Nummer), Energie geht verloren (F110); ohne Nachbarn stirbt das Feld. Spur, Schleimspur und Anker in der Tür entfallen. Danach werden Geruch, Wolken und Wiederanschluss-Wege neu berechnet | B4, F173 |
| U33 | Aufnahme von außen (F222) = die Nahrung in den Vorkommen hat gegenüber dem letzten Tick abgenommen, oder ein Happen wurde aufgenommen | messbar ohne eigene Buchführung |
| U34 | „Nahrung lockt weniger“ (F165): Geruch −50 %, solange Licht neutral ist (Hunger, vorbereitet, Sporenbildung). Hunger und Vorbereiten wirken gleich | F155 behandelt beide gleich |
| U35 | Licht bleibt während der Sporenbildung neutral, auch wenn der Hunger endet; eine laufende Sporenbildung bricht nicht ab | Ablauf 2.3 |
| U36 | Unter der Mindestzahl Sporen: Ergebnis „nicht geschafft“, 0 Sterne. Nach Ende (gewonnen, nicht geschafft, verloren) bleibt der Zustand stehen, `tick()` tut nichts mehr | F142 |
| U37 | Level-Kopf `min_spores` (freiwillig, Standard 50) | Sternschwellen je Level einstellbar (Abschnitt 5) |
| U38 | Hunger, Fruchtung und Sporen liegen in `step_fruiting.gd`, Teile und Hauptteil in `step_parts.gd` (statt einer Datei `step_checks.gd`) | Übersicht |
| U39 | Ein Bakterium steht auf einem feinen Feld (Mitte seines groben Feldes) mit 120 N; der Pilz wächst nicht auf ein Bakterien-Feld | F225 |
| U40 | Gefressen: Die Nahrung des Bakteriums geht in sein Feld; das Feld wird nicht sofort Pilz, sondern über das normale Wachstum (Nahrung zieht stark an) | Mengen bleiben im Versorgungsbaum; abweichend von Plan Schritt 0b |
| U41 | Bakterien meiden Türfelder, auch offene; Türfelder zählen beim Einkreisen wie Wand | sonst stünde ein Bakterium beim Schließen in der Wand |
| U42 | Einkreisen wird jeden Tick geprüft, gezogen wird nur alle 10 Ticks | |
| U43 | Nass +50 % Ausbreitung: Das Guthaben gilt für den ganzen Pilz; ein neues Feld auf nassem Boden kostet dafür nur 1 / 1,5 Feld Guthaben | die Ausbreitung ist eine Rate des ganzen Pilzes, der Bonus hängt am Feld |
| U44 | Referenz-Prüfsummen: T1, T3, T8 je 300 Ticks ohne Befehle, T2, T4, T5, T6, T7 mit ihrer Lösung; gespeichert in `tests/pruefsummen.txt` | Plan 3.6, Abschluss S13 |
| U45 | „Darf weg, ohne zu trennen“ (F228): örtlich abbaubar **oder** keine echte Brücke (netzweit bestimmt, wenn sich das Netz geändert hat). Netzweit erlaubt wird höchstens 1 Feld je Tick und nur, solange in diesem Tick noch kein Feld weggefallen ist. Ein Feld ohne Energie stirbt nur noch, wenn es eine echte Brücke ist (F201) | die örtliche Prüfung hielt Netze mit Maschen für unabbaubar; zwei Abbauten im selben Tick können eine Masche durchtrennen |

**Stand nach S13 (Untersuchung):** Alle 22 Risse in den Lösungen von T2, T5 und T6 kamen von Feldern, die ungenutzt waren, nicht abgebaut werden durften (zerteilend), als „im Abbau“ keine Energie bekamen (U13) und deshalb starben (F201). Ein Pilz an Nahrung (T4, ohne Befehle) schwankt nach dem Einschwingen um ±10 %; je 50 Ticks wachsen rund 35 Felder und werden ebenso viele abgebaut; einmal schrumpfte er um 29 % (Ursache nicht geprüft). Ein erster Einbau von F228 zeigte: Die örtliche Prüfung „darf weg, ohne zu trennen“ hält in Netzen mit Maschen jedes Feld für unverzichtbar; in T5 räumt die Abschreckwolke den Startraum dann nicht mehr (33 von 33 Feldern gehalten). Der erste Einbau wurde zurückgenommen.

**Stand F228 (umgesetzt mit U45):** In den Lösungen von T2, T5, T6 und T7 reißt das Netz nicht mehr, es stirbt kein Feld mehr (vorher 22 Risse). T4 und T6 hatten feste Befehls-Ticks und wurden mit `guide.gd` neu erzeugt; die Referenz-Prüfsummen sind neu geschrieben. **Größe** eines Pilzes an Nahrung (T4, ohne Befehle, Tick 300–2000): 92–224 Felder, Mittel 180, einmal Einbruch von 206 auf 123 (vorher 161–276); Ursache nicht geprüft. **Leistung:** Die Brückenprüfung kostet Zeit; volle Abdeckung 19,8 ms statt 16,7 ms (Transport-Schritt 8,1 statt 6,0 ms), Dauerlauf ~650 Felder 10,4 ms.

**Stand S13:** Alle Gelände-Wirkungen sind im Code; neu war nur „nass: Ausbreitung +50 %“ (U43). T3 angelegt, 7 Tests in `test_terrain.gd`. Alle Test-Level laufen (`test_checksums.gd`), die Prüfsummen stimmen auch, wenn vorher andere Level im selben Prozess liefen. Dabei gefunden und behoben: Eine statische Hilfsliste der Partikel passte nicht, wenn nacheinander Level verschiedener Größe liefen. **Offen:** derselbe Test unter Windows (Prüfsumme Windows = Linux). 89 Tests. Messung (Cloud, T8): Dauerlauf ~550 Pilzfelder 9,9 ms Mittel / 20,3 ms Höchst (S7: ~480 Felder 6,6 ms); volle Abdeckung ~1 860 Felder 16,7 ms / 23,3 ms (S7: 17,4 ms). Ziel 5 ms weiter nicht erreicht.

**Stand S12:** T7 ist per Befehlsliste lösbar (`t7_loesung.txt`, Test in `test_levels.gd`): Mit der Lockwolke in die drei Sackgassen geführt, frisst der Pilz die Bakterien bei Tick 169, 357 und 507. 7 Tests in `test_bacteria.gd` (Laden, Ziehen nur auf freie Felder, Einkreisen, Wand zählt mit, Flucht durch eine Lücke, Geruch zieht mit, kein Wachstum auf das Bakterium). Das Zustandsbild zeigt Bakterien noch nicht.

**Stand S11:** T4 ist per Befehlsliste gewinnbar (`t4_loesung.txt`, Test in `test_levels.gd`): Nahrung bei Tick 50, vorbereiten bei 350, Fruchten möglich ab 367, fruchten bei 560, gewonnen bei 659 mit 4 Sporen und 3 Sternen (Testwerte). 7 Tests in `test_fruiting.gd` (Hunger und Ende, Aufnahme erkannt, Vorbereiten endgültig und Licht neutral, Freigabe, Pause, Sporen und Sterne, nicht geschafft). `replay.gd` zeigt Phase, Sporen und Sterne. **Hinweis Balance:** Mit den Standardwerten (2 000 B im Licht, 50 Sporen) braucht ein Level sehr viel Nahrung; im Test hatte der Pilz insgesamt rund 300 B.

**Stand S10:** T6 ist per Befehlsliste lösbar (`t6_loesung.txt`, Test in `test_levels.gd`): Tür 1 öffnet bei Tick 82, Schalter 1 löst bei Tick 241 aus, das Ziel ist bei Tick 354 erreicht. Bei Tick 398 ist der Stromkreis unterbrochen (Ursache nicht einzeln geprüft), Tür 1 schließt und trennt den Rest im Startraum ab; der Anker am Ziel (ab Tick 364) hält den rechten Teil als Hauptteil. 5 Tests in `test_puzzle.gd` (Stromkreis auf/zu mit B4, Schalter einmalig, Schalter-Tür offen, Geruch hinter geschlossener Tür, Fehler im Level). `guide.gd` kann jetzt mehrere Ziele und Befehle bei Erreichen eines Ziels. Beobachtung: Das Netz zerreißt im Lauf oft kurz und wächst sofort wieder an (z. B. wenn ein hungerndes Feld in einer Ader stirbt, F201); im Ereignisprotokoll sind das viele Meldungen „Netz zerrissen“ / „wieder verbunden“.

**Stand S9:** Tests mit getrenntem Netz bestehen (`test_parts.gd`, 7 Tests: Zerreißen, größerer Teil ist Hauptteil, Anker im kleineren Teil, mehrere Anker, Wiederanschluss in unter 40 Ticks, Hauptteil stirbt → verloren, Determinismus). Ein Test aus S4 (Strang neben dem Startpilz) musste angepasst werden: Der Strang war ein Nebenteil und wuchs nun zum Startpilz zurück. Messung: Schritt 10 kostet bei ~1 860 Pilzfeldern im Mittel 0,8 ms. Offen zu beobachten: Wird eine nicht mehr nötige Ader zwischen zwei Vorkommen abgebaut (Stand S6), wächst der Nebenteil wieder an; ob das ständig hin und her geht, zeigt sich in den Test-Leveln.

**Stand S8:** T2 und T5 sind per Befehlsliste lösbar (Test `test_levels.gd`). Die Befehlslisten erzeugt `tests/guide.gd` (Lockwolke alle 40 Ticks 8 Felder vor die zielnächste Spitze). Ein Pilz an Nahrung schwankt stark in der Größe (wächst, gibt auf, wächst wieder); das ist für S9–S11 zu beobachten.

**Stand S6:** Zwischen zwei Vorkommen in Riechweite bildet sich eine dünne Ader; ist sie nicht mehr nötig (beide Teile an eigener Nahrung), wird sie abgebaut und das Netz zerfällt in zwei Teile (Wiederanschluss folgt in S9). Ohne Ziel wächst der Pilz mit halber Rate weiter und baut ungenutzte Felder wieder ab; der Rand bleibt löchrig (Schleimspur). Wie viel Fläche entsteht, hängt damit vom Expansionsdrang ab (F122, S8).

**Stand S5:** Ein Pilz in Geruchsreichweite wächst zuverlässig ins Vorkommen (Test `test_grows_into_food`). In T1 ab dem Startfeld findet der Pilz die Nahrung **nicht**: Die Nahrung liegt außerhalb der Geruchsreichweite, und ohne Lockwolke (S8) wächst er dann ziellos und schrumpft. So gewollt (F213).

---

## 12. Offene Fragen

Diese Punkte sind vor oder während der Umsetzung zu klären. Gefragt wird einzeln, ab **F229**.

| Nr. | Frage | Vorschlag |
|---|---|---|
| O1 | ~~Genauigkeit~~ | entschieden: F195 |
| O2 | ~~Zeitumrechnung~~ | entschieden: F197 |
| O3 | ~~Hauptteil~~ | entschieden: F198 |
| O4 | ~~Abschreckwolke~~ | entschieden: F199 |
| O5 | ~~Sporenbildung~~ | entschieden: F200 |
| O6 | ~~Feld ohne Energie~~ | entschieden: F201 |
| O7 | **Level-Details feiner als ein grobes Feld** (F191) | erst bei Bedarf eine zusätzliche feine Ebene im Format |
| O8 | ~~Verdauung~~ | entschieden: F202 |
| O9 | **C++ (GDExtension)**, falls GDScript zu langsam ist | erst nach der Messung in S7 entscheiden |
| O10 | ~~Code-Sprache~~ | entschieden: F205 |
| O11 | ~~Sporenzahl~~ | entschieden: F203 |
