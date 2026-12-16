extends Control
const State = preload("res://core/game_state.gd")
const Actions = preload("res://wr_actions.gd")
var state = State.new()
var actions = Actions.new()
var battle: Control
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Pass the legacy GameData directory after --")
		get_tree().quit(2)
		return
	Config.client_dir = args[0]
	Config.updates_enabled = false
	Assets.client_dir = args[0]
	Assets.reset()
	var bg := int(args[1]) if args.size() > 1 else 50
	var body := int(args[2]) if args.size() > 2 else 1
	var head := int(args[3]) if args.size() > 3 else 0
	state.map_id = 11016
	state.me.merge({"id":1,"name":"Jogador","body":body,"head":head,"level":1,"hp":100,"max_hp":100,"sp":50,"max_sp":50},true)
	var worn: Array = []
	for i in range(4,args.size()):
		worn.append(int(args[i]))
	state.me.worn = worn
	state.in_battle = true
	state.battle = {"background":bg,"me_spot":Vector2i(2,2),"fighters":{"2,2":fighter(1,2,2,2),"3,2":fighter(17162,3,3,2)},"result":-1}
	actions.state = state
	battle = load("res://battle/battle.tscn").instantiate()
	battle.session = self
	battle.finished.connect(func(): get_tree().quit())
	add_child(battle)
	await get_tree().create_timer(0.7).timeout
	state.battle_event.emit({"kind":"round","spot":Vector2i(2,2)})
func fighter(id: int,kind: int,x: int,y: int) -> Dictionary:
	return {"id":id,"type":kind,"x":x,"y":y,"side":0,"click":0,"owner":0,"max_hp":100,"hp":100,"max_sp":50,"sp":50,"level":1,"element":0,"reborn":false,"job":0,"status":{}}
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()
