extends UiScreen
## 연필 지도 화면. mode "mine" = 세키네 지도(걸은 길), "overlay" = 시오리 지도를 밀어 겹쳐 봄.
## 겹치면 내 지도에 없는 선(빨간 색연필)이 한 줄씩 그려지고 끝에 빨간 동그라미. 글씨는 없음(선만).
## 키: ← 시오리 지도 걷기 · → 겹치기 · Enter 바꾸기 · Esc 닫기. 움직임 줄이기면 슬라이드·그리기 즉시.

const SHEET := Vector2(840, 900)
const MARGIN := 46.0
const GRAPHITE := Color("#2B2F33")
const FAINT := Color("#6B7075")
const PENCIL_RED := Color("#D2452F")

var map: PencilMap
var mode := "mine"
var _ov := 0.0            # 0 = 시오리 지도 따로 · 1 = 겹침
var _ov_goal := 0.0
var _draw_t := 0.0        # 겹친 뒤 새 선 그리는 시간
var _new: Array = []
var _cache := {}
var _open_t := 0.0


func _ready() -> void:
	super()
	_new = map.new_extras()
	if mode == "overlay":
		_ov_goal = 1.0
		if _less():
			_ov = 1.0


func _less() -> bool:
	var s := get_node_or_null("/root/UiSettings")
	return s != null and s.less_motion


func close() -> void:
	closed.emit()


func _process(dt: float) -> void:
	super(dt)
	_open_t += dt
	var spd := 0.55 if mode == "overlay" else 1.0
	_ov = move_toward(_ov, _ov_goal, dt * spd)
	if _less():
		_ov = _ov_goal
	if _ov >= 0.999 and mode == "overlay":
		_draw_t += dt
		for i in range(_new.size()):
			if _draw_t > 0.5 + i * 0.7 + 0.2:
				map.mark_found(_new[i].id)


func _key(e: InputEvent) -> bool:
	if is_back(e):
		close()
		return true
	if mode == "overlay":
		if e.is_action_pressed("ui_left"):
			_ov_goal = 0.0; return true
		if e.is_action_pressed("ui_right"):
			_ov_goal = 1.0; return true
		if e.is_action_pressed("ui_accept"):
			_ov_goal = 0.0 if _ov_goal > 0.5 else 1.0; return true
	elif e.is_action_pressed("ui_accept"):
		close(); return true
	return false


# ── 좌표 ──

func _bbox() -> Rect2:
	var b: Array = map.lines.get("bbox", [93, 27, 265, 205])
	return Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1])


## 데이터 좌표(m) → 종이 안 좌표(px). 북쪽이 위.
func _to_sheet(p: Vector2) -> Vector2:
	var bb := _bbox()
	var area := SHEET - Vector2(MARGIN, MARGIN) * 2.0
	var k := minf(area.x / bb.size.x, area.y / bb.size.y)
	var used := bb.size * k
	var org := Vector2(MARGIN, MARGIN) + (area - used) * 0.5
	return org + Vector2((p.x - bb.position.x) * k, (bb.end.y - p.y) * k)


## 연필이 떠는 선: 점 사이를 ~9px 로 쪼개고 사람 손처럼 살짝 흔듦(같은 입력 → 같은 모양)
func _wob(pts: Array, seed_i: int, amp: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := 0
	for i in range(pts.size()):
		var a := _to_sheet(Vector2(pts[i][0], pts[i][1]) if pts[i] is Array else pts[i])
		if i == 0:
			out.append(a)
			continue
		var b := _to_sheet(Vector2(pts[i - 1][0], pts[i - 1][1]) if pts[i - 1] is Array else pts[i - 1])
		var steps := maxi(1, int(a.distance_to(b) / 9.0))
		for s in range(1, steps + 1):
			var q := b.lerp(a, float(s) / steps)
			n += 1
			q += Vector2(sin(n * 1.31 + seed_i * 2.7), cos(n * 1.73 + seed_i * 1.9)) * amp
			out.append(q)
	return out


func _pts_of(l: Dictionary) -> Array:
	return l.pts


func _stroke_arrays() -> Array:
	var out := []
	for s in map.strokes:
		var a := []
		for p in s:
			a.append(p)
		out.append(a)
	return out


func _poly(key: String, pts: Array, seed_i: int, amp: float) -> PackedVector2Array:
	var k := "%s%d" % [key, pts.size()]
	if not _cache.has(k):
		_cache[k] = _wob(pts, seed_i, amp)
	return _cache[k]


## 연필 한 획: 굵은 번짐 + 가는 심 두 번(어긋나게)
func _pencil(poly: PackedVector2Array, col: Color, w: float, frac := 1.0) -> void:
	if poly.size() < 2:
		return
	var n := maxi(2, int(ceil(poly.size() * clampf(frac, 0.0, 1.0))))
	var p := poly.slice(0, mini(n, poly.size()))
	if p.size() < 2:
		return
	draw_polyline(p, Color(col, col.a * 0.22), w * 2.6, true)
	draw_polyline(p, Color(col, col.a * 0.7), w, true)
	var q := PackedVector2Array()
	for i in range(p.size()):
		q.append(p[i] + Vector2(0.9 * sin(i * 0.9), 0.9 * cos(i * 1.3)))
	draw_polyline(q, Color(col, col.a * 0.45), w * 0.6, true)


func _sheet_bg(paper_col: Color) -> void:
	var r := Rect2(Vector2.ZERO, SHEET)
	draw_rect(Rect2(r.position + Vector2(8, 10), r.size), Color(0, 0, 0, 0.22))
	var tx := UiKit.tex("paper.png")
	if tx:
		draw_texture_rect(tx, r, true, paper_col)
	else:
		draw_rect(r, paper_col)
	draw_rect(r, Color(UiKit.INK, 0.35), false, 1.4)


func _draw_mine(alpha: float) -> void:
	var i := 0
	for a in _stroke_arrays():
		_pencil(_poly("m%d_" % i, a, i, 0.8), Color(GRAPHITE, alpha), 1.5)
		i += 1
	# 쪽 번호처럼 작은 연필 별(북쪽 표시)
	_pencil(PackedVector2Array([Vector2(SHEET.x - 60, 70), Vector2(SHEET.x - 60, 38)]), Color(FAINT, alpha), 1.4)
	_pencil(PackedVector2Array([Vector2(SHEET.x - 60, 38), Vector2(SHEET.x - 67, 50)]), Color(FAINT, alpha), 1.4)
	_pencil(PackedVector2Array([Vector2(SHEET.x - 60, 38), Vector2(SHEET.x - 53, 50)]), Color(FAINT, alpha), 1.4)


func _draw_shiori(alpha: float, extra_frac_t: float) -> void:
	var bi := 0
	for l: Dictionary in map.lines.get("base", []):
		_pencil(_poly("b%s_" % l.id, l.pts, bi, 1.0), Color(FAINT, alpha * 0.55), 1.2)
		bi += 1
	var ei := 0
	for e: Dictionary in map.lines.get("extras", []):
		var is_new := _new.has(e)
		var frac := 1.0
		if is_new:
			frac = clampf((extra_frac_t - (0.5 + _new.find(e) * 0.7)) / 0.9, 0.0, 1.0)
		var poly := _poly("e%s_" % e.id, e.pts, ei + 7, 1.2)
		_pencil(poly, Color(PENCIL_RED, alpha), 3.0, frac)
		if is_new and frac >= 1.0 and poly.size() > 1:
			_circle(poly[poly.size() / 2], alpha, clampf((extra_frac_t - (1.4 + _new.find(e) * 0.7)) / 0.5, 0.0, 1.0))
		ei += 1


## 빨간 색연필 동그라미(조금 겹쳐 닫음)
func _circle(c: Vector2, alpha: float, frac: float) -> void:
	if frac <= 0.0:
		return
	var p := PackedVector2Array()
	for i in range(0, 41):
		var a := -2.4 + float(i) / 40.0 * TAU * 1.07
		var rr := 21.0 + 3.0 * sin(a * 1.6 + 0.8)
		p.append(c + Vector2(cos(a) * rr * 1.12, sin(a) * rr))
	_pencil(p, Color(PENCIL_RED, alpha), 2.0, frac)


func _paint() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.05, 0.06, 0.07, 0.62))
	var open := clampf(_open_t / (0.15 if _less() else 0.45), 0.0, 1.0)
	var a := open
	var s := sc()
	var home := Vector2((W - SHEET.x) / 2.0, (H - SHEET.y) / 2.0 - 8.0 * (1.0 - open))
	# 내 지도(세키네)
	draw_set_transform(home * s, deg_to_rad(-0.6), s)
	_sheet_bg(Color(UiKit.PAPER, a))
	_draw_mine(a)
	# 시오리 지도: 오른쪽에서 밀려 들어와 겹침(투명한 트레이싱지 같은 종이)
	if mode == "overlay":
		var ease_ := 1.0 - pow(1.0 - _ov, 3.0)
		var off := Vector2((1.0 - ease_) * (SHEET.x * 0.92 + 40.0), 0.0)
		draw_set_transform((home + off) * s, deg_to_rad(0.5 * (1.0 - ease_) - 0.6), s)
		var r := Rect2(Vector2.ZERO, SHEET)
		draw_rect(Rect2(r.position + Vector2(8, 10), r.size), Color(0, 0, 0, 0.18 * a))
		var tx := UiKit.tex("paper.png")
		var tint := Color(0.96, 0.95, 0.9, 0.80 - 0.22 * ease_)   # 겹치면 비쳐 보임
		if tx:
			draw_texture_rect(tx, r, true, tint)
		draw_rect(r, Color(UiKit.INK, 0.3), false, 1.4)
		_draw_shiori(a, _draw_t)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_text(a)


func _draw_text(a: float) -> void:
	var f := UiKit.hand()
	var col := Color(UiKit.LIGHT, 0.9 * a)
	if mode == "mine":
		text(UiKit.t("UI_MAP_MINE", "세키네의 지도 — 걸은 길"), Vector2(W / 2.0 - 400, 22), f, 34, col)
	else:
		var n := _new.size()
		var shown := 0
		for e: Dictionary in _new:
			if map.found.has(e.id):
				shown += 1
		var line := UiKit.t("UI_MAP_OVERLAY", "겹쳐 보기")
		if _ov >= 0.999 and n > 0:
			line = UiKit.t("UI_MAP_DIFF", "내 지도에 없는 선") + "  %d / %d" % [shown, n]
		text(line, Vector2(W / 2.0 - 400, 22), f, 34, col)
	var pairs := [["back", UiKit.t("UI_MAP_CLOSE", "닫기")]]
	if mode == "overlay":
		pairs.push_front(["lr", UiKit.t("UI_MAP_SLIDE", "밀기")])
	hints(pairs, W - 60, H - 36, Color(UiKit.LIGHT, 0.8 * a))
