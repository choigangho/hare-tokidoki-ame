extends "res://world/nature/Glory.gd"
## 운동장 북쪽 교사. 첫 유리창의 좌하단에서 벽을 따라 11.5 m.
const WALL := Vector3(191.47446,23.37,-195.37566)
const ALONG := Vector3(0.921308103,0,-0.388833357)
const OUT := Vector3(0.388833357,0,0.921308103)
const ORIGIN := WALL+ALONG*11.5
const ENAMEL := "84a39e"
const EDGE := "b6bcad"
const JOINT := "546768"
const METAL := "aeb8b9"
const INK := "353e40"
var tubes: Dictionary = {}

var grain: Texture2D

func part_material(tint: String) -> Material:
	if tint=="979289" and grain:
		var paving := ShaderMaterial.new()
		paving.shader = preload("res://shaders/Avenue.gdshader")
		paving.set_shader_parameter("paint",Color(tint))
		paving.set_shader_parameter("grain",grain)
		return paving
	return super.part_material(tint)

func floor_at(at: Vector2,ground: float) -> float:
	var delta := Vector3(at.x-ORIGIN.x,0,at.y-ORIGIN.z)
	if absf(delta.dot(ALONG))<=2.19 and is_finite(ground):
		var d := delta.dot(OUT)
		if d>=1. and d<2.14:
			return ORIGIN.y+(.06 if d>1.945 else .049)
	return ground

func blocks(at: Vector2) -> bool:
	var delta := Vector3(at.x-ORIGIN.x,0,at.y-ORIGIN.z)
	if delta.length_squared()>38.:
		return false
	var x := delta.dot(ALONG)
	var d := delta.dot(OUT)
	return d>-.2 and ((absf(x)<2.28 and d<1.65) or (x>2.18 and x<5.57 and d<1.37))

func build_wash(concrete: Texture2D) -> void:
	grain = concrete
	position = ORIGIN
	basis = Basis(ALONG,Vector3.UP,OUT)
	# 받침과 깊이 있는 긴 물통. 앞 턱은 손이 닿는 높이로 맞춘다.
	for x: float in [-1.83,0.,1.83]:
		piece(Vector3(x,.18,1.04),Vector3(.195,.58,.55),JOINT)
		piece(Vector3(x,.014,1.04),Vector3(.29,.165,.63),"9e9a8d")
	piece(Vector3(0,.48,1.04),Vector3(4.02,.13,.64),ENAMEL)
	piece(Vector3(0,.631,1.34),Vector3(4.02,.19,.082),JOINT)
	piece(Vector3(0,.735,1.34),Vector3(4.04,.041,.1),EDGE)
	piece(Vector3(0,.777,.735),Vector3(4.02,.49,.108),JOINT)
	piece(Vector3(0,1.034,.735),Vector3(4.04,.036,.139),EDGE)
	for sign_x: float in [-1.,1.]:
		piece(Vector3(sign_x*1.974,.63,1.04),Vector3(.072,.2,.53),ENAMEL)
		piece(Vector3(sign_x*1.974,.734,1.04),Vector3(.091,.04,.505),EDGE)
		var drain := Vector3(sign_x*1.47,.545,1.03)
		tube(tubes,drain,.069,.009,METAL)
		tube(tubes,drain+Vector3.UP*.006,.05,.008,INK)
		tube(tubes,drain-Vector3.UP*.35,.048,.74,JOINT)
		for i in range(-2,3):
			piece(drain+Vector3(i*.016,.011,0),Vector3(.006,.004,.074),METAL)
	for i in range(40):
		var x := (i-19.5)*.1
		for j in range(5):
			var tint := "789791" if (i*17+j*7)%13<3 else ENAMEL
			piece(Vector3(x,.59+j*.095,.79),Vector3(.097,.092,.014),tint)
			if j<2:
				piece(Vector3(x,.585+j*.093,1.382),Vector3(.097,.09,.013),tint)
	for i in range(6):
		faucet((i-2.5)*.648,i)
	# 배수 홈은 발판 외곽과 같은 높이로 묻고 쇠살 윗면만 드러낸다.
	for i in range(6):
		piece(Vector3((i-2.5)*.73,-.055,1.47),Vector3(.727,.208,.95),"979289")
	piece(Vector3(0,-.06,2.042),Vector3(4.38,.215,.189),INK)
	for j in range(98):
		piece(Vector3((j-48.5)*.0445,.053,2.042),Vector3(.021,.013,.185),JOINT)
	for z: float in [1.95,2.133]:
		piece(Vector3(0,.056,z),Vector3(4.38,.016,.016),METAL)
	pots()
	finish_vines()
	finish_tubes(tubes)
	tubes.clear()
	clock_face()
	finish_parts()
	finish_tubes(tubes,64)
	for child in get_children():
		if child is MultiMeshInstance3D:
			child.visibility_range_end = 65.

func faucet(x: float,i: int) -> void:
	var hub := Vector3(x,.91,.949)
	tube(tubes,hub-Vector3.BACK*.144,.053,.018,METAL,0.,PI/2)
	tube(tubes,hub-Vector3.BACK*.075,.022,.15,METAL,0.,PI/2)
	tube(tubes,hub,.037,.087,METAL)
	tube(tubes,hub+Vector3.UP*.054,.013,.051,JOINT)
	tube(tubes,hub+Vector3.UP*.078,.012,.124,METAL,PI/2)
	tube(tubes,hub+Vector3.UP*.088,.012,.009,"456995")
	span(hub,hub+Vector3(0,-.043,.102),.032,.031,METAL)
	tube(tubes,hub+Vector3(0,-.062,.102),.02,.052,METAL)
	if i not in [1,4]:
		return
	# 두 개의 비누망은 수도꼭지 목에 고리를 건다.
	var knot := hub+Vector3(.087,-.133,-.011)
	span(hub+Vector3(0,0,-.057),knot,.006,.006,EDGE)
	var center := knot+Vector3(0,-.06,0)
	piece(center,Vector3(.069,.085,.046),"eee5c8",Basis(Vector3.BACK,.11))
	for j in range(8):
		var rim := center+Vector3(.046,0,0).rotated(Vector3.UP,j*PI/4.)
		var cord := "d88977" if i==1 else "82b6be"
		span(knot,rim,.005,.005,cord)
		span(rim,center-Vector3.UP*.055,.005,.005,cord)

func clock_face() -> void:
	# 첫째와 둘째 층 사이. 오후 장면의 고정 시각은 3시 42분.
	var dial := Vector3(4.89,3.78,.197)
	piece(dial-Vector3.BACK*.18,Vector3(.48,.4,.16),INK)
	tube(tubes,dial,.57,.306,INK,0.,PI/2)
	tube(tubes,dial+Vector3.BACK*.155,.532,.025,EDGE,0.,PI/2)
	for i in range(60):
		var frame := Basis(Vector3.BACK,-i*TAU/60.)
		var major := i%5==0
		piece(dial+frame.y*(.447 if major else .483)+Vector3.BACK*.17,
			Vector3(.028 if major else .011,.102 if major else .033,.009),INK,frame)
	for i in range(2):
		var angle := -(3.7/12. if i==0 else 42./60.)*TAU
		var frame := Basis(Vector3.BACK,angle)
		var hand := .294 if i==0 else .437
		piece(dial+frame.y*(hand*.5-.03)+Vector3.BACK*(.183+.014*i),Vector3(.04-i*.014,hand+.06,.012),INK,frame)
	tube(tubes,dial+Vector3.BACK*.206,.034,.018,"b65136",0.,PI/2)


# 교실마다 키우는 나팔꽃. 줄기마다 감아 오르는 높이와 방향을 달리한다.
func pots() -> void:
	leaves.rng.seed = 202199
	var blue := "426b8e"
	piece(Vector3(3.89,-.056,.89),Vector3(2.86,.164,.506),"979289")
	for i in range(6):
		var base := Vector3(2.72+.465*i,.026,.89)
		var tint := blue if i!=4 else "557e90"
		piece(base+Vector3.UP*.122,Vector3(.317,.244,.317),tint)
		piece(base+Vector3.UP*.238,Vector3(.352,.038,.352),tint)
		piece(base+Vector3.UP*.256,Vector3(.301,.008,.301),SOIL)
		piece(base+Vector3(0,.127,.161),Vector3(.141,.057,.008),EDGE)
		for side: float in [-1.,1.]:
			for depth: float in [-1.,1.]:
				tube(tubes,base+Vector3(.117*side,.677,.117*depth),.007,.873,GREEN)
			for h: float in [.468,.73,1.038]:
				piece(base+Vector3(side*.117,h,0),Vector3(.009,.009,.243),GREEN)
				piece(base+Vector3(0,h,side*.117),Vector3(.243,.009,.009),GREEN)
		climb(base+Vector3(.099,.26,.092),.52+.077*i,0.,i)
		climb(base+Vector3(-.103,.26,-.093),.81-.051*i,-.14,i+9)
