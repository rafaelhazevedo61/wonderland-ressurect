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
		if not expected.has(key) or not equal_value(result[key], expected[key]):
			printerr("Mismatch: ", key, " actual=", str(result[key]).left(300), " expected=", str(expected.get(key)).left(300))
			quit(1)
			return
	print("Native map parity OK: ", result["objects"].size(), " placements")
	quit(0)

func equal_value(a: Variant, b: Variant) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return float(a) == float(b)
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size():
			return false
		for key in a:
			if not b.has(key) or not equal_value(a[key], b[key]):
				return false
		return true
	if a is Array and b is Array:
		if a.size() != b.size():
			return false
		for i in range(a.size()):
			if not equal_value(a[i], b[i]):
				return false
		return true
	return typeof(a) == typeof(b) and a == b
