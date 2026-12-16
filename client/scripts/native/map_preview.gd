extends Node2D
const Reader = preload("res://scripts/native/ground_reader.gd")
const Archive = preload("res://scripts/native/mmg_archive.gd")
const Pictures = preload("res://scripts/native/picture_catalog.gd")
var map: Dictionary
var cells: PackedByteArray
var actor: Node2D
var character: AnimatedSprite2D
var facing := "down"
const Characters = preload("res://scripts/native/character_catalog.gd")
var character_catalog := Characters.new()
var native_frames: SpriteFrames
var look_inputs: Array[OptionButton] = []
var look_status: Label
var actor_marker: Polygon2D
var world_layer: Node2D
var archive := Archive.new()
var wem := Archive.new()
var pics := Pictures.new()
var ids: Array[int] = []
var picker: OptionButton
var search: LineEdit
var info: Label
var current_id := -1
var camera: Camera2D
var animated: Array = []
var elapsed := 0.0
var ready_map := false
const Eve = preload("res://scripts/native/eve_reader.gd")
var eve := Eve.new()
const NpcCatalog = preload("res://scripts/native/npc_catalog.gd")
var npc_catalog := NpcCatalog.new()
var npc_art_cache := {}
var dialogue: AcceptDialog
const Talk = preload("res://scripts/native/talk_catalog.gd")
var talk := Talk.new()
var map_events := {}
const Events = preload("res://scripts/native/event_engine.gd")
var event_engine := Events.new()
var dialogue_lines: Array[Dictionary] = []
var audio_root: String
var dialogue_audio: AudioStreamPlayer
var dialogue_index := 0
const Quest = preload("res://scripts/native/quest_state.gd")
var starter_quest := Quest.new()
var quest_choice: ConfirmationDialog
var quest_status: Label
var quest_next := 0
const BattlePanel = preload("res://scripts/native/battle_panel.gd")
var battle_panel: Window
const NativeBattle = preload("res://scripts/native/native_battle_scene.gd")
var native_battle: Window
const NativeInventory = preload("res://scripts/native/native_inventory_panel.gd")
var native_inventory: Window
var dialogue_preview: CheckButton
var portals: Array = []
var portal_armed := false
var npc_nodes: Array = []
var event_status: Label
var event_debug: CheckButton
var portal_layer: Node2D
var npc_names: CheckButton

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Usage: -- legacy-client-root [map-id]")
		return
	var root: String = args[0]
	audio_root = root
	event_engine.load_locale()
	dialogue_audio = AudioStreamPlayer.new()
	add_child(dialogue_audio)
	if archive.load_archive(root.path_join("data/Ground.MMG")) != OK or wem.load_archive(root.path_join("data/Wem.MMG")) != OK or pics.load_folder(root.path_join("pic")) != OK:
		printerr("Native resource load failed: ", root)
		return
	for key in archive.entries:
		var name := String(key)
		if name.ends_with(".map") and name.get_basename().is_valid_int():
			ids.append(int(name.get_basename()))
	ids.sort()
	character_catalog.index_folder(root.path_join("jma"))
	npc_catalog.load_table(root.path_join("data/Npc.dat"))
	talk.load_table(root.path_join("data/Talk.dat"))
	print("Talk records: ",talk.lines.size())
	if not eve.open(root.path_join("data/Eve.emg")):
		push_warning("Eve.emg unavailable")
	build_hud()
	apply_look()
	if ids.is_empty():
		info.text = "Nenhum mapa encontrado"
		return
	var id := int(args[1]) if args.size() > 1 else 11016
	if not ids.has(id):
		id = ids[0]
	load_map(id)

func build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	layer.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var row := HBoxContainer.new()
	box.add_child(row)
	search = LineEdit.new()
	search.placeholder_text = "Buscar ID"
	search.custom_minimum_size.x = 120
	row.add_child(search)
	picker = OptionButton.new()
	picker.custom_minimum_size.x = 160
	row.add_child(picker)
	for offset in [-1, 1]:
		var button := Button.new()
		button.text = "Anterior" if offset < 0 else "Próximo"
		row.add_child(button)
		button.pressed.connect(step_map.bind(offset))
	var zoom := HSlider.new()
	zoom.min_value = 0.15
	zoom.max_value = 2.0
	zoom.step = 0.05
	zoom.value = 1.0
	box.add_child(zoom)
	zoom.value_changed.connect(func(value: float):
		if is_instance_valid(camera):
			camera.zoom = Vector2.ONE * value
		zoom.release_focus())
	info = Label.new()
	box.add_child(info)
	search.text_changed.connect(refresh_picker)
	search.text_submitted.connect(func(value: String):
		if value.is_valid_int() and ids.has(int(value)):
			load_map(int(value))
			search.release_focus())
	picker.item_selected.connect(func(index: int):
		load_map(picker.get_item_id(index))
		picker.release_focus())
	refresh_picker("")
	build_look_panel(box)
	battle_panel = BattlePanel.new()
	battle_panel.visible = false
	add_child(battle_panel)
	native_battle = NativeBattle.new()
	native_battle.visible = false
	native_battle.configure(audio_root)
	add_child(native_battle)
	var inventory_button := Button.new()
	inventory_button.text = "Inventário e equipamentos"
	box.add_child(inventory_button)
	native_inventory = NativeInventory.new()
	native_inventory.visible = false
	native_inventory.configure(audio_root)
	add_child(native_inventory)
	native_inventory.appearance_validator = can_wear_item
	native_inventory.equipment_changed.connect(sync_equipment_appearance)
	sync_equipment_appearance.call_deferred()
	inventory_button.pressed.connect(native_inventory.open_panel)
	var prototype_button := Button.new()
	prototype_button.text = "Equipamentos de teste (legado)"
	box.add_child(prototype_button)
	prototype_button.pressed.connect(battle_panel.open_panel.bind(false))
	var battle_button := Button.new()
	battle_button.text = "Batalha nativa (prévia)"
	box.add_child(battle_button)
	battle_button.pressed.connect(open_native_battle)
	var reborn_button := Button.new()
	reborn_button.text = "Batalha Reborn (laboratório local)"
	box.add_child(reborn_button)
	reborn_button.pressed.connect(open_reborn_lab)
	event_debug = CheckButton.new()
	event_debug.text = "Mostrar portais"
	box.add_child(event_debug)
	event_debug.toggled.connect(func(on: bool):
		if is_instance_valid(portal_layer):
			portal_layer.visible = on)
	npc_names = CheckButton.new()
	npc_names.text = "Mostrar nomes dos NPCs"
	npc_names.button_pressed = true
	box.add_child(npc_names)
	npc_names.toggled.connect(func(on: bool):
		for entry in npc_nodes:
			entry.name_label.visible = on)
	dialogue_preview = CheckButton.new()
	dialogue_preview.text = "Prévia de falas condicionais (debug)"
	box.add_child(dialogue_preview)
	starter_quest.load_state()
	quest_status = Label.new()
	box.add_child(quest_status)
	refresh_quest_status()
	quest_choice = ConfirmationDialog.new()
	quest_choice.title = "Um companheiro de viagem"
	quest_choice.cancel_button_text = "Agora não"
	quest_choice.confirmed.connect(func():
		if starter_quest.transition(quest_next):
			refresh_quest_status()
		else:
			event_status.text = "Não foi possível salvar a missão.")
	add_child(quest_choice)
	dialogue = AcceptDialog.new()
	dialogue.dialog_hide_on_ok = false
	dialogue.confirmed.connect(advance_dialogue)
	dialogue.visibility_changed.connect(func():
		if not dialogue.visible:
			dialogue_audio.stop())
	add_child(dialogue)
	event_status = Label.new()
	box.add_child(event_status)

func refresh_picker(filter: String) -> void:
	picker.clear()
	for id in ids:
		if filter.is_empty() or str(id).contains(filter):
			picker.add_item(str(id), id)
	picker.select(-1)
	for i in range(picker.item_count):
		if picker.get_item_id(i) == current_id:
			picker.select(i)
			break

func step_map(offset: int) -> void:
	if ids.is_empty():
		return
	var index := clampi(ids.find(current_id) + offset, 0, ids.size() - 1)
	load_map(ids[index])
	get_viewport().gui_release_focus()

func load_map(id: int, destination: Vector2 = Vector2(-1,-1)) -> void:
	ready_map = false
	portals.clear()
	npc_nodes.clear()
	portal_armed = false
	character = null
	facing = "down"
	current_id = id
	animated.clear()
	elapsed = 0.0
	if is_instance_valid(world_layer):
		remove_child(world_layer)
		world_layer.queue_free()
	pics.textures.clear()
	world_layer = Node2D.new()
	add_child(world_layer)
	actor = Node2D.new()
	map = Reader.new().decode(archive.read_entry("%d.map" % id))
	refresh_picker(search.text)
	if map.has("error"):
		actor.free()
		info.text = "Mapa %d: %s" % [id, map.error]
		return
	cells = String(map.cells).hex_decode()
	var floor_layer := Node2D.new()
	var ground := Node2D.new()
	var depth := Node2D.new()
	var above := Node2D.new()
	for layer in [floor_layer, ground, depth, above]:
		world_layer.add_child(layer)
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
	actor_marker = marker
	var frames_path := "res://assets/generated/hero002_directional/frames.tres"
	if native_frames != null or ResourceLoader.exists(frames_path):
		character = AnimatedSprite2D.new()
		character.sprite_frames = native_frames if native_frames != null else load(frames_path)
		character.position.y = -36
		actor.add_child(character)
		if character.sprite_frames.has_animation("idle_down"):
			update_character_animation(false)
			marker.hide()
	var cam := Camera2D.new()
	camera = cam
	actor.add_child(cam)
	cam.make_current()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(map.width)
	cam.limit_bottom = int(map.height)
	var center := destination if destination.x >= 0 else Vector2(map.width, map.height) / 2
	var best := INF
	for x in range(int(map.cols)):
		for y in range(int(map.rows)):
			var p := Vector2(x * 20 + 10, y * 20 + 10)
			if walkable(p) and p.distance_squared_to(center) < best:
				best = p.distance_squared_to(center)
				actor.position = p
	if destination.x >= 0 and walkable(destination):
		actor.position = destination
	ready_map = best < INF and backgrounds > 0
	load_events(depth)
	info.text = "Mapa %d | %d x %d | Objetos %d/%d | Fundos %d/%d | Total mapas %d" % [id, map.width, map.height, count, map.objects.size(), backgrounds, map.backgrounds.size(), ids.size()]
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
	if dialogue.visible or quest_choice.visible or battle_panel.visible or native_battle.visible or native_inventory.visible:
		update_character_animation(false)
		return
	if search.has_focus() or picker.get_popup().visible or get_viewport().gui_get_focus_owner() is LineEdit or not get_window().has_focus():
		update_character_animation(false)
		return
	var d := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)), float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	if d != Vector2.ZERO:
		if d.x != 0 and d.y != 0:
			facing = ("down" if d.y > 0 else "up") + "_" + ("right" if d.x > 0 else "left")
		elif d.x != 0:
			facing = "right" if d.x > 0 else "left"
		else:
			facing = "down" if d.y > 0 else "up"
	var before := actor.position
	var step := d.normalized() * 180.0 * delta
	var px := actor.position + Vector2(step.x, 0)
	if walkable(px):
		actor.position = px
	var py := actor.position + Vector2(0, step.y)
	if walkable(py):
		actor.position = py
	update_character_animation(not actor.position.is_equal_approx(before))
	if check_portals():
		return
	update_npcs(delta)
	elapsed += delta * 1000.0
	for a in animated:
		a[0].frame = int(elapsed / float(a[2])) % int(a[1])

func update_character_animation(moving: bool) -> void:
	if not is_instance_valid(character) or character.sprite_frames == null:
		return
	var frames := character.sprite_frames
	var walk := "walk_" + facing
	if moving and frames.has_animation(walk) and frames.get_frame_count(walk) > 0:
		if character.animation != walk or not character.is_playing():
			character.play(walk)
		return
	for pose in ["idle_" + facing, walk, String(character.animation), "idle_down"]:
		if frames.has_animation(pose) and frames.get_frame_count(pose) > 0:
			if character.animation != pose or character.is_playing() or character.frame != 0:
				character.stop()
				character.animation = pose
				character.set_frame_and_progress(0, 0.0)
			return

func build_look_panel(box: VBoxContainer) -> void:
	var toggle := CheckButton.new()
	toggle.text = "Personalizar personagem (IDs de modelo)"
	box.add_child(toggle)
	var panel := VBoxContainer.new()
	box.add_child(panel)
	panel.hide()
	toggle.toggled.connect(func(on: bool): panel.visible = on)
	for i in range(8):
		var row := HBoxContainer.new()
		panel.add_child(row)
		var label := Label.new()
		label.text = ["Corpo","Cabeça","Costas","Calçado","Acessório","Roupa","Chapéu","Arma"][i]
		label.custom_minimum_size.x = 100
		row.add_child(label)
		var field := OptionButton.new()
		field.custom_minimum_size.x = 120
		row.add_child(field)
		look_inputs.append(field)
		field.item_selected.connect(func(_index: int):
			if i == 0:
				refresh_look_options()
			apply_look())
	for id in [2000,3000,4000,5000]:
		if character_catalog.available("%03d" % int(id / 1000), [""]).has(id):
			look_inputs[0].add_item(str(id),id)
	refresh_look_options()
	var reset := Button.new()
	reset.text = "Restaurar aparência"
	panel.add_child(reset)
	reset.pressed.connect(func():
		look_inputs[0].select(0)
		refresh_look_options()
		apply_look())
	var button := Button.new()
	button.text = "Aplicar aparência"
	panel.add_child(button)
	button.pressed.connect(apply_look)
	look_status = Label.new()
	box.add_child(look_status)

func apply_look() -> void:
	var equipment: Array[int] = []
	for i in range(2,8):
		equipment.append(selected_model(i))
	var frames := character_catalog.build(selected_model(0),selected_model(1),equipment)
	if frames == null:
		look_status.text = "Falha: " + character_catalog.diagnostic + " | aparência anterior mantida"
		return
	native_frames = frames
	look_status.text = "Personagem nativo | %d modelos indexados" % character_catalog.models.size()
	if is_instance_valid(actor) and actor.is_inside_tree():
		if not is_instance_valid(character):
			character = AnimatedSprite2D.new()
			character.position.y = -36
			actor.add_child(character)
		character.sprite_frames = frames
		if is_instance_valid(actor_marker):
			actor_marker.hide()
		update_character_animation(false)
	get_viewport().gui_release_focus()

func selected_model(i: int) -> int:
	var field := look_inputs[i]
	return field.get_selected_id() if field.selected >= 0 else 0

func refresh_look_options() -> void:
	var body := selected_model(0)
	var prefix := "%03d" % int(body / 1000)
	for i in range(1,8):
		var field := look_inputs[i]
		field.clear()
		field.add_item("Nenhum",0)
		var families: Array = ["h"] if i == 1 else Characters.FAMILIES[i-2]
		for id in character_catalog.available(prefix,families):
			field.add_item(str(id),id)
		field.select(0)
		if i == 1 and field.item_count > 1:
			field.select(1)

func load_events(depth: Node2D) -> void:
	var content := eve.content(current_id)
	portals = content.portals
	map_events = content.events
	portal_layer = Node2D.new()
	world_layer.add_child(portal_layer)
	portal_layer.visible = event_debug.button_pressed
	for portal in portals:
		var rect: Rect2 = portal.rect
		var marker := Polygon2D.new()
		marker.position = rect.position
		marker.polygon = PackedVector2Array([Vector2.ZERO,Vector2(rect.size.x,0),rect.size,Vector2(0,rect.size.y)])
		marker.color = Color(0.1,0.8,1.0,0.35)
		portal_layer.add_child(marker)
	for npc in content.npcs:
		var node := Node2D.new()
		var sort_offset := Vector2(0,float(npc.get("depth_offset",0)))
		var holder := Node2D.new()
		holder.position = npc.pos + sort_offset
		depth.add_child(holder)
		holder.add_child(node)
		node.position = -sort_offset
		var marker := Polygon2D.new()
		marker.polygon = PackedVector2Array([Vector2(-10,0),Vector2(-10,-32),Vector2(10,-32),Vector2(10,0)])
		marker.color = Color.GOLD
		node.add_child(marker)
		var record: Dictionary = npc_catalog.entries.get(int(npc.id),{})
		var model := int(record.get("image",0))
		var big := int(record.get("unknown_byte8",0)) == 1
		var enlarge := int(record.get("image_enlarge",0)) == 1
		var art_key := "%d:%d:%d" % [model,int(big),int(enlarge)]
		if model > 0 and not npc_art_cache.has(art_key):
			npc_art_cache[art_key] = character_catalog.build_npc(model,big,enlarge)
		var sprite: AnimatedSprite2D = null
		if npc_art_cache.get(art_key) != null:
			sprite = AnimatedSprite2D.new()
			sprite.sprite_frames = npc_art_cache[art_key]
			sprite.position.y = 0
			node.add_child(sprite)
			var pose: String = "idle_"+String(Characters.DIRS[posmod(int(npc.facing),8)])
			if sprite.sprite_frames.has_animation(pose):
				sprite.play(pose)
				marker.hide()
		var label := Label.new()
		label.text = event_engine.npc_name(int(npc.id),String(record.get("name",npc.name)))
		if label.text.is_empty() or label.text.contains("�"):
			label.text = "NPC %d" % npc.id
		label.visible = npc_names.button_pressed
		label.add_theme_constant_override("outline_size",4)
		label.z_index = 1
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.add_child(label)
		var entry := {"holder":holder,"sort_offset":sort_offset,"name_label":label,"node":node,"data":npc,"step":0,"wait":0.0,"sprite":sprite,"label":label.text}
		npc_nodes.append(entry)
		position_npc_label(entry)
		if is_instance_valid(sprite):
			sprite.frame_changed.connect(position_npc_label.bind(entry))
			sprite.animation_changed.connect(position_npc_label.bind(entry))
	event_status.text = "NPCs %d | Portais %d %s" % [npc_nodes.size(),portals.size(),content.error]
	print("EVE map ",current_id,": ",event_status.text)

func update_npcs(delta: float) -> void:
	for entry in npc_nodes:
		var route: Array = entry.data.route
		if route.is_empty() or entry.data.mode == 0:
			continue
		if entry.wait > 0:
			entry.wait -= delta
			var sprite: AnimatedSprite2D = entry.sprite
			if is_instance_valid(sprite):
				var pose := String(sprite.animation).replace("walk_","idle_")
				if sprite.sprite_frames.has_animation(pose) and sprite.animation != pose:
					sprite.play(pose)
			continue
		var node: Node2D = entry.node
		var target: Vector2 = route[entry.step].pos
		var holder: Node2D = entry.holder
		var foot: Vector2 = holder.position-entry.sort_offset
		var movement := target-foot
		var sprite: AnimatedSprite2D = entry.sprite
		if is_instance_valid(sprite) and movement.length() > 0.1:
			var direction := posmod(roundi(atan2(-movement.x,-movement.y)/(PI/4.0)),8)
			var anim: String = "walk_"+String(Characters.DIRS[direction])
			if sprite.sprite_frames.has_animation(anim) and sprite.animation != anim:
				sprite.play(anim)
		foot = foot.move_toward(target,60.0*delta)
		holder.position = foot+entry.sort_offset
		if foot.distance_to(target) < 0.1:
			entry.wait = maxf(0.0,float(route[entry.step].delay)/1000.0)
			entry.step = (entry.step+1)%route.size()

func check_portals() -> bool:
	for portal in portals:
		var rect: Rect2 = portal.rect
		if rect.has_point(actor.position):
			if portal_armed and ids.has(int(portal.dest.id)):
				load_map(int(portal.dest.id),portal.dest.pos)
				return true
			return false
	portal_armed = true
	return false

func _unhandled_input(event: InputEvent) -> void:
	if not ready_map or battle_panel.visible or native_battle.visible or native_inventory.visible or not event is InputEventMouseButton:
		return
	if event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	var point := get_global_mouse_position()
	for entry in npc_nodes:
		var node: Node2D = entry.node
		if npc_hit_rect(entry).has_point(point-node.global_position):
			event_status.text = "NPC: %s | ID %d | clique %d" % [entry.data.name,entry.data.id,entry.data.click]
			if actor.position.distance_to(node.global_position) <= 100.0:
				open_npc_dialogue(entry)
			else:
				event_status.text += " | Aproxime-se"
			get_viewport().set_input_as_handled()
			return

func readable_npc_name(value: String) -> bool:
	for i in range(value.length()):
		var c := value.unicode_at(i)
		if c < 32 or c > 126:
			return false
	return true

func npc_hit_rect(entry: Dictionary) -> Rect2:
	var sprite: AnimatedSprite2D = entry.sprite
	if is_instance_valid(sprite) and sprite.sprite_frames.has_animation(sprite.animation):
		var tex := sprite.sprite_frames.get_frame_texture(sprite.animation,sprite.frame)
		if tex is AtlasTexture:
			return Rect2(tex.margin.position-tex.get_size()/2.0,tex.region.size)
	return Rect2(-16,-40,32,44)

func position_npc_label(entry: Dictionary) -> void:
	var label: Label = entry.name_label
	if not is_instance_valid(label):
		return
	var rect := npc_hit_rect(entry)
	label.size = label.get_minimum_size()
	label.position = Vector2(rect.get_center().x-label.size.x/2.0,rect.position.y-label.size.y-5.0)

func open_npc_dialogue(entry: Dictionary) -> void:
	if current_id == 11016 and not dialogue_preview.button_pressed and int(entry.data.id) == 17162:
		open_starter_quest()
		return
	dialogue_index = 0
	var preview := dialogue_preview.button_pressed
	dialogue_lines = event_engine.resolve(entry.data.get("events",[]),map_events,talk,preview)
	print("Dialogue NPC ",entry.data.id,": ",dialogue_lines," | unsupported: ",event_engine.unsupported)
	dialogue.title = entry.label + (" — prévia de evento" if preview else "")
	if dialogue_lines.is_empty():
		dialogue_lines.append({"text":"Nenhuma fala disponível sem resolver as condições do evento.","sounds":[]})
	show_dialogue_line()
	dialogue.popup_centered(Vector2i(480,220))

func show_dialogue_line() -> void:
	var line: Dictionary = dialogue_lines[dialogue_index]
	dialogue.dialog_text = line.text
	dialogue_audio.stop()
	for sound in line.sounds:
		for folder in ["sound","wav","audio","data"]:
			var path := audio_root.path_join(folder).path_join(String(sound)+".wav")
			if FileAccess.file_exists(path):
				var stream := AudioStreamWAV.load_from_file(path)
				if stream != null:
					dialogue_audio.stream = stream
					dialogue_audio.play()
					break
	dialogue.ok_button_text = "Avançar" if dialogue_index+1 < dialogue_lines.size() else "Fechar"

func advance_dialogue() -> void:
	dialogue_index += 1
	if dialogue_index >= dialogue_lines.size():
		dialogue.hide()
		return
	show_dialogue_line()

func refresh_quest_status() -> void:
	var states := ["Disponível","Aceita — fale novamente com o Macaquinho","Concluída"]
	quest_status.text = "Missão inicial: %s | Bits: %d" % [states[starter_quest.stage],starter_quest.bits]

func open_starter_quest() -> void:
	if starter_quest.stage == 2:
		dialogue_lines.assign([{"text":"Uh, uh! Obrigado pela companhia!","sounds":[]}])
		dialogue_index = 0
		dialogue.title = "Macaquinho"
		show_dialogue_line()
		dialogue.popup_centered(Vector2i(480,220))
		return
	quest_next = starter_quest.stage+1
	quest_choice.dialog_text = "Você quer ajudar o macaquinho e fazer companhia a ele?" if quest_next == 1 else "O macaquinho está feliz com sua ajuda. Concluir missão e receber 100 bits?"
	quest_choice.ok_button_text = "Aceitar" if quest_next == 1 else "Concluir"
	quest_choice.popup_centered(Vector2i(480,220))

const NATIVE_SLOT_FIELDS := [0,6,2,7,4,3,5]

func equipment_model(item: Dictionary) -> int:
	var index := int(selected_model(0)/1000)-2
	return int(item.art[index]) if index >= 0 and index < item.art.size() else 0

func can_wear_item(item: Dictionary,slot: int) -> bool:
	if look_inputs.size() < 8 or slot < 1 or slot > 6:
		return false
	var model := equipment_model(item)
	var field := look_inputs[NATIVE_SLOT_FIELDS[slot]]
	for i in range(field.item_count):
		if model > 0 and field.get_item_id(i) == model:
			return true
	return false

func sync_equipment_appearance() -> void:
	if look_inputs.size() < 8 or not is_instance_valid(native_inventory):
		return
	for slot in range(1,7):
		var field := look_inputs[NATIVE_SLOT_FIELDS[slot]]
		field.select(0)
		var id := int(native_inventory.equipment.get(str(slot),0))
		if id == 0:
			continue
		var item: Dictionary = native_inventory.catalog.entries[id]
		var model := equipment_model(item)
		for i in range(field.item_count):
			if model > 0 and field.get_item_id(i) == model:
				field.select(i)
				break
	apply_look()

func open_native_battle() -> void:
	if not ready_map:
		return
	var frames: SpriteFrames = character.sprite_frames if is_instance_valid(character) else native_frames
	var record: Dictionary = npc_catalog.entries.get(17162,{})
	var enemy: SpriteFrames = null
	if not record.is_empty():
		enemy = character_catalog.build_npc(int(record.image),int(record.unknown_byte8)==1,int(record.image_enlarge))
	native_battle.open_battle(int(map.get("battle_bg",0)),pics,frames,enemy,"Macaquinho (teste)")

func open_reborn_lab() -> void:
	var lab := ProjectSettings.globalize_path("res://../tools/output/reborn_battle_lab")
	if not FileAccess.file_exists(lab.path_join("project.godot")):
		event_status.text = "Prepare o laboratório: python tools/prepare_reborn_battle.py gdre_export.zip"
		return
	var body := clampi(int(selected_model(0)/1000)-1,1,4)
	var head := maxi(0,selected_model(1)-(body+1)*1000-100)
	var args := PackedStringArray(["--path",lab,"--",audio_root,str(map.get("battle_bg",50)),str(body),str(head)])
	for id in native_inventory.equipment.values():
		args.append(str(id))
	var pid := OS.create_process(OS.get_executable_path(),args)
	event_status.text = "Laboratório aberto em processo separado." if pid > 0 else "Falha ao abrir laboratório."
