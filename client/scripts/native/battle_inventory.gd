extends RefCounted
const SAVE := "user://battle_inventory.json"
const ITEMS := {
	"stick":{"name":"Bastão de madeira","slot":"weapon","attack":4,"defense":0},
	"cloth":{"name":"Roupa de tecido","slot":"armor","attack":0,"defense":2},
	"potion":{"name":"Poção pequena","slot":"","attack":0,"defense":0},
	"shell":{"name":"Concha","slot":"","attack":0,"defense":0}
}
var bag := {"stick":1,"cloth":1,"potion":3,"shell":0}
var equipped := {"weapon":"","armor":""}
var bits := 0
var wins := 0
var hp := 50
var enemy_hp := 0
var turn := 0
var active := false
var message := ""
func load_state() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not data is Dictionary:
		return
	for id in ITEMS:
		bag[id] = maxi(0,int(data.get("bag",{}).get(id,bag[id])))
	for slot in equipped:
		var id := String(data.get("equipped",{}).get(slot,""))
		if ITEMS.has(id) and ITEMS[id].slot == slot and bag[id] > 0:
			equipped[slot] = id
	bits = maxi(0,int(data.get("bits",0)))
	wins = maxi(0,int(data.get("wins",0)))
func save_state() -> bool:
	var f := FileAccess.open(SAVE,FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"bag":bag,"equipped":equipped,"bits":bits,"wins":wins}))
	f.close()
	return true
func stat(key: String) -> int:
	var value := 8 if key == "attack" else 2
	for id in equipped.values():
		if ITEMS.has(id):
			value += int(ITEMS[id][key])
	return value
func toggle_equip(id: String) -> bool:
	if active or not ITEMS.has(id) or bag.get(id,0) < 1:
		return false
	var slot: String = ITEMS[id].slot
	if slot.is_empty():
		return false
	var old: String = equipped[slot]
	equipped[slot] = "" if old == id else id
	if not save_state():
		equipped[slot] = old
		return false
	return true
func start() -> bool:
	if active:
		return false
	hp = 50
	enemy_hp = 36
	turn = 1
	active = true
	message = "Um caranguejo apareceu!"
	return true
func act(action: String) -> void:
	if not active:
		return
	var defending := false
	match action:
		"attack":
			var damage := maxi(1,stat("attack")-2)
			enemy_hp = maxi(0,enemy_hp-damage)
			message = "Você causou %d de dano." % damage
		"defend":
			defending = true
			message = "Você se defendeu."
		"potion":
			if bag.potion <= 0 or hp == 50:
				message = "Poção indisponível ou vida cheia."
				return
			bag.potion -= 1
			if not save_state():
				bag.potion += 1
				message = "Falha ao salvar o consumo."
				return
			hp = mini(50,hp+20)
			message = "Você recuperou vida."
		"flee":
			active = false
			message = "Você fugiu da batalha."
			return
		_:
			return
	if enemy_hp == 0:
		active = false
		bits += 20
		wins += 1
		bag.shell += 1
		if not save_state():
			bits -= 20
			wins -= 1
			bag.shell -= 1
			message += " Vitória, mas falha ao salvar recompensa."
		else:
			message += " Vitória! +20 bits e 1 concha."
		return
	var incoming := maxi(1,9-stat("defense"))
	if defending:
		incoming = maxi(1,incoming/2)
	hp = maxi(0,hp-incoming)
	message += " O caranguejo causou %d de dano." % incoming
	turn += 1
	if hp == 0:
		active = false
		message += " Você foi derrotado."
