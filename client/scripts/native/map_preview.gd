extends Node2D
const Reader = preload("res://scripts/native/ground_reader.gd")
const Archive = preload("res://scripts/native/mmg_archive.gd")
const Pictures = preload("res://scripts/native/picture_catalog.gd")
var map: Dictionary
var cells: PackedByteArray
var actor := Node2D.new()
var animated: Array = []
var elapsed := 0.0
var ready_map := false

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Usage: -- legacy-client-root [map-id]")
		return
	var root: String = args[0]
	var id := int(args[1]) if args.size() > 1 else 10003
	map = Reader.new().load_map(root.path_join("data/Ground.MMG"), id)
	var wem := Archive.new()
	var pics := Pictures.new()
	if map.has("error") or wem.load_archive(root.path_join("data/Wem.MMG")) != OK or pics.load_folder(root.path_join("pic")) != OK:
		printerr("Native resource load failed: ", map.get("error", root))
		return
	cells = String(map.cells).hex_decode()
	var floor_layer := Node2D.new()
	var ground := Node2D.new()
	var depth := Node2D.new()
	var above := Node2D.new()
	for layer in [floor_layer, ground, depth, above]:
		add_child(layer)
	depth.y_sort_enabled = true
	var missing: Array = []
	var backgrounds := 0
	for b in map.backgrounds:
		var tex := pics.texture("%d.jpg" % int(b.id))
		if tex == null:
			missing.append("background %s" % b.id)
			continue
		floor_layer.add_child(make_sprite(tex, Vector2(b.x, b.y)))
		backgrounds += 1
	var count := 0
	for o in map.objects:
		var raw := wem.read_entry("%d.wem" % int(o.wem_id))
		if raw.size() < 21:
			missing.append("WEM %s" % o.wem_id)
			continue
		var bmp := raw.decode_u32(0)
		var tex := pics.texture("%d.bmp" % bmp)
		if tex == null:
			missing.append("BMP %s (WEM %s)" % [bmp, o.wem_id])
			continue
		var pos := Vector2(o.x, o.y)
		var spr := make_sprite(tex, pos)
		var frames := maxi(int(raw[12]), 1)
		if frames > 1 and tex.get_height() % frames == 0:
			spr.vframes = frames
			animated.append([spr, frames, maxi(raw.decode_u16(13), 20)])
		var mode := int(raw[20])
		if str(bmp).left(5) in ["11011", "11012", "11013", "11014", "11015", "11031"]:
			mode = 3
		if mode < 3:
			ground.add_child(spr)
		elif mode > 3:
			above.add_child(spr)
		else:
			var holder := Node2D.new()
			holder.position = Vector2(0, pos.y + raw.decode_s32(8) * 20.0 + 0.5)
			spr.position = pos - holder.position
			holder.add_child(spr)
			depth.add_child(holder)
		count += 1
	depth.add_child(actor)
	var marker := Polygon2D.new()
	marker.polygon = PackedVector2Array([Vector2(-10,0), Vector2(-10,-35), Vector2(10,-35), Vector2(10,0)])
	marker.color = Color.CYAN
	actor.add_child(marker)
	var frames_path := "res://assets/generated/hero002_directional/frames.tres"
	if ResourceLoader.exists(frames_path):
		var character := AnimatedSprite2D.new()
		character.sprite_frames = load(frames_path)
		character.position.y = -36
		actor.add_child(character)
		if character.sprite_frames.has_animation("idle_down"):
			character.play("idle_down")
			marker.hide()
	var cam := Camera2D.new()
	actor.add_child(cam)
	cam.make_current()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(map.width)
	cam.limit_bottom = int(map.height)
	var center := Vector2(map.width, map.height) / 2
	var best := INF
	for x in range(int(map.cols)):
		for y in range(int(map.rows)):
			var p := Vector2(x * 20 + 10, y * 20 + 10)
			if walkable(p) and p.distance_squared_to(center) < best:
				best = p.distance_squared_to(center)
				actor.position = p
	ready_map = best < INF and backgrounds > 0
	print("Native map ", id, ": backgrounds ", backgrounds, "/", map.backgrounds.size(), ", objects ", count, "/", map.objects.size(), ", missing ", missing.size())
	for item in missing:
		print("Missing: ", item)
	if not ready_map:
		printerr("No background or walkable spawn")

func make_sprite(tex: Texture2D, pos: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = false
	s.texture = tex
	s.position = pos
	return s

func walkable(p: Vector2) -> bool:
	if p.x < 0 or p.y < 0 or p.x >= map.width or p.y >= map.height:
		return false
	var x := int(p.x / 20)
	var y := int(p.y / 20)
	var i := x * int(map.rows) + y
	return x < map.cols and y < map.rows and i < cells.size() and cells[i] in [0, 8]

func _physics_process(delta: float) -> void:
	if not ready_map:
		return
	var d := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)), float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	var step := d.normalized() * 180.0 * delta
	var px := actor.position + Vector2(step.x, 0)
	if walkable(px):
		actor.position = px
	var py := actor.position + Vector2(0, step.y)
	if walkable(py):
		actor.position = py
	elapsed += delta * 1000.0
	for a in animated:
		a[0].frame = int(elapsed / float(a[2])) % int(a[1])
