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
