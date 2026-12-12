class_name ReviewWorld10 extends RefCounted
## 지적 게임: world_v11.json 을 읽어 "여기가 어디인가"(집 id·골목 id·조각)를 알려 줌. 지도 그림 재료도 여기서.
## 평면 좌표는 Godot (x, z) = 설계 (x, −y). 지도에서 북쪽 = −z = 화면 위.

const CHUNK := 40.0                       # 조각 한 변(m). world json 에 chunks 가 있으면 그걸 씀
const CELL := 3.0                         # 걸어본 곳 칸(m)
const COLS := "가나다라마바사아자차카타파하"

var ok := false
var houses: Array[Dictionary] = []        # {id, poly: PackedVector2Array, box: Rect2, name}
var lanes: Array[Dictionary] = []         # {id, pts: PackedVector2Array, kind: lane/road/side, w}
var rails: Array[PackedVector2Array] = []
var boundary := PackedVector2Array()
var box := Rect2(0, -300, 340, 300)
var chunks: Array[Dictionary] = []        # {id, poly, box, state}  (state: open/locked/"" )
var grid_chunks := true
var fenced := false                       # 조각 해금: world json 에 chunks 가 있고 열린(open) 조각이 있음 → 그 안만 걸음
var places: Array[Dictionary] = []     # 이야기 장소 {name, at}
var names := {}                           # 집 id → 이야기 장소 이름
var target := {}                          # 걸어야 할 칸(Vector2i → 조각 id)
var chunk_cells := {}                     # 조각 id → 칸 수


static func to2(a) -> Vector2:
	if a is Array and (a as Array).size() >= 2:
		return Vector2(float(a[0]), -float(a[1]))
	return Vector2.ZERO


static func poly2(a) -> PackedVector2Array:
	var r := PackedVector2Array()
	if a is Array:
		for q in (a as Array):
			r.append(to2(q))
	return r


static func box_of(p: PackedVector2Array) -> Rect2:
	if p.is_empty(): return Rect2()
	var r := Rect2(p[0], Vector2.ZERO)
	for q in p: r = r.expand(q)
	return r


func load_world(path: String) -> bool:
	var w = U.json(path)
	if not (w is Dictionary):
		return false
	var wd: Dictionary = w
	boundary = poly2(wd.get("boundary", []))
	if boundary.size() >= 3:
		box = box_of(boundary)
	for h in wd.get("houses", []):
		if not (h is Dictionary): continue
		var hd: Dictionary = h
		var pl := poly2(hd.get("poly", []))
		if pl.size() < 3: continue
		houses.append({"id": String(hd.get("id", "")), "poly": pl, "box": box_of(pl), "name": ""})
	_names(wd)
	for k: String in ["lanes", "roads", "side_paths"]:
		var kind := "lane" if k == "lanes" else ("road" if k == "roads" else "side")
		var n := 0
		for e in wd.get(k, []):
			var ed: Dictionary = e if e is Dictionary else {"pts": e}
			var pts := poly2(ed.get("pts", ed.get("line", [])))
			if pts.size() < 2: continue
			var wdt := float(ed.get("w", ed.get("w_med", 4.2 if kind == "road" else 1.6)))
			var st_len := 0.0                              # 계단 토막 길이(segs 의 kind 계단·段々坂)
			for sg in ed.get("segs", []):
				if sg is Dictionary and String((sg as Dictionary).get("kind", "")) in ["계단", "段々坂"]:
					var tr: Array = (sg as Dictionary).get("t", [0, 0])
					st_len += float(tr[1]) - float(tr[0])
			lanes.append({"id": String(ed.get("id", "%s%03d" % [kind, n])), "pts": pts, "kind": kind, "w": clampf(wdt, 0.8, 8.0),
				"stair": st_len > 0.4 * maxf(1.0, float(ed.get("len", 1e9)))})
			n += 1
	for e in wd.get("rails", []):
		var ed2: Dictionary = e if e is Dictionary else {"pts": e}
		var pts2 := poly2(ed2.get("pts", []))
		if pts2.size() >= 2: rails.append(pts2)
	_chunks(wd)
	_targets()
	ok = true
	return true


## 이야기 장소 이름: roles(id → 이름·자리) + story_buildings(site → 집 id)
func _names(wd: Dictionary) -> void:
	var role_name := {}
	for r in wd.get("roles", []):
		if not (r is Dictionary): continue
		var rd: Dictionary = r
		var nm := String(rd.get("name", ""))
		if nm == "": continue
		role_name[String(rd.get("id", ""))] = nm
		if rd.get("at") is Array: places.append({"name": nm, "at": to2(rd["at"])})
	for sb in wd.get("story_buildings", []):
		if not (sb is Dictionary): continue
		var sd: Dictionary = sb
		var id := String(sd.get("bld", sd.get("id", "")))
		if id == "": continue
		names[id] = String(role_name.get(String(sd.get("site", "")), sd.get("use", "이야기 건물")))
	for h in houses:
		h["name"] = String(names.get(h["id"], ""))


func _chunks(wd: Dictionary) -> void:
	var cv = wd.get("chunks", null)
	if cv is Array and (cv as Array).size() > 0:
		grid_chunks = false
		for c in (cv as Array):
			if not (c is Dictionary): continue
			var cd: Dictionary = c
			var pl := poly2(cd.get("poly", []))
			if pl.size() < 3: continue
			if pl.size() > 3 and pl[0].distance_to(pl[pl.size() - 1]) < 0.01: pl = pl.slice(0, pl.size() - 1)
			var st := String(cd.get("state", ""))
			if st == "open": fenced = true
			chunks.append({"id": String(cd.get("id", "")), "poly": pl, "box": box_of(pl), "state": st, "name": String(cd.get("name", ""))})
		return
	var x0 := floorf(box.position.x / CHUNK) * CHUNK
	var z0 := floorf(box.position.y / CHUNK) * CHUNK
	var nx := ceili((box.end.x - x0) / CHUNK)
	var nz := ceili((box.end.y - z0) / CHUNK)
	for j in nz:
		for i in nx:
			var r := Rect2(x0 + i * CHUNK, z0 + j * CHUNK, CHUNK, CHUNK)
			if boundary.size() >= 3 and not _rect_touches(r): continue
			var pl2 := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
			chunks.append({"id": "%s%d" % [COLS[i % COLS.length()], j + 1], "poly": pl2, "box": r, "state": ""})


func _rect_touches(r: Rect2) -> bool:
	for k in 25:
		var q := r.position + Vector2((k % 5) * 0.25, (k / 5) * 0.25) * r.size
		if Geometry2D.is_point_in_polygon(q, boundary): return true
	return false


func _targets() -> void:
	for l in lanes:
		var pts: PackedVector2Array = l["pts"]
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var n := maxi(1, ceili(a.distance_to(b) / 1.5))
			for k in n + 1:
				var q := a.lerp(b, float(k) / n)
				if boundary.size() >= 3 and not Geometry2D.is_point_in_polygon(q, boundary): continue
				if not allowed(q): continue
				var c := cell(q)
				if target.has(c): continue
				var ch := chunk_at(q)
				target[c] = ch
				chunk_cells[ch] = int(chunk_cells.get(ch, 0)) + 1


static func cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.y / CELL))


func chunk_at(p: Vector2) -> String:
	for c in chunks:
		var b: Rect2 = c["box"]
		if not b.has_point(p): continue
		if grid_chunks or Geometry2D.is_point_in_polygon(p, c["poly"]): return c["id"]
	return ""


## 걸어도 되는 곳인가(조각 해금 중이면 열린 조각 안만)
func allowed(p: Vector2) -> bool:
	if not fenced: return true
	for c in chunks:
		if c["state"] == "open" and Geometry2D.is_point_in_polygon(p, c["poly"]): return true
	return false


## 열린 조각 묶음의 바깥 둘레 변 [a, b, 바깥쪽 방향] — 열린 조각끼리 맞닿은 변은 뺌
func fence_edges() -> Array:
	var out: Array = []
	if not fenced: return out
	for c in chunks:
		if c["state"] != "open": continue
		var pl: PackedVector2Array = c["poly"]
		for i in pl.size():
			var a := pl[i]
			var b := pl[(i + 1) % pl.size()]
			if a.distance_to(b) < 0.05: continue
			var n := (b - a).orthogonal().normalized()
			var m := (a + b) * 0.5
			if Geometry2D.is_point_in_polygon(m + n * 0.3, pl): n = -n
			if allowed(m + n * 0.5): continue
			out.append([a, b, n])
	return out


func chunk(id: String) -> Dictionary:
	for c in chunks:
		if c["id"] == id: return c
	return {}


func house_at(p: Vector2) -> Dictionary:
	for h in houses:
		var b: Rect2 = h["box"]
		if b.has_point(p) and Geometry2D.is_point_in_polygon(p, h["poly"]): return h
	return {}


## 가장 가까운 집(윤곽까지 거리 max_d 안)
func house_near(p: Vector2, max_d: float) -> Dictionary:
	var best := {}
	var bd := max_d
	for h in houses:
		var b: Rect2 = h["box"]
		if not b.grow(max_d).has_point(p): continue
		var pl: PackedVector2Array = h["poly"]
		for i in pl.size():
			var d := Geometry2D.get_closest_point_to_segment(p, pl[i], pl[(i + 1) % pl.size()]).distance_to(p)
			if d < bd:
				bd = d; best = h
	return best


func lane_near(p: Vector2, max_d: float) -> Dictionary:
	var best := {}
	var bd := max_d
	for l in lanes:
		var pts: PackedVector2Array = l["pts"]
		for i in pts.size() - 1:
			var d := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1]).distance_to(p)
			if d < bd:
				bd = d; best = l
	if best.is_empty(): return {}
	return {"id": best["id"], "kind": best["kind"], "d": bd}
