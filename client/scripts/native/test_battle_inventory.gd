extends SceneTree
const Model = preload("res://scripts/native/battle_inventory.gd")
class TestModel extends Model:
	func save_state() -> bool:
		return true
func _initialize() -> void:
	var m := TestModel.new()
	assert(m.toggle_equip("stick"))
	assert(m.stat("attack") == 12)
	assert(m.toggle_equip("cloth"))
	assert(m.start())
	assert(not m.toggle_equip("stick"))
	m.act("attack")
	assert(m.enemy_hp == 26 and m.hp == 45)
	m.act("potion")
	assert(m.bag.potion == 2)
	while m.active:
		m.act("attack")
	assert(m.wins == 1 and m.bits == 20 and m.bag.shell == 1)
	m.act("attack")
	assert(m.bits == 20)
	assert(m.start())
	m.act("flee")
	assert(not m.active and m.bits == 20)
	print("Battle inventory model OK")
	quit()
