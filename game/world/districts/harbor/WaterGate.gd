extends "res://world/buildings/Shop.gd"
## 선로 밑 물길 점검구. 원래 44단 계단의 방향과 폭을 따라 지상 부분을 둘러싼다.
const FENCE := "647c71"
const FOOT := "959286"
var mouth := Vector2.ZERO
var along := Vector2.ZERO
var width := 0.

func build(stair: Dictionary) -> void:
	mouth = Vector2(stair.s0[0],-float(stair.s0[1]))
	along = Vector2(stair.v[0],-float(stair.v[1])).normalized()
	position = Vector3(mouth.x,0,mouth.y)
	var dir := Vector3(along.x,0,along.y)
	basis = Basis(Vector3.UP.cross(dir),Vector3.UP,dir)
	width = absf((Vector2(stair.poly[0][0],-float(stair.poly[0][1]))-mouth).cross(along))
	var level: float = stair.z0
	for s: float in [-1.,1.]:
		var x := (width+.045)*s
		for j in range(6):
			var a := Vector3(x,level-.071*j,1.45*j)
			var b := a+Vector3(0,-.071,1.45)
			span(a-Vector3.UP*.14,b-Vector3.UP*.14,.177,.58,FOOT)
			piece(a+Vector3.UP*.63,Vector3(.062,1.17,.062),FENCE)
			for h: float in [.395,.737,1.151]:
				span(a+Vector3.UP*h,b+Vector3.UP*h,.04,.045,FENCE)
			if j==5:
				piece(b+Vector3.UP*.63,Vector3(.062,1.17,.062),FENCE)
		span(Vector3(.45*s,level+.8,.17),Vector3(.45*s,level-4.61,8.7),.049,.049,FENCE)
		for j in 6:
			var at := Vector3(.45*s,level+.8-.8875*j,.17+1.4*j)
			span(at,at+Vector3(.116*s,-.09,0),.028,.028,FENCE)
	for h: float in [.16,.59,1.17]:
		piece(Vector3(0,level+h,0),Vector3(2*width,.057,.063),FENCE)
	for i in range(-4,5):
		piece(Vector3(.111*i,level+.66,0),Vector3(.027,1.02,.027),FENCE)
	for h: float in [.21,1.09]:
		piece(Vector3(width-.032,level+h,-.037),Vector3(.133,.072,.068),INK)
	piece(Vector3(-width+.036,level+.74,-.063),Vector3(.153,.037,.05),INK)
	piece(Vector3(0,level+.861,-.046),Vector3(.764,.323,.028),PAPER)
	load_type()
	letter("立入禁止",Vector3(0,level+.861,-.064),.128,"9d3724",PI)
	# 절개지 쪽은 낮아지는 사면을 따라 계단 위를 덮고 기초를 땅속에 묻는다.
	piece(Vector3(0,9.49,8.53),Vector3(1.48,.54,.56),FOOT)
	piece(Vector3(0,8.48,10.48),Vector3(1.54,.36,4.71),FOOT,Basis(Vector3.RIGHT,.52))
	for side: float in [-1.,1.]:
		piece(Vector3(.615*side,7.21,10.12),Vector3(.198,2.59,4.50),FOOT,Basis(Vector3.RIGHT,.52))
		piece(Vector3(.615*side,5.26,11.81),Vector3(.219,3.98,1.12),FOOT)
	piece(Vector3(0,5.36,12.47),Vector3(1.6,3.98,.46),FOOT)
	finish_parts()

func blocked(at: Vector2) -> bool:
	var d := at-mouth
	var t := d.dot(along)
	return t>-.28 and t<9. and absf(d.cross(along))<width+.38
