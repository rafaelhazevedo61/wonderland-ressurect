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
	d[12] = 67
	d[13] = 66
	d[14] = 65
	d[146] = 3
	d[398] = 90
	d[399] = 89
	d[400] = 88
	d.encode_u16(16,(123+9)^61379)
	d[406] = (2+9)^154
	d[407] = (1+9)^154
	var c := Catalog.new()
	assert(c.parse(d))
	assert(c.entries[123].name == "ABC")
	assert(c.entries[123].width == 2)
	assert(c.entries[123].description == "XYZ")
	print("Native inventory tests OK")
	quit()
