extends "res://world/buildings/Structure.gd"
## LN094 윗집. 계단을 오르는 방향이 -Z, 높이는 해발 기준.
const ROCK := "797873"
const EDGE := "89877c"
const ZINC := "465353"
const WOOD := "594234"
var masonry: Material

func part_material(tint: String) -> Material:
	return masonry if tint == ROCK else super.part_material(tint)

func build(stone: Material) -> Array:
	masonry = stone
	var right := Vector3(18.60,0,-4.66).normalized()
	basis = Basis(right,Vector3.UP,right.cross(Vector3.UP))
	position = Vector3(210.38,0,-85.50)
	terrace(13.24,13.93,11.96)
	terrace(13.93,14.68,12.57)
	terrace(14.68,19.035,13.193)
	# 아래 두 단은 흙을 채운 화단. 계단 쪽과 아래쪽만 갓돌이 보인다.
	for bed: Vector3 in [Vector3(-1.46,11.96,-13.625),Vector3(-1.46,12.57,-14.35)]:
		piece(bed,Vector3(.864,.045,.546),"514334")
	finish_parts()
	var vines := preload("res://world/districts/shopping/DyeBend.gd").new()
	add_child(vines)
	vines.position = Vector3(-.74,13.193,-16.9)
	vines.rotation.y = PI*.5
	vines.leaves.rng.seed = 23832
	vines.trough(-1.13,-.32,1.04,HareBorder.new().build(false,false))
	vines.trough(.15,-.29,1.31,HareBorder.new().build(true,false))
	vines.spill(-1.24,.0,0.,8,1.41)
	vines.spill(-.61,.0,0.,4,.39)
	vines.spill(.34,.0,0.,9,.77)
	vines.finish_bank()
	entrance()
	var plants: Array = []
	for row: Array in [
			["shrub",-1.56,12.46,-14.34,.56,.55],["sedge",-1.17,12.55,-14.25,.68,.75],
			["ajisai",-1.41,11.88,-13.58,.61,1.8],["sedge",-1.79,11.94,-13.45,.7,2.5],
			["shrub",-1.82,11.05,-13.06,.68,-.3],["sedge",-1.24,11.03,-12.96,.87,1.2],
			["sedge",-1.56,10.95,-12.68,.78,.3],["sedge",-1.24,10.7,-12.46,.51,2.1]]:
		var at := to_global(Vector3(row[1],row[2],row[3]))
		plants.append([row[0],at.x,at.y,at.z,row[4],row[5]])
	return plants

func terrace(a: float,b: float,h: float) -> void:
	piece(Vector3(-1.34,(h+9.9)*.5,-(a+b)*.5),Vector3(1.14,h-10.08,b-a),ROCK)
	var n := ceili((b-a)/.92)
	var length_m := (b-a)/n
	for i in n:
		piece(Vector3(-1.32,h-.054,-a-length_m*(i+.5)),Vector3(1.16,.108,length_m-.006),EDGE)

func entrance() -> void:
	# 문 앞 발판과 같은 법선. 계단 중심선에서 약 2도 돌아선다.
	var porch := HareStructure.new()
	add_child(porch)
	var front := Vector3(.977834,0,-.209382).normalized()
	porch.global_transform = Transform3D(Basis(Vector3.UP.cross(front),Vector3.UP,front),Vector3(203.99535,13.15,-104.79328))
	porch.piece(Vector3(0,-.094,.057),Vector3(1.69,.198,.184),EDGE)
	porch.piece(Vector3(0,2.348,.41),Vector3(2.22,.058,.92),ZINC,Basis(Vector3.RIGHT,.13))
	porch.piece(Vector3(0,2.275,.861),Vector3(2.24,.084,.046),ZINC)
	porch.piece(Vector3(0,2.253,.656),Vector3(2.18,.083,.072),WOOD)
	for x: float in [-.944,.944]:
		porch.piece(Vector3(x,2.089,.049),Vector3(.073,.59,.093),WOOD)
		porch.span(Vector3(x,1.838,.073),Vector3(x,2.249,.64),.057,.068,WOOD)
	for i in 9:
		porch.span(Vector3((i-4)*.26,2.353,.025),Vector3((i-4)*.26,2.248,.838),.046,.052,WOOD)
	porch.finish_parts()
