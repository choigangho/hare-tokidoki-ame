extends "res://world/buildings/Structure.gd"
## N098·N067. B2000 서쪽 끝의 옥외 피난계단. 운동장과 골목에서 보이는 세 층의 꺾임을 맞춘다.
const CONCRETE := "c1b799"
const SHADE := "a29983"
const PAINT := "57afaa"
const CAP := "8fd1c7"
const START := Vector3(187.25,23.6,-203.36)
const ALONG := Vector3(3.66,0,8.19)
const FRONT := 3.02

func build(hill: HareHill) -> void:
	yard_entry(hill)
	position = START
	var axis := ALONG.normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	# 창이 연속되던 서쪽 면에 돌출된 계단실과 방화문을 놓는다.
	piece(Vector3(4.48,7.11,.216),Vector3(8.95,14.58,.31),"d3cbb6")
	piece(Vector3(4.48,14.36,.38),Vector3(9.06,.12,.18),CONCRETE)
	for i in 4:
		var h := i*3.6+.14
		for x: float in [2.21,1.31]:
			piece(Vector3(x,h+1.04,.404),Vector3(.89,2.08,.06),"ada48d")
			piece(Vector3(x,h+1.04,.441),Vector3(.82,1.99,.03),"d1c8ae")
			piece(Vector3(x+(.33 if x<1.76 else -.33),h+.98,.47),Vector3(.028,.31,.038),SHADE)
		piece(Vector3(1.66,h-.115,1.66),Vector3(2.94,.23,2.82),CONCRETE)
		piece(Vector3(2.89,h-.33,1.66),Vector3(.32,.24,2.81),SHADE)
		guard(Vector3(3.13,h,FRONT),Vector3(.26,h,FRONT))
		guard(Vector3(.26,h,FRONT),Vector3(.26,h,.34))
		if i==3:
			piece(Vector3(1.66,h+2.31,1.13),Vector3(3.04,.14,1.71),CONCRETE)
			continue
		piece(Vector3(7.59,h+1.685,1.66),Vector3(2.26,.23,2.82),CONCRETE)
		piece(Vector3(6.70,h+1.49,1.66),Vector3(.3,.23,2.81),SHADE)
		guard(Vector3(8.66,h+1.8,.34),Vector3(8.66,h+1.8,FRONT))
		guard(Vector3(8.66,h+1.8,FRONT),Vector3(6.46,h+1.8,FRONT))
		flight(3.13,6.46,h,1.02)
		flight(6.46,3.13,h+1.8,2.39)
	# 아래쪽 철책과 옆면은 운동장 쪽 진입을 막는다.
	for x: float in [6.70,2.89,.41]:
		piece(Vector3(x,5.22,2.72),Vector3(.25,11.02,.26),CONCRETE)
	for edge in [[Vector3(8.66,0,.33),Vector3(8.66,0,FRONT)],[Vector3(8.66,0,FRONT),Vector3(3.13,0,FRONT)],
			[Vector3(3.13,0,.33),Vector3(3.13,0,FRONT)]]:
		var a: Vector3 = edge[0]
		var b: Vector3 = edge[1]
		for i in 2:
			guard(a+Vector3.UP*.86*i,b+Vector3.UP*.86*i)
	hill.wall_boundary(PackedVector3Array([to_global(Vector3(8.66,0,.33)),to_global(Vector3(8.66,0,FRONT)),
		to_global(Vector3(.26,0,FRONT)),to_global(Vector3(.26,0,.33))]))
	finish_parts()

# N098 315도. 돌출부의 창 한 칸을 운동장 쪽 출입문으로 바꾼다.
# 바닥은 기존 현관 앞 단을 쓰고 캐노피는 벽에서 내밀어 통로를 비운다.
const ENTRY := Vector3(225.82,23.30,-181.78)
const ACROSS := Vector3(1.28,0,4.4)
class Entrance extends HareStructure:
	func part_material(tint: String) -> Material:
		if tint=="frost":
			var glass := ShaderMaterial.new()
			glass.shader = preload("res://shaders/BathGlass.gdshader")
			return glass
		return super.part_material(tint)

func yard_entry(hill: HareHill) -> void:
	var porch := Entrance.new()
	hill.add_child(porch)
	var along := ACROSS.normalized()
	porch.transform = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),ENTRY)
	var threshold := PackedVector3Array()
	for side: float in [-1.,1.]:
		threshold.append(porch.to_global(Vector3(1.934*side,0,.437)))
	hill.wall_boundary(threshold)
	if DisplayServer.get_name()=="headless":
		return
	porch.piece(Vector3(0,1.705,.163),Vector3(3.88,3.41,.438),"b8ac95")
	porch.piece(Vector3(0,1.39,.384),Vector3(3.28,2.76,.025),"293536")
	for i in 4:
		var x := (i-1.5)*.795
		var face := .427 if i in [1,2] else .401
		porch.piece(Vector3(x,1.21,face),Vector3(.79,2.4,.046),"frost")
		porch.piece(Vector3(x,.245,face+.029),Vector3(.758,.46,.018),"8c8070")
		porch.piece(Vector3(x,1.693,face+.027),Vector3(.023,1.31,.029),"786959")
		for h: float in [.055,.48,1.03,1.72,2.36]:
			porch.piece(Vector3(x,h,face+.035),Vector3(.796,.047,.04),"6b5949")
		for side: float in [-1.,1.]:
			porch.piece(Vector3(x+.373*side,1.204,face+.033),Vector3(.042,2.389,.046),"6b5949")
		if i in [1,2]:
			var handle := x-.31*signf(x)
			porch.piece(Vector3(handle,1.13,.542),Vector3(.027,.39,.029),"b3b9af")
			for h: float in [.95,1.31]:
				porch.piece(Vector3(handle,h,.5),Vector3(.03,.028,.091),"828881")
		porch.piece(Vector3(x,2.562,.414),Vector3(.742,.298,.027),"frost")
	for side: float in [-1.,1.]:
		var x := side*1.79
		porch.piece(Vector3(x,1.391,.429),Vector3(.294,2.78,.17),"cabda4")
		porch.piece(Vector3(x,.174,.444),Vector3(.316,.346,.19),"81786a")
		porch.span(Vector3(x,2.28,.455),Vector3(x,2.797,1.53),.083,.098,"704039")
	porch.piece(Vector3(0,2.858,1.028),Vector3(4.27,.132,1.84),"8c7770")
	porch.piece(Vector3(0,2.937,1.03),Vector3(4.34,.062,1.89),"605958")
	porch.piece(Vector3(0,2.846,1.971),Vector3(4.38,.21,.087),"873e32")
	for side: float in [-1.,1.]:
		porch.piece(Vector3(2.142*side,2.846,1.051),Vector3(.09,.205,1.82),"783f34")
		porch.piece(Vector3(.94*side,2.783,1.12),Vector3(.84,.054,.139),"e4ddbf")
	for i in 10:
		porch.piece(Vector3((i-4.5)*.414,2.98,1.026),Vector3(.022,.026,1.87),"71615b")
	porch.finish_parts()

func flight(start: float,end: float,h: float,z: float) -> void:
	var a := Vector3(start,h,z)
	var b := Vector3(end,h+1.8,z)
	span(a-Vector3.UP*.105,b-Vector3.UP*.105,1.35,.19,CONCRETE)
	for k in 11:
		var top := a.lerp(b,(k+.5)/11.)
		piece(top,Vector3(.31,.164,1.35),"d1c6a9")
	for side: float in [-.63,.63]:
		guard(a+Vector3.BACK*side,b+Vector3.BACK*side)

func guard(a: Vector3,b: Vector3) -> void:
	var n := ceili(a.distance_to(b)/.135)
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		piece(p+Vector3.UP*.475,Vector3(.029,.95,.029),PAINT)
	# 발판 위 청록색 가림판은 상단 손잡이와 간격을 둔다.
	if minf(a.y,b.y)>1. and minf(a.z,b.z)>2.9:
		span(a+Vector3.UP*.4,b+Vector3.UP*.4,.018,.49,PAINT)
	for h: float in [.12,.91]:
		span(a+Vector3.UP*h,b+Vector3.UP*h,.046,.057,CAP)
