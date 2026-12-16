extends RefCounted
const DIRS := ["up", "up_left", "left", "down_left", "down", "down_right", "right", "up_right"]
var models: Dictionary = {}
var cache: Dictionary = {}
var diagnostic := ""
const FAMILIES := [["e","e1","e2","e3"],["s"],["a"],["e","e1","e2","e3"],["c","c1","c2"],["w","w1","w2","w3"]]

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
				var id := int(key)
				var stem := name.get_basename().to_lower()
				var family := stem.substr(3).split("_")[0]
				var prefix := stem.left(3)
				if not models.has(id):
					models[id] = []
				models[id].append([folder.path_join(name), off, size, prefix, family])

func available(prefix: String, families: Array) -> Array[int]:
	var result: Array[int] = []
	for id in models:
		for entry in models[id]:
			if entry[3] == prefix and entry[4] in families:
				result.append(id)
				break
	result.sort()
	return result

func read_model(id: int, prefix: String, families: Array) -> Dictionary:
	var e: Array = []
	for entry in models.get(id, []):
		if entry[3] == prefix and entry[4] in families:
			e = entry
	if e.is_empty():
		diagnostic = "Modelo %d ausente na família %s/%s" % [id, prefix, str(families)]
		return {}
	var cache_key := "%s:%d" % [e[0], id]
	if cache.has(cache_key):
		return cache[cache_key]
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
				if ix >= 250 and d[q] == 255 and d[q+1] == 0 and d[q+2] == 0:
					rgba[dest+3] = 0
		var image := Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,rgba)
		var origin := Vector2i(int(d.decode_u16(p+16))-int(d.decode_u16(p+12)/2.0),int(d.decode_u16(p+18))-int(d.decode_u16(p+14))+32+(68 if d.decode_u16(p+14) == 256 else 0)+36)
		result[Vector2i(group,int(parts[1]))] = [image,origin,int(d.decode_u16(p+14))]
	if cache.size() >= 24:
		cache.clear()
	cache[cache_key] = result
	return result

func build(body: int, head: int, equipment: Array[int]) -> SpriteFrames:
	diagnostic = ""
	var prefix := "%03d" % int(body / 1000)
	var base := read_model(body, prefix, [""])
	if base.is_empty():
		return null
	var layers: Array[Dictionary] = [base]
	for i in [0,1,2,3]:
		if equipment[i] > 0:
			var layer := read_model(equipment[i], prefix, FAMILIES[i])
			if layer.is_empty():
				return null
			layers.append(layer)
	if head > 0:
		var layer := read_model(head, prefix, ["h"])
		if layer.is_empty():
			return null
		layers.append(layer)
	for i in [4,5]:
		if equipment[i] > 0:
			var layer := read_model(equipment[i], prefix, FAMILIES[i])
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
	for group in range(18):
		var keys: Array = []
		for key in base:
			if key.x == group:
				keys.append(key)
		keys.sort_custom(func(a: Vector2i,b: Vector2i): return a.y < b.y)
		if keys.is_empty():
			if group >= 16:
				continue
			diagnostic = "Corpo sem grupo %d" % group
			return null
		var name: String = ("battle_idle_right" if group == 17 else "battle_idle_left") if group >= 16 else ("walk_" if group < 8 else "idle_") + String(DIRS[group % 8])
		frames.add_animation(name)
		frames.set_animation_speed(name,10.0 if group < 8 else 4.35)
		frames.set_animation_loop(name,group < 8 or group >= 16)
		for key in keys:
			var canvas := Image.create_empty(extent.x*2,extent.y*2,false,Image.FORMAT_RGBA8)
			if base[key][0].get_used_rect().size == Vector2i.ZERO:
				if group >= 16:
					continue
				diagnostic = "Corpo transparente no grupo %d fase %d" % [key.x,key.y]
				return null
			for layer in layers:
				if layer.has(key):
					var entry: Array = layer[key]
					var img: Image = entry[0]
					canvas.blend_rect(img,Rect2i(Vector2i.ZERO,img.get_size()),entry[1]+extent)
			frames.add_frame(name,ImageTexture.create_from_image(canvas))
	return frames

# NPCs use archive prefix 001, independently of player body families.
func build_npc(id: int, big: bool = false, enlarge: bool = false) -> SpriteFrames:
	var base := read_model(id,"001",[""])
	if base.is_empty():
		return null
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for group in range(16):
		var keys: Array = []
		for offset in [0,1,-1,2,-2,3,-3,4]:
			var candidate := group if group >= 16 else (0 if group < 8 else 8)+posmod(group+offset,8)
			for key in base:
				if key.x == candidate:
					keys.append(key)
			if not keys.is_empty():
				break
		if keys.is_empty() and group < 16:
			for key in base:
				if key.x == posmod(group+8,16):
					keys.append(key)
		if keys.is_empty():
			continue
		keys.sort_custom(func(a: Vector2i,b: Vector2i): return a.y < b.y)
		var name: String = ("battle_idle_right" if group == 17 else "battle_idle_left") if group >= 16 else ("walk_" if group < 8 else "idle_")+String(DIRS[group%8])
		frames.add_animation(name)
		frames.set_animation_speed(name,10.0 if group < 8 else 4.35)
		frames.set_animation_loop(name,true)
		for key in keys:
			var entry: Array = base[key]
			var img: Image = entry[0]
			var atlas := AtlasTexture.new()
			atlas.atlas = ImageTexture.create_from_image(img)
			atlas.region = Rect2(Vector2.ZERO,Vector2(img.get_size()))
			var origin: Vector2 = entry[1]
			origin.y -= 36 + (68 if int(entry[2]) == 256 else 0)
			var factor := 2 if enlarge else 1
			origin *= factor
			origin.y += (68 + (32 if enlarge else 0)) if big else 0
			if enlarge:
				img = img.duplicate()
				img.resize(img.get_width()*2,img.get_height()*2,Image.INTERPOLATE_NEAREST)
				atlas.atlas = ImageTexture.create_from_image(img)
				atlas.region = Rect2(Vector2.ZERO,Vector2(img.get_size()))
			atlas.margin = Rect2(origin+Vector2(512,512),Vector2(1024,1024)-Vector2(img.get_size()))
			frames.add_frame(name,atlas)
	return frames
