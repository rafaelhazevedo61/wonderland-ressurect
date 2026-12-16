extends Window
const LEFT := [Vector2(185,329),Vector2(160,392),Vector2(135,455),Vector2(110,518),Vector2(255,329),Vector2(230,392),Vector2(205,455),Vector2(180,518)]
const RIGHT := [Vector2(565,329),Vector2(590,392),Vector2(615,455),Vector2(640,518),Vector2(635,329),Vector2(660,392),Vector2(685,455),Vector2(710,518)]
var canvas: Node2D
var viewport: SubViewport
var status: Label
var scenes := {}
func configure(root: String) -> void:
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
	title = "Batalha nativa — prévia"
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
	var commands := HBoxContainer.new()
	box.add_child(commands)
	for action in ["Atacar","Habilidade","Defender","Item","Capturar","Fugir"]:
		var button := Button.new()
		button.text = action
		commands.add_child(button)
		button.pressed.connect(command.bind(action))
func rescale() -> void:
	if is_instance_valid(canvas):
		var factor := minf(viewport.size.x/800.0,viewport.size.y/600.0)
		canvas.scale = Vector2.ONE*factor
		canvas.position = (Vector2(viewport.size)-Vector2(800,600)*factor)/2.0
func command(action: String) -> void:
	if action == "Fugir":
		hide()
	else:
		status.text = action+" — comando visual; motor de turnos pendente."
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
	for pos in LEFT+RIGHT:
		var marker := Polygon2D.new()
		marker.polygon = PackedVector2Array([Vector2(-18,0),Vector2(0,-8),Vector2(18,0),Vector2(0,8)])
		marker.color = Color(1,1,1,0.25)
		marker.position = pos
		canvas.add_child(marker)
	fighter(LEFT[5],player,"idle_right","Jogador")
	fighter(RIGHT[1],enemy,"idle_left",enemy_name)
	status.text = "Cenário %d | %d camadas | HP/SP demonstrativos" % [id,loaded]
	var available := get_tree().root.get_visible_rect().size
	popup_centered(Vector2i(maxi(200,mini(800,int(available.x)-24)),maxi(180,mini(650,int(available.y)-48))))
	rescale()
func fighter(pos: Vector2,frames: SpriteFrames,pose: String,caption: String) -> void:
	if frames != null:
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = frames
		sprite.position = pos
		canvas.add_child(sprite)
		if frames.has_animation(pose):
			sprite.play(pose)
		elif not frames.get_animation_names().is_empty():
			sprite.play(frames.get_animation_names()[0])
	var label := Label.new()
	label.text = caption
	label.position = pos+Vector2(-35,-85)
	canvas.add_child(label)
	for i in range(2):
		var bar := ProgressBar.new()
		bar.position = pos+Vector2(-30,-60+i*9)
		bar.size = Vector2(60,7)
		bar.show_percentage = false
		bar.value = 100
		bar.modulate = Color.LIGHT_GREEN if i == 0 else Color.SKY_BLUE
		canvas.add_child(bar)
