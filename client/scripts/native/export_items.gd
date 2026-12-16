extends SceneTree
const Catalog = preload("res://scripts/native/item_catalog.gd")
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		printerr("Usage: -- <legacy root> <output JSON>")
		quit(1)
		return
	var c := Catalog.new()
	if not c.load_table(args[0].path_join("data/Item.dat")):
		printerr(c.diagnostic)
		quit(1)
		return
	var result := {}
	for id in c.entries:
		var item: Dictionary = c.entries[id]
		result[str(id)] = {"original_name":item.name,"original_description":item.description,"type":item.type,"icon":item.icon,"name":"","description":""}
	var f := FileAccess.open(args[1],FileAccess.WRITE)
	if f == null:
		quit(1)
		return
	f.store_string(JSON.stringify(result,"  "))
	f.close()
	print("Items exported: ",result.size())
	quit()
