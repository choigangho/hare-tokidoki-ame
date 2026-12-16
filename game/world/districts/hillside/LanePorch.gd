extends "res://world/buildings/Structure.gd"
## LN053. 두 위층 문의 실제 중심은 지도에 찍힌 집 모서리에서 1.06 m 안쪽이다.
const FRAME := "536163"
const WOOD := "845e41"
const STONE := "a69e91"
const TOP := .018
const LEFT := -.76
const RIGHT := 1.51
var upper := false
var concrete: Texture2D
var fence := PackedVector2Array()

func depth(x: float) -> float:
	return 1.413-.18*x if upper else 1.164-.461*x

func floor_at(flat: Vector2,ground: float) -> float:
	var offset := Vector3(flat.x,position.y,flat.y)-position
	var x := offset.dot(basis.x)
	var d := offset.dot(basis.z)
	if x>=LEFT and x<=RIGHT and d>=0. and d<=depth(x)+.018:
		if x<LEFT+.255 or d<.335 or x>RIGHT-.23:
			return -INF
		if upper and x<.59 and d>depth(x)-.227:
			return -INF
		return position.y+TOP
	if absf(x)<1.6 and d>=0. and d<depth(x)+.29 and not is_finite(ground):
		if not upper and x>-.52 and x<1.22:
			return position.y+.014-.066*x
	return ground

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==STONE:
		mat.albedo_texture = concrete
		mat.albedo_color *= Color(1.4,1.4,1.4)
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
	return mat

func slab() -> void:
	# 서로 평행하지 않은 벽과 골목 사이를 한 장으로 덮는다.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := [Vector3(LEFT,TOP,-.05),Vector3(RIGHT,TOP,-.05),
		Vector3(RIGHT,TOP,depth(RIGHT)),Vector3(LEFT,TOP,depth(LEFT))]
	var drop := Vector3.DOWN*.219
	for i in [0,1,2,0,2,3]:
		st.add_vertex(rim[i])
	for i in [0,2,1,0,3,2]:
		st.add_vertex(rim[i]+drop)
	for i in 4:
		var a: Vector3 = rim[i]
		var b: Vector3 = rim[(i+1)%4]
		for pt: Vector3 in [b,a,a+drop,b,a+drop,b+drop]:
			st.add_vertex(pt)
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = part_material(STONE)
	add_child(node)
	for x: float in [-.64,.08,.84]:
		var d := depth(x)
		piece(Vector3(x,-.275,d*.49),Vector3(.09,.156,d),FRAME)
		piece(Vector3(x,-.59,.017),Vector3(.13,.79,.086),FRAME)
		span(Vector3(x,-.89,.06),Vector3(x,-.34,d*.73),.064,.064,FRAME)

func rail(points: Array[Vector3],pickets: bool) -> void:
	for i in points.size():
		var p := points[i]
		if not pickets and i==0:
			continue
		if pickets or i<points.size()-1:
			piece(p+Vector3.UP*.018,Vector3(.103,.055,.103),FRAME)
			piece(p+Vector3.UP*.445,Vector3(.046,.91,.046),FRAME)
		if i==0:
			continue
		var a := points[i-1]
		for h: float in [.16,.854,.902]:
			if not pickets and i==1 and h<.2:
				continue
			span(a+Vector3.UP*h,p+Vector3.UP*h,.053,.044,WOOD if h>.9 else FRAME)
		if pickets:
			var n := ceili(a.distance_to(p)/.122)
			for j in range(1,n):
				piece(a.lerp(p,float(j)/n)+Vector3.UP*.506,Vector3(.016,.703,.016),FRAME)
		elif i>1:
			span(a+Vector3.UP*.505,p+Vector3.UP*.505,.032,.032,FRAME)

func lane_edge() -> void:
	# 계단 바깥 코 선에서 6 cm 안쪽. 첫 기둥은 윗집 발판 밑에 붙는다.
	var posts: Array[Vector3] = []
	for pt: Vector3 in [Vector3(.382,TOP,depth(.382)-.067),Vector3(-.49,-.69,1.57),
			Vector3(-1.41,-.998,1.77)]:
		posts.append(pt)
	for world: Vector3 in [Vector3(161.45,30.52,-172.06),Vector3(162.38,30.49,-173.15),
			Vector3(163.28,30.49,-174.21),Vector3(164.22,30.47,-175.32),Vector3(165.396,30.478,-176.522)]:
		posts.append(to_local(world))
	for pt in posts:
		var world := to_global(pt)
		fence.append(Vector2(world.x,world.z))
	rail(posts,false)

func build(house: Dictionary,grain: Texture2D) -> void:
	upper = house.id=="B2342"
	concrete = grain
	var corner: Array = house.poly[2]
	var other: Array = house.poly[3]
	var axis := Vector3(float(corner[0])-other[0],0.,float(other[1])-corner[1]).normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	position = Vector3(corner[0],house.door.z,-float(corner[1]))-axis*1.06+basis.z*.043
	slab()
	var side: Array[Vector3] = [Vector3(-.7,TOP,.05),Vector3(-.7,TOP,.721),Vector3(-.7,TOP,depth(-.7)-.067)]
	if upper:
		side.append(Vector3(.382,TOP,depth(.382)-.067))
		lane_edge()
		verge()
	rail(side,true)
	rail([Vector3(1.45,TOP,.048),Vector3(1.45,TOP,depth(1.45)-.066)],true)
	# 빗물을 피하는 차양, 버팀쇠, 등과 고무 발매트.
	var trim := "754d3b" if upper else "576d70"
	piece(Vector3(.057,2.282,.348),Vector3(1.99,.074,.83),trim,Basis(Vector3.RIGHT,.12))
	piece(Vector3(.057,2.226,.749),Vector3(2.01,.088,.045),FRAME)
	for x: float in [-.801,.902]:
		piece(Vector3(x,2.209,.3),Vector3(.051,.062,.659),FRAME)
		span(Vector3(x,1.882,.008),Vector3(x,2.185,.535),.034,.034,FRAME)
	piece(Vector3(0,2.216,.219),Vector3(.37,.044,.153),FRAME)
	piece(Vector3(0,2.178,.219),Vector3(.292,.058,.117),"f2e7ce")
	piece(Vector3(-.023,.025,.359),Vector3(.798,.014,.438),FRAME)
	for j in 12:
		piece(Vector3(-.023,.035,.176+j*.033),Vector3(.754,.007,.019),trim)
	finish_parts()

func verge() -> void:
	# 맞은편 격자창 아래 좁은 흙띠. 계단 끝에서 굽이까지 측정한 가운데와 높이.
	var profile := [Vector3(.32,30.665,-.93),Vector3(1,30.696,-.97),
		Vector3(2.48,30.659,-1.03),Vector3(4,30.674,-1.12),
		Vector3(5.5,30.705,-1.29),Vector3(7,30.723,-1.39),
		Vector3(8.51,30.74,-1.52)] # 제본소 계단에서 잎 너비만큼 물린다.
	var rng := RandomNumberGenerator.new()
	rng.seed = 532342
	var grass: Array[Transform3D] = []
	var flowers: Array[Transform3D] = []
	for i in range(1,profile.size()):
		var a: Vector3 = profile[i-1]
		var b: Vector3 = profile[i]
		var n := ceili((b.x-a.x)/.113)
		for j in n:
			var q := a.lerp(b,(j+rng.randf())/n)
			var bloom := (i==2 and j in [4,8]) or (i==5 and j in [1,5,9]) or (i==6 and j==10)
			if not bloom and rng.randf()<.22:
				continue
			q.z += rng.randf_range(-.083,.083)
			var at := Vector3(160.9+.647*q.x+.762*q.z,q.y-.028,-172.45-.762*q.x+.647*q.z)
			var factor := rng.randf_range(.82,1.03) if bloom else rng.randf_range(.44,.89)
			var axes := Basis(Vector3.UP,rng.randf_range(0.,TAU)).scaled(Vector3.ONE*factor)
			var item := Transform3D(axes,to_local(at))
			if bloom:
				flowers.append(item)
			else:
				grass.append(item)
	for bloom: bool in [false,true]:
		var items := flowers if bloom else grass
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = preload("res://world/buildings/Border.gd").new().build(bloom,false)
		batch.instance_count = items.size()
		for i in items.size():
			batch.set_instance_transform(i,items[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.visibility_range_end = 55.
		add_child(node)
