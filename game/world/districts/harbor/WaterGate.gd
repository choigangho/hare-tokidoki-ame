extends "res://world/buildings/Shop.gd"
## 선로 밑으로 들어가는 물길의 콘크리트 덮개. 위쪽은 광장과 주차장(Plaza.gd)으로 덮였다.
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
	# 선로 쪽 끝은 육교 받침(RailAbut.gd) 안쪽에서 멈춘다.
	piece(Vector3(0,9.49,8.53),Vector3(1.48,.54,.56),FOOT)
	piece(Vector3(0,9.30,7.0),Vector3(1.9,.34,3.3),FOOT)
	piece(Vector3(0,8.90,9.74),Vector3(1.54,.36,3.0),FOOT,Basis(Vector3.RIGHT,.52))
	for side: float in [-1.,1.]:
		piece(Vector3(.615*side,7.63,9.38),Vector3(.198,2.59,2.8),FOOT,Basis(Vector3.RIGHT,.52))
	finish_parts()
