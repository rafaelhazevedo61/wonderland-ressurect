extends RefCounted

var cells := PackedByteArray()
var cols: int
var rows: int
var bounds := Vector2.ZERO

func load_grid(path: String, expected: Vector2) -> bool:
    cells.clear()
    if not FileAccess.file_exists(path):
        return false
    var data = JSON.parse_string(FileAccess.get_file_as_string(path))
    if not data is Dictionary:
        return false
    cols = int(data.get("cols", 0))
    rows = int(data.get("rows", 0))
    bounds = Vector2(float(data.get("width", 0)), float(data.get("height", 0)))
    if bounds != expected or cols != int(bounds.x / 20) + 1 or rows != int(bounds.y / 20) + 1:
        return false
    var encoded = data.get("cells", "")
    if not encoded is String or encoded.length() != cols * rows * 2:
        return false
    var regex := RegEx.new()
    regex.compile("^[0-9a-fA-F]+$")
    if regex.search(encoded) == null:
        return false
    cells = encoded.hex_decode()
    return cells.size() == cols * rows

func terrain(p: Vector2) -> int:
    if cells.is_empty() or p.x < 0 or p.y < 0 or p.x >= bounds.x or p.y >= bounds.y:
        return -1
    return cells[int(p.x / 20) * rows + int(p.y / 20)]

func allowed(p: Vector2) -> bool:
    for offset in [Vector2.ZERO, Vector2(-5, -3), Vector2(5, -3), Vector2(-5, 3), Vector2(5, 3)]:
        if terrain(p + offset) != 0:
            return false
    return true

func move_feet(p: Vector2, displacement: Vector2) -> Vector2:
    var steps := maxi(1, ceili(displacement.length() / 4.0))
    var step := displacement / steps
    for i in range(steps):
        var x := p + Vector2(step.x, 0)
        var y := p + Vector2(0, step.y)
        if allowed(x) and allowed(y) and allowed(p + step):
            p += step
        elif allowed(x):
            p = x
        elif allowed(y):
            p = y
    return p

func spawn_near(p: Vector2) -> Vector2:
    if allowed(p):
        return p
    var best := Vector2(-1, -1)
    var distance := INF
    for x in range(cols):
        for y in range(rows):
            var candidate := Vector2(x * 20 + 10, y * 20 + 10)
            if allowed(candidate) and candidate.distance_squared_to(p) < distance:
                best = candidate
                distance = candidate.distance_squared_to(p)
    return best

func debug_texture() -> ImageTexture:
    var im := Image.create(cols, rows, false, Image.FORMAT_RGBA8)
    for x in range(cols):
        for y in range(rows):
            var value := cells[x * rows + y]
            var color := Color(0.1, 0.9, 0.2, 0.32) if value == 0 else Color(0.9, 0.1, 0.1, 0.4)
            if value == 2:
                color = Color(0.1, 0.3, 1.0, 0.4)
            im.set_pixel(x, y, color)
    return ImageTexture.create_from_image(im)
