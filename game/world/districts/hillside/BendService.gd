extends "res://world/buildings/Structure.gd"
## 윗집에서 내려오는 쪽 기준으로 빗물받이, 배전함, 기초의 통풍구를 벽면에 맞춘다.
const PAINT := "b2afa2"
const IRON := "64645f"
const DARK := "373c3b"
const PIPE := "797870"
var tubes := {}

func build(house: Dictionary) -> void:
	var near_end: Array = house.poly[2]
	var far_end: Array = house.poly[1]
	var a := Vector3(near_end[0],house.z,-near_end[1])
	var b := Vector3(far_end[0],house.z,-far_end[1])
	# +Z는 골목, +X는 내리막.
	var axis := a.direction_to(b)
	position = a
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	var length := b.distance_to(a)
	var post := length-2.88
	# 아래층 처마는 벽에서 40 cm 돌출한다.
	piece(Vector3(length*.5,2.543,.407),Vector3(length+.14,.074,.087),IRON)
	for j in 9:
		piece(Vector3(.149+j*(length-.298)/8.,2.537,.408),Vector3(.028,.084,.099),PIPE)
	piece(Vector3(post,2.479,.404),Vector3(.159,.116,.119),IRON)
	var elbow := Vector3(post,2.19,.125)
	span(Vector3(post,2.438,.405),elbow,.069,.069,PIPE)
	var low := Vector3(post,-.454,.125)
	tube(tubes,elbow.lerp(low,.5),.039,elbow.distance_to(low)+.048,PIPE)
	for y: float in [2.19,1.78,.63,-.17]:
		tube(tubes,Vector3(post,y,.125),.047,.042,IRON)
		piece(Vector3(post,y,.075),Vector3(.067,.031,.081),IRON)
	# 박스 위쪽 옴폭 들어간 창과 그 아래 실외 배관.
	var at := Vector3(length-3.34,1.10,.125)
	piece(at,Vector3(.354,.461,.177),IRON)
	piece(at+Vector3.BACK*.092,Vector3(.324,.428,.032),PAINT)
	piece(at+Vector3.UP*.234,Vector3(.391,.026,.224),PIPE)
	piece(at+Vector3(0,.065,.115),Vector3(.209,.102,.021),DARK)
	piece(at+Vector3(0,.064,.127),Vector3(.18,.067,.009),"50645e")
	for j in 6:
		piece(at+Vector3(0,.03+j*.014,.133),Vector3(.161,.006,.004),IRON)
	piece(at+Vector3(.082,-.102,.111),Vector3(.096,.044,.006),"dad8c6")
	for side: float in [-1.,1.]:
		var x := at.x+side*.085
		tube(tubes,Vector3(x,.252,.118),.016,1.387,PIPE)
		for y: float in [.85,.4,-.21]:
			piece(Vector3(x,y,.096),Vector3(.059,.027,.092),IRON)
	for x: float in [1.23,4.52]:
		piece(Vector3(x,-.127,.076),Vector3(.477,.186,.036),IRON)
		piece(Vector3(x,-.127,.097),Vector3(.444,.147,.016),DARK)
		for j in 6:
			piece(Vector3(x,-.186+j*.023,.112),Vector3(.451,.01,.027),PIPE,Basis(Vector3.RIGHT,.31))
	finish_tubes(tubes)
	finish_parts()
