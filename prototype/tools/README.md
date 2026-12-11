# Werkzeuge

Node.js-Skripte, mit denen die Level entworfen und die Balance geprüft wurden. Es sind Arbeitsstände, keine fertigen Programme. Sie werden aus diesem Ordner gestartet (`cd tools`).

| Skript | Zweck |
|---|---|
| `sim.js` | lädt den Simulationsblock (`==SIM-START==` … `==SIM-END==`) aus `../schleimpilz.html`, damit er ohne Browser läuft |
| `way.js` | **Test-Spieler**: lockt den Pilz über Wegpunkte entlang des kürzesten Weges zu einer Folge von Vorkommen und misst Sieg, Ticks und die höchste Energie der Basis |
| `genmap.js`, `checkmap.js` | Labyrinth-Generator für Level 1 und Prüfung der Regeln (Gänge ≥ 3 Felder, Freiflächen ≤ 10 × 10) |
| `genlv.js`, `fixlv.js`, `placelv.js` | Karten, Nachbearbeitung und Nahrungsplatzierung für Level 2 und 3 |
| `genmore.js`, `placemore.js` | Karten und Nahrung für Level 4–9 |
| `preview2.js` | rendert eine Karte ohne Nebel als PNG (Playwright) |

## Test-Spieler

```bash
cd tools
# Level 2 (Index 1), Lockpunkt 3 Felder voraus, Reihenfolge der Vorkommen:
LV=1 STEP=3 node way.js '[[{}, ["Z","I","A","Y","B","C","L","G"]]]'
# Parameter überschreiben, z. B. ein anderes Sporenziel:
LV=1 STEP=3 node way.js '[[{"sporeE":6000}, ["Z","I","G"]]]'
```

| Umgebungsvariable | Wirkung |
|---|---|
| `LV` | Level-Index (0–8) |
| `STEP` | wie viele Felder der Lockpunkt vor dem Pilz liegt |
| `MAXT` | Höchstzahl an Ticks (Standard 2500) |
| `SAFE=1` | Wegpunkte meiden Gefahrenzonen |
| `AUTO='{…}'` | drei Läufe automatisch: mit dem großen Vorkommen, ohne es, ohne Lenkung |
| `V=1` | Verlauf alle 20 Ticks ausgeben |

## Hinweis

Die Generator-Skripte lesen und schreiben Zwischendateien (`levels_*.json`) im selben Ordner. Ihre Ergebnisse wurden von Hand in `schleimpilz.html` übernommen. Für die geplante Trennung von Engine und Leveln (siehe Spezifikation, Teil B) sollen sie zu einem Generator zusammengeführt werden.
