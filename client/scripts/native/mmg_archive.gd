extends RefCounted
## Native MMG reader, based on the Reborn archive layout.
var path: String
var entries: Dictionary = {}

func load_archive(source: String) -> Error:
	entries.clear()
	path = ""
	var f := FileAccess.open(source, FileAccess.READ)
	if f == null:
		return FileAccess.get_open_error()
	var length := f.get_length()
	if length < 2:
		return ERR_FILE_CORRUPT
	f.seek(length - 2)
	var count := f.get_16()
	var base := length - 2 - count * 29
	if base < 0:
		return ERR_FILE_CORRUPT
	f.seek(base)
	var index := f.get_buffer(count * 29)
	if index.size() != count * 29:
		return ERR_FILE_CORRUPT
	var parsed := {}
	for i in range(count):
		var p := i * 29
		var n := int(index[p])
		if n == 0 or n > 20:
			return ERR_FILE_CORRUPT
		var name := index.slice(p + 1, p + 1 + n).get_string_from_ascii().to_lower()
		var offset := index.decode_u32(p + 21)
		var size := index.decode_u32(p + 25)
		if offset + size > base or parsed.has(name):
			return ERR_FILE_CORRUPT
		parsed[name] = [offset, size]
	entries = parsed
	path = source
	return OK

func read_entry(name: String) -> PackedByteArray:
	var entry: Variant = entries.get(name.to_lower())
	if entry == null:
		return PackedByteArray()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or entry[0] + entry[1] > f.get_length():
		return PackedByteArray()
	f.seek(entry[0])
	return f.get_buffer(entry[1])
