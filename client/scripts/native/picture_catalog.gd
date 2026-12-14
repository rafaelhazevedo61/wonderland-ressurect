extends RefCounted
var entries: Dictionary = {}
var textures: Dictionary = {}

func load_folder(folder: String) -> Error:
	entries.clear()
	textures.clear()
	var dir := DirAccess.open(folder)
	if dir == null:
		return ERR_CANT_OPEN
	var names := dir.get_files()
	names.sort()
	for name in names:
		if name.get_extension().to_lower() not in ["bmg", "jmg"]:
			continue
		var path := folder.path_join(name)
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null or f.get_length() < 2:
			continue
		var count := f.get_16()
		var index := f.get_buffer(count * 32)
		if index.size() != count * 32:
			continue
		for i in range(count):
			var p := i * 32
			var n := int(index[p])
			var off := index.decode_u32(p + 24)
			var length := index.decode_u32(p + 28)
			if n < 1 or n > 23 or off < 2 + count * 32 or length == 0 or off + length > f.get_length():
				continue
			var key := index.slice(p + 1, p + 1 + n).get_string_from_ascii().to_lower()
			entries[key] = [path, off, length]
	return OK

func texture(name: String) -> Texture2D:
	var key := name.to_lower()
	if textures.has(key):
		return textures[key]
	if not entries.has(key):
		return null
	var entry: Array = entries[key]
	var f := FileAccess.open(entry[0], FileAccess.READ)
	if f == null:
		return null
	f.seek(entry[1])
	var data := f.get_buffer(entry[2])
	var image := Image.new()
	var err: Error
	if key.ends_with(".jpg"):
		err = image.load_jpg_from_buffer(data)
	else:
		err = image.load_bmp_from_buffer(data)
	if err != OK:
		return null
	if key.ends_with(".bmp"):
		image.convert(Image.FORMAT_RGBA8)
		var pixels := image.get_data()
		for i in range(0, pixels.size(), 4):
			if pixels[i] < 8 and pixels[i+1] >= 252 and pixels[i+2] < 8:
				pixels[i+3] = 0
		image.set_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, pixels)
	var tex := ImageTexture.create_from_image(image)
	textures[key] = tex
	return tex
