extends "res://world/buildings/RooftopHome.gd"
## LN135 끝 B1972. 문 앞 세 단은 돌담 사이를 지나 39단의 윗참에서 직각으로 꺾인다.
const BASE := Vector3(184.08,45.15,-264.02)
const EDGE := 2.92
const RUN := .27
const RISE := .58/3.
const TOP := .017
const STONE := "998f80"
var grain: Texture2D

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint)
	if tint==STONE:
		var paving := mat as StandardMaterial3D
		paving.albedo_texture = grain
		paving.albedo_color *= Color(1.35,1.35,1.35)
		paving.uv1_triplanar = true
		paving.uv1_world_triplanar = true
	return mat

func floor_at(at: Vector2,ground: float) -> float:
	var p := to_local(Vector3(at.x,BASE.y,at.y))
	if p.z<0. or p.z>3.79 or p.x< -1.47 or p.x>.54:
		return ground
	if p.z<.36 or p.x>.31 or p.x<(-.34 if p.z>2.1 else -.79):
		return -INF
	var step := clampi(floori((p.z-(EDGE-3.*RUN))/RUN),0,3)
	return BASE.y+TOP-step*RISE

func entry_rail(boards: Texture2D,stone: Texture2D,lips: Array) -> Array:
	timber = boards
	grain = stone
	var side := Vector3(.598,0,.801).normalized()
	transform = Transform3D(Basis(side,Vector3.UP,side.cross(Vector3.UP)),BASE)
	piece(Vector3(-.427,TOP-.621,1.04),Vector3(2.166,1.242,2.146),STONE)
	for i in 3:
		var end := EDGE-(2-i)*RUN
		var h := TOP-i*RISE
		piece(Vector3(0,h-.71,end-RUN*.5),Vector3(1.304,1.42,RUN),STONE)
		for back: float in [.032,.056,.08]:
			piece(Vector3(0,h+.001,end-back),Vector3(1.034,.003,.01),FRAME)
	piece(Vector3(.0,TOP-.58-.59,3.336),Vector3(1.295,1.18,.832),STONE)
	# 비탈 쪽 집터의 절단면은 낮은 화단으로 마감한다.
	piece(Vector3(-1.103,-.636,3.08),Vector3(.912,1.306,1.94),STONE)
	piece(Vector3(-1.103,.087,3.08),Vector3(.887,.147,1.914),"554338")
	for x: float in [-1.54,-.666]:
		piece(Vector3(x,.115,3.08),Vector3(.057,.219,1.964),DARK)
	for d: float in [2.136,4.024]:
		piece(Vector3(-1.103,.115,d),Vector3(.818,.216,.058),ASH)
	var leaves := HareBorder.new().build(false,false)
	for i in 14:
		var herb := MeshInstance3D.new()
		herb.mesh = leaves
		herb.position = Vector3(-1.314+.395*(i%2),.156,2.292+.252*floori(i*.5)+.061*(i%2))
		herb.scale = Vector3.ONE*(1.21+.42*cos(i*2.51))
		herb.rotation.y = i*2.31
		add_child(herb)
	hood(-.22,2.368,2.17,.763)
	piece(Vector3(-.024,2.133,.091),Vector3(.351,.085,.21),FRAME)
	piece(Vector3(-.024,2.071,.089),Vector3(.302,.045,.165),"f2e0bb")
	# 작은 부엌창 아래 나무 화분대
	for d: float in [.42,1.81]:
		for x: float in [-1.375,-1.077]:
			piece(Vector3(x,.174,d),Vector3(.058,.346,.058),DARK)
		piece(Vector3(-1.223,.293,d),Vector3(.43,.085,.074),DARK)
	for i in 4:
		piece(Vector3(-1.398+.115*i,.36,1.1),Vector3(.108,.048,1.75),ASH)
	var mesh := HareBorder.new().build(true)
	for j in 4:
		var pot := MeshInstance3D.new()
		pot.mesh = mesh
		pot.scale = Vector3.ONE*(.81+.175*sin(j*2.))
		pot.position = Vector3(-1.22,.384+pot.scale.x*.024,.439+j*.449)
		pot.rotation.y = j*1.856
		add_child(pot)
	finish_parts()
	# 현관 난간을 바깥쪽 계단 코에 잇고 축대가 높아지는 굽이에서 마친다.
	var rail := []
	for p: Vector3 in [Vector3(.55,TOP,.114),Vector3(.55,TOP,1.323),Vector3(.55,TOP,2.3),
			Vector3(.55,TOP-RISE,2.57),Vector3(.55,TOP-2.*RISE,2.84),Vector3(.55,TOP-.58,3.14)]:
		var foot := to_global(p)
		rail.append([foot.x,-foot.z,foot.y])
	for i in 18:
		var lip: Array = lips[i]
		var edge := Vector3(lip[3],lip[4],lip[5])
		edge = edge.move_toward(Vector3(lip[0],lip[1],lip[2]),.082)
		rail.append([edge.x,edge.y,edge.z])
	return rail
