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

const POSTS := [Vector3(186.32,2.97,-22.5),Vector3(175.59,2.95,-10.61),Vector3(162.81,2.93,3.02),Vector3(158.72,2.99,11.18),
	Vector3(143.42,2.98,22.94),Vector3(130.21,2.95,36.6)]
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
	var axis := (END-FRONT).normalized()
	var frame := Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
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
	sea_posts()
	bank_walk()
	shop_kerb()
	lane_houses()
	finish_parts()
	parked(ARCADE+Vector3(.719,.13,.695)*1.45,Basis(ALONG,Vector3.UP,ALONG.cross(Vector3.UP)))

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

# B2417 생선가게는 SeaCorner.gd 가 짓는다. 처마 기둥만 보행 검사와 같은 자리에 세운다.
func sea_posts() -> void:
	for post: Vector3 in SEA_POSTS:
		piece(Vector3(post.x,4.74,post.z),Vector3(.092,4.01,.092),"d1c7b9",Basis(Vector3.UP,.82))
		piece(Vector3(post.x,3.00,post.z),Vector3(.17,.24,.17),"9b938a",Basis(Vector3.UP,.82))

# 모퉁이 은행은 CornerBank.gd 가 짓는다. 여기서는 그 앞 보도와 분홍 골판 처마(N382)를 맡는다.
const ARCADE := Vector3(155.63,2.90,11.10)
const ALONG := Vector3(-.695,0,.719)
const COVER := 38.
# 골목 쪽 끝 기둥(N402 H225). 세모 화단의 뾰족한 끝에 선다.
const LANE_POST := Vector3(158.66,2.90,10.12)
const PINK := "rib_d3cbd4"
const PALE_IRON := "d3c8c0"

func bank_walk() -> void:
	var up := Vector3.UP
	var face := ALONG.cross(up)
	var frame := Basis(ALONG,up,face)
	var line := func(x: float,y: float,z: float) -> Vector3: return ARCADE+ALONG*x+up*y+face*z
	# 보도와 연석, 갈색 난간
	piece(line.call(COVER*.5-.9,-.02,-1.02),Vector3(COVER+1.8,.20,3.35),BASE,frame)
	for k in 38:
		piece(line.call(-.4+k*1.,-.02,.75),Vector3(.985,.26,.20),["8f8b84","99958d","87847e"][(k*7)%3],frame)
	# 연석에 붙은 콘크리트 물받이(N400 H135)
	for k in 38:
		piece(line.call(-.4+k*1.,.030,1.06),Vector3(.985,.05,.42),["85827b","7f7c75","8a877f"][(k*5)%3],frame)
	for k in 13:
		var x := .6+k*2.9
		piece(line.call(x,.50,.52),Vector3(.075,.90,.075),"2b2d30",frame)
		if k<12:
			for h: float in [.48,.86]:
				piece(line.call(x+1.45,h,.52),Vector3(2.9,.05,.05),"2b2d30",frame)
	# 처마 천장과 가로보, 형광등
	piece(line.call(COVER*.5,3.16,-1.28),Vector3(COVER,.10,2.62),"rib_93868c",frame)
	for k in 10:
		var x := .12+4.1*k
		piece(line.call(x,3.05,-1.28),Vector3(.09,.14,2.60),PALE_IRON,frame)
		piece(line.call(x,1.50,-.12),Vector3(.105,3.10,.105),PALE_IRON,frame)
		piece(line.call(x,.12,-.12),Vector3(.20,.20,.20),"9b938a",frame)
		piece(line.call(x+2.05,3.05,-1.35),Vector3(1.25,.07,.17),"efece2",frame)
	piece(line.call(COVER*.5,3.33,.0),Vector3(COVER,.80,.14),PINK,frame)
	for h: float in [2.92,3.75]:
		piece(line.call(COVER*.5,h,.0),Vector3(COVER+.06,.07,.19),"b7aa9f",frame)
	# 모퉁이를 돌아 깎인 면 앞까지
	var turn := ARCADE.direction_to(LANE_POST)
	var wrap := Basis(turn,up,turn.cross(up))
	var long := ARCADE.distance_to(LANE_POST)
	var mid := ARCADE+turn*long*.5
	piece(mid+up*3.33,Vector3(long+.06,.80,.14),PINK,wrap)
	for h: float in [2.92,3.75]:
		piece(mid+up*h,Vector3(long+.12,.07,.19),"b7aa9f",wrap)
	# 끝 기둥. 처마 위까지 솟고 밑동에 굵은 소매를 끼웠다.
	piece(LANE_POST+up*2.05,Vector3(.115,4.1,.115),PALE_IRON,wrap)
	piece(LANE_POST+up*.62,Vector3(.155,1.25,.155),"c9c6c2",wrap)
	# 차도로 팔을 뻗은 초록 가로등
	var foot: Vector3 = line.call(1.7,0.,.95)
	piece(foot+up*4.2,Vector3(.13,8.5,.13),"3d616e",frame)
	piece(foot+up*.35,Vector3(.21,.80,.21),"3d616e",frame)
	span(foot+up*8.35,foot+up*8.85+face*1.9,.075,.075,"3d616e")
	piece(foot+up*8.86+face*2.15,Vector3(.34,.20,.74),"5a635f",frame)
	piece(foot+up*8.75+face*2.17,Vector3(.24,.05,.56),"d9d6c8",frame)

	guide_sign(line.call(10.,.10,.62))

## 은행 끝에서 차도 위로 팔을 뻗은 파란 길 안내판(N389 H180·H225). 실제 땅 이름은 쓰지 않는다.
func guide_sign(foot: Vector3) -> void:
	const POLE := "3d616e"
	const BLUE := "1f4f9e"
	const WHITE := "e6e8e8"
	const RIM := "b9bdc0"
	var up := Vector3.UP
	var frame := Basis(ALONG.cross(up),up,-ALONG)
	var spot := func(x: float,y: float,z: float) -> Vector3: return foot+frame*Vector3(x,y,z)
	piece(spot.call(0.,3.45,0.),Vector3(.21,6.9,.21),POLE,frame)
	piece(spot.call(0.,.32,0.),Vector3(.30,.64,.30),POLE,frame)
	piece(spot.call(0.,6.93,0.),Vector3(.24,.06,.24),POLE,frame)
	for y: float in [6.70,4.98]:
		piece(spot.call(1.75,y,0.),Vector3(3.4,.13,.13),POLE,frame)
	for x: float in [1.65,3.15]:
		piece(spot.call(x,5.95,.07),Vector3(.07,2.6,.07),RIM,frame)
	const MID := 2.40
	piece(spot.call(MID,6.42,.13),Vector3(2.50,1.94,.05),RIM,frame)
	piece(spot.call(MID,6.60,.16),Vector3(2.46,1.54,.02),BLUE,frame)
	piece(spot.call(MID,5.64,.16),Vector3(2.46,.34,.02),WHITE,frame)
	piece(spot.call(MID,4.98,.13),Vector3(2.50,.66,.05),RIM,frame)
	piece(spot.call(MID,4.98,.16),Vector3(2.46,.62,.02),WHITE,frame)
	# 곧은 길 화살과 가로지르는 길
	piece(spot.call(MID,6.50,.175),Vector3(.10,.56,.012),WHITE,frame)
	piece(spot.call(MID,6.30,.175),Vector3(2.10,.10,.012),WHITE,frame)
	for side: float in [-1.,1.]:
		piece(spot.call(MID+side*.055,6.74,.176),Vector3(.055,.19,.012),WHITE,frame*Basis(Vector3.BACK,side*.62))
	# 버스 그림, 오른쪽 화살, 주차 표시
	piece(spot.call(MID-.92,5.02,.175),Vector3(.36,.32,.012),BLUE,frame)
	piece(spot.call(MID-.92,5.07,.182),Vector3(.27,.13,.008),WHITE,frame)
	for side: float in [-1.,1.]:
		piece(spot.call(MID-.92+side*.10,4.92,.182),Vector3(.05,.05,.008),WHITE,frame)
		piece(spot.call(MID+1.04,4.98+side*.055,.176),Vector3(.20,.055,.012),BLUE,frame*Basis(Vector3.BACK,-side*.72))
	piece(spot.call(MID+.90,4.98,.175),Vector3(.38,.055,.012),BLUE,frame)
	piece(spot.call(MID+1.02,5.64,.175),Vector3(.27,.27,.012),BLUE,frame)
	piece(spot.call(MID-1.06,5.62,.175),Vector3(.045,.20,.012),BLUE,frame)
	for side: float in [-1.,1.]:
		piece(spot.call(MID-1.06+side*.04,5.70,.176),Vector3(.04,.13,.012),BLUE,frame*Basis(Vector3.BACK,side*.72))
	var before := typeface
	typeface = HareFonts.of(HareFonts.GOTHIC)
	var turn := atan2(frame.z.x,frame.z.z)
	letter("海 岸 通 り",spot.call(MID,7.21,.185),.23,"f2f4f4",turn,90.)
	letter("Kaigan-dori",spot.call(MID,7.04,.185),.12,"f2f4f4",turn,90.)
	letter("この先100m",spot.call(MID,6.02,.185),.22,"f2f4f4",turn,90.)
	letter("駅前港沿い駐車場",spot.call(MID-.06,5.64,.185),.20,"274f92",turn,90.)
	letter("P",spot.call(MID+1.02,5.64,.190),.24,"f2f4f4",turn,90.)
	letter("駅 前",spot.call(MID+.02,5.07,.185),.27,"274f92",turn,90.)
	letter("Station",spot.call(MID+.02,4.81,.185),.13,"274f92",turn,90.)
	typeface = before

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

# 생선가게 차양 기둥 둘(sea_posts)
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
	# 앞의 두 집 자리는 SeaCorner.gd 의 비늘판 3층집이 대신한다.
	for i in range(2,4):
		# 17~23m 사이의 가로 지선을 가리지 않는다.
		var start := Vector3(163.94,2.41,7.02) if i<2 else Vector3(170.46,2.41,22.79)
		var place := start+along*(2.51+(i%2)*5.1)
		var levels := 2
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
