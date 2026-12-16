extends RefCounted
var state: RefCounted
func battle_command(src: Vector2i,tgt: Vector2i,skill: int) -> void:
	print("Local battle command: ",src," -> ",tgt," skill ",skill)
	if skill == 60041:
		state.battle_event.emit.call_deferred({"kind":"closed"})
	else:
		_next_round.call_deferred(src)
func _next_round(src: Vector2i) -> void:
	state.battle_event.emit({"kind":"round","spot":src})
