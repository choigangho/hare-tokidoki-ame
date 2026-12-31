extends "res://pixel/Shop.gd"
## 종이우산 공방 照降屋. 상점가 어귀 모퉁이집이다. 동쪽은 그을린 널의 이층, 서쪽은 단층이고 그 지붕 위가 우산을 펴 말리는 마루다.
## 지는 해가 마루의 우산을 비쳐 들어와 종이마다 제 빛깔로 물든다(leaf.gdshader, 그림의 glow 가 비치는 정도). 거리에서도 올려다보인다.
## 아래층은 가게와 종이 바르는 자리, 위층은 살 사이를 색실로 엮는 방이고 옆문으로 마루에 나간다.
## 손님은 우산 하나를 폈다 접는다. 우산은 펴진 정도(e)마다 살을 새로 세우고, 쥔 자리는 그림(own/umbrella.py 의 try_)과 같은 셈이다.
## 이 노드의 +z 가 거리, +x 가 동쪽이다.
const LOT := [-28.6,-20.6,-1]
const WALK := [Vector2(-24.,-1.9),Vector2(-24.,-4.4),Vector2(-25.1,-4.7),Vector2(-25.1,-6.95),Vector2(-22.4,-6.95),Vector2(-22.4,-5.25),Vector2(-21.2,-5.25),Vector2(-21.2,-9.25),Vector2(-24.2,-9.25),Vector2(-24.2,-6.9),Vector2(-25.55,-6.9),Vector2(-28.0,-6.9),Vector2(-28.0,-5.0),Vector2(-28.0,-6.9),Vector2(-24.2,-6.9),Vector2(-24.2,-9.25),Vector2(-21.2,-9.25),Vector2(-21.2,-5.2),Vector2(-22.4,-5.2),Vector2(-24.,-4.4),Vector2(-24.,-1.8),Vector2(-26.5,-.4)]
const FILM := {"clock":2.,"take":[[0.,Vector3(-36.6,1.60,1.20),Vector3(-26.8,3.60,-4.6)],[5.,Vector3(-31.6,1.60,.60),Vector3(-26.4,3.90,-4.4)],[8.5,Vector3(-27.2,1.60,.20),Vector3(-25.2,2.60,-3.8)],[11.,Vector3(-24.4,1.60,-1.40),Vector3(-24.2,1.45,-7.0)],[14.,Vector3(-24.0,1.60,-3.90),Vector3(-26.4,1.35,-6.2)],[18.,Vector3(-24.6,1.60,-4.60),Vector3(-26.9,1.50,-5.9)],[22.,Vector3(-25.0,1.60,-5.60),Vector3(-25.9,.95,-8.4)],[26.,Vector3(-25.0,1.60,-6.85),Vector3(-26.0,.95,-8.4)],[29.,Vector3(-23.0,1.60,-6.93),Vector3(-21.4,1.70,-6.4)],[32.,Vector3(-22.2,1.60,-5.36),Vector3(-21.2,1.90,-7.2)],[34.,Vector3(-21.2,1.62,-5.34),Vector3(-21.3,3.00,-8.6)],[39.,Vector3(-21.2,4.70,-9.00),Vector3(-23.0,4.60,-8.6)],[42.,Vector3(-22.6,4.70,-9.25),Vector3(-22.7,3.90,-5.2)],[44.5,Vector3(-24.05,4.70,-9.18),Vector3(-22.7,3.85,-5.0)],[47.,Vector3(-24.23,4.70,-8.50),Vector3(-22.8,3.80,-4.9)],[50.5,Vector3(-24.25,4.70,-6.92),Vector3(-25.6,4.30,-6.7)],[53.,Vector3(-25.5,4.70,-6.92),Vector3(-28.2,4.20,-6.0)],[57.,Vector3(-26.8,4.70,-6.90),Vector3(-28.0,4.10,-4.6)],[61.,Vector3(-28.0,4.70,-6.70),Vector3(-36.0,4.90,-9.5)],[65.,Vector3(-28.0,4.70,-5.60),Vector3(-24.0,3.50,-.6)],[68.,Vector3(-28.0,4.70,-5.10),Vector3(-20.0,3.00,.6)]]}
const ROOM := 1024       # 장난감 가게와 같은 층. 스무 걸음 넘게 떨어졌다
const UP := 2048
const HALF := 3.85
const BACK := -6.45
const F2 := 3.10
const MID := -.30        # 이층집의 서쪽 벽. 그 서쪽이 마루다
const LID := 2.86
const EAVE := 5.75
const RIDGE := Vector2(-3.3,7.35)
const PORCH := [-.98,2.18]
const PANEL := .79
const FEED := Vector3(-1.30,.36,-5.45)       # 종이 바르는 사람
const LADY := Vector3(1.75,F2,-2.45)         # 색실 엮는 사람
const GUEST := Vector3(-1.75,0,-2.45)        # 우산을 펴 보는 손님. 서쪽을 본다
const OILER := Vector3(-2.05,F2,-1.05)
const WAYS := [
	[-4.,4.,.7,.98,0.,0.,0],[.05,1.15,-1.0,.98,0.,0.,0],[-.75,2.10,-1.5,-.55,0.,0.,0],[-.75,-.10,-3.75,-.55,0.,0.,0],[1.35,2.72,-3.75,-.9,0.,0.,0],[-1.4,2.72,-3.75,-3.35,0.,0.,0],
	[2.6,3.62,-2.05,-1.68,0.,0.,0],[3.22,3.60,-5.60,-1.98,F2,0.,12],[.12,3.60,-6.10,-5.56,F2,F2,0],[.12,.62,-6.10,-.70,F2,F2,0],[-1.25,.30,-3.68,-3.32,F2,F2,0],[-1.25,-.78,-6.05,-.62,F2,F2,0],[-3.55,-.78,-3.72,-3.28,F2,F2,0],[-3.55,-3.25,-5.9,-.75,F2,F2,0]]
var floors: Array[Node3D] = []
var leaves_: Array[Node3D] = []
var hung_: Array[Node3D] = []
var papers: Array[ShaderMaterial] = []
var ray: SpotLight3D
var dusk: SpotLight3D
var frame_: Node3D        # 종이를 바르는 우산
var sheets_: MeshInstance3D
var laid := -1
var brolly_: Node3D       # 손님의 우산
var canopy: MeshInstance3D
var tick_ := -1
var dice := RandomNumberGenerator.new()

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "umbrella"
	own = true
	deep = -BACK
	position = at
	name = "umbrella"
	dice.seed = 27
	town.street.add_child(self)
	for n in 8:
		for tail: String in ["","i"]:
			papers.append(town.skin("wg_open%d%s"%[n,tail],"leaf"))
	papers.append(town.skin("wg_wet","leaf"))
	var kept: Dictionary = town.bins
	town.eye.cull_mask |= ROOM|UP
	town.under.cull_mask |= ROOM|UP
	storey(1,0.,front_)
	storey(1,0.,deck_)
	quiet(storey(1,0.,beyond))
	storey(ROOM,1.35,shop_)
	storey(ROOM,1.35,making)
	storey(UP,1.5,upper_)
	entrance()
	curtain("wg_noren",1.60,.62,2.05,3)
	cloths[0].position = Vector3((PORCH[0]+PORCH[1])*.5,0,.06)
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

func bar(a: Vector3,b: Vector3,w := .03,title := "wg_iron") -> void:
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

# ---- 우산
# 원뿔 한 겹. at 은 꼭지, d 는 손잡이 쪽, r·h 는 가장자리의 반지름과 깊이. fold 는 접힌 골의 깊이, u 는 도는 범위(0~1), v 는 바른 데까지
func cone(tool: SurfaceTool,at: Vector3,d: Vector3,r: float,h: float,inner := false,sides := 20,fold := 0.,u := Vector2(0,1),v := 1.,spin := 0.) -> void:
	var x := d.cross(Vector3.UP if absf(d.y)<.9 else Vector3.FORWARD).normalized()
	var y := d.cross(x)
	var rows_ := [0.,.16,.55,1.] if v>=1. else [0.,.16*v,.55*v,v]
	var spot := func(i: int,s: float) -> Vector3:
		var a := TAU*lerpf(u.x,u.y,float(i)/sides)+spin
		var w := r*s*(1.-fold*float(i%2)*(.3+.7*s))
		return at+(x*cos(a)+y*sin(a))*w+d*(h*pow(s,1.25)+(.005 if inner else 0.))
	for i in sides:
		for j in 3:
			var q := [spot.call(i,rows_[j]),spot.call(i+1,rows_[j]),spot.call(i+1,rows_[j+1]),spot.call(i,rows_[j+1])]
			var a := TAU*lerpf(u.x,u.y,(i+.5)/sides)+spin
			var n: Vector3 = ((x*cos(a)+y*sin(a))*h-d*r).normalized()*(-1. if inner else 1.)
			var order := [0,1,2,0,2,3] if (q[2]-q[0]).cross(q[1]-q[0]).dot(n)>0. or (q[2]-q[0]).cross(q[3]-q[0]).dot(n)<0. else [0,2,1,0,3,2]
			for k: int in order:
				tool.set_normal(n)
				tool.set_tangent(Plane(-x*sin(a)+y*cos(a),1.))
				tool.set_uv(Vector2((1. if inner else -1.)*lerpf(u.x,u.y,(i+[0,1,1,0][k])/float(sides)),[rows_[j],rows_[j],rows_[j+1],rows_[j+1]][k]))
				tool.add_vertex(q[k])

func bin(title: String) -> SurfaceTool:
	town.skin(title)
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	return town.bins[title]

# 펼친 우산 하나. n 은 빛깔, stick 은 손잡이의 길이
func brolly(at: Vector3,d: Vector3,n: int,stick := .84,spin := 0.,r := .62) -> void:
	d = d.normalized()
	cone(bin("wg_open%d"%n),at,d,r,.21,false,20,0.,Vector2(0,1),1.,spin)
	cone(bin("wg_open%di"%n),at,d,r,.21,true,20,0.,Vector2(0,1),1.,spin)
	bones(at,d,r,.21,10,spin)
	bar(at-d*.045,at+d*.03,.045,"wg_jar")
	if stick>0.:
		bar(at+d*.03,at+d*stick,.022,"wg_cane")
		bar(at+d*(stick-.20),at+d*(stick-.02),.029,"wg_dark")

# 살을 받치는 받침살과 그것을 모으는 도르래
func bones(at: Vector3,d: Vector3,r: float,h: float,count: int,spin := 0.) -> void:
	var x := d.cross(Vector3.UP if absf(d.y)<.9 else Vector3.FORWARD).normalized()
	var y := d.cross(x)
	var hub := at+d*(h+.13)
	bar(hub-d*.025,hub+d*.035,.042,"wg_wood")
	for i in count:
		var a := TAU*i/count+spin
		bar(hub,at+(x*cos(a)+y*sin(a))*r*.50+d*(h*.44),.007,"wg_cane")

# 접은 우산. a 는 물미(아래), up 은 손잡이 쪽
func shut(a: Vector3,up: Vector3,n: int,s := 1.) -> void:
	up = up.normalized()
	var b := piece(a,0.,func() -> void:
		lathe("wg_shut%d"%n,Vector3.ZERO,[[0.,.026],[.08,.030],[.55,.036],[.66,.030]])
		bar(Vector3(0,.64,0),Vector3(0,.90,0),.022,"wg_cane")
		bar(Vector3(0,.74,0),Vector3(0,.88,0),.028,"wg_dark")
		bar(Vector3(0,-.04,0),Vector3(0,.01,0),.03,"wg_jar"))
	b.basis = Basis(Quaternion(Vector3.UP,up)).scaled(Vector3.ONE*s)

# ---- 거리에서 보이는 겉
func front_(_node: Node3D) -> void:
	# 아래층 앞: 우산을 늘어놓은 창, 미닫이 네 짝, 널벽과 살창
	wall("wg_char",Vector2(-4,0),Vector2(-1.02,0),0.,2.86,[[.32,2.74,.48,2.20]])
	wall("wg_char",Vector2(-1.02,0),Vector2(2.22,0),2.26,2.86)
	wall("wg_char",Vector2(2.22,0),Vector2(4,0),0.,2.86,[[.34,1.44,.95,2.10]])
	once("wg_bars",Vector3(2.52,2.13,.02),Vector3.RIGHT,Vector3.DOWN,Vector2(1.18,1.21))
	slab("wg_wood",Vector3(-2.47,.42,.04),Vector3(2.60,.07,.24))
	slab("wg_wood",Vector3(-2.47,2.19,.03),Vector3(2.60,.08,.12))
	for x: float in [-3.72,-2.47,-1.22]:
		slab("wg_wood",Vector3(x,.48,.02),Vector3(.07,1.72,.09))
	for x: float in [-3.94,-1.06,2.26,3.94]:
		slab("wg_dark",Vector3(x,0,.02),Vector3(.13,2.9,.14))
	slab("wg_dark",Vector3(.60,2.22,.02),Vector3(3.24,.10,.14))
	slab("wg_step",Vector3(.60,-.01,.0),Vector3(3.24,.05,.22))
	slab("wg_jar",Vector3(0,-.02,.03),Vector3(8.,.14,.10))
	# 서쪽 옆벽. 낮은 볕이 드는 살창이 있다
	wall("wg_char",Vector2(-4,BACK-.15),Vector2(-4,0),0.,3.06,[[3.10,5.30,.95,2.25]])
	once("wg_bars",Vector3(-4.02,2.28,-3.53),Vector3.BACK,Vector3.DOWN,Vector2(1.13,1.36))
	once("wg_bars",Vector3(-4.02,2.28,-2.40),Vector3.BACK,Vector3.DOWN,Vector2(1.13,1.36))
	for z: float in [-.06,-2.3,-4.6,BACK-.09]:
		slab("wg_dark",Vector3(-4.02,0,z),Vector3(.12,3.06,.13))
	slab("wg_jar",Vector3(-4.03,-.02,-3.3),Vector3(.10,.16,6.6))
	# 길로 내민 기와 차양
	sheet_("wg_roof",Vector3(-4.1,2.62,.92),Vector3(4.05,2.62,.92),Vector3(4.05,3.02,.0),Vector3(-4.1,3.02,.0))
	sheet_("wg_dark",Vector3(4.05,2.57,.92),Vector3(-4.1,2.57,.92),Vector3(-4.1,2.96,.0),Vector3(4.05,2.96,.0))
	slab("wg_dark",Vector3(-.02,2.50,.86),Vector3(8.14,.09,.08))
	for i in 33:
		var x := -4.05+i*.252
		bar(Vector3(x,2.655,.94),Vector3(x,3.05,.0),.06,"wg_roof")
		lathe("wg_iron",Vector3(x,2.60,.94),[[0.,.01],[.02,.04],[.06,.04],[.08,.01]])
	for x: float in [-3.94,-1.06,2.26,3.94]:
		bar(Vector3(x,2.05,.06),Vector3(x,2.54,.80),.06,"wg_dark")
	# 이층 앞. 널벽에 살창
	wall("wg_char",Vector2(MID,0),Vector2(4,0),2.9,EAVE+.15,[[.95,3.45,3.85,5.10]])
	once("wg_bars",Vector3(MID+.92,5.13,.03),Vector3.RIGHT,Vector3.DOWN,Vector2(1.28,1.31))
	once("wg_bars",Vector3(MID+2.20,5.13,.03),Vector3.RIGHT,Vector3.DOWN,Vector2(1.28,1.31))
	slab("wg_wood",Vector3(MID+2.2,3.78,.06),Vector3(2.7,.07,.16))
	for x: float in [MID+.05,3.94]:
		slab("wg_dark",Vector3(x,2.9,.02),Vector3(.13,EAVE-2.75,.14))
	# 이층의 서쪽 벽과 박공. 마루로 나가는 문이 나 있다
	wall("wg_char",Vector2(MID,BACK-.15),Vector2(MID,0),F2,EAVE,[[2.60,3.60,F2,F2+2.02]])
	sheet_("wg_char",Vector3(MID,EAVE,BACK-.15),Vector3(MID,EAVE,.0),Vector3(MID,RIDGE.y-.05,RIDGE.x),Vector3(MID,EAVE+.02,BACK-.14))
	slab("wg_dark",Vector3(MID-.03,F2+2.02,-3.5),Vector3(.12,.10,1.2))
	for z: float in [-4.04,-2.96]:
		slab("wg_dark",Vector3(MID-.03,F2,z),Vector3(.12,2.05,.08))
	once("wg_door",Vector3(MID-.05,F2+2.02,-2.92),Vector3.BACK,Vector3.DOWN,Vector2(.9,2.0))
	sheet_("wg_roof",Vector3(MID-.55,EAVE,.50),Vector3(4.02,EAVE,.50),Vector3(4.02,RIDGE.y,RIDGE.x),Vector3(MID-.55,RIDGE.y,RIDGE.x))
	sheet_("wg_roof",Vector3(4.02,EAVE,BACK-.65),Vector3(MID-.55,EAVE,BACK-.65),Vector3(MID-.55,RIDGE.y,RIDGE.x),Vector3(4.02,RIDGE.y,RIDGE.x))
	sheet_("wg_dark",Vector3(4.02,EAVE-.05,.50),Vector3(MID-.55,EAVE-.05,.50),Vector3(MID-.55,RIDGE.y-.05,RIDGE.x),Vector3(4.02,RIDGE.y-.05,RIDGE.x))
	sheet_("wg_dark",Vector3(MID-.55,EAVE-.05,BACK-.65),Vector3(4.02,EAVE-.05,BACK-.65),Vector3(4.02,RIDGE.y-.05,RIDGE.x),Vector3(MID-.55,RIDGE.y-.05,RIDGE.x))
	for i in 18:
		var x := MID-.5+i*.264
		bar(Vector3(x,EAVE+.035,.52),Vector3(x,RIDGE.y+.03,RIDGE.x),.06,"wg_roof")
	for k: Array in [[.50,EAVE],[BACK-.65,EAVE]]:
		bar(Vector3(MID-.55,k[1]-.03,k[0]),Vector3(MID-.55,RIDGE.y-.02,RIDGE.x),.13,"wg_dark")
	bar(Vector3(MID-.6,RIDGE.y+.07,RIDGE.x),Vector3(4.02,RIDGE.y+.07,RIDGE.x),.20,"wg_roof")
	# 간판 셋: 나무 현판, 종이 우산, 고친다는 깃발
	town.crate("wg_name","wg_dark",Vector3(1.95,3.02,.42),.07,0.,false)
	for x: float in [.85,3.05]:
		bar(Vector3(x,3.55,.40),Vector3(x,3.72,.02),.025,"wg_iron")
	bar(Vector3(-3.05,3.72,-.06),Vector3(-3.05,3.92,.52),.03,"wg_iron")
	brolly(Vector3(-3.05,4.02,.66),Vector3(0,-.10,-1),1,.62,1.9)
	once("wg_flag",Vector3(3.42,2.46,.16),Vector3.RIGHT,Vector3.DOWN)
	# 문 옆의 걸상과 우산 꽂은 독
	slab("wg_wood",Vector3(3.05,.40,.42),Vector3(1.10,.05,.34))
	for x: float in [2.62,3.48]:
		slab("wg_dark",Vector3(x,0,.42),Vector3(.06,.40,.28))
	barrel(Vector3(-1.42,0,.42),[0,2,4,7,3],1.)
	town.lamp(Vector3(.6,2.42,.85),"ffcf90",.9,2.8)
	town.lamp(Vector3(-2.5,2.35,.80),"ffcf90",.6,2.4)

# 우산을 꽂아 둔 독
func barrel(at: Vector3,kinds: Array,s := 1.) -> void:
	lathe("wg_jar",at,[[0.,.15*s],[.04,.17*s],[.30*s,.21*s],[.42*s,.19*s],[.45*s,.20*s],[.45*s,.17*s],[.12*s,.15*s]])
	for i in kinds.size():
		var a := TAU*i/kinds.size()+at.x
		var lean := Vector3(cos(a)*.16,1.,sin(a)*.16)
		shut(at+Vector3(cos(a)*.07*s,.10,sin(a)*.07*s),lean,kinds[i])

# ---- 지붕 위 마루
func deck_(_node: Node3D) -> void:
	deck("wg_deck",-4.02,MID,BACK-.1,-.02,F2)
	for z: float in [-.03,BACK-.10]:
		slab("wg_wood",Vector3((-4.02+MID)*.5,F2-.20,z),Vector3(MID+4.02,.19,.12))
	slab("wg_wood",Vector3(-4.0,F2-.20,-3.3),Vector3(.12,.19,6.6))
	# 난간
	for k: Array in [[Vector3(-3.95,0,-.08),Vector3(MID-.1,0,-.08)],[Vector3(-3.95,0,BACK-.02),Vector3(MID-.1,0,BACK-.02)],[Vector3(-3.95,0,BACK-.02),Vector3(-3.95,0,-.08)]]:
		var a: Vector3 = k[0]+Vector3.UP*F2
		var b: Vector3 = k[1]+Vector3.UP*F2
		var n := roundi(a.distance_to(b)/.92)
		for i in n+1:
			bar(a.lerp(b,float(i)/n),a.lerp(b,float(i)/n)+Vector3.UP*.86,.065,"wg_wood")
		for y: float in [.30,.58]:
			bar(a+Vector3.UP*y,b+Vector3.UP*y,.035,"wg_wood")
		bar(a+Vector3.UP*.86,b+Vector3.UP*.86,.075,"wg_wood")
	# 바닥에 뉘어 말리는 우산. 가장자리와 손잡이 끝이 바닥에 닿는다
	for k: Array in [[-2.55,-4.35,.5,0],[-1.72,-4.55,2.6,6],[-2.95,-5.30,4.4,2],[-2.05,-5.35,1.4,5],[-1.65,-6.02,5.4,3],[-2.80,-6.05,3.4,1],[-2.62,-2.62,3.7,4],[-1.72,-2.55,.4,1],[-2.85,-1.85,5.2,3]]:
		var way := Vector3(cos(k[2]),0,sin(k[2]))
		brolly(Vector3(k[0],F2+.565,k[1])-way*.2,way-Vector3.UP,k[3],.80,k[0]*3.)
	# 장대에 매달아 말리는 우산
	for z: float in [-5.05,-2.05,-.42]:
		for x: float in [-3.85,-.55]:
			bar(Vector3(x,F2,z),Vector3(x+.03,F2+2.35,z),.055,"wg_cane")
		bar(Vector3(-4.1,F2+2.26,z+.04),Vector3(-.40,F2+2.28,z+.04),.045,"wg_cane")
	for k: Array in [[-3.30,-5.05,1,.10],[-2.42,-5.05,2,-.12],[-1.52,-5.05,0,.06],[-3.25,-2.05,5,-.08],[-2.35,-2.05,6,.14],[-1.45,-2.05,4,-.06],[-2.45,-.42,3,.34],[-1.40,-.42,2,.22],[-3.45,-.42,0,.28]]:
		hung_.append(piece(Vector3(k[0],F2+2.24,k[1]+.04),0.,func() -> void:
			bar(Vector3.ZERO,Vector3(0,-.12,0),.008,"wg_paper")
			brolly(Vector3(0,-.16-absf(k[3]),0),Vector3(k[3],-1,k[3]*.7),k[2],.80,k[0])))
	# 기름 먹이는 사람과 그 앞의 우산, 기름 단지
	town.actor("oiler_rub",OILER,-PI*.5,.0)
	bar(OILER+Vector3(-.95,0,0),OILER+Vector3(-.95,.40,0),.09,"wg_wood")
	brolly(OILER+Vector3(-.95,.72,0),Vector3(0,-1,0),2,.40,.3)
	lathe("wg_jar",OILER+Vector3(-.42,0,-.42),[[0.,.09],[.02,.11],[.14,.12],[.18,.09],[.19,.10],[.19,.07],[.12,.06]])
	town.lamp(Vector3(-.6,F2+2.1,-2.7),"ffc478",.7,2.6)
	slab("wg_iron",Vector3(MID-.10,F2+2.18,-2.62),Vector3(.18,.03,.03))
	town.loose("wg_lamp",Vector3(MID-.22,F2+1.95,-2.62))

# 마루에서 내다보이는 이웃 지붕들. 해를 가리지 않게 그림자는 뜨지 않는다
func beyond(_node: Node3D) -> void:
	if town.village: return      # 마을이 있으면 가짜 이웃집을 세우지 않는다. 그 자리는 큰길과 철길이다
	for k: Array in [[-1.5,-15.,7.,5.5,4.3,0],[7.,-16.,8.,6.,5.2,0],[-11.,-17.,7.,6.,3.2,1],[-21.,-15.5,8.,5.5,3.0,0],[-19.5,-25.,9.,6.,4.4,1],[-6.,-26.,10.,6.,5.6,0],[-31.,-22.,8.,7.,3.6,0],[-33.,-12.,7.,5.,2.9,1],[8.,-28.,9.,6.,6.6,1]]:
		var c := Vector3(k[0],0,k[1])
		var w: float = k[2]*.5
		var d: float = k[3]*.5
		var h: float = k[4]
		var skin_ := "wg_mud" if k[5] else "wg_char"
		wall(skin_,Vector2(c.x-w,c.z+d),Vector2(c.x+w,c.z+d),0.,h)
		wall(skin_,Vector2(c.x-w,c.z-d),Vector2(c.x-w,c.z+d),0.,h)
		wall(skin_,Vector2(c.x+w,c.z+d),Vector2(c.x+w,c.z-d),0.,h)
		for x: float in [-.5,.45]:
			once("wg_shoji",Vector3(c.x+w*x,h-.5,c.z+d+.02),Vector3.RIGHT,Vector3.DOWN,Vector2(1.2,1.))
		var top := h+d*.62
		sheet_("wg_roof",Vector3(c.x-w-.4,h-.15,c.z+d+.5),Vector3(c.x+w+.4,h-.15,c.z+d+.5),Vector3(c.x+w+.4,top,c.z),Vector3(c.x-w-.4,top,c.z))
		sheet_("wg_roof",Vector3(c.x+w+.4,h-.15,c.z-d-.5),Vector3(c.x-w-.4,h-.15,c.z-d-.5),Vector3(c.x-w-.4,top,c.z),Vector3(c.x+w+.4,top,c.z))
		sheet_(skin_,Vector3(c.x-w,h,c.z-d),Vector3(c.x-w,h,c.z+d),Vector3(c.x-w,top-.05,c.z),Vector3(c.x-w,h+.02,c.z-d+.01))
		sheet_(skin_,Vector3(c.x+w,h,c.z+d),Vector3(c.x+w,h,c.z-d),Vector3(c.x+w,top-.05,c.z),Vector3(c.x+w,h+.02,c.z+d-.01))
		bar(Vector3(c.x-w-.45,top+.05,c.z),Vector3(c.x+w+.45,top+.05,c.z),.22,"wg_roof")
	for i in 9:
		once("wg_trees",Vector3(-46.+i*7.2,6.4+1.6*sin(i*2.1),-33.-absf(i-4.)*.8),Vector3.RIGHT,Vector3.DOWN,Vector2(9.6,5.4))

# ---- 아래층
func shop_(_node: Node3D) -> void:
	deck("wg_floor",-HALF,HALF,BACK,.02,.015)
	deck("wg_ceil",-HALF,3.0,BACK,-.08,LID)
	deck("wg_ceil",3.0,HALF,-2.95,-.08,LID)
	deck("wg_ceil",3.0,HALF,BACK,-5.62,LID)
	wall("wg_mud",Vector2(-HALF,-.08),Vector2(-HALF,BACK),0.,LID,[[1.22,3.42,.95,2.25]])
	wall("wg_mud",Vector2(HALF,BACK),Vector2(HALF,-.08),0.,F2)
	wall("wg_mud",Vector2(HALF+.006,BACK),Vector2(HALF+.006,-.08),F2,F2+2.6)      # 2층 벽 바로 뒤로 물려 겹쳐 번쩍이지 않게
	wall("wg_mud",Vector2(-HALF,BACK),Vector2(HALF,BACK),0.,LID)
	wall("wg_mud",Vector2(HALF,-.08),Vector2(2.22,-.08),0.,LID,[[.19,1.29,.95,2.10]])
	wall("wg_mud",Vector2(2.22,-.08),Vector2(-1.02,-.08),2.26,LID)
	wall("wg_mud",Vector2(-1.02,-.08),Vector2(-HALF,-.08),0.,LID,[[.24,2.66,.48,2.20]])
	for z: float in [-1.35,-2.72,-4.05,-5.35]:
		slab("wg_dark",Vector3(-.42,LID-.17,z),Vector3(6.85,.17,.15))
	for z: float in [-.15,-1.35,-4.05,BACK+.07]:
		slab("wg_dark",Vector3(-HALF+.06,0,z),Vector3(.13,LID,.13))
	for z: float in [-.15,BACK+.07]:
		slab("wg_dark",Vector3(HALF-.06,0,z),Vector3(.13,LID,.13))
	slab("wg_dark",Vector3(-HALF+.02,.86,-2.40),Vector3(.12,.09,2.4))
	slab("wg_dark",Vector3(-HALF+.02,2.24,-2.40),Vector3(.12,.09,2.4))
	window_()
	racks()
	stairs()
	# 천장에 펼쳐 매단 우산들
	for k: Array in [[-2.75,-1.55,2,.34],[-1.80,-1.15,5,-.24],[-.55,-1.95,0,.22],[.95,-2.05,1,-.18],[2.05,-1.35,4,.26],[-2.95,-3.75,3,-.2],[1.55,-3.55,6,.2]]:
		hung_.append(piece(Vector3(k[0],LID-.02,k[1]),0.,func() -> void:
			bar(Vector3.ZERO,Vector3(0,-.10,0),.006,"wg_paper")
			brolly(Vector3(0,-.13,0),Vector3(k[3],-1,-k[3]*.8),k[2],0.,k[0]*2.,.58)))
	for k: Array in [[Vector3(.55,1.86,-2.75),1.0,true],[Vector3(-1.30,1.72,-5.0),1.05,true],[Vector3(1.0,1.80,-5.3),.6,false]]:
		var x: float = k[0].x
		slab("wg_iron",Vector3(x,k[0].y+.28,k[0].z),Vector3(.012,LID-k[0].y-.28,.012))
		town.loose("wg_lamp",k[0])
		town.lamp(k[0]-Vector3.UP*.03,"ffc478",k[1],3.4,k[2])
	ray = beam(Vector3(-12.5,4.6,-5.9),Vector3(-2.2,1.05,-2.45),12.,8.5,ROOM,ROOM)
	town.lamp(Vector3(-3.1,1.7,-2.4),"ffb870",.55,2.6)

# 길가 창 안쪽: 펼친 우산 셋과 뉘어 둔 우산
func window_() -> void:
	slab("wg_wood",Vector3(-2.45,.40,-.68),Vector3(2.75,.05,1.12))
	slab("wg_dark",Vector3(-2.45,0,-1.20),Vector3(2.75,.40,.06))
	for k: Array in [[-3.18,-.70,1.2,0],[-1.82,-.78,2.2,2]]:
		var way := Vector3(cos(k[2]),0,-sin(k[2]))
		brolly(Vector3(k[0],.45+.52,k[1])+way*-.12,way-Vector3.UP*1.05,k[3],.74,k[0],.56)
	brolly(Vector3(-2.48,1.62,-.52),Vector3(.10,-.35,-1),5,.30,.4,.50)
	for i in 3:
		shut(Vector3(-2.75+i*.24,.49,-.34),Vector3(.3,.03,-.05),[6,4,7][i],.62)
	for x: float in [-3.0,-1.9]:
		once("wg_tag",Vector3(x,.62,-.10),Vector3.RIGHT,Vector3.DOWN)

# 접은 우산을 세워 둔 선반, 가운데 상, 벽의 글
func racks() -> void:
	slab("wg_wood",Vector3(3.10,.10,-.72),Vector3(1.36,.05,.96))
	slab("wg_wood",Vector3(3.10,.72,-.72),Vector3(1.36,.035,.96))
	for x: float in [2.42,3.78]:
		for z: float in [-.26,-1.18]:
			slab("wg_dark",Vector3(x,0,z),Vector3(.06,1.02,.06))
	for i in 28:
		var x := 2.56+(i%7)*.18
		var z := -.36-(i/7)*.24
		if (i*5)%13==4:
			continue
		shut(Vector3(x+dice.randf_range(-.02,.02),.17,z),Vector3(dice.randf_range(-.05,.05),1.,dice.randf_range(-.05,.05)),(i*3+i/7)%8,1.02)
	barrel(Vector3(2.38,0,-1.62),[1,5,1,6],.9)
	# 가운데 상: 도르래, 실, 장부
	slab("wg_wood",Vector3(.62,.62,-2.55),Vector3(1.02,.05,.72))
	for x: float in [.18,1.06]:
		for z: float in [-2.26,-2.84]:
			slab("wg_dark",Vector3(x,0,z),Vector3(.055,.62,.055))
	slab("wg_dark",Vector3(.62,.20,-2.55),Vector3(.95,.03,.62))
	for i in 4:
		shut(Vector3(.24,.705+float(i/3)*.07,-2.32-(i%3)*.11+float(i/3)*.05),Vector3(1.,.02,.03),[3,0,7,2][i],.72)
	for i in 5:
		lathe("wg_wood",Vector3(.36+(i%3)*.12,.67,-2.74-(i/3)*.09),[[0.,.030],[.02,.036],[.03,.02],[.05,.02],[.06,.034],[.075,.03],[.076,.004]])
	once("wg_ledger",Vector3(.76,.676,-2.86),Vector3.RIGHT,Vector3.BACK,Vector2(.34,.20))
	for i in 3:
		lathe("wg_bundle",Vector3(.36+i*.26,.23,-2.55),[[0.,.09],[.30,.09],[.301,.004]])
	# 벽: 글과 값
	once("wg_words",Vector3(-HALF+.02,1.98,-4.28),Vector3.FORWARD,Vector3.DOWN,Vector2(.62,.82))

# 층층 서랍을 겸한 계단
func stairs() -> void:
	const RUN := .30
	var rise := F2/12.
	for i in 12:
		var z := -2.0-i*RUN
		var y := (i+1)*rise
		slab("wg_step",Vector3(3.42,y-.04,z-RUN*.5),Vector3(.86,.04,RUN+.03))
		slab("wg_dark",Vector3(3.42,i*rise,z-.012),Vector3(.84,rise-.04,.018))
	once("wg_tansu",Vector3(3.0,F2-.03,-2.0),Vector3.FORWARD,Vector3.DOWN,Vector2(3.6,F2-.03))
	slab("wg_wood",Vector3(3.42,.0,-5.63),Vector3(.86,F2-.05,.04))
	bar(Vector3(HALF-.05,.95,-1.95),Vector3(HALF-.05,F2+.9,-5.5),.045,"wg_cane")
	town.lamp(Vector3(3.4,F2+1.2,-4.6),"ffc478",.55,2.8)

# ---- 종이 바르는 자리와 손님의 우산
func making(_node: Node3D) -> void:
	slab("wg_dark",Vector3(-1.14,0,-5.24),Vector3(5.44,.32,2.44))
	slab("wg_wood",Vector3(-1.14,.32,-4.05),Vector3(5.44,.045,.12))
	for i in 6:
		once("wg_tatami",Vector3(-3.86+i*.905,.366,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(.905,2.40))
	# 뒷벽 선반: 종이 두루마리, 대살 다발, 단지
	for y: float in [.98,1.42,1.86]:
		slab("wg_wood",Vector3(-1.75,y,BACK+.20),Vector3(3.9,.03,.38))
	for x: float in [-3.68,-2.40,-1.10,.18]:
		slab("wg_dark",Vector3(x,.36,BACK+.20),Vector3(.045,1.86,.36))
	for i in 40:
		var row := i/20
		var x := -3.56+(i%20)*.187
		if (i*7)%17==3 or absf(x+2.40)<.09 or absf(x+1.10)<.09:
			continue
		var y: float = [1.01,1.45][row]+.085
		bar(Vector3(x,y,BACK+.03),Vector3(x,y,BACK+.40),.135,"wg_paper")
		once("wg_roll",Vector3(x-.085,y+.085,BACK+.405),Vector3.RIGHT,Vector3.DOWN,Vector2(.17,.17))
	for i in 12:
		lathe("wg_jar" if i%3 else "wg_wood",Vector3(-3.5+i*.32,1.89,BACK+.20),[[0.,.07],[.02,.085],[.14,.09],[.18,.065],[.20,.07],[.201,.005]])
	for i in 30:
		var x := -3.54+(i%15)*.245+dice.randf_range(-.03,.03)
		var z := BACK+.12+float(i/15)*.15
		var h := dice.randf_range(.36,.58)
		if (i*7)%11==4:
			continue
		lathe("wg_bundle",Vector3(x,.37,z),[[0.,.075],[h*.3,.068],[h,.080]])
		once("wg_ends",Vector3(x-.078,.372+h,z-.078),Vector3.RIGHT,Vector3.BACK,Vector2(.156,.156))
	# 옆에 펴 둔 종이와 풀 단지
	for i in 5:
		slab("wg_paper",Vector3(FEED.x-.82,.37+i*.006,FEED.z+.30),Vector3(.44-.02*i,.005,.60))
	lathe("wg_wood",FEED+Vector3(.44,.01,.42),[[0.,.12],[.10,.13],[.13,.13],[.13,.115],[.07,.11],[.071,.005]])
	lathe("wg_paper",FEED+Vector3(.44,.08,.42),[[0.,.11],[.005,.08],[.012,.01]])
	town.actor("gluer_paste",FEED,0.,.0)
	# 낮은 장부상과 살창 칸막이
	slab("wg_wood",Vector3(.92,.66,-4.72),Vector3(.86,.04,.42))
	for x: float in [.54,1.30]:
		slab("wg_wood",Vector3(x,.37,-4.72),Vector3(.04,.29,.38))
	once("wg_ledger",Vector3(.70,.704,-4.86),Vector3.RIGHT,Vector3.BACK,Vector2(.44,.26))
	for i in 3:
		once("wg_bars",Vector3(.50+i*.29,.94,-4.36),Vector3.RIGHT,Vector3.DOWN,Vector2(.29,.56))
	once("wg_spools",Vector3(.52,2.02,BACK+.02),Vector3.RIGHT,Vector3.DOWN,Vector2(.98,.98))
	once("wg_list",Vector3(1.75,2.05,BACK+.02),Vector3.RIGHT,Vector3.DOWN)
	for i in 3:
		barrel(Vector3(1.86+i*.34,0,BACK+.36),[i,(i+3)%8,(i+5)%8],.62)
	# 종이를 바르는 우산. 받침대에 꽂혀 한 칸씩 돈다
	var spot := FEED+Vector3(0,.735,.88)
	lathe("wg_wood",FEED+Vector3(0,.01,.88),[[0.,.20],[.05,.20],[.06,.05],[.34,.045],[.36,.06],[.40,.06],[.401,.004]])
	frame_ = piece(spot,0.,func() -> void:
		cone(bin("wg_bones"),Vector3.ZERO,Vector3.DOWN,.62,.21,false,40)
		bones(Vector3.ZERO,Vector3.DOWN,.62,.21,20)
		bar(Vector3(0,.045,0),Vector3(0,-.40,0),.03,"wg_wood"))
	sheets_ = MeshInstance3D.new()
	frame_.add_child(sheets_)
	# 손님과 우산
	town.actor("umgirl_try",GUEST,-PI*.5,.0)
	brolly_ = piece(GUEST,0.,func() -> void:
		bar(Vector3(0,-.78,0),Vector3(0,-.03,0),.022,"wg_cane")
		bar(Vector3(0,-.80,0),Vector3(0,-.62,0),.029,"wg_dark")
		bar(Vector3(0,-.03,0),Vector3(0,.045,0),.045,"wg_jar"))
	canopy = MeshInstance3D.new()
	brolly_.add_child(canopy)

# 바른 데까지의 종이. 다 바르면 새 살로 돌아간다
const CYCLE := 8.
func pasted(clock: float) -> void:
	var round_ := floori(clock/CYCLE)
	var t := fposmod(clock/CYCLE,1.)
	var count := 6+round_%13
	var grow := smoothstep(.20,.30,t)
	frame_.rotation.y = -TAU/20.*(round_+smoothstep(.0,.10,t))
	var key := round_*20+int(grow*8.)
	if key==laid:
		return
	laid = key
	var mesh: ArrayMesh = null
	# 사람 쪽(-z)이 이번 칸이다. cone 의 각 a 는 x축(-UP×FORWARD)에서 센다
	var here := .25+(round_+1)/20.
	for k: Array in [["wg_open5",here-(count+.5)/20.,here-.5/20.,1.,count],["wg_open5i",here-(count+.5)/20.,here-.5/20.,1.,count],["wg_wet",here-.5/20.,here+.5/20.,maxf(.05,grow),2]]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		cone(tool,Vector3.UP*.004,Vector3.DOWN,.622,.21,String(k[0]).ends_with("i"),k[4],0.,Vector2(k[1],k[2]),k[3])
		tool.set_material(town.skin(k[0]))
		mesh = tool.commit(mesh)
	sheets_.mesh = mesh
	sheets_.layers = ROOM

# 손님이 쥔 우산. own/umbrella.py 의 try_ 와 같은 때맞춤이다
func trying(clock: float) -> void:
	var t := fposmod(clock*9./108.,1.)
	var e := step_(t,[[0.,0.],[.10,0.],[.24,1.],[.80,1.],[.92,0.],[1.,0.]])
	var up := step_(t,[[0.,0.],[.26,0.],[.36,1.],[.68,1.],[.78,0.],[1.,0.]])
	var hand := Vector3(.10+.02*up,.98+.16*up+.05,.30-.04*up+.03)
	var way := Vector3(.02,lerpf(.50,1.,up),lerpf(.86,-.10,up)).normalized()
	var turned := Basis(Vector3.UP,-PI*.5)
	brolly_.position = GUEST+turned*(hand+way*.68)
	brolly_.basis = turned*Basis(Quaternion(Vector3.UP,way))*Basis(Vector3.UP,.5*sin(clock*.9)*up)
	var a := lerpf(.10,1.244,e+.03*sin(e*PI))
	var key := int(e*400.)
	if key==tick_:
		return
	tick_ = key
	var r := .655*sin(a)
	var h := .655*cos(a)
	var mesh: ArrayMesh = null
	for tail: String in ["","i"]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		cone(tool,Vector3.ZERO,Vector3.DOWN,r,h,tail=="i",40,.55*(1.-e))
		tool.set_material(town.skin("wg_open2"+tail))
		mesh = tool.commit(mesh)
	# 받침살
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hub := Vector3.DOWN*(h*.5+lerpf(.32,.13,e))
	for i in 20:
		var q := Vector3(cos(TAU*i/20.),0,sin(TAU*i/20.))
		var side_ := Vector3(-q.z,0,q.x)*.004
		var p := q*r*.5+Vector3.DOWN*h*.44
		for v: Vector3 in [hub-side_,hub+side_,p+side_,hub-side_,p+side_,p-side_]:
			tool.set_normal(Vector3.DOWN)
			tool.set_uv(Vector2(.3,.1))
			tool.add_vertex(v)
	tool.set_material(town.skin("wg_cane"))
	canopy.mesh = tool.commit(mesh)
	canopy.layers = ROOM

# ---- 위층. 살 사이를 색실로 엮는 방
func upper_(_node: Node3D) -> void:
	deck("wg_wood",MID+.05,3.0,BACK,-.08,F2)
	deck("wg_wood",3.0,HALF,BACK,-5.62,F2)
	deck("wg_wood",3.0,HALF,-1.95,-.08,F2)
	var w := MID+.06
	wall("wg_mud",Vector2(w,-.08),Vector2(w,BACK),F2,EAVE,[[2.88,3.88,F2,F2+2.02]])
	wall("wg_mud",Vector2(HALF,BACK),Vector2(HALF,-.08),F2,EAVE)
	wall("wg_mud",Vector2(w,BACK),Vector2(HALF,BACK),F2,EAVE)
	wall("wg_mud",Vector2(HALF,-.08),Vector2(w,-.08),F2,EAVE,[[.70,3.20,3.85,5.10]])
	for k: float in [w,HALF]:
		var s := 1. if k==w else -1.
		sheet_("wg_mud",Vector3(k,EAVE,-.08 if s>0. else BACK),Vector3(k,EAVE,BACK if s>0. else -.08),Vector3(k,RIDGE.y-.06,RIDGE.x),Vector3(k,EAVE+.01,(-.09 if s>0. else BACK+.01)))
	for k: float in [1.,-1.]:
		var z0 := -.05 if k>0. else BACK
		if k>0.:
			sheet_("wg_ceil",Vector3(HALF,EAVE+.10,z0),Vector3(w,EAVE+.10,z0),Vector3(w,RIDGE.y-.07,RIDGE.x),Vector3(HALF,RIDGE.y-.07,RIDGE.x))
		else:
			sheet_("wg_ceil",Vector3(w,EAVE+.10,z0),Vector3(HALF,EAVE+.10,z0),Vector3(HALF,RIDGE.y-.07,RIDGE.x),Vector3(w,RIDGE.y-.07,RIDGE.x))
		for i in 9:
			var x := w+.1+i*.49
			bar(Vector3(x,EAVE+.05,z0),Vector3(x,RIDGE.y-.12,RIDGE.x),.07,"wg_dark")
	bar(Vector3(w,RIDGE.y-.17,RIDGE.x),Vector3(HALF,RIDGE.y-.17,RIDGE.x),.17,"wg_dark")
	for z: float in [-1.30,-3.30,-5.20]:
		slab("wg_dark",Vector3((w+HALF)*.5,F2+2.20,z),Vector3(HALF-w,.17,.15))
	slab("wg_dark",Vector3((w+HALF)*.5,F2+2.37,-3.30),Vector3(.15,RIDGE.y-F2-2.6,.15))
	for x: float in [w+.06,HALF-.06]:
		for z: float in [-.15,-3.30 if x>1. else -2.72,BACK+.07]:
			slab("wg_dark",Vector3(x,F2,z),Vector3(.12,EAVE-F2,.12))
	slab("wg_dark",Vector3(w+.02,F2+2.02,-3.46),Vector3(.10,.10,1.2))
	slab("wg_wood",Vector3((w+HALF)*.5,3.77,-.12),Vector3(2.7,.07,.14))
	# 층계참의 난간
	for z: float in [-1.98,-3.2,-4.4,-5.58]:
		bar(Vector3(2.98,F2,z),Vector3(2.98,F2+.86,z),.055,"wg_dark")
	for y: float in [.42,.86]:
		bar(Vector3(2.98,F2+y,-1.98),Vector3(2.98,F2+y,-5.58),.045,"wg_dark")
	bar(Vector3(2.98,F2+.86,-1.98),Vector3(HALF,F2+.86,-1.98),.045,"wg_dark")
	# 다다미 석 장과 색실 엮는 사람
	for i in 3:
		once("wg_tatami",Vector3(.86+i*.70,F2+.012,-3.1),Vector3.RIGHT,Vector3.BACK,Vector2(.70,2.72))
	town.actor("stitcher_sew",LADY,0.,.0)
	var at := LADY+Vector3(.02,.74,.86)
	cone(bin("wg_open4"),at,Vector3(0,-.02,-1).normalized(),.62,.21)
	cone(bin("wg_open4i"),at,Vector3(0,-.02,-1).normalized(),.62,.21,true)
	bones(at,Vector3(0,-.02,-1).normalized(),.62,.21,20)
	slab("wg_wood",at+Vector3(0,-.74,.06),Vector3(.44,.05,.30))
	slab("wg_wood",at+Vector3(0,-.70,.10),Vector3(.05,.66,.05))
	for i in 7:
		lathe(["wg_brass","wg_paper","wg_jar"][i%3],LADY+Vector3(.52+(i%3)*.10,.01,.10+(i/3)*.12),[[0.,.030],[.01,.034],[.012,.02],[.05,.02],[.052,.034],[.062,.030],[.063,.003]])
	brolly(Vector3(2.52,F2+.52,-.72),Vector3(-.55,-1.,-.5),6,.74,.4,.56)
	brolly(Vector3(.98,F2+.52,-.66),Vector3(.45,-1.,-.6),3,.74,1.4,.56)
	# 들보에 박쥐처럼 매단 접은 우산들
	for i in 19:
		var z: float = [-1.30,-3.30,-5.20][i%3]
		var x := .75+(i/3)*.40+(i%3)*.1
		if z==-5.20 and x>2.6:
			continue
		hung_.append(piece(Vector3(x,F2+2.20,z),0.,func() -> void:
			bar(Vector3.ZERO,Vector3(0,-.06,0),.006,"wg_paper")
			shut(Vector3(0,-.10,0),Vector3(0,-1,.02),(i*5+2)%8,.60)))
	# 뒤쪽 일판: 살 다발, 도르래, 실
	slab("wg_wood",Vector3(1.70,F2+.72,-4.45),Vector3(1.9,.06,.72))
	for x: float in [.84,2.56]:
		for z: float in [-4.16,-4.74]:
			slab("wg_dark",Vector3(x,F2,z),Vector3(.07,.72,.07))
	slab("wg_dark",Vector3(1.70,F2+.22,-4.45),Vector3(1.8,.03,.62))
	for i in 18:
		var x := .92+(i%9)*.195+dice.randf_range(-.02,.02)
		var z := -4.30-float(i/9)*.24
		var h := dice.randf_range(.26,.40)
		lathe("wg_bundle",Vector3(x,F2+.25,z),[[0.,.072],[h*.3,.066],[h,.076]])
		once("wg_ends",Vector3(x-.075,F2+.252+h,z-.075),Vector3.RIGHT,Vector3.BACK,Vector2(.15,.15))
	for i in 14:
		lathe("wg_wood",Vector3(.95+(i%7)*.095,F2+.78,-4.62+(i/7)*.10),[[0.,.030],[.02,.036],[.03,.02],[.05,.02],[.06,.034],[.075,.03],[.076,.004]])
	cone(bin("wg_bones"),Vector3(2.12,F2+1.12,-4.46),Vector3(.12,-1.,.08).normalized(),.40,.30,false,40)
	bar(Vector3(2.12,F2+1.16,-4.46),Vector3(2.20,F2+.78,-4.41),.03,"wg_wood")
	once("wg_spools",Vector3(1.75,F2+1.95,BACK+.02),Vector3.RIGHT,Vector3.DOWN,Vector2(1.0,1.0))
	once("wg_spools",Vector3(.72,F2+1.95,BACK+.02),Vector3.RIGHT,Vector3.DOWN,Vector2(1.0,1.0))
	slab("wg_wood",Vector3(1.75,F2+.92,BACK+.05),Vector3(2.2,.03,.10))
	for k: Array in [[Vector3(1.70,F2+1.62,-4.35),.85,true],[Vector3(1.55,F2+1.72,-2.1),.55,false]]:
		slab("wg_iron",Vector3(k[0].x,k[0].y+.28,k[0].z),Vector3(.012,F2+2.3-k[0].y-.28+.6,.012))
		town.loose("wg_lamp",k[0])
		town.lamp(k[0]-Vector3.UP*.03,"ffc478",k[1],3.2,k[2])
	dusk = beam(Vector3(-9.5,F2+4.0,-7.2),Vector3(1.0,F2+.35,-2.95),10.,9.,UP,UP)
	beam(Vector3(1.5,F2+2.0,3.4),Vector3(1.75,F2+.7,-1.8),20.,3.2,UP,UP)

# ---- 문. 가운데 두 짝이 양옆으로 밀린다
func entrance() -> void:
	var s := Vector2(PANEL+.03,2.20)
	for k in 4:
		var node := Node3D.new()
		node.position = Vector3(PORCH[0]+k*PANEL,.03,-.055 if k in [1,2] else -.005)
		add_child(node)
		town.stage = node
		town.bins = {}
		once("wg_door",Vector3(0,s.y,.018),Vector3.RIGHT,Vector3.DOWN,s)
		once("wg_door",Vector3(s.x,s.y,-.018),Vector3.LEFT,Vector3.DOWN,s)
		for x: float in [0.,s.x]:
			slab("wg_dark",Vector3(x,0,0),Vector3(.012,s.y,.036))
		town.pack()
		for child in node.get_children():
			child.layers = 4|ROOM
			child.set_instance_shader_parameter("fold",Vector4(0,0,1.2,-2.))
		pane(Vector3(.07,s.y-.09,0),Vector3.RIGHT,Vector2(s.x-.14,1.40),node)
		leaves_.append(node)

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
	return near and p.z<.75 and p.z>BACK and absf(p.x)<3.98 and p.y<8.

func allows(p: Vector3) -> bool:
	if p.z<.12 and p.z>-.5 and gap<.8 and p.y<2.5:
		return false
	return not under(p).is_empty()

func stand(p: Vector3) -> float:
	var h := under(p)
	return h[0] if h else clampf(p.y-1.6,0.,F2)

# ---- 움직임
func step_(t: float,list: Array) -> float:
	for i in list.size()-1:
		if t<=list[i+1][0]:
			return lerpf(list[i][1],list[i+1][1],smoothstep(0.,1.,clampf((t-list[i][0])/(list[i+1][0]-list[i][0]),0.,1.)))
	return list[-1][1]

func tick(delta: float,at: Vector3) -> void:
	var p := to_local(at)
	near = town.in_sight(p)
	visible = near
	if not near:
		return
	if hold>=0.:
		wanted = hold>.5
	else:
		wanted = p.z>-1.55 and p.z<(1.5 if not wanted else 1.9) and absf(p.x-.6)<(1.2 if p.z>0. else 1.6) and p.y<2.5
	gap = move_toward(gap,1. if wanted else 0.,delta/1.0)
	settle()
	var half := PANEL*ease_door(gap)
	cloths[0].move(delta,p,Vector2(.6-half,.6+half))
	var clock: float = town.clock
	var now: float = floorf(clock*15.)/15.
	for i in hung_.size():
		hung_[i].rotation = Vector3(.012*sin(now*.9+i*1.7),.05*sin(now*.37+i*2.9),.018*sin(now*.7+i*2.3))
	pasted(now)
	trying(now)
	for mat in papers:
		mat.set_shader_parameter("now",now)
	ray.light_energy = 8.5*(1.+.05*sin(now*.5))
	dusk.light_energy = 9.*(1.+.04*sin(now*.45))

func settle() -> void:
	for i in 2:
		leaves_[1+i].position.x = PORCH[0]+(1+i)*PANEL+(-1. if i==0 else 1.)*(PANEL-.05)*ease_door(gap)
