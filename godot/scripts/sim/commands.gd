extends RefCounted
## Befehle (`commands`), Simulationsplan Abschnitt 10.1 und 10.2.
##
## Die Simulation nimmt Eingaben nur als Befehle an; die spätere Oberfläche
## nutzt dieselben Befehle wie der Test-Spieler. Jeder Befehl gehört zu einem
## Tick und wird in Schritt 0 dieses Ticks ausgeführt (Plan Abschnitt 4).
## Ungültige Befehle werden mit Grund abgelehnt und als Ereignis gemeldet.
##
## Befehlsliste (Textdatei):
##   level = res://levels/t1_freiflaeche.txt
##   seed  = 1
##   ticks = 3000
##   0     drang hoch
##   120   lock 34,18          (Koordinaten fein)

const StepTools := preload("res://scripts/sim/step_tools.gd")
const StepFruiting := preload("res://scripts/sim/step_fruiting.gd")

## Name → [Zahl der Argumente, Umsetzungsschritt]. Noch nicht umgesetzte Befehle
## werden mit Verweis auf ihren Schritt abgelehnt.
const KNOWN := {
	"lock": [1, "S8"], "lock_weg": [1, "S8"],
	"abschreck": [1, "S8"], "abschreck_weg": [1, "S8"],
	"anker": [1, "S8"], "anker_weg": [1, "S8"],
	"drang": [1, "S8"],
	"vorbereiten": [0, "S11"], "fruchten": [0, "S11"],
}

## Warteschlange: je Eintrag {tick, name, args, line}, nach Tick sortiert.
var queue: Array[Dictionary] = []
var _next := 0
## Ereignisse (Plan 10.3): je Eintrag {tick, text}.
var events: Array[Dictionary] = []

# Kopf einer Befehlsliste
var level_path := ""
var seed_value := 1
var ticks := 0
var errors: PackedStringArray = []


## Liest eine Befehlsliste. Gibt true zurück, wenn sie fehlerfrei ist.
func parse_text(text: String, source_name := "Befehlsliste") -> bool:
	var lines := text.replace("\r\n", "\n").split("\n")
	for n in lines.size():
		var line := lines[n]
		var hash_pos := line.find("#")
		if hash_pos >= 0:
			line = line.substr(0, hash_pos)
		line = line.strip_edges()
		if line.is_empty():
			continue
		if line.contains("="):
			var key := line.get_slice("=", 0).strip_edges()
			var value := line.get_slice("=", 1).strip_edges()
			match key:
				"level":
					level_path = value
				"seed":
					seed_value = value.to_int()
				"ticks":
					ticks = value.to_int()
				_:
					errors.append("%s, Zeile %d: unbekannter Schlüssel „%s“" % [source_name, n + 1, key])
			continue
		var parts := line.split(" ", false)
		if parts.size() < 2 or not parts[0].is_valid_int():
			errors.append("%s, Zeile %d: erwartet „Tick Befehl …“" % [source_name, n + 1])
			continue
		add(parts[0].to_int(), parts[1], parts.slice(2), n + 1)
	if level_path.is_empty():
		errors.append("%s: „level“ fehlt" % source_name)
	return errors.is_empty()


## Fügt einen Befehl für einen Tick hinzu (auch für die Oberfläche).
func add(tick: int, name: String, args: PackedStringArray, line := 0) -> void:
	var entry := {"tick": tick, "name": name, "args": args, "line": line}
	var k := queue.size()
	while k > _next and queue[k - 1]["tick"] > tick:
		k -= 1
	queue.insert(k, entry)


## Führt alle Befehle aus, die zum aktuellen Tick gehören (Schritt 0).
func apply_due(sim) -> void:
	var tick: int = sim.state.tick
	while _next < queue.size() and queue[_next]["tick"] <= tick:
		var cmd: Dictionary = queue[_next]
		_next += 1
		var reason := _check(cmd)
		if reason.is_empty():
			reason = _execute(sim, cmd)
		if not reason.is_empty():
			event(tick, "Befehl abgelehnt: %s %s – %s" % [cmd["name"], " ".join(cmd["args"]), reason])


func event(tick: int, text: String) -> void:
	events.append({"tick": tick, "text": text})


func _check(cmd: Dictionary) -> String:
	if not KNOWN.has(cmd["name"]):
		return "unbekannter Befehl"
	if cmd["args"].size() != KNOWN[cmd["name"]][0]:
		return "falsche Zahl von Angaben"
	return ""


## Führt einen geprüften Befehl aus. Rückgabe: leer = ausgeführt, sonst Grund.
func _execute(sim, cmd: Dictionary) -> String:
	var step: String = KNOWN[cmd["name"]][1]
	if step == "S8" or step == "S11":
		var reason: String
		if step == "S8":
			reason = StepTools.execute(sim, cmd["name"], cmd["args"])
		else:
			reason = StepFruiting.execute(sim, cmd["name"])
		if reason.is_empty():
			event(sim.state.tick, ("Befehl: %s %s" % [cmd["name"], " ".join(cmd["args"])]).strip_edges())
		return reason
	return "noch nicht umgesetzt (%s)" % KNOWN[cmd["name"]][1]
