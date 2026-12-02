class_name SlideDoor
extends Usable
## 나무 틀 유리 미닫이 한 짝(아래 허리판, 위 유리, 가로살 둘). 원점 = 닫힌 문 아래 가운데.
## slide: 열 때 가로(t) 방향으로 미는 거리(부호 포함).

var w := 0.9
var h := 2.2
var koshi := 0.55
var slide := 0.9
var style := "glass"   # glass(유리 미닫이) | fusuma(종이 바른 맹장지)
var _panel: Node3D


func _ready() -> void:
	super()
	_panel = Node3D.new()
	add_child(_panel)
	var t := 0.045
	if style == "fusuma":
		add_box(_panel, "cloth", Vector3(0, h / 2, 0), Vector3(w - 0.03, h - 0.03, 0.022), Color(0.93, 0.9, 0.8))
		for yy: float in [0.015, h - 0.015]:
			add_box(_panel, "wood_dark", Vector3(0, yy, 0), Vector3(w, 0.03, 0.03))
		for s: float in [-1.0, 1.0]:
			add_box(_panel, "wood_dark", Vector3(s * (w / 2 - 0.015), h / 2, 0), Vector3(0.03, h, 0.03))
		for s: float in [-1.0, 1.0]:   # 둥근 손잡이(引手) 양면
			add_box(_panel, "metal_dark", Vector3(-signf(slide) * (w / 2 - 0.09), h * 0.47, s * 0.013), Vector3(0.05, 0.07, 0.006), Color(0.4, 0.35, 0.3))
		add_body(_panel, Vector3(0, h / 2, 0), Vector3(w, h, 0.03))
		_panel.position.x = slide if state else 0.0
		return
	add_box(_panel, "wood", Vector3(0, koshi / 2, 0), Vector3(w - 0.02, koshi, 0.03), Color(0.75, 0.6, 0.45))
	add_box(_panel, "glass_clear", Vector3(0, koshi + (h - koshi) / 2, 0), Vector3(w - 2 * t, h - koshi - t, 0.006))
	for yy: float in [t / 2, koshi, h - t / 2]:
		add_box(_panel, "wood_dark", Vector3(0, yy, 0.01), Vector3(w, t, 0.04))
	for k in [1, 2]:
		add_box(_panel, "wood_dark", Vector3(0, koshi + k * (h - koshi) / 3, 0.01), Vector3(w, 0.02, 0.04))
	for s: float in [-1.0, 1.0]:
		add_box(_panel, "wood_dark", Vector3(s * (w / 2 - t / 2), h / 2, 0.01), Vector3(t, h, 0.045))
	add_box(_panel, "metal_light", Vector3(-signf(slide) * (w / 2 - 0.08), koshi + 0.45, 0.03), Vector3(0.025, 0.12, 0.012), Color(0.7, 0.62, 0.45))   # 손잡이(당기는 쪽)
	add_body(_panel, Vector3(0, h / 2, 0), Vector3(w, h, 0.05))
	_panel.position.x = slide if state else 0.0


func focus_pos() -> Vector3:
	return _panel.global_position + Vector3.UP * 1.1


func label() -> String:
	if style == "fusuma": return "닫기" if state else "열기"
	return "문 닫기" if state else "문 열기"


func set_state(v: bool, instant := false) -> void:
	state = v
	if _panel == null: return
	var tx := slide if v else 0.0
	if not instant: Sfx.play(self, "slide_open" if v else "slide_close", -4.0 if style == "glass" else -9.0, 0.06 if style == "glass" else 0.15, _panel.global_position + Vector3.UP * 1.0)
	if instant:
		_panel.position.x = tx
	else:
		create_tween().tween_property(_panel, "position:x", tx, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
