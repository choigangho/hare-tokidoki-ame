class_name ReviewMap10 extends Control
## 지적 게임 지도. 작게(오른쪽 위, 내가 보는 쪽이 위) / 크게(M, 북쪽이 위, 눌러서 순간이동).
## 안 바뀌는 그림(길·집·선로)은 한 번만 그리고 틀(transform)만 움직임. 핀·걸어본 곳·나는 매번.

var world: ReviewWorld10
var store: ReviewStore10
var font: Font
var big := false
var me := Vector2.ZERO           # 내 자리 (x, z)
var yaw := 0.0
var visited := {}                # Vector2i → true
var cur_chunk := ""
var focus_id := ""
var u := 1.0
var xf := Transform2D()          # 세계(m) → 이 Control 안 화소
var blink := 0.0

var base: Node2D
var over: Node2D
var labels: Node2D


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	base = Node2D.new(); add_child(base); base.draw.connect(_draw_base)
	over = Node2D.new(); add_child(over); over.draw.connect(_draw_over)
	labels = Node2D.new(); add_child(labels); labels.draw.connect(_draw_labels)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.09, 0.11, 0.86 if not big else 0.95))
	draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.35), false, 2.0)


func tick(dt: float) -> void:
	blink += dt
	var c := size * 0.5
	if big:
		var b := world.box.grow(12.0)
		if world.fenced:                              # 조각 해금 중엔 열린 조각 둘레만 크게
			var first := true
			for ch in world.chunks:
				if ch["state"] != "open": continue
				b = ch["box"] if first else b.merge(ch["box"])
				first = false
			b = b.grow(45.0)
		var s := minf(size.x / b.size.x, size.y / b.size.y)
		xf = Transform2D(0.0, Vector2(s, s), 0.0, c) * Transform2D(0.0, -b.get_center())
	else:
		var s2 := size.x / 110.0                      # 둘레 55 m 가 보임
		xf = Transform2D(yaw, Vector2(s2, s2), 0.0, c + Vector2(0, size.y * 0.18)) * Transform2D(0.0, -me)
	base.transform = xf
	over.transform = xf
	over.queue_redraw()
	labels.queue_redraw()
	queue_redraw()


func to_world(local: Vector2) -> Vector2:
	return xf.affine_inverse() * local


func px() -> float:               # 화소 1 = 몇 m
	return 1.0 / maxf(xf.get_scale().x, 0.001)


func _fill(n: Node2D, pl: PackedVector2Array, col: Color) -> void:
	var p := pl
	if p.size() > 3 and p[0].distance_to(p[p.size() - 1]) < 0.01: p = p.slice(0, p.size() - 1)
	if p.size() < 3: return
	if Geometry2D.triangulate_polygon(p).is_empty(): return
	n.draw_colored_polygon(p, col)


func _draw_base() -> void:
	if world == null: return
	if world.boundary.size() >= 3:
		_fill(base, world.boundary, Color(0.16, 0.2, 0.18))
	for r in world.rails:
		base.draw_polyline(r, Color(0.05, 0.05, 0.06), 2.2)
		base.draw_polyline(r, Color(0.5, 0.5, 0.52), 0.5)
	for pass_i in 2:
		for l in world.lanes:
			var road: bool = l["kind"] == "road"
			if road != (pass_i == 0): continue
			var w: float = l["w"]
			var col := Color(0.42, 0.44, 0.47) if road else (Color(0.86, 0.66, 0.42) if l["stair"] else Color(0.8, 0.78, 0.7))
			if l["kind"] == "side": col = Color(0.62, 0.64, 0.52)
			base.draw_polyline(l["pts"], col, maxf(w, 1.3))
	for h in world.houses:
		var named: bool = h["name"] != ""
		_fill(base, h["poly"], Color(0.78, 0.56, 0.28) if named else Color(0.33, 0.37, 0.43))
		base.draw_polyline(h["poly"], Color(0.1, 0.11, 0.13), 0.25)


func _draw_over() -> void:
	if world == null: return
	var k := px()
	# 걸어본 곳
	var cs := ReviewWorld10.CELL
	for c: Vector2i in visited:
		over.draw_rect(Rect2(Vector2(c) * cs, Vector2(cs, cs)), Color(0.45, 1.0, 0.7, 0.3))
	# 조각: 합격 = 초록, 잠김 = 어둡게, 지금 있는 조각 = 밝은 테
	for ch in world.chunks:
		var id: String = ch["id"]
		var pl: PackedVector2Array = ch["poly"]
		if store.stamps.has(id): over.draw_colored_polygon(pl, Color(0.3, 0.9, 0.45, 0.2))
		if ch["state"] == "locked" or (world.fenced and ch["state"] != "open"): over.draw_colored_polygon(pl, Color(0, 0, 0, 0.6))
		if world.fenced and ch["state"] == "open": over.draw_colored_polygon(pl, Color(1, 1, 1, 0.07))
		var closed := pl.duplicate(); closed.append(pl[0])
		if id == cur_chunk:
			over.draw_polyline(closed, Color(1, 1, 1, 0.75), 2.0 * k)
		elif big:
			over.draw_polyline(closed, Color(1, 1, 1, 0.14), 1.0 * k)
	# 핀
	for p in store.pins:
		var st := store.status_of(p)
		if st == "closed" or st == "gone": continue
		var at: Array = p["at"]
		var q := Vector2(float(at[0]), -float(at[1]))
		var col: Color = ReviewStore10.KINDS[ReviewStore10.kind_i(String(p.get("kind", "")))]["col"]
		var r := (5.0 if not big else 6.0) * u * k
		if st == "fixed":
			col = Color(0.3, 1.0, 0.45)
			r *= 1.0 + 0.3 * sin(blink * 5.0)
		elif st == "doing":
			col = col.lerp(Color(1, 1, 1), 0.5)
		over.draw_circle(q, r + 1.5 * k, Color(0, 0, 0, 0.8))
		over.draw_circle(q, r, col)
		if String(p["id"]) == focus_id: over.draw_arc(q, r + 4.0 * k, 0, TAU, 20, Color(1, 1, 1), 1.5 * k)
	# 나(세모, 보는 쪽이 뾰족)
	var f := Vector2(-sin(yaw), -cos(yaw))
	var s := Vector2(-f.y, f.x)
	var a := 9.0 * u * k
	var tri := PackedVector2Array([me + f * a, me - f * a * 0.7 + s * a * 0.65, me - f * a * 0.3, me - f * a * 0.7 - s * a * 0.65])
	over.draw_colored_polygon(tri, Color(1, 1, 1))
	tri.append(tri[0])
	over.draw_polyline(tri, Color(0, 0, 0), 1.5 * k)
	if not big:                                  # 시야 부채꼴
		over.draw_line(me, me + f.rotated(0.6) * 28.0, Color(1, 1, 1, 0.2), 1.0 * k)
		over.draw_line(me, me + f.rotated(-0.6) * 28.0, Color(1, 1, 1, 0.2), 1.0 * k)


func _draw_labels() -> void:
	if world == null or font == null: return
	var fs := int(13 * u)
	if big:
		for ch in world.chunks:
			var b: Rect2 = ch["box"]
			var q := xf * (b.position + Vector2(1.5, 1.5))
			var txt: String = ch["id"]
			if String(ch.get("name", "")) != "": txt += " " + String(ch["name"])
			if world.fenced and ch["state"] != "open": txt += " (잠김)"
			if store.stamps.has(txt): txt += " 합격"
			labels.draw_string(font, q + Vector2(0, fs), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.55))
		for pc in world.places:
			var pa: Vector2 = pc["at"]
			_shadow(xf * pa + Vector2(-20 * u, 0), pc["name"], fs, Color(1, 0.92, 0.75))
		var n := 0
		for p in store.pins:
			n += 1
			var st := store.status_of(p)
			if st == "closed" or st == "gone": continue
			var at: Array = p["at"]
			_shadow(xf * Vector2(float(at[0]), -float(at[1])) + Vector2(8 * u, 4 * u), "%d" % n, fs, Color(1, 1, 1))
		# 마우스 밑 설명
		var m := get_local_mouse_position()
		if Rect2(Vector2.ZERO, size).has_point(m):
			var w := to_world(m)
			var hh := world.house_at(w)
			var t := "조각 %s" % world.chunk_at(w)
			if not hh.is_empty(): t += "  ·  집 %s %s" % [hh["id"], hh["name"]]
			_shadow(m + Vector2(14 * u, -8 * u), t, int(15 * u), Color(1, 1, 0.8))
	else:
		# 북쪽 표시(지도가 도니까)
		var c := size * 0.5 + Vector2(0, size.y * 0.18)
		var nd := Vector2(0, -1).rotated(yaw)
		var e := c + nd * (size.x * 0.44)
		e.x = clampf(e.x, 12 * u, size.x - 12 * u)
		e.y = clampf(e.y, 14 * u, size.y - 8 * u)
		_shadow(e + Vector2(-5 * u, 5 * u), "북", fs, Color(1, 0.5, 0.45))


func _shadow(at: Vector2, s: String, fs: int, col: Color) -> void:
	labels.draw_string(font, at + Vector2(1.5, 1.5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.8))
	labels.draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
