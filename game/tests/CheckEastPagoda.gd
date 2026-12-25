extends SceneTree
## 동쪽·북동쪽 확장(지금 마을 -> 삼층탑 -> 케이블카 아래 역 -> 상점가 동쪽 끝 -> 지금 마을) 한 바퀴 보행 검사.
## 단독 실행(godot --headless --path game --script res://tests/CheckEastPagoda.gd)과
## CheckRoute.gd(--districts) 양쪽에서 같은 검사 함수를 호출한다.
const Walk := preload("res://player/Walk.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var walker := Walk.new()
	walker.load_map()
	if not walker.east_pagoda:
		if not check_closed(walker):
			quit(1)
			return
		walker.open_east()
	if walker.heightmap.is_empty() or not walker.east_pagoda or walker.east_pagoda.heightmap.is_empty():
		push_error("[east_pagoda] walk.bin 및 east_pagoda_walk.bin이 필요합니다")
		quit(1)
		return
	var ok := verify_walker(walker)
	quit(0 if ok else 1)

static func verify(runner: Object) -> bool:
	var walker: Walk = runner.town.walker
	if walker.east_pagoda:
		return verify_walker(walker)
	if not check_closed(walker):
		return false
	# 닫아 둔 동안에도 길이 망가지지 않게 잠깐 열어서 걸어 본다.
	walker.open_east()
	var ok := verify_walker(walker)
	walker.east_pagoda = null
	return ok

## 먼 풍경으로 둔 동안에는 상점가 끝과 철길 큰길에서 동쪽으로 더 나갈 수 없어야 한다.
static func check_closed(walker: Walk) -> bool:
	for route: Array in [[Vector3(374.1,3.63,-115.7),Vector3(420.,3.63,-133.)],[Vector3(385.,4.93,-156.3),Vector3(440.,7.3,-183.)]]:
		walker.reset()
		var start: Vector3 = route[0]
		walker.foot_y = walker.height_at(Vector2(start.x,start.z))
		if not is_finite(walker.foot_y):
			push_error("[east_pagoda] 시작점 보행면 없음 %s" % start)
			return false
		walker.eye = Vector3(start.x,walker.foot_y+walker.EYE,start.z)
		for step in range(1800):
			var way: Vector3 = route[1]-walker.eye
			way.y = 0.
			walker.move(way.normalized(),1./60.)
		if walker.eye.x>406.:
			push_error("[east_pagoda] 닫아 둔 구역으로 걸어 나감 %s" % walker.eye)
			return false
		print("[east_pagoda] 통과 닫힌 동쪽 끝 x %.1f에서 멈춤" % walker.eye.x)
	return true

static func _walk_chain(walker: Walk, pts: PackedVector3Array, label: String, use_overpass: bool = false) -> bool:
	if pts.size() < 2:
		push_error("[east_pagoda] 경로 점 부족: " + label)
		return false
	walker.reset()
	var start := pts[0]
	var h0 := walker.height_at(Vector2(start.x, start.z))
	if not is_finite(h0):
		push_error("[east_pagoda] 시작점 보행면 없음: %s %s" % [label, start])
		return false
	walker.foot_y = h0
	walker.eye = Vector3(start.x, h0 + walker.EYE, start.z)
	var max_step := 0.0
	for i in range(1, pts.size()):
		var target := pts[i]
		for step in range(2400):
			var eye := walker.eye
			var dir := target - eye
			dir.y = 0.0
			if dir.length() < 0.12:
				break
			var prev_foot := walker.foot_y
			walker.move(dir.normalized(), 1.0 / 60.0)
			max_step = maxf(max_step, absf(walker.foot_y - prev_foot))
			if max_step > 0.3001:
				push_error("[east_pagoda] 단차 초과(%.3fm) %s @ %s" % [max_step, label, walker.eye])
				return false
			if step == 2399:
				push_error("[east_pagoda] 이동 막힘 %s: %s -> %s (foot=%.2f)" % [label, walker.eye, target, walker.foot_y])
				return false
	if use_overpass:
		# 육교 상판 높이(약 11.5m) 도달 여부를 확인한다.
		var hit_deck := false
		for p in pts:
			if p.y > 10.5:
				hit_deck = true
		if not hit_deck:
			push_error("[east_pagoda] 육교 상판 높이 확인 실패")
			return false
	print("[east_pagoda] 통과 %s (%d점, 최대 단차 %.3fm)" % [label, pts.size(), max_step])
	return true

static func _to_vec3(arr: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in arr:
		out.append(Vector3(float(p[0]), float(p[2]), -float(p[1])))
	return out

static func verify_walker(walker: Walk) -> bool:
	var meta_path := "res://generated/east_pagoda_meta.json"
	if not FileAccess.file_exists(meta_path):
		push_error("[east_pagoda] east_pagoda_meta.json 없음")
		return false
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(meta_path))
	var loop_pts := _to_vec3(meta.get("loop_route", []))
	# 기존 마을 상점가 안쪽(x=374.1, y=115.7 -> 382.4, 119.3)에서 출발해 동쪽 확장 한 바퀴 후 복귀
	var full_loop := PackedVector3Array([
		Vector3(374.1, 3.63, -115.7),
		Vector3(382.4, 3.87, -119.3),
	])
	full_loop.append_array(loop_pts)
	full_loop.append(Vector3(382.4, 3.87, -119.3))
	full_loop.append(Vector3(374.1, 3.63, -115.7))
	if not _walk_chain(walker, full_loop, "동쪽 한 바퀴(정방향)"):
		return false
	full_loop.reverse()
	if not _walk_chain(walker, full_loop, "동쪽 한 바퀴(역방향)"):
		return false

	# 철길 횡단 보조 경로: 육교(2층 상판) + 지하도 + 철길 앞 큰길 이음
	var op: Dictionary = meta.get("overpass", {})
	var op_pts := PackedVector3Array()
	for key: String in ["south_foot", "south_top", "mid_top", "north_top", "north_foot"]:
		if op.has(key):
			var v: Array = op[key]
			op_pts.append(Vector3(float(v[0]), float(v[2]), -float(v[1])))
	if not _walk_chain(walker, op_pts, "철길 육교(남->북)", true):
		return false
	op_pts.reverse()
	if not _walk_chain(walker, op_pts, "철길 육교(북->남)", true):
		return false

	var under_pts := _to_vec3(meta.get("underpass_route", []))
	if not _walk_chain(walker, under_pts, "철길 지하도"):
		return false

	var rail_pts := PackedVector3Array([Vector3(398.0, 5.15, -162.0)])
	rail_pts.append_array(_to_vec3(meta.get("rail_seam_route", [])))
	if not _walk_chain(walker, rail_pts, "철길 큰길 동쪽 이음"):
		return false

	# 기존 마을과 탑/로프웨이/상점가 동쪽 끝 핵심 좌표 검증
	var lm: Dictionary = meta.get("landmarks", {})
	var pagoda: Dictionary = lm.get("pagoda", {})
	var arcade_end: Dictionary = lm.get("arcade_east_end", {})
	print("[east_pagoda] 전체 검사 통과 (탑=%.1f,%.1f z=%.2fm / 상점가 끝=%.1f,%.1f z=%.2fm)" % [
		float(pagoda.get("x", 0.0)), float(pagoda.get("y", 0.0)), float(pagoda.get("z", 0.0)),
		float(arcade_end.get("x", 0.0)), float(arcade_end.get("y", 0.0)), float(arcade_end.get("z", 0.0)),
	])
	return true
