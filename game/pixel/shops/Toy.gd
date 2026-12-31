extends "res://pixel/Shop.gd"
## 장난감 가게 ブリキ堂. 물 빠진 겨자색 비늘판 이층집이고, 이층의 둥근 창 안으로 이따금 모형 기차가 지나가는 것이 거리에서도 보인다.
## 아래층은 양철 장난감과 모형 상자가 천장까지 쌓인 호박색 가게다. 태엽이 도는 것만 조금씩 움직인다.
## 위층은 어둑한 남빛 방이고, 이 마을을 줄여 만든 모형(town_) 둘레로 기차가 돈다. 벽의 높은 선반으로 도는 기차가 둥근 창을 지난다.
## 이 노드의 +z 가 거리, +x 가 동쪽이다.
const LOT := [-4.,1.5,-1]
const WALK := [Vector2(-1.25,-1.80),Vector2(-1.25,-4.40),Vector2(-2.40,-4.60),Vector2(-2.40,-7.80),Vector2(.35,-7.85),Vector2(.35,-4.60),Vector2(-2.40,-4.60),Vector2(-2.40,-5.55),Vector2(-3.55,-5.60),Vector2(-3.55,-9.30),Vector2(-2.60,-9.35),Vector2(-2.55,-4.35),Vector2(.95,-4.35),Vector2(.95,-8.80),Vector2(-2.60,-9.30),Vector2(-3.55,-9.30),Vector2(-3.55,-5.60),Vector2(-2.40,-5.50),Vector2(-1.25,-4.50),Vector2(-1.25,-1.80),Vector2(-4.60,-.40)]
const FILM := {"clock":1.,"take":[[0.,Vector3(-4.60,1.60,.80),Vector3(-1.10,3.60,-3.40)],[4.5,Vector3(-2.30,1.60,-.10),Vector3(-1.05,4.50,-3.40)],[7.5,Vector3(-1.40,1.60,-1.50),Vector3(-1.20,1.70,-5.00)],[10.,Vector3(-1.25,1.60,-3.20),Vector3(-1.00,1.40,-7.00)],[13.,Vector3(-1.40,1.60,-4.45),Vector3(.40,1.35,-5.60)],[17.,Vector3(.20,1.60,-4.70),Vector3(1.40,1.50,-6.40)],[21.,Vector3(.35,1.60,-6.60),Vector3(-.90,1.15,-6.20)],[25.,Vector3(.30,1.60,-7.70),Vector3(.60,1.25,-9.00)],[29.,Vector3(-2.32,1.60,-7.75),Vector3(-2.80,1.40,-5.40)],[32.5,Vector3(-2.40,1.60,-6.20),Vector3(-3.60,1.40,-5.20)],[34.5,Vector3(-3.30,1.60,-5.55),Vector3(-3.60,1.80,-7.40)],[41.,Vector3(-3.55,4.55,-9.00),Vector3(-2.60,4.50,-9.60)],[43.5,Vector3(-2.75,4.55,-9.30),Vector3(-1.00,4.05,-7.40)],[47.,Vector3(-2.58,4.50,-8.00),Vector3(-.80,3.90,-6.60)],[52.,Vector3(-2.58,4.40,-6.20),Vector3(-.60,3.80,-6.00)],[56.,Vector3(-2.30,4.45,-4.40),Vector3(-.90,3.85,-6.40)],[61.,Vector3(-.30,4.50,-4.35),Vector3(-1.10,4.70,-3.40)],[65.,Vector3(.92,4.50,-4.60),Vector3(-.60,3.80,-6.20)],[71.,Vector3(.95,4.35,-7.00),Vector3(-1.00,3.80,-5.60)]]}
const ROOM := 1024       # 음반 가게와 같은 층. 열다섯 걸음 넘게 떨어졌다
const UP := 2048         # 위층. 찻집과 같은 층
const HALF := 2.70
const BACK := -6.35
const F2 := 2.95
const LID := 2.70
const TOP := 5.55
const PORCH := [-.52,.48]
const EYE := Vector3(.20,4.62,0.)      # 둥근 창 한가운데
const BED := Rect2(-.72,-4.72,2.42,3.36)       # 모형을 올린 상: x, z, 너비, 깊이
const DECK := .80        # 상의 높이
const TUNNEL := .66      # 여기부터 산이 선로를 덮는다
const WAYS := [
	[-2.7,2.7,.7,.95,0.,0.,0],[-.22,.18,-.85,.95,0.,0.,0],[-1.55,1.8,-1.32,-.72,0.,0.,0],[-1.55,-.95,-4.75,-.72,0.,0.,0],[1.42,1.8,-4.75,-.72,0.,0.,0],[-1.55,1.8,-4.75,-4.30,0.,0.,0],
	[-2.45,-.95,-2.38,-2.02,0.,0.,0],[-2.45,-2.12,-5.72,-2.10,F2,0.,12],[-2.45,-1.05,-6.05,-5.66,F2,F2,0],[-1.52,-1.05,-6.05,-.72,F2,F2,0],[-1.52,2.35,-1.04,-.72,F2,F2,0],[2.02,2.35,-6.05,-.72,F2,F2,0],[-1.52,2.35,-6.05,-5.05,F2,F2,0]]
var floors: Array[Node3D] = []
var door: Node3D
var ray: SpotLight3D
var disc_: SpotLight3D
var hung_: Array[Node3D] = []
var robots: Array[Node3D] = []
var spin: Array[Node3D] = []
var flyer: Node3D
var trains: Array = []
var dice := RandomNumberGenerator.new()

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "toy"
	own = true
	deep = -BACK
	position = at
	name = "toy"
	dice.seed = 19
	town.street.add_child(self)
	var kept: Dictionary = town.bins
	town.eye.cull_mask |= ROOM|UP
	town.under.cull_mask |= ROOM|UP
	storey(1,0.,front_)
	storey(ROOM,1.2,shop_)
	storey(UP,1.7,upper_)
	storey(UP,1.5,town_)
	rolling()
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

func bar(a: Vector3,b: Vector3,w := .03,title := "om_iron") -> void:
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

# ---- 거리에서 보이는 겉
func front_(node: Node3D) -> void:
	# 위층 비늘판. 둥근 창 둘레는 네모로 비우고 귀를 메운다
	var r := .66
	wall("om_clap",Vector2(-2.75,0),Vector2(2.75,0),2.80,6.40,[[2.75+EYE.x-r,2.75+EYE.x+r,EYE.y-r,EYE.y+r]])
	corners("om_clap",Vector3(EYE.x,EYE.y,0.),r,.66)
	wall("om_dark",Vector2(-2.75,0),Vector2(2.75,0),0.,2.80,[[.24,2.10,.62,2.34],[2.22,3.24,0.,2.30],[3.36,5.26,.62,2.34]])
	var s := Vector2(1.52,1.52)
	once("om_round",Vector3(EYE.x-s.x*.5,EYE.y+s.y*.5,.05),Vector3.RIGHT,Vector3.DOWN,s)
	once("om_round",Vector3(EYE.x+s.x*.5,EYE.y+s.y*.5,-.03),Vector3.LEFT,Vector3.DOWN,s)
	for i in 24:
		var a := TAU*i/24.
		var b := TAU*(i+1)/24.
		sheet_("om_dark",EYE+Vector3(cos(a)*.76,sin(a)*.76,.05),EYE+Vector3(cos(b)*.76,sin(b)*.76,.05),EYE+Vector3(cos(b)*.76,sin(b)*.76,-.03),EYE+Vector3(cos(a)*.76,sin(a)*.76,-.03))
	# 뾰족한 작은 지붕과 처마
	for k: Array in [[-2.85,EYE.x,1.],[EYE.x,2.85,-1.]]:
		var a := Vector3(k[0],5.85 if k[2]>0. else 6.75,.62)
		var b := Vector3(k[1],6.75 if k[2]>0. else 5.85,.62)
		sheet_("om_tile",a,b,b+Vector3(0,.0,-1.2),a+Vector3(0,.0,-1.2))
		sheet_("om_dark",b+Vector3.DOWN*.06,a+Vector3.DOWN*.06,a+Vector3(0,-.06,-1.2),b+Vector3(0,-.06,-1.2))
		var up := (b-a).normalized()
		block("om_wood",a+Vector3(0,-.16,-.02),up,Vector3.BACK,Vector3(a.distance_to(b),.18,.05))
	for x: float in [-2.68,2.68]:
		slab("om_dark",Vector3(x,0,.0),Vector3(.13,6.2,.14))
	slab("om_dark",Vector3(0,2.36,.02),Vector3(5.5,.14,.14))
	slab("om_wood",Vector3(0,3.62,.03),Vector3(5.5,.12,.08))
	town.crate("om_name","om_dark",Vector3(-.0,2.86,.12),.08,0.,false)
	# 줄무늬 없는 낮은 차양
	sheet_("om_tile",Vector3(-2.7,2.50,.86),Vector3(2.7,2.50,.86),Vector3(2.7,2.80,.05),Vector3(-2.7,2.80,.05))
	sheet_("om_dark",Vector3(2.7,2.46,.86),Vector3(-2.7,2.46,.86),Vector3(-2.7,2.76,.05),Vector3(2.7,2.76,.05))
	slab("om_wood",Vector3(0,2.43,.86),Vector3(5.4,.08,.05))
	for i in 7:
		bar(Vector3(-2.6+i*.866,2.44,.84),Vector3(-2.6+i*.866,2.36,.04),.04,"om_dark")
	# 진열창 둘
	for k: Array in [[-2.51,1.86],[.61,1.90]]:
		slab("om_wood",Vector3(k[0]+k[1]*.5,.60,.10),Vector3(k[1]+.1,.05,.32))
		for i in 4:
			slab("om_wood",Vector3(k[0]+k[1]*i/3.,.62,.0),Vector3(.04,1.72,.06))
		slab("om_wood",Vector3(k[0]+k[1]*.5,1.86,.0),Vector3(k[1],.035,.05))
		pane(Vector3(k[0],2.34,-.03),Vector3.RIGHT,Vector2(k[1],1.72),node)
	deck("om_iron",PORCH[0],PORCH[1],-.12,.05,.022)
	# 문 옆에 내놓은 흔들 목마와 팽이 통
	horse(Vector3(-1.62,0,.52),.35)
	slab("om_wood",Vector3(1.62,.0,.46),Vector3(.62,.42,.40))
	for i in 7:
		top_(Vector3(1.38+(i%4)*.16,.42,.34+(i/4)*.16),i)
	town.lamp(Vector3(-1.5,2.15,.75),"ffcf90",.9,2.6)
	town.lamp(Vector3(1.6,2.15,.75),"ffcf90",.9,2.6)
	town.lamp(Vector3(.2,3.9,1.5),"ffdcae",1.1,3.4)

# 네모 구멍의 네 귀를 둥글게 메운다
func corners(title: String,c: Vector3,r: float,inner: float) -> void:
	town.skin(title)
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = town.bins[title]
	var s: Vector2 = town.extent(title)
	for q in 4:
		var k := Vector3(r*(1. if q in [0,3] else -1.),r*(1. if q<2 else -1.),0)
		for i in 8:
			var a := PI*.5*(q+i/8.)
			var b := PI*.5*(q+(i+1)/8.)
			for v: Vector3 in [c+k,c+Vector3(cos(a),sin(a),0)*inner,c+Vector3(cos(b),sin(b),0)*inner]:
				tool.set_normal(Vector3.BACK)
				tool.set_tangent(Plane(Vector3.RIGHT,1.))
				tool.set_uv(Vector2((v.x+2.75)/s.x,(6.40-v.y)/s.y))
				tool.add_vertex(v)

func horse(at: Vector3,turned: float) -> void:
	piece(at,turned,func() -> void:
		for z: float in [-.13,.13]:
			for i in 6:
				var a := -.62+i*.207
				var b := a+.207
				bar(Vector3(sin(a)*.62,.64-cos(a)*.60,z),Vector3(sin(b)*.62,.64-cos(b)*.60,z),.04,"om_wood")
			for x: float in [-.20,.20]:
				bar(Vector3(x*1.25,.08,z),Vector3(x,.40,z*.6),.045,"om_tin0")
		block("om_tin2",Vector3(-.26,.38,-.08),Vector3.RIGHT,Vector3.BACK,Vector3(.52,.17,.16))
		block("om_tin0",Vector3(-.12,.54,-.09),Vector3.RIGHT,Vector3.BACK,Vector3(.22,.03,.18))
		bar(Vector3(.20,.50,0),Vector3(.34,.74,0),.11,"om_tin2")
		bar(Vector3(.30,.74,0),Vector3(.47,.66,0),.09,"om_tin2")
		bar(Vector3(.27,.60,-.14),Vector3(.27,.60,.14),.025,"om_wood")
		bar(Vector3(-.26,.52,0),Vector3(-.36,.30,0),.05,"om_dark"))

func top_(at: Vector3,n: int) -> void:
	lathe("om_tin%d"%(n%5),at,[[0.,.004],[.03,.03],[.045,.062],[.055,.060],[.06,.012],[.10,.008]])
	var s := .118
	once("om_top",at+Vector3(-s*.5,.057,-s*.5),Vector3.RIGHT,Vector3.BACK,Vector2(s,s))

# 양철 로봇. 키는 s 배
func robot(at: Vector3,turned: float,n: int,s := 1.,moving := false) -> Node3D:
	var node := piece(at,turned,func() -> void:
		var t := "om_tin%d"%n
		for x: float in [-.036,.036]:
			slab(t,Vector3(x,.0,.008)*s,Vector3(.052,.022,.075)*s)
			slab("om_tin3",Vector3(x,.02,0)*s,Vector3(.036,.06,.04)*s,t)
		slab(t,Vector3(0,.08,0)*s,Vector3(.138,.105,.085)*s)
		once("om_chest",Vector3(-.0625,.182,.0435)*s,Vector3.RIGHT,Vector3.DOWN,Vector2(.125,.10)*s)
		for x: float in [-.086,.086]:
			slab("om_tin3",Vector3(x,.085,.0)*s,Vector3(.030,.09,.036)*s,t)
			slab(t,Vector3(x,.066,.0)*s,Vector3(.038,.022,.044)*s)
		slab("om_tin3",Vector3(0,.19,0)*s,Vector3(.10,.082,.078)*s)
		once("om_face",Vector3(-.049,.271,.040)*s,Vector3.RIGHT,Vector3.DOWN,Vector2(.098,.081)*s)
		bar(Vector3(0,.27,0)*s,Vector3(0,.305,0)*s,.007*s,"om_brass")
		slab("om_tin0",Vector3(0,.303,0)*s,Vector3(.014,.012,.014)*s)
		bar(Vector3(0,.135,-.04)*s,Vector3(0,.135,-.075)*s,.008*s,"om_brass")
		slab("om_brass",Vector3(0,.118,-.078)*s,Vector3(.044,.034,.006)*s))
	if moving:
		robots.append(node)
	return node

func motor(at: Vector3,turned: float,n: int,s := 1.) -> void:
	piece(at,turned,func() -> void:
		var t := "om_tin%d"%n
		slab(t,Vector3(0,.018,0)*s,Vector3(.24,.045,.10)*s)
		slab(t,Vector3(-.015,.062,0)*s,Vector3(.12,.042,.088)*s)
		for z: float in [-.0445,.0445]:
			slab("om_night",Vector3(-.015,.068,z)*s,Vector3(.10,.028,.003)*s)
		slab("om_brass",Vector3(.118,.022,0)*s,Vector3(.008,.014,.104)*s)
		slab("om_brass",Vector3(-.118,.022,0)*s,Vector3(.008,.014,.104)*s)
		for x: float in [-.07,.07]:
			for z: float in [-.045,.045]:
				slab("om_iron",Vector3(x,.0,z)*s,Vector3(.042,.042,.016)*s))

func kokeshi(at: Vector3,s := 1.) -> void:
	lathe("om_kokeshi",at,[[0.,.032*s],[.02*s,.036*s],[.12*s,.032*s],[.15*s,.018*s]])
	lathe("om_dollface",at+Vector3.UP*.145*s,[[0.,.016*s],[.018*s,.036*s],[.045*s,.040*s],[.07*s,.030*s],[.082*s,.006*s]])

# 모형 상자를 옆으로 눕혀 쌓은 것. r 은 앞에서 볼 때 오른쪽, out 은 앞
func kits(o: Vector3,r: Vector3,out: Vector3,wide_: float,tall: float) -> void:
	var x := 0.
	while x+.40<wide_+.02:
		var y := 0.
		while y<tall-.09:
			var n := dice.randi()%12
			var j := dice.randf_range(-.012,.012)
			var c := o+r*(x+j)+Vector3.UP*y+out*dice.randf_range(0.,.03)
			block("om_kitside%d"%n,c,r,out,Vector3(.40,.081,.25))
			once("om_kitside%d"%n,c+out*.2505+Vector3.UP*.081,r,Vector3.DOWN,Vector2(.40,.081))
			y += .083
		x += .415

func stand_kit(at: Vector3,r: Vector3,n: int,s := 1.) -> void:
	var out := r.cross(Vector3.UP)
	var up := (Vector3.UP-out*.18).normalized()
	var e: Vector2 = town.extent("om_kit%d"%n)*s
	block("om_kitside%d"%n,at-r*e.x*.5-out*.09,r,out,Vector3(e.x,e.y*.97,.07))
	once("om_kit%d"%n,at-r*e.x*.5+up*e.y+out*.03,r,-up,e)

# ---- 아래층
func shop_(_node: Node3D) -> void:
	const Z := -.05
	deck("om_floor",-HALF,HALF,BACK,Z,.02)
	deck("om_ceil",-1.80,HALF,BACK,Z,LID)
	deck("om_ceil",-HALF,-1.80,-2.55,Z,LID)
	wall("om_wall",Vector2(-HALF,Z),Vector2(-HALF,BACK),0.,F2)
	wall("om_wall",Vector2(HALF,BACK),Vector2(HALF,Z),0.,LID)
	wall("om_wall",Vector2(-HALF,BACK),Vector2(HALF,BACK),0.,LID)
	wall("om_dark",Vector2(HALF,-.02),Vector2(-HALF,-.02),0.,LID,[[.19,2.09,.62,2.34],[2.21,3.23,0.,2.30],[3.35,5.21,.62,2.34]])
	for z: float in [-1.3,-2.55,-3.8,-5.1]:
		slab("om_dark",Vector3(.45,LID-.14,z),Vector3(4.5,.14,.12))
	for x: float in [-HALF+.05,HALF-.05]:
		slab("om_dark",Vector3(x,0,BACK+.06),Vector3(.12,LID,.12))
	# 진열창 안쪽 턱에 늘어놓은 것
	for k: Array in [[-2.51,1.86],[.61,1.90]]:
		slab("om_wood",Vector3(k[0]+k[1]*.5,.56,-.24),Vector3(k[1],.05,.40))
		slab("om_dark",Vector3(k[0]+k[1]*.5,.02,-.40),Vector3(k[1],.54,.04))
		slab("om_wood",Vector3(k[0]+k[1]*.5,1.40,-.24),Vector3(k[1],.025,.24))
	for i in 5:
		robot(Vector3(-2.30+i*.36,.61,-.20-.05*(i%2)),dice.randf_range(-.3,.3),i%5,1.15+.35*float(i==2))
		motor(Vector3(.84+i*.36,.61,-.20-.06*(i%2)),PI*.5+.4*(i%3-1),(i*2)%5,1.1)
	for i in 8:
		kokeshi(Vector3(-2.36+i*.225,1.426,-.24),.9+.35*float(i%3==1))
	for i in 4:
		stand_kit(Vector3(.88+i*.46,1.426,-.26),Vector3.RIGHT,(i*3+1)%12)
	# 가운데 유리 진열장
	var c := Vector3(.18,0,-2.92)
	slab("om_wood",c+Vector3(0,.02,0),Vector3(1.72,.56,2.16))
	slab("om_dark",c+Vector3(0,.58,0),Vector3(1.76,.04,2.20))
	slab("om_wood",c+Vector3(0,1.02,0),Vector3(1.76,.035,2.20))
	for x: float in [-.86,0.,.86]:
		for z: float in [-1.08,0.,1.08]:
			if x!=0. or z!=0.:
				slab("om_wood",c+Vector3(x,.62,z),Vector3(.035,.40,.035))
	for i in 7:
		for k: float in [-1.,1.]:
			motor(c+Vector3(k*.66,.62,-.92+i*.305),(0. if k>0. else PI)+dice.randf_range(-.25,.25),(i*3+int(k)+1)%5,.98)
	for i in 5:
		robot(c+Vector3(-.40+i*.20,.62,.92),dice.randf_range(-.2,.2),(i+2)%5,.95)
		robot(c+Vector3(-.40+i*.20,.62,-.92),PI+dice.randf_range(-.2,.2),(i+1)%5,.95)
	for k: Array in [[Vector3(-.87,1.02,-1.09),Vector3.BACK,2.18],[Vector3(.87,1.02,1.09),Vector3.FORWARD,2.18]]:
		pane(c+k[0],k[1],Vector2(k[2],.40),town.stage)
	for k: Array in [[Vector3(-.87,1.02,1.09),Vector3.RIGHT,1.74],[Vector3(.87,1.02,-1.09),Vector3.LEFT,1.74]]:
		pane(c+k[0],k[1],Vector2(k[2],.40),town.stage)
	# 진열장 위에서 걷는 로봇 셋과 도는 팽이, 받침에 세운 상자
	for i in 3:
		robot(c+Vector3(-.45+i*.45,1.055,.52-i*.10),-.3+i*.3,[0,1,4][i],1.25,true)
	for i in 4:
		spin.append(piece(c+Vector3(-.60+i*.40,1.06,-.18+.10*(i%2)),0.,func() -> void:
			top_(Vector3.ZERO,i)))
	for i in 4:
		stand_kit(c+Vector3(-.60+i*.42,1.055,-.70),Vector3.RIGHT if i%2==0 else Vector3.LEFT,(i*5+2)%12,1.05)
	motor(c+Vector3(.55,1.055,.18),-.5,2,1.5)
	# 오른쪽 벽: 천장까지 쌓인 모형 상자
	for k in 4:
		var y := .34+k*.56
		slab("om_wood",Vector3(HALF-.20,y-.03,-2.75),Vector3(.36,.03,4.2))
		for i in 5:
			var z := -.72-i*.84
			if (i+k)%4==2:
				stand_kit(Vector3(HALF-.22,y,z-.40),Vector3.BACK,(i*2+k)%12,1.15)
				stand_kit(Vector3(HALF-.12,y,z-.14),Vector3.BACK,(i*2+k+5)%12,1.0)
				stand_kit(Vector3(HALF-.12,y,z-.62),Vector3.BACK,(i*2+k+8)%12,1.0)
			else:
				kits(Vector3(HALF-.32,y,z-.83),Vector3.BACK,Vector3.LEFT,.84,.44)
	for z: float in [-.66,-1.50,-2.34,-3.18,-4.02,-4.86]:
		slab("om_wood",Vector3(HALF-.20,.02,z),Vector3(.36,2.5,.03))
	# 왼쪽: 계단 앞의 선반
	for k in 3:
		var y := .50+k*.52
		slab("om_wood",Vector3(-HALF+.20,y-.03,-1.15),Vector3(.36,.03,1.62))
		for i in 6:
			var z := -.48-i*.265
			if k==0:
				robot(Vector3(-HALF+.22,y,z),PI*.5+dice.randf_range(-.3,.3),(i*2+1)%5,1.3)
			elif k==1:
				motor(Vector3(-HALF+.20,y,z),dice.randf_range(-.3,.3),(i*3)%5,1.05)
			else:
				kokeshi(Vector3(-HALF+.18,y,z+.06),1.5)
				kokeshi(Vector3(-HALF+.27,y,z-.06),1.05)
	for z: float in [-.34,-1.96]:
		slab("om_dark",Vector3(-HALF+.20,.02,z),Vector3(.36,2.10,.035))
	# 안쪽 작업대와 태엽 고치는 주인
	slab("om_wood",Vector3(1.25,.02,-5.35),Vector3(2.3,.78,.50))
	slab("om_wood",Vector3(1.25,.80,-5.35),Vector3(2.4,.04,.58))
	town.actor("tinker_wind",Vector3(1.05,.10,-5.82),0.,.2)
	robot(Vector3(1.55,.84,-5.30),.5,3,1.25)
	slab("om_tin3",Vector3(.62,.84,-5.28),Vector3(.30,.03,.20))
	for i in 9:
		lathe("om_brass",Vector3(.52+dice.randf()*.24,.87,-5.36+dice.randf()*.16),[[0.,.014],[.008,.014],[.009,.002]])
	motor(Vector3(1.95,.84,-5.36),2.6,0,1.2)
	for i in 3:
		bar(Vector3(.36+i*.05,.845,-5.42),Vector3(.40+i*.05,.845,-5.24),.010,"om_iron")
	once("om_poster",Vector3(.28,2.02,BACK+.02),Vector3.RIGHT,Vector3.DOWN)
	# 계단 옆 안쪽 벽의 좁은 선반
	for k in 2:
		slab("om_wood",Vector3(-.95,1.34+k*.46,BACK+.12),Vector3(1.5,.03,.22))
		for i in 6:
			if k==0:
				kokeshi(Vector3(-1.56+i*.24,1.37,BACK+.13),1.15+.5*float(i%3==0))
			else:
				robot(Vector3(-1.56+i*.24,1.83,BACK+.12),dice.randf_range(-.3,.3),(i*3)%5,.95)
	kits(Vector3(-1.62,.03,BACK+.03),Vector3.RIGHT,Vector3.BACK,1.45,.50)
	for k in 3:
		var y := 1.26+k*.42
		slab("om_wood",Vector3(1.85,y-.03,BACK+.16),Vector3(1.5,.03,.28))
		kits(Vector3(1.12,y,BACK+.03),Vector3.RIGHT,Vector3.BACK,1.45,.34)
	town.lamp(Vector3(1.05,1.55,-5.25),"ffc478",.9,1.9)
	# 계단
	const N := 12
	for i in N:
		var y := F2/N*(i+1)
		var z := -2.10-.3017*i
		var a := Vector3(-HALF,y,z)
		town.face("om_dark",a,Vector3.RIGHT,Vector3.DOWN,Vector2(.88,F2/N))
		if i<N-1:
			slab("om_wood",a+Vector3(.44,-.03,-.135),Vector3(.90,.032,.33))
	sheet_("om_wood",Vector3(-1.80,.0,-2.06),Vector3(-1.80,F2,-5.55),Vector3(-1.80,F2-.34,-5.72),Vector3(-1.80,-.34,-2.24))
	sheet_("om_wood",Vector3(-1.82,F2,-5.55),Vector3(-1.82,.0,-2.06),Vector3(-1.82,-.34,-2.24),Vector3(-1.82,F2-.34,-5.72))
	bar(Vector3(-1.81,.92,-2.10),Vector3(-1.81,F2+.86,-5.55),.05,"om_wood")
	for i in 11:
		bar(Vector3(-1.81,.10+i*.254,-2.20-i*.30),Vector3(-1.81,.98+i*.254,-2.20-i*.30),.028,"om_wood")
	kits(Vector3(-1.72,.03,-5.30),Vector3.BACK,Vector3.RIGHT,.84,.58)
	# 천장에서 도는 비행기와 매단 등
	flyer = piece(Vector3(.55,LID-.14,-1.02),0.,func() -> void:
		bar(Vector3.ZERO,Vector3(.42,-.34,0),.004,"om_iron")
		plane_(Vector3(.42,-.36,0),0.,0))
	quiet(flyer)
	hung_.append(quiet(piece(Vector3(-1.35,LID,-3.3),.6,func() -> void:
		bar(Vector3.ZERO,Vector3(0,-.42,0),.004,"om_iron")
		plane_(Vector3(0,-.44,0),0.,1))))
	for k: Array in [[Vector3(.18,2.02,-2.55),1.05,true],[Vector3(-1.35,2.10,-1.35),.7,false],[Vector3(.9,2.10,-4.35),.6,false]]:
		hung_.append(quiet(piece(Vector3(k[0].x,LID-.02,k[0].z),0.,func() -> void:
			var h: float = town.extent("om_lamp").y
			slab("om_iron",Vector3(0,k[0].y+h-LID,0),Vector3(.012,LID-.02-k[0].y-h+.02,.012))
			town.loose("om_lamp",Vector3(0,k[0].y-LID+.02,0))
			town.lamp(Vector3(0,k[0].y-LID-.01,0),"ffc478",k[1],3.,k[2]))))
	# 진열창으로 드는 낮은 볕. 창가 로봇의 그림자가 바닥에 눕는다
	ray = beam(Vector3(-3.4,3.3,5.2),Vector3(-.7,.4,-1.6),15.,5.,ROOM,ROOM)

func quiet(node: Node3D) -> Node3D:
	for child in node.get_children():
		if child is GeometryInstance3D:
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func plane_(at: Vector3,turned: float,n: int) -> void:
	var b := Basis(Vector3.UP,turned)
	var t := "om_tin%d"%n
	bar(at-b.z*.17,at+b.z*.15,.055,t)
	for y: float in [.045,-.035]:
		block("om_tin2",at+Vector3(-.24,y,.02),Vector3.RIGHT,Vector3.BACK,Vector3(.48,.006,.09))
	for x: float in [-.15,.15]:
		bar(at+Vector3(x,-.03,.06),at+Vector3(x,.045,.06),.006,"om_wood")
	block("om_tin2",at+Vector3(-.09,.01,-.18),Vector3.RIGHT,Vector3.BACK,Vector3(.18,.005,.05))
	block("om_tin2",at+Vector3(-.003,.01,-.18),Vector3.RIGHT,Vector3.BACK,Vector3(.006,.07,.05))
	once("om_prop",at+Vector3(-.08,.08,.155),Vector3.RIGHT,Vector3.DOWN)

# ---- 위층
func upper_(_node: Node3D) -> void:
	const Z := -.05
	deck("om_carpet",-1.80,HALF,BACK,Z,F2)
	deck("om_carpet",-HALF,-1.80,BACK,-5.70,F2)
	deck("om_carpet",-HALF,-1.80,-2.55,Z,F2)
	deck("om_ceil",-HALF-.1,HALF+.1,BACK,.0,TOP)
	wall("om_night",Vector2(-HALF,Z),Vector2(-HALF,BACK),LID,TOP)
	wall("om_night",Vector2(HALF,BACK),Vector2(HALF,Z),F2,TOP)
	wall("om_night",Vector2(-HALF,BACK),Vector2(HALF,BACK),F2,TOP)
	# 둥근 창이 난 앞벽
	var r := .66
	wall("om_night",Vector2(HALF,-.04),Vector2(-HALF,-.04),F2,TOP,[[HALF-EYE.x-r,HALF-EYE.x+r,EYE.y-r,EYE.y+r]])
	for q in 4:
		for i in 8:
			var a := PI*.5*(q+i/8.)
			var b := PI*.5*(q+(i+1)/8.)
			var c := EYE+Vector3(0,0,-.04)
			var k := c+Vector3(r*(1. if q in [0,3] else -1.),r*(1. if q<2 else -1.),0)
			var u := c+Vector3(cos(a),sin(a),0)*.66
			var v := c+Vector3(cos(b),sin(b),0)*.66
			sheet_("om_night",k,u,v,k)
	for k: Array in [[Vector3(-1.79,F2,-5.62),Vector3(-1.79,F2,-2.55)],[Vector3(-1.79,F2,-2.55),Vector3(-2.68,F2,-2.55)]]:
		bar(k[0]+Vector3.UP*.9,k[1]+Vector3.UP*.9,.05,"om_wood")
		var n := int(k[0].distance_to(k[1])/.14)
		for i in n+1:
			var p: Vector3 = k[0].lerp(k[1],float(i)/n)
			bar(p,p+Vector3.UP*.9,.024,"om_wood")
	# 벽을 도는 높은 선반과 선로
	var y := F2+1.55
	for x: float in [-HALF+.11,HALF-.11]:
		slab("om_wood",Vector3(x,y-.03,(Z+BACK)*.5),Vector3(.22,.025,Z-BACK))
	for z: float in [-.17,BACK+.11]:
		slab("om_wood",Vector3(0,y-.03,z),Vector3(HALF*2.,.025,.24))
	for i in 8:
		for x: float in [-HALF+.02,HALF-.02]:
			bar(Vector3(x,y-.20,-.4-i*.8),Vector3(x-signf(x)*.18,y-.03,-.4-i*.8),.02,"om_iron")
	# 조종대와 선로 그림, 상자 선반
	slab("om_wood",Vector3(.46,F2,-4.98),Vector3(.62,.86,.34))
	town.crate("om_control","om_tin3",Vector3(.46,F2+.86,-4.98),.12,PI,false,Vector2(.42,.20))
	town.actor("driver__drive",Vector3(.46,F2,-5.44),0.,.0)
	town.actor("chinrest_look",Vector3(2.18,F2,-3.35),-PI*.5,.25)
	slab("om_wood",Vector3(2.24,F2+.40,-3.35),Vector3(.32,.05,.32))
	for x: float in [2.12,2.36]:
		for z: float in [-3.47,-3.23]:
			slab("om_wood",Vector3(x,F2,z),Vector3(.035,.40,.035))
	once("om_map",Vector3(-.55,F2+1.42,BACK+.02),Vector3.RIGHT,Vector3.DOWN)
	kits(Vector3(.75,F2+.02,BACK+.03),Vector3.RIGHT,Vector3.BACK,1.7,.76)
	town.lamp(Vector3(.46,F2+1.40,-5.10),"ffc478",.75,1.7)
	town.lamp(Vector3(-2.2,F2+1.9,-5.9),"ffb870",.5,2.2)
	town.lamp(Vector3(.3,TOP-.45,-.95),"ffb870",.6,2.0)
	for k: Array in [[-.15,-2.2],[.45,-3.75]]:      # 모형을 비추는 갓등 둘
		slab("om_iron",Vector3(k[0],TOP-.62,k[1]),Vector3(.012,.62,.012))
		town.loose("om_lamp",Vector3(k[0],TOP-.86,k[1]))
		town.lamp(Vector3(k[0],TOP-.90,k[1]),"ffc890",1.05,3.4)
	# 둥근 창으로 드는 저녁볕
	disc_ = beam(Vector3(-2.6,7.0,5.0),Vector3(.55,F2+.9,-2.1),13.,6.,UP,UP)

# ---- 이 마을을 줄인 모형. 바다에서 산까지 턱을 지어 오른다
# 영상(--reel)에서는 상 가운데에 진짜 시장을 40분의 1로 줄인 모형이 앉는다(Reel.gd 의 shrink_). 그 자리는 비워 둔다
const PLOT := Rect2(.08,-3.80,.82,2.34)
func plot(x: float,z: float,room := 0.) -> bool: return "--reel" in OS.get_cmdline_user_args() and PLOT.grow(room).has_point(Vector2(x,z))
func ground_at(x: float,z: float) -> float:
	if plot(BED.position.x+x*BED.size.x,BED.end.y-z*BED.size.y): return 0.
	# x 0~1 은 서에서 동, z 0~1 은 바다에서 산
	if z<TUNNEL and absf(x-.5)>.385:      # 양쪽 가장자리로 선로가 지나간다. 그 뒤는 굴
		return 0.
	var t := clampf((z-.24)/.76,0.,1.)
	var k := floorf(t*6.+.35*sin(x*7.)+.2*sin(x*17.))/6.
	k -= floorf(maxf(z-.86,0.)*24.)/8.      # 산등성이 너머는 다시 낮아진다
	return maxf(k,.42 if z>TUNNEL and absf(x-.5)>.36 else 0.)*(.42+.12*sin(x*4.+1.))

func town_(_node: Node3D) -> void:
	var o := Vector3(BED.position.x,F2+DECK,BED.end.y)
	var w := BED.size.x
	var d := BED.size.y
	slab("om_wood",Vector3(BED.get_center().x,F2+DECK-.16,BED.get_center().y),Vector3(w+.06,.155,d+.06))
	for x: float in [BED.position.x+.08,BED.end.x-.08]:
		for z: float in [BED.position.y+.08,BED.end.y-.08]:
			slab("om_dark",Vector3(x,F2,z),Vector3(.09,DECK-.16,.09))
	slab("om_wood",Vector3(BED.get_center().x,F2+.20,BED.get_center().y),Vector3(w-.2,.03,d-.2))
	kits(Vector3(BED.position.x+.06,F2+.23,BED.position.y+.4),Vector3.BACK,Vector3.RIGHT,2.6,.34)
	# 땅. 칸마다 높이가 다른 기둥으로 세워 턱마다 석축이 선다
	const NX := 40
	const NZ := 52
	var cx := w/NX
	var cz := d/NZ
	for i in NX:
		for j in NZ:
			var u := (i+.5)/NX
			var v := (j+.5)/NZ
			var h := ground_at(u,v)
			var p := o+Vector3(i*cx,h+.022,-(j+1)*cz)
			if v<.20:
				continue
			var way := (v<.235 or absf(fposmod(u*3.1+v*.7,1.)-.5)<.045)
			town.face("om_road" if way else "om_grass" if dice.randf()<.86 or h>.3 else "om_road",p,Vector3.RIGHT,Vector3.BACK,Vector2(cx,cz),Vector2(i*cx,j*cz))
			var near_ := ground_at(u,(j-.5)/NZ) if j>0 else 0.
			if h-near_>.001 or j==int(.20*NZ)+1:
				town.face("om_stone",p+Vector3(0,0,cz),Vector3.RIGHT,Vector3.DOWN,Vector2(cx,maxf(h-near_,.02)),Vector2(i*cx,0.))
			var far_ := ground_at(u,v+1./NZ) if j<NZ-1 else -.02
			if h-far_>.001:
				town.face("om_stone" if j<NZ-1 else "om_dark",p+Vector3(cx,0,0),Vector3.LEFT,Vector3.DOWN,Vector2(cx,h-far_),Vector2(i*cx,0.))
			for side: float in [-1.,1.]:
				var rim: bool = i==(0 if side<0. else NX-1)
				var other := -.02 if rim else ground_at(u+side/NX,v)
				if rim:      # 상의 옆면. 산 모양대로 오려 낸 판자
					var q := p+(Vector3.ZERO if side<0. else Vector3(cx,0,cz))
					town.face("om_dark",q,Vector3.BACK if side<0. else Vector3.FORWARD,Vector3.DOWN,Vector2(cz,h-other),Vector2(j*cz,0.))
				elif h-other>.001:
					if side<0.:
						town.face("om_stone",p,Vector3.BACK,Vector3.DOWN,Vector2(cz,h-other),Vector2(j*cz,0.))
					else:
						town.face("om_stone",p+Vector3(cx,0,cz),Vector3.FORWARD,Vector3.DOWN,Vector2(cz,h-other),Vector2(j*cz,0.))
	# 굴 어귀. 돌을 두른 검은 구멍
	for x: float in [o.x+.16,o.x+w-.16]:
		var q := Vector3(x,o.y+.02,o.z-d*(floorf(TUNNEL*NZ+.5)/NZ)+.004)
		for i in 10:
			var a := PI*i/10.
			var b := PI*(i+1)/10.
			sheet_("om_iron",q+Vector3(0,.05,0),q+Vector3(cos(a)*.052,.06+sin(a)*.052,0),q+Vector3(cos(b)*.052,.06+sin(b)*.052,0),q+Vector3(0,.05,0))
			bar(q+Vector3(cos(a)*.060,.06+sin(a)*.060,.004),q+Vector3(cos(b)*.060,.06+sin(b)*.060,.004),.018,"om_house0")
		slab("om_iron",q+Vector3(0,0,-.002),Vector3(.104,.062,.004))
		for k: float in [-.06,.06]:
			slab("om_house0",q+Vector3(k,0,.004),Vector3(.018,.06,.018))
	deck("om_sea",o.x,o.x+w,o.z-d*.205,o.z,o.y+.006)
	# 집. 턱마다 거리를 보고 앉는다
	var put := 0
	for n in 2400:
		if put>=230:
			break
		var u := dice.randf_range(.04,.96)
		var v := dice.randf_range(.30,.97)
		if absf(fposmod(u*3.1+v*.7,1.)-.5)<.10 or v>.70+.26*sin(u*3.):
			continue
		var s := dice.randf_range(.62,1.)
		var p := o+Vector3(u*w,ground_at(u,v)+.022,-v*d)
		if absf(p.x-o.x-.16)<.13 or absf(p.x-o.x-w+.16)<.13 or absf(-v*d+.55)<.16 or absf(-v*d+d-.16)<.13 or not free_(p,.105*s):
			continue
		spots_.append([p,.105*s])
		cot(p,s,dice.randi()%6,dice.randf()<.3)
		put += 1
	for n in 700:
		var u := dice.randf_range(.02,.98)
		var v := dice.randf_range(.27,.99)
		var p := o+Vector3(u*w,ground_at(u,v)+.02,-v*d)
		if absf(p.x-o.x-.16)<.07 or absf(p.x-o.x-w+.16)<.07 or absf(-v*d+.55)<.08 or absf(-v*d+d-.16)<.07 or not free_(p,.055):
			continue
		tree_(p,dice.randf_range(.6,1.25))
	# 아케이드. 우리가 걸어온 거리다
	var a := o+Vector3(w*.24,.03,-d*.262)
	for i in 9:
		cot(a+Vector3(i*.125,0,.045),.86,i%6,false,true)
	if "--reel" in OS.get_cmdline_user_args(): slab("om_stone",Vector3(PLOT.get_center().x,F2+DECK,PLOT.get_center().y),Vector3(PLOT.size.x,.036,PLOT.size.y))
	else: sheet_("om_tile",a+Vector3(-.07,.13,.12),a+Vector3(1.07,.13,.12),a+Vector3(1.07,.155,.02),a+Vector3(-.07,.155,.02))
	# 배와 등대
	for k: Array in [[.42,-.22,.5],[1.35,-.30,-.4],[1.95,-.16,.2]]:
		piece(o+Vector3(k[0],.01,k[1]),k[2],func() -> void:
			block("om_tin3",Vector3(-.07,0,-.02),Vector3.RIGHT,Vector3.BACK,Vector3(.14,.022,.04))
			block("om_house1",Vector3(-.02,.022,-.014),Vector3.RIGHT,Vector3.BACK,Vector3(.05,.026,.028)))
	lathe("om_house0",o+Vector3(w-.22,.02,-d*.16),[[0.,.026],[.13,.017]])
	slab("om_brass",o+Vector3(w-.22,.15,-d*.16),Vector3(.02,.02,.02))
	town.lamp(o+Vector3(w-.22,.22,-d*.16),"ffd59a",.35,.7)

var spots_ := []
func free_(p: Vector3,r: float) -> bool:
	for k: Array in spots_:
		if absf(k[0].x-p.x)<k[1]+r-.02 and absf(k[0].z-p.z)<(k[1]+r)*.82:
			return false
	return true

func cot(p: Vector3,s: float,n: int,red: bool,flat_ := false) -> void:
	if plot(p.x,p.z,.08): return
	var w := .155*s
	var h := (.075 if n%2 else .11)*s
	var d := .105*s
	block("om_house%d"%n,p+Vector3(-w*.5,-.01,-d*.5),Vector3.RIGHT,Vector3.BACK,Vector3(w,h+.01,d))
	once("om_house%d"%n,p+Vector3(-w*.5,h,d*.5+.001),Vector3.RIGHT,Vector3.DOWN,Vector2(w,h))
	if flat_:
		return
	var t := "om_roof1" if red else "om_roof"
	var e := .018*s
	var a := p+Vector3(-w*.5-e,h-.004,d*.5+e)
	var b := p+Vector3(w*.5+e,h-.004,d*.5+e)
	var up := Vector3(0,.052*s,-d*.5-e)
	var over := Vector3(0,.0,-d-e*2.)
	sheet_(t,a,b,b+up,a+up)
	sheet_(t,b+over,a+over,a+up,b+up)
	for k: Array in [[a,a+over,a+up],[b+over,b,b+up]]:
		sheet_("om_house%d"%n,k[0],k[1],k[2],k[0])

func tree_(p: Vector3,s: float) -> void:
	if plot(p.x,p.z,.03): return
	var t := "om_tree%d"%([0,1,0,1,2][dice.randi()%5])
	var e: Vector2 = town.extent(t)*.62*s
	for k in 2:
		var b := Basis(Vector3.UP,k*PI*.5+p.x*9.)
		once(t,p-b.x*e.x*.5+Vector3.UP*e.y,b.x,Vector3.DOWN,e)

# ---- 기차
# 귀를 둥글린 네모 선로. s 미터 간 자리와 나아가는 쪽을 준다
func along(k: Dictionary,s: float) -> Array:
	var r: Rect2 = k.rect
	var c: float = k.bend
	var sides := [r.size.x-2.*c,r.size.y-2.*c,r.size.x-2.*c,r.size.y-2.*c]
	var arc := PI*.5*c
	s = fposmod(s,k.long)
	var at := Vector2(r.position.x+c,r.end.y)
	var way := Vector2(1,0)
	for i in 4:
		if s<=sides[i]:
			return [at+way*s,way]
		at += way*sides[i]
		s -= sides[i]
		var turn := Vector2(way.y,-way.x)
		var mid := at+turn*c
		if s<=arc:
			var a := s/c
			return [mid-turn*c*cos(a)+way*c*sin(a),way*cos(a)+turn*sin(a)]
		at = mid+way*c
		way = turn
		s -= arc
	return [at,way]

func rolling() -> void:
	town.stage = floors[2]
	town.lamp_layers = UP
	for k: Dictionary in [
		{"rect":Rect2(BED.position.x+.16,BED.position.y+.16,BED.size.x-.32,BED.size.y-.71),"bend":.34,"y":F2+DECK+.060,"speed":.42,"cars":4,"kind":0,"size":.56,"base":true},
		{"rect":Rect2(-HALF+.11,BACK+.12,HALF*2.-.22,-BACK-.29),"bend":.24,"y":F2+1.548,"speed":.62,"cars":5,"kind":2,"size":1.,"base":false}]:
		var r: Rect2 = k.rect
		k.long = 2.*(r.size.x+r.size.y)-8.*k.bend+TAU*k.bend
		town.bins = {}
		var n := int(k.long/.05/k.size)
		var g: float = .030*k.size
		for i in n:
			var p := along(k,i*k.long/n)
			var q := along(k,(i+1)*k.long/n)
			var a := Vector3(p[0].x,k.y,p[0].y)
			var b := Vector3(q[0].x,k.y,q[0].y)
			var x := Vector3(-p[1].y,0,p[1].x)
			bar(a-x*g*1.7,a+x*g*1.7,.010*k.size+.004,"om_wood")
			for side: float in [-1.,1.]:
				bar(a+x*g*side+Vector3.UP*.006,b+x*g*side+Vector3.UP*.006,.005,"om_brass")
			if k.base:      # 낮은 둑
				sheet_("om_stone",a+x*.055+Vector3.DOWN*.004,b+x*.055+Vector3.DOWN*.004,b-x*.055+Vector3.DOWN*.004,a-x*.055+Vector3.DOWN*.004)
		town.pack()
		var cars := []
		for i in k.cars:
			var z: float = k.size
			var kind: int = k.kind
			var e := Vector3(.30,.082,.072)*z
			var car := piece(Vector3.ZERO,0.,func() -> void:
				block("om_tin3",Vector3(-e.x*.5,.018*z,-e.z*.5),Vector3.RIGHT,Vector3.BACK,Vector3(e.x,e.y,e.z))
				once("om_car%d"%kind,Vector3(-e.x*.5,.018*z+e.y,e.z*.5+.0006),Vector3.RIGHT,Vector3.DOWN,Vector2(e.x,e.y))
				once("om_car%d"%kind,Vector3(e.x*.5,.018*z+e.y,-e.z*.5-.0006),Vector3.LEFT,Vector3.DOWN,Vector2(e.x,e.y))
				once("om_nose%d"%kind,Vector3(e.x*.5+.0006,.018*z+e.y,e.z*.5),Vector3.FORWARD,Vector3.DOWN,Vector2(e.z,e.y))
				once("om_nose%d"%kind,Vector3(-e.x*.5-.0006,.018*z+e.y,-e.z*.5),Vector3.BACK,Vector3.DOWN,Vector2(e.z,e.y))
				block("om_tin3",Vector3(-e.x*.46,.018*z+e.y,-e.z*.36),Vector3.RIGHT,Vector3.BACK,Vector3(e.x*.92,.009*z,e.z*.72))
				for x: float in [-.32,.32]:
					block("om_iron",Vector3(e.x*x-.03*z,.004*z,-e.z*.4),Vector3.RIGHT,Vector3.BACK,Vector3(.06*z,.016*z,e.z*.8)))
			paint(car,UP,1.)
			cars.append(car)
		var head: OmniLight3D = town.lamp(Vector3.ZERO,"ffd59a",.45 if k.base else .5,.55 if k.base else .9)
		head.light_volumetric_fog_energy = .5
		k.head = head
		k.list = cars
		trains.append(k)

func roll(now: float) -> void:
	for k: Dictionary in trains:
		# 가끔 역에 섰다가 다시 떠난다
		var s: float = now*k.speed
		if k.base:
			var lap := fposmod(now,26.)
			s = (floorf(now/26.)+smoothstep(0.,1.,clampf(lap/22.,0.,1.))*.35+clampf(lap/22.,0.,1.)*.65)*k.long
		for i in k.list.size():
			var p := along(k,s-i*.315*k.size)
			var car: Node3D = k.list[i]
			car.position = Vector3(p[0].x,k.y+.010,p[0].y)
			car.rotation.y = atan2(-p[1].y,p[1].x)
		var f := along(k,s+.24*k.size)
		k.head.position = Vector3(f[0].x,k.y+.07*k.size,f[0].y)

# ---- 문. 안으로 열린다
func entrance() -> void:
	door = Node3D.new()
	door.position = Vector3(PORCH[0],.02,-.08)
	add_child(door)
	town.stage = door
	town.bins = {}
	var s := Vector2(1.0,2.27)
	once("om_door",Vector3(0,s.y,.02),Vector3.RIGHT,Vector3.DOWN,s)
	once("om_door",Vector3(s.x,s.y,-.02),Vector3.LEFT,Vector3.DOWN,s)
	town.face("om_dark",Vector3(s.x,s.y,.02),Vector3.FORWARD,Vector3.DOWN,Vector2(.04,s.y))
	town.pack()
	for node in door.get_children():
		node.layers = 4|ROOM
		node.set_instance_shader_parameter("fold",Vector4(0,0,1.2,-2.))
	pane(Vector3(.10,s.y-.13,0),Vector3.RIGHT,Vector2(s.x-.20,1.28),door)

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
	return near and p.z<.75 and p.z>BACK and absf(p.x)<2.75 and p.y<7.

func allows(p: Vector3) -> bool:
	if p.z<.12 and p.z>-.75 and gap<.8 and p.y<2.5:
		return false
	return not under(p).is_empty()

func stand(p: Vector3) -> float:
	var h := under(p)
	return h[0] if h else clampf(p.y-1.6,0.,F2)

# ---- 움직임
func tick(delta: float,at: Vector3) -> void:
	var p := to_local(at)
	near = town.in_sight(p)
	visible = near
	if not near:
		return
	if hold>=0.:
		wanted = hold>.5
	else:
		wanted = p.z>-1.3 and p.z<(1.5 if not wanted else 1.9) and absf(p.x)<(.8 if p.z>0. else 1.) and p.y<2.5
	gap = move_toward(gap,1. if wanted else 0.,delta/1.0)
	settle()
	var now: float = floorf(town.clock*15.)/15.
	for i in hung_.size():
		hung_[i].rotation.z = .010*sin(now*.8+i*2.3)
	flyer.rotation.y = now*.55
	# 태엽이 풀리는 동안 뒤뚱거리다 멎고, 다시 감긴 듯 걷는다
	for i in robots.size():
		var t := fposmod(now+i*2.7,9.)
		var on := smoothstep(0.,.3,t)*(1.-smoothstep(5.2,6.4,t))
		robots[i].rotation.z = .07*on*sin(now*9.+i)
		robots[i].rotation.y = -.3+i*.3+.10*on*sin(now*4.5+i)
	for i in spin.size():
		var t := fposmod(now+i*3.1,12.)
		var on := 1.-smoothstep(6.,10.5,t)
		spin[i].rotation = Vector3(.32*(1.-on)*cos(now*5.),now*14.*float(on>.02),.32*(1.-on)*sin(now*5.))
	roll(town.clock)
	ray.light_energy = 5.*(1.+.04*sin(now*.5))
	disc_.light_energy = 6.*(1.+.04*sin(now*.45))

func settle() -> void:
	door.rotation.y = 1.45*smoothstep(0.,1.,smoothstep(.05,1.,gap))
