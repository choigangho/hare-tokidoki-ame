extends "res://world/buildings/Shop.gd"
## LN011 계단 옆 꽃마당. 처마 사이로 해협이 보이는 짧은 나무 평상.
const CENTER := Vector3(70.84,41.30,-113.41)
const SIDE := Vector3(.965926,0,.258819)
const FACE := Vector3(-.258819,0,.965926)
const REST := CENTER+FACE*.091+Vector3.UP*1.265
const VIEW := REST+Vector3(-7.45,-3.07,21.)
const BLUE := "547678"
const PLANKS := ["ac8866","a17d5d","967357","b28a65","a97c56"]

static func by_seat(eye: Vector3) -> bool:
	var d := eye-CENTER
	return absf(d.y-1.56)<.25 and absf(d.dot(SIDE))<.926 and d.dot(FACE)>.26 and d.dot(FACE)<1.25

static func blocked(at: Vector2) -> bool:
	var d := Vector3(at.x,0,at.y)-CENTER
	return absf(d.dot(SIDE))<.985 and absf(d.dot(FACE))<.521

func part_material(tint: String) -> Material:
	if timber and tint in PLANKS:
		return joinery(tint)
	return super.part_material(tint)

func build(wood: Texture2D) -> void:
	timber = wood
	transform = Transform3D(Basis(SIDE,Vector3.UP,FACE),CENTER)
	for j in 5:
		var z := (j-2)*.125
		piece(Vector3(0,.432,z),Vector3(1.533,.048,.113),PLANKS[j])
		for s: float in [-1.,1.]:
			piece(Vector3(s*.565,.457,z),Vector3(.018,.004,.018),"675744")
	for s: float in [-1.,1.]:
		var x := .565*s
		piece(Vector3(x,.035,0),Vector3(.19,.092,.636),"918a7c")
		for d: float in [-1.,1.]:
			piece(Vector3(x,.094,d*.233),Vector3(.122,.032,.115),BLUE)
			span(Vector3(x,.103,d*.233),Vector3(x,.371,d*.187),.055,.056,BLUE)
		piece(Vector3(x,.382,0),Vector3(.071,.057,.604),BLUE)
		span(Vector3(x,.381,-.227),Vector3(x,.675,-.302),.044,.047,BLUE)
		piece(Vector3(x,.656,-.304),Vector3(.053,.038,.055),BLUE)
	piece(Vector3(0,.25,.009),Vector3(1.153,.053,.051),BLUE)
	for x: float in [-.565,.565]:
		piece(Vector3(x,.25,0),Vector3(.05,.045,.424),BLUE)
	piece(Vector3(0,.626,-.257),Vector3(1.537,.117,.034),PLANKS[1],Basis(Vector3.RIGHT,-.22))
	finish_parts()
