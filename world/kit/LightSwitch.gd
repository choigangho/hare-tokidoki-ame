class_name LightSwitch
extends Usable
## 벽 스위치: 같은 tag 의 불빛(그룹 "hl_<tag>")을 켜고 끔. 원점 = 스위치판 가운데, 가로(t) 는 벽 따라.

var tag := ""
var _knob: MeshInstance3D


func _ready() -> void:
	super()
	reach = 1.5
	add_box(self, "porcelain", Vector3.ZERO, Vector3(0.08, 0.12, 0.012), Color(0.96, 0.95, 0.9))
	_knob = add_box(self, "porcelain", Vector3(0, 0, 0.012), Vector3(0.02, 0.035, 0.014), Color(0.85, 0.82, 0.75))
	_apply()


func label() -> String:
	return "불 끄기" if state else "불 켜기"


func set_state(v: bool, instant := false) -> void:
	if not instant and is_inside_tree(): Sfx.play(self, "switch", -6.0)
	state = v
	_apply()


func _apply() -> void:
	if _knob: _knob.rotation.x = -0.35 if state else 0.35
	if is_inside_tree():
		for n: Node in get_tree().get_nodes_in_group("hl_" + tag):
			(n as Node3D).visible = state
