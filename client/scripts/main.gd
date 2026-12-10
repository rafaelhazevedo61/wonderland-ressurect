extends Control

const ASSET_ROOT := "res://assets/generated"
@onready var picker: OptionButton = $HUD/CharacterPicker
@onready var animations: OptionButton = $HUD/AnimationPicker
@onready var status: Label = $HUD/Status
@onready var sprite: AnimatedSprite2D = $Character

func _ready() -> void:
    picker.item_selected.connect(_select_character)
    animations.item_selected.connect(_select_animation)
    resized.connect(_center_character)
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
