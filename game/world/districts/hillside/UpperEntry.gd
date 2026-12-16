extends "res://world/buildings/Structure.gd"
## LN106 B2097. 집 모서리에 잡힌 지도상의 문 대신 실제 위층 문 중심을 기준으로 한다.
const METAL := "5c7375"
const EDGE := "85918d"
const CEMENT := "a29e93"
const TOP := -.027
const STEP := -.163
const LEFT := -.79
const RIGHT := .735
const BREAK := .69
var concrete: Texture2D

func street(x: float) -> float:
	return 1.511+1.142*x

func floor_at(at: Vector2,ground: float) -> float:
	var delta := Vector3(at.x,position.y,at.y)-position
	var x := delta.dot(basis.x)
	var d := delta.dot(basis.z)
	if x<LEFT or d<0.:
		return ground
	if x>RIGHT-.25:
		if x<RIGHT+.25 and d<street(RIGHT)+.14:
			return -INF
		if x<2.19 and absf(d-street(x))<.36:
			return -INF
		return ground
	if d<.36:
		return -INF
	if d<=BREAK:
		return position.y+TOP
	var edge := street(x)+.03
	if d<=edge:
		return position.y+STEP
	# 길 가장자리의 보행 격자는 낭떠러지에서 물러나 있어 발판 앞만 복원한다.
	if d<edge+.41 and not is_finite(ground):
		return position.y-.231-.125*x-.07*(d-edge)
	return ground

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==CEMENT:
		mat.albedo_texture = concrete
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.albedo_color *= Color(1.4,1.4,1.4)
	return mat

func landing() -> void:
	# 길과 평행한 변을 가진 삼각 판. 위쪽 디딤판 아래로 조금 겹친다.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(LEFT,STEP,.586)
	var b := Vector3(RIGHT,STEP,.586)
	var c := Vector3(RIGHT,STEP,street(RIGHT)+.03)
	var drop := Vector3.DOWN*.204
	for pt: Vector3 in [a,b,c,a+drop,c+drop,b+drop]:
		st.add_vertex(pt)
	for pair: Array in [[a,b],[b,c],[c,a]]:
		var u: Vector3 = pair[0]
		var v: Vector3 = pair[1]
		for pt: Vector3 in [v,u,u+drop,v,u+drop,v+drop]:
			st.add_vertex(pt)
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = part_material(CEMENT)
	add_child(node)

func build(house: Dictionary,grain: Texture2D) -> void:
	concrete = grain
	var corner: Array = house.poly[6]
	var end: Array = house.poly[5]
	var axis := Vector3(float(end[0])-corner[0],0.,float(corner[1])-end[1]).normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	position = Vector3(corner[0],house.door.z,-float(corner[1]))+axis*1.067
	landing()
	piece(Vector3(-.0275,TOP-.122,.338),Vector3(RIGHT-LEFT,.208,.704),CEMENT)
	for i in 6:
		for j in 3:
			piece(Vector3(LEFT+(i+.5)*(RIGHT-LEFT)/6.,TOP-.012,.115+j*.23),Vector3(.25,.024,.226),"988679" if (i+j)%3 else "a28e7e")
	# 아래층 창을 가리지 않게 벽과 도로 옹벽 사이에 형강을 건다.
	for x: float in [-.59,.05,.62]:
		var depth := street(x)+.07
		piece(Vector3(x,-.43,depth*.5),Vector3(.091,.145,depth),METAL)
		piece(Vector3(x,-.354,.315),Vector3(.095,.22,.623),METAL)
		piece(Vector3(x,-.5,.04),Vector3(.153,.41,.077),METAL)
		span(Vector3(x,-1.08,.03),Vector3(x,-.47,depth*.65),.076,.076,METAL)
	# 현관 옆 난간을 골목 굽이까지 이어서 경사에 맞춘다.
	var posts := [Vector3(.689,TOP,.09),Vector3(.689,STEP,.8),Vector3(.689,STEP,1.57),Vector3(.689,STEP,2.326),Vector3(1.38,-.36,3.15),Vector3(2.13,-.37,4.02)]
	for i in posts.size():
		var p: Vector3 = posts[i]
		piece(p+Vector3.UP*.027,Vector3(.104,.06,.104),METAL)
		piece(p+Vector3.UP*.47,Vector3(.047,.96,.047),METAL)
		if i==0:
			continue
		var prev: Vector3 = posts[i-1]
		for h: float in [.17,.91,.954]:
			span(prev+Vector3.UP*h,p+Vector3.UP*h,.052,.043,EDGE if h>.95 else METAL)
		for j in 5:
			var t := (j+1)/6.
			piece(prev.lerp(p,t)+Vector3.UP*.54,Vector3(.016,.754,.016),METAL)
	# 얕은 철판 차양과 현관등.
	piece(Vector3(-.04,2.275,.327),Vector3(1.63,.068,.716),METAL,Basis(Vector3.RIGHT,.12))
	piece(Vector3(-.04,2.223,.681),Vector3(1.66,.086,.045),EDGE)
	for x: float in [-.737,.65]:
		piece(Vector3(x,2.214,.28),Vector3(.044,.055,.564),METAL)
		span(Vector3(x,1.94,.04),Vector3(x,2.193,.49),.032,.032,METAL)
	piece(Vector3(0,2.186,.25),Vector3(.301,.092,.137),"e5dfce")
	finish_parts()
