# Schleimpilz – Konzept v2: Entscheidungen

Stand: 2026-12-11 (7. Fassung) · Überarbeitung des Konzepts für den Neubau in Godot · **Übergabedokument für die Weiterarbeit in einem neuen Chat (siehe Abschnitt 14)**

Dieses Dokument hält die Entscheidungen der Konzept-Überarbeitung fest. Es ergänzt `Schleimpilz-Spiel_Konzept.md` (Version 9) und ersetzt dort, wo es widerspricht. Die Fragenummern setzen die Zählung fort (F103 ff.).

**Kennzeichnung:** **[V]** = Vorschlag von Claude, nicht ausdrücklich freigegeben.

---

## 1. Projekt und Technik

| Nr. | Entscheidung |
|---|---|
| F1 | Kein 1:1-Port des Prototyps. Die HTML-Datei war eine Konzeptprüfung. Erst wird das Konzept überarbeitet, dann wird neu gebaut. |
| F2 | Engine: **Godot 4**, aktuelle stabile Version (Stand Recherche: 4.7.x), Variante „Standard“ (nicht .NET). Renderer „Compatibility“ (mit F183 freigegeben). Die Einrichtung beim Auftraggeber ist **noch nicht erledigt**. |
| F3 | Sprache: **GDScript** |
| F4 | Zielplattform: **Android** |
| R2/R3 | Entwicklungsrechner: Windows. Ein Android-Handy zum Testen ist vorhanden. |
| F5, R4 | **Hybrid:** Gelände (Boden, Wände, Helligkeit, Feuchte) als Daten im **TileMapLayer**; darüber eine **eigene Ebene** für Pilz und Partikel; darüber der Nebel. Weil die Hexfelder unsichtbar sein sollen (F182), dient der TileMapLayer voraussichtlich nur als Datenträger bzw. Editor; das Gelände bekommt eine eigene, weiche Grafik (bei der Grafik zu klären). |
| F6 | Grafikstil siehe Abschnitt 11 |
| F7 | Die JS-Werkzeuge bleiben als Archiv. Ein neuer Test-Spieler entsteht in GDScript (headless), sobald die neuen Regeln feststehen. |
| F8 | Der Prototyp liegt in `prototype/` (umgesetzt). |
| F182 | **Raster:** Hexfelder. Die Hexfelder sind **nur Rechengrundlage** und in der Grafik **unsichtbar**. **Feinheit ersetzt durch F196** (Simulationsplan): **4 Felder pro Prototyp-Feld** (2 je Richtung, ≈ 10 000 Felder) statt bisher 10. Gemessen wird vorerst nur am PC (F190). |
| — | **Maßangaben** in diesem Dokument (Reichweiten, Gangbreiten, Ausbreitung pro Tick usw.) gelten in **Prototyp-Feldgrößen** und werden intern umgerechnet. |
| F9 | **Nur Hochformat**, mit einer Hand spielbar, Werkzeuge in Daumenreichweite |
| B1 | Das PWA-Ziel (F94.1) **entfällt**; gebaut wird mit Godot für Android. |
| R5 | Reihenfolge: 1. Konzept · 2. Godot einrichten · 3. Repo umbauen · 4. Simulation · 5. Darstellung/Bedienung · 6. Android-Export. Stand siehe Abschnitt 14. |
| F181 | Die Mutationen im Einzelnen werden erst ausgearbeitet, wenn Test-Level spielbar sind. |
| F183 | Claude legt das Godot-Projekt als Grundgerüst im Repo an (`godot/`); der Auftraggeber holt es mit GitHub Desktop und öffnet es in Godot. |
| F184 | **Plan für die Simulation:** liegt vor und ist **freigegeben** (F206): `Schleimpilz-Simulationsplan.md`. Weitere Entscheidungen F185–F207 stehen dort. |

---

## 2. Lebenszyklus (C1)

### 2.1 Amöben-Stadium

| Nr. | Entscheidung |
|---|---|
| F132 | Kurzes Intro pro Level (unter 1 Minute), danach das Hauptspiel |
| F103 | Lenkung mit denselben Werkzeugen wie später (Locken, Verjagen) |
| F104 | Bakterien sind **bewegliche Nahrung**. |
| F105 | Jede Amöbe passt zu jeder; zwei verschmelzen, sobald sie sich treffen. |
| F133 | Fressen erhöht die **Startbiomasse** des Plasmodiums. |

### 2.2 Plasmodium-Stadium

| Nr. | Entscheidung |
|---|---|
| F106 | **Keine Basis.** Das ganze Netz ist der Organismus. Der Startpunkt ist der Verschmelzungsort. |
| F136 | Der Nachschub fließt dorthin, wo Bedarf ist (Wachstumsfront, hungrige Felder, Verdickung). |
| F137 | Adern mit Durchfluss werden nicht abgebaut. |
| F138, F154 | Zerreißt das Netz, ist der **größte Teil** der Hauptteil. Kleinere Teile wachsen zu ihm zurück. |
| F134, F143, F149 | **Niederlage:** Stirbt der Hauptteil, ist das Level verloren, auch wenn noch Reste leben. |
| F135 | Kein Sklerotium-Stadium |

### 2.3 Fruchtkörper-Stadium (Levelende)

| Nr. | Entscheidung |
|---|---|
| F107, F139 | Gefruchtet wird in einer **Lichtzone** (helle Felder). |
| F140 | Dazu muss der Pilz dort eine **Mindestmenge Biomasse** sammeln. |
| F165 | **Fruchtung vorbereiten:** Der Spieler tippt einen Knopf; ab dann ist Licht neutral und Nahrung lockt weniger. Zusätzlich gibt es den **natürlichen Hunger**, der von allein eintritt, wenn der Pilz eine Weile keine Nahrung aufgenommen hat (B2). |
| F166 | „Fruchtung vorbereiten“ ist **endgültig** und nicht rücknehmbar. |
| F222 | Der natürliche Hunger zählt die Zeit **ohne Aufnahme von außen** (Vorkommen, Happen, Bakterium). |
| B3 | Der natürliche Hunger endet, sobald der Pilz wieder Nahrung aufnimmt. „Fruchtung vorbereiten“ bleibt endgültig. |
| F155 | Bei Hunger bzw. nach dem Vorbereiten wird Licht **neutral** (nicht anziehend). Der Spieler lenkt den Pilz ins Licht und bestimmt so, wann das Level endet. |
| F221 | „Licht neutral“ heißt: Der Pilz meidet Licht nicht mehr, und Licht kostet keine zusätzliche Energie. |
| F164 | Ist genug Biomasse im Licht, wird der Knopf **„Fruchten“** aktiv. Der Spieler löst selbst aus. |
| F223 | „Fruchten“ ist nur bei Hunger oder nach „Fruchtung vorbereiten“ aktiv (und genug Biomasse im Licht). |
| F224 | Biomasse im Licht zählt nur im **Hauptteil**. |
| F112 | Während der Sporenbildung muss der Spieler die Bedingungen halten (genug Biomasse im Licht). |
| F148 | ~~Die Dauer der Sporenbildung hängt von der Biomasse ab.~~ **Ersetzt durch F203** (Simulationsplan): feste Dauer (Startwert 10 s); die Sporenzahl richtet sich nach der Biomasse im Licht am Ende. Bei zu wenig Biomasse im Licht pausiert die Zeit (F200, F204). |

**Ablauf am Levelende:**

1. „Fruchtung vorbereiten“ tippen (oder natürlicher Hunger)
2. Pilz ins Licht lenken
3. Ist genug Biomasse im Licht, wird „Fruchten“ aktiv
4. „Fruchten“ tippen; Sporenbildung läuft, Bedingungen halten

### 2.4 Sporen und Wertung

| Nr. | Entscheidung |
|---|---|
| F141, F144 | Die Zahl der Sporen richtet sich nach der **Biomasse in der Lichtzone**. |
| F142 | Unter einer Mindestmenge an Sporen gilt das Level als nicht geschafft. |
| F145 | **3 Sterne.** Die Schwellen werden per Balance-Test ermittelt. |
| F108 | Sporen sind **Wertung** (Sterne) und **Währung für Boni** (C6). |

---

## 3. Nahrung und Ressourcen (C2)

| Nr. | Entscheidung |
|---|---|
| — | Werte je Feld: **Nahrung (N)**, **Energie (E)**, **Biomasse (B)** |
| F109 | Verdaut wird in **jedem Pilzfeld**, das Nahrung trägt. |
| F110, F150 | **Nur Nahrung fließt** durch das Netz. Energie bleibt im Feld, in dem sie entsteht. |
| F150 | **Recycling** wandelt Biomasse in **Nahrung** zurück. So kann auch abgebautes Material wandern. Es gibt nur einen Strom. |
| F146 | Recycling hat einen festen Verlust (z. B. 1 B → 0,8 N; Wert per Balance). |
| — | Kette: **N → E → B → (Recycling) → N** |
| F147 | Nahrungsarten: **feste Vorkommen** und **bewegliche Bakterien** |
| F225 | Bakterien ziehen **zufällig** auf freie Felder (nie auf Pilz oder Wand). |
| F226 | „Rundherum umgeben“ heißt: Das Bakterium kann **nirgends mehr hin** (Nachbarfelder nur Pilz oder Wand). |
| F227 | Bakterien riechen **schwach** (wie ein Vorkommen aus 1 grobem Feld), der Geruch zieht mit. |
| F151 | Ein Bakterium wird gefressen, wenn es **rundherum von Pilz umgeben** ist. |
| F158 | Jedes **neue Feld kostet Biomasse**. Ohne Nahrung wandert der Pilz: hinten abbauen (Recycling), vorne aufbauen. |

---

## 4. Modifikator-System (Kernelement)

Alle Raten folgen demselben Schema. Es ist ein Kernelement des Spiels (Vorbild: Europa Universalis).

| Nr. | Entscheidung |
|---|---|
| F160 | Diese **sechs Raten** haben je einen festen Basiswert und Boni: **Verdauung** (N → E), **Umwandlung** (E → B), **Ausbreitung** (neue Felder), **Recycling** (B → N), **Transport** (Fluss der Nahrung), **Grundverbrauch** |
| F159 | **Verrechnung:** Alle Boni beziehen sich auf den Basiswert, werden addiert und einmal angewendet: `Ergebnis = Basis + Basis × (Summe der Boni)`. Beispiel: Basis 10, +50 %, +20 % → 17 |
| F163 | **Untergrenze:** Jede Rate beträgt mindestens **10 % ihres Basiswerts** (Wert per Balance; Ausnahmen je Rate später möglich). |
| F111, F161 | Verdauung und Umwandlung sind **je Feld gleich**, unabhängig von der Dicke. |
| — | Der **Transport** hängt von der Dicke (Biomasse) ab. Dicke Adern transportieren mehr, verdauen aber nicht mehr. |
| F180a | Der **Grundverbrauch** richtet sich nach der **Biomasse** (doppelt so dick = doppelt so teuer). Jedes Feld hat mindestens 1 B und kostet damit immer etwas. |
| F180b | Das **Recycling** ist **je Feld gleich** (z. B. 1 B pro Tick). Eine dicke Ader aufzugeben dauert entsprechend lange. |
| F158 | Die Ausbreitungsrate ist eine **Höchstgeschwindigkeit**. Fehlt Biomasse, steht die Front still. |
| — | Quellen der Boni: Gelände (Helligkeit, Feuchte), Boni aus C6, spätere Effekte |
| C4 | Auch die **Werkzeugwerte** folgen dem Schema: Reichweite, Anzahl und Dauer der Lock- und Abschreckwolke, Anzahl der Anker (siehe Abschnitt 6) |

**Folge für die Oberfläche:** Der Spieler muss sehen können, wie sich eine Rate zusammensetzt, z. B. „Basis 10, dunkel +50 %, Bonus +20 %“, ähnlich den Tooltips in Europa Universalis.

---

## 5. Umwelt (C3)

### 5.1 Geländemodell

Jedes begehbare Feld hat **zwei Werte** mit je drei Stufen:

| Achse | Stufen |
|---|---|
| Helligkeit | hell · normal · dunkel |
| Feuchte | trocken · normal · nass |

- „Normal/normal“ ist neutraler Boden.
- Die Achsen lassen sich kombinieren (z. B. hell und nass). Je Achse gilt immer nur eine Stufe (F152).
- Schattenwege sind dunkle Gänge durch helle Flächen.
- Dazu kommen weiterhin Wände, Nahrung und Nebel.

### 5.2 Wirkungen

| Stufe | Nr. | Wirkung |
|---|---|---|
| hell | F113, F114a | Ersetzt die bisherige Gefahrenzone. Der Pilz **meidet** helle Felder. Ist er dort, kostet es zusätzlich Energie. Hell ist zum Fruchten nötig. |
| dunkel | F114c, F162 | **Bonus auf die Umwandlung** (E → B). Der Pilz wächst von sich aus **lieber** ins Dunkle (schwächer als zu Nahrung). |
| trocken | F114b, F156 | Der Pilz wächst **nur gelockt** hinein. Dort verliert er Biomasse. |
| nass | F114d | **Bonus auf Transport und Ausbreitung** |
| normal | — | keine Wirkung |

**Hinweis:** Die Wachstumsrichtung (Meiden von hell, Vorliebe für dunkel, Geruch, Lockwolke) wird seit F179 einheitlich über die Partikelspur umgesetzt (Abschnitt 9). Die Wirkungen bleiben gleich.

### 5.3 Weitere Regeln

| Nr. | Entscheidung |
|---|---|
| F115 | Helligkeit und Feuchte sind **fest je Level**. |
| F153 | Im Nebel sind Helligkeit und Feuchte **grob sichtbar** (verschwommen); genau erst, wenn der Pilz in der Nähe ist. |

---

## 6. Lenkung (C4)

### 6.1 Lockwolke

| Nr. | Entscheidung |
|---|---|
| F117 | Reichweite: **Basiswert 6 Felder**, durch Boni erhöhbar |
| F118 | Die Reichweite wird als **Weg um Wände** gemessen; die Wolke breitet sich wie Geruch nur durch offene Gänge aus (dieselbe Regel wie beim Nahrungsgeruch). Dass sie dabei verborgene Wände verrät, ist gewollt. |
| F119a | Anzahl: **Basiswert 1**, weitere über Boni |
| F119b | Die Wolke **verfliegt langsam**; die Dauer ist ein Basiswert mit Boni. |
| — | Nur Pilzteile in Reichweite nehmen die Wolke wahr und folgen ihr. |

### 6.2 Abschreckwolke (ersetzt Verjagen)

| Nr. | Entscheidung |
|---|---|
| F168 | Verjagen wird zur **Abschreckwolke**, dem Gegenstück zur Lockwolke: Ausbreitung durch offene Gänge, verfliegt mit der Zeit. |
| F168b | **Gleiche Basiswerte wie die Lockwolke:** Reichweite 6, Anzahl 1, gleiche Dauer, jeweils mit Boni |
| F120a | Anker schützen vor der Abschreckwolke. |

### 6.3 Anker

| Nr. | Entscheidung |
|---|---|
| F120a | Ein Anker schützt vor **Abbau, Wandern, Abschrecken und Hunger**. Zweck: Brücken für Rätsel-Level (C5). |
| F120b | ~~Der Anker hält **sein Feld**. Der Pilz hält **immer eine Verbindung** vom Hauptteil dorthin, lässt sie nicht abreißen und baut sie nicht ab. Die Verbindung darf auf minimale Dicke schrumpfen; ihr Weg ist nicht festgelegt, der Pilz darf weiter wandern.~~ **Ersetzt durch F216** (Simulationsplan): Der Anker hält nur sein Feld; reißt das Netz, ist der Teil mit dem Anker der Hauptteil. |
| F120c | Anzahl: **Basiswert 1**, weitere über Boni |

### 6.4 Expansionsdrang

| Nr. | Entscheidung |
|---|---|
| F122 | Wie stark sich der Pilz ohne Wolke ausbreitet, stellt der Spieler über die Eigenschaft **Expansionsdrang** ein. |
| F130a | **3 Stufen** mit Gegenwirkung: niedrig = weniger Ausbreitung ohne Wolke und weniger Grundverbrauch (der Pilz verdickt eher); mittel = neutral; hoch = mehr Ausbreitung und mehr Grundverbrauch. Prozentwerte per Balance |
| F130b | Nach dem Umschalten wirkt die neue Stufe erst nach einer **Übergangszeit** (z. B. 20 Ticks, Balance-Wert). |

### 6.5 Happen

| Nr. | Entscheidung |
|---|---|
| F169 | Happen sind **kein Standardwerkzeug** mehr, sondern ein **einmaliger Bonus**, der sich aufbraucht. Sie kommen als Bonus-Fundstücke auf der Karte vor (F125b). |

### 6.6 Bedienung

| Nr. | Entscheidung |
|---|---|
| C4.3 | **Setzen** punktgenau |
| F121 | **Löschen** per Tipp innerhalb einer **Fingerkuppe** (ca. 40 px, Wert anpassbar), unabhängig vom Zoom |

---

## 7. Rätsel-Elemente (C5)

### 7.1 Steg

| Nr. | Entscheidung |
|---|---|
| F123 | Kern einer Brücke ist der **Nahrungsfluss zwischen getrennten Bereichen**; dazu kommen Türen (7.2). |
| F171 | Ein Steg ist ein **normaler schmaler Gang** ohne neue Regel, z. B. ein dunkler Gang durch helles Gelände. |
| — | Typischer Ablauf: Der Pilz wächst über den Steg in einen neuen Bereich, ein Anker hält die Verbindung, der Rest sucht weiter und schickt Nahrung hinüber; später zieht der Pilz um. |

### 7.2 Tür und Stromkreis

| Nr. | Entscheidung |
|---|---|
| F172 | Eine Tür ist eine Wand, die sich öffnen kann. Sie ist **offen, solange der Pilz zwei Anschlusspunkte A und B durchgehend verbindet** (Stromkreis). |
| F173 | Wird der Stromkreis unterbrochen, **schließt die Tür sofort** und trennt den Pilz. Abgetrennte Teile leben weiter und können nach erneutem Öffnen wieder angeschlossen werden (F138). Ist der abgetrennte Teil größer, wird er zum Hauptteil (F154). |
| F219 | Zwei Türarten: **Stromkreis-Tür** (A und B, nur der Pilz) und **Schalter-Tür** (nur Schalter, dauerhaft). Details im Simulationsplan. |
| B4 | Die Biomasse der Felder direkt in der Tür geht an die **Nachbarfelder** über und nicht verloren. |

### 7.3 Schalter

| Nr. | Entscheidung |
|---|---|
| F124 | Es gibt **einfache Schalter**, die dauerhaft schalten. Mit der Abschreckwolke hält man den Pilz von falschen Schaltern fern (z. B. „A drücken, B nicht“, Reihenfolgen). |
| F124c | Ein Schalter löst aus, wenn der Pilz das Feld **berührt und wieder verlassen** hat (hinlocken, wegjagen). |
| F220 | Schalter wirken **einmalig** mit fester Wirkung („öffnen“ oder „schließen“), danach verbraucht. |
| F124b | Schalter öffnen bzw. schließen vorerst **nur Türen**. Das Gelände bleibt fest (F115). |

### 7.4 Gegenstände

| Nr. | Entscheidung |
|---|---|
| F125 | Langfristig: **Bonus-Fundstücke** zum Einsammeln; **Schlüssel**, die über Adern ab einer Mindestdicke transportiert werden; **Spezialnahrung**, die kontinuierlich von A nach B geleitet wird, bis ein Bereich gefüllt ist |
| F125b | In der ersten Version nur **Bonus-Fundstücke** (z. B. Happen) |

### 7.5 Weitere Punkte

| Nr. | Entscheidung |
|---|---|
| F126 | Schattenwege sind über das Geländemodell gelöst (dunkle Gänge durch helle Flächen). |
| F127 | **Alle Level werden generiert**, auch Rätsel-Level, und automatisch auf Lösbarkeit geprüft (vgl. F95.1). Der Test-Spieler muss dafür alle Werkzeuge beherrschen. |
| F174 | Vor dem Generator gibt es **Test-Level von Hand**, um das Konzept zu prüfen und nachzuschärfen. Sie werden nicht ausgeliefert. Der Generator baut danach darauf auf. |

---

## 8. Boni und Mutationen (C6)

| Nr. | Entscheidung |
|---|---|
| F128 | Sporen kauft man **dauerhafte Boni** in einem **Fähigkeitenbaum**, dargestellt als **genetische Veränderung** (Mutationen). |
| — | **Einmalige Boni** gibt es nur über **Fundstücke** auf der Karte (z. B. Happen, F125b). |
| F176 | Jede Mutation bringt Vorteile und **darf auch Nachteile** haben. Die einzelnen Mutationen werden noch ausgearbeitet. |
| F129 | Mutationen sind **endgültig** und gelten für die ganze Kampagne. |
| F177 | Jedes Level gibt **nur einmal** Sporen; Wiederholen bringt keine weiteren. Die Gesamtzahl der Sporen ist damit begrenzt; Sternschwellen und Mutationspreise müssen das berücksichtigen. |
| F130 | Schaltbare Eigenschaft: Expansionsdrang (Abschnitt 6.4) |

---

## 9. Partikelmodell (C7, Jones)

| Nr. | Entscheidung |
|---|---|
| F131 | Das Jones-Modell ist **Teil der Wachstumslogik**, die Felder behalten aber die Kontrolle. Ziel: natürliches Verhalten, aber beherrschbar; das Spiel ist keine Simulation, es hat Einflüsse einer Simulation. |
| — | **Die Felder sind die Wahrheit:** Wo Pilz ist, wie dick er ist und ob ein Stromkreis geschlossen ist, steht in den Feldern. |
| — | **Partikel** laufen darunter und hinterlassen eine **Spur**. Wächst der Pilz, wählt er bevorzugt Nachbarfelder mit starker Spur. So entstehen natürliche Netze. |
| — | Die Partikel dienen **zugleich als Optik**. |
| F179 | **Alle Richtungseinflüsse laufen über die Spur:** Nahrung, Dunkelheit und Lockwolke **verstärken** sie, Licht und Abschreckwolke **schwächen** sie. Die Stärke jedes Einflusses ist ein Basiswert mit Boni. |
| — | Ausnahmen bleiben feste Regeln: Ins Trockene wächst der Pilz nur gelockt (F156). Anker halten unabhängig von der Spur (F120). |
| — | **Technik [V]:** Die Partikel müssen bei gleichem Seed immer gleich laufen (nötig für Generator und Test-Spieler). Deshalb laufen sie auf dem Prozessor mit festem Seed und in begrenzter Zahl (Hunderte bis wenige Tausend). Zusätzliche reine Optik-Partikel sind möglich. Wie viele auf dem Handy flüssig laufen, muss ein Test zeigen. |

---

## 10. Rahmen: Kampagne und Versionen

| Nr. | Entscheidung |
|---|---|
| F99 | **Mehrere Level gleichzeitig offen** (z. B. 3, Balance-Wert). Wer festhängt, spielt ein anderes und kommt mit mehr Mutationen zurück. |
| F100 | Ein Paket bzw. **Kapitel** hat **10 Level**. Jedes Kapitel führt ein neues Element ein (z. B. Gelände, dann Anker, dann Türen). |
| F101 | Android und zusätzlich eine **Windows-Version für Tester**: Hochformat-Fenster, Bedienung mit Maus (Tippen = Klicken, Zoomen = Mausrad) |
| F102 | **Debug-Menü nur in der Test-Version** (Test-Build für Windows und Android), nicht in der veröffentlichten App |
| F98 | Hosting entfällt mit der PWA (B1). |

---

## 11. Gestaltung

| Nr. | Entscheidung |
|---|---|
| F6 | **Organisch-stilisiert:** dunkler Waldboden, darauf ein leuchtend gelbes, lebendiges Netz aus den Partikeln; Wirkung „unter der Lupe“. Vorbild sind **reale Schleimpilz-Netze** (*Physarum*). |
| F116 | Zwei getrennte Bildmittel: **Helligkeit als Licht** (helle Felder im Lichtkegel, dunkle abgedunkelt), **Feuchte als Oberfläche** (trocken: Risse, matt; nass: Glanz, Tropfen). Lesbar auch ohne Farbe. |
| R4 | Ebenen: TileMapLayer (Gelände) · Pilz und Partikel · Nebel (siehe F5) |

---

## 12. Für später vorgemerkt

- eigener Gefahrentyp neben Licht (z. B. Gift, Salz) (F113)
- wanderndes Licht bzw. wandernder Schatten (F115)
- Tag-Nacht-Wechsel (F115)
- **Regen:** trockene Felder werden mit der Zeit nass (F157)
- Gelände durch Schalter änderbar, z. B. **Lichtschalter**, **Wassersprinkler** (F115, F124b)
- **Schlüssel**, transportiert über Adern ab Mindestdicke (F125)
- **Spezialnahrung**, als Leitung von A nach B, bis ein Bereich voll ist (F125)
- Ausnahmen bei der Untergrenze je Rate (F163)

---

## 13. Offene Punkte

### 13.1 Noch nicht besprochen

- **Mutationen im Einzelnen** (F176) – erst, wenn Test-Level spielbar sind (F181)
- Darstellung des Geländes ohne sichtbare Hexfelder (Folge von F182)

### 13.2 Balance-Werte (per Test zu ermitteln)

Basiswerte aller sechs Raten · Höhe der Geländeboni · Energiekosten im Licht · Biomasseverlust im Trockenen · Recycling-Verlust · Mindestbiomasse im Licht · Dauer bis zum natürlichen Hunger · Sternschwellen · Untergrenze der Raten · Dauer der Wolken · Stufenwerte und Übergangszeit des Expansionsdrangs · Stärke der Spur-Einflüsse · Zahl der Partikel · Mutationspreise · Zahl der gleichzeitig offenen Level

---

## 14. Übergabe für den nächsten Chat

### 14.1 Repo

| Punkt | Stand |
|---|---|
| Repo | https://github.com/ChufuXP/Schleimpilz |
| Arbeitszweig | `ccr-ef08d994-y230yg` (alle Ergebnisse dieses Chats liegen dort, noch nicht im Hauptzweig) |
| Aktuelles Konzept | `Schleimpilz-Konzept_v2_Entscheidungen.md` (dieses Dokument) |
| Alte Spezifikation | `Schleimpilz-Spiel_Konzept.md` (Version 9); gilt nur, soweit dieses Dokument nichts anderes festlegt |
| Godot-Projekt | `godot/` – Grundgerüst: `project.godot` (Hochformat 720 × 1280, Compatibility, Maus als Touch), `scenes/main.tscn`, `scripts/main.gd`, Ordner `scripts/sim/`, `scripts/ui/`, `levels/`, `assets/`; Anleitung in `godot/README.md`. **Ungetestet**, weil Godot in der Claude-Umgebung nicht installiert werden konnte (Download von GitHub durch die Netzwerkfreigabe gesperrt). |
| Prototyp | `prototype/` – `schleimpilz.html`, Kurzanleitung, JS-Werkzeuge (laufen weiterhin aus `prototype/tools/`) |

### 14.2 Stand der Reihenfolge (R5)

| Schritt | Stand |
|---|---|
| 1. Konzept | **erledigt** (C1–C7, Rahmen, Gestaltung); offen nur Mutationen im Einzelnen (F181) und Geländegrafik ohne Hexfelder |
| 2. Godot einrichten | **offen beim Auftraggeber:** Godot herunterladen (Standard, nicht .NET), GitHub Desktop installieren, Repo klonen (Zweig `ccr-ef08d994-y230yg`), `godot/project.godot` importieren, mit F5 starten. Erwartet: Hochformat-Fenster mit „Schleimpilz – Grundgerüst“ |
| 3. Repo umbauen | **erledigt** |
| 4. Simulation | Plan **freigegeben** (`Schleimpilz-Simulationsplan.md`, F206). **Nächster Schritt:** Umsetzung ab S1, erst nach Freigabe |
| 5. Darstellung/Bedienung | offen |
| 6. Android-Export | offen (braucht später Java JDK und Android SDK beim Auftraggeber) |

### 14.3 Inhalt des Simulationsplans (F184)

- Aufbau: Simulation in `scripts/sim/` ohne Grafik, headless testbar
- Datenstrukturen: Hexraster (10 Felder pro Prototyp-Feld), je Feld N, E, B, Helligkeit, Feuchte; Spurkarte für die Partikel
- Reihenfolge im Tick (Verdauung, Transport, Umwandlung, Verbrauch, Recycling, Partikel und Spur, Wachstum, Werkzeuge, Türen und Schalter, Prüfungen)
- Modifikator-System als gemeinsamer Baustein
- Determinismus: fester Seed, Partikel auf dem Prozessor
- Leistungsmessung früh (≈ 10 000 Felder nach F196, Partikelzahl)
- erste Test-Level von Hand (F174)
- Test-Spieler (headless) für spätere Balance

### 14.4 Arbeitsweise mit dem Auftraggeber

- Vorgehen erst abstimmen, Umsetzung erst nach Freigabe. Dateien erst nach Freigabe erstellen; Markdown bevorzugt.
- Keine Annahmen treffen; offene Punkte als Fragen stellen.
- **Immer nur eine Frage auf einmal**, mit nummerierten Optionen und einem **Vorschlag** mit Begründung.
- Einfache Sprache, kurzer Kontext zu jeder Frage; bei Bedarf das **natürliche Vorbild** (*Physarum*) erläutern und kennzeichnen, wenn etwas nicht geprüft ist.
- Sachlich und konstruktiv; Fehler, Widersprüche und Folgen von Entscheidungen offen ansprechen.
- Der Auftraggeber ist **Godot-Anfänger**: Schritte in Godot einzeln und genau anleiten.
- Fragenummern fortsetzen ab **F228** (F185–F227 im Simulationsplan).

