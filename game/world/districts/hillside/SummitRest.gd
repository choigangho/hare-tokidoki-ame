extends "res://world/buildings/Shop.gd"
## LN108 끝. 기둥은 기존 난간 바깥으로 보내고 벤치만 뒤쪽으로 반 칸 물린다.
const CENTER := Vector3(274.90,47.40,-294.36)
const REST := CENTER+Vector3(.02,1.26,.089)
const VIEW := REST+Vector3(5.61,-1.69,17.)
const IRON := "495f5b"
const TIMBER := ["795337","936947","aa805a","8c6345"]
const CAP := "a9a396"
const WALL := "726a5f"
const EARTH := "584738"
var stone: Material
var plants := preload("res://world/nature/Glory.gd").new()

static func by_seat(eye: Vector3) -> bool:
	var offset := eye-CENTER
	return absf(offset.x)<.65 and absf(offset.y-1.56)<.09 and offset.z>.42 and offset.z<1.42

static func blocked(flat: Vector2) -> bool:
	return absf(flat.x-CENTER.x)<1. and absf(flat.y-CENTER.z)<.47

func part_material(tint: String) -> Material:
	if tint==WALL:
		return stone
	if tint in TIMBER:
		return joinery(tint)
	return super.part_material(tint)

func bench() -> void:
	piece(Vector3(0,-.809,-.048),Vector3(2.13,1.46,1.179),WALL)
	piece(Vector3(0,-.044,-.05),Vector3(2.16,.088,1.18),CAP)
	for side: float in [-1.,1.]:
		var x := side*.562
		piece(Vector3(x,.056,0),Vector3(.25,.112,.492),CAP)
		for z: float in [-.161,.161]:
			piece(Vector3(x,.239,z),Vector3(.047,.308,.049),IRON)
			piece(Vector3(x,.115,z),Vector3(.107,.031,.106),IRON)
		piece(Vector3(x,.385,0),Vector3(.068,.044,.455),IRON)
		span(Vector3(x,.32,-.204),Vector3(x,.797,-.304),.045,.054,IRON)
		for j in 5:
			piece(Vector3(x,.455,.091*(j-2)),Vector3(.014,.006,.014),IRON)
	for j in 5:
		piece(Vector3(0,.43,.091*(j-2)),Vector3(1.48,.046,.083),TIMBER[(j+1)%4])
	for j in 2:
		piece(Vector3(0,.601+j*.142,-.23-j*.031),Vector3(1.48,.124,.043),TIMBER[2-j],Basis(Vector3.RIGHT,-.21))
	piece(Vector3(0,.216,-.161),Vector3(1.13,.038,.045),IRON)

func shade() -> void:
	add_child(plants)
	plants.leaves.rng.seed = 10841
	for sign_x: float in [-1.,1.]:
		var x := 1.064*sign_x
		for z: float in [-.445,1.21]:
			piece(Vector3(x,-.42,z),Vector3(.249,1.24,.251),WALL)
			piece(Vector3(x,.151,z),Vector3(.257,.124,.261),CAP)
			piece(Vector3(x,1.27,z),Vector3(.098,2.18,.098),TIMBER[0])
			piece(Vector3(x,.286,z),Vector3(.119,.18,.12),IRON)
			span(Vector3(x,1.891,z),Vector3(x,2.265,z+(.356 if z<0 else -.356)),.055,.055,TIMBER[1])
			span(Vector3(x,1.93,z),Vector3(x*.66,2.33,z),.061,.052,TIMBER[1])
		piece(Vector3(x,2.27,.38),Vector3(.105,.144,2.137),TIMBER[1])
		piece(Vector3(x*1.115,.02,.355),Vector3(.32,.573,1.54),"956049")
		piece(Vector3(x*1.115,.307,.355),Vector3(.347,.061,1.584),"bb7959")
		piece(Vector3(x*1.115,.344,.355),Vector3(.305,.022,1.517),EARTH)
		for j in 7:
			var at := Vector3(x*1.092,.357,-.274+j*.21)
			piece(at+Vector3.UP*1.007,Vector3(.009,2.014,.009),"b5a47b")
			plants.climb(at,2.053,.01,j+(5 if sign_x>0 else 0))
	for j in 10:
		var z := -.524+.202*j
		piece(Vector3(0,2.362,z),Vector3(2.554,.074,.062),TIMBER[1 if j%3 else 0])
		for sign_x: float in [-1.,1.]:
			var prev := Vector3(sign_x*1.17,2.413,z)
			for i in 10:
				var at := Vector3(sign_x*(1.13-.119*i),2.432+.034*sin(i+j),z+.06*sin(i*.9+j))
				plants.span(prev,at,.012,.011,IRON)
				prev = at
				for k in 2:
					var leaf := at+Vector3(0,0,.079 if k else -.079)
					plants.span(at,leaf,.008,.008,IRON)
					var tint := Color("416d39").lerp(Color("a8be4f"),plants.leaves.rng.randf())
					plants.heart(leaf,.16,tint,sign_x,plants.leaves.rng.randf_range(-1.4,1.4))
				if j==9 and (i+j+int(sign_x))%3==0:
					plants.bloom(at,Vector3(.2*sign_x,-.41,1).normalized(),i)
	plants.finish_vines()
	plants.finish_parts()

func build(wood: Texture2D,rock: Material) -> void:
	position = CENTER
	timber = wood
	stone = rock
	bench()
	shade()
	finish_parts()
