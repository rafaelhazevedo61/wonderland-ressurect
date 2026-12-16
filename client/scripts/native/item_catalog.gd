extends RefCounted
const Talk = preload("res://scripts/native/talk_catalog.gd")
const SIZE := 451
var entries := {}
var diagnostic := ""
static func b(d: PackedByteArray,p: int) -> int:
	return ((int(d[p]) ^ 154)-9)&255
static func w(d: PackedByteArray,p: int) -> int:
	return ((d.decode_u16(p)^61379)-9)&65535
static func sv(d: PackedByteArray,p: int) -> int:
	var v := ((d.decode_u16(p)^62644)-109)&65535
	return v-65536 if v >= 32768 else v
static func reverse_text(d: PackedByteArray,p: int,n: int) -> String:
	var raw := d.slice(p,p+n)
	raw.reverse()
	return Talk.decode(raw)
func load_table(path: String) -> bool:
	return parse(FileAccess.get_file_as_bytes(path))
func parse(d: PackedByteArray) -> bool:
	entries.clear()
	diagnostic = ""
	if d.size() < SIZE or d.size()%SIZE != 0:
		diagnostic = "Tamanho incompatível com registros de 451 bytes: %d" % d.size()
		return false
	for o in range(0,d.size(),SIZE):
		var n := int(d[o])
		if n < 1 or n > 14:
			continue
		var id := w(d,o+16)
		if id == 0:
			continue
		var width := b(d,o+406)
		var height := b(d,o+407)
		if width < 1 or width > 5 or height < 1 or height > 10:
			width = 1
			height = 1
		entries[id] = {"name":reverse_text(d,o+15-n,n),"type":b(d,o+15),"icon":w(d,o+18),"art":[w(d,o+22),w(d,o+24),w(d,o+26),w(d,o+28)],"attributes":[[w(d,o+30),sv(d,o+36)],[w(d,o+32),sv(d,o+40)]],"level":b(d,o+113),"slot":b(d,o+46),"equip_type":b(d,o+122),"description":reverse_text(d,o+401-mini(int(d[o+146]),254),mini(int(d[o+146]),254)),"width":width,"height":height}
	diagnostic = "%d itens indexados" % entries.size()
	return not entries.is_empty()
