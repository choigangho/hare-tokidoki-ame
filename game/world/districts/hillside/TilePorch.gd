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
	position = Vector3(109.87,31.05,-86.38)
	var axis := Vector3(-4.50,0,-5.97).normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	piece(Vector3(0,-.114,.239),Vector3(2.04,.25,.56),DARK)
	for i in 8:
		for j in 3:
			piece(Vector3((i-3.5)*.254,.018,.085+.175*j),Vector3(.249,.019,.169),TILE[(i*5+j*2+i%2)%3])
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

# 해협 계단 맞은편의 B2352. 1 m 폭 기단 안에만 화분과 가림살을 둔다.
func corner(beds: Array) -> void:
	var house := HareStructure.new()
	add_child(house)
	var axis := Vector3(5.36,0,-6.07).normalized()
	var frame := Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),Vector3(116.07,29.7,-85.17))
	house.transform = transform.affine_inverse()*frame
	# 작은 젖빛 창은 세로살, 큰 창은 얕은 차양과 빨랫대 받침.
	for i in 9:
		house.piece(Vector3(1.601+i*.107,2.052,.133),Vector3(.024,.91,.027),METAL)
	for h: float in [1.712,2.39]:
		house.piece(Vector3(2.028,h,.11),Vector3(1.06,.034,.041),DARK)
		for x: float in [1.53,2.52]:
			house.piece(Vector3(x,h,.051),Vector3(.047,.067,.122),DARK)
	house.piece(Vector3(6.075,2.723,.31),Vector3(2.133,.054,.66),METAL,Basis(Vector3.RIGHT,.13))
	house.piece(Vector3(6.075,2.663,.642),Vector3(2.162,.077,.051),DARK)
	for x: float in [5.18,6.97]:
		house.span(Vector3(x,2.41,.01),Vector3(x,2.67,.46),.033,.039,DARK)
		house.span(Vector3(x,1.89,.012),Vector3(x,2.13,.52),.028,.029,METAL)
		house.piece(Vector3(x,2.123,.285),Vector3(.037,.037,.53),METAL)
	house.piece(Vector3(6.075,2.154,.492),Vector3(2.36,.028,.028),"b7bfbc")
	var rack := preload("res://world/districts/hillside/RidgeLaundry.gd").new()
	house.add_child(rack)
	rack.position = Vector3(6.075,.06,-.033)
	rack.cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	rack.towel(-.56,.48,.78,Color("ead7ab"),Color("994f46"))
	rack.towel(.18,.81,.98,Color("aec3bf"),Color("f0e6d5"))
	rack.finish_cloth()
	rack.finish_parts()
	# 엇갈린 세 단과 공용 계단 사이의 좁은 흙받이.
	house.piece(Vector3(-1.021,-.28,.472),Vector3(.49,.93,.908),"8f8779")
	house.piece(Vector3(-1.021,.193,.472),Vector3(.526,.064,.94),TILE[0])
	house.piece(Vector3(-1.021,.228,.472),Vector3(.444,.018,.85),"483928")
	for z: float in [.28,.64]:
		var foot := frame*Vector3(-1.023,.188,z)
		beds.append(["shrub",foot.x,foot.y,foot.z,.28,z*7.])
	# 벽 아래 계량기, 빗물 홈통과 나무 화분.
	var pipes := {}
	house.span(Vector3(-.59,9.124,.601),Vector3(8.68,9.124,.775),.105,.091,METAL)
	for x: float in [.21,7.91]:
		var top := 8.72 if x<1. else 5.86
		var reach := .61 if x<1. else .62
		house.tube(pipes,Vector3(x,top*.5,.085),.044,top+.032,METAL)
		house.span(Vector3(x,top,.085),Vector3(x,top+.39,reach),.083,.083,METAL)
		for j in range(6 if x<1. else 4):
			house.tube(pipes,Vector3(x,.52+j*1.65,.085),.051,.034,DARK)
			house.piece(Vector3(x,.52+j*1.65,.033),Vector3(.021,.039,.083),DARK)
	house.piece(Vector3(.61,1.49,.096),Vector3(.29,.38,.206),"979991")
	house.piece(Vector3(.61,1.51,.203),Vector3(.208,.134,.02),DARK)
	house.piece(Vector3(.61,1.52,.217),Vector3(.151,.04,.016),"b7bfbc")
	house.tube(pipes,Vector3(.61,.69,.069),.021,1.4,METAL)
	for i in 3:
		var x := 1.61+i*.69
		house.piece(Vector3(x,.127,.534),Vector3(.649,.257,.364),WOOD)
		house.piece(Vector3(x,.249,.534),Vector3(.677,.061,.39),"885f45")
		house.piece(Vector3(x,.28,.534),Vector3(.606,.01,.321),"483928")
		var root := frame*Vector3(x,.236,.534)
		beds.append(["ajisai" if i!=1 else "shrub",root.x,root.y,root.z,.53 if i!=1 else .36,i*2.32])
	for side: float in [4.08,4.93,5.78,6.63,7.48]:
		house.piece(Vector3(side,.322,.895),Vector3(.04,.698,.04),METAL)
	for h: float in [.23,.66]:
		house.piece(Vector3(5.78,h,.895),Vector3(3.44,.038,.04),METAL)
	house.finish_tubes(pipes,10)
	house.finish_parts()
