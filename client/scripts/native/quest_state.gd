extends RefCounted
const SAVE := "user://starter_quest.json"
var stage := 0
var bits := 0
func load_state() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if data is Dictionary:
		stage = clampi(int(data.get("stage",0)),0,2)
		bits = maxi(0,int(data.get("bits",0)))
func transition(next: int) -> bool:
	if next != stage+1 or next > 2:
		return false
	var reward := 100 if next == 2 else 0
	var f := FileAccess.open(SAVE,FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"stage":next,"bits":bits+reward}))
	f.close()
	stage = next
	bits += reward
	return true
