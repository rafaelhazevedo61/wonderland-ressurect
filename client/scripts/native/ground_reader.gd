extends RefCounted
const Archive = preload("res://scripts/native/mmg_archive.gd")

func load_map(source: String, map_id: int) -> Dictionary:
	var archive := Archive.new()
	var err := archive.load_archive(source)
	if err != OK:
		return {"error": "Archive open failed: %s" % err}
	return decode(archive.read_entry("%d.map" % map_id))

func decode(data: PackedByteArray) -> Dictionary:
	if data.size() < 13:
		return {"error": "Truncated map"}
	var width := data.decode_u32(0)
	var height := data.decode_u32(4)
	var p := 9
	var backgrounds := []
	for i in range(data[8]):
		if p + 6 > data.size():
			return {"error": "Truncated background"}
		backgrounds.append({"id": data.decode_u16(p), "x": data.decode_u16(p+2), "y": data.decode_u16(p+4)})
		p += 6
	if p + 4 > data.size():
		return {"error": "Truncated grid header"}
	var cols := data.decode_u16(p)
	var rows := data.decode_u16(p+2)
	p += 4
	var size := cols * rows
	if width == 0 or height == 0 or size == 0 or p + size + 2 > data.size():
		return {"error": "Invalid grid"}
	var cells := data.slice(p, p+size)
	p += size
	var aux_count := data.decode_u16(p)
	p += 2
	if p + aux_count * 6 + 2 > data.size():
		return {"error": "Truncated auxiliary records"}
	var aux := []
	for i in range(aux_count):
		aux.append([data.decode_u16(p), data.decode_u16(p+2), data[p+4], data[p+5]])
		p += 6
	var count := data.decode_u16(p)
	p += 2
	if p + count * 8 > data.size():
		return {"error": "Truncated placements"}
	var objects := []
	for i in range(count):
		objects.append({"wem_id": data.decode_u32(p), "x": data.decode_s16(p+4), "y": data.decode_s16(p+6)})
		p += 8
	var battle_bg := int(data[p+1]) if p+3 <= data.size() else 0
	return {"battle_bg": battle_bg, "width": width, "height": height, "cols": cols, "rows": rows, "cells": cells.hex_encode(), "backgrounds": backgrounds, "aux": aux, "objects": objects, "remaining_bytes": data.size()-p}
