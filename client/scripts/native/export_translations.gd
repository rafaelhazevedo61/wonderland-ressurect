extends SceneTree
const Talk = preload("res://scripts/native/talk_catalog.gd")
const Npc = preload("res://scripts/native/npc_catalog.gd")
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		printerr("Usage: -- <legacy root> <output JSON>")
		quit(1)
		return
	var talk := Talk.new()
	var npc := Npc.new()
	if not talk.load_table(args[0].path_join("data/Talk.dat")) or not npc.load_table(args[0].path_join("data/Npc.dat")):
		printerr("Unable to read legacy tables")
		quit(1)
		return
	var locale = JSON.parse_string(FileAccess.get_file_as_string("res://data/pt_br.json"))
	if not locale is Dictionary:
		locale = {}
	var result := {"npc_names":{},"talk_ids":{}}
	var translated := 0
	for id in npc.entries:
		var original: String = npc.entries[id].name
		var target: String = locale.get("npc_names",{}).get(str(id),"")
		result.npc_names[str(id)] = {"original":original,"pt_br":target}
		if not target.is_empty():
			translated += 1
	for id in talk.lines:
		var original: String = talk.lines[id]
		var target: String = locale.get("talk_ids",{}).get(str(id),"")
		result.talk_ids[str(id)] = {"original":original,"pt_br":target}
		if not target.is_empty():
			translated += 1
	var f := FileAccess.open(args[1],FileAccess.WRITE)
	if f == null:
		printerr("Cannot write output")
		quit(1)
		return
	f.store_string(JSON.stringify(result,"  "))
	f.close()
	print("NPCs: ",npc.entries.size()," | Dialogues: ",talk.lines.size()," | Translated by ID: ",translated)
	quit()
