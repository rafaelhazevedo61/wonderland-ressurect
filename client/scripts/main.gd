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
    resized.connect(_clamp_character)
    movement.toggled.connect(_movement_toggled)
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
    sprite.position = size / 2.0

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
    if picker.get_popup().visible or animations.get_popup().visible or not get_window().has_focus():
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
        sprite.position += direction.normalized() * move_speed * delta
        _clamp_character()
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
    margin = margin.min(size / 2.0)
    sprite.position = sprite.position.clamp(margin, size - margin)
