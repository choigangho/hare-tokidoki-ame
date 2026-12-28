extends "res://pixel/Shop.gd"
## 술 가게 潮待酒店. 검게 그을린 비늘판을 댄 키 큰 목조집이고, 길가의 큰 창이 천장까지 술병으로 차 있다.
## 꾸밈은 됫술집의 정석 그대로다: 됫병 선반, 거적 두른 술통, 통 위에 널을 얹은 선술 자리, 됫박에 넘치게 따르는 술.
## 큰 널문은 늘 닫혀 있고 그 안의 낮은 쪽문으로 허리를 숙여 드나든다(stand 가 눈높이를 낮춘다).
## 볼거리는 병을 지나온 빛이다. 저녁볕이 창의 병 사이로 들며 바닥에 풀빛과 밤빛 무늬를 던진다(bottle.gdshader).
## 이 노드의 +z 가 거리, +x 가 서쪽이다.
const LOT := [-4.6,.4,1]
const WALK := [Vector2(-3.44,2.),Vector2(-3.44,3.7),Vector2(-3.44,5.4),Vector2(-1.7,5.7),Vector2(-3.1,5.9),Vector2(-3.1,8.25),Vector2(-1.7,8.3),Vector2(-3.1,8.2),Vector2(-3.1,5.9),Vector2(-3.44,5.3),Vector2(-3.44,3.4),Vector2(-3.44,2.),Vector2(-6.,.6)]
const FILM := {"clock":9.,"take":[[0.,Vector3(-8.6,1.6,-1.),Vector3(-2.4,2.9,4.2)],[4.,Vector3(-4.8,1.6,.2),Vector3(-1.9,2.1,4.4)],[7.4,Vector3(-3.5,1.6,2.),Vector3(-3.3,1.4,5.)],[9.6,Vector3(-3.44,1.6,3.1),Vector3(-3.44,1.2,6.)],[11.2,Vector3(-3.44,1.27,4.2),Vector3(-3.3,1.,7.)],[12.8,Vector3(-3.42,1.58,5.),Vector3(-2.4,1.3,8.6)],[15.6,Vector3(-3.1,1.6,5.5),Vector3(-1.5,1.3,7.4)],[19.,Vector3(-2.9,1.6,5.8),Vector3(-1.2,1.2,7.4)],[24.4,Vector3(-3.05,1.6,6.6),Vector3(-1.4,1.15,7.4)],[27.,Vector3(-3.05,1.6,7.7),Vector3(-1.9,1.2,9.4)],[34.,Vector3(-2.7,1.55,8.2),Vector3(-1.7,1.15,9.4)],[37.,Vector3(-3.,1.6,8.25),Vector3(-1.6,1.5,4.4)],[43.,Vector3(-3.05,1.58,8.3),Vector3(-1.5,1.6,4.3)]]}
const ROOM := 8192
const AMBIENT := 1.35
const HALF := 2.34
const BACK := -6.3
const CEIL := 3.47
const PANES := [-2.34,.42,.42,3.36]      # 큰 창: 왼쪽, 오른쪽, 아래, 위
const GATE := [.5,1.6875,2.59]           # 큰 널문: 왼쪽, 너비, 높이
const HOLE := [.969,1.719,1.70]          # 쪽문: 왼쪽, 오른쪽, 높이
const BAR := Vector3(-.75,1.,-2.78)
const TOP := .93
var room: Node3D
var outer: Node3D
var rack: Node3D
var door: Node3D
var ball: Node3D
var lamps: Array[Node3D] = []
var glass_: Node3D
var ray: SpotLight3D
var dice := RandomNumberGenerator.new()

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "sake"
	own = true
	deep = -BACK
	position = at
	rotation.y = PI
	name = "sake"
	dice.seed = 77
	town.street.add_child(self)
	town.eye.cull_mask |= ROOM
	town.under.cull_mask |= ROOM
	var kept: Dictionary = town.bins
	town.bins = {}
	outer = Node3D.new()
	outer.transform = transform
	town.street.add_child(outer)
	town.stage = outer
	town.lamp_layers = 7
	building()
	town.pack()
	town.bins = {}
	room = Node3D.new()
	add_child(room)
	town.stage = room
	town.lamp_layers = ROOM
	walls()
	racks()
	standing()
	counter()
	town.pack()
	town.bins = {}
	rack = Node3D.new()
	add_child(rack)
	town.stage = rack
	window()
	town.pack()
	paint(room)
	paint(rack)
	for node in rack.get_children():
		if node is GeometryInstance3D:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	entrance()
	town.stage = town.street
	town.lamp_layers = 0
	town.bins = kept
	settle()

func paint(node: Node) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			child.layers = ROOM
			child.set_instance_shader_parameter("fold",Vector4(0,0,AMBIENT,-2.))
		paint(child)

func part(at: Vector3,parent: Node3D) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	town.stage = node
	return node

func slab(title: String,flank: String,at: Vector3,size_in: Vector3) -> void:
	town.crate(title,flank,at,size_in.z,0.,false,Vector2(size_in.x,size_in.y))

# 물레로 돌린 물건. shape 는 아래에서 위로 [높이, 반지름], 그림은 한 바퀴를 감싼다.
func lathe(title: String,shader: String,at: Vector3,shape: Array,turned := 0.,sides := 10) -> void:
	town.skin(title,shader)
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = town.bins[title]
	var top: float = shape[-1][0]
	for i in shape.size()-1:
		var a: Array = shape[i]
		var b: Array = shape[i+1]
		var lift := atan2(a[1]-b[1],b[0]-a[0])
		for n in sides:
			var v := []
			for k: Array in [[0,b],[1,b],[1,a],[0,a]]:
				var u: float = float(n+k[0])/sides
				var t := turned-PI+u*TAU
				var o := Vector3(sin(t),0,cos(t))
				v.append([at+o*k[1][1]+Vector3.UP*k[1][0],(o*cos(lift)+Vector3.UP*sin(lift)).normalized(),Vector2(u,1.-k[1][0]/top),Vector3(cos(t),0,-sin(t))])
			for j: int in [0,1,2,0,2,3]:
				tool.set_normal(v[j][1])
				tool.set_tangent(Plane(v[j][3],1.))
				tool.set_uv(v[j][2])
				tool.add_vertex(v[j][0])

func bottle(at: Vector3,facing: float,kind := -1) -> void:
	const TALL := [[0.,.049],[.012,.0525],[.225,.0525],[.262,.043],[.300,.022],[.318,.0165],[.372,.0165],[.374,.0185],[.400,.0185]]
	var n: int = kind if kind>=0 else [0,0,1,2,3,3,4,5][dice.randi()%8]
	lathe("sk_b%d"%n,"bottle",at,TALL,facing+dice.randf_range(-.28,.28),9)

func shelf_of(from: Vector3,to: Vector3,facing: float,pitch := .118,gaps := .06) -> void:
	var l := (to-from).length()
	var n := int(l/pitch)
	var kind := dice.randi()%6
	for i in n:
		if dice.randf()<.22:
			kind = dice.randi()%6
		if dice.randf()>gaps:
			bottle(from.lerp(to,(i+.5)/n)+Vector3(dice.randf_range(-.008,.008),0,dice.randf_range(-.008,.008)),facing,kind)

func pane(at: Vector3,right: Vector3,size_in: Vector2,parent: Node3D) -> void:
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
	node.layers = 1

# ---- 거리에서 보이는 건물
func building() -> void:
	var s: Vector2 = town.extent("sk_front")
	town.face("sk_front",Vector3(-2.5,s.y,0),Vector3.RIGHT,Vector3.DOWN,s)
	slab("sk_beam","sk_beam",Vector3(0,6.84,.10),Vector3(5.,.16,.22))
	slab("sk_beam","sk_beam",Vector3(0,3.44,.06),Vector3(5.,.17,.16))
	for x: float in [-2.42,-.03,2.42]:
		slab("sk_beam","sk_beam",Vector3(x,3.61,.10),Vector3(.12,.10,.22))
	town.crate("sk_name","sk_beam",Vector3(-.35,3.74,.07),.08)
	# 큰 창: 돌 받침, 굵은 틀, 가는 살
	var p := PANES
	town.face("kb_stone",Vector3(p[0],p[2],.02),Vector3.RIGHT,Vector3.DOWN,Vector2(p[1]-p[0],p[2]))
	slab("sk_beam","sk_beam",Vector3((p[0]+p[1])*.5,p[2]-.03,.03),Vector3(p[1]-p[0],.09,.16))
	for i in 5:
		slab("sk_beam","sk_beam",Vector3(lerpf(p[0]+.03,p[1]-.02,i/4.),p[2],0),Vector3(.085 if i in [0,4] else .045,p[3]-p[2]+.1,.09))
	for y: float in [1.40,2.38]:
		slab("sk_beam","sk_beam",Vector3((p[0]+p[1])*.5,y,0),Vector3(p[1]-p[0],.04,.07))
	pane(Vector3(p[0],p[3]+.1,.0),Vector3.RIGHT,Vector2(p[1]-p[0],p[3]-p[2]+.1),outer)
	# 큰 널문과 그 위의 교창
	var g := GATE
	town.face("sk_gate",Vector3(g[0],g[2],.0),Vector3.RIGHT,Vector3.DOWN,town.extent("sk_gate"))
	for x: float in [g[0]-.03,g[0]+g[1]+.05]:
		slab("sk_beam","sk_beam",Vector3(x,0,.02),Vector3(.12,CEIL,.14))
	slab("sk_beam","sk_beam",Vector3(g[0]+g[1]*.5,g[2],.02),Vector3(g[1]+.1,.11,.14))
	for i in 12:
		slab("sk_beam","sk_beam",Vector3(g[0]+.07+i*.14,g[2]+.1,.0),Vector3(.03,.70,.04))
	pane(Vector3(g[0],3.44,-.03),Vector3.RIGHT,Vector2(g[1],.75),outer)
	town.face("kb_stone",Vector3(g[0],.02,0),Vector3.RIGHT,Vector3.BACK,Vector2(g[1],.34))
	# 옆에 내놓은 빈 병 궤짝
	town.lamp(Vector3(1.35,2.5,.75),"ffd49a",.8,2.8)
	town.lamp(Vector3(-1.,4.2,1.2),"ffcf98",.6,3.6)
	town.pack()
	town.bins = {}
	ball = part(Vector3(1.38,3.36,.62),outer)
	town.loose("sk_ball",Vector3(0,-.70,0))
	town.stage = outer
	slab("sk_beam","sk_beam",Vector3(1.38,3.36,.36),Vector3(.05,.05,.62))

# ---- 방
func walls() -> void:
	const Z := -.08
	town.face("sk_floor",Vector3(-HALF,.02,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(HALF*2.,Z-BACK))
	town.face("sk_ceil",Vector3(-HALF,CEIL,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(HALF*2.,Z-BACK))
	town.face("sk_wall",Vector3(-HALF,CEIL,Z),Vector3.FORWARD,Vector3.DOWN,Vector2(Z-BACK,CEIL))
	town.face("sk_wall",Vector3(HALF,CEIL,BACK),Vector3.BACK,Vector3.DOWN,Vector2(Z-BACK,CEIL))
	town.face("sk_wall",Vector3(-HALF,CEIL,BACK),Vector3.RIGHT,Vector3.DOWN,Vector2(HALF*2.,CEIL))
	town.face("sk_gate",Vector3(GATE[0]+GATE[1],GATE[2],Z),Vector3.LEFT,Vector3.DOWN,town.extent("sk_gate"))
	for x: float in [HOLE[0],HOLE[1]]:
		town.face("sk_beam",Vector3(x,HOLE[2],0),Vector3.FORWARD,Vector3.DOWN,Vector2(-Z,HOLE[2]-.12))
	town.face("sk_beam",Vector3(HOLE[0],HOLE[2],Z),Vector3.RIGHT,Vector3.BACK,Vector2(HOLE[1]-HOLE[0],-Z))
	town.face("sk_beam",Vector3(HOLE[0],.125,Z),Vector3.RIGHT,Vector3.BACK,Vector2(HOLE[1]-HOLE[0],-Z))
	slab("sk_beam","sk_beam",Vector3((GATE[0]+HALF)*.5,GATE[2],Z-.03),Vector3(HALF-GATE[0]+.1,.12,.10))
	slab("sk_beam","sk_beam",Vector3(GATE[0]-.02,0,Z-.04),Vector3(.13,CEIL,.12))
	for z: float in [-1.5,-3.2,-4.75]:
		slab("sk_beam","sk_beam",Vector3(0,CEIL-.24,z),Vector3(HALF*2.,.24,.18))
	for z: float in [-1.5,-4.75]:
		slab("sk_beam","sk_beam",Vector3(HALF-.05,0,z),Vector3(.11,CEIL,.15))
	town.crate("sk_poster","sk_wood",Vector3(HALF-.02,1.35,-.92),.012,-PI*.5)
	town.lamp(Vector3(.9,2.9,-1.2),"ffcf94",.45,3.6)
	town.lamp(Vector3(.95,2.2,-2.6),"ffc88a",.55,2.6)
	town.lamp(Vector3(-.6,3.,-3.9),"ffcf94",.40,4.)
	# 창의 병을 지나온 볕. 병 그림자 무늬를 실어 바닥에 던진다
	var from := Vector3(1.1,4.5,3.9)
	var aim := Vector3(-.35,.0,-2.0)
	ray = SpotLight3D.new()
	ray.transform = Transform3D(Basis.IDENTITY,from).looking_at(aim,Vector3.UP)
	ray.light_color = Color("ffdcae")
	ray.light_energy = 9.
	ray.spot_range = 12.
	ray.spot_angle = 23.
	ray.spot_attenuation = .1
	ray.spot_angle_attenuation = .3
	var im: Image = town.picture("sk_cast")
	im.generate_mipmaps()
	ray.light_projector = ImageTexture.create_from_image(im)
	ray.light_cull_mask = ROOM
	ray.shadow_enabled = true
	ray.shadow_bias = .04
	ray.light_volumetric_fog_energy = .6
	room.add_child(ray)
	# 바깥에서 병의 등으로 드는 저녁빛
	for k: Array in [[-1.7,1.2],[-.4,1.2],[-1.05,2.6]]:
		town.lamp(Vector3(k[0],k[1],.85),"ffd9a6",1.3,2.4).light_volumetric_fog_energy = 0.

# 길가 창의 다섯 층 선반
func window() -> void:
	var p := PANES
	var mid: float = (p[0]+p[1])*.5
	var w: float = p[1]-p[0]
	for i in 6:
		var y: float = p[2]+.03+i*.53
		slab("sk_wood","sk_wood",Vector3(mid,y-.03,-.24),Vector3(w,.03,.28))
		if i<6:
			for k in 2:
				if k==1 and i in [2,3]:      # 눈높이 두 층은 한 줄만 두어 안이 들여다보인다
					continue
				shelf_of(Vector3(p[0]+.05,y,-.17-.13*k),Vector3(p[1]-.05,y,-.17-.13*k),0. if k==0 else PI,.128 if i in [2,3] else .118,.10)
	for x: float in [p[0]+.02,mid,p[1]-.02]:
		slab("sk_wood","sk_wood",Vector3(x,p[2],-.24),Vector3(.035,p[3]-p[2]+.1,.27))
	slab("sk_wood","sk_wood",Vector3(mid,0,-.24),Vector3(w,p[2],.28))

# 동쪽 벽의 됫병 선반과 서쪽 벽의 술통
func racks() -> void:
	for y: float in [.30,.83,1.36,1.89,2.42]:
		slab("sk_wood","sk_wood",Vector3(-HALF+.13,y-.03,-2.55),Vector3(.26,.03,3.9))
		shelf_of(Vector3(-HALF+.13,y,-.72),Vector3(-HALF+.13,y,-4.4),PI*.5,.122,.09)
	for z: float in [-.62,-1.9,-3.2,-4.5]:
		slab("sk_wood","sk_wood",Vector3(-HALF+.13,.02,z),Vector3(.25,2.86,.035))
	slab("sk_wood","sk_wood",Vector3(-HALF+.13,2.86,-2.55),Vector3(.28,.03,3.9))
	town.crate("sk_menu","sk_beam",Vector3(HALF-.02,2.30,-3.05),.03,-PI*.5)
	const CASK := [[0.,.27],[.05,.30],[.28,.315],[.51,.30],[.56,.27]]
	for k: Array in [[-2.45,.10,0],[-3.12,.10,1],[-3.79,.10,0],[-2.78,.68,1],[-3.45,.68,0]]:
		var at := Vector3(HALF-.36,k[1],k[0])
		lathe("sk_barrel%d"%k[2],"dot",at,CASK,-PI*.5+.12*sin(k[0]*9.)+PI*.5,16)
		town.face("sk_lid",at+Vector3(-.28,.555,-.28),Vector3.RIGHT,Vector3.BACK,Vector2(.56,.56),Vector2.ZERO,null,Vector2i.ONE,true)
	slab("sk_beam","sk_beam",Vector3(HALF-.36,.02,-3.12),Vector3(.62,.08,2.1))
	# 문 옆에 쌓은 빈 병 궤짝
	for k: Array in [[0.,-1.05,.06],[1.,-1.03,-.05],[0.,-1.62,-.1]]:
		town.crate("sk_crate","sk_crate_side",Vector3(HALF-.24,.02+k[0]*.3125,k[1]),.34,-PI*.5+k[2])
		for i in 3:
			for j in 2:
				if k[0]>0. or k[1]<-1.5:
					bottle(Vector3(HALF-.33+j*.15,.12+k[0]*.3125,k[1]-.13+i*.13),i*2.,[1,3][j])

# ---- 통 위에 널을 얹은 선술 자리
func standing() -> void:
	var b := BAR
	const TUB := [[0.,.23],[.3,.25],[.955,.29]]
	for x: float in [-.52,.52]:
		lathe("sk_tub","dot",Vector3(b.x+x,.02,b.z),TUB,.8*x,14)
	slab("sk_wood","sk_wood",Vector3(b.x,b.y-.045,b.z),Vector3(1.72,.045,.50))
	town.actor("oldhand_bow",Vector3(b.x-.42,.02,b.z-.52),.0,0.)
	town.actor("docker_nibble",Vector3(b.x+.40,.02,b.z-.50),-.10,.35)
	town.actor("caller_label",Vector3(-1.35,.02,-1.20),-PI*.5-.35,.2)
	masu(Vector3(b.x+.20,b.y,b.z-.10),-.2)
	var kept: Dictionary = town.bins
	town.bins = {}
	glass_ = part(Vector3(b.x-.36,b.y,b.z-.17),room)
	masu(Vector3.ZERO,.15)
	town.pack()
	town.bins = kept
	town.stage = room
	const CAN := [[0.,.043],[.004,.047],[.076,.047],[.08,.043]]
	for k: Array in [[.42,-.13,0,0.],[.55,.06,1,0.],[-.02,.10,2,0.],[-.02,.10,0,.08]]:
		lathe("sk_can%d"%k[2],"dot",Vector3(b.x+k[0],b.y+k[3],b.z+k[1]),CAN,.4*k[0],12)
	bottle(Vector3(b.x+.04,b.y,b.z-.02),.2,0)
	shade(Vector3(b.x+.05,1.98,b.z+.05),1.7,3.6,true)

func shade(at: Vector3,energy: float,reach: float,shadow := false) -> void:
	var pivot := part(Vector3(at.x,CEIL-.02,at.z),room)
	var kept: Dictionary = town.bins
	town.bins = {}
	town.crate("ut_black","ut_black",Vector3(0,at.y+.26-CEIL,0),.012,0.,false,Vector2(.012,CEIL-at.y-.26))
	town.pack()
	town.bins = kept
	town.loose("sk_lamp",Vector3(0,at.y-CEIL,0))
	town.lamp(Vector3(0,at.y-CEIL-.03,0),"ffd596",energy,reach,shadow)
	for node in pivot.get_children():
		if node is GeometryInstance3D:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamps.append(pivot)
	town.stage = room

# 됫박 속의 잔. 넘친 술이 됫박에 고인다
func masu(at: Vector3,turned: float) -> void:
	town.crate("sk_masu","sk_masu",at,.0875,turned)
	lathe("sk_cup","bottle",at+Vector3(0,.025,0),[[0.,.023],[.088,.030],[.0881,0.]],turned,12)

# ---- 안쪽 계산대. 주인이 됫박 속 잔에 넘치게 따른다
func counter() -> void:
	const Z := -4.86
	slab("sk_wood","sk_wood",Vector3(-.72,.02,Z),Vector3(3.2,TOP-.07,.44))
	slab("sk_beam","sk_beam",Vector3(-.72,TOP-.05,Z),Vector3(3.26,.05,.54))
	for i in 5:
		slab("sk_beam","sk_beam",Vector3(-2.2+i*.74,.02,Z+.225),Vector3(.05,TOP-.07,.02))
	town.actor("brewer_brim",Vector3(-.42,.02,Z-.44),0.,.05)
	masu(Vector3(-.42,TOP,Z+.07),.1)
	for k: Array in [[-.10,.10,.2],[.06,.01,-.1]]:
		masu(Vector3(k[0],TOP,Z+k[1]),k[2])
	town.loose("sk_radio",Vector3(-1.65,TOP,Z-.04))
	const JAR := [[0.,.105],[.01,.115],[.27,.115],[.315,.085],[.325,.085],[.327,.095],[.375,.095],[.376,0.]]
	for k: Array in [[.32,-.03,.1],[.60,.03,-.15]]:
		lathe("sk_jar","bottle",Vector3(k[0],TOP,Z+k[1]),JAR,k[2],16)
	const CAN := [[0.,.043],[.004,.047],[.076,.047],[.08,.043]]
	for j in 4:      # 피라미드로 쌓은 통조림
		for i in 4-j:
			lathe("sk_can%d"%((i+j)%3),"dot",Vector3(-1.32+i*.10+j*.05,TOP+j*.081,Z+.06),CAN,.3*i,12)
	# 뒷벽: 젖빛 창 앞에 늘어선 병
	town.face("sk_glow",Vector3(-2.2,2.75,BACK+.02),Vector3.RIGHT,Vector3.DOWN,Vector2(3.2,1.875),Vector2(0,0))
	for y: float in [.98,1.55,2.12]:
		slab("sk_wood","sk_wood",Vector3(-.6,y-.03,BACK+.16),Vector3(3.3,.03,.22))
		shelf_of(Vector3(-2.2,y,BACK+.17),Vector3(1.0,y,BACK+.17),0.,.125,.08)
	slab("sk_wood","sk_wood",Vector3(-.6,.02,BACK+.18),Vector3(3.3,.93,.30))
	for x: float in [-2.25,-.6,1.05]:
		slab("sk_beam","sk_beam",Vector3(x,.95,BACK+.15),Vector3(.05,1.95,.22))
	for x: float in [-1.6,.3]:
		town.lamp(Vector3(x,1.9,BACK+.05),"ffc870",1.0,1.9)
	town.crate("sk_wicket","sk_beam",Vector3(1.72,.02,BACK+.03),.05,0.,false)
	shade(Vector3(-.40,2.02,Z+.10),.95,3.2)

# ---- 쪽문
func entrance() -> void:
	door = part(Vector3(HOLE[0]+.01,.125,-.10),self)
	town.bins = {}
	var s := Vector2(HOLE[1]-HOLE[0]-.02,HOLE[2]-.135)
	for z: float in [-.02,.02]:
		town.face("sk_wicket",Vector3(0,s.y,z),Vector3.RIGHT,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
	for x: float in [0.,s.x]:
		town.face("sk_beam",Vector3(x,s.y,-.02),Vector3.BACK,Vector3.DOWN,Vector2(.04,s.y))
	town.face("sk_beam",Vector3(0,s.y,-.02),Vector3.RIGHT,Vector3.BACK,Vector2(s.x,.04))
	town.pack()
	for node in door.get_children():
		node.layers = 4      # 방의 볕이 바깥쪽 면에 무늬를 던지지 않게
		node.set_instance_shader_parameter("fold",Vector4(0,0,1.1,-2.))

# ---- 걷는 자리
func covers(p: Vector3) -> bool:
	return near and p.z<1. and p.z>BACK and absf(p.x)<2.5 and p.y<3.

# 쪽문을 지날 때 허리를 숙인다
func stand(p: Vector3) -> float: return -.34*exp(-pow((p.z+.05)/.40,2.)) if p.z<.99 and absf(p.x-1.344)<.6 else 0.

func allows(p: Vector3) -> bool:
	if p.z>.50:
		return true
	if p.z>-.55:
		return p.x>HOLE[0]+.22 and p.x<HOLE[1]-.22 and (p.z>.32 or gap>.8)
	if p.z>-2.15:
		return p.x>-1.15 and p.x<1.68
	if p.z>-3.80:
		return p.x>.42 and p.x<1.46
	return p.z>-4.30 and p.x>-1.7 and p.x<1.46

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
		wanted = p.z>BACK and p.z<(1.5 if not wanted else 1.8) and (p.z<-.1 or absf(p.x-1.344)<.7)
	gap = move_toward(gap,1. if wanted else 0.,delta/1.05)
	settle()
	var now: float = floorf(town.clock*15.)/15.
	ball.rotation.z = .018*sin(now*.8)+.010*sin(now*2.1)
	for i in lamps.size():
		lamps[i].rotation.z = .008*sin(now*.9+i*2.)+.02*sin(gap*PI)*sin(now*2.4+i)
	var sip: float = fposmod(town.clock*8./56.,1.)
	glass_.visible = sip<.46 or sip>.82
	ray.light_energy = 9.*(1.+.04*sin(now*.6)+.03*sin(now*1.7))

func settle() -> void:
	door.rotation.y = 1.55*smoothstep(0.,1.,smoothstep(.08,1.,gap))
