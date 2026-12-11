# Schleimpilz-Spiel – Spezifikation

Stand: 2026-12-04 · Version 9 · Übergabedokument für die Weiterarbeit in einem neuen Chat

> **Hinweis (2026-12-11):** Für den Neubau in Godot gilt `Schleimpilz-Konzept_v2_Entscheidungen.md`. Dieses Dokument beschreibt den Prototyp und gilt nur noch, soweit Konzept v2 nichts anderes festlegt. Teil B (PWA) ist überholt. Der Prototyp liegt jetzt in `prototype/`. Die in Teil E genannten Karten-PNGs sind nicht im Repo.

**Aufbau dieses Dokuments**

- **Teil A** – Ist-Stand: was im Prototyp (`schleimpilz.html`, Version 8) umgesetzt ist
- **Teil B** – Zielbild App: getroffene Entscheidungen und offene Fragen
- **Teil C** – Neue Anforderungen: noch nicht umgesetzt, mit offenen Fragen
- **Teil D** – Bekannte Probleme und Abweichungen
- **Teil E** – Übergabe: Dateien, Werkzeuge, Arbeitsweise

Fragen sind fortlaufend nummeriert (F1 … F102 aus dem bisherigen Verlauf; neue Fragen ab **F103**). Kennzeichnung **[V]** = Vorschlag von Claude, nicht ausdrücklich freigegeben.

---

# Teil A – Ist-Stand (Prototyp Version 8)

## A1. Grundidee

- 2D-Spiel, das das Verhalten des Schleimpilzes *Physarum polycephalum* abbildet. Vorbild: Experimente, in denen ein Schleimpilz durch ein Labyrinth zu Haferflocken findet und seine Transportwege optimiert.
- Der Pilz hat eine **feste Basis**. Von dort breitet er sich selbst aus, sucht im Nebel nach Nahrung und transportiert die Energie zur Basis.
- Der Spieler steuert **nicht direkt**, er **lenkt** mit Werkzeugen.
- **Ziel:** das Labyrinth lösen und an der Basis **Sporen bilden**.

## A2. Technik des Prototyps

| Punkt | Stand |
|---|---|
| Technik | eine HTML-Datei mit JavaScript, ohne Build-Schritt |
| Aufbau im Code | Block `// ==SIM-START==` … `// ==SIM-END==` = Simulation (ohne Browser testbar); danach Darstellung und Bedienung |
| Plattform | Browser, Handy und PC |
| Raster | Hexfelder („odd-r“), 61 × 41 Felder |
| Level | 9 fest eingebaute Level, Auswahlmenü |
| Grafik | einfache 2D-Grafik auf Canvas |

## A3. Spielfeld

### A3.1 Feldtypen

| Feldtyp | Begehbar | Wirkung |
|---|---|---|
| Boden | ja | keine |
| Wand | nein | bildet das Labyrinth |
| Nahrungsfeld | ja | enthält Energie; liefert nur, wenn der Pilz es besetzt; leer = Boden |
| Gefahrenzone | ja | Zentrum mit Radius 2; kostet jedem Pilzfeld darin 0,5 E pro Tick |
| Basis | ja | Startfeld, Energiespeicher, einziger Ort der Sporenbildung |

### A3.2 Nahrung

- Ein **Vorkommen** besteht aus 1–6 zusammenhängenden Feldern.
- **Kategorien** (F90–F93); die Energie wird gleichmäßig auf die Felder verteilt:

| Kategorie | Felder | Energie des Vorkommens |
|---|---|---|
| klein | 1 | 120 E |
| mittel | 2–5 | Mitte zwischen klein und groß (bei Sporenziel 8000 E: ≈ 15 060 E) |
| groß | 6 | Sporenziel × 3,75 (bei 8000 E: 30 000 E) |

- Sonderfälle: Level 8 hat zwei große Vorkommen mit je der Hälfte; in Level 9 ist das Vorkommen im Schädel „mittel“.
- **Geruch:** Radius = Anzahl der Felder des Vorkommens. Er breitet sich nur über begehbare Wege aus, wird kräftiger zur Quelle hin dargestellt und verschwindet mit dem Feld.
- **Nahrungssymbol:** grüner Kreis mit Füllstand, liegt über dem Pilz.

### A3.3 Nebel und Sicht

- Die Karte ist anfangs verdeckt. Der Pilz sieht seine Felder und deren direkte Nachbarn.
- Gesehenes bleibt aufgedeckt (Wände, Nahrung, Gefahren, Geruch).

### A3.4 Level

| Level | Besonderheit | Basis | Großes Vorkommen | Sporenziel |
|---|---|---|---|---|
| 1 – Labyrinth | Gänge ≥ 3 Felder, Freiflächen ≤ 10 × 10 | links Mitte | oben rechts, hinter Gefahrenzone | 8000 E |
| 2 – Freifläche | Freifläche 30 × 20 in der Mitte mit Gefahrenzone | unten mittig | oben links, hinter Gefahrenzone | 8000 E |
| 3 – Engpass | Zielraum; Abkürzung durch Engpass (1 Feld breit, 66 Felder Weg) oder Umweg (120 Felder, Gefahrenzone) | unten mittig | im Zielraum | 8000 E |
| 4 – Zentrum | Gänge in alle Richtungen, Köder in drei Ecken | Mitte | eine Ecke | 8000 E |
| 5 – Spirale | ein Spiralgang, rund 230 Felder | Mitte | Ende der Spirale | 5000 E |
| 6 – Minenfeld | offene Fläche, 29 versetzte Gefahrenzonen | unten links | oben rechts | 8000 E |
| 7 – Kammern | vier Räume, verbunden durch Engpässe (1 Feld breit) | Raum 1 | Raum 4 | 8000 E |
| 8 – Zwei Quellen | zwei große Vorkommen, eines allein reicht nicht | unten mittig | oben links und rechts | 9000 E |
| 9 – Ernte | keine Innenwände, Totenschädel aus Wänden, Eingänge über Zahnlücken | Ecke unten links | im Schädel (mittel) | 3000 E **und alle Nahrungsfelder abgeerntet** |

- Nach dem Sieg: Button „Nächstes Level (Sporenflug)“. Alle Level sind über das Menü frei wählbar.

## A4. Pilzfelder und Ressourcen

### A4.1 Werte je Feld

- **Biomasse (B):** Dicke des Netzes. Sie bestimmt Speicher (20 E je B) und Transportleistung (1 E je B des dünneren Feldes pro Tick).
- **Energie (E):** Vorrat des Feldes.
- Mindest-Biomasse 1 B; Grundverbrauch 0,003 E je B pro Tick.

### A4.2 Energiefluss

- **Einnahme:** nur auf besetzten Nahrungsfeldern, 5 E je B pro Tick.
- **Reserve:** Jedes Feld hält Energie für 100 Ticks Verbrauch.
- **Anforderung (Bestreben, nicht zu sterben):** Ein Feld unter seiner Reserve fordert Energie an. Die Anforderung sucht den nächsten Spender im Netz (bis 40 Felder) und lässt die Energie über die Adern fließen. Felder der **Hauptader** (Basis ↔ Nahrung) werden zuerst bedient.
- **Überschuss:** Energie über der Reserve fließt pro Tick einen Schritt weiter Richtung Basis.
- **Schutz der Basis:** Sie gibt nur Energie über 30 % ihres Speichers ab, höchstens aber 100 E Rücklage.

### A4.3 Biomasse

- **Wachstum:** 1 E → 1 B.
- **Basiswachstum:** Die Basis wächst über 50 % Füllstand, höchstens 2 B pro Tick, bis zu ihrem Eigenbedarf (Sporenziel ÷ 20 E je B × 1,25). Was die Basis darüber hinaus hat, ist freie Biomasse.
- **Rückzug:** Biomasse wird vollständig in Energie zurückgewandelt (1 B → 1 E), 1 B pro Tick und Feld.
- **Tod:** Ein Feld mit 0 E wird geordnet zurückgezogen, sofern das Netz nicht zerreißt; sonst stirbt es, und seine Biomasse geht verloren. Stirbt die Basis, ist das Level verloren.

### A4.4 Adern

- **Zieldicke** je Feld = 1 B + Durchfluss + Rückstau. Rückstau ist Energie, die an einer Engstelle nicht weiterkam.
- Freie Biomasse wandert zu Feldern unter Zieldicke. Diese Felder wandeln außerdem selbst bis 0,1 B pro Tick aus eigener Energie um.
- **Bündelung:** Parallelfelder mit weniger als 20 % des Durchflusses des stärksten Nachbarn werden nach 8 Ticks abgebaut.

### A4.5 Zusammenhalt

- Ein Rückzug zerteilt das Netz nie.
- **Abgetrennte Teile** leben weiter und wachsen mit eigener Energie (1 Feld pro Tick) zurück zum Teil mit der Basis.

## A5. Lenkung (Werkzeuge)

Werkzeug oben wählen, dann tippen. Ein Tipp schaltet um und kostet keinen Tick.

### A5.1 Locken (1 Punkt)

- Der Punkt kann überall gesetzt werden, auch im Nebel, nur nicht auf eine bekannte Wand. Ein Tipp woanders verschiebt ihn, ein Tipp auf ihn entfernt ihn.
- **Entfernung** = Weg um bekannte Wände; Nebel gilt als durchlässig.
- **Vorrang:** Das Wachstum geht zuerst zum Lockpunkt.
- **Trichter:** Weit vom Punkt entfernt ist die Front schmal, auf den letzten 10 Feldern bis zu 6-mal breiter. Danach optimiert sich das Netz.
- Gefahrenfelder werden gemieden (Gewicht × 0,2), aber nicht verboten.
- **Wandern:** Steht das Wachstum mangels Budget still, zieht der Pilz pro Tick bis zu 2 Felder fern vom Lockpunkt ab und baut zum Lockpunkt hin. Hauptader und Felder mit Durchfluss bleiben davon ausgenommen.

### A5.2 Verjagen (beliebig viele)

- Räumt alle Pilzfelder im Radius 2, auch Hauptadern und Nahrungsfelder; die Basis nie. Dort wächst der Pilz nicht mehr.
- **Nie kappen:** Wenn möglich wächst der Pilz außen herum. Sonst bleibt eine minimale Ader stehen, und ein Hinweis erscheint.
- Keine Fernwirkung.

### A5.3 Happen

- 3 pro Level, je 50 E, Geruchsradius 1. Sie lassen sich auf sichtbare begehbare Felder legen, auch auf den Pilz.
- Zweck: einen erstarrten Pilz wieder anstoßen.

## A6. Selbstständiges Verhalten

- **Wachstum:** mit Lockpunkt 1 Feld pro Tick, ohne Lockpunkt 1 Feld alle 2 Ticks (Geruch bevorzugt).
- **Budget nach Energiebilanz:**
  - Die Bilanz wird über 10 Ticks gemessen; 50 % des Überschusses gehen ins Budget.
  - Dazu kommen 0,5 E pro Tick aus der Basis (Grundantrieb) und die Energie aus Rückzügen.
  - Startbudget 45 E, Obergrenze 60 E.
- **Kosten eines Feldes:** 1 B für das Feld plus nötige Verdickung der Bahn bis zur Versorgung. Zuerst freie Biomasse, dann Energie.
- **Chemotaxis:** Geruch wird beim Wachsen stark bevorzugt.
- **Abbau ungenutzter Adern:** nach 15 Ticks ohne Durchfluss. Hauptader und Felder mit Durchfluss sind ausgenommen.
- **Konzentration:** Ist Nahrung angebunden, wächst die Front ohne Ziel höchstens 1 Feld pro Tick. Erfolglose Fronten ziehen sich nach 20 Ticks zurück.
- **Schleimspur:** Wo sich der Pilz zurückgezogen hat; dort wächst er nur, wenn er gelockt wird. *(Abweichung: siehe D2.)*

## A7. Ziel und Ablauf

- **Sporen bilden:** aktiv, sobald die Basis das Sporenziel erreicht (Level 9 zusätzlich: alles abgeerntet). Ein Button löst es aus, das Level ist dann geschafft.
- **Tick-Reihenfolge:**
  1. Rückzüge
  2. Aufnahme
  3. Versorgung und Überschuss
  4. Verbrauch und Tod
  5. Verdickung und Adern
  6. Basiswachstum
  7. Verhalten
  8. Wiederanschluss
  9. Wachstum
  10. Sicht und Spur
  11. Prüfung

## A8. Oberfläche

- Hexkarte mit Nebel; Zoom und Verschieben mit Fingern oder Maus.
- **Oben:** Locken, Verjagen, Happen, Ansicht (Biomasse oder Energie), Info.
- **Unten:** Warten (1 Tick), Play/Pause, Tempo, Fortschritt der Basis, „Sporen bilden“.
- **Info-Bereich:** Statuswerte, Legende, Meldungen, Levelauswahl, Neustart, Debug-Menü.
- **Biomasse-Ansicht:** gelbe Flächen, logarithmisch von blass (1 B) bis kräftig (10 B). Abgetrennte Teile grau, vorgemerkte Felder blau gestrichelt, Schleimspur violett.
- **Debug-Menü** (Taste D): alle 64 Parameter und die Sporenziele aller Level, zur Laufzeit änderbar. Dazu „Standardwerte“ und Export/Import als Text. Nichts wird gespeichert.

---

# Teil B – Zielbild App

## B1. Entscheidungen

| Nr. | Entscheidung |
|---|---|
| F94.1 | App als **PWA** (installierbare Web-App) |
| F95.1 | Level werden **vorab auf dem Rechner erzeugt**, automatisch geprüft und als Pakete ausgeliefert |
| F96.1 | Die 9 bestehenden Level bleiben als **Kampagne**; sie dürfen überarbeitet werden |
| F97.2 | GitHub **vorerst nicht** |

## B2. Geplanter Aufbau (Entwurf, nicht freigegeben)

1. **Aufteilen:** `engine.js` (Simulation), `ui.js` (Darstellung), `levels/*.json` (je Level eine Datei plus Liste), `index.html`, `manifest.json`, `sw.js` (offline), Icon.
2. **Handy-Oberfläche:** nur Hochformat, Werkzeuge unten in Daumenreichweite, Schublade für Info und Debug, Speicherstand, Kampagne.
3. **Generator** (Werkzeug für den Rechner): Grundform + Seed + Schwierigkeit → Level. Prüfung durch einen Test-Spieler (gewinnbar mit Lenken, nicht ohne, Spieldauer im Zielbereich) → Level-Pakete als JSON.
4. **Kampagne überarbeiten:** Nahrungskategorien abstimmen, ins neue Format überführen, nach Schwierigkeit ordnen.

## B3. Offene Fragen

- **F98 – Hosting.** Eine PWA ist nur über HTTPS installierbar, eine lokal geöffnete Datei reicht nicht.
  1. GitHub Pages
  2. Anderer Hoster (z. B. Netlify per Drag & Drop)
  3. Vorerst kein Hosting: ZIP-Datei, im Browser spielbar, aber nicht installierbar
- **F99 – Freischaltung.**
  1. Nacheinander (Kampagne)
  2. Alle frei
- **F100 – Größe eines Level-Pakets.**
  1. 10 Level
  2. 20 Level
  3. Andere Zahl
- **F101 – PC.**
  1. Spielbar in schmalem Hochformat-Fenster
  2. Nur Handy
- **F102 – Debug-Menü in der App.**
  1. Versteckt (z. B. 5 × auf den Titel tippen)
  2. Nur in einer Test-Version
  3. Entfällt

---

# Teil C – Neue Anforderungen (noch nicht umgesetzt)

Die Punkte stammen vom Auftraggeber. Unter jedem Punkt stehen die Auswirkungen auf den Ist-Stand und die offenen Fragen, die vor der Umsetzung zu klären sind.

## C1. Lebenszyklus in drei Stadien

1. **Amöben-Stadium (Start):** Nach dem Schlüpfen aus Sporen sind es winzige einzelne Zellen, die einzeln umherkriechen und Bakterien jagen.
2. **Plasmodium-Stadium (Hauptspiel):** Treffen zwei kompatible Amöben aufeinander, verschmelzen sie zu dem großen gelben Netzwerk, das alles umfließt. Das entspricht dem heutigen Spiel.
3. **Fruchtkörper-Stadium (Levelabschluss):** Ist die Nahrung komplett aufgebraucht, stoppt der Pilz die Bewegung, zieht sich zusammen und bildet winzige gestielte Kapseln (Sporangien). Sie geben Sporen in den Wind ab; der Organismus opfert sich für die nächste Generation.

**Auswirkungen:** Heute startet der Pilz als Netz an einer festen Basis, und das Ziel ist ein Energiewert in der Basis. Das Stadienmodell ändert Start, Ziel und Basis grundlegend.

- **F103 – Wie wird das Amöben-Stadium gesteuert?**
  1. Direkt, z. B. Amöbe antippen und Ziel antippen
  2. Mit denselben Werkzeugen (Locken, Verjagen)
  3. Automatisch; der Spieler wählt nur, welche zwei verschmelzen
- **F104 – Was sind „Bakterien“?**
  1. Bewegliche Nahrung
  2. Feste Nahrungspunkte
  3. Ein eigener Nahrungstyp nur für Amöben
- **F105 – Was heißt „kompatibel“?**
  1. Zwei Paarungstypen (z. B. Farben), nur unterschiedliche verschmelzen
  2. Jede Amöbe passt zu jeder
- **F106 – Was wird aus der Basis?**
  1. Der Verschmelzungsort wird zur Basis
  2. Es gibt keine Basis mehr, das ganze Netz ist der Organismus
  3. Die Basis bleibt wie heute
- **F107 – Wann ist das Level geschafft?**
  1. Wenn alle Nahrung aufgebraucht ist, also automatisch Fruchtkörper (wie die Ernte-Regel heute)
  2. Wenn ein Energieziel erreicht ist und der Spieler die Fruchtkörper auslöst
  3. Kombination (bitte beschreiben)
- **F108 – Hat die Zahl der Sporen eine Wirkung,** z. B. auf die Startamöben oder Boni im nächsten Level (siehe C7)?

## C2. Nahrung, Verdauung und Umwandlungsraten

- Nahrungsquellen liefern **Nahrung**, nicht direkt Energie. Nahrung muss erst **verdaut** werden.
- **Begrenzte Umwandlungsraten:** Nahrung → Energie → Biomasse → Recycling, dazu die Sporenbildung.
- **Sporenbildung als Prozess:** Sie dauert eine Zeit und endet mit dem Entlassen der Sporen.

**Auswirkungen:** Pro Feld gibt es dann eine dritte Größe „Nahrung“. Recycling entspricht dem heutigen Rückzug (Biomasse → Energie).

- **F109 – Wo wird verdaut?**
  1. In jedem Pilzfeld, das Nahrung trägt
  2. Nur auf dem Nahrungsfeld
  3. In der Basis
- **F110 – Wird Nahrung transportiert, oder erst Energie nach der Verdauung?**
- **F111 – Was begrenzt die Raten?**
  1. Feste Werte je Feld
  2. Abhängig von der Biomasse
  3. Beeinflussbar durch Boni (C7)
- **F112 – Was passiert während der Sporenbildung?**
  1. Der Pilz ist verwundbar, z. B. durch Licht oder Trockenheit
  2. Der Spieler muss die Bedingungen halten (z. B. Feuchtigkeit)
  3. Reine Animation

## C3. Umweltfaktoren

- **Negativ:** Licht, Trockenheit
- **Positiv:** Schatten, Feuchtigkeit, Nahrung

**Auswirkungen:** Heute gibt es nur die Gefahrenzone.

- **F113 – Was ist die Gefahrenzone künftig?**
  1. Sie wird zu Licht
  2. Sie bleibt als eigener Typ
- **F114 – Wie wirken die Faktoren?** Vorschlag **[V]**:
  - Licht: Energiekosten pro Tick
  - Trockenheit: Biomasseverlust
  - Schatten: weniger Grundverbrauch
  - Feuchtigkeit: schnelleres Wachstum oder billigere Umwandlung
- **F115 – Sind die Faktoren statisch oder veränderlich?** Beispiele: wanderndes Licht, Tag-Nacht-Wechsel, Schalter schaltet Licht (siehe C5).
- **F116 – Wie werden die Faktoren dargestellt?** Möglich sind Farben, Muster oder Symbole; wichtig sind Lesbarkeit und Farbenblindheit.

## C4. Lenkung neu

### C4.1 Locken als Pheromonwolke

- Das Locken wird eine **Pheromonwolke mit Radius**.
- Der Pilz muss **in Reichweite** sein, um sie wahrzunehmen und ihr zu folgen.

**Auswirkungen:** Heute wirkt der Lockpunkt über die ganze Karte, auch durch den Nebel. Künftig muss der Spieler die Wolke dicht an den Pilz setzen und ihn Schritt für Schritt führen.

- **F117 – Wie groß ist der Radius?** Ist er fest oder per Bonus veränderbar?
- **F118 – Gilt der Radius als Weg um Wände oder als Luftlinie?**
- **F119 – Bleibt es bei 1 Wolke, oder gibt es mehrere?** Verfliegt die Wolke mit der Zeit?

### C4.2 Ankern

- Der Pilz bleibt auf diesem Feld und hält die Verbindung aufrecht.
- **F120 – Wovor schützt ein Anker?** Vor Abbau, Wandern, Verjagen, Hunger? Ist die Zahl der Anker begrenzt?

### C4.3 Bedienung: Setzen und Löschen

- **Setzen** einer Fähigkeit: **punktgenau**.
- **Löschen:** grobe Nähe reicht („Wurstfinger“).
- **F121 – Wie groß ist der Fangradius beim Löschen?** Vorschlag **[V]**: 2 Felder oder ein fester Bildschirmabstand von etwa 40 px.

### C4.4 Weniger Selbstausbreitung

- Der Pilz soll sich weniger stark selbstständig ausbreiten.
- **F122 – Wie stark?** Heute: 1 Feld alle 2 Ticks ohne Lockpunkt.
  1. 1 Feld alle 4 Ticks
  2. Gar nicht ohne Wolke
  3. Über die schaltbare Eigenschaft „Expansionsdrang“ steuern (C7)

## C5. Rätsel-Elemente

- **Brücken bauen:** zwei Orte verbinden wie einen Stromkreis.
- **Gegenstände suchen:** z. B. Schlüssel, eventuell als Spezialnahrung.
- **Schalter bedienen:** einen Ort einmal erreichen, dann zurückziehen.
- **Rätsel:** z. B. „Schalter A drücken und B nicht“, eine Reihenfolge einhalten, Schattenwege.

**Auswirkungen:** Es braucht neue Feldtypen (Schalter, Tür bzw. veränderliche Wand, Gegenstand, Anschlusspunkte für Brücken), Level-Logik und einen Editor oder Generator, der Rätsel lösbar erzeugt.

- **F123 – Was bewirkt eine fertige Brücke?**
  1. Sie öffnet etwas (z. B. eine Tür), solange die Verbindung steht
  2. Sie ist ein Levelziel
  3. Sie lässt Energie zwischen zwei Netzteilen fließen
- **F124 – Was bewirken Schalter?** Tür öffnen, Licht aus, Wasser an? Wirken sie dauerhaft oder nur, solange besetzt?
- **F125 – Was tut ein Schlüssel?** Muss er zur Basis transportiert werden oder reicht Besetzen? Ist er als Spezialnahrung auch Energie?
- **F126 – Was ist ein Schattenweg?** Ein Weg, der nur im Schatten gefahrlos ist (Licht ringsum, siehe C3)?
- **F127 – Werden Rätsel-Level von Hand gebaut, oder soll der Generator Rätsel erzeugen?** Das Zweite ist deutlich aufwendiger.

## C6. Boni und Eigenschaften

- **Einmalige Boni:** z. B. Nahrungsboost
- **Dauerhafte Boni:** schnelleres Wachstum, effizientere oder schnellere Nahrungsumwandlung, Wachstumsboni
- **Schaltbare Eigenschaften:** z. B. Expansionsdrang

**Auswirkungen:** Die Happen sind heute ein einmaliger Bonus. Fast alle Effekte entsprechen Parametern, die es schon gibt.

- **F128 – Woher kommen Boni?** Levelbelohnung, Fundstücke auf der Karte, Sporenzahl, Genetik?
- **F129 – Wie wird ein dauerhafter Bonus behandelt?** Gilt er für die ganze Kampagne, und kann man ihn verlieren?
- **F130 – Wie wird die schaltbare Eigenschaft bedient?** Schalter, Regler oder Stufen? Kostet das Umschalten etwas?

## C7. Simulationsmodell: „Slime-Mold-Algorithmus“ (Jeff Jones)

- Das Modell von Jeff Jones (2010) ist **agentenbasiert**. Tausende Partikel bewegen sich frei, hinterlassen eine Spur und tasten mit drei Sensoren vor sich (links, Mitte, rechts) nach der stärksten Spur. Die Spur diffundiert und zerfällt. Nahrung gibt Lockstoff ab.
- Daraus entstehen von selbst die typischen Netze, die sich verdicken und optimieren.

**Auswirkungen:** Der Ist-Stand ist ein **Feldmodell** auf Hexfeldern mit Biomasse und Energie je Feld. Das Jones-Modell ist kontinuierlich und hat kein Energiemodell.

- **F131 – Wie wird das Jones-Modell eingesetzt?**
  1. **Nur als Optik:** Partikel zeichnen das Netz organisch über das bestehende Feldmodell. Die Regeln bleiben, und das Spiel sieht lebendiger aus.
  2. **Als Wachstumsmodell:** Die Partikel bestimmen, wo das Netz wächst. Energie, Biomasse und Lenkung werden darauf übertragen. Das ist ein großer Umbau.
  3. **Vollständiger Ersatz** des Feldmodells. Das wäre ein Neubau.
- **Hinweis:** Auf dem Handy sind viele tausend Partikel nur mit WebGL flüssig darstellbar. Das betrifft die Technik in B2.

## C8. Vorgeschlagene Reihenfolge [V]

1. Architektur (B2, Schritte 1–2), damit neue Mechaniken in einer sauberen Engine landen
2. Ressourcenkette (C2) und Umweltfaktoren (C3), weil sie die Grundlage vieler Rätsel und Boni sind
3. Lenkung neu (C4)
4. Rätsel-Elemente (C5) in handgebauten Leveln
5. Lebenszyklus (C1)
6. Boni (C6)
7. Jones-Modell, zuerst als Optik (C7, Option 1)
8. Generator (B2, Schritt 3)

---

# Teil D – Bekannte Probleme und Abweichungen

## D1. Balance Version 8: zu leicht

- Mit „mittel“ ≈ 15 000 E stecken in den Leveln 50 000–120 000 E in mittleren Vorkommen, das große Vorkommen (30 000 E) wird überflüssig.
- Level 1, 2 und 4 werden **ohne Lenkung** gewonnen, nach 444–642 Ticks.
- In Level 1 zählt Vorkommen J (6 Felder) ebenfalls als „groß“.
- Empfehlung zum Testen: im Debug-Menü `foodMid` = 1500.
- Zum Vergleich Version 6, als „mittel“ noch klein war: Jedes Level war nur mit Lenkung zum großen Vorkommen gewinnbar, nach 900–1800 Ticks.

## D2. Abweichungen zwischen Spezifikation und Code

| Punkt | Spezifikation | Code (Version 8) |
|---|---|---|
| Schleimspur | bleibt bis zum Spielende | verblasst nach 50 Ticks (`trailTicks`) |
| Sichtweite | Parameter `sight` im Debug-Menü | wirkungslos, fest 1 Feld |

## D3. Spieldauer

- Gewinnbare Level dauern 900–2000 Ticks, also 3–7 Minuten bei Tempo 5 und ein Viertel davon bei Tempo 20.
- Für das Handy ist das möglicherweise zu lang. Rückmeldung der Tester abwarten.

---

# Teil E – Übergabe

## E1. Dateien (Stand Version 8)

| Datei | Inhalt |
|---|---|
| `schleimpilz.html` | Spiel, alle 9 Level, Debug-Menü |
| `Schleimpilz-Spiel_Konzept.md` | diese Spezifikation |
| `Schleimpilz_Kurzanleitung.md` / `.svg` | Anleitung für Tester mit Feedback-Fragen |
| `level*_karte.png`, `level4-9_uebersicht.png` | Karten ohne Nebel |

## E2. Werkzeuge, die im neuen Chat neu gebaut werden müssen

Folgende Skripte haben in der alten Session existiert und sind **nicht** mitgeliefert:

- **Test-Spieler:** Node.js-Skript. Es lädt den Simulationsblock aus `schleimpilz.html` (zwischen `==SIM-START==` und `==SIM-END==`) und setzt den Lockpunkt jeweils 3 Felder vor den Pilz, entlang des kürzesten Weges zum nächsten Ziel. Es misst Sieg/Niederlage, Ticks und den höchsten Energiestand der Basis.
- **Kartengenerator:** Labyrinth per Tiefensuche auf einem Grobraster (Gänge 3 breit, Wände 2 dick, fester Seed). Dazu Sonderformen (Freifläche, Spirale, Kammern, Minenfeld, Schädel-Symbol) und Nahrungsplatzierung entlang des Weges zum großen Vorkommen.
- **Kartenvorschau:** Rendert eine Karte ohne Nebel als PNG (Playwright).

## E3. Arbeitsweise mit dem Auftraggeber

- Vorgehen erst abstimmen, mit der Umsetzung erst nach Freigabe beginnen.
- Keine Annahmen treffen; offene Punkte als nummerierte Fragen mit Optionen stellen.
- Dateien erst nach Freigabe erstellen; Markdown bevorzugt.
- Sachlich und konstruktiv; Fehler und Widersprüche offen ansprechen.
- Balance-Änderungen mit dem Test-Spieler prüfen und mit Zahlen berichten.
