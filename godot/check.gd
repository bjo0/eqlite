# Run by scripts/godot-check.sh: asks the Swift rules, loaded into Godot, to play the first three
# scenarios, and prints what they say between two marks.
extends SceneTree

func _init():
	if not ClassDB.class_exists("CountedCore"):
		print("FAILED: Godot did not load the Swift rules")
		quit(1)
		return
	var core = ClassDB.instantiate("CountedCore")
	print("--- rules begin")
	print(core.check(3))
	print("--- rules end")
	quit(0)
