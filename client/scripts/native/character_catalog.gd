extends RefCounted
const DIRS := ["up", "up_left", "left", "down_left", "down", "down_right", "right", "up_right"]
var models: Dictionary = {}
var cache: Dictionary = {}

func index_folder(folder: String) -> void:
	models.clear()
	cache.clear()
	var dir := DirAccess.open(folder)
	if dir == null:
		return
	var names := dir.get_files()
	names.sort()
	for name in names:
		if name.get_extension().to_lower() != "jma":
			continue
		var f := FileAccess.open(folder.path_join(name), FileAccess.READ)
		if f == null:
			continue
		var h := f.get_buffer(14)
		if h.size() != 14 or h[0] != 106 or h[1] != 97:
			continue
		var count := h.decode_u32(10)
		if count * 28 > f.get_length() - 14:
			continue
		var idx := f.get_buffer(count * 28)
		for i in range(count):
			var p := i * 28
			var n := int(idx[p])
			if n < 1 or n > 19:
				continue
			var key := idx.slice(p+1,p+1+n).get_string_from_ascii().to_lower().get_basename()
			var size := idx.decode_u32(p+20)
			var off := idx.decode_u32(p+24)
			if key.is_valid_int() and size > 0 and off + size <= f.get_length():
				models[int(key)] = [folder.path_join(name), off, size]

func read_model(id: int) -> Dictionary:
	if cache.has(id):
		return cache[id]
	if not models.has(id):
		return {}
	var e: Array = models[id]
	var f := FileAccess.open(e[0], FileAccess.READ)
	if f == null:
		return {}
	f.seek(e[1])
	var d := f.get_buffer(e[2])
	if d.size() < 14 or d[0] != 106 or d[1] != 109:
		return {}
	var count := d.decode_u32(10)
	var pal := 14 + count * 40
	if pal + 1024 > d.size():
		return {}
	var result := {}
	for i in range(count):
		var p := 14 + i * 40
		var n := int(d[p])
		if n < 1 or n > 11:
			continue
		var key := d.slice(p+1,p+1+n).get_string_from_ascii().get_basename()
		var parts := key.split("-")
		if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
			continue
		var group := int(parts[0])
		if group < 0 or group > 15:
			continue
		var w := d.decode_u32(p+28)
		var h := d.decode_u32(p+32)
		var off := d.decode_u32(p+24)
		var stride := (w+3) & ~3
		if w == 0 or h == 0 or w > 2048 or h > 2048 or off + stride*h > d.size():
			continue
		var rgba := PackedByteArray()
		rgba.resize(w*h*4)
		for y in range(h):
			for x in range(w):
				var ix := int(d[off+y*stride+x])
				var q := pal+ix*4
				var dest := (y*w+x)*4
				rgba[dest] = d[q+2]
				rgba[dest+1] = d[q+1]
				rgba[dest+2] = d[q]
				rgba[dest+3] = 0 if ix == 0 or (d[q+2] == 0 and d[q+1] == 255 and d[q] == 0) else 255
		var image := Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,rgba)
		var origin := Vector2i(int(d.decode_u16(p+16))-int(d.decode_u16(p+12)/2.0),int(d.decode_u16(p+18))-int(d.decode_u16(p+14)/2.0))
		result[Vector2i(group,int(parts[1]))] = [image,origin]
	if cache.size() >= 24:
		cache.clear()
	cache[id] = result
	return result

func build(body: int, head: int, equipment: Array[int]) -> SpriteFrames:
	var base := read_model(body)
	if base.is_empty():
		return null
	var layers: Array[Dictionary] = [base]
	for id in equipment.slice(0, 4):
		if id > 0:
			var layer := read_model(id)
			if layer.is_empty():
				return null
			layers.append(layer)
	if head > 0:
		var layer := read_model(head)
		if layer.is_empty():
			return null
		layers.append(layer)
	for id in equipment.slice(4):
		if id > 0:
			var layer := read_model(id)
			if layer.is_empty():
				return null
			layers.append(layer)
	var bounds := Rect2i(-50,-48,100,96)
	for layer in layers:
		for entry in layer.values():
			bounds = bounds.merge(Rect2i(entry[1],entry[0].get_size()))
	var extent := Vector2i(maxi(absi(bounds.position.x),absi(bounds.end.x)),maxi(absi(bounds.position.y),absi(bounds.end.y)))
	if extent.x > 512 or extent.y > 512:
		return null
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for group in range(16):
		var keys: Array = []
		for key in base:
			if key.x == group:
				keys.append(key)
		keys.sort_custom(func(a: Vector2i,b: Vector2i): return a.y < b.y)
		if keys.is_empty():
			return null
		var name: String = ("walk_" if group < 8 else "idle_") + String(DIRS[group % 8])
		frames.add_animation(name)
		frames.set_animation_speed(name,10.0 if group < 8 else 4.35)
		frames.set_animation_loop(name,group < 8)
		for key in keys:
			var canvas := Image.create_empty(extent.x*2,extent.y*2,false,Image.FORMAT_RGBA8)
			for layer in layers:
				if layer.has(key):
					var entry: Array = layer[key]
					var img: Image = entry[0]
					canvas.blend_rect(img,Rect2i(Vector2i.ZERO,img.get_size()),entry[1]+extent)
			frames.add_frame(name,ImageTexture.create_from_image(canvas))
	return frames
