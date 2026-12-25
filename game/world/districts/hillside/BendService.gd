extends "res://world/buildings/Structure.gd"
## 윗집에서 내려오는 쪽 기준으로 빗물받이, 배전함, 기초의 통풍구를 벽면에 맞춘다.
const PAINT := "b2afa2"
const IRON := "64645f"
const DARK := "373c3b"
const PIPE := "797870"
var tubes := {}

func build(house: Dictionary) -> void:
	rail_cafe(house)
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

# N285. B2392의 선로 쪽 벽. 동쪽 모서리를 원점으로 두고 서쪽으로 갈수록 길이 내려간다.
func rail_cafe(house: Dictionary) -> void:
	var shop := preload("res://world/buildings/Shop.gd").new()
	get_parent().add_child(shop)
	var end: Array = house.poly[0]
	var start: Array = house.poly[1]
	shop.position = Vector3(end[0],4.57,-end[1])
	var side := Vector3(end[0]-start[0],0,start[1]-end[1]).normalized()
	shop.basis = Basis(side,Vector3.UP,side.cross(Vector3.UP))
	var trim := "507ab0"
	var cream := "f0ead6"
	var wood := "654939"
	var shutter := -2.99
	var pipes := {}
	shop.piece(Vector3(-4.47,.95,.118),Vector3(8.96,3.2,.144),cream)
	shop.piece(Vector3(-4.47,2.51,.214),Vector3(8.99,.086,.19),"d3cdbd")
	shop.piece(Vector3(-4.47,2.92,.093),Vector3(8.96,.78,.13),cream)
	# 2층 미닫이 창과 푸른 덧살창.
	for x: float in [-2.61,-6.51]:
		shop.piece(Vector3(x,4.08,.087),Vector3(2.98,1.49,.078),IRON)
		for i in 4:
			var at := Vector3(x+(i-1.5)*.724,4.08,.143)
			shop.piece(at,Vector3(.698,1.41,.04),"8498a3" if i%2 else "667783")
			if i<2: continue
			for j in 18:
				shop.piece(at+Vector3(0,-.66+j*.078,.072),Vector3(.708,.055,.05),"7398bb",Basis(Vector3.RIGHT,.29))
			for sign_x: float in [-1.,1.]:
				shop.piece(at+Vector3(sign_x*.35,0,.09),Vector3(.035,1.44,.056),trim)
		shop.piece(Vector3(x,4.87,.19),Vector3(3.19,.074,.41),PAINT)
	# 문설주 안쪽 갈색 셔터. 문 양옆의 파란 판에는 가상의 메뉴만 붙인다.
	shop.piece(Vector3(shutter,1.052,.253),Vector3(1.45,1.834,.05),DARK)
	for i in range(5,39):
		shop.piece(Vector3(shutter,-.022+.05*i,.29),Vector3(1.324,.045,.03),"725643" if i%3 else "806350")
	shop.piece(Vector3(shutter,.197,.264),Vector3(1.41,.061,.082),"93876c")
	for sign_x: float in [-1.,1.]:
		var panel := Vector3(shutter+sign_x*.944,1.298,.218)
		shop.piece(panel,Vector3(.451,1.08,.042),trim)
		for j in 15:
			shop.piece(panel+Vector3(0,(j-7)*.067,.033),Vector3(.425,.054,.028),"79a4d2")
		shop.piece(panel+Vector3.BACK*.061,Vector3(.33,.61,.012),"e7b949" if sign_x>0 else "f2e7c9")
		for row in 4:
			shop.piece(panel+Vector3(0,-.214+.028*row,.071),Vector3(.23-.024*row,.009,.004),IRON)
		shop.letter("焙煎" if sign_x>0 else "本日",panel+Vector3(0,.11,.076),.111,"283a53")
		shop.letter("珈琲" if sign_x>0 else "甘味",panel+Vector3(0,-.086,.076),.093,"38475c")
		var edge := Vector3(shutter+sign_x*1.32,1.944,.40)
		shop.piece(edge-Vector3(sign_x*.66,-.102,0),Vector3(1.359,.096,.606),wood,Basis(Vector3.BACK,-sign_x*.151))
		var lamp := Vector3(shutter+sign_x*.77,2.96,.16)
		shop.span(lamp,lamp+Vector3(0,.11,.345),.025,.026,IRON)
		shop.tube(pipes,lamp+Vector3(0,.066,.336),.072,.091,IRON,.0,.47)
	shop.piece(Vector3(shutter,2.83,.186),Vector3(1.43,.499,.045),"faf3da")
	shop.letter("風待ち茶房",Vector3(shutter,2.842,.216),.245,"173d78")
	shop.tube(pipes,Vector3(shutter,2.095,.727),.169,.052,"3578a1",0,PI*.5)
	shop.letter("風",Vector3(shutter,2.095,.76),.201,"f6eac9")
	# 작은 옆문과 계량기.
	shop.piece(Vector3(-4.66,.726,.283),Vector3(.902,2.394,.037),DARK)
	for j in 11:
		shop.piece(Vector3(-5.013+j*.071,.714,.317),Vector3(.063,2.284,.029),wood)
	shop.piece(Vector3(-4.66,1.99,.233),Vector3(.88,.244,.051),"536260")
	shop.piece(Vector3(-4.66,2.196,.325),Vector3(1.245,.084,.51),IRON)
	HareStreetProps.attach(shop,[["meter_square",HareStreetProps.spot(Vector3(-5.47,1.0,.183),Vector3(1.25,1.45,1.)),PAINT]])
	for x: float in [-5.54,-5.41]:
		shop.tube(pipes,Vector3(x,.33,.232),.018,1.36,PIPE)
	# 원래 경사지 위의 돌기초를 흰 타일로 감싸고 셔터 아래까지 내린다.
	for i in 55:
		var x := -.083-i*.162
		for j in 8:
			var y := .704-.162*j
			if absf(x-shutter)<.699 or absf(x+4.66)<.436: continue
			if x> -1.785 or x< -4.18: continue
			shop.piece(Vector3(x,y,.293),Vector3(.16,.16,.026),"ede8d8" if (i+j)%5 else "dddacc")
	for run: Vector2 in [Vector2(-1.78,0),Vector2(-4.245,-4.16),Vector2(-8.96,-5.08)]:
		shop.piece(Vector3((run.x+run.y)*.5,.026,.293),Vector3(run.y-run.x,1.525,.033),cream)
	shop.piece(Vector3(shutter,.222,.274),Vector3(1.374,.073,.076),"a6966f")
	# 셔터 아래 집터는 차도보다 높다. 옛 기초를 덮는 짧은 진입판.
	shop.piece(Vector3(shutter,.012,.607),Vector3(1.45,.071,.744),"7d796d",Basis(Vector3.RIGHT,.417))
	shop.piece(Vector3(shutter,-.12,.344),Vector3(1.45,.556,.093),"968d7d")
	shop.finish_tubes(pipes)
	shop.finish_parts()
