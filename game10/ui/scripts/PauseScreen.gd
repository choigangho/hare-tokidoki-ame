extends UiScreen
## 일시정지(Esc) — 사진부 일지 한 장(pause_page.png: 「写真部 日誌」, 날씨 칸, 줄). UI_v10.md 3-2.
## 장 이름·날짜·남은 컷 도장·메뉴만 글자. 2036 장이면 컷 도장 없음.

signal picked(item: int)

enum Item { RESUME, NOTEBOOK, PHOTOS, SETTINGS, RESTART, TO_TITLE }

var chapter_title := ""
var era := ""               # 예: 「2026 · 7월 · 3장」
var frame := 0              # 지금 필름 칸(0 = 안 보임)

var _menu: PaperMenu


func _ready() -> void:
	super()
	_menu = PaperMenu.new()
	_menu.font_size = 31
	_menu.line_h = 64.5
	add_child(_menu)
	_menu.set_items(PackedStringArray([
		UiKit.t("UI_PAUSE_RESUME", "계속 걷기"), UiKit.t("UI_PAUSE_NOTE", "노트 보기"), UiKit.t("UI_PAUSE_PHOTOS", "사진 보기"),
		UiKit.t("UI_PAUSE_SETTINGS", "설정"), UiKit.t("UI_PAUSE_RESTART", "이 장 처음부터"), UiKit.t("UI_PAUSE_TITLE", "시작 화면으로")]))
	_menu.picked.connect(func(i: int) -> void: picked.emit(i))
	_menu.back.connect(func() -> void: picked.emit(Item.RESUME))
	_menu.grab_focus()


func _process(dt: float) -> void:
	super(dt)
	_menu.scale = sc()
	_menu.position = Vector2(206, 388) * sc()
	_menu.rotation = deg_to_rad(-0.6)


func _paint() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.08, 0.095, 0.11, 0.18))     # 뒤가 비쳐 보이게 옅게
	image("pause_page.png", Rect2(70, 0, 780, 1080))
	draw_set_transform(Vector2(166, 112) * sc(), deg_to_rad(-0.6), sc())
	text(chapter_title, Vector2.ZERO, UiKit.serif(), 44, UiKit.BLUE)
	text(era, Vector2(0, 76), UiKit.sans(), 17, UiKit.BLUE)
	if frame > 0:   # 컷 수 도장(빨간 테두리)
		var s := "▸ %d / 36" % frame
		var w := UiKit.sans(true).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var r := Rect2(420 - w - 24, 126, w + 24, 34)
		draw_rect(r, UiKit.RED, false, 2.0)
		text(s, r.position + Vector2(12, 4), UiKit.sans(true), 18, UiKit.RED)
	draw_set_transform(Vector2.ZERO, 0.0, sc())
	hints([["pause", UiKit.t("UI_PAUSE_RESUME", "계속 걷기")], ["confirm", UiKit.t("UI_HINT_PICK", "고르기")]], W - 80, H - 56, UiKit.LIGHT)
