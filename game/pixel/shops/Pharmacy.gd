extends "res://pixel/Shop.gd"
## 약재 가게 葛葉堂. 회칠한 두꺼운 벽에 기와를 마름모로 붙인 곳간(土蔵) 한 채다. 문짝이 벽만큼 두껍고 늘 활짝 젖혀져 있다.
## 단층이지만 천장이 높다. 오른쪽 벽이 통째로 작은 서랍이고, 높은 창에서 떨어지는 볕 한 줄기가 그 위를 지난다.
## 서랍 하나는 사다리에 오른 사람의 손을 따라 열렸다 닫힌다. 저울은 가루가 얹힐 때마다 기운다.
## 이 노드의 +z 가 거리, +x 가 동쪽이다.
const LOT := [1.5,6.5,-1]
const WALK := [Vector2(4.,-1.7),Vector2(4.,-4.2),Vector2(3.0,-4.35),Vector2(3.0,-7.0),Vector2(5.2,-7.05),Vector2(5.2,-4.3),Vector2(4.,-4.2),Vector2(4.,-1.8),Vector2(1.2,-.4)]
const FILM := {"clock":2.,"take":[[0.,Vector3(1.0,1.60,1.00),Vector3(4.6,2.90,-3.4)],[4.5,Vector3(3.2,1.60,-.40),Vector3(4.2,2.90,-3.4)],[7.5,Vector3(3.95,1.60,-1.80),Vector3(4.1,1.60,-6.0)],[10.5,Vector3(4.0,1.60,-3.75),Vector3(5.4,2.10,-7.0)],[14.,Vector3(3.9,1.60,-4.25),Vector3(6.4,2.90,-6.2)],[19.,Vector3(3.05,1.60,-4.60),Vector3(6.3,2.70,-6.3)],[24.,Vector3(3.00,1.55,-5.60),Vector3(4.2,.80,-5.9)],[29.,Vector3(3.10,1.55,-6.95),Vector3(3.3,1.00,-8.4)],[34.,Vector3(4.10,1.55,-7.05),Vector3(4.3,.95,-8.5)],[39.,Vector3(5.15,1.55,-6.95),Vector3(5.0,2.30,-8.9)],[43.,Vector3(5.20,1.60,-6.00),Vector3(2.6,4.60,-5.8)],[48.,Vector3(5.20,1.60,-4.50),Vector3(3.0,1.70,-6.6)]]}
const ROOM := 8192       # 술 가게와 같은 층. 길 건너다
const HALF := 2.35       # 벽 두께를 뺀 안쪽
const THICK := .32       # 앞벽의 두께
const BACK := -6.35
const TOP := 4.70
const PORCH := [-.56,.56]
const RACK := Vector3(HALF-.42,.28,-4.02)      # 서랍 벽의 왼쪽 아래(뒤쪽 끝에서 본 앞쪽 끝)
const WAYS := [
	[-2.4,2.4,.7,.95,0.,0.,0],[-.20,.20,-1.0,.95,0.,0.,0],[-1.30,1.45,-1.20,-.72,0.,0.,0],[-1.30,-.72,-3.75,-.72,0.,0.,0],[.98,1.45,-3.75,-.72,0.,0.,0],[-1.30,1.45,-3.75,-3.45,0.,0.,0]]
var floors: Array[Node3D] = []
var door: Node3D
var ray: SpotLight3D
var dusk: SpotLight3D
var hung_: Array[Node3D] = []
var draw_: Node3D
var arm_: Node3D
var pans: Array[Node3D] = []
var wheel_: Node3D
var ember: OmniLight3D
var girl: MeshInstance3D
var dice := RandomNumberGenerator.new()

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "drug"
	own = true
	deep = -BACK
	position = at
	name = "drug"
	dice.seed = 25
	town.street.add_child(self)
	var kept: Dictionary = town.bins
	town.eye.cull_mask |= ROOM
	town.under.cull_mask |= ROOM
	storey(1,0.,front_)
	storey(ROOM,1.15,shop_)
	storey(ROOM,1.15,moving_)
	entrance()
	town.stage = town.street
	town.lamp_layers = 0
	town.bins = kept
	settle()

func storey(mask: int,ambient: float,make: Callable) -> Node3D:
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
	return node

func paint(node: Node,mask: int,ambient: float) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			child.layers = mask
			child.set_instance_shader_parameter("fold",Vector4(0,0,ambient,-2.))
		paint(child,mask,ambient)

func slab(title: String,at: Vector3,size_in: Vector3,flank := "") -> void:
	town.crate(title,flank if flank else title,at,size_in.z,0.,true,Vector2(size_in.x,size_in.y))

func block(title: String,o: Vector3,r: Vector3,out: Vector3,s: Vector3) -> void:
	var up := Vector3.UP
	var j := Vector2(dice.randf(),dice.randf())
	town.face(title,o+out*s.z+up*s.y,r,-up,Vector2(s.x,s.y),j)
	town.face(title,o+up*s.y,r,out,Vector2(s.x,s.z),j)
	town.face(title,o+out*s.z,r,-out,Vector2(s.x,s.z),j)
	town.face(title,o+up*s.y,out,-up,Vector2(s.z,s.y),j)
	town.face(title,o+r*s.x+out*s.z+up*s.y,-out,-up,Vector2(s.z,s.y),j)

func bar(a: Vector3,b: Vector3,w := .03,title := "kp_iron") -> void:
	var y := (b-a).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z)<.9 else Vector3.UP).normalized()
	var z := x.cross(y)
	for k: Array in [[x,z],[z,-x],[-x,-z],[-z,x]]:
		town.face(title,b+(k[1]-k[0])*w*.5,k[0],-y,Vector2(w,a.distance_to(b)),Vector2(dice.randf(),dice.randf()))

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

func sheet_(title: String,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	town.skin(title)
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = town.bins[title]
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

func lathe(title: String,at: Vector3,prof: Array) -> void:
	town.skin(title)
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = town.bins[title]
	const N := 16
	var h: float = maxf(prof[-1][0]-prof[0][0],.001)
	for j in prof.size()-1:
		for i in N:
			var v := []
			for k: Array in [[j,i],[j,i+1],[j+1,i+1],[j+1,i]]:
				var t: float = TAU*k[1]/N
				var o := Vector3(cos(t),0,-sin(t))
				var slant: float = prof[j][1]-prof[j+1][1]
				v.append([at+o*prof[k[0]][1]+Vector3.UP*prof[k[0]][0],(o*maxf(prof[j+1][0]-prof[j][0],.0001)+Vector3.UP*slant).normalized(),Vector2(k[1]/float(N),1.-(prof[k[0]][0]-prof[0][0])/h)])
			for q: int in [0,2,1,0,3,2]:
				tool.set_normal(v[q][1])
				tool.set_tangent(Plane(Vector3(-sin(TAU*i/N),0,-cos(TAU*i/N)),1.))
				tool.set_uv(v[q][2])
				tool.add_vertex(v[q][0])

func beam(from: Vector3,to: Vector3,angle: float,energy: float,mask: int,casters: int) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.transform = Transform3D(Basis.IDENTITY,from).looking_at(to,Vector3.UP)
	l.light_color = Color("ffc486")
	l.light_energy = energy
	l.spot_range = 15.
	l.spot_angle = angle
	l.spot_attenuation = .1
	l.spot_angle_attenuation = .3
	l.light_cull_mask = mask
	l.shadow_caster_mask = casters
	l.shadow_enabled = true
	l.shadow_bias = .02
	l.shadow_blur = .6
	l.light_volumetric_fog_energy = 1.
	town.stage.add_child(l)
	return l

func quiet(node: Node3D) -> Node3D:
	for child in node.get_children():
		if child is GeometryInstance3D:
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

# ---- 거리에서 보이는 겉
func front_(node: Node3D) -> void:
	wall("kp_plaster",Vector2(-2.5,0),Vector2(2.5,0),1.18,3.0,[[1.94,3.06,1.18,2.36]])
	wall("kp_plaster",Vector2(-2.5,0),Vector2(2.5,0),3.0,5.05,[[2.02,2.98,3.55,4.40]])
	wall("kp_namako",Vector2(-2.5,.05),Vector2(-.56,.05),0.,1.18)
	wall("kp_namako",Vector2(.56,.05),Vector2(2.5,.05),0.,1.18)
	for k: Array in [[-1.53,1.94],[1.53,1.94]]:
		slab("kp_plaster",Vector3(k[0],1.16,.03),Vector3(k[1],.06,.10))
		slab("kp_dark",Vector3(k[0],0,.05),Vector3(k[1],.12,.07))
	# 문과 창의 두꺼운 속
	for r: Array in [[-.56,.56,0.,2.36],[-.48,.48,3.55,4.40]]:
		for k: Array in [[r[0],1.],[r[1],-1.]]:
			sheet_("kp_plaster",Vector3(k[0],r[2],0. if k[1]<0. else -THICK),Vector3(k[0],r[2],-THICK if k[1]<0. else 0.),Vector3(k[0],r[3],-THICK if k[1]<0. else 0.),Vector3(k[0],r[3],0. if k[1]<0. else -THICK))
		sheet_("kp_plaster",Vector3(r[0],r[3],-THICK),Vector3(r[1],r[3],-THICK),Vector3(r[1],r[3],0),Vector3(r[0],r[3],0))
		if r[2]>1.:
			sheet_("kp_plaster",Vector3(r[0],r[2],0),Vector3(r[1],r[2],0),Vector3(r[1],r[2],-THICK),Vector3(r[0],r[2],-THICK))
	# 젖혀 둔 두꺼운 문짝 둘과 높은 창의 문짝 둘. 가장자리를 층층이 깎아 맞물리게 한다
	for k: float in [-1.,1.]:
		for step in 3:
			slab("kp_plaster",Vector3(k*.99,.06+step*.03,.13+step*.055),Vector3(.80-step*.07,2.30-step*.06,.056))
		town.crate("kp_thick","kp_plaster",Vector3(k*.99,.13,.30),.05,0.,false,Vector2(.62,2.14))
		for y: float in [.55,1.85]:
			bar(Vector3(k*.60,y,.03),Vector3(k*.60,y+.16,.03),.06,"kp_iron")
		slab("kp_plaster",Vector3(k*.76,3.50,.10),Vector3(.50,.94,.09))
		slab("kp_plaster",Vector3(k*.76,3.54,.17),Vector3(.42,.86,.06))
	for i in 7:      # 높은 창의 쇠창살
		bar(Vector3(-.36+i*.12,3.55,-.16),Vector3(-.36+i*.12,4.40,-.16),.022,"kp_iron")
	slab("kp_plaster",Vector3(0,-.02,.10),Vector3(1.24,.09,.34))
	# 처마. 회반죽으로 두 겹 말아 올리고 기와를 얹는다
	for i in 3:
		slab("kp_plaster",Vector3(0,4.92+i*.09,.05+i*.08),Vector3(5.0+i*.05,.10,.16+i*.12))
	sheet_("kp_roof",Vector3(-2.6,5.20,.72),Vector3(2.6,5.20,.72),Vector3(2.6,6.05,-1.0),Vector3(-2.6,6.05,-1.0))
	sheet_("kp_dark",Vector3(2.6,5.16,.72),Vector3(-2.6,5.16,.72),Vector3(-2.6,5.16,.1),Vector3(2.6,5.16,.1))
	for i in 21:
		var x := -2.5+i*.25
		bar(Vector3(x,5.235,.74),Vector3(x,6.07,-.98),.07,"kp_roof")
		lathe("kp_iron",Vector3(x,5.19,.74),[[0.,.01],[.02,.045],[.07,.045],[.09,.01]])
	# 문 위의 나무 차양과 간판
	sheet_("kp_wood",Vector3(-1.5,2.62,.62),Vector3(1.5,2.62,.62),Vector3(1.5,2.86,.06),Vector3(-1.5,2.86,.06))
	sheet_("kp_dark",Vector3(1.5,2.59,.62),Vector3(-1.5,2.59,.62),Vector3(-1.5,2.83,.06),Vector3(1.5,2.83,.06))
	for x: float in [-1.35,1.35]:
		bar(Vector3(x,2.36,.04),Vector3(x,2.62,.56),.05,"kp_dark")
	town.crate("kp_name","kp_dark",Vector3(0,2.88,.14),.08,0.,false)
	town.crate("kp_bag","kp_dark",Vector3(2.12,1.72,.42),.10,PI*.5,true)
	bar(Vector3(2.12,3.05,.02),Vector3(2.12,3.05,.80),.035,"kp_iron")
	for z: float in [.18,.66]:
		bar(Vector3(2.12,2.95,z),Vector3(2.12,3.05,z),.014,"kp_iron")
	once("kp_flag",Vector3(-2.36,2.72,.03),Vector3.RIGHT,Vector3.DOWN)
	# 볕에 내놓은 약재 바구니
	for i in 2:
		var x := -2.0+i*.02
		slab("kp_dark",Vector3(x,.24+i*.0,.42),Vector3(.10,.02,.5) if i else Vector3(.62,.03,.46))
	for z: float in [.24,.60]:
		bar(Vector3(-2.26,0,z),Vector3(-2.26,.24,z),.04,"kp_dark")
		bar(Vector3(-1.74,0,z),Vector3(-1.74,.24,z),.04,"kp_dark")
	tray(Vector3(-2.0,.27,.42),1)
	town.lamp(Vector3(0,2.45,.75),"ffcf90",.9,2.6)
	town.lamp(Vector3(1.4,3.2,1.0),"ffdcae",.8,3.0)

# 약재를 편 네모난 나무 상자
func tray(at: Vector3,n: int,s := .47) -> void:
	var d := s*.75
	slab("kp_wood",at,Vector3(s,.02,d))
	for k: float in [-1.,1.]:
		slab("kp_wood",at+Vector3(k*(s*.5-.007),0,0),Vector3(.014,.065,d))
		slab("kp_wood",at+Vector3(0,0,k*(d*.5-.007)),Vector3(s,.065,.014))
	once("kp_herb%d"%n,at+Vector3(-s*.5+.014,.045,-d*.5+.014),Vector3.RIGHT,Vector3.BACK,Vector2(s-.028,d-.028))

func jar(at: Vector3,n: int,s := 1.) -> void:
	lathe("kp_jar%d"%n,at,[[0.,.062*s],[.02*s,.078*s],[.19*s,.080*s],[.225*s,.055*s],[.235*s,.055*s]])
	lathe("kp_jar%d"%n,at+Vector3.UP*.23*s,[[0.,.066*s],[.018*s,.066*s],[.03*s,.03*s],[.045*s,.016*s],[.06*s,.018*s],[.066*s,.002]])

# ---- 가게 안
func shop_(node: Node3D) -> void:
	slab("kp_dark",Vector3(PORCH[0]+.55-SLIDE*.5,2.33,-THICK-.04),Vector3(1.24+SLIDE,.09,.09))      # 문이 매달려 가는 홈대
	const Z := -THICK
	deck("kp_floor",-HALF,HALF,BACK,.02,.015)
	deck("kp_ceil",-HALF,HALF,BACK,Z,TOP)
	wall("kp_inner",Vector2(-HALF,Z),Vector2(-HALF,BACK),0.,TOP)
	wall("kp_inner",Vector2(HALF,BACK),Vector2(HALF,Z),0.,TOP)
	wall("kp_inner",Vector2(-HALF,BACK),Vector2(HALF,BACK),0.,TOP)
	wall("kp_inner",Vector2(HALF,Z),Vector2(-HALF,Z),0.,3.0,[[1.79,2.91,0.,2.36]])
	wall("kp_inner",Vector2(HALF,Z),Vector2(-HALF,Z),3.0,TOP,[[1.87,2.83,3.55,4.40]])
	# 굵은 들보와 기둥
	for z: float in [-1.15,-2.75,-4.35,-5.85]:
		slab("kp_dark",Vector3(0,3.62,z),Vector3(HALF*2.,.24,.20))
		slab("kp_dark",Vector3(0,TOP-.14,z),Vector3(HALF*2.,.14,.12))
		slab("kp_dark",Vector3(0,3.86,z),Vector3(.16,TOP-4.0,.16))
	bar(Vector3(0,TOP-.07,Z),Vector3(0,TOP-.07,BACK),.16,"kp_dark")
	for x: float in [-HALF+.06,HALF-.06]:
		for z: float in [Z-.07,-2.75,BACK+.07]:
			slab("kp_dark",Vector3(x,0,z),Vector3(.13,TOP,.14))
	drawers()
	left_()
	desk()
	# 가운데 평상 위의 약재 바구니
	slab("kp_wood",Vector3(.13,.42,-2.35),Vector3(1.10,.05,1.60))
	for x: float in [-.36,.62]:
		for z: float in [-1.62,-3.08]:
			slab("kp_dark",Vector3(x,0,z),Vector3(.08,.42,.08))
	slab("kp_dark",Vector3(.13,.16,-2.35),Vector3(1.0,.03,1.5))
	for i in 6:
		tray(Vector3(-.13+(i%2)*.52,.47,-1.85-(i/2)*.52),[0,1,3,2,5,4][i],.49)
	for i in 5:
		jar(Vector3(-.25+i*.20,.19,-2.0-(i%2)*.7),[3,0,1,3,4][i],.72)
	# 들보에 매단 약초
	for i in 15:
		var z: float = [-1.15,-2.75,-4.35][i%3]
		var x := -1.9+(i/3)*.62+dice.randf_range(-.1,.1)
		var n := (i*3+i/4)%4
		var b := piece(Vector3(x,3.62,z+.02),dice.randf_range(-.5,.5),func() -> void:
			var s: Vector2 = town.extent("kp_bunch%d"%n)*1.25
			bar(Vector3.ZERO,Vector3(0,-.12,0),.006,"kp_iron")
			for k in 2:
				var d := Basis(Vector3.UP,k*PI*.5).x
				once("kp_bunch%d"%n,Vector3(0,-.06,0)-d*s.x*.5,d,Vector3.DOWN,s))
		hung_.append(b)
	for k: Array in [[Vector3(.13,2.15,-2.35),1.05,true],[Vector3(-.5,1.85,-4.75),.95,false]]:
		hung_.append(quiet(piece(Vector3(k[0].x,3.62,k[0].z),0.,func() -> void:
			var h: float = town.extent("kp_lamp").y
			slab("kp_iron",Vector3(0,k[0].y+h-3.62,0),Vector3(.012,3.62-k[0].y-h,.012))
			town.loose("kp_lamp",Vector3(0,k[0].y-3.62,0))
			town.lamp(Vector3(0,k[0].y-3.65,0),"ffc478",k[1],3.4,k[2]))))
	ray = beam(Vector3(-2.6,7.0,5.4),Vector3(1.75,1.75,-3.1),12.,9.,ROOM,ROOM)
	dusk = beam(Vector3(-1.4,2.9,4.6),Vector3(.1,.2,-2.0),13.,3.4,ROOM,ROOM)

# 오른쪽 벽의 작은 서랍들. 가로 스물두 칸, 세로 열일곱 칸
func drawers() -> void:
	var w := 5.28
	var h := 3.40
	var x := HALF-.40
	var z0 := -.62
	slab("kp_dark",Vector3(HALF-.20,0,z0-w*.5),Vector3(.46,.26,w+.08))
	slab("kp_dark",Vector3(HALF-.20,.26+h,z0-w*.5),Vector3(.50,.07,w+.12))
	for z: float in [z0+.02,z0-w-.02]:
		slab("kp_dark",Vector3(HALF-.20,.26,z),Vector3(.44,h,.04))
	once("kp_chest",Vector3(x,.26+h,z0-w),Vector3.BACK,Vector3.DOWN,Vector2(w,h))
	for r in 17:
		slab("kp_dark",Vector3(x-.006,.26+r*.2-.004,z0-w*.5),Vector3(.018,.012,w))
		for q in 22:
			slab("kp_iron",Vector3(x-.010,.26+r*.2+.055,z0-(q+.5)*.24),Vector3(.018,.030,.040))
	for q in 23:
		slab("kp_dark",Vector3(x-.006,.26,z0-q*.24),Vector3(.018,h,.012))
	# 사다리. 위의 쇠막대에 걸려 옆으로 밀린다
	bar(Vector3(x-.10,3.20,z0),Vector3(x-.10,3.20,z0-w),.028,"kp_brass")
	for k: float in [-.22,.22]:
		bar(Vector3(x-.62,0,LADDER.z+k),Vector3(x-.10,3.26,LADDER.z+k),.045,"kp_wood")
	for i in 11:
		var t := (i+1)*.27/3.26
		bar(Vector3(x-.62+.52*t,3.26*t,LADDER.z-.22),Vector3(x-.62+.52*t,3.26*t,LADDER.z+.22),.034,"kp_wood")

const LADDER := Vector3(1.50,1.02,-3.14)       # 사다리에 선 사람의 발
func left_() -> void:
	var x := -HALF+.20
	# 낮은 장과 사기 단지 선반
	slab("kp_wood",Vector3(x+.04,.02,-2.55),Vector3(.46,.80,3.2))
	slab("kp_wood",Vector3(x+.05,.82,-2.55),Vector3(.52,.05,3.3))
	for i in 5:
		slab("kp_dark",Vector3(x+.275,.10,-1.24-i*.655),Vector3(.012,.64,.60))
		slab("kp_brass",Vector3(x+.285,.40,-1.0-i*.655),Vector3(.014,.10,.02))
	for k in 4:
		var y := 1.30+k*.40
		slab("kp_wood",Vector3(x-.06,y-.03,-2.55),Vector3(.30,.03,3.2))
		for i in 15:
			var z := -1.08-i*.21
			if (i*7+k*5)%11==0:
				continue
			jar(Vector3(x-.05+dice.randf_range(-.02,.02),y,z),(i/3+k*2)%5,dice.randf_range(.86,1.12))
	for z: float in [-.96,-2.55,-4.14]:
		slab("kp_dark",Vector3(x-.06,.86,z),Vector3(.28,1.95,.035))
	for i in 5:
		jar(Vector3(x+.05,.87,-1.2-i*.19),(i*2+1)%5,1.35)
	for i in 7:
		slab("kp_paper",Vector3(x+.10,.87+i*.011,-2.45),Vector3(.26,.010,.20))
	for i in 6:
		once("kp_packet",Vector3(x-.02+(i%2)*.16,.876,-2.75-(i/2)*.17),Vector3.BACK,Vector3.LEFT,Vector2(.12,.15))
	# 약절구와 유리 깔때기
	lathe("kp_iron",Vector3(x+.06,.87,-3.55),[[0.,.07],[.02,.05],[.05,.055],[.15,.09],[.16,.08],[.06,.02]])
	bar(Vector3(x+.06,.93,-3.55),Vector3(x+.12,1.14,-3.50),.024,"kp_brass")
	once("kp_chart",Vector3(-HALF+.02,3.40,-1.6),Vector3.FORWARD,Vector3.DOWN)
	once("kp_scroll",Vector3(-HALF+.02,3.36,-3.2),Vector3.FORWARD,Vector3.DOWN)
	# 기다리는 걸상
	slab("kp_wood",Vector3(-1.62,.42,-.70),Vector3(1.05,.05,.32))
	for a: float in [-2.06,-1.18]:
		slab("kp_dark",Vector3(a,0,-.70),Vector3(.06,.42,.28))
	town.actor("cougher_wait",Vector3(-1.62,0,-.66),PI*.86,.2)

# 안쪽 마루. 앉은책상에 저울, 옆에서는 약연을 굴린다
func desk() -> void:
	slab("kp_dark",Vector3(-.0,0,-5.10),Vector3(HALF*2.-.1,.36,2.30))
	slab("kp_wood",Vector3(-.0,.36,-3.98),Vector3(HALF*2.-.1,.06,.12))
	for i in 5:
		var s: Vector2 = town.extent("kp_tatami")
		once("kp_tatami",Vector3(-HALF+.04+i*.90,.425,BACK+.02),Vector3.RIGHT,Vector3.BACK,Vector2(.90,2.30))
	slab("kp_wood",Vector3(.22,.68,-4.62),Vector3(1.15,.045,.44))
	for x: float in [-.30,.74]:
		slab("kp_wood",Vector3(x,.42,-4.62),Vector3(.045,.26,.40))
	town.actor("herbalist_weigh",Vector3(.22,.42,-5.10),0.,.0)
	for i in 4:
		once("kp_packet",Vector3(.40+i*.10,.728,-4.80),Vector3.RIGHT,Vector3.BACK,Vector2(.085,.11))
	jar(Vector3(.70,.725,-4.62),0,.62)
	jar(Vector3(.70,.725,-4.74),4,.55)
	# 낮은 살대 칸막이
	for k in 3:
		once("kp_lattice",Vector3(.95,.86,-4.22-k*.36),Vector3.FORWARD,Vector3.DOWN,Vector2(.36,.44))
		once("kp_lattice",Vector3(.95,.86,-4.58-k*.36),Vector3.BACK,Vector3.DOWN,Vector2(.36,.44))
	# 약연
	piece(MILL,0.,func() -> void:
		for k: float in [-1.,1.]:
			for i in 6:
				var a := -1.05+i*.35
				var b := a+.35
				sheet_("kp_iron",Vector3(k*.05,.30-cos(a)*.24,sin(a)*.34),Vector3(k*.05,.30-cos(b)*.24,sin(b)*.34),Vector3(k*.012,.255-cos(b)*.20,sin(b)*.31),Vector3(k*.012,.255-cos(a)*.20,sin(a)*.31))
				sheet_("kp_iron",Vector3(k*.05,.30-cos(b)*.24,sin(b)*.34),Vector3(k*.05,.30-cos(a)*.24,sin(a)*.34),Vector3(k*.03,.02,sin(a)*.25),Vector3(k*.03,.02,sin(b)*.25))
		slab("kp_wood",Vector3(0,0,0),Vector3(.20,.03,.50)))
	town.actor("grinder__roll",MILL+Vector3(0,0,-.42),0.,.0)
	# 화로 위에서 달이는 약
	lathe("kp_iron",POT,[[0.,.16],[.02,.20],[.22,.24],[.24,.24],[.24,.20],[.20,.18]])
	lathe("kp_brass",POT+Vector3.UP*.22,[[0.,.17],[.01,.17],[.012,.01]])
	lathe("kp_dark",POT+Vector3.UP*.26,[[0.,.08],[.05,.12],[.12,.115],[.16,.075],[.17,.08],[.19,.03],[.21,.02],[.23,.022],[.235,.002]])
	bar(POT+Vector3(.09,.36,0),POT+Vector3(.20,.44,0),.03,"kp_dark")
	ember = town.lamp(POT+Vector3(0,.27,.16),"ff7a38",.6,1.3)
	# 뒷벽: 위패처럼 모신 선반, 족자, 장
	slab("kp_wood",Vector3(1.55,.42,BACK+.20),Vector3(1.05,1.10,.36))
	for i in 3:
		for k in 3:
			slab("kp_dark",Vector3(1.55+(k-1)*.34,.47+i*.35,BACK+.385),Vector3(.31,.31,.012))
			slab("kp_brass",Vector3(1.55+(k-1)*.34,.61+i*.35,BACK+.395),Vector3(.06,.018,.012))
	for i in 4:
		jar(Vector3(1.18+i*.25,1.52,BACK+.18),[2,0,4,1][i],1.25)
	once("kp_scroll",Vector3(-.10,2.35,BACK+.02),Vector3.RIGHT,Vector3.DOWN,Vector2(.72,.94))
	slab("kp_dark",Vector3(-1.45,2.30,BACK+.16),Vector3(1.3,.035,.28))
	for i in 5:
		jar(Vector3(-1.92+i*.24,2.335,BACK+.16),(i*3+2)%5,1.1)
	once("kp_chart",Vector3(-1.95,2.10,BACK+.02),Vector3.RIGHT,Vector3.DOWN)
	town.lamp(Vector3(1.4,1.9,-5.2),"ffb870",.5,2.0)

const MILL := Vector3(-1.10,.43,-4.55)
const POT := Vector3(1.55,.43,-4.60)
# 움직이는 것: 서랍, 저울, 약연의 바퀴, 사다리 위의 사람
func moving_(_node: Node3D) -> void:
	girl = town.actor("herbgirl_drawer",LADDER,PI*.5,.0)
	draw_ = piece(Vector3.ZERO,0.,func() -> void:
		slab("kp_wood",Vector3(.15,-.078,0),Vector3(.30,.012,.20))
		slab("kp_wood",Vector3(.15,-.078,.098),Vector3(.30,.12,.010))
		slab("kp_wood",Vector3(.15,-.078,-.098),Vector3(.30,.12,.010))
		once("kp_herb0",Vector3(.02,.0,-.09),Vector3.RIGHT,Vector3.BACK,Vector2(.28,.18))
		slab("kp_wood",Vector3(-.004,-.086,0),Vector3(.018,.172,.212))
		once("kp_drawer",Vector3(-.0145,.086,-.106),Vector3.BACK,Vector3.DOWN,Vector2(.212,.172)))
	# 놋쇠 저울
	lathe("kp_wood",SCALE,[[0.,.09],[.02,.09],[.03,.02],[.035,.004]])
	bar(SCALE+Vector3.UP*.02,SCALE+Vector3.UP*.36,.014,"kp_brass")
	arm_ = piece(SCALE+Vector3.UP*.36,0.,func() -> void:
		bar(Vector3(-.17,0,0),Vector3(.17,0,0),.012,"kp_brass")
		bar(Vector3(0,0,.004),Vector3(0,-.10,.004),.006,"kp_iron")
		lathe("kp_brass",Vector3(0,-.01,0),[[0.,.012],[.02,.016],[.03,.003]]))
	for i in 2:
		pans.append(piece(Vector3.ZERO,0.,func() -> void:
			for a in 3:
				bar(Vector3.ZERO,Vector3(cos(a*TAU/3.)*.055,-.20,sin(a*TAU/3.)*.055),.003,"kp_brass")
			lathe("kp_brass",Vector3(0,-.215,0),[[0.,.02],[.012,.058],[.016,.060],[.010,.045]])
			lathe("kp_paper" if i==1 else "kp_iron",Vector3(0,-.206,0),[[0.,.034],[.012 if i==1 else .03,.020],[.020 if i==1 else .034,.003]])))
	wheel_ = piece(MILL,0.,func() -> void:
		for i in 12:
			var a := TAU*i/12.
			var b := TAU*(i+1)/12.
			for k: float in [-1.,1.]:
				var p := Vector3(k*.012,cos(a)*.15,sin(a)*.15)
				var q := Vector3(k*.012,cos(b)*.15,sin(b)*.15)
				if k<0.:
					sheet_("kp_iron",Vector3(k*.02,0,0),p,q,Vector3(k*.02,0,0))
				else:
					sheet_("kp_iron",Vector3(k*.02,0,0),q,p,Vector3(k*.02,0,0))
		bar(Vector3(-.17,0,0),Vector3(.17,0,0),.028,"kp_wood"))
	steam(POT+Vector3(0,.70,0),Vector2(.42,.8),.34,5.,"f0e2c6")

const SCALE := Vector3(.05,.725,-4.62)

# ---- 문. 벽 안쪽을 타고 왼쪽으로 미끄러지는 격자 미닫이. 안으로 여닫으면 왼쪽 통로로 가는 몸이 문짝을 뚫고 지나간다
const SLIDE := 1.13
func entrance() -> void:
	door = Node3D.new()
	door.position = Vector3(PORCH[0]+.01,.05,-THICK-.04)
	add_child(door)
	town.stage = door
	town.bins = {}
	var s := Vector2(1.10,2.26)
	once("kp_door",Vector3(0,s.y,.02),Vector3.RIGHT,Vector3.DOWN,s)
	once("kp_door",Vector3(s.x,s.y,-.02),Vector3.LEFT,Vector3.DOWN,s)
	for x: float in [-.03,s.x+.03]:      # 문설주와 겹치는 문틀
		slab("kp_dark",Vector3(x,0,0),Vector3(.06,s.y,.05))
	town.pack()
	for node in door.get_children():
		node.layers = 4|ROOM
		node.set_instance_shader_parameter("fold",Vector4(0,0,1.2,-2.))

# ---- 걷는 자리
func height(w: Array,z: float) -> float:
	if not w[6]:
		return w[4]
	var t: float = (z-w[2])/(w[3]-w[2])*w[6]
	return lerpf(w[4],w[5],(floorf(t)+smoothstep(.1,.7,t-floorf(t)))/w[6])

# 지금 발 높이에서 이어지는 바닥. 없으면 빈 배열
func under(p: Vector3) -> Array:
	var best := []
	var least := .42
	for w: Array in WAYS:
		if p.x>=w[0] and p.x<=w[1] and p.z>=w[2] and p.z<=w[3]:
			var h := height(w,p.z)
			var gap_ := absf(h-(p.y-1.6))
			if gap_<least:
				least = gap_
				best = [h]
	return best

func covers(p: Vector3) -> bool:
	return near and p.z<.75 and p.z>BACK and absf(p.x)<2.5 and p.y<6.

func allows(p: Vector3) -> bool:
	if p.z<.0 and p.z>-1.1 and gap<.8 and absf(p.x)<.7:
		return false
	return not under(p).is_empty()

func stand(p: Vector3) -> float:
	var h := under(p)
	return h[0] if h else 0.

# ---- 움직임
func step_(t: float,list: Array) -> float:
	for i in list.size()-1:
		if t<=list[i+1][0]:
			return lerpf(list[i][1],list[i+1][1],smoothstep(0.,1.,clampf((t-list[i][0])/(list[i+1][0]-list[i][0]),0.,1.)))
	return list[-1][1]

func tick(delta: float,at: Vector3) -> void:
	var p := to_local(at)
	near = absf(p.x)<24. and p.z<14.
	visible = near
	if not near:
		return
	if hold>=0.:
		wanted = hold>.5
	else:
		wanted = p.z>-1.55 and p.z<(1.5 if not wanted else 1.9) and absf(p.x)<(.8 if p.z>0. else 1.)
	gap = move_toward(gap,1. if wanted else 0.,delta/1.0)
	settle()
	var clock: float = town.clock
	var now: float = floorf(clock*15.)/15.
	for i in hung_.size():
		hung_[i].rotation.z = .016*sin(now*.7+i*2.3)
	# 사다리 위의 손과 서랍. 동작 한 바퀴가 아홉 초다
	var t := fposmod(clock*8./72.,1.)
	var out := .20*step_(t,[[0.,0.],[.10,0.],[.26,1.],[.62,1.],[.78,0.],[1.,0.]])
	draw_.position = Vector3(HALF-.415-out,LADDER.y+1.44,-3.02)
	# 저울: 가루를 덜 때마다 조금씩 내려가다가 비우면 되돌아온다
	var w := fposmod(clock*9./80.,1.)
	var lean := -.10+.055*step_(w,[[0.,0.],[.38,0.],[.44,1.],[.80,1.],[.88,1.8],[.97,1.8],[1.,0.]])+.012*sin(now*5.)*(1.-smoothstep(.44,.60,w))*float(w>.40)
	arm_.rotation.z = -lean
	for i in 2:
		var k := -1. if i==0 else 1.
		pans[i].position = arm_.position+Vector3(k*.17*cos(lean),-k*.17*sin(lean),0)
	# 약연
	var g := fposmod(clock*12./64.,1.)
	var s := sin(TAU*6.*g)*(1.-step_(g,[[0.,0.],[.80,0.],[.84,1.],[.96,1.],[1.,0.]]))
	wheel_.position = MILL+Vector3(0,.245+.02*s*s,-.06+.10*s)
	wheel_.rotation.x = s*.65
	ember.light_energy = .6*(1.+.16*sin(now*5.3)+.10*sin(now*11.7))
	ray.light_energy = 9.*(1.+.05*sin(now*.5))
	dusk.light_energy = 3.4*(1.+.04*sin(now*.45))

func settle() -> void:
	door.position.x = PORCH[0]+.01-SLIDE*smoothstep(0.,1.,smoothstep(.05,1.,gap))
