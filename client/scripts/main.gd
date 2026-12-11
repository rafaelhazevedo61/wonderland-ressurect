extends Control

const ASSET_ROOT := "res://assets/generated"
@export var move_speed: float = 180.0
var facing: String = "down"
var was_moving := false
var active_walk := ""
@onready var movement: CheckButton = $HUD/Movement
@onready var picker: OptionButton = $HUD/CharacterPicker
@onready var animations: OptionButton = $HUD/AnimationPicker
@onready var status: Label = $HUD/Status
@onready var sprite: AnimatedSprite2D = $Character

func _ready() -> void:
    picker.item_selected.connect(_select_character)
    animations.item_selected.connect(_select_animation)
    resized.connect(func():
        if not is_instance_valid(collision) or not collision.button_pressed:
            _clamp_character())
    movement.toggled.connect(_movement_toggled)
    _setup_maps()
    _center_character()
    var dir := DirAccess.open(ASSET_ROOT)
    if dir != null:
        var folders := dir.get_directories()
        folders.sort()
        for folder in folders:
            if ResourceLoader.exists(ASSET_ROOT.path_join(folder).path_join("frames.tres")):
                picker.add_item(folder)
    if picker.item_count == 0:
        status.text = "Nenhum personagem local. Execute o exportador Godot."
        picker.disabled = true
        animations.disabled = true
        return
    var index := 0
    for i in range(picker.item_count):
        if picker.get_item_text(i) == "demo":
            index = i
            break
    picker.select(index)
    _select_character(index)

func _center_character() -> void:
    sprite.position = _world_size() / 2.0
    _ensure_spawn()

func _select_character(index: int) -> void:
    _center_character()
    facing = "down"
    was_moving = false
    active_walk = ""
    sprite.stop()
    sprite.sprite_frames = null
    animations.clear()
    animations.disabled = true
    var character := picker.get_item_text(index)
    var resource := ResourceLoader.load(ASSET_ROOT.path_join(character).path_join("frames.tres")) as SpriteFrames
    if resource == null:
        status.text = "Falha ao carregar " + character
        return
    sprite.sprite_frames = resource
    for animation in resource.get_animation_names():
        if resource.get_frame_count(animation) > 0:
            animations.add_item(animation)
    if animations.item_count == 0:
        status.text = "Nenhuma animação disponível."
        return
    animations.disabled = false
    var selected := 0
    for i in range(animations.item_count):
        if animations.get_item_text(i) == "idle_down":
            selected = i
            break
    animations.select(selected)
    _select_animation(selected)

func _select_animation(index: int) -> void:
    var animation := animations.get_item_text(index)
    sprite.stop()
    sprite.play(animation)
    status.text = picker.get_item_text(picker.selected) + " | " + animation
    movement.set_pressed_no_signal(false)
    active_walk = ""

func _movement_toggled(enabled: bool) -> void:
    if enabled:
        picker.release_focus()
        animations.release_focus()
        movement.release_focus()
        was_moving = false
        active_walk = ""
        _play_direction(false)
    else:
        _play_direction(false)

func _physics_process(delta: float) -> void:
    if not movement.button_pressed or sprite.sprite_frames == null:
        return
    if picker.get_popup().visible or animations.get_popup().visible or map_picker.get_popup().visible or not get_window().has_focus():
        _play_direction(false)
        return
    var direction := Vector2.ZERO
    if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
        direction.x -= 1
    if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
        direction.x += 1
    if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
        direction.y -= 1
    if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
        direction.y += 1
    var moving := direction != Vector2.ZERO
    if moving:
        if direction.x != 0 and direction.y != 0:
            facing = ("down" if direction.y > 0 else "up") + "_" + ("right" if direction.x > 0 else "left")
        elif direction.x != 0:
            facing = "right" if direction.x > 0 else "left"
        else:
            facing = "down" if direction.y > 0 else "up"
        var before := sprite.position
        var displacement := direction.normalized() * move_speed * delta
        if collision.button_pressed and not terrain.cells.is_empty():
            sprite.position = terrain.move_feet(sprite.position + FOOT_OFFSET, displacement) - FOOT_OFFSET
        else:
            sprite.position += displacement
            _clamp_character()
        moving = not sprite.position.is_equal_approx(before)
    _play_direction(moving)
    was_moving = moving

func _play_direction(moving: bool) -> void:
    var frames := sprite.sprite_frames
    if frames == null:
        return
    var walk := "walk_" + facing
    if moving and frames.has_animation(walk) and frames.get_frame_count(walk) > 0:
        if active_walk != walk:
            sprite.play(walk)
            active_walk = walk
        status.text = "WALK | " + facing + " | " + walk
        return
    active_walk = ""
    # Never play a mixed or wrong-direction fallback as a walking animation.
    var candidates := ["idle_" + facing, walk, String(sprite.animation), "idle_down"]
    for candidate in candidates:
        if frames.has_animation(candidate) and frames.get_frame_count(candidate) > 0:
            if sprite.animation != candidate or sprite.is_playing() or sprite.frame != 0:
                sprite.stop()
                sprite.animation = candidate
                sprite.set_frame_and_progress(0, 0.0)
            status.text = ("WALK (pose)" if moving else "IDLE") + " | " + facing + " | " + candidate
            return

func _clamp_character() -> void:
    var margin := Vector2(24, 24)
    if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(sprite.animation):
        var frames := sprite.sprite_frames
        if frames.get_frame_count(sprite.animation) > 0:
            var texture := frames.get_frame_texture(sprite.animation, 0)
            if texture != null:
                margin = texture.get_size() * sprite.scale.abs() / 2.0
    var bounds := _world_size()
    margin = margin.min(bounds / 2.0)
    sprite.position = sprite.position.clamp(margin, bounds - margin)

const MAP_ROOT := "res://assets/generated/maps"
var map_picker: OptionButton
var map_sprite: Sprite2D
var camera: Camera2D
var coordinates: Label
var zoom_slider: HSlider

func _setup_maps() -> void:
    map_sprite = Sprite2D.new()
    map_sprite.centered = false
    map_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    add_child(map_sprite)
    move_child(map_sprite, sprite.get_index())
    camera = Camera2D.new()
    sprite.add_child(camera)
    camera.enabled = false
    var hud := $HUD
    var layer := CanvasLayer.new()
    add_child(layer)
    hud.reparent(layer, false)
    map_picker = OptionButton.new()
    hud.add_child(map_picker)
    map_picker.add_item("Character Lab (sem mapa)")
    var dir := DirAccess.open(MAP_ROOT)
    if dir != null:
        var names := dir.get_files()
        names.sort()
        for name in names:
            if name.get_extension().to_lower() == "jpg" and ResourceLoader.exists(MAP_ROOT.path_join(name)):
                map_picker.add_item(name)
    map_picker.item_selected.connect(_select_map)
    zoom_slider = HSlider.new()
    zoom_slider.min_value = 0.25
    zoom_slider.max_value = 2.0
    zoom_slider.step = 0.25
    zoom_slider.value = 1.0
    hud.add_child(zoom_slider)
    zoom_slider.value_changed.connect(_set_zoom)
    coordinates = Label.new()
    hud.add_child(coordinates)
    collision = CheckButton.new()
    collision.text = "Colisões terrestres"
    collision.toggled.connect(_collision_changed)
    hud.add_child(collision)
    debug_grid = CheckButton.new()
    debug_grid.text = "Mostrar terreno"
    debug_grid.toggled.connect(func(on: bool): overlay.visible = on and not terrain.cells.is_empty())
    hud.add_child(debug_grid)
    overlay = Sprite2D.new()
    overlay.centered = false
    overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    overlay.scale = Vector2(20, 20)
    add_child(overlay)
    move_child(overlay, sprite.get_index())
    overlay.hide()
    _setup_objects(hud)
    _select_map(0)

func _world_size() -> Vector2:
    if is_instance_valid(map_sprite) and map_sprite.texture != null:
        return map_sprite.texture.get_size()
    return size

func _select_map(index: int) -> void:
    map_sprite.texture = null
    if index > 0:
        map_sprite.texture = ResourceLoader.load(MAP_ROOT.path_join(map_picker.get_item_text(index))) as Texture2D
    var enabled := map_sprite.texture != null
    sprite.scale = Vector2.ONE if enabled else Vector2(3, 3)
    camera.enabled = enabled
    zoom_slider.editable = enabled
    if enabled:
        camera.limit_left = 0
        camera.limit_top = 0
        camera.limit_right = int(_world_size().x)
        camera.limit_bottom = int(_world_size().y)
        camera.make_current()
    _load_terrain(index)
    _load_objects(index)
    _center_character()
    if not collision.button_pressed:
        _clamp_character()
    camera.reset_smoothing()
    map_picker.release_focus()

func _set_zoom(value: float) -> void:
    camera.zoom = Vector2(value, value)
    zoom_slider.release_focus()

func _process(_delta: float) -> void:
    if is_instance_valid(object_layer):
        object_layer.update_depth(sprite.position.y + FOOT_OFFSET.y, occlusion.button_pressed, object_debug.button_pressed)
    if is_instance_valid(coordinates):
        coordinates.text = "X: %.0f | Y: %.0f | Zoom: %.2f" % [sprite.position.x, sprite.position.y, zoom_slider.value]
        if not terrain.cells.is_empty():
            coordinates.text += " | Terreno: %d" % terrain.terrain(sprite.position + FOOT_OFFSET)

const TerrainGrid = preload("res://scripts/terrain_grid.gd")
const FOOT_OFFSET := Vector2(0, 36)
var terrain := TerrainGrid.new()
var collision: CheckButton
var debug_grid: CheckButton
var overlay: Sprite2D

func _load_terrain(index: int) -> void:
    terrain.cells.clear()
    var available := false
    if index > 0 and map_sprite.texture != null:
        var path := MAP_ROOT.path_join(map_picker.get_item_text(index).get_basename() + ".terrain.json")
        available = terrain.load_grid(path, _world_size())
    collision.disabled = not available
    collision.set_pressed_no_signal(available)
    debug_grid.disabled = not available
    overlay.texture = terrain.debug_texture() if available else null
    overlay.visible = available and debug_grid.button_pressed

func _ensure_spawn() -> void:
    if not is_instance_valid(collision) or not collision.button_pressed:
        return
    var point := terrain.spawn_near(sprite.position + FOOT_OFFSET)
    if point.x >= 0:
        sprite.position = point - FOOT_OFFSET
    else:
        collision.set_pressed_no_signal(false)
        collision.disabled = true
        push_warning("No walkable spawn in terrain grid")

func _collision_changed(on: bool) -> void:
    collision.release_focus()
    if on:
        _ensure_spawn()

const MapObjects = preload("res://scripts/map_objects.gd")
var object_layer := MapObjects.new()
var occlusion: CheckButton
var object_debug: CheckButton
var object_status: Label

func _setup_objects(hud: Node) -> void:
    add_child(object_layer)
    object_layer.z_index = 1
    occlusion = CheckButton.new()
    occlusion.text = "Oclusão experimental"
    occlusion.toggled.connect(func(_on: bool): occlusion.release_focus())
    hud.add_child(occlusion)
    object_debug = CheckButton.new()
    object_debug.text = "Mostrar profundidade"
    object_debug.toggled.connect(func(_on: bool): object_debug.release_focus())
    hud.add_child(object_debug)
    var depth_picker := OptionButton.new()
    for label in ["Profundidade: original", "Profundidade: 75%", "Profundidade: 50%", "Cobertura: sempre visível"]:
        depth_picker.add_item(label)
    depth_picker.item_selected.connect(func(index: int):
        object_layer.depth_mode = index
        depth_picker.release_focus())
    hud.add_child(depth_picker)
    object_status = Label.new()
    hud.add_child(object_status)

func _load_objects(index: int) -> void:
    object_layer.clear_objects()
    var count := 0
    if index > 0 and map_sprite.texture != null:
        count = object_layer.load_objects(MAP_ROOT.path_join(map_picker.get_item_text(index).get_basename() + ".objects"), _world_size())
    occlusion.set_pressed_no_signal(false)
    object_debug.set_pressed_no_signal(false)
    occlusion.disabled = count == 0
    object_debug.disabled = count == 0
    occlusion.text = "Oclusão experimental (%d)" % count
    object_status.text = object_layer.diagnostic if index > 0 and map_sprite.texture != null else "Sem mapa"
    occlusion.tooltip_text = object_status.text
    object_debug.tooltip_text = object_status.text
    object_layer.update_depth(0.0, false, false)
