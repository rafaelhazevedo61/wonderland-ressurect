extends Window
const LEFT := [Vector2(185,329),Vector2(160,392),Vector2(135,455),Vector2(110,518),Vector2(255,329),Vector2(230,392),Vector2(205,455),Vector2(180,518)]
const RIGHT := [Vector2(565,329),Vector2(590,392),Vector2(615,455),Vector2(640,518),Vector2(635,329),Vector2(660,392),Vector2(685,455),Vector2(710,518)]
var canvas: Node2D
var viewport: SubViewport
var status: Label
var scenes := {}
var skin_root := ""
var markers: Node2D
var debug := false
var wheel: Control
var hud: Label
func configure(root: String) -> void:
	skin_root = root.path_join("menu/Skins")
	var data := FileAccess.get_file_as_bytes(root.path_join("data/SceneData.dat"))
	for p in range(0,data.size()-130,131):
		var id := word(data,p)
		var words := []
		for k in range(7):
			words.append(word(data,p+82+k*2))
		scenes[id] = words
func word(data: PackedByteArray,p: int) -> int:
	return ((data.decode_u16(p)^60012)-9)&65535
func _ready() -> void:
	title = "Batalha"
	borderless = true
	transient = true
	exclusive = true
	close_requested.connect(hide)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	var view := SubViewportContainer.new()
	view.stretch = true
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(view)
	viewport = SubViewport.new()
	viewport.size = Vector2i(800,600)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(viewport)
	canvas = Node2D.new()
	viewport.add_child(canvas)
	viewport.size_changed.connect(rescale)
	status = Label.new()
	box.add_child(status)
	status.hide()
	var footer := HBoxContainer.new()
	box.add_child(footer)
	hud = Label.new()
	hud.text = "Jogador   HP 100/100   SP 100/100"
	hud.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(hud)
	var toggle := CheckButton.new()
	toggle.text = "Debug"
	footer.add_child(toggle)
	toggle.toggled.connect(func(on: bool):
		debug = on
		status.visible = on
		if is_instance_valid(markers):
			markers.visible = on)
	var exit := Button.new()
	exit.text = "Fugir"
	footer.add_child(exit)
	exit.pressed.connect(hide)
func rescale() -> void:
	if is_instance_valid(canvas):
		var factor := minf(viewport.size.x/800.0,viewport.size.y/600.0)
		canvas.scale = Vector2.ONE*factor
		canvas.position = (Vector2(viewport.size)-Vector2(800,600)*factor)/2.0
func command(action: String) -> void:
	if action == "Fugir":
		hide()
	else:
		hud.text = action+" — aguardando motor de combate."
func open_battle(bg: int,pictures,player: SpriteFrames,enemy: SpriteFrames,enemy_name: String) -> void:
	for child in canvas.get_children():
		canvas.remove_child(child)
		child.queue_free()
	var id := 59000+bg
	if bg == 0 or not scenes.has(id):
		id = 59081
	var words: Array = scenes.get(id,[])
	var loaded := 0
	if words.size() >= 6:
		for k in [2,1,0]:
			var pic := int(words[k])
			if pic <= 0 or pic >= 65535:
				continue
			var tex: Texture2D = pictures.texture("%d.bmp" % pic)
			if tex == null:
				tex = pictures.texture("%d.jpg" % pic)
			if tex == null:
				continue
			var sprite := Sprite2D.new()
			sprite.centered = false
			sprite.texture = tex
			sprite.position = Vector2(-432,-232 if k == 2 else int(words[3+k])-232)
			canvas.add_child(sprite)
			loaded += 1
	markers = Node2D.new()
	canvas.add_child(markers)
	markers.visible = debug
	for pos in LEFT+RIGHT:
		var marker := Polygon2D.new()
		marker.polygon = PackedVector2Array([Vector2(-18,0),Vector2(0,-8),Vector2(18,0),Vector2(0,8)])
		marker.color = Color(1,1,1,0.25)
		marker.position = pos
		markers.add_child(marker)
	fighter(LEFT[5],player,"battle_idle_right","Jogador")
	fighter(RIGHT[1],enemy,"battle_idle_left",enemy_name)
	build_wheel(LEFT[5]+Vector2(-6,-35))
	hud.text = "Jogador   HP 100/100   SP 100/100"
	status.text = "Cenário %d | %d camadas | HP/SP demonstrativos" % [id,loaded]
	var available := get_tree().root.get_visible_rect().size
	popup(Rect2i(Vector2i.ZERO,Vector2i(available)))
	rescale()
func fighter(pos: Vector2,frames: SpriteFrames,pose: String,caption: String) -> void:
	var sprite: AnimatedSprite2D
	if frames != null:
		sprite = AnimatedSprite2D.new()
		sprite.sprite_frames = frames
		canvas.add_child(sprite)
		if frames.has_animation(pose) and frames.get_frame_count(pose) > 0:
			sprite.play(pose)
		elif frames.has_animation(pose.replace("battle_","")):
			sprite.play(pose.replace("battle_",""))
		elif not frames.get_animation_names().is_empty():
			sprite.play(frames.get_animation_names()[0])
	var info := Node2D.new()
	canvas.add_child(info)
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size",12)
	label.position = Vector2(-label.get_minimum_size().x/2.0,-18)
	info.add_child(label)
	for i in range(2):
		var back := ColorRect.new()
		back.position = Vector2(-30,i*8)
		back.size = Vector2(60,6)
		back.color = Color(0.12,0.12,0.12,0.85)
		info.add_child(back)
		var bar := ColorRect.new()
		bar.position = Vector2(1,1)
		bar.size = Vector2(58,4)
		bar.color = Color(0.2,0.8,0.25) if i == 0 else Color(0.2,0.55,1)
		back.add_child(bar)
	update_fighter_info(sprite,pos,info)
	if is_instance_valid(sprite):
		sprite.frame_changed.connect(update_fighter_info.bind(sprite,pos,info))
		sprite.animation_changed.connect(update_fighter_info.bind(sprite,pos,info))

func update_fighter_info(sprite: AnimatedSprite2D,pos: Vector2,info: Node2D) -> void:
	var height := 48.0
	if is_instance_valid(sprite):
		align_feet(sprite,pos)
		if sprite.sprite_frames.has_animation(sprite.animation):
			var tex := sprite.sprite_frames.get_frame_texture(sprite.animation,sprite.frame)
			if tex != null:
				height = tex.region.size.y if tex is AtlasTexture else tex.get_height()
	info.position = pos-Vector2(0,height+22)

func align_feet(sprite: AnimatedSprite2D,pos: Vector2) -> void:
	if not sprite.sprite_frames.has_animation(sprite.animation):
		return
	var tex := sprite.sprite_frames.get_frame_texture(sprite.animation,sprite.frame)
	if tex == null:
		return
	var bottom := tex.get_height()/2.0
	if tex is AtlasTexture:
		bottom = tex.margin.position.y+tex.region.size.y-tex.get_height()/2.0
	sprite.position = pos-Vector2(0,bottom)

func skin_texture(id: int) -> Texture2D:
	var path := skin_root.path_join("default/Btn_Battle_%d.bmp" % id)
	var image := Image.load_from_file(path)
	if image == null or image.is_empty():
		return null
	image.convert(Image.FORMAT_RGBA8)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var c := image.get_pixel(x,y)
			if c.g > 0.9 and c.r < 0.1 and c.b < 0.1:
				image.set_pixel(x,y,Color.TRANSPARENT)
	return ImageTexture.create_from_image(image)

func build_wheel(pos: Vector2) -> void:
	wheel = Control.new()
	wheel.position = pos
	canvas.add_child(wheel)
	var offsets := [Vector2(-16,-96),Vector2(28,-74),Vector2(39,-27),Vector2(10,11),Vector2(-38,11),Vector2(-68,-27),Vector2(-61,-74)]
	var actions := ["Defender","Capturar","Fugir","Item","Automático","Atacar","Habilidade"]
	for i in range(7):
		var tex := skin_texture(i+1)
		var button: BaseButton
		if tex != null:
			var image_button := TextureButton.new()
			var frame_height := int(tex.get_height()/3)
			if frame_height > 0 and tex.get_height()%3 == 0:
				image_button.texture_normal = wheel_frame(tex,0,frame_height)
				image_button.texture_hover = wheel_frame(tex,1,frame_height)
				image_button.texture_pressed = wheel_frame(tex,2,frame_height)
			else:
				image_button.texture_normal = tex
			image_button.ignore_texture_size = true
			image_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
			button = image_button
		else:
			var fallback := Button.new()
			fallback.text = String(actions[i]).left(3)
			button = fallback
		button.position = offsets[i]
		button.size = Vector2(32,32)
		button.tooltip_text = actions[i]
		wheel.add_child(button)
		button.pressed.connect(command.bind(actions[i]))

func wheel_frame(tex: Texture2D,index: int,frame_height: int) -> AtlasTexture:
	var frame := AtlasTexture.new()
	frame.atlas = tex
	frame.region = Rect2(0,index*frame_height,tex.get_width(),frame_height)
	frame.filter_clip = true
	return frame
