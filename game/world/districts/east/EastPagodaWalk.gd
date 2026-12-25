class_name HareEastPagodaWalk extends RefCounted
## 동쪽·북동쪽 확장 구역의 보행 격자(east_pagoda_walk.bin)와 육교 2층 상판 높이를 제공한다.
## 확장 구역은 아직 뼈대라 먼 풍경으로만 둔다(2026-12-25 사용자 결정). 구역을 다듬으면 켠다.
const OPEN := false
var heightmap := PackedByteArray()
var grid_start := Vector2.ZERO
var grid_size := Vector2i.ZERO
var scale_m := 8
var overpass_segs: Array[Dictionary] = []
var overpass_bounds := Rect2()

func load_map() -> void:
	var path := ProjectSettings.globalize_path("res://generated/east_pagoda_walk.bin")
	if not FileAccess.file_exists(path):
		return
	var raw := FileAccess.get_file_as_bytes(path)
	if raw.size() < 24 or raw.slice(0, 4).get_string_from_ascii() != "HT12":
		push_error("[town] 동쪽 확장 보행 지도 형식 오류")
		return
	grid_start = Vector2(raw.decode_s32(4), raw.decode_s32(8))
	grid_size = Vector2i(raw.decode_u32(12), raw.decode_u32(16))
	scale_m = raw.decode_u32(20)
	var expected := grid_size.x * grid_size.y * 2
	heightmap = raw.slice(24).decompress(expected, FileAccess.COMPRESSION_DEFLATE)
	if heightmap.size() != expected:
		heightmap.clear()
		push_error("[town] 동쪽 확장 보행 지도 압축 해제 실패")
		return
	var meta_path := "res://generated/east_pagoda_meta.json"
	if FileAccess.file_exists(meta_path):
		var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(meta_path))
		var op: Dictionary = meta.get("overpass", {})
		if not op.is_empty():
			var hw := float(op.get("half_width", 1.25)) + 0.15
			var pts: Array[Vector3] = []
			for key: String in ["south_foot", "south_top", "mid_top", "north_top", "north_foot"]:
				if op.has(key):
					var v: Array = op[key]
					pts.append(Vector3(float(v[0]), float(v[2]), -float(v[1])))
			overpass_segs.clear()
			var box := Rect2(Vector2(pts[0].x, pts[0].z), Vector2.ZERO)
			for i in range(pts.size() - 1):
				var a := pts[i]
				var b := pts[i + 1]
				overpass_segs.append({"a": Vector2(a.x, a.z), "b": Vector2(b.x, b.z), "za": a.y, "zb": b.y, "hw": hw})
				box = box.expand(Vector2(a.x, a.z)).expand(Vector2(b.x, b.z))
			overpass_bounds = box.grow(hw + 0.5)

func grid_height(flat: Vector2) -> float:
	if heightmap.is_empty():
		return -INF
	var cell := Vector2i(((Vector2(flat.x, -flat.y) - grid_start) * scale_m).round())
	if cell.x < 0 or cell.y < 0 or cell.x >= grid_size.x or cell.y >= grid_size.y:
		return -INF
	var value := heightmap.decode_s16(2 * (cell.y * grid_size.x + cell.x))
	return -INF if value == -32768 else value * 0.01

func floor_for(flat: Vector2, feet: float, ground: float) -> float:
	if overpass_segs.is_empty() or not overpass_bounds.has_point(flat):
		return ground
	var best_h := -INF
	var best_d2 := INF
	for seg in overpass_segs:
		var a: Vector2 = seg.a
		var b: Vector2 = seg.b
		var d := b - a
		var l2 := d.length_squared()
		if l2 < 1e-6:
			continue
		var t := clampf((flat - a).dot(d) / l2, 0.0, 1.0)
		var foot := a + d * t
		var hw: float = seg.hw
		var d2 := flat.distance_squared_to(foot)
		if d2 <= hw * hw:
			var h := lerpf(float(seg.za), float(seg.zb), t)
			if absf(h - feet) <= 0.30001 and d2 < best_d2:
				best_d2 = d2
				best_h = h
	return best_h if is_finite(best_h) else ground
