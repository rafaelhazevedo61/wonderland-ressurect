extends SceneTree
const Eve = preload("res://scripts/native/eve_reader.gd")
const Talk = preload("res://scripts/native/talk_catalog.gd")
const Npc = preload("res://scripts/native/npc_catalog.gd")
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3:
		printerr("Usage: -- <legacy root> <map id> <output>")
		quit(1)
		return
	var eve := Eve.new()
	var talk := Talk.new()
	var npc := Npc.new()
	if not eve.open(args[0].path_join("data/Eve.emg")) or not talk.load_table(args[0].path_join("data/Talk.dat")) or not npc.load_table(args[0].path_join("data/Npc.dat")):
		quit(1)
		return
	var id := int(args[1])
	if not eve.maps.has(id):
		quit(1)
		return
	var data := eve.content(id)
	var result := {"map":id,"npc_names":{},"talk_ids":{},"unresolved":[]}
	for entry in data.npcs:
		result.npc_names[str(entry.id)] = npc.entries.get(entry.id,{}).get("name",entry.name)
	for event_id in data.events:
		for branch in data.events[event_id]:
			for session in branch.sessions:
				var tid := -1
				if session.ptr == 1 and session.d1 == 2:
					tid = int(session.d2)
				elif session.ptr == 2 and session.d1 == 1:
					tid = int(session.d3)
				if tid >= 0 and talk.lines.has(tid):
					result.talk_ids[str(tid)] = talk.lines[tid]
				else:
					result.unresolved.append({"event":event_id,"session":session})
	var f := FileAccess.open(args[2],FileAccess.WRITE)
	if f == null:
		quit(1)
		return
	f.store_string(JSON.stringify(result,"  "))
	f.close()
	print("Map ",id," NPCs ",result.npc_names.size()," talks ",result.talk_ids.size()," unresolved ",result.unresolved.size())
	quit()
