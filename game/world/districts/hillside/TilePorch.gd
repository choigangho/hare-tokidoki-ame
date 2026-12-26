extends "res://world/buildings/Structure.gd"
## 기와 골목 B2353의 미닫이. 문턱과 난간이 끊기는 지점 사이에 작은 타일 현관을 둔다.
const DARK := "494746"
const WOOD := "6c4b34"
const METAL := "656d6c"
const TILE := ["a79c8c","b2a591","a29689"]
var timber: Texture2D
var grain: Texture2D

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==WOOD or tint in TILE:
		mat.albedo_texture = timber if tint==WOOD else grain
		mat.albedo_color *= Color(1.4,1.4,1.4)
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
	return mat

func build(wood: Texture2D,concrete: Texture2D) -> void:
	timber = wood
	grain = concrete
	position = Vector3(109.87,31.68,-86.38)
	var axis := Vector3(-4.50,0,-5.97).normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	piece(Vector3(0,-.114,.239),Vector3(2.04,.25,.56),DARK)
	for i in 8:
		for j in 3:
			piece(Vector3((i-3.5)*.254,.018,.085+.175*j),Vector3(.249,.019,.169),TILE[(i*5+j*2+i%2)%3])
	# 참 높이에 맞춘 미닫이 두 짝
	for side: float in [-1.,1.]:
		piece(Vector3(side*.41,1.0,.06+.02*side),Vector3(.84,1.98,.05),WOOD)
		piece(Vector3(side*.41,1.22,.075+.02*side),Vector3(.66,1.24,.03),"77848c")
		for j in 3:
			piece(Vector3(side*.41+(j-1)*.22,1.22,.095+.02*side),Vector3(.02,1.24,.012),WOOD)
	piece(Vector3(0,2.03,.07),Vector3(1.78,.09,.13),DARK)
	# 미닫이문 위의 얕은 차양. 양옆 받침은 문틀 바깥쪽으로.
	var tilt := Basis(Vector3.RIGHT,.128)
	piece(Vector3(.04,2.28,.35),Vector3(2.08,.068,.78),METAL,tilt)
	piece(Vector3(.04,2.207,.741),Vector3(2.1,.103,.055),WOOD)
	piece(Vector3(.04,2.197,.791),Vector3(2.16,.071,.065),DARK)
	for i in 7:
		piece(Vector3((i-3)*.318,2.222,.336),Vector3(.039,.057,.702),WOOD,tilt)
	for side: float in [-1.,1.]:
		piece(Vector3(side*.872,1.846,.089),Vector3(.069,.77,.076),WOOD)
		span(Vector3(side*.872,1.75,.1),Vector3(side*.872,2.177,.607),.055,.06,WOOD)
	piece(Vector3(.04,2.163,.231),Vector3(.36,.074,.153),DARK)
	piece(Vector3(.04,2.11,.231),Vector3(.29,.067,.132),"f2e6c7")
	# 빗물받이에서 내려오는 홈통과 고정쇠.
	var pipes := {}
	tube(pipes,Vector3(1.048,.93,.083),.039,2.13,METAL)
	span(Vector3(1.048,1.976,.083),Vector3(1.048,2.187,.791),.074,.074,METAL)
	for h: float in [.25,1.68]:
		tube(pipes,Vector3(1.048,h,.083),.048,.038,DARK)
		piece(Vector3(1.048,h,.039),Vector3(.032,.027,.1),DARK)
	finish_tubes(pipes,10)
	finish_parts()
