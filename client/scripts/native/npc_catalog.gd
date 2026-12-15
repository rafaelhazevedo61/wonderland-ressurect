extends RefCounted
var entries := {}
const Talk = preload("res://scripts/native/talk_catalog.gd")
func load_table(path: String) -> bool:
	entries.clear()
	var d := FileAccess.get_file_as_bytes(path)
	if d.is_empty() or d.size()%138 != 0:
		return false
	for o in range(0,d.size(),138):
		var id := word(d,o+12)
		if id == 0 or entries.has(id):
			continue
		var raw := PackedByteArray()
		for i in range(mini(int(d[o]),10)):
			var b := int(d[o+10-i])
			if b != 0:
				raw.append(b)
		entries[id] = {"name":Talk.decode(raw),"image_enlarge":((int(d[o+56])^200)-1)&255,"unknown_byte8":((int(d[o+87])^200)-1)&255,"image":word(d,o+14),"portrait":word(d,o+88),"level":((int(d[o+37])^200)-1)&255}
	return true

func word(d: PackedByteArray,o: int) -> int:
	return ((d.decode_u16(o)^21001)-1)&65535
