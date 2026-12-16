extends RefCounted
const COLS := 5
const ROWS := 10
const LIMIT := 99
var stacks: Array[Dictionary] = []
func fits(cell: int,w: int,h: int,ignore: int = -1) -> bool:
	if cell < 0 or cell >= 50 or w < 1 or h < 1 or cell%COLS+w > COLS or int(cell/COLS)+h > ROWS:
		return false
	var area := Rect2i(cell%COLS,int(cell/COLS),w,h)
	for i in range(stacks.size()):
		if i == ignore:
			continue
		var s := stacks[i]
		var other := Rect2i(int(s.cell)%COLS,int(int(s.cell)/COLS),int(s.w),int(s.h))
		if area.intersects(other):
			return false
	return true
func add(id: int,w: int,h: int,quantity: int = 1) -> bool:
	if quantity < 1 or quantity > LIMIT:
		return false
	for s in stacks:
		if s.id == id and s.w == w and s.h == h and s.quantity+quantity <= LIMIT:
			s.quantity += quantity
			return true
	for cell in range(50):
		if fits(cell,w,h):
			stacks.append({"id":id,"cell":cell,"w":w,"h":h,"quantity":quantity})
			return true
	return false
func move(index: int,cell: int) -> bool:
	if index < 0 or index >= stacks.size():
		return false
	var s := stacks[index]
	if not fits(cell,s.w,s.h,index):
		return false
	s.cell = cell
	return true
