extends Node2D

var objects: Array[Sprite2D] = []
var depths: Array[float] = []
var debug_enabled := false
var depth_mode := 0
var active_depths: Array[float] = []
var names: Array[String] = []

func clear_objects() -> void:
    for item in objects:
        remove_child(item)
        item.queue_free()
    objects.clear()
    depths.clear()
    active_depths.clear()
    names.clear()
    queue_redraw()

var diagnostic := ""
var expected_count := 0

func _fail(message: String) -> int:
    diagnostic = message
    push_warning("[MapObjects] " + message)
    return 0

func load_objects(folder: String, bounds: Vector2) -> int:
    clear_objects()
    expected_count = 0
    diagnostic = ""
    var path := folder.path_join("manifest.json")
    print("[MapObjects] Loading ", ProjectSettings.globalize_path(path), " map size ", bounds)
    if not FileAccess.file_exists(path):
        return _fail("Manifesto ausente: " + path)
    var parser := JSON.new()
    if parser.parse(FileAccess.get_file_as_string(path)) != OK:
        return _fail("JSON inválido: " + parser.get_error_message())
    var data: Variant = parser.data
    if not data is Dictionary:
        return _fail("Manifesto não é um objeto JSON")
    var dimensions: Variant = data.get("map_dimensions")
    if not dimensions is Array or dimensions.size() != 2:
        return _fail("Dimensões ausentes ou inválidas")
    if not (dimensions[0] is float or dimensions[0] is int) or not (dimensions[1] is float or dimensions[1] is int):
        return _fail("Dimensões não numéricas")
    if float(dimensions[0]) != bounds.x or float(dimensions[1]) != bounds.y:
        return _fail("Dimensões divergentes: JSON %s / mapa %s" % [str(dimensions), str(bounds)])
    var rows: Variant = data.get("objects", [])
    if not rows is Array:
        return _fail("Lista de objetos inválida")
    expected_count = rows.size()
    for row in rows:
        if not row is Dictionary or not row.has_all(["file", "x", "y", "depth_y"]):
            push_warning("[MapObjects] Registro inválido")
            continue
        var filename := String(row["file"])
        if filename.is_empty() or filename != filename.get_file() or filename.get_extension().to_lower() != "png":
            push_warning("[MapObjects] Nome inválido: " + filename)
            continue
        var image_path := folder.path_join(filename)
        var texture: Texture2D = null
        if ResourceLoader.exists(image_path):
            texture = ResourceLoader.load(image_path) as Texture2D
        if texture == null:
            var image := Image.new()
            var error := image.load(ProjectSettings.globalize_path(image_path))
            if error == OK and not image.is_empty():
                texture = ImageTexture.create_from_image(image)
                print("[MapObjects] PNG direto: ", filename)
            else:
                push_warning("[MapObjects] Falha PNG: %s (%s)" % [image_path, error_string(error)])
                continue
        var item := Sprite2D.new()
        item.texture = texture
        item.centered = false
        item.position = Vector2(float(row["x"]), float(row["y"]))
        item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
        item.hide()
        add_child(item)
        objects.append(item)
        depths.append(float(row["depth_y"]))
        active_depths.append(float(row["depth_y"]))
        names.append(String(row.get("name", filename)))
    diagnostic = "Objetos: %d/%d carregados" % [objects.size(), expected_count]
    print("[MapObjects] ", diagnostic)
    if objects.is_empty():
        push_warning("[MapObjects] Nenhum objeto carregado")
    queue_redraw()
    return objects.size()

func update_depth(feet_y: float, enabled: bool, debug: bool) -> void:
    for i in range(objects.size()):
        var item := objects[i]
        var anchor := depths[i]
        if depth_mode == 1:
            anchor = item.position.y + item.texture.get_height() * 0.75
        elif depth_mode == 2:
            anchor = item.position.y + item.texture.get_height() * 0.5
        active_depths[i] = anchor
        item.visible = enabled and (depth_mode == 3 or feet_y < anchor)
    if debug_enabled != debug or debug:
        debug_enabled = debug
        queue_redraw()

func _draw() -> void:
    if not debug_enabled:
        return
    for i in range(objects.size()):
        var item := objects[i]
        var bounds := Rect2(item.position, item.texture.get_size())
        draw_rect(bounds, Color(1, 0.7, 0, 0.8), false, 2.0)
        draw_line(Vector2(bounds.position.x, active_depths[i]), Vector2(bounds.end.x, active_depths[i]), Color.RED, 3.0)
        var label := "%s Y:%d %s" % [names[i], int(active_depths[i]), "ON" if item.visible else "OFF"]
        draw_string(ThemeDB.fallback_font, bounds.position + Vector2(2, 14), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
