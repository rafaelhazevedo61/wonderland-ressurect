extends SceneTree
const Reader = preload("res://scripts/native/ground_reader.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		printerr("Usage: -- Ground.MMG expected.json")
		quit(2)
		return
	var result := Reader.new().load_map(args[0], 10003)
	var expected: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
	if result.has("error") or not expected is Dictionary:
		printerr("Invalid input: ", result.get("error", "JSON"))
		quit(1)
		return
	for key in ["width", "height", "cols", "rows", "cells", "backgrounds", "aux", "objects", "remaining_bytes"]:
		if not expected.has(key) or result[key] != expected[key]:
			printerr("Mismatch: ", key)
			quit(1)
			return
	print("Native map parity OK: ", result["objects"].size(), " placements")
	quit(0)
