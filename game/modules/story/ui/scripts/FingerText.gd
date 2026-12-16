class_name FingerText
extends RefCounted
## 「유리 손글씨」 — 손가락으로 김 서린 유리에 쓴 글씨.
## 데이터: res://modules/story/ui/strokes/finger_strokes.json(tools/ui/finger_font.py 가 고운바탕·시포리 명조 뼈대로 만듦).
##   { "글자열": { "w": 너비(em), "strokes": [[[x,y],...], ...] } }  — em 단위, 획 순서대로.
## 데이터에 없는 글자열(다른 언어 등)은 글꼴(고운바탕)로 대신 씀.

const PATH := "res://modules/story/ui/strokes/finger_strokes.json"
const WIDTH := 0.078        # 손가락 굵기 = 글자 크기 × 7.8 %

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = v if v is Dictionary else {}
	return _data


static func has(text: String) -> bool:
	return data().has(text)


## 글자열 너비(px). size = 글자 크기(px).
static func width(text: String, size: float) -> float:
	var d: Dictionary = data().get(text, {})
	if d.is_empty():
		return UiKit.serif().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * 0.82)).x
	return float(d.w) * size


## 쓰기. k = 0..1(쓴 만큼 — 획 순서대로), col = 칠할 색(김 마스크에선 검정 = 닦음, 회색 = 덜 닦음), wmul = 굵기 배.
static func draw(ci: CanvasItem, text: String, pos: Vector2, size: float, k: float, col: Color, wmul := 1.0) -> void:
	if k <= 0.0:
		return
	var d: Dictionary = data().get(text, {})
	if d.is_empty():
		_draw_font(ci, text, pos, size, k, col)
		return
	var strokes: Array = d.strokes
	var total := 0
	for st: Array in strokes:
		total += st.size()
	var budget := k * total
	for st: Array in strokes:
		if budget <= 0.0:
			break
		var n := mini(st.size(), int(ceil(budget)))
		budget -= st.size()
		# 손가락 압력: 획 앞은 굵고 끝으로 갈수록 가늘게(세 토막)
		for c in 3:
			var i0 := int(st.size() * c / 3.0)
			var i1 := mini(n, int(st.size() * (c + 1) / 3.0) + 1)
			if i1 - i0 < 2:
				continue
			var pts := PackedVector2Array()
			for i in range(i0, i1):
				var p: Array = st[i]
				pts.append(pos + Vector2(p[0], p[1]) * size)
			var w := size * WIDTH * wmul * (1.06 - 0.12 * c)
			ci.draw_polyline(pts, col, w, true)
			# 둥근 끝(draw_polyline 은 끝이 네모라 점으로 덮음)
			ci.draw_circle(pts[0], w * 0.5, col)
			ci.draw_circle(pts[pts.size() - 1], w * 0.5, col)


## 데이터 없는 글자: 글꼴로 왼쪽부터 k 만큼 드러냄.
static func _draw_font(ci: CanvasItem, text: String, pos: Vector2, size: float, k: float, col: Color) -> void:
	var n := int(ceil(text.length() * k))
	ci.draw_string(UiKit.serif(), pos + Vector2(0, size * 0.8), text.substr(0, n), HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * 0.82), col)
