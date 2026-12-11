extends Node2D

var objects: Array[Sprite2D] = []
var depths: Array[float] = []
var debug_enabled := false

func clear_objects() -> void:
    for item in objects:
        remove_child(item)
        item.queue_free()
    objects.clear()
    depths.clear()
    queue_redraw()

func load_objects(folder: String, bounds: Vector2) -> int:
    clear_objects()
    var path := folder.path_join("manifest.json")
    if not FileAccess.file_exists(path):
        return 0
    var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
    if not data is Dictionary:
        return 0
    if data.get("map_dimensions") != [int(bounds.x), int(bounds.y)]:
        return 0
    for row in data.get("objects", []):
        var filename := String(row["file"])
        if filename != filename.get_file():
            continue
        var texture := ResourceLoader.load(folder.path_join(filename)) as Texture2D
        if texture == null:
            continue
        var item := Sprite2D.new()
        item.texture = texture
        item.centered = false
        item.position = Vector2(row["x"], row["y"])
        item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
        add_child(item)
        objects.append(item)
        depths.append(float(row["depth_y"]))
    queue_redraw()
    return objects.size()

func update_depth(feet_y: float, enabled: bool, debug: bool) -> void:
    for i in range(objects.size()):
        objects[i].visible = enabled and feet_y < depths[i]
    if debug_enabled != debug:
        debug_enabled = debug
        queue_redraw()

func _draw() -> void:
    if not debug_enabled:
        return
    for i in range(objects.size()):
        var item := objects[i]
        var bounds := Rect2(item.position, item.texture.get_size())
        draw_rect(bounds, Color(1, 0.7, 0, 0.8), false, 2.0)
        draw_line(Vector2(bounds.position.x, depths[i]), Vector2(bounds.end.x, depths[i]), Color.RED, 3.0)
