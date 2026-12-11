extends SceneTree
## Schreibt das Zustandsbild eines Levels als PNG.
## Aufruf: godot --headless --path godot -s res://tests/snapshot.gd -- LEVEL AUSGABE.png
## Beispiel: … -- res://levels/t8_prototyp_level1.txt C:/Temp/t8.png

const LevelLoader := preload("res://scripts/sim/level_loader.gd")
const SnapshotImage := preload("res://tests/snapshot_image.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		print("Aufruf: … -s res://tests/snapshot.gd -- LEVEL AUSGABE.png")
		quit(1)
		return
	var loader := LevelLoader.new()
	if not loader.load_file(args[0]):
		for e in loader.errors:
			print(e)
		quit(1)
		return
	var image := SnapshotImage.render(loader.build_state())
	var err := image.save_png(args[1])
	if err != OK:
		print("Bild nicht gespeichert: " + error_string(err))
		quit(1)
		return
	print("Zustandsbild gespeichert: %s (%d × %d Pixel)" % [args[1], image.get_width(), image.get_height()])
	quit(0)
