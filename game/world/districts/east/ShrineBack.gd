extends "res://world/districts/east/CornerEast.gd"
## 신사 뒷길. N022 사진의 갈라진 시멘트 길, 덤불이 덮은 비탈과 시멘트 옹벽, 흰 널벽 집을 옮겼다.
## 사진의 길은 북동쪽으로 오르지만 마을의 돌계단은 북서쪽으로 오르므로 길의 모양은 그대로 둔다. 신사는 손대지 않는다.
## 자리는 tools/world/shrine_back.py와 같다.
const BANK_LINE := [Vector2(303.30,250.35),Vector2(302.80,252.0),Vector2(302.35,253.8),Vector2(301.95,255.5),Vector2(301.60,257.0),Vector2(301.05,258.8)]
const BANK_BACK := [Vector2(305.95,249.0),Vector2(305.4,251.1),Vector2(304.8,253.2),Vector2(304.25,255.3),Vector2(303.65,257.4),Vector2(303.15,259.4)]
const BANK_TOP := [26.75,27.0,27.05,27.1,27.25,27.6]
const PATH_MID := [Vector2(302.55,250.55),Vector2(301.95,251.9),Vector2(301.45,253.2),Vector2(301.0,254.5),Vector2(300.65,255.7),Vector2(300.42,256.66)]
const END_LINE := [Vector2(346.6,258.25),Vector2(347.35,258.5),Vector2(347.95,259.3),Vector2(347.75,260.6),Vector2(347.35,262.2)]
const LITTER := ["8a7347","a08a58","6d5a38","75713f"]

func build_back(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 22
	gear = HareStreetProps.new()
	gear.name = "BackGear"
	add_child(gear)
	cracked_path()
	bank_wall()
	close("BackBank_")
	frame(Vector3(303.08,0,-259.77),Vector3(.276,0,.961))
	white_gable()
	close("BackGable_")
	# 붉은 함석집의 사거리 쪽 옆면
	frame(Vector3(348.75,0,-256.19),Vector3(-.007,0,1.))
	tin_side()
	close("BackSide_")
	wall = Transform3D.IDENTITY
	wall_end()
	under_steps()
	bamboo()
	thicket()
	finish_cards("BackLeaves",70.,{"5d7f3b":"leaf","76964c":"leaf","4b6b31":"leaf"})
	finish_tubes(tubes,8)
	gear.finish()
	close("BackSmall_")

func path_y(p: Vector2) -> float:
	var y: float = level_of.call(Vector2(p.x,-p.y))
	return y if is_finite(y) else 26.05

func cracked_path() -> void:
	var skin := gen("p_conc_rough",2.6,true,"c9c5b8")
	var cells := []
	var run := 0.
	for i in PATH_MID.size()-1:
		var a: Vector2 = PATH_MID[i]
		var c: Vector2 = PATH_MID[i+1]
		var u := (c-a).normalized()
		var n := Vector2(-u.y,u.x)
		var ya := path_y(a)+.045
		var yc := path_y(c)+.045
		var long := a.distance_to(c)
		cells.append([[Vector3(a.x-n.x*.98,ya,-a.y+n.y*.98),Vector3(c.x-n.x*.98,yc,-c.y+n.y*.98),Vector3(c.x+n.x*.98,yc,-c.y-n.y*.98),Vector3(a.x+n.x*.98,ya,-a.y-n.y*.98)],
			[Vector2(run,0),Vector2(run+long,0),Vector2(run+long,1.96),Vector2(run,1.96)]])
		run += long
		# 옹벽 밑의 물길과 서쪽 가장자리의 이끼 낀 턱
		span(Vector3(a.x-n.x*1.04,ya+.004,-a.y+n.y*1.04),Vector3(c.x-n.x*1.04,yc+.004,-c.y+n.y*1.04),.16,.012,"2e2f2a")
		span(Vector3(a.x-n.x*.92,ya-.02,-a.y+n.y*.92),Vector3(c.x-n.x*.92,yc-.02,-c.y+n.y*.92),.09,.12,"s#8a867b")
		span(Vector3(a.x+n.x*1.0,ya-.03,-a.y-n.y*1.0),Vector3(c.x+n.x*1.0,yc-.03,-c.y-n.y*1.0),.16,.14,"s#7b7768")
	sheet(cells,skin,"BackPath")
	# 갈라진 금
	for i in 9:
		var m: Vector2 = (PATH_MID[i%5] as Vector2).lerp(PATH_MID[i%5+1],dice.randf())+Vector2(dice.randf_range(-.6,.6),0)
		var way := Vector2.from_angle(dice.randf_range(-.5,.9))
		for k in 5:
			var next := m+way.rotated(dice.randf_range(-.6,.6))*.24
			span(Vector3(m.x,path_y(m)+.050,-m.y),Vector3(next.x,path_y(next)+.050,-next.y),.012,.004,"2b2924")
			m = next

func bank_wall() -> void:
	var skin := gen("p_bank_mortar",3.0,true)
	var low := BANK_LINE.map(func(p: Vector2) -> float: return 25.6 if p.y<256. else 26.0)
	strip_sheet(BANK_LINE,low,BANK_TOP,1.,.16,skin,"BackWall")
	for i in BANK_LINE.size()-1:
		var a: Vector2 = BANK_LINE[i]
		var c: Vector2 = BANK_LINE[i+1]
		span(Vector3(a.x+.10,BANK_TOP[i]+.02,-a.y),Vector3(c.x+.10,BANK_TOP[i+1]+.02,-c.y),.20,.05,"s#6f6d62")
		var b0: Vector2 = BANK_BACK[i]
		var b1: Vector2 = BANK_BACK[i+1]
		var y := minf(BANK_TOP[i],BANK_TOP[i+1])
		prism([a+Vector2(.05,0),a.lerp(b0,.5),c.lerp(b1,.5),c+Vector2(.05,0)],24.6,y-.02,"s#5a5638")
		prism([a.lerp(b0,.5),b0,b1,c.lerp(b1,.5)],24.6,y+.28,"s#55512f")
	# 흙 위에 쌓인 댓잎과 옹벽을 넘어 늘어진 풀
	for i in 1100:
		var t := dice.randf()*4.98
		var k := int(t)
		var deep := dice.randf_range(.03,.62)
		var p: Vector2 = (BANK_LINE[k] as Vector2).lerp(BANK_LINE[k+1],t-k).lerp((BANK_BACK[k] as Vector2).lerp(BANK_BACK[k+1],t-k),deep)
		var y: float = minf(BANK_TOP[k],BANK_TOP[k+1])+(.30 if deep>.5 else 0.)
		card(Vector3(p.x,y+dice.randf_range(0.,.03),-p.y),Vector3(.019,.105,.006)*dice.randf_range(.8,1.2),LITTER[i%4],Basis.from_euler(Vector3(PI*.5+dice.randf_range(-.35,.35),dice.randf()*TAU,0)))
	for i in 15:
		var t := dice.randf()*4.98
		var k := int(t)
		var p: Vector2 = (BANK_LINE[k] as Vector2).lerp(BANK_LINE[k+1],t-k)
		var y: float = lerpf(BANK_TOP[k],BANK_TOP[k+1],t-k)
		var long := dice.randf_range(.18,.55)
		for j in int(long*70.):
			var f := dice.randf()
			card(Vector3(p.x-.03-.05*dice.randf(),y+.07-long*f,-p.y+dice.randf_range(-.13,.13)*(1.-f*.6)),Vector3(.032,.060,.006),["5d7f3b","76964c","4b6b31"][j%3],Basis.from_euler(Vector3(dice.randf_range(-.5,.5),-PI*.5+dice.randf_range(-.8,.8),dice.randf_range(2.4,3.8))))
	# 돌계단 갈림길 밑으로 땅이 비치던 틈
	prism([Vector2(299.2,260.2),Vector2(300.4,259.0),Vector2(301.6,259.2),Vector2(302.9,262.2),Vector2(301.9,267.6),Vector2(299.2,267.6)],23.0,26.5,"s#55512f")

# 이층집 서쪽 박공. 흰 가로 널과 층 사이의 기와 눈썹지붕. x는 북쪽 끝에서 남쪽으로
func white_gable() -> void:
	const L := 11.58
	var boards := gen("p_wood_lap",2.2,true,"f4f2ea")
	sheet([[[Vector3(0,28.5,.10),Vector3(L,28.5,.10),Vector3(L,31.35,.10),Vector3(0,31.35,.10)],[Vector2(0,0),Vector2(L,0),Vector2(L,-2.85),Vector2(0,-2.85)]]],boards,"BackBoards")
	b(L*.5,29.9,.04,L,2.8,.08,"2#e6e3d8")
	b(L*.5,27.2,.04,L,2.7,.09,"2#d8d3c4")
	b(L*.5,26.35,.07,L,1.0,.10,"6#57463a")
	var turn := wall.basis*Basis(Vector3.RIGHT,.42)
	piece(wall*Vector3(L*.5,28.55,.42),Vector3(L+.3,.07,1.0),"4a3b30",turn)
	piece(wall*Vector3(L*.5,28.62,.42),Vector3(L+.3,.05,1.02),"43474b",turn)
	for i in 45:
		piece(wall*Vector3(-.12+i*.266,28.67,.42),Vector3(.075,.055,1.04),["3f4347","4b4f52","393d40"][(i*5)%3],turn)
	b(L*.5,28.86,.14,L+.3,.14,.16,"34383b")
	for x: float in [2.2,5.8,9.4]:
		tin_window(x,30.05,.10,1.45,.95)
	for x: float in [2.2,7.6]:
		grid_window(x,27.55,1.5,1.0,4,.10)
	for x: float in [0.05,L-.05]:
		b(x,28.8,.12,.12,5.3,.10,"e9e6dc")
	b(L*.5,31.38,.14,L,.14,.08,"cfcabd")

func tin_side() -> void:
	const L := 4.3
	b(L*.5,24.2,.05,L,4.4,.10,"6#5b5d5e")
	b(L*.5,27.0,.05,L,1.25,.10,"r#aeb2ae")
	piece(wall*Vector3(L*.5,26.38,.22),Vector3(L+.05,.05,.62),"6#7f8a90",wall.basis*Basis(Vector3.RIGHT,.24))
	b(L*.5,26.28,.52,L+.05,.10,.05,"4c4e50")
	tin_window(2.1,24.7,.10,1.3,.8)

# 동쪽 석축이 사거리 계단에서 꺾여 들어가는 끝
func wall_end() -> void:
	granite(END_LINE,[23.35,23.3,23.3,23.6,24.6],[25.12,25.15,25.2,25.55,26.2],-1.,.08,4,"BackEndStones")
	for i in END_LINE.size()-1:
		var top := [25.22,25.25,25.30,25.65,26.3]
		span(Vector3(END_LINE[i].x,top[i],-END_LINE[i].y),Vector3(END_LINE[i+1].x,top[i+1],-END_LINE[i+1].y),.30,.16,"s#a29e92")
	prism([Vector2(345.35,258.35),Vector2(346.6,258.5),Vector2(347.25,258.75),Vector2(347.85,259.35),Vector2(347.65,260.6),Vector2(347.25,262.2),Vector2(345.0,261.8)],21.4,25.10,"s#5a5638")
	prism([Vector2(347.0,258.2),Vector2(348.6,257.9),Vector2(348.9,259.0),Vector2(348.45,260.9),Vector2(347.5,260.9)],21.4,23.46,"s#87837a")

# 신사 위로 오르는 계단들과 비탈 사이로 바다가 비치던 틈. 걷는 바닥보다 낮은 흙으로 받친다.
func under_steps() -> void:
	const SOIL_TINT := "s#55512f"
	for item: Array in [[298.,304.6,287.4,290.6,35.3],[299.,304.6,284.4,287.5,34.4],[300.,304.2,282.4,284.5,33.6],[303.9,307.5,277.4,282.2,31.0],[297.6,298.9,256.9,260.2,25.6],[296.5,298.4,267.3,268.8,30.6]]:
		prism([Vector2(item[0],item[2]),Vector2(item[1],item[2]),Vector2(item[1],item[3]),Vector2(item[0],item[3])],item[4]-5.,item[4],SOIL_TINT)
	prism([Vector2(295.2,289.0),Vector2(297.6,290.6),Vector2(298.1,289.8),Vector2(295.8,288.2)],33.,37.8,SOIL_TINT)

# 비탈 위로 기울어 선 대숲
func bamboo() -> void:
	for i in 30:
		var t := dice.randf()*4.6
		var k := int(t)
		var foot: Vector2 = (BANK_LINE[k] as Vector2).lerp(BANK_LINE[k+1],t-k).lerp((BANK_BACK[k] as Vector2).lerp(BANK_BACK[k+1],t-k),dice.randf_range(.45,.8))
		var root := Vector3(foot.x,27.1,-foot.y)
		var tall := dice.randf_range(2.6,4.6)
		var lean := Vector3(dice.randf_range(-.75,.1),0,dice.randf_range(-.3,.3))
		var mid := root+Vector3.UP*tall*.6+lean*.3
		var tip := root+Vector3.UP*tall+lean
		span(root,mid,.032,.032,["7d9a4a","93a657","6a8a3e"][i%3])
		span(mid,tip,.02,.02,["7d9a4a","93a657","6a8a3e"][i%3])
		for j in 95:
			var f := dice.randf_range(.30,1.05)
			var p := (root.lerp(mid,f/.6) if f<.6 else mid.lerp(tip,(f-.6)/.4))+Vector3(dice.randf_range(-.42,.42),dice.randf_range(-.2,.15),dice.randf_range(-.42,.42))
			card(p,Vector3(.028,.17,.006),["6f9440","88a951","557a33","a3b862"][j%4],Basis.from_euler(Vector3(dice.randf_range(-2.0,-.7),dice.randf()*TAU,0)))

# 옹벽 위 덤불. 잔잎을 그린 잔가지 판(p_sprig)을 둥글게 두른다. 길 쪽으로는 옹벽 윗면을 넘지 않는다.
const SPRIGS := [["4a7038","5a8444","6b9450","3f6032"],["7aac4a","93c257","a9d266","689442"]]
var clumps: Array[Transform3D] = []
var sprigs := {}
func thicket() -> void:
	# 옹벽 선을 따라 잰 자리, 안쪽 깊이, 가운데 높이, 크기, 색(0 짙은 상록수, 1 둥근 철쭉)
	for q: Array in [[.25,.66,27.95,Vector3(.85,.95,.75),0],[.85,.80,28.35,Vector3(.95,1.35,.90),0],[1.30,.58,27.75,Vector3(.70,.75,.70),0],
		[1.95,.76,28.30,Vector3(.95,1.30,.95),0],[2.55,.36,27.52,Vector3(.60,.50,.62),1],[2.95,.72,28.15,Vector3(.90,1.15,.85),0],
		[3.55,.62,27.85,Vector3(.75,.85,.75),0],[4.05,.78,28.10,Vector3(.85,1.05,.80),0],[4.60,.60,27.90,Vector3(.70,.75,.65),1]]:
		var k := int(q[0])
		var t: float = q[0]-k
		var p := (BANK_LINE[k] as Vector2).lerp(BANK_LINE[k+1],t).lerp((BANK_BACK[k] as Vector2).lerp(BANK_BACK[k+1],t),q[1])
		var center := Vector3(p.x,q[2],-p.y)
		var extent: Vector3 = q[3]
		clumps.append(Transform3D(Basis.from_scale(extent*.60),center))
		for i in int(1500.*(extent.x*extent.y+extent.y*extent.z+extent.z*extent.x)/3.):
			var out := Vector3(dice.randfn(),dice.randfn()+.25,dice.randfn()).normalized()
			var rag := 1.+.13*sin(out.x*6.+center.z*3.)+.11*sin(out.z*8.+out.y*5.)
			var at := center+out*extent*rag*dice.randf_range(.62,1.0)
			var edge := (BANK_LINE[k] as Vector2).lerp(BANK_LINE[k+1],t).x+.05
			if at.x<edge or at.y<27.05:
				continue
			var turn := Basis.looking_at(-(out+Vector3(dice.randf_range(-.6,.6),dice.randf_range(-.2,.9),dice.randf_range(-.6,.6))).normalized(),Vector3(.01,1,.02))*Basis(Vector3.BACK,dice.randf()*TAU)
			var tint: String = SPRIGS[q[4]][dice.randi()%4]
			if not sprigs.has(tint):
				sprigs[tint] = []
			sprigs[tint].append(Transform3D(turn.scaled(Vector3.ONE*dice.randf_range(.75,1.25)),at))
	# 덤불 사이로 비스듬히 선 마른 대
	for i in 46:
		var t := dice.randf()*4.9
		var k := int(t)
		var p := (BANK_LINE[k] as Vector2).lerp(BANK_LINE[k+1],t-k).lerp((BANK_BACK[k] as Vector2).lerp(BANK_BACK[k+1],t-k),dice.randf_range(.35,.8))
		var root := Vector3(p.x,27.1,-p.y)
		span(root,root+Vector3(dice.randf_range(-.25,.3),dice.randf_range(.9,1.9),dice.randf_range(-.7,.7)),.011,.011,["a08a58","8a7347","b59f6c"][i%3])
	var ball := SphereMesh.new()
	ball.radius = 1.
	ball.height = 2.
	ball.radial_segments = 14
	ball.rings = 7
	var core := StandardMaterial3D.new()
	core.albedo_color = Color("131d0e")
	core.roughness = 1.
	ball.material = core
	scatter(ball,clumps,"BackThicketCore",GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var some: Array[Transform3D] = []
	for tint: String in sprigs:
		var items: Array[Transform3D] = []
		items.assign(sprigs[tint])
		scatter(sprig_mesh(tint),items,"BackThicket",GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		for i in range(0,items.size(),4):
			some.append(items[i])
	# 그림자는 네 가지에 하나만 드리운다.
	scatter(sprig_mesh("4a7038"),some,"BackThicketShade",GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)

func scatter(mesh: Mesh,items: Array[Transform3D],label: String,shadow: GeometryInstance3D.ShadowCastingSetting) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = items.size()
	for i in items.size():
		batch.set_instance_transform(i,items[i])
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = batch
	node.cast_shadow = shadow
	node.visibility_range_end = 70.
	add_child(node)

# 가운데가 바깥으로 살짝 접힌 잔가지 한 장. 법선을 덤불 바깥으로 모아 종이처럼 각지지 않게 한다.
func sprig_mesh(tint: String) -> Mesh:
	const HALF := .17
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.,1.]:
		for q: Vector2 in [Vector2(0,-1),Vector2(0,1),Vector2(1,1),Vector2(0,-1),Vector2(1,1),Vector2(1,-1)]:
			tool.set_normal(Vector3(q.x*s*.45,q.y*.3,1.).normalized())
			tool.set_uv(Vector2(.5+q.x*s*.5,.5-q.y*.5))
			tool.add_vertex(Vector3(q.x*s*HALF,q.y*HALF,-.05*q.x-.03*q.y*q.y))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = HarePictures.gen("p_sprig","Color")
	mat.albedo_color = Color(tint)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = .5
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.roughness = .85
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(mat)
	return tool.commit()
