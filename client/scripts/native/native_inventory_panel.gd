extends Window
const Catalog = preload("res://scripts/native/item_catalog.gd")
const Grid = preload("res://scripts/native/inventory_grid.gd")
const Pictures = preload("res://scripts/native/picture_catalog.gd")
const SAVE := "user://native_inventory.json"
var catalog := Catalog.new()
var bag := Grid.new()
var icons := Pictures.new()
var cells: Array[Button] = []
var selected := -1
var status: Label
var picker: OptionButton
var details: Label
func configure(root: String) -> void:
	catalog.load_table(root.path_join("data/Item.dat"))
	icons.load_folder(root.path_join("pic"))
	load_bag()
func _ready() -> void:
	title = "Inventário nativo"
	size = Vector2i(530,460)
	transient = true
	exclusive = true
	close_requested.connect(hide)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	status = Label.new()
	box.add_child(status)
	var row := HBoxContainer.new()
	box.add_child(row)
	var grid := GridContainer.new()
	grid.columns = 5
	row.add_child(grid)
	for i in range(50):
		var button := Button.new()
		button.custom_minimum_size = Vector2(34,34)
		button.expand_icon = true
		button.pressed.connect(click_cell.bind(i))
		grid.add_child(button)
		cells.append(button)
	details = Label.new()
	details.custom_minimum_size.x = 280
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(details)
	picker = OptionButton.new()
	box.add_child(picker)
	var ids := catalog.entries.keys()
	ids.sort()
	for id in ids:
		picker.add_item("%d — %s" % [id,catalog.entries[id].name],id)
	var add_button := Button.new()
	add_button.text = "Adicionar item (debug)"
	add_button.pressed.connect(add_item)
	box.add_child(add_button)
	refresh()
func open_panel() -> void:
	refresh()
	popup_centered()
func add_item() -> void:
	if picker.selected < 0:
		return
	var id := picker.get_selected_id()
	var item: Dictionary = catalog.entries[id]
	var old := bag.stacks.duplicate(true)
	if bag.add(id,item.width,item.height):
		if not save_bag():
			bag.stacks.assign(old)
	refresh()
func click_cell(cell: int) -> void:
	for i in range(bag.stacks.size()):
		var s := bag.stacks[i]
		if Rect2i(int(s.cell)%5,int(int(s.cell)/5),s.w,s.h).has_point(Vector2i(cell%5,int(cell/5))):
			selected = i
			refresh()
			return
	if selected >= 0:
		var old := bag.stacks.duplicate(true)
		if bag.move(selected,cell) and not save_bag():
			bag.stacks.assign(old)
		selected = -1
	refresh()
func refresh() -> void:
	status.text = catalog.diagnostic + " | %d pilhas" % bag.stacks.size()
	for button in cells:
		button.text = ""
		button.icon = null
		button.tooltip_text = ""
		button.modulate = Color.WHITE
	for i in range(bag.stacks.size()):
		var s := bag.stacks[i]
		var item: Dictionary = catalog.entries[s.id]
		for y in range(s.h):
			for x in range(s.w):
				var button := cells[s.cell+y*5+x]
				button.modulate = Color.LIGHT_BLUE if selected == i else Color.BEIGE
				button.tooltip_text = "%s | ID %d | Nível %d" % [item.name,s.id,item.level]
		var anchor := cells[s.cell]
		anchor.icon = icons.texture("%d.bmp" % item.icon)
		anchor.text = str(s.quantity) if anchor.icon != null else str(s.id)
	details.text = "Selecione um item. Clique em uma célula vazia para mover."
	if selected >= 0 and selected < bag.stacks.size():
		var s := bag.stacks[selected]
		var item: Dictionary = catalog.entries[s.id]
		details.text = "%s\nID: %d\nNível: %d\nQuantidade: %d\nDimensões: %dx%d\n%s" % [item.name,s.id,item.level,s.quantity,s.w,s.h,item.description]
func save_bag() -> bool:
	var f := FileAccess.open(SAVE,FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(bag.stacks))
	f.close()
	return true
func load_bag() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not data is Array:
		return
	for s in data:
		if not s is Dictionary:
			continue
		var id := int(s.get("id",0))
		if not catalog.entries.has(id):
			continue
		var item: Dictionary = catalog.entries[id]
		var cell := int(s.get("cell",-1))
		var quantity := int(s.get("quantity",0))
		if quantity > 0 and quantity <= 99 and bag.fits(cell,item.width,item.height):
			bag.stacks.append({"id":id,"cell":cell,"w":item.width,"h":item.height,"quantity":quantity})
