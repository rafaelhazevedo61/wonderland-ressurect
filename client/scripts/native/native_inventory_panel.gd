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
var query: LineEdit
var category: OptionButton
var page_label: Label
var page := 0
var matches: Array = []
var sorted_ids: Array = []
var locale := {}
var root_path := ""
var equipment := {}
var equipment_buttons: Array[Button] = []
const SLOT_NAMES = ["Chapéu","Roupa (2)","Arma","Acessório","Calçado","Roupa (6)"]
var appearance_validator: Callable
signal equipment_changed
var feedback := ""
const Cell = preload("res://scripts/native/inventory_cell.gd")
func display_name(id: int) -> String:
	var item: Dictionary = catalog.entries[id]
	var translated := String(locale.get(str(id),{}).get("name",""))
	return translated if not translated.is_empty() else String(item.name)
func display_description(id: int) -> String:
	var translated := String(locale.get(str(id),{}).get("description",""))
	return translated if not translated.is_empty() else String(catalog.entries[id].description)
func item_icon(id: int) -> Texture2D:
	return icons.texture("%d.bmp" % catalog.entries[id].icon)

func configure(root: String) -> void:
	root_path = root
	var translated = JSON.parse_string(FileAccess.get_file_as_string("res://data/items_pt_br.json"))
	if translated is Dictionary:
		locale = translated
	catalog.load_table(root.path_join("data/Item.dat"))
	sorted_ids = catalog.entries.keys()
	sorted_ids.sort()
	icons.load_folder(root.path_join("pic"))
	load_bag()
func _ready() -> void:
	title = "Inventário nativo"
	size = Vector2i(540,470)
	transient = true
	exclusive = true
	close_requested.connect(hide)
	var outer := VBoxContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(outer)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	status = Label.new()
	box.add_child(status)
	var row := HBoxContainer.new()
	box.add_child(row)
	var grid := GridContainer.new()
	grid.columns = 5
	row.add_child(grid)
	for i in range(50):
		var button := Cell.new()
		button.panel = self
		button.cell = i
		button.custom_minimum_size = Vector2(27,27)
		button.expand_icon = true
		button.pressed.connect(click_cell.bind(i))
		grid.add_child(button)
		cells.append(button)
	details = Label.new()
	details.custom_minimum_size.x = 160
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(details)
	picker = OptionButton.new()
	picker.fit_to_longest_item = false
	box.add_child(picker)
	var filters := HBoxContainer.new()
	box.add_child(filters)
	query = LineEdit.new()
	query.placeholder_text = "Buscar nome ou ID"
	query.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filters.add_child(query)
	category = OptionButton.new()
	category.add_item("Todos os tipos",-1)
	var types := {}
	for id in sorted_ids:
		types[int(catalog.entries[id].type)] = true
	var type_ids := types.keys()
	type_ids.sort()
	for type_id in type_ids:
		category.add_item("Tipo %d" % type_id,type_id)
	filters.add_child(category)
	query.text_changed.connect(func(_value: String): filter_items())
	category.item_selected.connect(func(_index: int): filter_items())
	var pages := HBoxContainer.new()
	box.add_child(pages)
	for delta in [-1,1]:
		var nav := Button.new()
		nav.text = "Anterior" if delta < 0 else "Próxima"
		nav.pressed.connect(change_page.bind(delta))
		pages.add_child(nav)
	page_label = Label.new()
	pages.add_child(page_label)
	filter_items()
	var equipment_grid := GridContainer.new()
	equipment_grid.columns = 3
	box.add_child(equipment_grid)
	for slot in range(1,7):
		var button := Button.new()
		button.custom_minimum_size = Vector2(100,34)
		button.expand_icon = true
		button.pressed.connect(equipment_click.bind(slot))
		equipment_grid.add_child(button)
		equipment_buttons.append(button)
	var hint := Label.new()
	hint.text = "Selecione um item e clique no slot correspondente. Clique sem seleção para retirar."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint)
	var add_button := Button.new()
	add_button.text = "Adicionar item (debug)"
	add_button.pressed.connect(add_item)
	outer.add_child(add_button)
	refresh()
func open_panel() -> void:
	selected = -1
	refresh()
	var available := get_tree().root.get_visible_rect().size
	popup_centered(Vector2i(maxi(200,mini(540,int(available.x)-24)),maxi(160,mini(470,int(available.y)-48))))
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
func filter_items() -> void:
	matches.clear()
	var term := query.text.strip_edges().to_lower()
	var kind := category.get_selected_id()
	for id in sorted_ids:
		var item: Dictionary = catalog.entries[id]
		if kind != -1 and item.type != kind:
			continue
		if term.is_empty() or str(id).contains(term) or display_name(id).to_lower().contains(term) or String(item.name).to_lower().contains(term):
			matches.append(id)
	page = 0
	render_page()
func change_page(delta: int) -> void:
	page = clampi(page+delta,0,maxi(0,ceili(matches.size()/50.0)-1))
	render_page()
func render_page() -> void:
	picker.clear()
	for i in range(page*50,mini(matches.size(),page*50+50)):
		var id: int = matches[i]
		var tex := item_icon(id)
		var label := "%d — %s" % [id,display_name(id)]
		if tex != null:
			picker.add_icon_item(tex,label,id)
		else:
			picker.add_item(label,id)
	page_label.text = "%d itens | Página %d/%d" % [matches.size(),page+1,maxi(1,ceili(matches.size()/50.0))]
func stack_at(cell: int) -> int:
	for i in range(bag.stacks.size()):
		var s := bag.stacks[i]
		if Rect2i(int(s.cell)%5,int(int(s.cell)/5),s.w,s.h).has_point(Vector2i(cell%5,int(cell/5))):
			return i
	return -1
func move_stack(index: int,cell: int) -> void:
	var old := bag.stacks.duplicate(true)
	if bag.move(index,cell):
		if not save_bag():
			bag.stacks.assign(old)
			feedback = "Falha ao salvar."
		else:
			feedback = "Item movido."
	else:
		feedback = "Destino inválido."
	selected = -1
	refresh()
func click_cell(cell: int) -> void:
	var hit := stack_at(cell)
	if selected >= 0 and (hit == -1 or hit == selected):
		move_stack(selected,cell)
	else:
		selected = hit
		refresh()

func refresh() -> void:
	for slot in range(1,7):
		var button := equipment_buttons[slot-1]
		var id := int(equipment.get(str(slot),0))
		button.text = SLOT_NAMES[slot-1] if id == 0 else display_name(id)
		button.icon = null if id == 0 else item_icon(id)
		button.tooltip_text = SLOT_NAMES[slot-1] + (" | " + display_name(id) if id != 0 else " | Vazio")
	status.text = catalog.diagnostic + " | %d pilhas | " % bag.stacks.size() + feedback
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
				button.tooltip_text = "%s | ID %d | Nível %d" % [display_name(s.id),s.id,item.level]
		var anchor := cells[s.cell]
		anchor.icon = icons.texture("%d.bmp" % item.icon)
		anchor.text = str(s.quantity) if anchor.icon != null else str(s.id)
	details.text = "Selecione um item. Clique em uma célula vazia para mover."
	if selected >= 0 and selected < bag.stacks.size():
		var s := bag.stacks[selected]
		var item: Dictionary = catalog.entries[s.id]
		details.text = "%s\nID: %d\nNível: %d\nQuantidade: %d\nDimensões: %dx%d\n%s" % [display_name(s.id),s.id,item.level,s.quantity,s.w,s.h,display_description(s.id)]
func save_bag() -> bool:
	var f := FileAccess.open(SAVE,FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"version":2,"bag":bag.stacks,"equipment":equipment}))
	f.close()
	return true
func load_bag() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if data is Dictionary:
		var saved = data.get("equipment",{})
		if saved is Dictionary:
			for key in saved:
				var id := int(saved[key])
				if int(key) in range(1,7) and catalog.entries.has(id) and int(catalog.entries[id].slot) == int(key):
					equipment[str(key)] = id
		data = data.get("bag",[])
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

func equipment_click(slot: int) -> void:
	var key := str(slot)
	var previous := int(equipment.get(key,0))
	var old_bag := bag.stacks.duplicate(true)
	var old_equipment := equipment.duplicate()
	if selected >= 0 and selected < bag.stacks.size():
		var stack := bag.stacks[selected]
		var id := int(stack.id)
		var item: Dictionary = catalog.entries[id]
		if int(item.slot) != slot:
			feedback = "Slot correto: %s (ID %d)." % [SLOT_NAMES[int(item.slot)-1],int(item.slot)] if int(item.slot) in range(1,7) else "Item não equipável."
			refresh()
			return
		if not appearance_validator.is_valid() or not appearance_validator.call(item,slot):
			feedback = "Slot correto, mas arte indisponível para o corpo atual."
			refresh()
			return
		stack.quantity -= 1
		if stack.quantity == 0:
			bag.stacks.remove_at(selected)
		equipment[key] = id
	else:
		if previous == 0:
			return
		equipment.erase(key)
	if previous != 0:
		var item: Dictionary = catalog.entries[previous]
		if not bag.add(previous,item.width,item.height):
			bag.stacks.assign(old_bag)
			equipment = old_equipment
			feedback = "Sem espaço no inventário."
			refresh()
			return
	if not save_bag():
		bag.stacks.assign(old_bag)
		equipment = old_equipment
		feedback = "Falha ao salvar."
	else:
		feedback = "Equipamento atualizado."
		equipment_changed.emit()
	selected = -1
	refresh()
