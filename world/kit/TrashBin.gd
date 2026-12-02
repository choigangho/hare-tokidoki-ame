class_name TrashBin
extends Usable
## 뚜껑 달린 둥근 쓰레기통(ポリバケツ): E 로 뚜껑을 열고 닫음. 봉투를 들고 E 면 버림(안에 봉투가 쌓임).

var radius := 0.28
var height := 0.62
var color := Color(0.22, 0.42, 0.62)
var bags := 0
var _lid: Node3D
var _fill: MeshInstance3D


func _ready() -> void:
	super()
	reach = 1.6
	var m := mat("plastic", color)
	var body := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius * 0.88
	cm.height = height
	body.mesh = cm
	body.material_override = m
	body.position = Vector3(0, height / 2, 0)
	add_child(body)
	_fill = MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = radius * 0.92
	fm.bottom_radius = radius * 0.92
	fm.height = 0.02
	_fill.mesh = fm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.85, 0.87, 0.85)
	_fill.material_override = bm
	add_child(_fill)
	_lid = Node3D.new()
	_lid.position = Vector3(0, height, -radius)          # 뒤쪽 가장자리가 경첩
	add_child(_lid)
	var lid := MeshInstance3D.new()
	var lm := CylinderMesh.new()
	lm.top_radius = radius * 1.02
	lm.bottom_radius = radius * 1.06
	lm.height = 0.05
	lid.mesh = lm
	lid.material_override = m
	lid.position = Vector3(0, 0.025, radius)
	_lid.add_child(lid)
	var knob := MeshInstance3D.new()
	var km := BoxMesh.new()
	km.size = Vector3(0.14, 0.03, 0.04)
	knob.mesh = km
	knob.material_override = m
	knob.position = Vector3(0, 0.065, radius)
	_lid.add_child(knob)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = radius
	cy.height = height
	cs.shape = cy
	cs.position = Vector3(0, height / 2, 0)
	sb.add_child(cs)
	add_child(sb)
	_show_fill()
	_lid.rotation.x = -1.9 if state else 0.0


func focus_pos() -> Vector3:
	return global_position + Vector3.UP * height


func label() -> String:
	if Usable.held is TrashBag: return "쓰레기 버리기"
	return "뚜껑 닫기" if state else "뚜껑 열기"


func use() -> void:
	if Usable.held is TrashBag:
		var bag := Usable.held as TrashBag
		var was := state
		set_state(true)
		bag.throw_into(global_position + Vector3.UP * height)
		bags += 1
		get_tree().create_timer(0.5).timeout.connect(func():
			_show_fill()
			if not was: set_state(false))
		return
	set_state(not state)


func set_state(v: bool, instant := false) -> void:
	state = v
	if _lid == null: return
	var a := -1.9 if v else 0.0
	if not instant and is_inside_tree():
		if v: Sfx.play(self, "lid_open", -6.0, 0.06, focus_pos())
		else: get_tree().create_timer(0.25).timeout.connect(func(): Sfx.play(self, "lid_close", -4.0, 0.06, focus_pos()))
	if instant: _lid.rotation.x = a
	else: create_tween().tween_property(_lid, "rotation:x", a, 0.35).set_trans(Tween.TRANS_SINE)


func _show_fill() -> void:
	var f := clampf(0.25 + 0.18 * bags, 0.0, 0.92)
	_fill.position = Vector3(0, height * f, 0)
