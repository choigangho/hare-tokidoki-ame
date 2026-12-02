class_name HingeDoor
extends Usable
## 경첩 문(냉장고 문·나무 문). 원점 = 경첩 아래, 가로(t) = 경첩에서 손잡이 쪽, toward = 열리는 쪽(세계 방향).

var w := 0.8
var h := 1.7
var thick := 0.06
var color := Color(0.95, 0.95, 0.92)
var mat_key := "porcelain"
var toward := Vector3.FORWARD
var angle := 1.65
var window := false   # 위쪽 반에 간유리 창
var label_open := "열기"
var label_close := "닫기"
var snd := "wood"     # wood | metal | fridge → <snd>_open / <snd>_close
var _pivot: Node3D
var _sgn := 1.0


func _ready() -> void:
	super()
	_pivot = Node3D.new()
	add_child(_pivot)
	if window:
		var lo := h * 0.5
		var fr := 0.08
		add_box(_pivot, mat_key, Vector3(w / 2, lo / 2, 0), Vector3(w, lo, thick), color)
		add_box(_pivot, mat_key, Vector3(w / 2, h - fr / 2, 0), Vector3(w, fr, thick), color)
		for x: float in [fr / 2, w - fr / 2]:
			add_box(_pivot, mat_key, Vector3(x, (lo + h) / 2, 0), Vector3(fr, h - lo, thick), color)
		add_box(_pivot, "glass_clear", Vector3(w / 2, (lo + h - fr) / 2, 0), Vector3(w - 2 * fr, h - lo - fr, 0.008), Color(1.4, 1.4, 1.4))
	else:
		add_box(_pivot, mat_key, Vector3(w / 2, h / 2, 0), Vector3(w, h, thick), color)
	add_box(_pivot, "metal_light", Vector3(w - 0.1, h * 0.55, 0), Vector3(0.04, 0.32, thick + 0.07), Color(0.85, 0.85, 0.85))   # 손잡이
	for yy: float in [0.15, h - 0.15]:
		add_box(_pivot, "metal_light", Vector3(0.0, yy, 0), Vector3(0.03, 0.1, thick + 0.02), Color(0.8, 0.8, 0.8))   # 경첩
	add_body(_pivot, Vector3(w / 2, h / 2, 0), Vector3(w, h, thick))
	_sgn = -1.0 if toward.dot(global_basis.z) > 0.0 else 1.0
	_pivot.rotation.y = _sgn * angle if state else 0.0


func focus_pos() -> Vector3:
	return _pivot.global_transform * Vector3(w * 0.8, h * 0.55, 0)


func label() -> String:
	return label_close if state else label_open


func set_state(v: bool, instant := false) -> void:
	state = v
	if _pivot == null: return
	var a := _sgn * angle if v else 0.0
	if not instant:
		var sp := global_transform * Vector3(w * 0.8, 1.0, 0)
		if v: Sfx.play(self, snd + "_open", -3.0, 0.05, sp)
		else: get_tree().create_timer(0.18).timeout.connect(func(): Sfx.play(self, snd + "_close", -2.0, 0.05, sp))
	if instant:
		_pivot.rotation.y = a
	else:
		create_tween().tween_property(_pivot, "rotation:y", a, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
