extends Button
var panel: Window
var cell := 0
func _get_drag_data(_position: Vector2) -> Variant:
	var index: int = panel.stack_at(cell)
	if index < 0:
		return null
	var s: Dictionary = panel.bag.stacks[index]
	var preview := TextureRect.new()
	preview.texture = panel.item_icon(s.id)
	preview.custom_minimum_size = Vector2(s.w*34,s.h*34)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	set_drag_preview(preview)
	return {"index":index,"owner":panel.get_instance_id()}
func _can_drop_data(_position: Vector2,data: Variant) -> bool:
	if not data is Dictionary or data.get("owner") != panel.get_instance_id():
		return false
	var index := int(data.get("index",-1))
	if index < 0 or index >= panel.bag.stacks.size():
		return false
	var s: Dictionary = panel.bag.stacks[index]
	return panel.bag.fits(cell,s.w,s.h,index)
func _drop_data(_position: Vector2,data: Variant) -> void:
	if _can_drop_data(_position,data):
		panel.move_stack(int(data.index),cell)
