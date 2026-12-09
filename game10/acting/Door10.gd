class_name Door10
extends Node3D
## 여닫는 문(언리얼 AsaDoor 이식). 원점 = 경첩, 판은 +오른쪽(로컬 +X)으로 폭만큼, 바닥에서 위로.
## 인물이 170 cm 안에 오면 열림(2.5초 뒤 닫힘), 플레이어 E(180 cm 안) = 열고 닫기 + 손 뻗기.
## 녹슨 문(sticky): 처음 열 때 20 % 에서 0.35초 덜컥. 진짜 문 모델이 생기면 그룹 "door_mesh:<tag>" 노드를 찾아 경첩에 붙임.

signal changed(door: Door10, open: bool)

var tag := ""
var width := 0.85
var height := 1.9
var thick := 0.04
var open_deg := 95.0
var speed := 1.6
var locked := false
var auto_for_figures := true
var sticky := false
var color := Color(0.32, 0.3, 0.27)

var hinge: Node3D
var panel: StaticBody3D
var want_open := false
var amount := 0.0
var hold_t := 0.0
var jammed := false
var jam_t := 0.0


func _ready() -> void:
	add_to_group("doors")
	hinge = Node3D.new()
	add_child(hinge)
	panel = StaticBody3D.new()
	hinge.add_child(panel)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, height, thick)
	mi.mesh = bm
	mi.material_override = U.mat(color)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = bm.size
	cs.shape = bs
	cs.set_meta("surface", "wood")
	panel.add_child(mi)
	panel.add_child(cs)
	panel.position = Vector3(width * 0.5, height * 0.5, 0)
	for n in get_tree().get_nodes_in_group("door_mesh:" + tag):
		(n as Node3D).reparent(hinge, true)
		mi.visible = false
		break


func center() -> Vector3:
	return global_transform * Vector3(width * 0.5, 0.9, 0)


func set_open(b: bool) -> void:
	want_open = b
	hold_t = 1e9 if b else 0.0


func set_locked(b: bool) -> void:
	locked = b
	if b: want_open = false


func _process(dt: float) -> void:
	var c := center()
	var near := false
	if auto_for_figures and not locked:
		for f: Node3D in get_tree().get_nodes_in_group("figures"):
			if f.visible and (f.global_position + Vector3(0, 0.9, 0)).distance_to(c) < 1.7:
				near = true
				break
	if near:
		if not want_open: changed.emit(self, true)
		want_open = true
		hold_t = maxf(hold_t, 2.5) if hold_t < 1e8 else hold_t
	var pl := Player10.shared
	if pl and not locked and not pl.frozen and Input.is_action_just_pressed("interact") and (pl.global_position + Vector3(0, 0.9, 0)).distance_to(c) < 1.8:
		want_open = not want_open
		hold_t = 1e9 if want_open else 0.0
		changed.emit(self, want_open)
		if pl.hands: pl.hands.play_action("reach")
	if hold_t < 1e8 and hold_t > 0.0:
		hold_t -= dt
		if hold_t <= 0.0:
			want_open = false
			changed.emit(self, false)
	if sticky and want_open and not jammed and amount > 0.2:
		jammed = true
		jam_t = 0.35
	if jam_t > 0.0:
		jam_t -= dt
		return
	amount = U.approach(amount, 1.0 if want_open else 0.0, dt, speed)
	hinge.rotation.y = -deg_to_rad(open_deg) * U.smooth01(amount)
