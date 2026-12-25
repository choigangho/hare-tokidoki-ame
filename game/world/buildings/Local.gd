class_name HareLocal extends Node3D
## 바닷가 본선을 달리는 두 칸짜리 은색 보통전철의 한 칸. +X가 진행 방향이고 레일 윗면이 바닥이다.
## 모양은 tools/mesh/street_train.py 가 만든다. 여기서는 대차와 바퀴, 집전 장치를 따로 놓고 움직인다.
const LENGTH := 20.
## 가운데에서 대차까지, 대차 가운데에서 바퀴까지
const BOGIE := 6.9
const AXLE := 1.05
const WHEEL := .43
## 집전 장치의 아래 관절과 팔 길이. street_train.py 와 같다.
const PIVOT := Vector3(-7.05,3.845,0)
const ARM := 1.30
## 이보다 멀면 객실이 없는 가벼운 모형으로 바꾼다.
const REACH := 95.
var bogies: Array[Node3D] = []
var wheels: Array[Node3D] = []
var arms: Array[Node3D] = []
var shoe: Node3D
var nose := 1.

static var shells: Array[ArrayMesh] = []

## 유리는 그림자를 드리우지 않게 몸통에서 떼어 낸다.
static func parted() -> Array[ArrayMesh]:
	if shells.is_empty():
		shells = [ArrayMesh.new(),ArrayMesh.new()]
		var whole := HareStreetProps.mesh("train_car")
		for i in whole.get_surface_count():
			var mat := whole.surface_get_material(i) as BaseMaterial3D
			var to := shells[1 if mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED else 0]
			to.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,whole.surface_get_arrays(i))
			to.surface_set_material(to.get_surface_count()-1,mat)
	return shells

func part(shape: Mesh,parent: Node3D,at := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.position = at
	parent.add_child(node)
	return node

func build(front: bool) -> void:
	nose = 1. if front else -1.
	# 뒤 칸은 같은 차를 돌려 세운다.
	var shell := Node3D.new()
	shell.rotation.y = 0. if front else PI
	add_child(shell)
	var pair := parted()
	var solid := part(pair[0],shell)
	var glass := part(pair[1],shell)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for node: MeshInstance3D in [solid,glass]:
		node.visibility_range_end = REACH
	var far := part(HareStreetProps.mesh("train_car_far"),shell)
	far.visibility_range_begin = REACH
	var lamp := part(HareStreetProps.mesh("train_head" if front else "train_tail"),shell)
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for end: float in [-1.,1.]:
		var bogie := part(HareStreetProps.mesh("train_bogie"),self,Vector3(end*BOGIE,0,0))
		bogies.append(bogie)
		for off: float in [-AXLE,AXLE]:
			wheels.append(part(HareStreetProps.mesh("train_wheels"),bogie,Vector3(off,WHEEL,0)))
	if not front:
		return
	part(HareStreetProps.mesh("train_panto"),shell,PIVOT)
	for i in 2:
		arms.append(part(HareStreetProps.mesh("train_arm"),shell,PIVOT))
	shoe = part(HareStreetProps.mesh("train_shoe"),shell,PIVOT)
	reach(4.9)

## 집전 장치의 머리를 레일에서 잰 전선 높이까지 올린다. 두 팔은 길이가 같아 머리가 관절 바로 위로 오르내린다.
func reach(wire: float) -> void:
	if not shoe:
		return
	var rise := clampf(wire-.055-PIVOT.y,.05,2.2)
	var lean := asin(rise*.5/ARM)
	var knee := PIVOT+Vector3(-cos(lean),sin(lean),0)*ARM
	arms[0].rotation.z = PI-lean
	arms[1].position = knee
	arms[1].rotation.z = lean
	shoe.position = PIVOT+Vector3.UP*(rise+.055)

## 달린 거리만큼 바퀴를 굴리고 대차를 굽은 선로 쪽으로 돌린다.
func roll(line: Curve3D,at: float) -> void:
	for wheel in wheels:
		wheel.rotation.z = -fmod(at/WHEEL,TAU)
	for i in 2:
		var middle := at+(BOGIE if i else -BOGIE)
		var along := line.sample_baked(middle-AXLE).direction_to(line.sample_baked(middle+AXLE))
		var local := along*global_basis if is_inside_tree() else along*basis
		bogies[i].rotation.y = atan2(-local.z,local.x)
