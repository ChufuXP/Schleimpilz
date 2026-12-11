# Godot-Projekt Schleimpilz

Grundgerüst für den Neubau. Das Konzept steht in `../Schleimpilz-Konzept_v2_Entscheidungen.md`.

## Ordner

| Ordner | Inhalt |
|---|---|
| `scenes/` | Szenen (`main.tscn` ist die Startszene) |
| `scripts/sim/` | Simulation: reine Regeln ohne Grafik, auch ohne Fenster testbar |
| `scripts/ui/` | Darstellung und Bedienung |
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
