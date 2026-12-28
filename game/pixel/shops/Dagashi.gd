extends "res://pixel/Shop.gd"
## 구멍가게 あまやどり. 이층집 사이에 낀 납작한 기와집이라 지붕 위로 이웃 옆벽과 하늘, 뒷마당 감나무가 보인다.
## 볼거리는 볕이다. 뒷마당으로 지는 해가 뒤창에 늘어선 사탕 병을 지나 흙바닥에 색빛을 떨군다(ray 의 빛판 dg_rays).
## 안쪽 마루 끝에서 할머니가 뜨개질을 하다 존다. 이 노드의 +z 가 거리, +x 가 서쪽이다.
const LOT := [8.9,14.9,1]
const WALK := [Vector2(11.90,1.80),Vector2(11.90,4.95),Vector2(13.35,5.10),Vector2(13.35,7.35),Vector2(10.60,7.35),Vector2(10.60,5.10),Vector2(11.90,5.00),Vector2(11.90,1.80)]
const FILM := {"clock":6.,"take":[[0.,Vector3(9.10,1.60,-.60),Vector3(12.40,3.40,4.80)],[4.,Vector3(11.00,1.60,.60),Vector3(12.30,2.90,5.00)],[8.,Vector3(12.90,1.60,1.90),Vector3(13.70,1.00,3.80)],[11.,Vector3(12.20,1.60,2.30),Vector3(11.95,1.45,6.00)],[14.,Vector3(11.90,1.60,3.60),Vector3(12.40,1.40,8.20)],[18.,Vector3(11.95,1.60,4.90),Vector3(12.70,1.05,7.20)],[22.,Vector3(13.10,1.60,5.05),Vector3(14.20,1.25,6.60)],[26.,Vector3(13.35,1.60,6.10),Vector3(13.60,1.35,8.40)],[30.,Vector3(13.20,1.55,7.10),Vector3(13.70,1.45,8.40)],[34.,Vector3(12.70,1.55,7.35),Vector3(11.70,1.00,8.70)],[39.,Vector3(11.30,1.55,7.35),Vector3(10.70,1.00,9.60)],[43.,Vector3(10.60,1.60,7.00),Vector3(11.80,1.90,5.60)],[47.,Vector3(10.60,1.60,5.70),Vector3(12.30,.80,6.20)],[51.,Vector3(10.80,1.60,5.10),Vector3(13.60,1.20,8.20)]]}
const ROOM := 32        # 양복점과 같은 층. 서른 걸음 넘게 떨어져 서로 비치지 않는다
const HALF := 2.92
const BACK := -4.0      # 가게와 마당·안방의 경계
const DEEP := -6.7      # 안방 끝
const LID := 2.50
const NOOK := -.90      # 안방이 시작하는 x. 그 왼쪽은 창과 뒷마당
const SILL := .42       # 마루 높이
const GATE := .62       # 문이 열리는 반너비
const WAYS := [[-2.9,2.9,.75,.95],[-.32,.32,-.85,.95],[-1.75,1.6,-1.05,-.62],[-1.75,-1.25,-3.3,-.62],[-1.75,1.6,-3.36,-3.0],[1.12,1.6,-3.36,-.62]]
var floors: Array[Node3D] = []
var doors: Array[Node3D] = []
var wheels: Array[Node3D] = []
var hung_: Array[Node3D] = []
var ray: SpotLight3D
var tube_: OmniLight3D
var cat: Node3D
var wash: Node3D
var dice := RandomNumberGenerator.new()

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "dagashi"
	own = true
	deep = -DEEP
	position = at
	rotation.y = PI
	name = "dagashi"
	dice.seed = 77
	town.street.add_child(self)
	var kept: Dictionary = town.bins
	town.eye.cull_mask |= ROOM
	town.under.cull_mask |= ROOM
	storey(1,0.,front_)
	storey(ROOM,1.2,shop_)
	storey(ROOM,1.2,nook_)
	storey(ROOM,1.6,yard_)
	entrance()
	town.stage = town.street
	town.lamp_layers = 0
	town.bins = kept
	settle()

func storey(mask: int,ambient: float,make: Callable) -> void:
	var node := Node3D.new()
	add_child(node)
	floors.append(node)
	town.stage = node
	town.bins = {}
	town.lamp_layers = 7 if mask==1 else mask
	make.call(node)
	town.pack()
	if mask!=1:
		paint(node,mask,ambient)

func paint(node: Node,mask: int,ambient: float) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			child.layers = mask
			child.set_instance_shader_parameter("fold",Vector4(0,0,ambient,-2.))
		paint(child,mask,ambient)

func slab(title: String,at: Vector3,size_in: Vector3,flank := "") -> void:
	town.crate(title,flank if flank else title,at,size_in.z,0.,true,Vector2(size_in.x,size_in.y))

func bar(a: Vector3,b: Vector3,w := .03,title := "dg_iron") -> void:
	var y := (b-a).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z)<.9 else Vector3.UP).normalized()
	var z := x.cross(y)
	for k: Array in [[x,z],[z,-x],[-x,-z],[-z,x]]:
		town.face(title,b+(k[1]-k[0])*w*.5,k[0],-y,Vector2(w,a.distance_to(b)),Vector2(dice.randf(),dice.randf()))

# a 에서 b 로 가는 벽을 오른쪽이 b 가 되게 본다. gaps 는 [시작, 끝, 아래, 위]
func wall(title: String,a: Vector2,b: Vector2,y0: float,y1: float,gaps := []) -> void:
	var l := a.distance_to(b)
	var r := Vector3(b.x-a.x,0,b.y-a.y)/l
	var put := func(s: float,e: float,lo: float,hi: float) -> void:
		if e-s>.001 and hi-lo>.001:
			town.face(title,Vector3(a.x,hi,a.y)+r*s,r,Vector3.DOWN,Vector2(e-s,hi-lo),Vector2(s,y1-hi))
	var x := 0.
	for g: Array in gaps:
		put.call(x,g[0],y0,y1)
		put.call(g[0],g[1],g[3],y1)
		put.call(g[0],g[1],y0,g[2])
		x = g[1]
	put.call(x,l,y0,y1)

func deck(title: String,x0: float,x1: float,z0: float,z1: float,y: float) -> void:
	town.face(title,Vector3(x0,y,z0),Vector3.RIGHT,Vector3.BACK,Vector2(x1-x0,z1-z0),Vector2(x0+3.,z0+12.))

func once(title: String,at: Vector3,r: Vector3,d: Vector3,s := Vector2.ZERO) -> void:
	town.face(title,at,r,d,s if s!=Vector2.ZERO else town.extent(title),Vector2.ZERO,null,Vector2i.ONE,true)

func piece(at: Vector3,turned: float,make: Callable) -> Node3D:
	var before: Node3D = town.stage
	var kept: Dictionary = town.bins
	var node := Node3D.new()
	node.position = at
	node.rotation.y = turned
	before.add_child(node)
	town.stage = node
	town.bins = {}
	make.call()
	town.pack()
	town.stage = before
	town.bins = kept
	return node

func quiet(node: Node3D) -> Node3D:
	for child in node.get_children():
		if child is GeometryInstance3D:
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func pane(at: Vector3,right: Vector3,size_in: Vector2,parent: Node3D,mask := 1) -> void:
	var mesh := QuadMesh.new()
	mesh.size = size_in
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.basis = Basis(right,Vector3.UP,right.cross(Vector3.UP))
	node.position = at+right*size_in.x*.5+Vector3.DOWN*size_in.y*.5
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/sheen.gdshader")
	mat.set_shader_parameter("across",town.skin("yo_across").get_shader_parameter("art"))
	mat.set_shader_parameter("out_way",node.global_basis.z.normalized())
	node.material_override = mat
	node.layers = mask

func tool_(title: String) -> SurfaceTool:
	town.skin(title)
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	return town.bins[title]

# 네 귀를 바로 주는 면. 비스듬한 지붕과 상자 뚜껑에 쓴다
func sheet_(title: String,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	var tool := tool_(title)
	var x := (b-a).normalized()
	var n := (b-a).cross(d-a).normalized()
	var y := x.cross(n)
	var s: Vector2 = town.extent(title)
	var v := [a,b,c,d]
	for i: int in [0,2,1,0,3,2]:
		var o: Vector3 = v[i]-a
		tool.set_normal(n)
		tool.set_tangent(Plane(x,1.))
		tool.set_uv(Vector2(o.dot(x)/s.x,1.-absf(o.dot(y))/s.y))
		tool.add_vertex(v[i])

# 돌려 깎은 그릇. prof 는 [높이, 반지름] 을 아래에서 위로. 그림의 가로가 둘레, 세로가 높이다
func lathe(title: String,at: Vector3,prof: Array,turn := 0.) -> void:
	var tool := tool_(title)
	const N := 14
	var h: float = prof[-1][0]
	for j in prof.size()-1:
		for i in N:
			var v := []
			for k: Array in [[j,i],[j,i+1],[j+1,i+1],[j+1,i]]:
				var t: float = turn+TAU*k[1]/N
				var o := Vector3(cos(t),0,-sin(t))
				v.append([at+o*prof[k[0]][1]+Vector3.UP*prof[k[0]][0],o,Vector2(k[1]/float(N),1.-prof[k[0]][0]/h)])
			for q: int in [0,2,1,0,3,2]:
				tool.set_normal(v[q][1])
				tool.set_tangent(Plane(Vector3(-sin(TAU*i/N),0,-cos(TAU*i/N)),1.))
				tool.set_uv(v[q][2])
				tool.add_vertex(v[q][0])

func disc(title: String,at: Vector3,r: float) -> void:
	deck(title,at.x-r*.72,at.x+r*.72,at.z-r*.72,at.z+r*.72,at.y)

func jar(at: Vector3,n: int,s := 1.) -> void:
	lathe("dg_jar%d"%n,at,[[0.,.085*s],[.03*s,.115*s],[.12*s,.135*s],[.20*s,.125*s],[.26*s,.085*s],[.285*s,.075*s]],dice.randf()*TAU)
	lathe("dg_lid",at+Vector3.UP*.285*s,[[0.,.082*s],[.04*s,.082*s],[.055*s,.05*s]])
	disc("dg_lid",at+Vector3.UP*.341*s,.06*s)

# 상자 하나에 봉지를 여러 줄로 세운다. o 는 뒤 왼쪽 아래 귀, r 은 오른쪽, f 는 앞. 줄마다 뒤로 기댄다
func packs(o: Vector3,r: Vector3,f: Vector3,w: float,d: float,kind: int,lean := .35) -> void:
	var title := "dg_pack%d"%kind
	var s: Vector2 = town.extent(title)
	var up := (Vector3.UP*cos(lean)-f*sin(lean)).normalized()
	var rows := maxi(1,int(d/.034))
	var cols := maxi(1,int(w/(s.x+.006)))
	var pad := (w-cols*(s.x+.006))*.5
	for i in rows:
		for j in cols:
			if i>rows-4 and dice.randf()<.24:
				continue
			var p := o+f*(.03+i*.034+dice.randf()*.006)+r*(pad+j*(s.x+.006)+dice.randf_range(-.004,.004))+up*(s.y+dice.randf_range(-.006,.008))
			var x := (r+up*dice.randf_range(-.07,.07)+f*dice.randf_range(-.06,.06)).normalized()
			once(title,p,x,-up,s)

# 칸을 나눈 나무 상자. 앞이 낮고 뒤가 높다
func bin_(o: Vector3,r: Vector3,f: Vector3,w: float,d: float,kind: int,tag: int) -> void:
	slab_("dg_wood",o,r,f,Vector3(w,.02,d))
	slab_("dg_wood",o,r,f,Vector3(w,.12,.014))
	slab_("dg_wood",o+f*(d-.014),r,f,Vector3(w,.065,.014))
	for x: float in [0.,w-.012]:
		slab_("dg_wood",o+r*x,r,f,Vector3(.012,.08,d))
	packs(o+Vector3.UP*.02+r*.014,r,f,w-.028,d-.05,kind)
	if tag>=0:
		once("dg_tag%d"%tag,o+f*(d+.004)+r*(w*.5-.11)+Vector3.UP*.085,r,(Vector3.DOWN+f*.2).normalized())

func slab_(title: String,o: Vector3,r: Vector3,out: Vector3,s: Vector3) -> void:
	var up := Vector3.UP
	var j := Vector2(dice.randf(),dice.randf())
	town.face(title,o+out*s.z+up*s.y,r,-up,Vector2(s.x,s.y),j)
	town.face(title,o+up*s.y,r,out,Vector2(s.x,s.z),j)
	town.face(title,o+up*s.y,out,-up,Vector2(s.z,s.y),j)
	town.face(title,o+r*s.x+out*s.z+up*s.y,-out,-up,Vector2(s.z,s.y),j)
	town.face(title,o+r*s.x+up*s.y,-r,-up,Vector2(s.x,s.y),j)

func lamp_(at: Vector3,from: float,energy: float,shadow := false) -> void:
	hung_.append(quiet(piece(Vector3(at.x,from,at.z),0.,func() -> void:
		var h: float = town.extent("dg_lamp").y
		slab("dg_iron",Vector3(0,at.y+h-.02-from,0),Vector3(.012,from-at.y-h+.02,.012))
		town.loose("dg_lamp",Vector3(0,at.y-from,0))
		town.lamp(Vector3(0,at.y-from-.03,0),"ffcf90",energy,3.,shadow))))

# 줄에 매달아 바람에 흔들리는 것
func dangle(at: Vector3,turned: float,make: Callable) -> void:
	hung_.append(quiet(piece(at,turned,make)))

func pinwheel(at: Vector3,turned: float,s := 1.) -> void:
	bar(at+Vector3(0,-.40,-.012),at+Vector3(0,.0,-.012),.009,"dg_board")
	var w := piece(at+Basis(Vector3.UP,turned)*Vector3(0,0,.012),turned,func() -> void:
		var e: Vector2 = town.extent("dg_wheel")*.32*s
		once("dg_wheel",Vector3(-e.x*.5,e.y*.5,0),Vector3.RIGHT,Vector3.DOWN,e))
	wheels.append(w)

# ---- 거리에서 보이는 겉
func front_(node: Node3D) -> void:
	# 지붕 위로 드러난 이웃집 옆벽
	wall("dg_side",Vector2(-2.995,0),Vector2(-2.995,-8.5),2.2,7.2)
	wall("dg_side",Vector2(2.995,-8.5),Vector2(2.995,0),2.2,7.2)
	# 납작한 기와지붕
	var a := Vector3(-2.99,2.60,1.08)
	var b := Vector3(2.99,2.60,1.08)
	var top := Vector3(0,1.72,-3.9)
	sheet_("dg_tile",a,b,b+top,a+top)
	sheet_("dg_beam",b+Vector3.DOWN*.05,a+Vector3.DOWN*.05,a+Vector3(0,.42,-1.08),b+Vector3(0,.42,-1.08))
	slab("dg_beam",Vector3(0,2.53,1.05),Vector3(5.98,.09,.05))
	slab("dg_tile",Vector3(0,4.28,-2.86),Vector3(5.98,.20,.24))
	for i in 13:
		var x := -2.84+i*.473
		bar(Vector3(x,2.53,1.02),Vector3(x,2.93,.04),.05,"dg_beam")
	for i in 22:
		once("dg_iron",Vector3(-2.93+i*.2766,2.69,1.09),Vector3.RIGHT,Vector3.DOWN,Vector2(.10,.09))
	# 빗물받이와 내림통
	slab("dg_steel",Vector3(0,2.49,1.12),Vector3(5.98,.06,.09))
	bar(Vector3(-2.86,2.49,1.12),Vector3(-2.86,2.30,.12),.05,"dg_steel")
	bar(Vector3(-2.86,2.30,.12),Vector3(-2.86,.0,.12),.05,"dg_steel")
	# 지붕 위 간판. 뒤에서 버팀목이 받친다
	var s: Vector2 = town.extent("dg_name")
	town.crate("dg_name","dg_beam",Vector3(.10,2.96,.52),.06,0.,false)
	for x: float in [-1.3,.1,1.5]:
		bar(Vector3(x,2.86,.42),Vector3(x,2.96+s.y,.48),.05,"dg_beam")
		bar(Vector3(x,3.30,-.40),Vector3(x,3.50,.46),.035,"dg_beam")
	# 벽과 기둥
	wall("dg_wall",Vector2(-2.99,0),Vector2(2.99,0),2.28,3.10)
	wall("dg_wood",Vector2(-2.99,0),Vector2(2.99,0),0.,2.28,[[.12,5.86,0.,2.28]])
	for x: float in [-2.93,-1.88,1.88,2.93]:
		slab("dg_beam",Vector3(x,0,.0),Vector3(.12,2.56,.14))
	slab("dg_beam",Vector3(0,2.24,.02),Vector3(5.9,.12,.12))
	deck("dg_steel",-1.86,1.86,-.10,.06,.024)
	# 문 양쪽의 붙박이 유리와 바깥 진열대
	for k: Array in [[-1.86],[.64]]:
		once("dg_door",Vector3(k[0],2.25,-.02),Vector3.RIGHT,Vector3.DOWN)
		pane(Vector3(k[0]+.1,2.15,-.03),Vector3.RIGHT,Vector2(1.03,1.40),node)
	for k: Array in [[-2.87,-1.94],[1.94,2.87]]:
		once("dg_door",Vector3(k[0],2.25,-.02),Vector3.RIGHT,Vector3.DOWN,Vector2(k[1]-k[0],2.25))
		pane(Vector3(k[0]+.08,2.15,-.03),Vector3.RIGHT,Vector2(k[1]-k[0]-.16,1.40),node)
	# 두 층으로 쌓은 뽑기 기계
	slab("dg_beam",Vector3(-2.02,0,.34),Vector3(1.24,.16,.42))
	for i in 4:
		town.crate("dg_gacha","dg_red",Vector3(-2.49+i*.31,.16,.36),.34,0.,false,Vector2(.30,.67))
	for i in 3:
		town.crate("dg_gacha","dg_red",Vector3(-2.33+i*.32,.84,.34),.34,0.,false,Vector2(.30,.67))
	# 긴 의자와 라무네를 마시는 아이
	bench(Vector3(1.75,0,.52),1.55)
	town.actor("dangler_ramune",Vector3(1.42,.0,.50),.12,.2)
	bar(Vector3(2.05,.44,.50),Vector3(2.05,.60,.50),.045,"dg_steel")
	# 나붙은 천과 바람개비
	for k: Array in [[-1.62,1.02],[2.62,1.02]]:
		var f: Vector2 = town.extent("dg_flag")*.62
		dangle(Vector3(k[0],2.44,k[1]),0.,func() -> void:
			once("dg_flag",Vector3(-f.x*.5,0,0),Vector3.RIGHT,Vector3.DOWN,f))
	slab("dg_wood",Vector3(.98,.0,.30),Vector3(.52,.62,.30))
	for i in 6:
		pinwheel(Vector3(.78+i*.082,1.05+.10*(i%2),.24+.10*(i%3)),dice.randf_range(-.4,.4))
	slab("dg_board",Vector3(.98,.62,.30),Vector3(.48,.06,.26))
	town.lamp(Vector3(-.2,2.15,.85),"ffcf90",1.1,3.2)
	town.lamp(Vector3(.4,3.7,1.7),"ffd9a4",1.1,3.6)
	town.lamp(Vector3(-2.2,1.9,1.1),"ffdcae",.7,2.4)
	# 지붕 너머 감나무와 빨래
	var e: Vector2 = town.extent("dg_kaki1")
	once("dg_kaki1",Vector3(-2.95,9.0,-6.6),Vector3.RIGHT,Vector3.DOWN,e*1.45)
	# 지붕에 얹은 빨래 너는 마루
	slab("dg_beam",Vector3(2.12,3.62,-1.9),Vector3(1.6,.05,1.3))
	for x: float in [1.36,2.88]:
		for z: float in [-1.3,-2.5]:
			bar(Vector3(x,3.0,z),Vector3(x,3.64,z),.06,"dg_beam")
			bar(Vector3(x,3.64,z),Vector3(x,4.36 if z>-2. else 5.35,z),.05,"dg_beam")
	bar(Vector3(1.36,4.30,-1.3),Vector3(2.88,4.30,-1.3),.04,"dg_beam")
	bar(Vector3(1.36,4.0,-1.3),Vector3(2.88,4.0,-1.3),.03,"dg_beam")
	wash = piece(Vector3(2.12,5.28,-2.5),0.,func() -> void:
		var l: Vector2 = town.extent("dg_laundry")*1.2
		once("dg_laundry",Vector3(-l.x*.5,0,0),Vector3.RIGHT,Vector3.DOWN,l))

func bench(at: Vector3,w: float) -> void:
	slab("dg_bench",at+Vector3(0,.40,0),Vector3(w,.045,.36))
	for x: float in [-.42,.42]:
		for z: float in [-.12,.12]:
			slab("dg_beam",at+Vector3(x*w,0,z),Vector3(.05,.40,.05))
		slab("dg_beam",at+Vector3(x*w,.14,0),Vector3(.035,.04,.24))

# ---- 가게 안
func shop_(_node: Node3D) -> void:
	const Z := -.05
	deck("dg_doma",-HALF,HALF,BACK,Z,.02)
	deck("dg_ceil",-HALF-.3,HALF+.3,BACK,.0,LID)
	wall("dg_wall",Vector2(-HALF,Z),Vector2(-HALF,BACK),0.,LID)
	wall("dg_wall",Vector2(HALF,BACK),Vector2(HALF,Z),0.,LID)
	wall("dg_wall",Vector2(HALF,-.02),Vector2(-HALF,-.02),0.,LID,[[.06,HALF*2.-.06,0.,2.26]])
	# 뒷벽: 왼쪽은 사탕 병이 늘어선 창, 오른쪽은 안방
	wall("dg_wall",Vector2(-HALF,BACK),Vector2(HALF,BACK),0.,LID,[[.16,HALF+NOOK-.10,.86,2.22],[HALF+NOOK,HALF*2.-.08,.0,2.22]])
	for x: float in [-HALF+.05,NOOK-.05,HALF-.05]:
		slab("dg_beam",Vector3(x,0,BACK+.02),Vector3(.13,LID,.13))
	for x: float in [-HALF+.05,HALF-.05]:
		slab("dg_beam",Vector3(x,0,-2.0),Vector3(.12,LID,.12))
	slab("dg_beam",Vector3(0,2.22,BACK+.02),Vector3(HALF*2.,.12,.12))
	for z: float in [-.9,-2.0,-3.1]:
		slab("dg_beam",Vector3(0,LID-.14,z),Vector3(HALF*2.,.14,.12))
	# 창틀과 병 선반 셋
	for x: float in [-2.76,-1.87,-1.02]:
		slab("dg_wood",Vector3(x,.86,BACK),Vector3(.045,1.36,.05))
	slab("dg_wood",Vector3(-1.89,1.53,BACK-.02),Vector3(1.8,.03,.03))
	for j in 3:
		var y := .84+j*.45
		slab("dg_wood",Vector3(-1.89,y,BACK+.17),Vector3(1.86,.028,.28))
		quiet(piece(Vector3.ZERO,0.,func() -> void:
			for i in 6:
				jar(Vector3(-2.65+i*.305,y+.028,BACK+.17+.02*(i%2)),(i*3+j*5)%8,1.)))
	slab("dg_wood",Vector3(-1.89,.02,BACK+.20),Vector3(1.86,.80,.36))
	for i in 3:
		slab("dg_beam",Vector3(-2.50+i*.61,.12,BACK+.385),Vector3(.55,.60,.012))
		slab("dg_iron",Vector3(-2.50+i*.61,.56,BACK+.395),Vector3(.10,.025,.02))
	# 가운데 낮은 진열대. 층층이 비스듬한 상자다
	slab("dg_wood",Vector3(-.09,.02,-2.0),Vector3(1.62,.40,1.30))
	slab("dg_wood",Vector3(-.09,.42,-2.0),Vector3(1.62,.20,.50))
	slab("dg_board",Vector3(-.09,.62,-2.0),Vector3(1.66,.025,.50))
	for i in 5:
		bin_(Vector3(-.89+i*.322,.43,-1.74),Vector3.RIGHT,Vector3.BACK,.31,.38,(i*3+1)%16,i%6)
		bin_(Vector3(.71-i*.322,.43,-2.26),Vector3.LEFT,Vector3.FORWARD,.31,.38,(i*5+2)%16,(i+2)%6)
	for i in 5:
		if i==2:
			jar(Vector3(-.09,.645,-2.0),6,1.15)
			continue
		jar(Vector3(-.75+i*.33,.645,-2.02+.03*(i%2)),[1,5,0,3,7][i],.86)
	for i in 3:
		packs(Vector3(-.60+i*.42,.645,-1.90),Vector3.RIGHT,Vector3.BACK,.22,.10,[8,12,15][i],.2)
	# 왼쪽 벽: 턱마다 상자를 얹은 층층대
	for j in 3:
		var y := .40+j*.30
		var d := .42-j*.02
		slab("dg_wood",Vector3(-HALF+.02+(d+.28-j*.12)*.5,y-.03,-2.28),Vector3(d+.28-j*.12,.03,2.5))
		for i in 7:
			bin_(Vector3(-HALF+.02+(.26-j*.12),y,-1.10-i*.345),Vector3.FORWARD,Vector3.RIGHT,.335,.40,(i*7+j*4+3)%16,(i+j)%6 if (i+j)%2==0 else -1)
	for z: float in [-1.05,-2.28,-3.50]:
		slab("dg_beam",Vector3(-HALF+.33,.02,z),Vector3(.62,.36,.05))
	for i in 5:
		var toy := "dg_toy%d"%(i%4)
		once(toy,Vector3(-HALF+.02,1.98,-1.12-i*.36),Vector3.FORWARD,Vector3.DOWN)
		once("dg_toy%d"%((i+2)%4),Vector3(-HALF+.035,1.56,-1.20-i*.36),Vector3.FORWARD,Vector3.DOWN)
	# 오른쪽 벽: 냉동고, 유리문 냉장고, 뽑기판
	slab("dg_steel",Vector3(HALF-.36,.02,-.86),Vector3(.66,.78,1.36))
	once("dg_ice",Vector3(HALF-.70,.80,-1.54),Vector3.BACK,Vector3.DOWN,Vector2(1.36,.78))
	slab("dg_iron",Vector3(HALF-.36,.80,-.86),Vector3(.60,.03,1.30))
	town.crate("dg_fridge","dg_steel",Vector3(HALF-.32,.02,-2.10),.58,-PI*.5,false)
	town.lamp(Vector3(HALF-.85,1.35,-2.10),"cfe0d8",.55,1.5)
	once("dg_kuji",Vector3(HALF-.02,1.76,-3.62),Vector3.BACK,Vector3.DOWN)
	once("dg_calendar",Vector3(HALF-.02,2.0,-1.20),Vector3.BACK,Vector3.DOWN)
	slab("dg_wood",Vector3(HALF-.20,.02,-3.30),Vector3(.36,.60,.70))
	for i in 2:
		bin_(Vector3(HALF-.03,.62,-3.62+i*.33),Vector3.BACK,Vector3.LEFT,.32,.34,[11,6][i],4 if i else -1)
	town.actor("plucker_reach",Vector3(HALF-.62,.02,-3.36),PI*.5,.1)
	town.actor("homeward_crouch",Vector3(-.36,.02,-1.02),PI,.35)
	# 천장에 매단 것들
	for k: Array in [["dg_kite0",-1.2,-1.45,.2],["dg_kite1",1.35,-2.55,-.25],["dg_balloon",.55,-1.45,0.],["dg_balloon",-.35,-3.1,.6],["dg_balloon",.75,-1.60,1.2],["dg_fox",-1.95,-3.1,.3],["dg_toy1",1.75,-1.45,.4],["dg_toy2",-2.1,-1.5,.5]]:
		var s: Vector2 = town.extent(k[0])*(.72 if "kite" in k[0] else .80)
		dangle(Vector3(k[1],LID-.14,k[2]),k[3],func() -> void:
			slab("dg_iron",Vector3(0,-.12,0),Vector3(.006,.12,.006))
			if k[0]=="dg_balloon":
				for q in 3:
					var b := Basis(Vector3.UP,q*PI/3.)
					once(k[0],b*Vector3(-s.x*.5,-.12,0),b.x,Vector3.DOWN,s)
			else:
				once(k[0],Vector3(-s.x*.5,-.12,0),Vector3.RIGHT,Vector3.DOWN,s)
				once(k[0],Vector3(s.x*.5,-.12,-.004),Vector3.LEFT,Vector3.DOWN,s))
	lamp_(Vector3(.15,1.94,-1.35),LID-.14,.9,true)
	lamp_(Vector3(1.35,2.0,-3.15),LID-.14,.55)
	# 뒷마당에서 드는 볕. 병을 지난 빛은 빛판에 찍어 둔 색으로 퍼진다
	ray = SpotLight3D.new()
	ray.transform = Transform3D(Basis.IDENTITY,Vector3(-2.55,5.55,-8.9)).looking_at(Vector3(-1.86,1.50,BACK),Vector3.UP)
	ray.light_color = Color("fff2dc")
	ray.light_energy = 15.
	ray.spot_range = 12.
	ray.spot_angle = 10.5
	ray.spot_attenuation = .1
	ray.spot_angle_attenuation = .2
	ray.light_projector = town.skin("dg_rays").get_shader_parameter("art")
	ray.light_cull_mask = ROOM
	ray.shadow_caster_mask = ROOM
	ray.shadow_enabled = true
	ray.shadow_bias = .02
	ray.shadow_blur = .5
	ray.light_volumetric_fog_energy = 1.0
	town.stage.add_child(ray)

# ---- 안방. 신을 벗고 오르는 마루라 들어가지는 않는다
func nook_(_node: Node3D) -> void:
	deck("dg_tatami",NOOK,HALF,DEEP,BACK-.45,SILL)
	deck("dg_board",NOOK,HALF,BACK-.45,BACK+.10,SILL)
	town.face("dg_board",Vector3(NOOK,SILL,BACK+.10),Vector3.RIGHT,Vector3.DOWN,Vector2(HALF-NOOK,.12))
	town.face("dg_beam",Vector3(NOOK,SILL-.12,BACK+.04),Vector3.RIGHT,Vector3.DOWN,Vector2(HALF-NOOK,SILL-.12))
	deck("dg_ceil",NOOK-.2,HALF+.2,DEEP-.1,BACK,LID)
	wall("dg_room",Vector2(NOOK,DEEP),Vector2(HALF,DEEP),SILL,LID)
	wall("dg_room",Vector2(HALF,DEEP),Vector2(HALF,BACK),SILL,LID)
	wall("dg_room",Vector2(NOOK,BACK-.06),Vector2(NOOK,DEEP),SILL,LID,[[.35,2.2,SILL,2.0]])
	for z: float in [BACK-.40,BACK-1.35,BACK-2.27]:
		slab("dg_beam",Vector3(NOOK,SILL,z),Vector3(.07,1.62,.07))
	slab("dg_beam",Vector3(NOOK,2.0,(BACK+DEEP)*.5),Vector3(.08,.09,BACK-DEEP))
	# 디딤돌과 벗어 둔 신
	slab("dg_steel",Vector3(1.35,.02,BACK+.32),Vector3(.80,.14,.34))
	for x: float in [1.18,1.28]:
		slab("dg_iron",Vector3(x,.16,BACK+.32),Vector3(.075,.05,.22))
	# 할머니와 돈통, 방석
	slab("dg_pad",Vector3(.62,SILL,BACK-.16),Vector3(.46,.04,.40))
	town.actor("obaba_doze",Vector3(.62,.02,BACK-.08),-.15,.0)
	slab("dg_board",Vector3(-.12,SILL,BACK-.22),Vector3(.62,.22,.34))
	town.crate("dg_till","dg_wood",Vector3(-.24,SILL+.22,BACK-.22),.20,0.,false)
	jar(Vector3(.08,SILL+.22,BACK-.20),2,.8)
	slab("dg_paper",Vector3(.02,SILL+.22,BACK-.08),Vector3(.10,.02,.08))
	# 고양이
	slab("dg_pad",Vector3(1.95,SILL,BACK-.20),Vector3(.50,.05,.42))
	cat = piece(Vector3(1.95,SILL+.05,BACK-.16),.0,func() -> void:
		var s: Vector2 = town.extent("dg_cat")*.86
		once("dg_cat",Vector3(-s.x*.5,s.y,0),Vector3.RIGHT,Vector3.DOWN,s))
	# 고타쓰와 텔레비전, 찻장
	slab("dg_quilt",Vector3(1.10,SILL,-5.45),Vector3(1.24,.30,1.0))
	slab("dg_board",Vector3(1.10,SILL+.30,-5.45),Vector3(.86,.035,.66))
	slab("dg_steel",Vector3(1.00,SILL+.335,-5.40),Vector3(.07,.08,.07))
	lathe("dg_jar1",Vector3(1.28,SILL+.335,-5.50),[[0.,.05],[.05,.10],[.07,.11]])
	slab("dg_wood",Vector3(2.40,SILL,-5.95),Vector3(.60,.42,.44))
	var tv := piece(Vector3(2.36,SILL+.42,-5.90),-.55,func() -> void:
		town.crate("dg_tv","dg_beam",Vector3.ZERO,.36,0.,false,town.extent("dg_tv")*.86))
	tv.position.y = SILL+.42
	tube_ = town.lamp(Vector3(2.05,SILL+.75,-5.45),"a8c8d8",.6,1.8)
	town.crate("dg_chest","dg_beam",Vector3(.30,SILL,DEEP+.22),.40,0.,false)
	once("dg_calendar",Vector3(1.55,1.85,DEEP+.02),Vector3.RIGHT,Vector3.DOWN)
	lamp_(Vector3(1.0,1.92,-5.3),LID,.95)

# ---- 뒷마당
func yard_(_node: Node3D) -> void:
	const Y := -10.4
	town.face("dg_dusk",Vector3(-4.6,5.6,Y),Vector3.RIGHT,Vector3.DOWN,Vector2(8.6,6.45),Vector2.ZERO,null,Vector2i.ONE,true)
	deck("dg_doma",-HALF,NOOK+.6,Y,BACK,-.02)
	once("dg_fence",Vector3(-4.2,1.42,-9.4),Vector3.RIGHT,Vector3.DOWN)
	wall("dg_side",Vector2(-HALF-.02,BACK),Vector2(-HALF-.02,Y),0.,4.)
	once("dg_kaki0",Vector3(-3.9,3.9,-8.9),Vector3.RIGHT,Vector3.DOWN,town.extent("dg_kaki0")*.86)
	for i in 4:
		slab("dg_steel",Vector3(-2.55+i*.36,.0,-6.6-.1*(i%2)),Vector3(.22,.18+.05*(i%3),.22))
	for child in town.stage.get_children():
		if child is GeometryInstance3D:
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ---- 유리 미닫이 두 짝. 양쪽으로 밀린다
func entrance() -> void:
	for side in 2:
		var door := Node3D.new()
		add_child(door)
		doors.append(door)
		town.stage = door
		town.bins = {}
		var s := Vector2(.64,2.25)
		for z: float in [-.018,.018]:
			once("dg_door",Vector3(-s.x*.5,s.y,z),Vector3.RIGHT,Vector3.DOWN,s)
		for x: float in [-s.x*.5,s.x*.5]:
			town.face("dg_beam",Vector3(x,s.y,-.018),Vector3.BACK,Vector3.DOWN,Vector2(.036,s.y))
		town.pack()
		for node in door.get_children():
			node.layers = 4|ROOM
			node.set_instance_shader_parameter("fold",Vector4(0,0,1.2,-2.))
		pane(Vector3(-.27,2.15,0),Vector3.RIGHT,Vector2(.54,1.40),door)

# ---- 걷는 자리
func covers(p: Vector3) -> bool:
	return near and p.z<.75 and p.z>DEEP and absf(p.x)<3. and p.y<7.

func allows(p: Vector3) -> bool:
	if p.z<.12 and p.z>-.40 and gap<.8:
		return false
	for w: Array in WAYS:
		if p.x>=w[0] and p.x<=w[1] and p.z>=w[2] and p.z<=w[3]:
			return true
	return false

func stand(_p: Vector3) -> float:
	return 0.

# ---- 움직임
func tick(delta: float,at: Vector3) -> void:
	var p := to_local(at)
	near = absf(p.x)<24. and p.z<14.
	visible = near
	if not near:
		return
	if hold>=0.:
		wanted = hold>.5
	else:
		wanted = p.z>-1.0 and p.z<(1.6 if not wanted else 1.9) and absf(p.x)<(1.0 if p.z>0. else .9)
	gap = move_toward(gap,1. if wanted else 0.,delta/1.1)
	settle()
	var now: float = floorf(town.clock*15.)/15.
	# 바람이 한 번씩 골목을 지나간다
	var gust := .25+.75*pow(maxf(0.,sin(now*.37)*sin(now*.23+1.)),1.5)
	for i in wheels.size():
		wheels[i].rotation.z += delta*(1.2+13.*gust)*(1.+.3*sin(i*2.1))
	for i in hung_.size():
		hung_[i].rotation.z = (.012+.05*gust)*sin(now*(1.1+.13*(i%5))+i*1.7)
	wash.rotation.x = .05+.16*gust*sin(now*1.7)
	cat.scale = Vector3(1.,1.+.03*sin(now*1.5),1.)
	tube_.light_energy = .45+.22*sin(floorf(now*4.)*12.9)*sin(floorf(now*4.)*3.7)
	ray.light_energy = 15.*(1.+.05*sin(now*.5)+.03*sin(now*1.3))

func settle() -> void:
	for side in 2:
		doors[side].position = Vector3((side*2-1)*(.32+.60*smoothstep(0.,1.,gap)),.02,-.09)
