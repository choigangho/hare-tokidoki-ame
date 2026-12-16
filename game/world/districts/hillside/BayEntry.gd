extends "res://world/buildings/Shop.gd"
## 해협 계단 B2404. 위층 현관에서 계단 옆 쪽문까지 이어지는 사유지.
const POST := "554234"
const BOARD := "956848"
const SLATE := "425451"
const ZINC := "747974"
const DOOR := Vector3(133.34,6.8,-62.38)
const FIRST := 6
const LAST := 9
var hinge: Vector3
var latch: Vector3
var pipes := {}

func part_material(tint: String) -> Material:
	if tint in [POST,BOARD]:
		return joinery(tint)
	return super.part_material(tint)

func connect_steps(hill: Node3D,points: Array,wood: Texture2D) -> bool:
	# 종전 생성 자료에 남아 있는 점포에는 문과 다리를 겹쳐 놓지 않는다.
	var file := "res://generated/stoops.json"
	if not FileAccess.file_exists(file):
		return false
	var doors: Array = JSON.parse_string(FileAccess.get_file_as_string(file))
	var found := false
	for entry: Dictionary in doors:
		var at: Array = entry.at
		if Vector3(at[0],at[1],at[2]).distance_to(DOOR)<.06:
			found = true
			break
	if not found:
		return false
	name = "BayEntry"
	timber = wood
	position = DOOR-Vector3.UP*.04
	var axis := Vector3(-9.82,0,4.89).normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	var a: Array = points[FIRST]
	var b: Array = points[LAST]
	hinge = Vector3(a[0],a[2],-a[1])
	latch = Vector3(b[0],b[2],-b[1])
	hill.fence(points.slice(0,FIRST+1),false,false,false,false,true)
	hill.fence(points.slice(LAST),false,false,false,false,true)
	hill.rails.append(PackedVector3Array([hinge,latch]))
	hill.limits.append(Rect2(Vector2(hinge.x,hinge.z),Vector2.ZERO).expand(Vector2(latch.x,latch.z)).grow(.35))
	landing(to_local(hinge),to_local(latch))
	eaves()
	finish_parts()
	finish_tubes(pipes,16)
	for child in get_children():
		if child is GeometryInstance3D:
			child.visibility_range_end = 54.
	return true

func landing(a: Vector3,b: Vector3) -> void:
	# 계단의 양쪽 기둥은 서로 높이가 다르다. 수평 문짝은 발판 안에 붙인다.
	var left := a.x
	var right := .862
	var mid := (left+right)*.5
	var width := right-left
	var depth := (a.z+b.z)*.5-.044
	piece(Vector3(mid,-.158,depth*.5),Vector3(width+.11,.271,depth+.07),"908779")
	for j in 8:
		piece(Vector3(mid,-.017,(j+.5)*depth/8.),Vector3(width+.081,.034,depth/8.-.006),"b4a592")
	for x: float in [left+.089,right-.089]:
		piece(Vector3(x,-1.325,depth-.187),Vector3(.149,2.49,.149),SLATE)
		span(Vector3(x,-.923,depth-.19),Vector3(x,-.28,.704),.078,.071,ZINC)
		for z: float in [.079,depth-.093]:
			piece(Vector3(x,.474,z),Vector3(.064,.994,.064),POST)
		for y: float in [.088,.928]:
			piece(Vector3(x,y,depth*.5),Vector3(.061,.072,depth),POST)
		for i in 14:
			piece(Vector3(x,.507,depth*(i+.5)/14.),Vector3(.046,.824,.067),BOARD)
	for x: float in [left,b.x]:
		piece(Vector3(x,.381,depth),Vector3(.074,1.424,.085),POST)
		piece(Vector3(x,1.099,depth),Vector3(.097,.042,.109),SLATE)
	piece(Vector3((left+b.x)*.5,-.277,depth-.05),Vector3(b.x-left,.417,.18),"82796a")
	# 쪽문 오른쪽은 계단 난간이 더 높아 그대로 경계가 된다.
	for y: float in [.136,1.009]:
		piece(Vector3((left+b.x)*.5,y,depth),Vector3(b.x-left,.064,.061),POST)
	for i in 8:
		piece(Vector3(lerpf(left,b.x,(i+.5)/8.),.572,depth),Vector3(.066,.875,.039),BOARD)
	piece(Vector3(b.x-.148,.748,depth+.042),Vector3(.044,.163,.052),"be9859")
	for h: float in [.223,.906]:
		piece(Vector3(left+.108,h,depth+.031),Vector3(.218,.046,.023),SLATE)
	var pot := preload("res://world/buildings/Border.gd").new().build(true)
	for i in 3:
		var plant := MeshInstance3D.new()
		plant.mesh = pot
		plant.position = Vector3(-.939,.002,.306+i*.46)
		plant.rotation.y = 2.4*i
		plant.scale = Vector3.ONE*[.89,1.08,.76][i]
		add_child(plant)

	# 마주 보는 계단 난간과 이중으로 겹치지 않게 화분을 안쪽에 두고 발판에 고정한다.
	piece(Vector3(-.327,.136,depth-.223),Vector3(1.91,.272,.352),"9b593e")
	piece(Vector3(-.327,.253,depth-.223),Vector3(1.96,.064,.386),"c77c56")
	piece(Vector3(-.327,.289,depth-.223),Vector3(1.841,.018,.327),"45332b")
	var vines := HareGlory.new()
	add_child(vines)
	vines.leaves.rng.seed = 2404
	for i in 8:
		var x := -1.145+.235*i
		var h := 1.39+.224*cos(i*.77)
		var root := Vector3(x,.294,depth-.204)
		vines.climb(root,h,.087,i)
		span(root,root+Vector3(0,1.73,-.15),.011,.011,BOARD)
	for h: float in [.784,1.248,1.991]:
		piece(Vector3(-.319,h,depth-.204-(h-.294)*.087),Vector3(1.94,.024,.024),BOARD)
	vines.finish_vines()
	vines.finish_parts()

func eaves() -> void:
	# 차양 양옆의 받침은 우편함과 젖빛 창을 피한다.
	for x: float in [-.891,1.022]:
		piece(Vector3(x,1.991,.062),Vector3(.063,.492,.105),POST)
		span(Vector3(x,1.804,.079),Vector3(x,2.119,.618),.053,.052,BOARD)
		piece(Vector3(x,2.114,.429),Vector3(.067,.077,.84),POST)
	piece(Vector3(.066,2.241,.44),Vector3(2.17,.078,.936),SLATE,Basis(Vector3.RIGHT,.138))
	piece(Vector3(.066,2.146,.895),Vector3(2.19,.097,.049),ZINC)
	for j in 8:
		piece(Vector3(.066+(j-3.5)*.294,2.283,.443),Vector3(.017,.022,.923),ZINC,Basis(Vector3.RIGHT,.138))
	# 위층 작은 창의 방범살과 물받이.
	for h: float in [2.383,3.064]:
		piece(Vector3(-1.299,h,.143),Vector3(1.056,.032,.036),SLATE)
		for x: float in [-1.776,-.822]:
			piece(Vector3(x,h,.081),Vector3(.042,.04,.162),ZINC)
	for i in 9:
		piece(Vector3(-1.755+.114*i,2.72,.164),Vector3(.018,.732,.021),ZINC)
	# 모서리 선홈통을 처마 끝 수평 홈통에 잇는다.
	tube(pipes,Vector3(-2.784,.264,.095),.041,6.43,SLATE)
	span(Vector3(-2.784,3.461,.095),Vector3(-2.784,3.573,.573),.084,.083,SLATE)
	for h: float in [-.56,.887,2.493]:
		tube(pipes,Vector3(-2.784,h,.095),.048,.038,ZINC)
		piece(Vector3(-2.784,h,.044),Vector3(.052,.04,.088),ZINC)
