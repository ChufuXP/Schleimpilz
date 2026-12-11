# Godot-Projekt Schleimpilz

Grundgerüst für den Neubau. Das Konzept steht in `../Schleimpilz-Konzept_v2_Entscheidungen.md`.

## Ordner

| Ordner | Inhalt |
|---|---|
| `scenes/` | Szenen (`main.tscn` ist die Startszene) |
| `scripts/sim/` | Simulation: reine Regeln ohne Grafik, auch ohne Fenster testbar |
| `scripts/ui/` | Darstellung und Bedienung |
| `tests/` | Tests ohne Fenster (Simulationsplan, Abschnitt 2.2) |
| `levels/` | Level-Daten |
| `assets/` | Grafiken, Schriften, Klänge |

## Einstellungen im Grundgerüst

- Renderer **Compatibility** (läuft auf den meisten Android-Geräten)
- **Hochformat**, Spielfläche 720 × 1280, am PC als Fenster 405 × 720
- Mausklick zählt als Tippen (für die Windows-Version und zum Testen)

## Projekt auf den PC holen und öffnen (Windows)

1. **GitHub Desktop** installieren: [desktop.github.com](https://desktop.github.com) und mit dem GitHub-Konto anmelden.
2. **File → Clone repository** und `ChufuXP/Schleimpilz` auswählen; als Ziel z. B. `C:\Godot\Projekte\` wählen.
3. Oben **Current branch** auf `ccr-ef08d994-y230yg` stellen.
4. **Godot** starten, im Projektmanager **Importieren** wählen und die Datei `godot\project.godot` im geklonten Ordner auswählen.
5. Projekt öffnen und mit **F5** starten. Es sollte ein Hochformat-Fenster mit dem Text „Schleimpilz – Grundgerüst“ erscheinen.

Meldet Godot beim Öffnen eine Warnung oder einen Fehler: Text oder Screenshot an Claude geben.

## Tests ohne Fenster starten (Windows)

Voraussetzung: Godot ist eingerichtet und das Projekt wurde einmal im Editor geöffnet (Schritte oben).

1. Im Godot-Download liegt neben `Godot_v4.7-stable_win64.exe` auch **`Godot_v4.7-stable_win64_console.exe`**. Diese Datei wird gebraucht, weil sie die Ausgabe im Fenster der Eingabeaufforderung zeigt.
2. Im Explorer den geklonten Repo-Ordner öffnen (der Ordner, in dem `godot` liegt).
3. In die Adresszeile des Explorers `cmd` tippen und Enter drücken. Es öffnet sich die Eingabeaufforderung in diesem Ordner.
4. Folgende Zeile eingeben; den Pfad zur Godot-Datei an deinen Speicherort anpassen:

   ```
   "C:\Godot\Godot_v4.7-stable_win64_console.exe" --headless --path godot -s res://tests/run_tests.gd
   ```

5. Erwartet: eine Liste mit `ok` je Test und am Ende `… Tests, bestanden`. Steht dort `FEHLER` oder `fehlgeschlagen`: den Text an Claude geben.
6. **Prüfsumme Windows = Linux (S13):** Der Test `test_checksums.gd` vergleicht die Prüfsummen aller Test-Level mit `tests/pruefsummen.txt` (erzeugt unter Linux). Besteht er unter Windows, rechnet die Simulation auf beiden Systemen gleich.

## Weitere Werkzeuge ohne Fenster

Gleicher Aufruf wie bei den Tests, nur ein anderes Skript:

| Zweck | Ende der Befehlszeile |
|---|---|
| Leistungsmessung (S7; mit `-- C:/Temp/messung.md` zusätzlich als Datei) | `-s res://tests/bench.gd` |
| Vorab-Messung (S2) | `-s res://tests/bench.gd -- vorab` |
| Zustandsbild eines Levels als PNG | `-s res://tests/snapshot.gd -- res://levels/t8_prototyp_level1.txt C:/Temp/t8.png` |
| Befehlsliste abspielen (Ergebnis: `verlauf.csv`, `ergebnis.txt`, `ende.png`) | `-s res://tests/replay.gd -- BEFEHLSLISTE AUSGABEORDNER` |
| Pilz mit Lockwolken zu Zielen führen und Befehlsliste schreiben | `-s res://tests/guide.gd -- LEVEL X,Y;X,Y TICKS AUSGABE [WANN:befehl:wert …]` (WANN = Tick, `Z2` = wenn Ziel 2 erreicht, `Z2+5` = 5 Ticks danach) |
| Referenz-Prüfsummen neu schreiben (nur nach gewollter Änderung der Simulation) | `-s res://tests/checksums.gd` |
| Lösung T6 erzeugen (Beispiel) | `-s res://tests/guide.gd -- res://levels/t6_tuer_schalter.txt "20,6;34,6;52,20" 1600 C:/Temp/t6.txt Z2+5:abschreck:34,6 Z3+10:anker:52,20` |
| Lösung T2 ansehen | `-s res://tests/replay.gd -- res://levels/t2_loesung.txt C:/Temp/t2` |

Eine Befehlsliste ist eine Textdatei, z. B.:

```
level = res://levels/t1_freiflaeche.txt
seed = 1
ticks = 1200
# Tick Befehl Werte …
```
