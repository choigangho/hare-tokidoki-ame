extends "res://world/buildings/Shop.gd"
## 역 남서쪽 경계 밖의 B2416·B2412 지붕. 원래 네 모서리에 맞춰 지지대를 세운다.
func part_material(tint: String) -> Material:
	if tint.begins_with("rib_"):
		var tin := ShaderMaterial.new()
		tin.shader = preload("res://shaders/RibFascia.gdshader")
		tin.set_shader_parameter("tint",Color(tint.trim_prefix("rib_")))
		tin.set_shader_parameter("pitch",.17)
		tin.set_shader_parameter("under",false)
		return tin
	var skin := HareRowSkin.of(tint)
	return skin if skin else super.part_material(tint)

const POSTS := [Vector3(186.32,2.97,-22.5),Vector3(175.59,2.95,-10.61),Vector3(162.81,2.93,3.02),Vector3(155.28,2.88,10.46),
	Vector3(143.,2.94,21.),Vector3(130.,2.90,36.)]
const TREES := [
	["shrub",159.,2.82,35.,1.18,.72],
	["shrub",117.,2.96,26.,1.3,-.73],["kusu",120.,2.97,23.,1.15,-.61],
	["kaki",129.,3.05,15.,.98,.62],["kusu",137.,3.1,7.,1.03,2.61],
	["kusu",113.,2.88,28.,.91,1.09]]
const FRAME := "586764"
const TRIM := "8b9a94"
const BASE := "98948b"
const GREEN := "32625f"
const FRONT := Vector3(154.4,0,10.92)
const BACK := Vector3(157.25,0,12.12)
const END := Vector3(127.08,0,40.05)
const FAR := Vector3(129.07,0,42.11)

func support(low: Vector3,high: Vector3) -> void:
	piece((low+high)*.5,Vector3(.113,high.y-low.y,.113),FRAME)
	piece(low+Vector3.UP*.18,Vector3(.265,.44,.265),BASE)

func canopy(a: Vector3,b: Vector3,c: Vector3,d: Vector3,count: int,deck: float,roof: float) -> void:
	var along := a.direction_to(c)
	var normal := along.cross(Vector3.UP)
	for edge: Array in [[a,c],[b,d]]:
		var start: Vector3 = edge[0]
		var end: Vector3 = edge[1]
		span(start+Vector3.UP*roof,end+Vector3.UP*roof,.125,.241,GREEN)
		span(start+Vector3.UP*(roof+.138),end+Vector3.UP*(roof+.138),.148,.046,TRIM)
	for i in count+1:
		var t := lerpf(.024,.976,float(i)/count)
		var front := a.lerp(c,t)-normal*.22
		var rear := b.lerp(d,t)+normal*.18
		var up := Vector3.UP*(roof-.173)
		span(front+up,rear+up,.12,.148,FRAME)
		support(rear+Vector3.UP*(deck-.06),rear+up)
		span(rear+up-Vector3.UP*.89,rear.lerp(front,.39)+up,.066,.077,TRIM)
		if i%2==0:
			support(front+Vector3.UP*(deck-.06),front+up)
		if i<count:
			var next := b.lerp(d,lerpf(.024,.976,float(i+1)/count))+normal*.18
			for h: float in [.4,.97]:
				span(rear+Vector3.UP*(deck+h),next+Vector3.UP*(deck+h),.057,.058,TRIM)

func build(wood: Texture2D) -> void:
	timber = wood
	load_type()
	canopy(FRONT,BACK,END,FAR,12,3.07,5.8)
	var axis := FRONT.direction_to(END)
	var frame := Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	var origin := (FRONT+BACK)*.5+Vector3.UP*3.07
	var mid := origin+axis*20.14
	piece(mid-Vector3.UP*.338,Vector3(40.48,.676,2.78),BASE,frame)
	for i in 12:
		var place := mid+axis*((i-5.5)*3.19)
		piece(place+Vector3.UP*.005,Vector3(.064,.012,2.32),PAPER,frame)
		if i%3==0:
			piece(place+Vector3.UP*2.49,Vector3(1.21,.078,.2),PAPER,frame)
	var sign_at := origin+axis*22.2+frame.z*1.49+Vector3.UP*2.63
	piece(sign_at,Vector3(4.76,.73,.19),GREEN,frame)
	letter("駅 南 口　駐 輪 場",sign_at+frame.z*.101,.389,PAPER,atan2(frame.z.x,frame.z.z))
	var corner := Vector3(111.82,0,31.12)
	var last := Vector3(107.19,0,36.32)
	canopy(corner,Vector3(113.06,0,32.21),last,Vector3(108.43,0,37.54),2,3.,5.84)
	var bench := corner.lerp(last,.5)-frame.z*.92+Vector3.UP*3.
	piece(bench-Vector3.UP*.365,Vector3(6.91,.73,1.68),BASE,frame)
	for side: float in [-1.,1.]:
		var seat := bench+axis*side*1.57
		piece(seat+Vector3.UP*.44,Vector3(2.46,.104,.53),"946144",frame)
		for dx: float in [-.9,.9]:
			piece(seat+axis*dx+Vector3.UP*.2,Vector3(.148,.4,.38),FRAME,frame)
	sea_shop()
	corner_hall()
	shop_kerb()
	lane_houses()
	finish_parts()
	parked(origin,frame)

# 원경에서 자전거마다 따로 그리지 않도록 하나의 메시를 공유한다.
func parked(origin: Vector3,frame: Basis) -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var path := ProjectSettings.globalize_path("res://assets/props/SM_P_bicycle.glb").simplify_path()
	if doc.append_from_file(path,state)!=OK:
		push_error("[town] 역 남쪽 자전거 읽기 실패")
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = (state.get_meshes()[0] as GLTFMesh).mesh.get_mesh()
	var shades := {"P_tire":"353739","P_chrome":"9a9b97","P_bike_frame":"596e71","P_saddle":"423c39",
		"P_grip":"363839","P_basket":"787b78","P_rack":"898d8d","P_fender":"999e9a"}
	for i in batch.mesh.get_surface_count():
		var kind := batch.mesh.surface_get_material(i).resource_name
		batch.mesh.surface_set_material(i,part_material(shades.get(kind,TRIM)))
	var spaces := [25,27,28,31,32,33,36,37,39,42,43,44,46,47]
	batch.instance_count = spaces.size()
	for i in spaces.size():
		var slot: int = spaces[i]
		var at := origin+frame.x*(.22+slot*.814)+frame.z*(.18*sin(slot*4.3))
		var turn := PI*.5+.133*cos(slot*1.58)+(PI if slot%5==0 else 0.)
		batch.set_instance_transform(i,Transform3D(frame*Basis(Vector3.UP,turn),at))
	var bikes := MultiMeshInstance3D.new()
	bikes.multimesh = batch
	bikes.visibility_range_end = 92.
	add_child(bikes)

# B2417의 짧은 유리 전면 두 칸. 골목 끝 바다가 보이도록 측면에는 간판을 내밀지 않는다.
func sea_shop() -> void:
	var center := Vector3(165.795,2.8,3.505)
	var right := Vector3(-5.37,0,5.83).normalized()
	var face := right.cross(Vector3.UP)
	var frame := Basis(right,Vector3.UP,face)
	var turn := atan2(face.x,face.z)
	# B2417의 좁은 삼각형 필지 안에서 차양을 한 번 꺾는다.
	var cover := center+face*1.03
	piece(cover+Vector3.UP*3.93,Vector3(8.12,.18,2.56),"716558",frame)
	piece(cover+Vector3.UP*4.08+face*1.23,Vector3(8.22,.92,.155),"rib_d9cdd1",frame)
	for h: float in [3.60,4.56]:
		piece(cover+Vector3.UP*h+face*1.25,Vector3(8.26,.06,.20),"b7aa9f",frame)
	var end := center+right*3.99
	span(end+face*2.25+Vector3.UP*4.08,end-face*.81+Vector3.UP*4.08,.14,.92,"rib_d9cdd1")
	for x: float in [-3.88,3.76]:
		piece(center+right*x+face*2.19+Vector3.UP*1.94,Vector3(.092,4.01,.092),"d1c7b9",frame)
	piece(center+Vector3.UP*4.98-face*.83,Vector3(7.79,2.41,1.81),"siding_cdd2d1",frame)
	# N384. 옅은 비늘판을 붙인 3층 덩이와 왼쪽 위의 창 하나
	var attic := center-face*1.30+Vector3.UP*8.35
	piece(attic,Vector3(7.70,4.60,2.19),"siding_cdd2d1",frame)
	piece(attic+Vector3.UP*2.34,Vector3(7.84,.12,2.30),"8b8f8e",frame)
	piece(attic-right*2.55+face*1.10+Vector3.UP*.75,Vector3(1.75,1.08,.09),"8f9291",frame)
	for j in 2:
		piece(attic+right*(-2.97+j*.84)+face*(1.13+.02*j)+Vector3.UP*.75,Vector3(.80,.98,.05),"3c4449",frame)
	piece(center+Vector3.UP*3.21+face*.38,Vector3(7.79,.91,.32),"473323",frame)
	letter("浜 凪　鮮 魚 店",center+Vector3.UP*3.19+face*.57,.42,PAPER,turn,83.)
	for i in 21:
		var p := center+right*((i-10)*.352)+face*1.15+Vector3.UP*2.86
		var tint := "cfa94a" if i%2 else "a8452c"
		piece(p+Vector3.UP*.088,Vector3(.352,.078,1.21),tint,frame*Basis(Vector3.RIGHT,.19))
		piece(p+face*.591-Vector3.UP*.092,Vector3(.352,.19,.055),tint,frame)
		if i%2==0:
			piece(p-Vector3.UP*.37,Vector3(.249,.332,.25),"b33e22" if i%4 else "e5ac50",frame)
			piece(p-Vector3.UP*.56,Vector3(.156,.051,.156),FRAME,frame)
	for x: float in [-3.8,0.,3.8]:
		piece(center+right*x+Vector3.UP*1.61+face*.159,Vector3(.113,3.13,.21),GREEN,frame)
	for i in 3:
		piece(center-right*1.742+Vector3.UP*(.06+i*.094)+face*(.83-i*.323),Vector3(2.13,.123+i*.21,.348),BASE,frame)
	for i in 6:
		var p := center-right*(.46+.518*i)+face*.761+Vector3.UP*2.287
		piece(p,Vector3(.491,.812,.025),"426f7e",frame)
		letter(["海","の","幸","・","浜","凪"][i],p+face*.024,.325,PAPER,turn,55.)
	var table := center+right*1.76+face*.58
	piece(table+Vector3.UP*.744,Vector3(2.87,.115,.693),TRIM,frame)
	for dx: float in [-1.21,1.21]:
		piece(table+right*dx+Vector3.UP*.312,Vector3(.131,.839,.581),FRAME,frame)
	for j in 4:
		var box := table+right*(j-.5*3.)*.687+Vector3.UP*.903
		piece(box,Vector3(.625,.228,.53),PAPER,frame)
		piece(box+Vector3.UP*.112,Vector3(.654,.046,.556),"f7f3e4",frame)
		piece(box+face*.268,Vector3(.301,.078,.013),"4a757f",frame)

# N382. 차도와 옆길이 만나는 모서리를 비스듬히 잘라 낸다. 뒤쪽 깊이는 추정.
const HALL := [Vector3(156.84,2.65,13.65),Vector3(145.93,2.65,24.93),
	Vector3(152.28,2.65,31.08),Vector3(160.82,2.65,21.86),Vector3(159.24,2.65,13.53)]
const LIMESTONE := "b7aa96"
const CORNICE := "dfd2bc"

func corner_hall() -> void:
	var up := Vector3.UP
	var roof := SurfaceTool.new()
	roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in HALL.size():
		var a: Vector3 = HALL[i]
		var b: Vector3 = HALL[(i+1)%HALL.size()]
		var axis := a.direction_to(b)
		var face := axis.cross(up)
		var frame := Basis(axis,up,face)
		span(a+up*6.16,b+up*6.16,.26,12.52,LIMESTONE)
		for h: float in [.58,4.12,7.04,9.78,12.03,12.46]:
			var top := h>12.
			span(a+up*h,b+up*h,.57 if top else .35,.22 if top else .088,CORNICE)
		for point: Vector3 in [a,b,Vector3(154.,2.65,21.)]:
			roof.add_vertex(point+up*12.39)
		var count := maxi(1,roundi(a.distance_to(b)/2.65))
		for j in count:
			var place := a.lerp(b,(j+.5)/count)
			var width := minf(1.69,a.distance_to(b)/count-.68)
			for level in 4:
				var p := place+up*(2.1+2.9*level)
				var w := .94 if i==4 else width
				piece(p+face*.145,Vector3(w+.23,1.93,.09),"857c71",frame)
				piece(p+face*.205,Vector3(w,1.77,.06),"474949",frame)
				piece(p+face*.25,Vector3(.048,1.79,.056),"928d83",frame)
				piece(p+face*.25+up*.38,Vector3(w,.059,.05),"b4a99a",frame)
				piece(p+face*.21-up,Vector3(w+.34,.119,.28),CORNICE,frame)
			if i==0 or i==3:
				piece(a.lerp(b,float(j)/count)+face*.19+up*6.12,Vector3(.28,11.92,.22),"cebea7",frame)
	roof.generate_normals()
	var cap := MeshInstance3D.new()
	cap.mesh = roof.commit()
	var finish := StandardMaterial3D.new()
	finish.cull_mode = BaseMaterial3D.CULL_DISABLED
	finish.albedo_color = Color("948e86")
	cap.material_override = finish
	add_child(cap)
	var along: Vector3 = HALL[0].direction_to(HALL[1])
	var front := along.cross(up)
	var axes := Basis(along,up,front)
	for h: float in [6.36,10.77]:
		span(HALL[0]+along*.48+up*h,HALL[0]+along*.48+front*.88+up*h,.095,.119,FRAME)
	var sign_at: Vector3 = HALL[0]+along*.48+front*.91+up*8.74
	var board := Basis(Vector3.UP,-2.94)
	piece(sign_at,Vector3(.91,5.86,.44),"ede3d2",board)
	for i in 4:
		letter(["潮","見","信","金"][i],sign_at+board.z*.256+up*(1.58-i*1.03),.73,"863e38",-2.94)
	piece(HALL[0]+along*9.6-front*2.46+up*13.46,Vector3(3.29,2.44,3.57),"d4d2c7",axes)
	var trim := FRONT+up*6.
	span(trim,END+up*6.,.151,.81,"d3bfad")
	for j in 159:
		piece(trim.lerp(END+up*6.,j/159.)+front*.091,Vector3(.032,.8,.037),"baa99a",axes)
	span(trim,Vector3(157.97,6.,11.35),.17,.81,"d3bfad")

# 역 남쪽 보행 격자가 끝나는 곳부터 N382 모퉁이와 항구 쪽 지선까지.
const WALK_AREA := Rect2(149.,-14.,28.,33.)
const LANE_FROM := Vector2(159.83,3.61)
const LANE_TO := Vector2(163.78,17.64)
const WALK_ROUTE := [Vector3(178.,0,-19.),Vector3(176.,0,-13.),Vector3(167.,0,-4.),Vector3(160.,0,3.),
	Vector3(162.,0,9.),Vector3(163.65,0,17.)]

static func edge_height(at: Vector2) -> float:
	var cross := at.x+at.y
	var lane := Geometry2D.get_closest_point_to_segment(at,LANE_FROM,LANE_TO)
	if at.distance_squared_to(lane)<1.38*1.38:
		return 2.93-.027*maxf(0.,at.y-4.)
	if cross>154.1 and cross<165.22 and at.x-at.y>143.:
		return 2.92+.035*clampf(absf(at.x-157.)/16.,0.,1.)
	return -INF

# 생선가게 차양 기둥 둘(sea_shop)
const SEA_POSTS := [Vector3(166.813,2.94,-0.833),Vector3(161.637,2.94,4.787)]
const KERB_A := Vector2(162.89,2.31)
const KERB_B := Vector2(175.45,-11.02)

static func by_kerb(at: Vector2) -> bool:
	var near := Geometry2D.get_closest_point_to_segment(at,KERB_A,KERB_B)
	return at.distance_squared_to(near)<.105

func shop_kerb() -> void:
	# 역 앞 두 골목 사이. 끝의 전봇대는 기존 해안선 전선에 연결한다.
	var a := Vector3(KERB_A.x,2.94,KERB_A.y)
	var b := Vector3(KERB_B.x,2.96,KERB_B.y)
	# 난간과 판석, 물받이는 StationWalks.corner_side() 가 놓는다.
	for k in 30:
		span(a.lerp(b,k/30.),a.lerp(b,(k+.982)/30.),.22,.237,["8f8b84","99958d","87847e"][(k*7)%3])
	var hub: Vector3 = POSTS[2]+Vector3.UP*6.42
	piece(hub+Vector3(.24,0,0),Vector3(.29,.55,.35),"7c7c73")
	for j in 3:
		var center := hub+Vector3(-.14+j*.14,-.58-j*.57,-.18)
		var radius := .248+.05*sin(j)
		for k in 18:
			var t := TAU*k/18.
			var start := center+Vector3(cos(t),sin(t),0)*radius
			var end := center+Vector3(cos(t+TAU/18.),sin(t+TAU/18.),0)*radius
			span(start,end,.023,.025,"292929")

# 사진에서 보이는 지선 왼쪽 외벽. 후면 깊이와 옥상은 추정이다.
func lane_houses() -> void:
	var along := Vector3(.355,0,.935).normalized()
	var face := along.cross(Vector3.UP)
	var frame := Basis(along,Vector3.UP,face)
	for i in 4:
		# 17~23m 사이의 가로 지선을 가리지 않는다.
		var start := Vector3(163.94,2.41,7.02) if i<2 else Vector3(170.46,2.41,22.79)
		var place := start+along*(2.51+(i%2)*5.1)
		var levels := 3 if i==0 else 2
		var h := levels*2.87
		piece(place-face*2.03+Vector3.UP*(h*.5-.09),Vector3(5.08,h+.35,4.06),["a49c8d","dbd2ba","998171","bcc1b5"][i],frame)
		piece(place-face*1.97+Vector3.UP*(h+.113),Vector3(5.13,.18,4.39),"686760",frame)
		for level in levels:
			var sill := place+Vector3.UP*(level*2.87+.89)
			for side: float in [-1.,1.]:
				var p := sill+along*side*1.12
				piece(p+Vector3.UP*.71+face*.066,Vector3(1.72,1.38,.11),"46474a",frame)
				piece(p+Vector3.UP*.71+face*.135,Vector3(.055,1.42,.037),"aba998",frame)
				piece(p+face*.13,Vector3(1.93,.102,.28),"736f63",frame)
		piece(place+Vector3.UP*2.55+face*.31,Vector3(4.85,.17,.75),"625748",frame)
