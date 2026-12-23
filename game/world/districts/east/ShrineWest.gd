extends "res://world/districts/east/SchoolFront.gd"
## 신사 아랫마당의 서쪽. N051 사진에서 읽었다. 높이와 자리는 추정이다.
## 넓은 모래 마당 가장자리에 긴 의자와 소나무 화단, 그 뒤에 지붕을 얹은 낮은 건물, 남쪽 담 앞에 돌들이 늘어선다.
## 사진은 절이라 다섯 지장은 작은 사당 다섯 칸(末社)으로, 묘지 물통 선반은 마당 청소 도구 선반으로 바꿨다. 돌에는 글을 새기지 않는다.
## 화단과 모래의 자리는 tools/world/shrine_west.py와 같다.
const SHELTER_AT := Vector2(257.9,197.9)
const SHELTER_FRONT := Vector2(.848,.530)
const RACK_AT := Vector2(261.5,195.85)
const OLD_WOOD := ["w#6b5a49","w#5f4f40","w#746251","w#665546"]
const DARK_WOOD := ["w#4a3a2e","w#52412f","w#443529"]
const ROCKS := ["s#77736a","s#68655d","s#807b6e","s#5e5b55"]
const PineBark := preload("res://world/districts/east/PineBark.gd")
const PETALS := ["b8324a","c9455c","a32a40","d0596e"]
const LEAF_GREENS := ["4f7a35","5d8a3e","43692e","6b9648"]
const CONIFER_GREENS := ["3a5228","30461f","466030","527038"]
var props: HareStreetProps
var luck := RandomNumberGenerator.new()
var boulders := {}
var mounds: Array[Transform3D] = []

func build_west(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	level_of = height
	luck.seed = 51
	props = HareStreetProps.new()
	props.name = "ShrineWestProps"
	add_child(props)
	shelter()
	close("ShrineWestShelter_")
	tool_rack()
	close("ShrineWestRack_")
	wall = Transform3D.IDENTITY
	benches()
	stone_row()
	hall_lanterns()
	bed_edges()
	close("ShrineWestStone_")
	conifer(Vector3(265.6,25.0,-194.9),9.2,2.5)
	# 학교 쪽에서 들어오는 길(y 207.4)을 비우고 그 북쪽에 세운다.
	conifer(Vector3(254.7,25.0,-209.5),9.8,2.6,28)
	conifer(Vector3(252.4,25.0,-212.0),7.4,1.9,28)
	finish_cards("ShrineConifers",110.)
	cycad(Vector2(268.0,212.0))
	azalea(Vector2(273.4,211.9),.62)
	azalea(Vector2(270.7,212.3),.46)
	plum(Vector2(270.7,210.7))
	var shapes := {}
	for tint: String in PETALS:
		shapes[tint] = "flower"
	for tint: String in LEAF_GREENS:
		shapes[tint] = "leaf"
	finish_cards("ShrineBedLeaves",70.,shapes)
	finish_tubes(tubes,12)
	finish_boulders()
	finish_mounds()
	props.finish()
	close("ShrineWestTree_")

func ground(p: Vector2) -> Vector3:
	var y := road_at(p)
	return Vector3(p.x,y if not is_nan(y) else 25.06,-p.y)

func face_to(at_point: Vector2,out: Vector2) -> void:
	# 앞(+Z)이 out(동, 북)을 보게 한다. 이 안에서 높이는 바닥에서 잰다.
	frame(ground(at_point),Vector3(-out.y,0,-out.x))

# --- 작은 사당 다섯 칸 -----------------------------------------------------

func shelter() -> void:
	face_to(SHELTER_AT,SHELTER_FRONT)
	const HALF := 2.15
	# 다듬은 돌 두 줄의 기단
	for row in 2:
		var x := -HALF-.18
		while x<HALF+.10:
			var long := minf(luck.randf_range(.55,.95),HALF+.18-x)
			for z: float in [-.62,.62]:
				b(x+long*.5,.02+row*.16,z,long-.012,.16,.24,ROCKS[luck.randi()%4])
			x += long
	b(0,.10,0,HALF*2.+.2,.36,1.06,"s#857f72")
	for side: float in [-1.,1.]:
		b(side*(HALF+.06),.10,0,.24,.34,1.4,"s#7b766b")
	# 기둥과 도리
	for x: float in [-HALF,-1.23,1.23,HALF]:
		for z: float in [-.52,.50]:
			b(x,.32,z,.20,.08,.20,"s#8f8a7e")
			b(x,1.34,z,.115,2.02,.115,DARK_WOOD[0])
	for z: float in [-.52,.50]:
		b(0,2.36,z,HALF*2.+.62,.14,.13,DARK_WOOD[1])
	for x: float in [-HALF,-1.23,1.23,HALF]:
		b(x,2.28,0,.10,.12,1.30,DARK_WOOD[2])
	# 뒤와 옆을 막은 널
	var n := 27
	for i in n:
		b(-HALF+(i+.5)*HALF*2./n,1.31,-.55+.012*(i%2),HALF*2./n-.006,1.96,.022,OLD_WOOD[(i*5)%4])
	for side: float in [-1.,1.]:
		for i in 6:
			b(side*HALF,1.31,-.44+i*.165,.022,1.96,.158,OLD_WOOD[(i*3)%4])
	b(0,1.95,-.52,HALF*2.,.07,.05,DARK_WOOD[1])
	# 사당을 올린 단
	b(0,.72,-.12,HALF*2.-.14,.07,.76,OLD_WOOD[0])
	b(0,.52,.19,HALF*2.-.14,.38,.02,"w#33291f")
	for i in 15:
		b(-HALF+.16+i*(HALF*2.-.32)/14.,.52,.22,.20,.36,.03,OLD_WOOD[(i*7)%4])
	for i in 5:
		little_shrine((i-2)*.82,.755,-.12)
	# 널에 붙인 빈 종이와 나무 패
	for i in 7:
		b(-1.72+i*.57,2.10+.03*sin(i*2.4),-.515,.13+.05*(i%2),.24,.006,["ddd8c8","cfc8b4","e4dfd1"][i%3])
	# 앞뒤 길이가 다른 기와지붕
	const RIDGE := Vector3(0,2.98,-.12)
	const FRONT := Vector3(0,2.44,1.12)
	const BACK := Vector3(0,2.52,-1.02)
	for eave: Vector3 in [FRONT,BACK]:
		var way := eave-RIDGE
		var turn := wall.basis*Basis(Vector3.RIGHT,-atan2(way.y,absf(way.z))*signf(way.z))
		var mid := (RIDGE+eave)*.5
		piece(wall*(mid+Vector3.UP*.03),Vector3(HALF*2.+.86,.05,way.length()),DARK_WOOD[1],turn)
		piece(wall*(mid+Vector3.UP*.075),Vector3(HALF*2.+.90,.04,way.length()+.05),"43474b",turn)
		for i in 23:
			var x := -HALF-.44+i*(HALF*2.+.88)/22.
			bar(RIDGE+Vector3(x,.115,0),eave+Vector3(x,.115,0),.062,["4b5054","41464a","53585b"][(i*2)%3])
			# 처마 끝의 둥근 기와
			b(x,eave.y+.105,eave.z+signf(way.z)*.02,.085,.085,.035,"565b5e")
		for i in 10:
			var x := -HALF-.2+i*(HALF*2.+.4)/9.
			bar(RIDGE+Vector3(x,-.03,0),eave+Vector3(x,-.03,0),.05,DARK_WOOD[2])
		b(0,eave.y+.02,eave.z,HALF*2.+.88,.09,.035,DARK_WOOD[0])
	b(0,3.13,RIDGE.z,HALF*2.+.92,.13,.20,"4a4f53")
	b(0,3.215,RIDGE.z,HALF*2.+.92,.045,.13,"575c5f")
	for side: float in [-1.,1.]:
		b(side*(HALF+.47),3.17,RIDGE.z,.06,.26,.26,"53585b")
		bar(RIDGE+Vector3(side*(HALF+.40),-.02,0),FRONT+Vector3(side*(HALF+.40),-.02,0),.09,DARK_WOOD[0])
		bar(RIDGE+Vector3(side*(HALF+.40),-.02,0),BACK+Vector3(side*(HALF+.40),-.02,0),.09,DARK_WOOD[0])
	# 금줄과 새전함
	props.put("shimenawa",wall*Transform3D(Basis.from_scale(Vector3(1.74,1.,1.)),Vector3(0,2.26,.585)))
	props.put("offering_box",wall*Transform3D(Basis.from_scale(Vector3(.8,.8,.8)),Vector3(0,.02,.98)))
	for k in 9:
		feet.append(wall*Vector3(-HALF-.1+k*(HALF*2.+.2)/8.,0,.55))
		feet.append(wall*Vector3(-HALF-.1+k*(HALF*2.+.2)/8.,0,-.55))
	for side: float in [-1.,1.]:
		feet.append(wall*Vector3(side*(HALF+.1),0,0))
	feet.append(wall*Vector3(0,0,.98))

# 한 칸짜리 사당. 붉은 앞가리개를 드리우고 작은 문 앞에 흰 병 한 쌍을 놓는다.
func little_shrine(x: float,y: float,z: float) -> void:
	var tone: String = ["w#8a7359","w#7d674f","w#94805f"][luck.randi()%3]
	b(x,y+.04,z+.04,.60,.08,.56,"w#5b4a3b")
	b(x,y+.12,z,.50,.08,.44,tone)
	b(x,y+.43,z-.04,.40,.54,.32,tone)
	for side: float in [-1.,1.]:
		b(x+side*.215,y+.43,z+.145,.035,.54,.035,"w#5b4a3b")
		b(x+side*.095,y+.38,z+.128,.175,.42,.014,"w#a08a68")
		b(x+side*.020,y+.38,z+.138,.012,.05,.008,"b59a55")
		# 흰 병과 푸른 가지
		var foot := wall*Vector3(x+side*.215,y+.205,z+.20)
		tube(tubes,foot,.022,.09,"e8e6de")
		for k in 5:
			card(foot+Vector3(luck.randf_range(-.03,.03),.09+k*.022,luck.randf_range(-.03,.03)),Vector3(.045,.075,.01),LEAF_GREENS[k%4],Basis(Vector3.UP,luck.randf()*TAU))
	b(x,y+.70,z+.145,.47,.045,.045,"w#5b4a3b")
	# 앞가리개는 세 폭으로 나뉜다.
	for k in 3:
		b(x+(k-1)*.128,y+.605,z+.172,.122,.17,.008,"8f2f2a" if k!=1 else "9b3832")
	# 박공지붕
	for side: float in [-1.,1.]:
		var turn := wall.basis*Basis(Vector3.BACK,-side*.52)
		piece(wall*Vector3(x+side*.155,y+.815,z+.01),Vector3(.38,.035,.56),"w#4d4236",turn)
	b(x,y+.915,z+.01,.06,.05,.60,"w#3f362c")

# --- 청소 도구 선반 --------------------------------------------------------

func tool_rack() -> void:
	face_to(RACK_AT,Vector2(0,1))
	const HALF := 1.25
	for x: float in [-HALF,0.,HALF]:
		b(x,.95,-.36,.09,1.9,.09,DARK_WOOD[0])
		b(x,.86,.34,.08,1.72,.08,DARK_WOOD[0])
	for i in 16:
		b(-HALF+(i+.5)*HALF*2./16.,.98,-.40,HALF*2./16.-.007,1.76,.02,OLD_WOOD[(i*3)%4])
	for y: float in [.34,.92]:
		b(0,y,-.02,HALF*2.+.04,.035,.70,OLD_WOOD[2])
		b(0,y-.03,.33,HALF*2.+.06,.07,.03,DARK_WOOD[1])
	# 골함석 한 면 지붕
	var turn := wall.basis*Basis(Vector3.RIGHT,.17)
	piece(wall*Vector3(0,1.86,-.02),Vector3(HALF*2.+.5,.02,1.16),"6b7370",turn)
	for i in 26:
		piece(wall*Vector3(-HALF-.23+i*(HALF*2.+.46)/25.,1.878,-.02),Vector3(.05,.022,1.17),["7b8380","6f7774","858c88"][i%3],turn)
	var hues := ["5f93b5","4f86b8","6fa0bd","5f93b5"]
	for i in 6:
		props.put("bucket",wall*Transform3D(Basis(Vector3.UP,luck.randf()*TAU),Vector3(-1.02+i*.39,.945,.02)),hues[i%4])
	for i in 4:
		props.put("bucket_zinc" if i%2 else "bucket",wall*Transform3D(Basis(Vector3.UP,luck.randf()*TAU),Vector3(-1.0+i*.42,.365,.02)),"ffffff" if i%2 else hues[i])
	props.put("watering_can",wall*Transform3D(Basis(Vector3.UP,.5),Vector3(.86,.365,.04)),"8fae8a")
	props.put("broom_bamboo",wall*Transform3D(Basis(Vector3.UP,PI*.5),Vector3(HALF+.06,0,.05)))
	props.put("broom_bamboo",wall*Transform3D(Basis(Vector3.UP,PI*.5),Vector3(HALF+.06,0,-.22)))
	for k in 6:
		feet.append(wall*Vector3(-HALF-.05+k*(HALF*2.+.3)/5.,0,.12))

# --- 마당 가운데 ------------------------------------------------------------

func benches() -> void:
	for place: Array in [[Vector2(265.62,200.25),Vector2(.858,.514)],[Vector2(264.42,202.20),Vector2(.882,.471)]]:
		var middle: Vector2 = place[0]
		face_to(middle,place[1])
		for i in 6:
			b(0,.425,-.21+i*.084,1.96,.035,.066,["w#8a6c4e","w#7c6046","w#93765a"][(i*2)%3])
		for x: float in [-.78,0.,.78]:
			b(x,.385,0,.075,.05,.46,"w#6a5140")
			for z: float in [-.17,.17]:
				b(x,.18,z,.07,.38,.07,"w#6a5140")
			b(x,.14,0,.045,.05,.34,"w#5f4939")
		for k in 5:
			feet.append(wall*Vector3(-.84+k*.42,0,0))
	wall = Transform3D.IDENTITY

# 남쪽 담 앞: 석등, 두 단 받침 위의 글 없는 비석, 힘겨루기 돌
func stone_row() -> void:
	var post := ground(Vector2(269.0,195.95))
	piece(post+Vector3.UP*.06,Vector3(.98,.22,.98),ROCKS[0],Basis(Vector3.UP,.1))
	props.put("lantern_stone",Transform3D(Basis(Vector3.UP,.1).scaled(Vector3.ONE*1.08),post+Vector3.UP*.17),"b9b4a6")
	feet.append(post)
	var stele := ground(Vector2(267.25,195.75))
	var turn := Basis(Vector3.UP,.08)
	piece(stele+Vector3.UP*.10,Vector3(1.15,.32,.95),ROCKS[3],turn)
	piece(stele+Vector3.UP*.39,Vector3(.80,.28,.62),ROCKS[1],turn)
	piece(stele+Vector3.UP*1.50,Vector3(.46,1.98,.27),"s#837d6e",turn)
	piece(stele+Vector3.UP*2.52,Vector3(.36,.10,.20),"s#8b8577",turn)
	for off: float in [-.35,.35]:
		feet.append(stele+Vector3(off,0,0))
	# 사진의 비석은 막돌을 괸 위에 서 있고 돌 틈에 고사리가 자란다.
	for i in 13:
		var a := TAU*i/13.+.2
		var r: float = [.13,.10,.16,.12,.08][i%5]
		var p := ground(Vector2(267.25+cos(a)*.74,195.75+sin(a)*.63))
		boulder(p+Vector3.UP*r*.45,Vector3(r*1.2,r*.85,r),i)
	for item: Array in [[Vector2(266.42,196.28),.36],[Vector2(267.02,196.52),.27],[Vector2(268.02,196.36),.40],[Vector2(268.10,195.35),.30]]:
		fern(item[0],item[1])
	# 받침 돌담과 둥근 돌
	for i in 5:
		var p := ground(Vector2(265.0-i*.44,195.62+.10*sin(i*1.7)))
		var r: float = [.27,.22,.30,.20,.25][i]
		boulder(p+Vector3.UP*r*.62,Vector3(r*1.12,r*.86,r),i)
		feet.append(p)
	piece(ground(Vector2(264.1,195.62)),Vector3(2.3,.12,.86),ROCKS[2],Basis(Vector3.UP,-.02))

# 社務所 현관 앞에 마주 선 큰 석등
func hall_lanterns() -> void:
	for p: Vector2 in [Vector2(265.35,212.95),Vector2(261.05,211.35)]:
		var foot := ground(p)
		var turn := Basis(Vector3.UP,.35)
		piece(foot+Vector3.UP*.05,Vector3(1.10,.26,1.10),"s#a5a092",turn)
		piece(foot+Vector3.UP*.27,Vector3(.86,.20,.86),"s#b0ab9d",turn)
		props.put("lantern_stone",Transform3D(turn.scaled(Vector3.ONE*1.26),foot+Vector3.UP*.36),"e9e6dc")
		for off: Vector2 in [Vector2(.2,.2),Vector2(-.2,.2),Vector2(.2,-.2),Vector2(-.2,-.2)]:
			feet.append(foot+Vector3(off.x,0,off.y))

# 화단을 두르는 둥근 돌과 글 없는 돌기둥
func bed_edges() -> void:
	var lines := [
		[Vector2(265.0,199.1),Vector2(263.7,197.7),Vector2(262.2,198.5),Vector2(261.4,200.7),Vector2(260.9,202.9),Vector2(261.7,204.1),Vector2(262.9,203.2)],
		[Vector2(266.9,210.1),Vector2(269.1,208.35),Vector2(270.4,207.45),Vector2(271.35,208.55),Vector2(271.35,212.9)],
		[Vector2(273.05,213.0),Vector2(273.05,210.1),Vector2(275.9,211.75)],
		[Vector2(256.2,209.3),Vector2(256.4,208.35),Vector2(258.7,208.45),Vector2(260.6,209.6),Vector2(260.9,210.8)]]
	for line: Array in lines:
		for i in line.size()-1:
			var a: Vector2 = line[i]
			var c: Vector2 = line[i+1]
			var s := luck.randf()*.2
			while s<a.distance_to(c):
				var r := luck.randf_range(.055,.115)
				var p := ground(a.move_toward(c,s)+Vector2(luck.randf_range(-.05,.05),luck.randf_range(-.05,.05)))
				boulder(p+Vector3.UP*r*.35,Vector3(r*1.25,r*.8,r),luck.randi()%4)
				s += r*luck.randf_range(2.1,3.4)
	var post := ground(Vector2(271.0,208.75))
	piece(post+Vector3.UP*.55,Vector3(.20,1.16,.20),"s#9a9588",Basis(Vector3.UP,.5))
	piece(post+Vector3.UP*1.15,Vector3(.14,.06,.14),"s#a39e91",Basis(Vector3.UP,.5))

# --- 돌과 나무 --------------------------------------------------------------

func boulder(p: Vector3,radius: Vector3,kind: int) -> void:
	var tint: String = ROCKS[kind%4]
	if not boulders.has(tint):
		boulders[tint] = []
	boulders[tint].append(Transform3D(Basis.from_euler(Vector3(luck.randf_range(-.2,.2),luck.randf()*TAU,luck.randf_range(-.2,.2)))*Basis.from_scale(radius),p))

# 공을 조금 우그러뜨린 돌
func finish_boulders() -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.
	ball.height = 2.
	ball.radial_segments = 14
	ball.rings = 8
	var source := ball.get_mesh_arrays()
	var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var q := points[i]
		points[i] = q*(1.+.10*sin(q.x*3.1+q.y*2.)+.08*sin(q.z*4.3-q.x*1.7))
	source[Mesh.ARRAY_VERTEX] = points
	var rough := ArrayMesh.new()
	rough.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,source)
	var tool := SurfaceTool.new()
	tool.create_from(rough,0)
	tool.generate_normals()
	var shape := tool.commit()
	for tint: String in boulders:
		scatter("ShrineWestRocks",shape,part_material(tint),boulders[tint],70.)
	boulders.clear()

func scatter(label: String,shape: Mesh,mat: Material,places: Array,reach: float) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = shape
	batch.instance_count = places.size()
	for i in places.size():
		batch.set_instance_transform(i,places[i])
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = batch
	node.material_override = mat
	node.visibility_range_end = reach
	add_child(node)

# 잎 뭉치 속의 어두운 잎. 하늘이 비치지 않게 채우고 그림자도 드리운다. 매끈한 공을 넣으면 올려다볼 때 공이 보인다.
func finish_mounds() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pick := RandomNumberGenerator.new()
	pick.seed = 7
	for i in 26:
		var out := Vector3(pick.randfn(),pick.randfn(),pick.randfn()).normalized()
		var turn := Basis(Vector3(pick.randfn(),pick.randfn(),pick.randfn()).normalized(),pick.randf()*TAU)
		var size := pick.randf_range(.75,1.15)
		for q: Vector3 in [Vector3(0,.5,0),Vector3(.24,.05,0),Vector3(0,-.5,0),Vector3(0,.5,0),Vector3(0,-.5,0),Vector3(-.24,.05,0)]:
			var p := out*lerpf(.15,.85,i/25.)+turn*q*size
			# 잎마다 따로 번쩍이지 않게 뭉치 바깥쪽을 면 방향으로 삼는다.
			tool.set_normal((p+Vector3.UP*.3).normalized())
			tool.add_vertex(p)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("2a3f24")
	mat.roughness = 1.
	mat.metallic_specular = 0.
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	scatter("ShrineWestLeafCores",tool.commit(),mat,mounds,140.)
	mounds.clear()

# 둥그스름한 침엽수. 가지마다 길이를 크게 달리해 윤곽이 울퉁불퉁하고 사이로 하늘이 비친다.
func conifer(foot: Vector3,high: float,wide: float,fine := 34) -> void:
	var spine := [foot-Vector3.UP*.3]
	for k in 6:
		spine.append(foot+Vector3(.05*sin(k*2.1),high*(k+.4)/5.4,.05*cos(k*1.7)-.05))
	var trunk := PineBark.trunk(spine,.24*high/9.,.035,foot.y,PineBark.bark("665345","3d3129",24.,2.6))
	trunk.name = "ShrineConiferTrunk"
	add_child(trunk)
	var limbs := int(high*9.)
	for k in limbs:
		var t := (k+.5)/limbs
		var y := lerpf(high*.20,high*.97,t)
		# 아래에서 1/3 높이가 가장 넓고 꼭대기는 둥글게 닫힌다.
		var shape := sqrt(maxf(0.,1.-pow((t-.30)/(.71 if t>.30 else .52),2.)))
		var long := maxf(.22,wide*shape*luck.randf_range(.62,1.12))
		var angle := k*2.4+luck.randf_range(-.4,.4)
		var out := Vector3(cos(angle),0,sin(angle))
		var root := foot+Vector3.UP*y
		var tip := root+out*long+Vector3.UP*luck.randf_range(-.10,.30)*long
		if long>.7:
			span(root,root.lerp(tip,.85),.045,.045,"4d3f33")
		var steps := maxi(1,int(long/.40))
		for j in steps:
			var s := (j+1.)/steps
			if s<.36 and steps>2:
				continue
			for lump in 2:
				var size := luck.randf_range(.24,.38)*lerpf(1.1,.85,s)
				var p := root.lerp(tip,s)+Vector3(luck.randf_range(-.24,.24),luck.randf_range(-.10,.26),luck.randf_range(-.24,.24))
				mounds.append(Transform3D(Basis.from_scale(Vector3(size*.72,size*.62,size*.72)),p))
				for q in fine:
					var a := luck.randf()*TAU
					var up := luck.randf_range(-.8,1.)
					var flat := sqrt(1.-up*up)
					var n := Vector3(cos(a)*flat,up,sin(a)*flat)
					# 잎은 바깥과 위로 뻗는다.
					var grow := (n+Vector3.UP*.45+out*.3).normalized()
					var side := grow.cross(Vector3(n.z,.3,-n.x)).normalized()
					card(p+Vector3(n.x*size,n.y*size*.85,n.z*size),Vector3(1.35/fine,luck.randf_range(.14,.25),.02),CONIFER_GREENS[(q+k)%4],Basis(side,grow,side.cross(grow)))
	feet.append(foot)

# 소철: 굵고 짧은 줄기에서 깃꼴 잎이 활처럼 휘어 나온다.
func cycad(p: Vector2) -> void:
	var foot := ground(p)
	for head: Array in [[Vector3(0,0,0),1.05,1.25],[Vector3(.55,0,.35),.55,.95]]:
		var base: Vector3 = foot+head[0]
		var top: float = head[1]
		var long: float = head[2]
		for k in 7:
			tube(tubes,base+Vector3.UP*(top*(k+.5)/7.),.20-.012*(k%2),top/7.+.01,"5b4c3b" if k%2 else "6a5946")
		for i in 26:
			var angle := i*2.4
			var lift := lerpf(1.15,.05,i/25.)
			var out := Vector3(cos(angle),0,sin(angle))
			var last := base+Vector3.UP*top
			for j in 11:
				var s := (j+1)/11.
				var here := base+Vector3.UP*(top+long*(sin(lift)*s-.62*s*s))+out*long*cos(lift)*s
				var way := (here-last).normalized()
				span(last,here,.014,.014,"5d7a3a")
				var side := way.cross(Vector3.UP).normalized()
				for hand: float in [-1.,1.]:
					var leaf := (side*hand+way*.55+Vector3.UP*.16).normalized()
					var size := .20*sin(PI*clampf(s*.86+.10,0.,1.))+.04
					var up := leaf.cross(way).normalized()
					card(here+leaf*size*.6,Vector3(.030,size,.008),["35592c","426b34","2d4d27"][(i+j)%3],Basis(up.cross(leaf).normalized(),leaf,up).orthonormalized())
				last = here
	feet.append(foot)

# 둥글게 다듬은 떨기에 붉은 꽃이 덮인다.
func azalea(p: Vector2,r: float) -> void:
	var foot := ground(p)
	for k in 5:
		var off := Vector3(cos(k*1.3)*r*.5,r*.62+.10*r*(k%2),sin(k*1.3)*r*.5) if k else Vector3.UP*r*.86
		mounds.append(Transform3D(Basis.from_scale(Vector3(r*.47,r*.40,r*.47)),foot+off+Vector3.UP*r*.06))
		for q in 150:
			var a := luck.randf()*TAU
			var up := luck.randf_range(-.35,1.)
			var flat := sqrt(1.-up*up)
			var n := Vector3(cos(a)*flat,up,sin(a)*flat)
			var spot := foot+off+Vector3(n.x*r*.66,n.y*r*.58,n.z*r*.66)
			# 꽃은 바깥을 보고 잎은 그 사이에 눕는다.
			var side := n.cross(Vector3(.3,.2,1.)).normalized()
			var turn := Basis(side,n.cross(side),n)*Basis.from_euler(Vector3(luck.randf_range(-.5,.5),luck.randf_range(-.5,.5),luck.randf()*TAU))
			if q%2:
				card(spot+n*.012,Vector3(.052,.052,.02),PETALS[q%4],turn)
			else:
				card(spot,Vector3(.040,.070,.01),LEAF_GREENS[q%4],turn)

# 비석 밑의 고사리
func fern(p: Vector2,long: float) -> void:
	var foot := ground(p)
	for i in 9:
		var angle := i*2.4+p.x
		var out := Vector3(cos(angle),0,sin(angle))
		var side := Vector3(-out.z,0,out.x)
		for j in 8:
			var s := (j+1)/8.
			var here := foot+out*long*s*.85+Vector3.UP*long*(1.25*s-1.05*s*s)
			var way := (out*.85+Vector3.UP*(1.25-2.1*s)).normalized()
			var size := long*.30*sin(PI*(s*.80+.16))
			for hand: float in [-1.,1.]:
				var leaf := (side*hand+way*.45).normalized()
				var face := leaf.cross(way).normalized()*hand
				card(here+leaf*size*.5,Vector3(.026,size,.006),["4f7a35","43692e","5d8a3e"][(i+j)%3],Basis(leaf.cross(face),leaf,face))

# 잎이 거의 없는 밝은 가지의 매화나무
func plum(p: Vector2) -> void:
	var foot := ground(p)
	var ends := [[foot-Vector3.UP*.1,Vector3(.08,1.,.05).normalized(),.95,.075,0]]
	while not ends.is_empty():
		var twig: Array = ends.pop_back()
		var from: Vector3 = twig[0]
		var way: Vector3 = twig[1]
		var long: float = twig[2]
		var thick: float = twig[3]
		var depth: int = twig[4]
		var to := from+way*long
		span(from,to,thick,thick,["a39a8a","b1a998","958c7d"][depth%3])
		if depth>=4:
			for k in 3:
				card(to-way*long*luck.randf()+Vector3(luck.randf_range(-.04,.04),0,luck.randf_range(-.04,.04)),Vector3(.045,.08,.01),LEAF_GREENS[k%4],Basis(Vector3.UP,luck.randf()*TAU))
			continue
		for k in 3:
			var angle := k*TAU/3.+luck.randf_range(-.5,.5)
			var next := (way*.72+Vector3(cos(angle),luck.randf_range(-.05,.45),sin(angle))*.75).normalized()
			ends.append([to,next,long*luck.randf_range(.58,.76),thick*.62,depth+1])
	feet.append(foot)
