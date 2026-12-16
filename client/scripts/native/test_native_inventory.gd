extends SceneTree
const Grid = preload("res://scripts/native/inventory_grid.gd")
const Catalog = preload("res://scripts/native/item_catalog.gd")
func _initialize() -> void:
	var g := Grid.new()
	assert(g.add(1,2,2))
	assert(g.add(1,2,2))
	assert(g.stacks[0].quantity == 2)
	assert(not g.move(0,4))
	assert(g.add(2,1,1))
	assert(not g.move(0,2))
	assert(g.move(0,10))
	var d := PackedByteArray()
	d.resize(451)
	d[0] = 3
	d[1] = 67
	d[2] = 66
	d[3] = 65
	d.encode_u16(16,(123+9)^61379)
	d[406] = (2+9)^154
	d[407] = (1+9)^154
	var c := Catalog.new()
	assert(c.parse(d))
	assert(c.entries[123].name == "ABC")
	assert(c.entries[123].width == 2)
	print("Native inventory tests OK")
	quit()
