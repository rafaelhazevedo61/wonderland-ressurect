extends RefCounted
const RECORD_SIZE := 292
const HIGH := [8364,129,8218,402,8222,8230,8224,8225,710,8240,352,8249,338,141,381,143,144,8216,8217,8220,8221,8226,8211,8212,732,8482,353,8250,339,157,382,376]
var lines := {}
static func decode(raw: PackedByteArray) -> String:
	var result := ""
	var i := 0
	while i < raw.size():
		var b := int(raw[i])
		if b == 0:
			break
		if OS.get_name() == "Windows" and b >= 161 and i+1 < raw.size():
			var pair := raw.slice(i,i+2)
			var value := pair.get_string_from_multibyte_char("big5")
			if not value.is_empty() and value != "�" and value.length() == 1:
				result += value
				i += 2
				continue
		result += String.chr(HIGH[b-128] if b >= 128 and b < 160 else b)
		i += 1
	return result

func load_table(path: String) -> bool:
	lines.clear()
	var data := FileAccess.get_file_as_bytes(path)
	for o in range(0,data.size()-RECORD_SIZE+1,RECORD_SIZE):
		var id := ((data.decode_u16(o)^60650)-5)&65535
		var raw := PackedByteArray()
		for i in range(mini(int(data[o+2]),254)):
			raw.append(data[o+256-i])
		lines[id] = decode(raw)
	return not lines.is_empty()

func plain(id: int) -> String:
	var value: String = lines.get(id,"")
	value = value.replace("#n/#n","Aventureiro").replace("#N/#N","Aventureiro").replace("#n","Aventureiro")
	for code in ["R","r","B","Y","y","G","g"]:
		value = value.replace("/#"+code,"").replace("#"+code,"")
	return value
