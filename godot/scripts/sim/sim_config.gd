extends RefCounted
## Startwerte der Simulation (`sim config`), Simulationsplan Abschnitt 5.4.
## Alle Mengen sind Ganzzahlen in Zehntausendsteln (F195): 1 N, E oder B = UNIT.
## Dieser Stand enthält erst die Werte, die Schritt S2 braucht; die Raten
## folgen mit dem Modifikator-System (S3).

## Eine ganze Einheit Nahrung, Energie oder Biomasse (F195).
const UNIT := 10_000

## Rasterfeinheit (F196): feine Felder je Richtung pro grobem Feld.
## 2 je Richtung = 4 feine Felder pro Prototyp-Feld.
const GRID_SCALE := 2

## Start-Energie des Plasmodiums in ganzen E (Version 9: 90 E × 4).
const START_ENERGY := 360

## Zahl der Startfelder: Startfeld und sein Ring (6 Nachbarn).
const START_CELLS := 7
