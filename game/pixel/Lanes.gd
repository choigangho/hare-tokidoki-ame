extends RefCounted
## 상점가에 딸린 길: 뒷골목, 샛길, 나무 울타리 마당, 육교, 철길 쪽 큰길. 자리는 본편 상점가를 따른다(본편 Arcade.gd 의 길 방향 좌표와 x 가 거의 같다).
## 좌표는 세계 좌표 그대로다. x 는 동쪽, z 는 남쪽. 큰길은 z -3.4 ~ 4.2.
const NORTH := -3.4
const SOUTH := 4.2
const ROAD := [-23.7,-15.3]      # 철길 쪽 큰길(가게 쪽 끝은 보도)
const WALL := -32.               # 철길 너머 석축
const TOP := 6.29                # 육교 바닥과 석축 위의 높이. 본편 윗길에 맞춘다
const FAR := -41.6               # 마을 뼈대에서 다리가 윗길에 닿는 z
const STAIR := [-14.65,-11.9]    # 육교 계단의 서쪽과 동쪽
const FOOT := -5.0               # 계단이 시작하는 z
const RISE := .17
const RUN := .29
const STEPS := 37
const LOW := -.80                # 뒷골목이 바다 쪽에서 내려앉은 깊이
const YARD := [31.2,45.2]
const LANE2 := [45.4,48.5]       # 샛길 2
# 뒷골목 아래쪽은 이 점을 축으로 남서쪽으로 틀어 있다. 그 안의 자리는 틀기 전의 좌표로 적는다(z 18.4 ~ 50.3)
const HINGE := Vector3(-18.6,0,18.4)
const LEAN := -.1445
const INNER := [-20.2,-17.0]     # 뒷골목 아래쪽의 서쪽 벽과 동쪽 벽
const SHORE := -1.10             # 바닷가 길의 높이
# 밟을 자리: 서, 동, 북, 남, 북쪽 끝의 높이, 남쪽 끝의 높이. 이웃한 것끼리 조금 겹친다.
const WAYS := [
	[-15.85,-14.95,-15.6,-2.8,0.,0.],[-14.75,-10.3,-4.75,-2.8,0.,0.],      # 육교 옆길과 계단 앞(계단 동쪽은 자전거를 세워 막힌다)
	[-14.4,-12.15,-15.78,-4.7,TOP,0.],[-14.4,-12.15,-32.6,-15.6,TOP,TOP],[-18.7,-8.3,-35.2,-32.4,TOP,TOP],      # 계단, 다리, 석축 위 터
	[-46.,55.6,-17.3,-15.5,0.,0.],      # 보도
	[27.4,29.6,-15.7,-2.8,0.,0.],[45.8,48.1,-15.7,-2.8,0.,0.],      # 샛길 둘
	[-20.2,-17.,3.6,17.3,0.,0.],[-20.2,-17.,17.1,18.7,0.,LOW],      # 뒷골목
	[25.65,26.95,3.6,15.0,0.,0.],[25.65,32.2,11.9,15.0,0.,0.],      # 좁은 골목과 골동품집 뒤
	[37.1,39.9,3.6,5.6,0.,0.],[31.6,44.8,5.0,14.6,0.,0.]]      # 마당 문과 마당
const WAYS_LOW := [[-19.85,-17.35,18.3,45.,LOW,LOW],[-19.85,-17.35,44.8,50.2,LOW,SHORE]]      # 뒷골목 아래쪽(틀기 전 좌표)
# 자판으로 걸어 보는 길(shoot.py walk lanes). 끊긴 토막마다 [시작 높이, 점 …]
const ROUTES := [
	[0.,Vector2(-13.3,0.),Vector2(-13.3,-4.),Vector2(-13.3,-9.),Vector2(-13.3,-15.5),Vector2(-13.3,-30.),Vector2(-13.3,-33.6),Vector2(-9.5,-34.),Vector2(-13.3,-33.6),Vector2(-13.3,-20.),Vector2(-13.3,-4.),Vector2(-13.3,0.)],
	[0.,Vector2(-15.4,-2.),Vector2(-15.4,-15.),Vector2(-15.4,-16.4),Vector2(28.5,-16.4),Vector2(28.5,-10.),Vector2(28.5,0.),Vector2(46.9,0.),Vector2(46.9,-15.6),Vector2(50.,-16.5),Vector2(-40.,-16.5)],
	[0.,Vector2(-19.4,1.),Vector2(-19.4,16.),Vector2(-19.1,19.6),Vector2(-20.4,31.),Vector2(-22.,42.),Vector2(-23.,49.),Vector2(-22.,42.),Vector2(-20.4,31.),Vector2(-18.1,19.6),Vector2(-17.7,15.4),Vector2(-18.6,1.)],
	[0.,Vector2(26.3,1.),Vector2(26.3,13.),Vector2(31.,13.6),Vector2(33.4,13.6),Vector2(33.6,11.4),Vector2(37.,10.),Vector2(38.5,6.),Vector2(38.5,1.)]]
# 마을 뼈대에서는 다리가 윗길에 닿고 보도가 조금 북쪽에 있다
func routes() -> Array:
	if not town.village:
		return ROUTES
	return ROUTES.map(func(r: Array) -> Array:
		return r.filter(func(p: Variant) -> bool: return p is float or p.x!=-9.5).map(func(p: Variant) -> Variant:
			return p if p is float or p.y>-16. else Vector2(clampf(p.x,-34.,46.9),-24. if p.y>-17. else -42.6 if p.y<-33. else p.y)))
# 막힌 자리(서, 동, 북, 남, 높이 하나). 그 높이에 있을 때만 막는다
var blocks: Array = []
var ways: Array = WAYS
var blocks_low: Array = []      # 틀기 전 좌표
var held := []
var calm := false      # 한적한 길(--quiet)에서는 다리의 윗부분을 QuietBridge.gd 가 짓는다
var town: Control
var dice := RandomNumberGenerator.new()
var sway: Array[ShaderMaterial] = []

func at_foot(p: Vector3) -> float: return p.y-1.6

func height(w: Array,z: float) -> float:
	return lerpf(w[4],w[5],clampf((z-w[2])/(w[3]-w[2]),0.,1.))

# 지금 발 높이에서 가장 가까운 자리. 없으면 빈칸
func under(p: Vector3) -> Array:
	var best := []
	var least := .5
	for k in 2:
		var q := p if k==0 else unlean(p)
		for w: Array in [ways,WAYS_LOW][k]:
			if q.x>=w[0] and q.x<=w[1] and q.z>=w[2] and q.z<=w[3]:
				var h := height(w,q.z)
				if absf(h-at_foot(p))<least:
					least = absf(h-at_foot(p))
					best = [h]
	return best

func unlean(p: Vector3) -> Vector3: return HINGE+(p-HINGE).rotated(Vector3.UP,-LEAN)

# 뒷골목 아래쪽에 짓는 동안 무대를 튼 자리로 바꾼다
func lean_in() -> void:
	held = [town.stage,town.bins,blocks]
	var node := Node3D.new()
	node.transform = Transform3D(Basis.IDENTITY,HINGE)*Transform3D(Basis(Vector3.UP,LEAN),Vector3.ZERO)*Transform3D(Basis.IDENTITY,-HINGE)
	town.stage.add_child(node)
	town.stage = node
	town.bins = {}
	blocks = blocks_low

func lean_out() -> void:
	town.pack()
	town.stage = held[0]
	town.bins = held[1]
	blocks = held[2]

func stand(p: Vector3) -> float:
	var w := under(p)
	return w[0] if w else 0.

func blocked(p: Vector3) -> bool:
	for b: Array in blocks:
		if p.x>b[0] and p.x<b[1] and p.z>b[2] and p.z<b[3] and absf(b[4]-at_foot(p))<1.:
			return true
	var q := unlean(p)
	for b: Array in blocks_low:
		if q.x>b[0] and q.x<b[1] and q.z>b[2] and q.z<b[3] and absf(b[4]-at_foot(p))<1.:
			return true
	return false

func open(p: Vector3) -> bool: return not blocked(p) and not under(p).is_empty()

func build(owner_in: Control) -> void:
	town = owner_in
	dice.seed = 77
	if not town.village:      # 마을 뼈대가 있으면 철길 쪽은 뼈대가 깐다
		road()
		rails()
	else:
		ways = WAYS.filter(func(w: Array) -> bool: return w[0]!=-46. and w[2]!=-35.2 and w[2]!=-32.6)+[[-14.4,-12.15,FAR-.5,-15.6,TOP,TOP]]
		calm = load("res://pixel/Quiet.gd").on()
		if calm:
			var wide: GDScript = load("res://pixel/QuietBridge.gd")
			ways = ways.filter(func(w: Array) -> bool: return w[2]!=FAR-.5).map(func(w: Array) -> Array: return w if w[0]!=-15.85 else [w[0],w[1],-10.3,w[3],w[4],w[5]])+wide.ways_()      # 육교 옆길의 안쪽은 QuietUnder.gd 가 깐다
			blocks.append_array(wide.blocks_())
		for i in ways.size():      # 샛길 둘은 z -10 부터 뼈대의 비탈을 밟는다
			if ways[i][2]==-15.7:
				ways[i] = [ways[i][0],ways[i][1],-10.1,ways[i][3],0.,0.]
		for x: float in [27.,30.,45.4,48.5]:
			blocks.append([x-.2,x+.2,-15.3,-9.8,0.])
	bridge()
	side_lane(27.,30.,0)
	side_lane(LANE2[0],LANE2[1],1)
	back_lane()
	slim_lane()
	yard()
	behind()
	if not town.village:
		crossing()
	load("res://pixel/Clutter.gd").new(town,self).fill()
	load("res://pixel/Doors.gd").new(town,self).fill()

# --- 재료 -----------------------------------------------------------------

# 젖은 바닥 한 장. 큰길과 같은 셰이더를 쓴다
func wet(title: String,at: Vector3,size_in: Vector2,shift := Vector2.ZERO) -> void:
	if title not in town.skins:
		town.skin(title,"wet")
		var w: Image = town.raw(title+"_wet")
		w.generate_mipmaps()
		town.skin(title).set_shader_parameter("wet",ImageTexture.create_from_image(w))
		town.skin(title).set_shader_parameter("mirror",town.below.get_texture())
		town.mirrors.append(title)
	town.face(title,at,Vector3.RIGHT,Vector3.BACK,size_in,shift)

func ground(title: String,x0: float,x1: float,z0: float,z1: float,y: float) -> void:
	town.face(title,Vector3(x0,y,z0),Vector3.RIGHT,Vector3.BACK,Vector2(x1-x0,z1-z0),Vector2(x0,z0))

# 세워 둔 담. a 에서 b 로 가는 선의 왼쪽(밖)과 오른쪽을 다 덮는다
func screen(title: String,a: Vector2,b: Vector2,y0: float,high: float,thick := .12,cap := "hu_post") -> void:
	var d := (b-a).normalized()
	var r := Vector3(d.x,0,d.y)
	var o := Vector3(-d.y,0,d.x)*thick*.5
	var s := Vector2(a.distance_to(b),high)
	var p := Vector3(a.x,y0+high,a.y)
	var q := Vector3(b.x,y0+high,b.y)
	town.face(title,p+o,r,Vector3.DOWN,s)
	town.face(title,q-o,-r,Vector3.DOWN,s)
	town.face(title,p-o,o.normalized(),Vector3.DOWN,Vector2(thick,high))
	town.face(title,q+o,-o.normalized(),Vector3.DOWN,Vector2(thick,high))
	if cap!="":
		var c := o*1.5
		town.face(cap,p-c+Vector3.UP*.03,r,o.normalized(),Vector2(s.x,thick*1.5))
		town.face(cap,p+c+Vector3.UP*.03,r,Vector3.DOWN,Vector2(s.x,.05))
		town.face(cap,q-c+Vector3.UP*.03,-r,Vector3.DOWN,Vector2(s.x,.05))

func bar(title: String,p: Vector3,q: Vector3,w: float) -> void:
	var y := (q-p).normalized()
	var x := Vector3.UP.cross(y) if absf(y.y)<.95 else Vector3.RIGHT
	x = x.normalized()
	var n := x.cross(y).normalized()
	for k: Array in [[x,n],[-n,x],[-x,-n],[n,-x]]:
		town.face(title,q+(k[1]-k[0])*w*.5,k[0],-y,Vector2(w,p.distance_to(q)))

func post(title: String,at: Vector3,high: float,w: float) -> void:
	town.crate(title,title,at,w,0.,true,Vector2(w,high))

# 여느 집 한 채. 가게가 아니라 골목 안쪽과 길 건너를 메우는 살림집이다.
# spec 과 decor 의 뜻은 Hull.gd 와 같고, 앞면(F)에 다는 것은 fronts 에 [그림, x, 아래 높이, 두께]
func house(at: Vector3,turn_in: float,spec: Dictionary,decor := [],fronts := []) -> Node3D:
	var node := Node3D.new()
	node.position = at
	node.rotation.y = turn_in
	town.stage.add_child(node)
	var was: Array = [town.stage,town.bins]
	town.stage = node
	town.bins = {}
	var hull = load("res://pixel/Hull.gd").new()
	hull.town = town
	hull.home = node
	hull.body(spec)
	var a: float = spec.x[0]
	var b: float = spec.x[1]
	var line: Array = spec.p if "p" in spec else [[spec.z[0],spec.g[0]]]
	var y0: float = spec.get("y0",0.)
	var z: float = line[0][0]
	var over := [Vector3(a,y0,z),Vector3(a,line[0][1],z),Vector3(b,line[0][1],z),Vector3(b,y0,z)]
	if "g" in spec:
		over.insert(2,Vector3((a+b)*.5,spec.g[1],z))
	hull.corner(spec.get("face",spec.w),over,Vector3.RIGHT,Vector3.UP)
	for d: Array in decor:
		hull.hang(d,{"v":[spec]})
	for f: Array in fronts:
		var s: Vector2 = town.extent(f[0])
		town.crate(f[0],"hu_post",Vector3(f[1],f[2],z+f[3]*.5+.002),f[3],0.,false,s)
		if f[0].begins_with("hu_win") or f[0]=="hu_bath":
			town.crate("hu_post","hu_post",Vector3(f[1],f[2]+s.y+.03,z+.11),.22,0.,true,Vector2(s.x+.16,.035))
	town.pack()
	town.stage = was[0]
	town.bins = was[1]
	return node

# --- 철길 쪽 ----------------------------------------------------------------

func road() -> void:
	for x in range(-64,64,16):
		wet("al_road",Vector3(x,.006,ROAD[0]),Vector2(16,ROAD[1]-ROAD[0]))
	# 가게 뒤의 블록 담. 샛길과 육교 옆길만 비운다
	for k: Array in [[-28.6,-16.1],[-10.,27.],[30.,45.4],[48.5,56.]]:
		screen("al_block",Vector2(k[0],-15.25),Vector2(k[1],-15.25),0.,1.9)
		ground("al_earth",k[0],k[1],-15.3,-9.,.004)
	# 차도 쪽 난간
	for k: Array in [[-46.,-15.6],[-11.2,56.]]:
		var x: float = k[0]
		while x<k[1]-.1:
			post("al_rail",Vector3(x,0,-17.55),.82,.07)
			x += 2.
		for y: float in [.42,.78]:
			bar("al_rail",Vector3(k[0],y,-17.55),Vector3(k[1],y,-17.55),.05)
	for x: float in [-31.,-5.,14.,35.,53.]:
		town.crate("pole_wood","pole_wood",Vector3(x,0,-17.9),.30,0.,true,Vector2(.30,10.6))
		town.crate("lamp","metal",Vector3(x,5.6,-18.3),.7,0.)
		town.lamp(Vector3(x,5.3,-18.4),"ffc67a",1.5,8.)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spots := [-31.,-5.,14.,35.,53.]
	for i in 4:
		for k in 3:
			town.wire(tool,Vector3(spots[i],10.3-.28*k,-17.9+.1*k),Vector3(spots[i+1],10.3-.28*k,-17.9+.1*k),.45+.06*k)
	strand(tool)

func strand(tool: SurfaceTool) -> void:
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = town.thin(0,Color("0b0a14"))
	node.custom_aabb = AABB(Vector3(-70,-2,-45),Vector3(140,20,90))
	town.stage.add_child(node)

func rails() -> void:
	for x in range(-64,64,8):
		town.face("al_ballast",Vector3(x,-.06,WALL),Vector3.RIGHT,Vector3.BACK,Vector2(8,8.3))
	for z: float in [-29.8,-26.0]:
		for side: float in [-.53,.53]:
			var p := Vector3(-64,.10,z+side)
			town.face("al_track",p+Vector3(0,0,-.035),Vector3.RIGHT,Vector3.BACK,Vector2(128,.07))
			town.face("al_track",p+Vector3(0,0,.035),Vector3.RIGHT,Vector3.DOWN,Vector2(128,.16))
			town.face("al_track",p+Vector3(128,0,-.035),Vector3.LEFT,Vector3.DOWN,Vector2(128,.16))
	# 선로와 차도 사이의 낡은 널 울타리
	screen("al_fencer",Vector2(-64,-23.75),Vector2(64,-23.75),0.,1.1,.08)
	# 전차선 기둥
	for x in range(-52,64,22):
		post("al_rail",Vector3(x,0,-31.4),7.4,.16)
		bar("al_rail",Vector3(x,5.3,-31.4),Vector3(x,5.3,-25.2),.09)
		bar("al_rail",Vector3(x,7.0,-31.4),Vector3(x,5.35,-27.4),.05)
		for z: float in [-29.8,-26.0]:
			bar("al_rail",Vector3(x,5.3,z),Vector3(x,4.92,z),.04)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-52,40,22):
		for z: float in [-29.8,-26.0]:
			town.wire(tool,Vector3(x,4.92,z),Vector3(x+22,4.92,z),.06)
	strand(tool)
	# 석축과 그 위의 집
	town.face("al_stone",Vector3(-64,TOP,WALL),Vector3.RIGHT,Vector3.DOWN,Vector2(128,TOP+.1))
	town.face("hu_conc",Vector3(-64,TOP+.02,WALL-.4),Vector3.RIGHT,Vector3.BACK,Vector2(128,.42))
	town.face("al_earth",Vector3(-64,TOP,WALL-14.),Vector3.RIGHT,Vector3.BACK,Vector2(128,13.7))
	for k: Array in [[-64.,-19.],[-8.,64.]]:
		screen("al_block",Vector2(k[0],WALL-.35),Vector2(k[1],WALL-.35),TOP,.9)
	var n := 0
	for x: float in [-58.,-48.5,-39.,-28.5,-2.,8.5,18.,29.,39.5,50.,60.]:
		var w := dice.randf_range(3.2,4.3)
		var tall := dice.randf_range(4.6,5.8)
		var front := WALL-dice.randf_range(1.2,2.6)
		house(Vector3(x,TOP,front),0.,{"x":[-w,w],"p":[[0.,tall-1.3],[-3.,tall],[-6.5,tall-1.4]],"w":["hu_clap","hu_char","hu_cream","hu_tin","hu_grey"][n%5],"base":["hu_conc",.4],"roof":["hu_tile","hu_tile","hu_seamr"][n%3],"s":"LR"},
			[["hu_vent","L",-3.,2.2,.06],["hu_win","R",-2.,1.2,.06]],
			[["hu_win",-w*.5,2.5 if n%2 else 1.,.06],["hu_winw" if n%3 else "hu_wind",w*.35,1.1,.06],["hu_wing",w*.4,2.6,.06]])
		n += 1

# 계단은 북쪽으로 오른다. 옆판은 칠한 쇠, 디딤판 끝은 노란 띠
func bridge() -> void:
	var x0: float = STAIR[0]
	var x1: float = STAIR[1]
	var wide := x1-x0
	var end: float = FAR if town.village else WALL      # 다리가 끝나는 곳
	var bars := "br_rail" if calm else "rl_white"
	for i in STEPS:
		var z := FOOT-RUN*i
		var y := RISE*(i+1)
		town.face("al_riser",Vector3(x0,y,z),Vector3.RIGHT,Vector3.DOWN,Vector2(wide,RISE+.03))
		town.face("br_tile" if calm else "al_deck",Vector3(x0,y,z-RUN),Vector3.RIGHT,Vector3.BACK,Vector2(wide,RUN),Vector2(0,i*.3))
	var top := FOOT-RUN*STEPS
	if calm: end = top
	else: town.face("al_deck",Vector3(x0,TOP,end-.3),Vector3.RIGHT,Vector3.BACK,Vector2(wide,top-end+.3))
	if not calm: town.face("rl_white",Vector3(x0,TOP-.34,top),Vector3.RIGHT,Vector3.FORWARD,Vector2(wide,top-end))
	var slope := Vector3(0,TOP,top-FOOT)
	town.face("rl_white",Vector3(x0,-.34,FOOT-.2),Vector3.RIGHT,slope.normalized(),Vector2(wide,slope.length()))
	for side: float in [-1.,1.]:
		var x := x0 if side<0. else x1
		# 옆판: 비스듬한 계단 옆과 곧은 다리 옆
		var along := slope.normalized()
		for lean: float in [-.05,.05]:
			tilted("rl_white",Vector3(x+lean,-.34,FOOT+.12),Vector3(x+lean,TOP-.34,top+.02),.46)
			if not calm: town.face("rl_white",Vector3(x+lean,TOP+.12,top),Vector3.FORWARD,Vector3.DOWN,Vector2(top-end,.50))
		# 난간살과, 다리가 꺾이는 자리를 받치는 둥근 까치발
		for i in int((FOOT-top)/.24): post(bars,Vector3(x,.10+TOP*i*.24/(FOOT-top),FOOT-i*.24),.96,.026)
		for i in int((top-end)/.24): post("rl_white",Vector3(x,TOP+.10,top-i*.24),.96,.026)
		for g: float in ([-16.1] if calm else [-16.1,-24.2]):
			for d: float in [-1.,1.]:
				for i in 6:
					var h := .95*pow(1.-i/6.,2.)
					town.face("rl_white",Vector3(x-side*.02,TOP-.34,g+d*i*.42),Vector3.BACK*d,Vector3.DOWN,Vector2(.42,h))
		bar("br_rim" if calm else "rl_white",Vector3(x,1.06,FOOT+.12),Vector3(x,TOP+1.06,top+.02),.10)
		if not calm: bar("rl_white",Vector3(x,TOP+1.06,top+.02),Vector3(x,TOP+1.06,end),.10)
		bar(bars,Vector3(x-side*.10,.84,FOOT+.10),Vector3(x-side*.10,TOP+.84,top),.045)
		if not calm: bar("rl_white",Vector3(x-side*.10,TOP+.84,top),Vector3(x-side*.10,TOP+.84,end),.045)
		post("rl_white",Vector3(x,0,FOOT+.16),1.16,.20)
		# 철길 위는 물건이 떨어지지 않게 그물을 높인다
		for i in (0 if calm else 9):
			post("rl_white",Vector3(x,TOP+1.,-24.4-i*.9),1.05,.05)
		if not calm: bar("rl_white",Vector3(x,TOP+2.05,-24.4),Vector3(x,TOP+2.05,-31.6),.05)
		for i in (0 if calm else 5):
			bar("rl_white",Vector3(x,TOP+1.2+i*.17,-24.4),Vector3(x,TOP+1.2+i*.17,-31.6),.018)
		for z: float in ([-16.1,-17.75] if calm else [-16.1,-17.75,-24.2]):
			post("rl_white",Vector3(x-side*.30,0,z),TOP-.3,.34)
	for z: float in ([-16.1,-17.75] if calm else [-16.1,-17.75,-24.2]):
		town.crate("rl_white","rl_white",Vector3((x0+x1)*.5,TOP-.62,z),.36,0.,true,Vector2(wide,.34))
	# 다리 위 등 셋과 계단 발치의 등
	for z: float in ([] if calm else [-16.2,-23.,-31.]):
		var x: float = x1+.02
		post("rl_white",Vector3(x,TOP+1.,z),1.7,.07)
		bar("rl_white",Vector3(x,TOP+2.66,z),Vector3(x-.55,TOP+2.72,z),.05)
		town.crate("lamp","metal",Vector3(x-.62,TOP+2.60,z),.3,PI*.5)
		town.lamp(Vector3(x-.7,TOP+2.5,z),"ffc67a",1.5,6.5)
	town.crate("al_guide","metal",Vector3(x0-.25,2.55,FOOT+.5),.06,0.)
	post("rl_white",Vector3(x0-.25,0,FOOT+.44),3.2,.07)
	town.lamp(Vector3(-13.2,3.2,FOOT+1.2),"ffc67a",1.3,6.)
	# 석축 위 터: 쇠 난간과 닫힌 윗길 문
	if not town.village:
		for k: Array in [[-19.,x0],[x1,-8.]]:
			var x: float = k[0]
			while x<k[1]:
				post("al_rail",Vector3(x,TOP,WALL-.35),1.05,.05)
				x += .5
			bar("al_rail",Vector3(k[0],TOP+1.05,WALL-.35),Vector3(k[1],TOP+1.05,WALL-.35),.07)
		ground("hu_conc",-19.,-8.,WALL-3.6,WALL,TOP+.03)
		town.face("al_stone",Vector3(-19.,TOP+2.4,WALL-3.6),Vector3.RIGHT,Vector3.DOWN,Vector2(11,2.4))
		for side: float in [-19.,-8.]:
			town.face("al_stone",Vector3(side,TOP+2.4,WALL-3.6),Vector3.BACK,Vector3.DOWN,Vector2(3.3,2.4))
		town.face("al_earth",Vector3(-19.,TOP+2.4,WALL-12.),Vector3.RIGHT,Vector3.BACK,Vector2(11,8.4))
		bench(Vector3(-16.9,TOP+.03,WALL-3.1),0.)
		blocks.append([-18.,-15.8,WALL-3.7,WALL-2.7,TOP])
		tree(Vector3(-17.2,TOP+2.4,WALL-5.4),4.2,2.4)
		tree(Vector3(-10.2,TOP+2.4,WALL-6.2),4.8,2.7)
	# 자전거 세우는 자리(계단 동쪽)
	if not calm:
		screen("al_block",Vector2(-10.12,-10.2),Vector2(-10.12,-15.25),0.,1.9)
		screen("al_block",Vector2(-16.0,-9.9),Vector2(-16.0,-15.25),0.,1.9)
	screen("al_block",Vector2(-11.85,-9.3),Vector2(-10.1,-9.3),0.,1.9)
	ground("hu_conc",-16.1,-10.,-15.4,NORTH-.1,.015)

# 옆에서 본 비스듬한 옆판. low 는 아랫변의 앞 끝, high 는 뒤 끝, 곧게 선 높이 h
func tilted(title: String,low: Vector3,high: Vector3,h: float) -> void:
	town.skin(title)
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = town.bins[title]
	var s: Vector2 = town.extent(title)
	var run := absf(high.z-low.z)
	var up := Vector3.UP*h
	for k: Array in [[low,0.,1.],[low+up,0.,0.],[high+up,1.,0.],[low,0.,1.],[high+up,1.,0.],[high,1.,1.]]:
		tool.set_normal(Vector3.RIGHT)
		tool.set_tangent(Plane(Vector3.FORWARD,1.))
		tool.set_uv(Vector2(k[1]*run/s.x,k[2]))
		tool.add_vertex(k[0])

# --- 샛길 -----------------------------------------------------------------

func side_lane(x0: float,x1: float,n: int) -> void:
	wet("al_side",Vector3(x0,.012,-15.3),Vector2(x1-x0,15.3+NORTH))
	for x: float in [x0+.06,x1-.06]:
		screen("al_block",Vector2(x,-9.8),Vector2(x,-15.25),0.,1.9)
	town.crate("al_lane","hu_post",Vector3(x0+.42,2.7,NORTH+.22),.09,0.,true)
	bar("hu_post",Vector3(x0+.05,3.55,NORTH+.22),Vector3(x0+.62,3.55,NORTH+.22),.04)
	var mid := (x0+x1)*.5
	if n==0:
		# 큰길로 나가는 샛길: 게시판과 화분, 문등 하나
		town.crate("al_board","hu_post",Vector3(x1-.12,.85,-6.4),.10,-PI*.5)
		town.crate("hu_post","hu_post",Vector3(x1-.22,2.40,-6.4),.42,-PI*.5,true,Vector2(3.4,.05))
		town.lamp(Vector3(mid,2.9,-6.4),"ffcf90",1.1,5.)
		for k: Array in [["plant0",x0+.36,-4.5],["plant1",x0+.34,-5.3],["plant2",x1-.4,-11.9],["plant0",x0+.36,-12.6]]:
			town.loose(k[0],Vector3(k[1],lift(k[1],k[2]),k[2]))
			blocks.append([k[1]-.3,k[1]+.3,k[2]-.3,k[2]+.3,0.])
	else:
		for z: float in [-5.4,-7.4,-12.6]:
			hook(Vector3(x0+.02,2.6,z),1.,"ffb45e")
		for k: Array in [["plant1",x1-.36,-4.25],["plant2",x1-.36,-13.4]]:
			town.loose(k[0],Vector3(k[1],lift(k[1],k[2]),k[2]))
			blocks.append([k[1]-.3,k[1]+.3,k[2]-.3,k[2]+.3,0.])
		var b: Node3D = town.loose("bike_b",Vector3(x1-.42,lift(x1-.6,-11.4),-11.4),false)
		b.rotation.y = PI*.5
		blocks.append([x1-.7,x1,-12.4,-10.4,0.])

# 샛길 안쪽의 비탈 높이. 뼈대가 없으면 평평하다
func lift(x: float,z: float) -> float:
	if not town.village or z>-10.:
		return 0.
	var h: float = town.village.height(Vector3(x,1.6,z))
	return h if is_finite(h) else 0.

# 벽에서 내민 초롱 하나
func hook(at: Vector3,way: float,tint: String) -> void:
	bar("hu_post",at,at+Vector3(way*.5,0,0),.04)
	town.loose("al_lamp",at+Vector3(way*.42,-.86,0))
	town.lamp(at+Vector3(way*.55,-.35,0),tint,.9,4.2)

# --- 뒷골목 ---------------------------------------------------------------

func back_lane() -> void:
	var x0 := -20.6
	var x1 := -16.6
	wet("al_pave",Vector3(x0,.012,SOUTH+.05),Vector2(4,12.95))
	for i in 5:      # 바다 쪽으로 다섯 단 내려간다
		town.face("al_riser",Vector3(x1,-.16*i+.01,17.2+i*.3),Vector3.LEFT,Vector3.DOWN,Vector2(4,.17))
		ground("hu_conc",x0,x1,17.2+i*.3,17.5+i*.3,-.16*(i+1)+.01)
	town.face("al_pave",Vector3(x0,LOW,18.7),Vector3.RIGHT,Vector3.BACK,Vector2(4,.7))
	# 어귀를 덮은 비막이(본편의 누런 골판)
	town.face("sheet",Vector3(x0,5.75,SOUTH+.2),Vector3.RIGHT,Vector3(0,-.32,1).normalized(),Vector2(4,2.5))
	for x: float in [x0+.06,-18.6,x1-.06]:
		bar("hu_post",Vector3(x,5.70,SOUTH+.2),Vector3(x,4.94,SOUTH+2.58),.07)
	for z: float in [SOUTH+.3,SOUTH+1.4,SOUTH+2.5]:
		bar("hu_post",Vector3(x0,5.72-(z-SOUTH-.2)*.32,z),Vector3(x1,5.72-(z-SOUTH-.2)*.32,z),.06)
	town.crate("al_lane","hu_post",Vector3(x1-.40,2.7,SOUTH-.2),.09,0.,true)
	bar("hu_post",Vector3(x1-.05,3.55,SOUTH-.2),Vector3(x1-.62,3.55,SOUTH-.2),.04)
	# 안쪽 네 집. 문은 Doors.gd 가 단다
	var spec := func(wall: String,roof: String,w: float,tall: float) -> Dictionary: return {"x":[-w,w],"p":[[0.,tall],[-2.8,tall+1.1],[-6.,tall-.1]],"w":wall,"base":["hu_conc",.45],"roof":roof,"s":"LRB"}
	house(Vector3(x0,0,14.75),PI*.5,spec.call("hu_clap","hu_tile",2.3,4.9),[["hu_meter","R",-.6,1.3,.12]],[["al_shut",-.95,.02,.06],["al_shut",-.07,.02,.06],["al_shut",-.95,.77,.05],["al_shut",-.07,.77,.05],["al_shut",-.95,1.52,.05],["al_shut",-.07,1.52,.05],["hu_winw",-.4,3.2,.06]])
	house(Vector3(x1,0,14.55),-PI*.5,spec.call("hu_cream","hu_seamr",2.5,5.1),[["hu_vent","L",-1.,2.3,.06]],[["hu_slit",-1.6,1.1,.06],["hu_wing",-1.1,3.3,.06],["hu_win",1.1,3.3,.06]])
	hook(Vector3(x0+.02,2.7,9.4),1.,"ffb45e")
	hook(Vector3(x1-.02,2.7,12.6),-1.,"ffb45e")
	bar("al_rail",Vector3(-18.6,.95,17.1),Vector3(-18.6,.15,18.7),.05)
	post("al_rail",Vector3(-18.6,0,17.1),.95,.05)
	post("al_rail",Vector3(-18.6,LOW,18.7),.95,.05)
	blocks.append([-18.75,-18.45,17.0,18.8,0.])
	blocks.append([-18.75,-18.45,17.0,18.8,LOW])
	for k: Array in [["plant0",x0+.4,7.2,0.],["plant2",x0+.4,6.5,0.],["plant1",x1-.4,17.0,0.],["bags",x1-.5,10.9,0.]]:
		town.loose(k[0],Vector3(k[1],k[3],k[2]))
		blocks.append([k[1]-.35,k[1]+.35,k[2]-.35,k[2]+.35,k[3]])
	for x: float in [x0-.1,x1+.1]:
		screen("al_block",Vector2(x,16.4),Vector2(x,19.1),LOW,2.5)
	for k: Array in [[x0-.1,INNER[0]-.1],[INNER[1]+.1,x1+.1]]:
		screen("al_block",Vector2(k[0],19.1),Vector2(k[1],19.1),LOW,2.2)
	lean_in()
	low_lane(spec)
	lean_out()
	# 집들 뒤의 흙바닥. 바닷가 쪽으로 같이 낮아진다
	var w := -33. if town.village else -40.
	var e := -9. if town.village else -6.
	for k: Array in [[w,x0],[x1,e]]:
		ground("al_earth",k[0],k[1],15.9,19.1,LOW-.02)
	ground("al_earth",w,e,19.1,43.4,LOW-.03)
	var d := Vector3(0,SHORE-LOW-.03,7.2)
	town.face("al_earth",Vector3(w,LOW-.03,43.4),Vector3.RIGHT,d.normalized(),Vector2(e-w,d.length()))
	if town.village:    # 바닷가 길과 바다는 마을 뼈대가 놓는다
		return
	screen("hu_conc",Vector2(-40.,50.6),Vector2(-6.,50.6),SHORE-1.,1.75,.36,"hu_conc")
	ground("hu_conc",-40.,-6.,50.4,53.,SHORE-1.3)
	town.face("al_sea",Vector3(-140,SHORE-1.2,51.5),Vector3.RIGHT,Vector3.BACK,Vector2(240,160))

# 뒷골목 아래쪽. 본편처럼 폭이 줄고 바다 쪽으로 비스듬히 간다. 문은 Doors.gd 가 단다
func low_lane(spec: Callable) -> void:
	var x0: float = INNER[0]
	var x1: float = INNER[1]
	town.face("al_pave",Vector3(x0,LOW+.004,18.0),Vector3.RIGHT,Vector3.BACK,Vector2(x1-x0,27.))
	var d := Vector3(0,SHORE-LOW,5.6)
	town.face("al_pave",Vector3(x0,LOW+.004,45.),Vector3.RIGHT,d.normalized(),Vector2(x1-x0,d.length()))
	var row := func(x: float,z: float,s: Dictionary,fronts: Array,decor := []) -> void:
		s.y0 = -.6
		house(Vector3(x,LOW,z),PI*.5 if x<-18. else -PI*.5,s,decor,fronts)
	row.call(x0,23.6,spec.call("hu_tin","hu_tinr",4.6,4.6),[["hu_winw",-2.6,1.2,.06],["hu_fan",-.4,.3,.32],["hu_win",1.4,3.,.06],["hu_bath",3.2,1.7,.06],["hu_meter",.6,1.4,.12]])
	row.call(x0,31.0,spec.call("hu_cream","hu_tile",2.7,4.9),[["hu_wind",-1.6,1.1,.06],["hu_win",-1.3,3.3,.06],["hu_wing",1.1,3.3,.06]])
	row.call(x0,37.0,spec.call("hu_clap","hu_seamr",3.1,4.3),[["hu_winw",-1.9,1.1,.06],["hu_win",-.9,2.95,.06],["hu_win",1.2,2.95,.06]])
	row.call(x0,46.9,spec.call("hu_tinb","hu_tinr",3.2,3.3),[["al_shut",-1.6,.02,.06],["al_shut",-.7,.02,.06],["al_shut",-1.6,.77,.06],["al_shut",-.7,.77,.06],["al_shut",-1.6,1.52,.06],["al_shut",-.7,1.52,.06],["hu_wind",1.4,1.2,.06]])
	# 동쪽 첫 집(19.2~26.4)은 음악다방이 든 검은 목조집이라 shops/Uta.gd 가 짓는다
	row.call(x1,29.4,spec.call("hu_grey","hu_seam",2.9,3.6),[["hu_slit",-1.4,1.2,.06],["hu_winw",.9,1.4,.06]])
	row.call(x1,35.9,spec.call("hu_char","hu_tile",3.4,4.8),[["hu_win",-1.6,3.2,.06],["hu_wing",.9,3.2,.06]])
	row.call(x1,42.3,spec.call("hu_clapg","hu_tile",2.8,4.5),[["hu_wind",-1.5,1.1,.06],["hu_win",-.9,3.0,.06],["hu_win",1.,3.0,.06]])
	hook(Vector3(x0+.02,1.9,20.2),1.,"ffb45e")
	hook(Vector3(x1-.02,1.9,26.75),-1.,"ffb45e")
	hook(Vector3(x0+.02,1.9,40.3),1.,"ffb45e")
	hook(Vector3(x1-.02,1.9,45.3),-1.,"ffb45e")
	for k: Array in [["plant0",x1-.35,19.4],["plant2",x0+.35,28.1],["plant1",x1-.35,47.4],["plant0",x1-.35,48.]]:
		town.loose(k[0],Vector3(k[1],LOW-(.12 if k[2]>46. else 0.),k[2]))
		blocks.append([k[1]-.33,k[1]+.33,k[2]-.3,k[2]+.3,LOW])
	# 집이 없는 데는 블록 담. 서쪽 담 안에는 나무 한 그루
	screen("al_block",Vector2(x0-.1,40.0),Vector2(x0-.1,43.8),LOW-.1,1.8)
	screen("al_block",Vector2(x1+.1,45.0),Vector2(x1+.1,50.4),SHORE,1.9)
	tree(Vector3(x0-2.2,LOW,41.9),5.6,2.6)

# --- 좁은 골목 --------------------------------------------------------------

func slim_lane() -> void:
	var x0 := 25.4
	wet("al_slim",Vector3(x0,.012,SOUTH+.05),Vector2(1.8,11.2))
	ground("hu_conc",27.2,YARD[0],11.3,15.45,.012)
	town.crate("al_lane","hu_post",Vector3(x0+.40,2.7,SOUTH-.2),.09,0.,true)
	bar("hu_post",Vector3(x0+.05,3.55,SOUTH-.2),Vector3(x0+.60,3.55,SOUTH-.2),.04)
	# 모퉁이를 돌면 새 가게가 들어올 단층집. 문간에 불만 켜 두었다
	house(Vector3(28.9,0,15.45),PI,{"x":[-3.5,3.5],"p":[[0.,3.1],[-2.4,4.2],[-5.5,3.2]],"w":"hu_char","base":["hu_conc",.4],"roof":"hu_tile","s":"LRB"},[],[["hu_winw",-1.9,1.1,.06],["al_shut",.3,.02,.06],["al_shut",.3,.77,.06],["al_shut",.3,1.52,.06],["hu_slit",2.2,1.1,.06]])
	house(Vector3(35.62,0,17.2),PI,{"x":[-3.2,3.2],"p":[[0.,5.6],[-3.,6.7],[-6.,5.5]],"w":"hu_clap","base":["hu_conc",.4],"roof":"hu_seamr","s":"LRB"},[],[["hu_win",-1.6,3.4,.06],["hu_wind",.9,3.4,.06]])
	screen("al_block",Vector2(x0+.06,11.3),Vector2(x0+.06,15.5),0.,2.2)
	hook(Vector3(x0+.03,2.7,7.2),1.,"ffb45e")
	town.lamp(Vector3(29.4,2.6,14.5),"ffcf90",.9,4.5)
	for k: Array in [["plant1",30.8,15.1],["plant0",32.0,15.1],["plant2",30.7,11.8],["plant1",30.1,11.8]]:
		town.loose(k[0],Vector3(k[1],0,k[2]))
		blocks.append([k[1]-.3,k[1]+.3,k[2]-.3,k[2]+.3,0.])

# --- 나무 울타리 마당 ---------------------------------------------------------

func yard() -> void:
	var x0: float = YARD[0]
	var x1: float = YARD[1]
	ground("al_earth",x0,x1,SOUTH+.3,15.2,.012)
	for k: Array in [[x0+.05,37.0],[40.0,x1-.05]]:      # 길 쪽 울타리. 가운데가 열린 문이다
		screen("al_fence",Vector2(k[0],SOUTH+.42),Vector2(k[1],SOUTH+.42),0.,1.875,.07)
	for x: float in [37.0,40.0]:
		post("hu_post",Vector3(x,0,SOUTH+.42),2.7,.16)
	town.crate("hu_post","hu_post",Vector3(38.5,2.62,SOUTH+.42),.16,0.,true,Vector2(3.7,.14))
	town.crate("hu_post","hu_post",Vector3(38.5,2.36,SOUTH+.42),.08,0.,true,Vector2(3.1,.09))
	screen("al_fencer",Vector2(32.5,15.15),Vector2(x1,15.15),0.,1.875,.07)
	screen("al_fencer",Vector2(x1-.05,SOUTH+8.),Vector2(x1-.05,15.15),0.,1.875,.07)
	# 뒤편의 층 높은 건물(본편의 창 많은 회색 벽)
	house(Vector3(43.7,0,16.2),PI,{"x":[-4.8,4.8],"p":[[0.,10.2],[-8.,10.2]],"w":"hu_grey","base":["hu_conc",1.],"roof":"hu_conc","s":"LRB"},[],
		[["hu_wing",-3.4,3.4,.06],["hu_win",-1.1,3.4,.06],["hu_wing",1.2,3.4,.06],["hu_winw",3.4,3.5,.06],["hu_win",-3.4,5.9,.06],["hu_wing",-1.1,5.9,.06],["hu_wing",1.2,5.9,.06],["hu_win",3.4,5.9,.06],["hu_wing",-3.4,8.3,.06],["hu_wing",-1.1,8.3,.06],["hu_win",1.2,8.3,.06],["hu_wing",3.4,8.3,.06]])
	for k: Array in [[38.4,5.5],[38.76,6.4],[38.31,7.3],[37.75,8.2],[36.85,8.9],[35.83,9.5],[34.7,10.1],[33.68,11.],[33.01,12.1],[32.67,13.3],[39.67,8.6],[40.68,9.2]]:
		var s: Vector2 = town.extent("al_step")
		town.face("al_step",Vector3(k[0]-s.x*.5,.024+.0005*k[0],k[1]-s.y*.5),Vector3.RIGHT,Vector3.BACK,s)
	tree(Vector3(41.93,0,9.8),7.4,3.6)
	blocks.append([41.53,42.33,9.4,10.2,0.])
	hook(Vector3(40.1,2.35,SOUTH+.62),1.,"ffb45e")
	toro(Vector3(34.81,0,6.6))
	town.lamp(Vector3(36.6,2.6,8.6),"ffcf90",1.5,7.5)
	bench(Vector3(35.49,0,12.6),0.)
	bench(Vector3(43.28,0,12.9),-.35)
	blocks.append([34.39,36.59,12.2,13.,0.])
	blocks.append([42.18,44.38,12.3,13.5,0.])
	town.lamp(Vector3(39.33,3.1,13.2),"ffcf90",2.6,9.)
	post("al_rail",Vector3(39.33,0,13.8),3.3,.08)
	town.crate("lamp","metal",Vector3(39.33,3.24,13.6),.4,0.)
	for k: Array in [["plant0",32.54,5.3],["plant1",33.46,5.2],["plant2",36.20,5.2],["plant0",40.90,5.2],["plant1",42.72,5.3],["plant2",44.05,5.3],["plant0",44.27,7.4],["plant1",44.16,14.4],["plant2",40.68,14.6]]:
		town.loose(k[0],Vector3(k[1],0,k[2]))
		blocks.append([k[1]-.3,k[1]+.3,k[2]-.3,k[2]+.3,0.])

func bench(at: Vector3,turn_in: float) -> void:
	var b := Basis(Vector3.UP,turn_in)
	for i in 4:
		town.crate("hu_post","hu_post",at+b*Vector3(0,.42,-.17+i*.115),.095,turn_in,true,Vector2(1.7,.04))
	for x: float in [-.66,.66]:
		town.crate("hu_conc","hu_conc",at+b*Vector3(x,0,0),.42,turn_in,true,Vector2(.12,.42))

# 석등. 앞뒤 두 장을 엇갈려 세워 어디서 보아도 둥글게 읽힌다
func toro(at: Vector3) -> void:
	town.loose("al_toro",at)
	town.lamp(at+Vector3(0,1.05,.35),"ffc070",1.1,3.6)
	blocks.append([at.x-.4,at.x+.4,at.z-.4,at.z+.4,at.y])

# 줄기는 마디마다 꺾인 각재, 잎은 뭉치 그림을 공처럼 둘러 세운다
func tree(at: Vector3,high: float,spread: float) -> void:
	var p := at
	var tips := []
	var lean := Vector3(dice.randf_range(-.12,.12),1,dice.randf_range(-.12,.12)).normalized()
	for i in 4:
		var q := p+lean*high*.16
		bar("al_bark",p,q,high*(.062-.008*i))
		p = q
		lean = (lean+Vector3(dice.randf_range(-.25,.25),0,dice.randf_range(-.25,.25))).normalized()
	for i in 9:
		var a := TAU*i/9.+dice.randf()*.5
		var from := at+(p-at)*dice.randf_range(.62,1.)
		var tip := from+Vector3(cos(a)*spread*dice.randf_range(.45,.8),high*dice.randf_range(.10,.30),sin(a)*spread*dice.randf_range(.45,.8))
		bar("al_bark",from,tip,high*.018)
		tips.append(tip)
	tips.append(p+Vector3.UP*high*.22)
	for tip: Vector3 in tips:
		for k in 16:
			var c := tip+Vector3(dice.randfn(0.,spread*.17),dice.randfn(0.,spread*.12),dice.randfn(0.,spread*.17))
			var title := "al_leaf%d"%dice.randi_range(0,2)
			if title not in town.skins:
				town.skin(title,"leaf")
				sway.append(town.skin(title))
			var s: Vector2 = town.extent(title)*dice.randf_range(1.0,1.6)
			var b := Basis(Vector3.UP,dice.randf()*TAU)*Basis(Vector3.RIGHT,dice.randf_range(-.7,.7))
			town.face(title,c-b.x*s.x*.5+b.y*s.y*.5,b.x,-b.y,s,Vector2.ZERO,null,Vector2i.ONE,true)

# --- 동쪽 끝과 나머지 ---------------------------------------------------------

func behind() -> void:
	# 북쪽 줄의 빈 두 칸: 새 가게가 들어올 이층집. 셔터를 내려 두었다. 서쪽 것의 골목 쪽이 藤江 집 현관이다
	for k: Array in [[43.45,1.93,"hu_clapg",5.6,-1.3,1.1],[55.25,1.73,"hu_cream",5.2,-1.1,1.05]]:
		var fronts := [["hu_wind",k[5],1.1,.06],["hu_win",-.8,3.4,.06],["hu_winw",.75,3.45,.06]]
		for i in 6:
			fronts.append(["al_shut",k[4]+.88*(i%2),.02+.75*(i/2),.06])
		house(Vector3(k[0],0,NORTH),0.,{"x":[-k[1],k[1]],"p":[[0.,k[3]],[-3.,k[3]+.9],[-6.5,k[3]-.1]],"w":k[2],"base":["hu_conc",.4],"roof":"hu_tile","s":"LRB"},
			[["hu_win","R",-3.6,1.2,.06],["hu_slit","R",-4.6,3.7,.05],["hu_meter","R",-1.,1.3,.12],["hu_vent","R",-6.,2.6,.05],["gutter","R",-6.3,5.4]],fronts)

# 지붕이 끝나는 동쪽: 가로지르는 길과 그 건너 집들
func crossing() -> void:
	wet("al_side",Vector3(55.9,.012,-15.3),Vector2(5.8,34.))
	for z: float in [-2.6,-1.3,0.,1.3,2.6,3.6]:
		post("al_rail",Vector3(56.6,0,z),.78,.10)
	var row := [
		[-10.6,3.3,5.3,"hu_clap","hu_tile",[["hu_win",-1.7,1.1,.06],["hu_wind",.9,1.1,.06],["hu_wing",-1.5,3.4,.06],["hu_win",1.2,3.4,.06]]],
		[-3.9,3.3,5.9,"hu_cream","hu_tile",[["hu_winw",-1.5,1.1,.06],["hu_slit",.4,1.1,.06],["hu_win",-1.8,3.7,.06],["hu_win",.2,3.7,.06],["hu_wing",2.1,3.7,.06],["hu_meter",2.3,1.4,.12]]],
		[2.2,2.7,3.4,"hu_char","hu_tile",[["hu_win",-1.3,1.1,.06],["hu_winw",1.,1.1,.06]]],
		[8.6,3.6,6.4,"hu_grey","hu_seam",[["hu_wind",-2.2,1.1,.06],["hu_winw",.8,1.2,.06],["hu_win",-1.8,4.,.06],["hu_wing",.6,4.,.06],["hu_win",2.4,4.,.06]]],
		[15.6,3.2,4.8,"hu_clapg","hu_tile",[["hu_win",-1.,1.1,.06],["hu_wing",1.2,3.1,.06]]]]
	for k: Array in row:
		var w: float = k[1]
		house(Vector3(61.7,0,k[0]),-PI*.5,{"x":[-w,w],"p":[[0.,k[2]],[-3.2,k[2]+1.3],[-6.6,k[2]-.1]],"w":k[3],"base":["hu_conc",.45],"roof":k[4],"s":"LR"},[["hu_vent","L",-1.4,2.3,.06]],k[5])
	screen("al_block",Vector2(61.6,4.9),Vector2(61.6,5.0),0.,1.7)
	for z: float in [-7.2,5.0]:
		town.crate("pole_wood","pole_wood",Vector3(61.3,0,z),.28,0.,true,Vector2(.28,9.2))
		town.crate("lamp","metal",Vector3(60.9,4.7,z),.6,PI*.5)
		town.lamp(Vector3(60.7,4.4,z),"ffc67a",1.6,8.)
	for k: Array in [["plant0",61.2,-5.6],["plant2",61.2,-2.0],["plant1",61.2,1.3],["plant0",61.2,3.4]]:
		town.loose(k[0],Vector3(k[1],0,k[2]))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		town.wire(tool,Vector3(61.3,8.9-.25*k,-7.2),Vector3(61.3,8.9-.25*k,5.),.3+.05*k)
	strand(tool)

func tick(now: float) -> void:
	for mat in sway:
		mat.set_shader_parameter("now",now)
