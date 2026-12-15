extends Window
const Model = preload("res://scripts/native/battle_inventory.gd")
var model := Model.new()
var status: Label
var inventory: Label
var actions := {}
var equipment_buttons := {}
func _ready() -> void:
	title = "Batalha e inventário"
	size = Vector2i(460,390)
	exclusive = true
	transient = true
	close_requested.connect(func():
		if model.active:
			model.act("flee")
		hide())
	model.load_state()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,12)
	add_child(margin)
	var box := VBoxContainer.new()
	margin.add_child(box)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(status)
	for key in ["attack","defend","potion","flee"]:
		var button := Button.new()
		button.text = {"attack":"Atacar","defend":"Defender","potion":"Usar poção","flee":"Fugir"}[key]
		button.pressed.connect(run_action.bind(key))
		box.add_child(button)
		actions[key] = button
	inventory = Label.new()
	box.add_child(inventory)
	for id in ["stick","cloth"]:
		var button := Button.new()
		button.pressed.connect(equip.bind(id))
		box.add_child(button)
		equipment_buttons[id] = button
	refresh()
func open_panel(battle: bool) -> void:
	if battle:
		model.start()
	refresh()
	popup_centered()
func run_action(key: String) -> void:
	model.act(key)
	refresh()
func equip(id: String) -> void:
	model.toggle_equip(id)
	refresh()
func refresh() -> void:
	status.text = "Turno %d | Vida %d/50 | Caranguejo %d/36\n%s" % [model.turn,model.hp,model.enemy_hp,model.message]
	inventory.text = "Bits de batalha: %d | Vitórias: %d\nAtaque: %d | Defesa: %d\nPoções: %d | Conchas: %d" % [model.bits,model.wins,model.stat("attack"),model.stat("defense"),model.bag.potion,model.bag.shell]
	for key in actions:
		actions[key].disabled = not model.active or (key == "potion" and (model.bag.potion == 0 or model.hp == 50))
	for id in equipment_buttons:
		var slot: String = Model.ITEMS[id].slot
		equipment_buttons[id].text = ("Desequipar " if model.equipped[slot] == id else "Equipar ") + Model.ITEMS[id].name
		equipment_buttons[id].disabled = model.active or model.bag[id] == 0
