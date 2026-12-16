class_name HareGlory extends "res://world/buildings/Structure.gd"
## 돌담길 위층 창 아래. 화분을 받친 벽에서 골목 쪽이 +Z.
const GREEN := "4f665c"
const WOOD := "947354"
const SOIL := "46362d"
const FRAME := "434947"
const Foliage := preload("res://world/buildings/Border.gd")
var leaves := Foliage.new()
var flex := PackedVector2Array()

func build(house: Dictionary) -> void:
	var a: Array = house.poly[0]
	var b: Array = house.poly[9]
	position = Vector3(a[0],0,-float(a[1]))
	var axis := (Vector3(b[0],0,-float(b[1]))-position).normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	leaves.rng.seed = 2272
	for i in range(3):
		var x := 2.92+i*1.08
		shelf(x,44.06,1.06)
		piece(Vector3(x,44.21,.285),Vector3(.98,.253,.34),"ac6848")
		piece(Vector3(x,44.33,.285),Vector3(1.025,.06,.38),"d59364")
		piece(Vector3(x,44.36,.285),Vector3(.944,.015,.304),SOIL)
	for x: float in [2.46,4.08,5.53]:
		span(Vector3(x,44.29,.40),Vector3(x,46.91,.205),.029,.029,WOOD)
		span(Vector3(x,46.86,.02),Vector3(x,46.86,.215),.036,.035,FRAME)
	for j in range(7):
		var h := 44.51+.39*j
		piece(Vector3(4.,h,.38-.029*j),Vector3(3.17,.017,.018),WOOD)
	for i in range(15):
		var x := 2.56+i*.206
		span(Vector3(x,44.35,.393),Vector3(x,46.85,.207),.007,.007,"c5b897")
		vine(x,i)
	finish_vines()
	# 작은 욕실 창의 방범살과 물끊기
	for h: float in [45.79,46.42]:
		piece(Vector3(7.065,h,.119),Vector3(.97,.033,.051),FRAME)
	for i in range(8):
		piece(Vector3(6.66+i*.116,46.10,.126),Vector3(.015,.628,.017),GREEN)
	for x: float in [6.63,7.5]:
		for h: float in [45.79,46.42]:
			piece(Vector3(x,h,.061),Vector3(.043,.046,.125),FRAME)
	shelf(12.72,45.065,1.94)
	for h: float in [45.17,45.34]:
		piece(Vector3(12.72,h,.465),Vector3(1.92,.022,.023),GREEN)
	for x: float in [11.78,13.66]:
		piece(Vector3(x,45.24,.464),Vector3(.03,.35,.03),GREEN)
		piece(Vector3(x,45.34,.24),Vector3(.03,.03,.47),GREEN)
	var pots := Foliage.new().build(true)
	for i in range(4):
		var pot := MeshInstance3D.new()
		pot.mesh = pots
		pot.position = Vector3(12.09+i*.42,45.104,.261)
		pot.rotation.y = i*2.1
		pot.scale = Vector3.ONE*[.72,.89,.58,.67][i]
		pot.visibility_range_end = 42.
		add_child(pot)
	finish_parts()
	for child in get_children():
		if child is MultiMeshInstance3D:
			child.visibility_range_end = 55.

func shelf(x: float, h: float, w: float) -> void:
	piece(Vector3(x,h,.253),Vector3(w,.056,.465),WOOD)
	for sign_x: float in [-1,1]:
		var px := x+sign_x*w*.365
		piece(Vector3(px,h-.16,.058),Vector3(.05,.39,.115),FRAME)
		span(Vector3(px,h-.31,.07),Vector3(px,h-.04,.417),.034,.039,GREEN)
		piece(Vector3(px,h-.047,.234),Vector3(.045,.038,.46),GREEN)

func vine(x: float, index: int) -> void:
	var rng := leaves.rng
	var height := rng.randf_range(1.66,2.48)
	if index in [5,6,7,8]:
		height *= .47
	climb(Vector3(x,44.36,.39),height,.074,index)

	# 첫 마디에서 옆으로 뻗은 덩굴 일부가 화분 턱을 넘어 흘러내린다.
	if index in [1,2,5,9,11,13]:
		var node := Vector3(x,44.36,.35)
		for j in range(9 if index==9 or index==2 else 6):
			var side := -1. if j%2 else 1.
			var next := Vector3(x+.055*sin(j*.85+index),44.46-.067*j,.49+.029*sin(j*1.17)+.044)
			span(node,next,.008,.008,GREEN)
			node = next
			heart(node,rng.randf_range(.082,.13),Color("729649"),side,side*.38)
			if (index==1 and j==4) or (index==9 and j==6) or (index==11 and j==2):
				bloom(node,Vector3(.21,-.23,1).normalized(),index)

func finish_vines() -> void:
	var green := MeshInstance3D.new()
	green.mesh = leaves.mesh_from_faces(0.,0.,1.,flex)
	flex.clear()
	green.visibility_range_end = 48.
	add_child(green)
	leaves = null

func climb(base: Vector3,height: float,slope: float,index: int) -> void:
	var rng := leaves.rng
	var prev := base-Vector3.BACK*.04
	var count := int(height/.073)
	for i in range(count):
		var t := float(i+1)/count
		var a := 1.79*i+index*2.4
		var root := base+Vector3(.031*sin(a)+.019*sin(5*t),t*height,-slope*t*height+.035*cos(a))
		span(prev,root,.009,.009,GREEN)
		prev = root
		var side := 1. if (i+index)%2 else -1.
		var tip := root+Vector3(side*rng.randf_range(.038,.103),rng.randf_range(-.055,.084),rng.randf_range(.036,.11))
		span(root,tip,.005,.005,GREEN)
		var scale_leaf := rng.randf_range(.084,.145)*(1.-.25*t)
		var color := Color("345e35").lerp(Color("a5b746"),rng.randf()*.65+.31*t)
		heart(tip,scale_leaf,color,side,rng.randf_range(-.74,.74))
		if i>1 and rng.randf()<.084:
			bloom(tip,Vector3(.48*side,rng.randf_range(-.62,.21),1).normalized(),index)

func heart(tip: Vector3, size_leaf: float, tint: Color, side: float, turn: float) -> void:
	var down := Vector3(.43*side,-1,.42).normalized().rotated(Vector3.BACK,turn)
	var across := down.cross(Vector3.BACK).normalized().rotated(down,turn*.77)
	var end := tip+down*size_leaf
	var mid := tip+down*size_leaf*.41
	for s: float in [-1.,1.]:
		var lobe := tip+size_leaf*(s*across*.29-down*.19)
		var shoulder := tip+size_leaf*(s*across*.51-down*.05+Vector3.BACK*.08)
		var rim := tip+size_leaf*(s*across*.57+down*.22+Vector3.BACK*.14)
		var edge := tip+size_leaf*(s*across*.42+down*.51+Vector3.BACK*.08)
		leaves.face(tip,lobe,shoulder,tint.darkened(.44),tint)
		leaves.face(tip,shoulder,rim,tint.darkened(.36),tint)
		leaves.face(tip,rim,mid,tint.darkened(.42),tint.darkened(.16))
		leaves.face(mid,rim,edge,tint.darkened(.24),tint)
		leaves.face(mid,edge,end,tint.darkened(.18),tint)

	pin(tip,size_leaf,.017)

# 각 잎과 꽃이 줄기에 붙은 지점은 고정하고 가장자리만 바람에 휜다.
func pin(anchor: Vector3, length_m: float, amount: float) -> void:
	for i in range(flex.size(),leaves.vertices.size()):
		var dist := anchor.distance_to(leaves.vertices[i])
		flex.append(Vector2(amount*smoothstep(0.,length_m,dist),0))

func bloom(at: Vector3, axis: Vector3, index: int) -> void:
	var tint := Color("7174d8") if index<10 else Color("c45d9e")
	var center := at+axis*.094
	var radial := axis.cross(Vector3.UP).normalized()
	for j in range(15):
		var a := radial.rotated(axis,TAU*j/15.)
		var b := radial.rotated(axis,TAU*(j+1)/15.)
		var inner_a := center+a*.015
		var inner_b := center+b*.015
		var outer_a := center+a*.059+axis*(.021 if j%3 else .011)
		var outer_b := center+b*.059+axis*(.021 if (j+1)%3 else .011)
		var pale := Color("fff1d3")
		leaves.face(at,inner_a,inner_b,Color("cabc7b"),pale)
		leaves.face(inner_a,outer_a,outer_b,pale,tint)
		leaves.face(outer_b,inner_b,inner_a,tint,pale)
	pin(at,.12,.013)
