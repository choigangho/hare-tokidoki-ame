extends UiScreen
## 장 고르기 — 사진부 앨범(검은 대지 黒台紙) 펼친 두 쪽(album_spread.png). UI_v10.md 3-4.
## 왼쪽 쪽 = 2026(2~5장, 흰 연필 손글씨), 오른쪽 쪽 = 2036(1장·6장·끝, 흰 라벨). 2026 필름은 현상 안 했으니 사진 없음 — 빈 모서리만.
## 아직 안 걸은 장은 빈 모서리만(제목도 안 보임). cards 순서 = 플레이 순서: 0 1장 · 1~4 2~5장 · 5 6장 · 6 끝.

signal picked(i: int)

## {number, title, date, is2036, open}
var cards: Array = []
var _sel := 0

const AT := [Vector2(1140, 234), Vector2(330, 234), Vector2(660, 234), Vector2(330, 604), Vector2(660, 604), Vector2(1470, 234), Vector2(1305, 604)]
const TILT := [0.6, -1.6, 0.9, 1.2, -1.0, -0.5, 0.4]
const PENCIL := Color(0.914, 0.894, 0.847, 0.88)


func _ready() -> void:
	super()
	while _sel < cards.size() - 1 and not cards[_sel].open:
		_sel += 1


func _paint() -> void:
	draw_rect(Rect2(0, 0, W, H), Color("#1B1D1F"))
	image("album_spread.png", Rect2(0, 0, W, H))
	var circle := UiKit.tex("red_circle.png")
	for i in mini(cards.size(), AT.size()):
		var c: Dictionary = cards[i]
		var o: Vector2 = AT[i]
		draw_set_transform_matrix(Transform2D(0.0, sc(), 0.0, Vector2.ZERO) * Transform2D(deg_to_rad(TILT[i]), o + Vector2(130, 150)) * Transform2D(0.0, Vector2(-130, -150)))
		var img := "album_corners.png" if not c.open else ("album_card_2036.png" if c.is2036 else "album_card.png")
		image(img, Rect2(0, 0, 260, 300))
		if c.open:
			var num: String = c.number
			var nw := UiKit.hand().get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
			text(num, Vector2(130 - nw / 2, 40), UiKit.hand(), 96, PENCIL)
			var px := 32.0 if c.is2036 else 20.0
			var by := 300.0 - (32.0 if c.is2036 else 22.0)
			if c.is2036:
				text(c.title, Vector2(px, by - 50), UiKit.sans(true), 20, UiKit.INK)
			else:
				text(c.title, Vector2(px, by - 58), UiKit.hand(), 32, PENCIL)
			text(c.date, Vector2(px, by - 20), UiKit.sans(), 15, UiKit.RAIN if c.is2036 else UiKit.RED)
			if i == _sel and circle:
				draw_texture_rect(circle, Rect2(-14, 300 - 104 + 8, 288, 104), false)
	draw_set_transform(Vector2.ZERO, 0.0, sc())
	hints([["confirm", UiKit.t("UI_CH_WALK", "이 장 걷기")], ["back", UiKit.t("UI_HINT_BACK", "뒤로")]], W - 80, H - 30, UiKit.LIGHT)


func _move(d: int) -> void:
	var n := cards.size()
	for k in n:
		_sel = posmod(_sel + d, n)
		if cards[_sel].open:
			return


func _key(e: InputEvent) -> bool:
	if e.is_action_pressed("ui_left") or e.is_action_pressed("ui_up"): _move(-1)
	elif e.is_action_pressed("ui_right") or e.is_action_pressed("ui_down"): _move(1)
	elif e.is_action_pressed("ui_accept") and _sel < cards.size() and cards[_sel].open: picked.emit(_sel)
	elif is_back(e): closed.emit()
	else: return false
	return true


func _gui_input(e: InputEvent) -> void:
	if not e is InputEventMouse:
		return
	var p := design(e.position)
	for i in mini(cards.size(), AT.size()):
		if Rect2(AT[i], Vector2(260, 300)).has_point(p) and cards[i].open:
			_sel = i
			if e is InputEventMouseButton and e.pressed:
				picked.emit(i)
	accept_event()
