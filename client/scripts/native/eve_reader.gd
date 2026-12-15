extends RefCounted
var path: String
var maps := {}
func open(source: String) -> bool:
	var f := FileAccess.open(source, FileAccess.READ)
	if f == null or f.get_length() < 12:
		return false
	f.seek(8)
	var count := f.get_32()
	if count * 10 > f.get_length()-12:
		return false
	var rows := f.get_buffer(count*10)
	for i in range(count):
		var p := i*10
		var off := rows.decode_u32(p+4)
		var length := rows.decode_u16(p+8)
		if off+length <= f.get_length():
			maps[rows.decode_u16(p)] = [off,length]
	path = source
	return true

func content(id: int) -> Dictionary:
	var out := {"npcs":[],"portals":[],"events":{},"error":""}
	if not maps.has(id):
		return out
	var f := FileAccess.open(path,FileAccess.READ)
	if f == null:
		return out
	var row: Array = maps[id]
	f.seek(row[0])
	var d := f.get_buffer(row[1])
	var end := d.size()-44
	if end < 0:
		return out
	var offsets: Array[int] = []
	for i in range(11):
		var off := d.decode_u32(end+i*4)
		if off > end:
			out.error = "Invalid section"
			return out
		offsets.append(off)
	var p := offsets[0]
	if p+2 > end:
		return out
	var count := d.decode_u16(p)
	p += 2
	for i in range(count):
		if p+32 > end:
			break
		var click := d.decode_u16(p)
		var name := d.slice(p+3,p+3+mini(d[p+2],19)).get_string_from_ascii()
		var pos := Vector2(d.decode_u32(p+23),d.decode_u32(p+27))
		p += 31
		var ref_count := int(d[p])
		var refs := Array(d.slice(p+1,p+1+ref_count))
		p += 1+ref_count
		if p >= end:
			break
		p += 1+d[p]
		if p+9 > end:
			break
		var npc := d.decode_u32(p+1)
		var facing := posmod(1-int(d[p+5]),8)
		var mode := int(d[p+6])
		var steps := int(d[p+8])
		p += 9
		if p+steps*12+14 > end:
			break
		var route := []
		for j in range(steps):
			route.append({"pos":Vector2(d.decode_s32(p),d.decode_s32(p+4)),"delay":d.decode_s32(p+8)})
			p += 12
		var speed := int(d[p])
		p += 13
		p += 1+int(d[p])*92
		if p+8 > end:
			break
		var depth_offset := d.decode_s32(p+4)
		p += 8
		out.npcs.append({"id":npc,"click":click,"name":name,"pos":pos,"facing":facing,"route":route,"speed":speed,"mode":mode,"depth_offset":depth_offset,"events":refs})
	var warps := {}
	p = offsets[6]
	if p+2 > end:
		return out
	count = d.decode_u16(p)
	p += 2
	for i in range(count):
		if p+35 > end:
			break
		warps[d.decode_u16(p)] = {"id":d.decode_u16(p+22),"pos":Vector2(d.decode_u32(p+24),d.decode_u32(p+28))}
		p += 35
	var events := {}
	p = offsets[4]
	if p+2 > end:
		return out
	count = d.decode_u16(p)
	p += 2
	for i in range(count):
		if p+24 > end:
			return out
		var eid := d.decode_u16(p)
		var subn := int(d[p+23])
		var branches: Array = []
		out.events[eid] = branches
		p += 24
		for j in range(subn):
			if p+23 > end:
				return out
			var unconditional := d[p+1]==1 and d.decode_u16(p+2)==0
			var sn := int(d[p+22])
			var branch := {"kind":int(d[p+1]),"condition":d.decode_u16(p+2),"response":d.decode_u16(p+4),"sessions":[]}
			branches.append(branch)
			p += 23
			for k in range(sn):
				if p+22 > end:
					return out
				branch.sessions.append({"ptr":int(d[p+1]),"d1":d.decode_u16(p+2),"d2":d.decode_u16(p+4),"d3":d.decode_u16(p+6),"d4":int(d[p+8])})
				if unconditional and d[p+1]==1 and d.decode_u16(p+2)==3 and warps.has(d.decode_u16(p+4)):
					events[eid] = warps[d.decode_u16(p+4)]
				p += 22
	p = offsets[1]
	if p+2 > end:
		return out
	count = d.decode_u16(p)
	p += 2
	for i in range(count):
		if p+32 > end:
			break
		var a := Vector2(d.decode_u32(p+23),d.decode_u32(p+27))
		p += 31
		var n := int(d[p])
		p += 1
		if p+n >= end:
			break
		var refs := d.slice(p,p+n)
		p += n
		p += 1+int(d[p])
		if p+18 > end:
			break
		var b := Vector2(d.decode_u32(p+1),d.decode_u32(p+5))
		p += 18
		var rect := Rect2((a.min(b)-Vector2.ONE)*20,(a.max(b)-a.min(b)+Vector2.ONE)*20)
		for ref in refs:
			if events.has(ref):
				out.portals.append({"rect":rect,"dest":events[ref]})
				break
	return out
