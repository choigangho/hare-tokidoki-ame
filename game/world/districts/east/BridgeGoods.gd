extends "res://world/districts/east/MidGoods.gd"
## 육교 가운데와 북쪽 끝(N264·N254·N247)의 물건. 정류장과 벤치, 길가 표지, 노란 신호 작업대, 선로 위 보호판과 높이 표지, 은빛 전봇대, 집 뒷면과 계단 밑의 물건.
## 자리는 세 지점 사진의 방위가 만나는 곳으로 쟀다. 모양은 tools/mesh/street_bridge*.py가 만든다. 글과 그림은 모두 지어냈다.
## 육교·선로 둑·큰길이 모두 선 뒤에 부른다.

func build_bridge(world: Dictionary,bridge: HareBridge,posts: PackedVector3Array,height: Callable) -> void:
	add_child(gear)
	marks.name = "BridgeMarks"
	marks.ground = func(flat: Vector2) -> float: return level(flat,height,known)+.006
	add_child(marks)
	roadside(height)
	trackside(posts)
	on_bridge(bridge,height)
	under_stairs(bridge)
	backs(world,height)
	silver_pole(height)
	rail_side_walk(height)
	gear.finish()
	marks.finish()
	wall = Transform3D.IDENTITY
	close("BridgeGoods_")

## 발밑에 세우고 앞이 out 을 보게 한다.
func stand(key: String,flat: Vector2,out: Vector3,height: Callable,blocks := [0.],dirt := Vector2(.34,.34)) -> void:
	var foot := Vector3(flat.x,level(flat,height,known),flat.y)
	var turn := toward(out)
	gear.put(key,Transform3D(turn,foot))
	for d: float in blocks:
		feet.append(foot+turn.x*d)
	marks.put("stain",foot,Vector3.UP,dirt,.7,atan2(out.x,out.z),Color("463f34"))

func toward(out: Vector3) -> Basis:
	out = Vector3(out.x,0,out.z).normalized()
	return Basis(Vector3.UP.cross(out),Vector3.UP,out)

func roadside(height: Callable) -> void:
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	# 삼각 표지의 오른쪽 벤치(N264 H315·N268 H315 방위의 교점)와 정류장
	stand("mouth_bench_pink",Vector2(235.55,-84.58),-avenue.sides[48],height,[-.8,-.4,0.,.4,.8],Vector2(2.1,.8))
	stand("mouth_stop_tall",Vector2(234.66,-84.22),Vector3(.93,0,.37),height)
	stand("mouth_bus_stop",Vector2(233.75,-83.37),Vector3(.95,0,.30),height,[-.15,.15],Vector2(.85,.65))
	# 난간 안쪽의 두 표지(N264 H090·N254 H135)
	stand("mouth_no_crossing",Vector2(250.14,-80.50),Vector3(-.53,0,-.85),height)
	stand("mouth_ahead_only",Vector2(251.52,-81.72),Vector3(.75,0,-.66),height)
	# 난간 뒤에 세워 둔 자전거(N247 H225)
	var flat := Vector2(261.05,-87.95)
	var turn := Basis(Vector3.UP,-.52)
	var foot := Vector3(flat.x,level(flat,height,known),flat.y)
	gear.put("mouth_bike_dark",Transform3D(turn,foot),"3a3d42")
	for d: float in [-.5,0.,.5]:
		feet.append(foot+turn*Vector3(d,0,0))
	# 차도의 맨홀
	flat = Vector2(266.25,-96.40)
	gear.put("mouth_manhole_sea",Transform3D(Basis(Vector3.UP,1.9),Vector3(flat.x,level(flat,height,known)+.004,flat.y)))
	# 난간이 끊기는 자리의 연석 반사판. 연석 윗면은 땅에서 15 cm 다.
	for at: Array in [[Vector2(268.60,-92.86),.48],[Vector2(264.42,-90.68),.48]]:
		flat = at[0]
		gear.put("mouth_kerb_marker",Transform3D(Basis(Vector3.UP,-at[1]),Vector3(flat.x,level(flat,height,known)+.150,flat.y)))

# 선로 너머의 신호 작업대와 전차선 기둥
func trackside(posts: PackedVector3Array) -> void:
	var bank := get_parent().get_node("RailBank")
	var line: PackedVector2Array = bank.line
	var u := (line[-1]-line[0]).normalized()
	var along := Vector3(u.x,0,u.y)
	gear.put("mouth_yellow_ladder",Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),bank.spot(240.05,2.35)))
	for mast in posts:
		if Vector2(mast.x-241.62,mast.z+88.62).length()<.5:
			gear.put("mouth_mast_dress",Transform3D(toward(Vector3(-u.y,0,u.x)),mast))

func on_bridge(bridge: HareBridge,height: Callable) -> void:
	var frame := bridge.global_transform
	wire_guards(bridge)
	# 높이 표지. 기둥 바닥에서 1.9 m쯤에 감겼고 차가 오는 쪽을 본다.
	var length := bridge.length
	var pier := Vector3(HareBridge.PIER,0,0)
	var near: Vector2 = HareBridge.COLUMNS[0]
	var far: Vector2 = HareBridge.COLUMNS[1]
	for item: Array in [["mouth_height_37",pier,Vector2(264.85,-93.95),.02],["mouth_height_36",Vector3(length+near.x,0,near.y),Vector2(264.85,-93.95),0.],
			["mouth_height_36",Vector3(length+far.x,0,far.y),Vector2(248.1,-87.7),0.]]:
		var at: Vector3 = frame*(item[1] as Vector3)
		var eye: Vector2 = item[2]
		at.y = level(Vector2(at.x,at.z),height,{})+1.88
		gear.put(item[0],Transform3D(toward(Vector3(eye.x-at.x,0,eye.y-at.z)),at))
	# 흰 기둥 밑동에 튄 흙때(N253 H000)
	var marks := HareMarks.new(37)
	marks.name = "PierMarks"
	add_child(marks)
	for item: Array in [[pier,.36],[Vector3(length+near.x,0,near.y),HareBridge.COLUMN],[Vector3(length+far.x,0,far.y),HareBridge.COLUMN]]:
		var base: Vector3 = frame*(item[0] as Vector3)
		base.y = level(Vector2(base.x,base.z),height,{})
		for i in 16:
			var out := Vector3(cos(TAU*(i+.5)/16.),0,sin(TAU*(i+.5)/16.))
			var ends := PackedVector3Array()
			for k in 2:
				var turn := TAU*(i+k)/16.
				ends.append(base+Vector3(cos(turn),0,sin(turn))*(item[1]+.006))
			marks.strip("foot",ends,out,.34+.12*sin(i*2.1),1.3)
	marks.finish()
	# 울타리에 기댄 팻말은 가운데 기둥 바로 서쪽에 있다(N254 H045).
	var foot := frame*pier
	stand("mouth_leaning_board",Vector2(foot.x-.92,foot.z+.33),Vector3(.52,0,.86),height,[0.],Vector2(.6,.4))
	gear.put("mouth_deck_note",frame*Transform3D(Basis(Vector3.UP,PI).scaled(Vector3.ONE*.7),Vector3(length-2.85,8.12,HareBridge.HEAD_E-HareBridge.SKIRT+.047)))

# 상판 밑에 붙어 양옆으로 삐져나온 고압선 보호판(N253 H000·N247 H315). 두 턱이 선 홈통 모양이고 밑에 든 쪽은 그을렸다.
# 한쪽에 두 장이 떨어져 달리고, 검은 받침이 상판 밑에 붙들고 있다. 길이와 기울기는 사진 비례로 추정했다.
func wire_guards(bridge: HareBridge) -> void:
	const SOOT := "17140f"
	const OCHRE := "a87a3c"
	const WIDE := .46
	const TURN_UP := .60
	var frame := bridge.global_transform
	for item: Array in [[-1.,8.05,1.30],[-1.,10.60,1.15],[1.,8.35,1.10],[1.,10.8,1.05]]:
		var side: float = item[0]
		var x: float = item[1]
		var edge := bridge.edge_at(x,side)
		var under := Vector3(x,HareBridge.TOP-.735,edge.z-side*.10)
		var inner := under-Vector3(0,.10,side*1.25)
		var tip := under+Vector3(0,sin(TURN_UP),side*cos(TURN_UP))*(item[2] as float)
		for run: Array in [[inner,under,SOOT],[under,tip,OCHRE]]:
			var a: Vector3 = run[0]
			var c: Vector3 = run[1]
			var go := a.direction_to(c)
			var turn := Basis(Vector3.RIGHT,go.cross(Vector3.RIGHT),go).orthonormalized()
			if turn.y.y<0.:
				turn = Basis(-turn.x,-turn.y,turn.z)
			var middle := (a+c)*.5
			var long := a.distance_to(c)+.02
			var dark: String = SOOT if run[2]==SOOT else "6f4d24"
			var axes := frame.basis*turn
			piece(frame*middle,Vector3(WIDE,.020,long),run[2],axes)
			for rim: float in [-1.,1.]:
				piece(frame*(middle+turn.x*rim*(WIDE*.5-.012)-turn.y*.055),Vector3(.024,.12,long),run[2],axes)
			for k in 2:
				piece(frame*(middle+turn.z*long*(k-.5)*.72-turn.y*.028),Vector3(WIDE-.05,.045,.030),dark,axes)
		# 상판 밑에서 판을 받치는 검은 ㄱ자 받침
		for k: float in [-.15,.15]:
			var root := Vector3(x+k,HareBridge.TOP-.80,edge.z-side*.95)
			var hold := under+Vector3(k,-.03,side*.22)
			var way := root.direction_to(hold)
			var axis := Basis(Vector3.RIGHT,way.cross(Vector3.RIGHT),way).orthonormalized()
			piece(frame*((root+hold)*.5),Vector3(.055,.075,root.distance_to(hold)),SOOT,frame.basis*axis)
			piece(frame*(root+Vector3.UP*.03),Vector3(.12,.10,.20),SOOT,frame.basis)
		# 상판에 매단 짧은 쇠
		for k: float in [-.16,.16]:
			piece(frame*(under-Vector3(-k,-.02,side*.30)),Vector3(.03,.16,.03),"4a2b1b",frame.basis)

# 계단 밑에 쌓아 둔 음료 상자와 울타리, 붉은 철제함(N247 H180·H225). 머리가 닿아 원래 걷지 못하는 자리다.
func under_stairs(bridge: HareBridge) -> void:
	var frame := bridge.global_transform
	var x := bridge.length+HareBridge.END-4.45
	var floor_y := HareBridge.LOW-.03
	var out := Basis(Vector3.UP,-PI*.5)
	var put := func(key: String,at: Vector3,turn: float) -> void:
		gear.put(key,frame*Transform3D(out*Basis(Vector3.UP,turn),at))
	put.call("mouth_black_cage",Vector3(x-.42,floor_y,HareBridge.SHIFT),0.)
	for item: Array in [[.02,-1.17,4],[.05,-.69,3],[-.02,.30,5],[.42,-1.10,3],[.46,-.60,2],[.40,.28,4],[-.02,-.19,1]]:
		for i: int in item[2]:
			var blue: bool = i==0 and item[1]>0.
			put.call("mouth_crate_blue" if blue else "mouth_crate_orange",Vector3(x+item[0],floor_y+i*.30,HareBridge.SHIFT+item[1]),.05*sin(i*2.7+item[1]*9.))
	put.call("mouth_red_locker",Vector3(x+.62,floor_y,HareBridge.SHIFT+.82),.03)

# 집 뒷면: 크림색 집의 번지판과 풀, 갈색 집의 간판·계량기·화분·환풍기
func backs(world: Dictionary,height: Callable) -> void:
	for house: Dictionary in world.houses:
		if house.id=="B2495":
			var w := face(house,3,3.70)
			low()
			hang_on("mouth_town_red",w-.16,1.12,.170)
			set_down("mouth_spiky_plant",3.02,.40,.6,height,[0.],Vector2(.7,.5))
		elif house.id=="B2497":
			var w := face(house,2,3.75)
			low()
			set_down("mouth_meter_stand",w-.36,.20,0.,height,[0.],Vector2(.6,.5))
			set_down("mouth_market_totem",w-.92,.86,-.10,height,[-.2,.2],Vector2(.9,.7))
			set_down("mouth_nandina_pot",-.32,.48,0.,height,[0.],Vector2(.7,.6))
			set_down("mouth_white_tub",.18,.46,.2,height,[0.,.3],Vector2(.9,.6))
			hang_on("mouth_window_fan",1.98,5.86,.120)
		elif house.id=="B2492":
			face(house,3,3.45)
			low()
			set_down("gas_pair",.55,.10,0.,height,[-.15,.15],Vector2(.9,.5))

func hang_on(key: String,x: float,y: float,z: float) -> void:
	gear.put(key,Transform3D(wall.basis,wall*Vector3(x,y,z)))

# 보도 가의 전봇대(N247 H090·N230). 서쪽을 보는 파란 표지와 가로등, 동쪽을 보는 현수막과 표지(N215 H225)
func silver_pole(height: Callable) -> void:
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	const AT := 93.7
	var k := floori(AT)
	var q := avenue.lane(k,-2).lerp(avenue.lane(k+1,-2),AT-k)
	var foot := Vector3(q.x,level(Vector2(q.x,q.z),height,{}),q.z)
	var east := avenue.lane(k+1,-2)-avenue.lane(k,-2)
	gear.put("mouth_pole_silver",Transform3D(toward(-east),foot))
	gear.put("mouth_pole_flags",Transform3D(toward(east),foot))
	for i in 3:
		feet.append(foot)
	# 전봇대 꼭대기에서 서쪽 연석으로 당긴 버팀줄 둘. 아래쪽은 굵은 노란 덮개를 씌웠다(N230 H180·H225, N226 H180).
	var west := (-east*Vector3(1,0,1)).normalized()
	for item: Array in [[3.75,7.9],[4.30,8.7]]:
		var flat := Vector2(foot.x,foot.z)+Vector2(west.x,west.z)*float(item[0])
		var peg := Vector3(flat.x,level(flat,height,known),flat.y)
		var top := foot+Vector3.UP*float(item[1])+west*.12
		var way := (top-peg).normalized()
		gear.wire(top,peg,0.,.014)
		gear.pipe([peg-way*.05,peg+way*2.05],.062,"d6a22b",false)
		gear.pipe([peg+way*2.05,peg+way*2.07],.050,"2b2822",false)
		marks.put("stain",peg,Vector3.UP,Vector2(.34,.34),.7,0.,Color("463f34"))
		feet.append(peg)

# 육교 동쪽 선로 쪽 보도. 차도와 같은 짙은 아스팔트다(N230 H315, N226 H270). 구운 바닥은 흙빛이라 얇은 면을 덮는다.
func rail_side_walk(height: Callable) -> void:
	const FROM := 72
	const ACROSS := [.17,.75,1.35,1.95,2.50]
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var levels := {}
	var count := 0
	var along := 0.
	for i in range(FROM,HareAvenue.OPEN.y):
		if i>FROM:
			along += avenue.lane(i-1,2).distance_to(avenue.lane(i,2))
		for d: float in ACROSS:
			var p := avenue.lane(i,2)+avenue.sides[i]*d
			tool.set_uv(Vector2(along,d))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(p.x,crown(Vector2(p.x,p.z),height,levels)+.012,p.z))
		if i>FROM:
			var wide := ACROSS.size()
			for k in wide-1:
				var a := (count-1)*wide+k
				for n: int in [a,a+1,a+wide,a+1,a+wide+1,a+wide]:
					tool.add_index(n)
		count += 1
	tool.generate_tangents()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = avenue.grain
	mat.albedo_color = Color("5f5f60")
	mat.roughness = .93
	mat.uv1_scale = Vector3(.5,.5,1.)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var node := MeshInstance3D.new()
	node.name = "RailSideWalk"
	node.mesh = tool.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 140.
	add_child(node)
