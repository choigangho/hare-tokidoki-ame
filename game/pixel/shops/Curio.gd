extends "res://pixel/Shop.gd"
## 골동품집 忘潮堂. 푸르게 녹슨 동판을 무늬대로 붙인 폭 7m 의 이층 간판건축이다.
## 아래층은 물건이 천장까지 쌓인 미로다. 문에서 왼쪽 길과 오른쪽 길로 갈리고, 주인이 앉은 안쪽 마루 앞에서 다시 만난다.
## 마루의 낮은 상 위로 차 나르는 인형이 찻잔을 받쳐 들고 오간다. 왼쪽 막다른 자리에는 금박 병풍이 서 있다.
## 위층 다락은 등을 모아 둔 곳이다. 빛깔이 다른 등이 들보마다 매달렸고, 환등기가 광목에 옛 유리판 그림을 비춘다.
## 이 노드의 +z 가 거리, +x 가 서쪽이다.
const LOT := [25.4,32.4,1]
const WALK := [Vector2(28.9,2.6),Vector2(28.9,5.2),Vector2(31.4,5.25),Vector2(31.4,8.4),Vector2(31.35,9.7),Vector2(31.4,8.45),Vector2(29.8,8.45),Vector2(29.75,6.9),Vector2(26.5,6.9),Vector2(26.5,5.2),Vector2(26.5,6.85),Vector2(29.75,6.85),Vector2(29.75,8.45),Vector2(26.15,8.4),Vector2(26.15,11.55),Vector2(29.25,11.55),Vector2(29.25,8.8),Vector2(30.2,8.85),Vector2(29.25,8.8),Vector2(29.25,5.5),Vector2(26.6,5.5),Vector2(29.25,5.5),Vector2(29.25,11.6),Vector2(26.15,11.6),Vector2(26.15,8.4),Vector2(31.4,8.4),Vector2(31.4,5.25),Vector2(28.9,5.2),Vector2(28.9,2.5),Vector2(31.4,.4)]
const FILM := {"clock":2.,"take":[[0.,Vector3(33.4,1.60,-.90),Vector3(29.6,3.60,4.2)],[5.,Vector3(30.4,1.60,.70),Vector3(28.9,3.00,4.2)],[8.,Vector3(28.95,1.60,2.30),Vector3(28.9,1.60,6.0)],[11.,Vector3(28.9,1.60,4.90),Vector3(27.6,1.60,6.0)],[14.,Vector3(27.4,1.60,5.22),Vector3(26.0,1.45,6.2)],[17.,Vector3(26.5,1.60,5.70),Vector3(26.6,1.40,8.0)],[20.,Vector3(26.7,1.60,6.86),Vector3(29.0,1.35,7.0)],[24.,Vector3(29.0,1.60,6.86),Vector3(30.2,1.30,8.2)],[27.,Vector3(29.74,1.60,7.60),Vector3(29.4,1.15,10.4)],[31.,Vector3(29.6,1.60,8.42),Vector3(29.0,.95,10.2)],[35.,Vector3(30.6,1.60,8.42),Vector3(31.4,1.20,10.8)],[36.6,Vector3(31.32,1.60,8.44),Vector3(31.4,1.18,11.0)],[38.5,Vector3(31.36,1.60,9.10),Vector3(31.4,1.15,11.4)],[40.,Vector3(31.32,1.60,8.44),Vector3(30.0,1.25,10.0)],[41.5,Vector3(30.6,1.60,8.42),Vector3(28.0,1.35,9.2)],[45.,Vector3(27.4,1.60,8.42),Vector3(26.2,1.60,10.0)],[47.4,Vector3(26.15,1.60,8.62),Vector3(26.15,2.90,11.6)],[51.8,Vector3(26.15,4.65,11.24),Vector3(27.2,4.80,12.2)],[53.,Vector3(26.4,4.65,11.50),Vector3(28.4,4.70,11.0)],[56.,Vector3(28.6,4.65,11.56),Vector3(29.4,4.50,8.0)],[57.2,Vector3(29.24,4.65,11.45),Vector3(29.4,4.50,7.0)],[59.,Vector3(29.25,4.65,10.60),Vector3(29.4,4.50,6.0)],[62.,Vector3(29.25,4.65,8.80),Vector3(31.0,4.35,5.4)],[67.,Vector3(29.4,4.65,8.78),Vector3(31.1,4.30,5.2)],[70.,Vector3(29.22,4.65,7.20),Vector3(27.4,4.60,6.0)],[74.,Vector3(29.1,4.65,5.60),Vector3(26.6,4.50,7.0)],[79.,Vector3(27.6,4.65,5.50),Vector3(27.6,4.60,9.2)],[83.,Vector3(27.0,4.65,5.50),Vector3(29.6,4.70,9.4)]]}
const ROOM := 8192       # 꼬치구이집과 같은 층. 다섯 걸음 떨어졌다
const UP := 32768
const HALF := 3.38
const BACK := -7.95
const F2 := 3.05
const LID := 2.82
const EAVE := 5.05
const RIDGE := Vector2(-4.,6.05)
const PORCH := [-.86,.86]
const NOOK := Vector3(-.35,.34,-6.05)        # 주인 자리
const WAYS := [
	[-3.4,3.4,.6,.98,0.,0.,0],[-.30,.30,-1.0,.98,0.,0.,0],[-2.75,2.70,-1.32,-.80,0.,0.,0],[-2.75,-2.25,-4.50,-.8,0.,0.,0],[2.15,2.70,-2.90,-.8,0.,0.,0],[-1.12,2.70,-2.90,-2.42,0.,0.,0],
	[-1.12,-.56,-4.5,-2.42,0.,0.,0],[-2.75,2.98,-4.50,-3.98,0.,0.,0],[-2.75,-2.15,-5.75,-4.0,0.,0.,0],[2.52,2.98,-7.05,-4.42,F2,0.,12],
	[-.62,3.0,-7.65,-7.02,F2,F2,0],[-.62,-.08,-7.65,-1.05,F2,F2,0],[-.62,2.6,-1.50,-1.05,F2,F2,0],[-1.6,-.1,-4.9,-4.35,F2,F2,0]]
var floors: Array[Node3D] = []
var leaves_: Array[Node3D] = []
var hung_: Array[Node3D] = []
var doll_: Node3D
var slide_: MeshInstance3D
var throw_: SpotLight3D
var ray: SpotLight3D
var dusk: SpotLight3D
var dice := RandomNumberGenerator.new()

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "curio"
	own = true
	deep = -BACK
	position = at
	rotation.y = PI
	name = "curio"
	dice.seed = 29
	town.street.add_child(self)
	var kept: Dictionary = town.bins
	town.eye.cull_mask |= ROOM|UP
	town.under.cull_mask |= ROOM|UP
	storey(1,0.,front_)
	storey(ROOM,1.45,maze_)
	storey(ROOM,1.45,nook_)
	storey(UP,1.55,attic_)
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

func bar(a: Vector3,b: Vector3,w := .03,title := "wd_iron") -> void:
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

func lathe(title: String,at: Vector3,prof: Array,spin := 0.) -> void:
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
				var t: float = TAU*k[1]/N+spin
				var o := Vector3(cos(t),0,-sin(t))
				var slant: float = prof[j][1]-prof[j+1][1]
				v.append([at+o*prof[k[0]][1]+Vector3.UP*prof[k[0]][0],(o*maxf(prof[j+1][0]-prof[j][0],.0001)+Vector3.UP*slant).normalized(),Vector2(k[1]/float(N),1.-(prof[k[0]][0]-prof[0][0])/h)])
			for q: int in [0,2,1,0,3,2]:
				tool.set_normal(v[q][1])
				tool.set_tangent(Plane(Vector3(-sin(TAU*i/N+spin),0,-cos(TAU*i/N+spin)),1.))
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

# ---- 물건
# 둥근 통. a 에서 b 로. cap 은 b 쪽 끝을 막는 그림
func tube(a: Vector3,b: Vector3,r0: float,r1: float,title: String,cap := "",n := 12) -> void:
	town.skin(title)
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = town.bins[title]
	var y := (b-a).normalized()
	var x := y.cross(Vector3.UP if absf(y.y)<.9 else Vector3.BACK).normalized()
	var z := x.cross(y)
	for i in n:
		var v := []
		for k: Array in [[a,r0,i,1.],[a,r0,i+1,1.],[b,r1,i+1,0.],[b,r1,i,0.]]:
			var t: float = TAU*k[2]/n
			var o := x*cos(t)+z*sin(t)
			v.append([k[0]+o*k[1],o,Vector2(k[2]/float(n),k[3])])
		var c: Vector3 = (v[2][0]-v[0][0]).cross(v[1][0]-v[0][0])
		for q: int in ([0,1,2,0,2,3] if c.dot(v[0][1])>0. else [0,2,1,0,3,2]):
			tool.set_normal(v[q][1])
			tool.set_tangent(Plane(x,1.))
			tool.set_uv(v[q][2])
			tool.add_vertex(v[q][0])
	if cap:
		var side_ := Vector3.UP.cross(y).normalized() if absf(y.y)<.9 else Vector3.RIGHT
		var down := side_.cross(y).normalized()*(-1. if side_.cross(y).y>0. else 1.)
		once(cap,b+y*.001-side_*r1-down*r1,side_,down,Vector2.ONE*r1*2.)

# 앞면 그림을 크기에 맞춰 줄여 입힌 상자. crate 는 줄이지 않고 잘라 쓴다
func boxed(title: String,flank: String,at: Vector3,deep_: float,turned: float,e: Vector2) -> void:
	var b := Basis(Vector3.UP,turned)
	town.crate(flank,flank,at,deep_,turned,true,e)
	once(title,at-b.x*e.x*.5+b.z*(deep_*.5+.0015)+Vector3.UP*e.y,b.x,Vector3.DOWN,e)

# ---- 물건들
# 그림 한 장을 세 겹으로 겹쳐 도톰하게 세운 것
func card(title: String,at: Vector3,turned: float,tall_: float,thick := .03) -> float:
	var e: Vector2 = town.extent(title)
	var s := Vector2(tall_*e.x/e.y,tall_)
	var b := Basis(Vector3.UP,turned)
	for i in 3:
		once(title,at-b.x*s.x*.5+b.z*(thick*.5-i*thick*.5)+Vector3.UP*tall_,b.x,Vector3.DOWN,s)
	return s.x

func chest(at: Vector3,turned: float,n: int,e: Vector3) -> void:
	boxed("wd_tansu%d"%n,"wd_dark",at,e.z,turned,Vector2(e.x,e.y))
	# 양쪽에서 보이는 자리에 서는 것이 많아 뒷면에도 서랍을 낸다
	var b := Basis(Vector3.UP,turned)
	once("wd_tansu%d"%n,at+b.x*e.x*.5-b.z*(e.z*.5+.0015)+Vector3.UP*e.y,-b.x,Vector3.DOWN,Vector2(e.x,e.y))

func hoard(title: String,at: Vector3,turned: float,e: Vector3) -> void:
	var b := Basis(Vector3.UP,turned)
	boxed(title,"wd_dark" if title in ["wd_radio","wd_tv","wd_sewing"] else title,at,e.z,turned,Vector2(e.x,e.y))
	once(title,at+b.x*e.x*.5-b.z*(e.z*.5+.0015)+Vector3.UP*e.y,-b.x,Vector3.DOWN,Vector2(e.x,e.y))

const POTS := [[[0.,.30],[.05,.36],[.45,.50],[.72,.42],[.86,.20],[1.,.24],[1.,.18]],[[0.,.26],[.30,.46],[.62,.46],[.80,.30],[.92,.30],[1.,.34],[1.,.28]],[[0.,.20],[.55,.26],[.75,.22],[.88,.10],[1.,.14],[1.,.10]],[[0.,.34],[.10,.44],[.70,.50],[.92,.44],[1.,.48],[1.,.42],[.3,.36]]]
func pot(at: Vector3,n: int,form: int,h: float) -> void:
	var prof := []
	for q: Array in POTS[form]:
		prof.append([q[0]*h,q[1]*h])
	lathe("wd_pot%d"%n,at,prof,dice.randf()*TAU)

func kettle(at: Vector3,s := 1.) -> void:
	lathe("wd_iron",at,[[0.,.07*s],[.03*s,.11*s],[.09*s,.12*s],[.14*s,.08*s],[.15*s,.045*s],[.165*s,.04*s],[.17*s,.012*s],[.19*s,.015*s],[.191*s,.002]])
	bar(at+Vector3(-.10,.12,0)*s,at+Vector3(-.07,.27,0)*s,.010,"wd_iron")
	bar(at+Vector3(.10,.12,0)*s,at+Vector3(.07,.27,0)*s,.010,"wd_iron")
	bar(at+Vector3(-.07,.27,0)*s,at+Vector3(.07,.27,0)*s,.012,"wd_iron")
	bar(at+Vector3(.09,.08,0)*s,at+Vector3(.17,.14,0)*s,.022,"wd_iron")

func daruma(at: Vector3,turned: float,s: float) -> void:
	lathe("wd_daruma",at,[[0.,.30*s],[.10*s,.44*s],[.40*s,.50*s],[.72*s,.42*s],[.92*s,.24*s],[1.*s,.02]],turned-PI*1.5)

func hibachi(at: Vector3,s := 1.) -> void:
	lathe("wd_pot0",at,[[0.,.17*s],[.04*s,.19*s],[.24*s,.24*s],[.30*s,.24*s],[.31*s,.20*s],[.24*s,.19*s]])
	lathe("wd_paper",at+Vector3.UP*.235*s,[[0.,.19*s],[.012,.10*s],[.02,.01]])

func chair(at: Vector3,turned: float,s := 1.) -> void:
	piece(at,turned,func() -> void:
		slab("wd_velvet",Vector3(0,.43,0)*s,Vector3(.42,.06,.40)*s)
		slab("wd_dark",Vector3(0,.39,0)*s,Vector3(.44,.05,.42)*s)
		for x: float in [-.19,.19]:
			bar(Vector3(x,0,.18)*s,Vector3(x,.40,.17)*s,.04*s,"wd_dark")
			bar(Vector3(x,0,-.20)*s,Vector3(x*.96,.92,-.23)*s,.04*s,"wd_dark")
		for y: float in [.62,.88]:
			bar(Vector3(-.19,y,-.215)*s,Vector3(.19,y,-.215)*s,.05*s,"wd_dark")
		for x: float in [-.10,0.,.10]:
			bar(Vector3(x,.62,-.215)*s,Vector3(x,.88,-.22)*s,.018*s,"wd_dark"))

# 등 하나. at 은 갓의 꼭대기. n 은 갓, 줄은 위로 cord 만큼
func shade(at: Vector3,n: int,s := 1.,cord := .5) -> void:
	var form: Array = [
		[[-.26,.15],[-.20,.20],[-.08,.16],[-.02,.06],[0.,.03]],
		[[-.16,.26],[-.14,.24],[-.05,.09],[0.,.04]],
		[[-.40,.15],[-.40,.15],[-.02,.15],[0.,.02]],
		[[-.40,.07],[-.36,.13],[-.20,.17],[-.05,.13],[0.,.07]],
		[[-.24,.09],[-.22,.10],[-.04,.10],[0.,.05]],
		[[-.22,.20],[-.18,.20],[-.08,.18],[-.02,.08],[0.,.03]],
		[[-.30,.08],[-.24,.15],[-.10,.15],[-.02,.07],[0.,.03]]][n]
	var prof := []
	for q: Array in form:
		prof.append([q[0]*s,q[1]*s])
	lathe("wd_shade%d"%n,at,prof,at.x*3.)
	bar(at,at+Vector3.UP*cord,.008,"wd_iron")
	lathe("wd_brass",at+Vector3(0,-.01,0),[[0.,.035*s],[.03,.025*s],[.04,.004]])
	if n in [1,5]:
		lathe("wd_bulb",at+Vector3(0,-.20,0)*s,[[0.,.005],[.02,.035],[.06,.04],[.10,.02]])
	if n==4:      # 뱃등의 쇠테
		for i in 6:
			var o := Vector3(cos(TAU*i/6.),0,sin(TAU*i/6.))*.115*s
			bar(at+o-Vector3.UP*.26*s,at+o,.010,"wd_iron")
		lathe("wd_iron",at-Vector3.UP*.28*s,[[0.,.10*s],[.03*s,.12*s],[.05*s,.11*s]])

# 선반의 한 자리에 물건 하나. 차지한 너비를 돌려준다. room 은 위 선반까지의 높이
func ware(at: Vector3,turned: float,k: int,room_: float) -> float:
	var h := minf(room_*dice.randf_range(.62,.92),.40)
	match k:
		0,1,2,3:
			pot(at,dice.randi()%6,k,h)
			return h*1.02
		4:
			daruma(at,turned+dice.randf_range(-.3,.3),h*.8)
			return h*.84
		5: return card("wd_neko",at,turned,h*.9,.09)
		6:
			hoard("wd_radio",at,turned,Vector3(h*1.25,h*.9,.17))
			return h*1.3
		7:
			for i in 2+dice.randi()%2:
				if (i+1)*.11<room_:
					hoard("wd_books",at+Vector3.UP*i*.112,turned+dice.randf_range(-.12,.12),Vector3(.24,.11,.17))
			return .27
		8:
			bar(at+Basis(Vector3.UP,turned)*Vector3(0,0,-.06),at+Basis(Vector3.UP,turned)*Vector3(0,h*.5,-.02),.02,"wd_dark")
			return card("wd_dish%d"%(dice.randi()%3),at,turned,h*.86,.016)
		9:
			kettle(at,minf(1.,room_/.30))
			return .30
		10:
			chest(at,turned,4 if dice.randf()<.6 else 3,Vector3(.36,h*.78,.18))
			return .38
		11:
			card("wd_sewing",at,turned,minf(h,.30),.08)
			return .42
		12: return card("wd_frame%d"%(dice.randi()%3),at,turned,h,.02)
		13:
			for i in 5:
				lathe("wd_pot3" if i%2 else "wd_velvet",at+Vector3.UP*i*.030,[[0.,.035],[.02,.065],[.045,.075],[.045,.068],[.02,.05]])
			return .17
		14: return card("wd_doll",at,turned,h*.95,.07)
		15:
			hoard("wd_teabox",at,turned,Vector3(.27,h*.75,.19))
			return .29
		_:
			for i in 2:
				var o := Basis(Vector3.UP,turned).x*(i*.09-.045)
				lathe("wd_brass",at+o,[[0.,.04],[.01,.04],[.02,.01],[h*.55,.012],[h*.58,.03],[h*.60,.025]])
				lathe("wd_paper",at+o+Vector3.UP*h*.59,[[0.,.012],[h*.28,.011],[h*.29,.001]])
			return .20

# 물건으로 메운 선반 벽. a 에서 b 까지(축에 나란히), both 면 양쪽에서 보인다
func stack_(a: Vector2,b: Vector2,deep_: float,both := true,top := LID) -> void:
	var l := a.distance_to(b)
	var r := Vector3(b.x-a.x,0,b.y-a.y)/l
	var out := r.cross(Vector3.UP)      # 선반의 앞
	var turned := atan2(out.x,out.z)
	var o := Vector3(a.x,0,a.y)
	var across := absf(r.x)>.5
	var plank_ := func(y: float,t: float) -> void:
		slab("wd_wood",o+r*l*.5+Vector3.UP*y,Vector3(l,t,deep_) if across else Vector3(deep_,t,l))
	var bays := maxi(1,roundi(l/.95))
	for i in bays+1:
		for k: float in [-1.,1.]:
			bar(o+r*l*i/bays+out*k*(deep_*.5-.02),o+r*l*i/bays+out*k*(deep_*.5-.02)+Vector3.UP*2.16,.045,"wd_dark")
	# 맨 아래는 옷장과 궤
	for i in bays:
		var c := o+r*l*(i+.5)/bays
		if (i+int(absf(a.x*7.)))%3==2:
			hoard("wd_trunk",c,turned,Vector3(l/bays-.10,.30,deep_-.04))
			hoard("wd_wicker",c+Vector3.UP*.30,turned+.03,Vector3(l/bays-.18,.24,deep_-.08))
		else:
			chest(c,turned,(i*2+int(absf(a.y*5.)))%4,Vector3(l/bays-.07,.56,deep_-.03))
	var ys := [.60,.98,1.38,1.76,2.14]
	for j in 5:
		plank_.call(ys[j]-.022,.022)
	for j in 4:
		var room_: float = ys[j+1]-ys[j]-.03
		for side_: float in ([1.,-1.] if both else [1.]):
			var u := .10
			while u<l-.22:
				var k := dice.randi()%17
				if dice.randf()<.10:
					u += .14
				var was := dice.state
				var depth_ := (deep_*.24 if both else deep_*.12)*side_
				# 너비를 먼저 어림해 선반 밖으로 나가지 않게 한다
				var wide_: float = [.36,.36,.34,.36,.30,.28,.46,.27,.33,.30,.38,.42,.40,.17,.28,.29,.20][k]
				if u+wide_>l-.03:
					k = 13
					wide_ = .17
				dice.state = was
				ware(o+r*(u+wide_*.5)+out*depth_+Vector3.UP*ys[j],turned+(0. if side_>0. else PI)+dice.randf_range(-.08,.08),k,room_)
				u += wide_+.03
	# 선반 위에서 천장까지
	var u := .02
	while u<l-.25:
		var w := minf(dice.randf_range(.38,.66),l-u-.02)
		var n := dice.randi()%4
		var h := dice.randf_range(.26,.46)
		var c := o+r*(u+w*.5)+Vector3.UP*2.14
		hoard(["wd_wicker","wd_trunk","wd_teabox","wd_wicker"][n],c,turned+dice.randf_range(-.06,.06),Vector3(w-.03,minf(h,top-2.20),deep_*.86))
		if 2.14+h+.20<top:
			hoard("wd_books",c+Vector3.UP*h,turned+dice.randf_range(-.4,.4),Vector3(.26,.12,.18))
		u += w

# ---- 거리에서 보이는 겉
func front_(_node: Node3D) -> void:
	# 아래층: 가운데 미닫이, 양옆 진열창, 삼잎 무늬 동판을 감은 기둥
	for s: float in [-1.,1.]:
		wall("wd_dark",Vector2(-3.5 if s<0. else .92,0),Vector2(-.92 if s<0. else 3.5,0),0.,2.62,[[.34,2.36,.50,2.34] if s<0. else [.22,2.24,.50,2.34]])
		var c := s*2.15
		slab("wd_wood",Vector3(c,.45,.05),Vector3(2.12,.06,.22))
		slab("wd_dark",Vector3(c,2.32,.02),Vector3(2.12,.07,.12))
		for x: float in [-1.02,-.34,.34,1.02]:
			slab("wd_dark",Vector3(c+x,.50,.01),Vector3(.05,1.84,.07))
		slab("wd_dark",Vector3(c,1.86,.012),Vector3(2.04,.04,.05))
		for x: float in [3.36,1.0]:
			slab("wd_hemp",Vector3(s*x,.0,.06),Vector3(.24,2.62,.16))
			slab("wd_dark",Vector3(s*x,0,.07),Vector3(.30,.20,.20))
	slab("wd_dark",Vector3(0,2.28,.0),Vector3(1.84,.08,.14))
	slab("wd_dark",Vector3(0,-.02,.03),Vector3(1.84,.07,.24))
	wall("wd_dark",Vector2(-.92,0),Vector2(.92,0),2.34,2.62)
	# 물결 무늬 동판 띠와 현판
	wall("wd_wave",Vector2(-3.5,.10),Vector2(3.5,.10),2.62,3.42)
	slab("wd_copper",Vector3(0,2.56,.26),Vector3(7.02,.07,.50))
	slab("wd_copper",Vector3(0,3.40,.16),Vector3(7.02,.08,.20))
	for i in 24:
		slab("wd_dark",Vector3(-3.35+i*.291,2.47,.34),Vector3(.06,.09,.26))
	town.crate("wd_name","wd_dark",Vector3(0,2.68,.18),.09,0.,false)
	# 위층: 줄맞춰 이은 동판, 세로로 긴 창 셋과 덧문집
	wall("wd_copper",Vector2(-3.5,.02),Vector2(3.5,.02),3.42,6.28,[[.95,2.05,3.86,5.20],[2.95,4.05,3.86,5.20],[4.95,6.05,3.86,5.20]])
	for x: float in [-2.,0.,2.]:
		slab("wd_dark",Vector3(x,3.78,.10),Vector3(1.26,.08,.24))
		slab("wd_copper",Vector3(x,5.20,.10),Vector3(1.30,.09,.26))
		for q: float in [-.55,0.,.55]:
			slab("wd_dark",Vector3(x+q,3.86,.01),Vector3(.055,1.34,.07))
		for y: float in [4.28,4.74]:
			slab("wd_dark",Vector3(x,y,.01),Vector3(1.10,.035,.05))
		for i in 6:
			bar(Vector3(x-.52+i*.208,3.86,.17),Vector3(x-.52+i*.208,4.12,.17),.018,"wd_iron")
		bar(Vector3(x-.58,4.12,.17),Vector3(x+.58,4.12,.17),.026,"wd_iron")
	for x: float in [-1.,1.]:
		slab("wd_hemp",Vector3(x,3.62,.07),Vector3(.74,1.80,.14))
		slab("wd_copper",Vector3(x,5.42,.08),Vector3(.82,.07,.20))
	for x: float in [-3.2,3.2]:
		slab("wd_hemp",Vector3(x,3.48,.07),Vector3(.44,2.62,.12))
	# 처마 돌림띠
	for i in 3:
		slab("wd_copper",Vector3(0,5.92+i*.12,.10+i*.05),Vector3(7.02,.12,.22+i*.10))
	for i in 30:
		slab("wd_dark",Vector3(-3.38+i*.233,5.82,.12),Vector3(.09,.10,.18))
	sheet_("wd_roof",Vector3(-3.5,6.2,-.05),Vector3(3.5,6.2,-.05),Vector3(3.5,6.5,-4.),Vector3(-3.5,6.5,-4.))
	# 길에 내놓은 물건
	chest(Vector3(-2.55,0,.42),.04,0,Vector3(.82,.62,.40))
	chest(Vector3(-2.60,.62,.42),-.03,4,Vector3(.62,.30,.32))
	daruma(Vector3(-2.42,.92,.44),.2,.24)
	hibachi(Vector3(-1.72,0,.46))
	kettle(Vector3(-1.72,.26,.46),.9)
	chair(Vector3(1.62,0,.44),.35)
	hoard("wd_books",Vector3(1.62,.49,.44),.5,Vector3(.28,.14,.20))
	hoard("wd_trunk",Vector3(2.55,0,.44),-.06,Vector3(.86,.44,.44))
	hoard("wd_radio",Vector3(2.36,.44,.42),.12,Vector3(.40,.29,.20))
	pot(Vector3(2.82,.44,.42),3,0,.36)
	pot(Vector3(3.22,0,.52),2,1,.56)
	once("wd_enamel1",Vector3(3.22,1.98,.15),Vector3.RIGHT,Vector3.DOWN,Vector2(.28,.60))
	once("wd_enamel2",Vector3(-3.50,1.98,.15),Vector3.RIGHT,Vector3.DOWN,Vector2(.28,.60))
	once("wd_flag",Vector3(1.16,2.24,.20),Vector3.RIGHT,Vector3.DOWN,Vector2(.42,.94))
	shade(Vector3(-.98,2.50,.52),4,1.,.0)
	shade(Vector3(.98,2.50,.52),4,1.,.0)
	town.lamp(Vector3(-.98,2.25,.62),"ffc070",1.0,2.8)
	town.lamp(Vector3(.98,2.25,.62),"ffc070",1.0,2.8)

# ---- 아래층의 미로
func maze_(_node: Node3D) -> void:
	const Z := -.09
	var x := HALF
	deck("wd_floor",-x,x,BACK,.02,.015)
	deck("wd_ceil",-x,2.28,BACK,Z,LID)
	deck("wd_ceil",2.28,x,-4.75,Z,LID)
	wall("wd_wall",Vector2(-x,Z),Vector2(-x,BACK),0.,LID)
	wall("wd_wall",Vector2(x,BACK),Vector2(x,Z),0.,F2)
	wall("wd_wall",Vector2(x+.006,BACK),Vector2(x+.006,Z),F2,F2+2.2)      # 2층 벽 바로 뒤로 물려 겹쳐 번쩍이지 않게
	wall("wd_wall",Vector2(-x,BACK),Vector2(x,BACK),0.,LID)
	wall("wd_wall",Vector2(x,Z),Vector2(-x,Z),0.,LID,[[.24,2.26,.50,2.34],[2.46,4.30,0.,2.34],[4.50,6.52,.50,2.34]])
	for z: float in [-1.45,-3.05,-4.72,-6.2]:
		slab("wd_dark",Vector3((-x+2.28)*.5 if z<-4.8 else 0.,LID-.17,z),Vector3(x+2.28 if z<-4.8 else x*2.,.17,.16))
	for k: Array in [[-3.31,-.15],[3.31,-.15],[-3.31,-3.05],[-3.31,BACK+.07],[2.26,-4.72],[2.26,BACK+.07]]:
		slab("wd_dark",Vector3(k[0],0,k[1]),Vector3(.13,LID,.13))
	# 진열창 안
	for s: float in [-1.,1.]:
		slab("wd_wood",Vector3(s*2.10,.44,-.32),Vector3(2.30,.05,.46))
		slab("wd_dark",Vector3(s*2.10,0,-.54),Vector3(2.30,.46,.04))
	card("wd_neko",Vector3(-2.95,.49,-.30),0.,.42,.12)
	pot(Vector3(-2.45,.49,-.30),0,0,.40)
	card("wd_dish1",Vector3(-2.02,.49,-.34),.1,.34,.02)
	hoard("wd_radio",Vector3(-1.52,.49,-.32),.1,Vector3(.42,.30,.20))
	card("wd_doll",Vector3(-1.12,.49,-.26),0.,.36,.09)
	pot(Vector3(1.22,.49,-.30),1,2,.52)
	hoard("wd_tv",Vector3(1.72,.49,-.34),-.06,Vector3(.50,.42,.34))
	daruma(Vector3(2.22,.49,-.28),0.,.34)
	pot(Vector3(2.62,.49,-.34),3,1,.40)
	card("wd_dish0",Vector3(3.02,.49,-.30),-.1,.38,.02)
	# 선반 벽 넷이 길을 가른다. 바깥벽에도 얕은 선반을 둘렀다
	stack_(Vector2(1.92,-1.80),Vector2(-1.98,-1.80),.62)
	stack_(Vector2(-1.68,-2.16),Vector2(-1.68,-3.76),.54)
	stack_(Vector2(3.30,-3.42),Vector2(-.18,-3.42),.62)
	stack_(Vector2(-3.18,-.72),Vector2(-3.18,-4.40),.34,false)
	stack_(Vector2(3.18,-3.05),Vector2(3.18,-.72),.34,false)
	# 막다른 자리의 금박 병풍과 그 앞의 물건
	for i in 6:
		var a := Vector3(-3.20+i*.255,0,-6.62+(.0 if i%2 else -.22))
		var b := Vector3(-3.20+(i+1)*.255,0,-6.62+(-.22 if i%2 else .0))
		var r := (b-a).normalized()
		once("wd_gold%d"%i,a+Vector3.UP*1.62,r,Vector3.DOWN,Vector2(a.distance_to(b),1.62))
	slab("wd_velvet",Vector3(-2.45,.0,-6.18),Vector3(1.46,.10,.46))
	pot(Vector3(-2.95,.10,-6.15),4,0,.46)
	hibachi(Vector3(-2.38,.10,-6.15),.8)
	card("wd_mask0",Vector3(-1.98,.10,-6.16),.1,.24,.05)
	town.crate("wd_dark","wd_dark",Vector3(-2.45,0,BACK+.35),.5,0.,true,Vector2(1.6,2.2))
	town.lamp(Vector3(-2.45,1.75,-5.55),"ffc070",1.1,2.6,true)
	shade(Vector3(-2.45,2.22,-5.55),2,.9,LID-2.22)
	# 벽에 건 가면과 액자
	for k: Array in [["wd_mask1",Vector3(-3.35,2.02,-4.86),.34],["wd_mask2",Vector3(-3.35,2.10,-5.34),.36],["wd_mask0",Vector3(-3.35,1.52,-5.10),.32]]:
		var e: Vector2 = town.extent(k[0])
		once(k[0],k[1]+Vector3(.02,0,0),Vector3.FORWARD,Vector3.DOWN,Vector2(k[2]*e.x/e.y,k[2]))
	# 길 위에 매단 등
	for k: Array in [[Vector3(0,2.42,-1.06),0,.95,3.0,true],[Vector3(-2.48,2.42,-2.4),5,.85,2.8,true],[Vector3(2.42,2.42,-1.95),1,.85,2.6,false],[Vector3(1.0,2.40,-2.66),3,.85,2.6,true],[Vector3(-.84,2.44,-3.5),6,.7,2.4,false],[Vector3(1.6,2.42,-4.24),0,.8,2.8,true]]:
		shade(k[0],k[1],.85,LID-k[0].y)
		town.lamp(k[0]-Vector3.UP*.34,"ffbe74",k[2],k[3],k[4])
	# 쪼그려 앉아 상자를 뒤지는 손님
	town.actor("rummager_dig",Vector3(-2.52,0,-.98),PI,.0)
	hoard("wd_trunk",Vector3(-2.52,0,-1.42),.05,Vector3(.52,.26,.30))
	ray = beam(Vector3(8.2,4.4,2.9),Vector3(1.0,.75,-1.55),9.,8.,ROOM,ROOM)

# ---- 주인의 마루와 계단
func nook_(_node: Node3D) -> void:
	slab("wd_dark",Vector3(.22,0,-6.42),Vector3(3.72,.30,2.96))
	slab("wd_wood",Vector3(.22,.30,-4.98),Vector3(3.72,.045,.12))
	for i in 4:
		once("wd_tatami",Vector3(-1.62+i*.92,.345,BACK+.05),Vector3.RIGHT,Vector3.BACK,Vector2(.92,2.90))
	# 낮고 긴 상. 인형이 이 위를 오간다
	slab("wd_wood",Vector3(.10,.66,-5.40),Vector3(2.3,.045,.44))
	for x: float in [-.95,1.15]:
		slab("wd_dark",Vector3(x,.345,-5.40),Vector3(.06,.32,.38))
	town.actor("curioman_polish",NOOK,.0,.0)
	hibachi(NOOK+Vector3(.72,.005,.05),.95)
	kettle(NOOK+Vector3(.72,.25,.05),.95)
	steam(NOOK+Vector3(.86,.66,.05),Vector2(.26,.5),.30,4.,"f0dcc0")
	hoard("wd_books",NOOK+Vector3(-.62,.005,.10),.2,Vector3(.30,.16,.22))
	pot(Vector3(.98,.705,-5.42),1,2,.26)
	# 뒷벽: 족자, 옷장, 쌓은 상자
	once("wd_scroll",Vector3(-.62,2.40,BACK+.03),Vector3.RIGHT,Vector3.DOWN,Vector2(.62,1.50))
	pot(Vector3(-.32,.345,BACK+.30),4,1,.36)
	chest(Vector3(-1.18,.345,BACK+.30),.0,1,Vector3(.80,1.10,.44))
	chest(Vector3(-1.18,1.445,BACK+.28),.0,3,Vector3(.72,.62,.38))
	chest(Vector3(.62,.345,BACK+.30),.0,2,Vector3(1.04,.90,.44))
	hoard("wd_tv",Vector3(.40,1.245,BACK+.30),.05,Vector3(.52,.44,.36))
	daruma(Vector3(.90,1.245,BACK+.30),-.1,.38)
	chest(Vector3(1.62,.345,BACK+.30),.0,0,Vector3(.80,.86,.44))
	hoard("wd_wicker",Vector3(1.60,1.205,BACK+.30),.03,Vector3(.70,.36,.40))
	hoard("wd_trunk",Vector3(1.62,1.565,BACK+.30),-.04,Vector3(.62,.34,.36))
	for i in 3:
		var k := ["wd_frame0","wd_frame2","wd_frame1"][i] as String
		var e: Vector2 = town.extent(k)
		once(k,Vector3(.18+i*.60,2.62,BACK+.03),Vector3.RIGHT,Vector3.DOWN,Vector2(.40*e.x/e.y,.40))
	for k: Array in [[Vector3(-.10,2.10,-5.65),2,1.25,3.2,true],[Vector3(1.40,2.35,-6.6),0,.7,2.6,false]]:
		shade(k[0],k[1],.95,LID-k[0].y)
		town.lamp(k[0]-Vector3.UP*.42,"ffba6c",k[2],k[3],k[4])
	# 계단. 옆구리는 서랍과 상자로 메웠다
	var rise := F2/12.
	for i in 12:
		var z := -4.42-i*.219
		var y := (i+1)*rise
		slab("wd_wood",Vector3(2.80,y-.035,z-.11),Vector3(1.0,.035,.25))
		slab("wd_dark",Vector3(2.80,i*rise,z-.012),Vector3(.98,rise-.03,.018))
	for i in 5:
		var h := (i+1)*.51
		chest(Vector3(2.20,h-.51,-4.80-i*.50),PI*-.5,[4,2,0,3,1][i],Vector3(.46,.50,.12))
		for j in i:
			chest(Vector3(2.20,j*.51,-4.80-i*.50),PI*-.5,(i+j*2)%5,Vector3(.46,.50,.12))
	bar(Vector3(2.24,.92,-4.42),Vector3(2.24,F2+.90,-7.0),.045,"wd_dark")
	bar(Vector3(2.24,0,-4.42),Vector3(2.24,.95,-4.42),.07,"wd_dark")
	town.lamp(Vector3(2.9,F2+1.4,-5.9),"ffbe74",.6,3.0)
	# 차 나르는 인형
	doll_ = piece(Vector3.ZERO,0.,func() -> void:
		lathe("wd_velvet",Vector3(0,.012,0),[[0.,.062],[.01,.066],[.07,.052],[.115,.040],[.15,.044],[.168,.018]])
		lathe("wd_gold0",Vector3(0,.092,0),[[0.,.049],[.018,.047]])
		lathe("wd_paper",Vector3(0,.178,.004),[[0.,.010],[.008,.024],[.028,.033],[.050,.028],[.060,.004]])
		lathe("wd_iron",Vector3(0,.206,-.004),[[0.,.034],[.018,.034],[.032,.020],[.036,.003]])
		lathe("wd_iron",Vector3(0,.238,-.010),[[0.,.012],[.014,.014],[.020,.003]])
		for x: float in [-.012,.012]:
			slab("wd_iron",Vector3(x,.202,.034),Vector3(.006,.004,.003))
		for x: float in [-1.,1.]:
			bar(Vector3(x*.040,.150,.0),Vector3(x*.034,.118,.060),.022,"wd_velvet")
		lathe("wd_pot0",Vector3(0,.125,.082),[[0.,.012],[.008,.020],[.030,.025],[.030,.021]])
		slab("wd_dark",Vector3(0,.115,.078),Vector3(.10,.008,.075))
		slab("wd_dark",Vector3(0,.0,0),Vector3(.12,.018,.12)))

# ---- 위층 다락. 등과 가구
func attic_(_node: Node3D) -> void:
	const Z := -.09
	var x := HALF
	deck("wd_floor",-x,2.26,BACK,Z,F2)
	deck("wd_floor",2.26,x,BACK,-7.02,F2)
	deck("wd_floor",2.26,x,-4.72,Z,F2)
	wall("wd_wall",Vector2(-x,Z),Vector2(-x,BACK),F2,EAVE)
	wall("wd_wall",Vector2(x,BACK),Vector2(x,Z),F2,EAVE)
	wall("wd_wall",Vector2(-x,BACK),Vector2(x,BACK),F2,EAVE)
	wall("wd_wall",Vector2(x,Z),Vector2(-x,Z),F2,EAVE+.3,[[.83,1.93,3.86,5.20],[2.83,3.93,3.86,5.20],[4.83,5.93,3.86,5.20]])
	for s: float in [-1.,1.]:
		var a := Vector3(s*x,EAVE,Z if s<0. else BACK)
		var b := Vector3(s*x,EAVE,BACK if s<0. else Z)
		sheet_("wd_wall",a,b,Vector3(s*x,RIDGE.y,RIDGE.x),Vector3(s*x,EAVE+.01,a.z-.01*s))
	sheet_("wd_ceil",Vector3(x,EAVE+.22,Z),Vector3(-x,EAVE+.22,Z),Vector3(-x,RIDGE.y,RIDGE.x),Vector3(x,RIDGE.y,RIDGE.x))
	sheet_("wd_ceil",Vector3(-x,EAVE,BACK),Vector3(x,EAVE,BACK),Vector3(x,RIDGE.y,RIDGE.x),Vector3(-x,RIDGE.y,RIDGE.x))
	for i in 10:
		var q := -3.2+i*.71
		bar(Vector3(q,EAVE+.16,Z),Vector3(q,RIDGE.y-.05,RIDGE.x),.08,"wd_dark")
		bar(Vector3(q,EAVE-.05,BACK),Vector3(q,RIDGE.y-.05,RIDGE.x),.08,"wd_dark")
	bar(Vector3(-x,RIDGE.y-.10,RIDGE.x),Vector3(x,RIDGE.y-.10,RIDGE.x),.18,"wd_dark")
	for z: float in [-2.05,-4.0,-5.95]:
		slab("wd_dark",Vector3(0,F2+2.02,z),Vector3(x*2.,.15,.14))
	slab("wd_dark",Vector3(.95,F2,-4.0),Vector3(.15,3.0,.15))
	# 층계참 난간
	for z: float in [-4.74,-5.5,-6.25,-7.0]:
		bar(Vector3(2.24,F2,z),Vector3(2.24,F2+.84,z),.05,"wd_dark")
	bar(Vector3(2.24,F2+.84,-4.72),Vector3(2.24,F2+.84,-7.0),.05,"wd_dark")
	bar(Vector3(2.24,F2+.84,-4.72),Vector3(x,F2+.84,-4.72),.05,"wd_dark")
	lamps_()
	theatre()
	# 가운데 길 오른쪽: 옷장과 의자, 거울, 덮개 씌운 것
	chest(Vector3(.72,F2,-6.35),-PI*.5,1,Vector3(.92,1.20,.48))
	hoard("wd_trunk",Vector3(.72,F2+1.20,-6.35),-PI*.5+.05,Vector3(.70,.34,.42))
	chest(Vector3(1.50,F2,-6.40),-PI*.5,3,Vector3(.86,.90,.46))
	hibachi(Vector3(1.50,F2+.90,-6.40),.8)
	chest(Vector3(.70,F2,-5.20),-PI*.5,0,Vector3(.86,.78,.46))
	card("wd_neko",Vector3(.70,F2+.78,-5.36),-PI*.5,.34,.10)
	pot(Vector3(.70,F2+.78,-5.00),2,0,.34)
	hoard("wd_radio",Vector3(1.40,F2,-5.25),-PI*.5,Vector3(.60,.50,.34))
	chair(Vector3(.72,F2,-3.35),-PI*.62)
	chair(Vector3(1.46,F2,-3.10),-PI*.40)
	# 키 큰 거울
	slab("wd_dark",Vector3(2.60,F2,-4.15),Vector3(.74,.06,.36))
	once("wd_mirror",Vector3(2.28,F2+1.62,-4.10),Vector3.RIGHT,Vector3.DOWN,Vector2(.64,1.48))
	for q: float in [2.26,2.94]:
		slab("wd_dark",Vector3(q,F2+.06,-4.12),Vector3(.05,1.62,.05))
	slab("wd_dark",Vector3(2.60,F2+1.62,-4.12),Vector3(.76,.07,.06))
	slab("wd_dark",Vector3(2.60,F2,-4.16),Vector3(.68,1.62,.02))
	chest(Vector3(2.98,F2,-2.75),-PI*.5,2,Vector3(1.10,.76,.50))
	hoard("wd_tv",Vector3(2.98,F2+.76,-2.98),-PI*.5,Vector3(.50,.42,.34))
	daruma(Vector3(2.98,F2+.76,-2.48),-PI*.5,.32)
	# 광목을 덮어 둔 안락의자
	for k: Array in [[Vector3(1.62,F2,-2.10),.5],[Vector3(2.60,F2,-1.95),-.3]]:
		piece(k[0],k[1],func() -> void:
			# 자락이 살짝 벌어지게 단마다 조금씩 좁힌다
			for i in 4:
				slab("wd_sheet",Vector3(0,i*.11,0),Vector3(.86-i*.025,.112,.80-i*.025))
				slab("wd_sheet",Vector3(0,.44+i*.13,-.26),Vector3(.78-i*.03,.132,.24-i*.03))
			for q: float in [-1.,1.]:
				slab("wd_sheet",Vector3(q*.31,.44,.06),Vector3(.17,.15,.50)))
	town.actor("lampgirl_gaze",Vector3(.95,F2,-2.05),-PI*.55,.0)
	# 벽마다 세우고 쌓은 가구. 왼쪽 벽은 옷장이 줄지어 서고 그 위에 궤가 얹혔다
	for k: Array in [[-3.10,-2.55,3,1.20],[-3.10,-3.50,1,.92],[-3.10,-4.42,0,1.36],[-3.10,-5.86,2,1.06]]:
		chest(Vector3(k[0],F2,k[1]),PI*.5,k[2],Vector3(.86,k[3],.44))
		hoard(["wd_trunk","wd_wicker"][k[2]%2],Vector3(k[0]-.02,F2+k[3],k[1]+.05),PI*.5+.04,Vector3(.64,.32,.38))
	kettle(Vector3(-3.08,F2+1.52,-2.50))
	daruma(Vector3(-3.08,F2+1.24,-3.48),PI*.5,.30)
	pot(Vector3(-3.08,F2+1.68,-4.36),4,1,.34)
	pot(Vector3(-3.08,F2+1.38,-5.84),0,0,.36)
	for k: Array in [["wd_frame0",-2.2,1.96],["wd_mask0",-3.02,1.80],["wd_frame1",-3.95,1.95],["wd_mask2",-4.98,1.92],["wd_frame2",-5.25,1.52]]:
		var e: Vector2 = town.extent(k[0])
		once(k[0],Vector3(-x+.02,F2+k[2],k[1]),Vector3.FORWARD,Vector3.DOWN,Vector2(.40*e.x/e.y,.40))
	# 오른쪽 벽과 앞쪽 구석
	chest(Vector3(3.06,F2,-3.62),-PI*.5,1,Vector3(.60,1.42,.46))
	hoard("wd_wicker",Vector3(3.06,F2+1.42,-3.62),-PI*.5,Vector3(.54,.30,.40))
	chest(Vector3(3.04,F2,-.62),PI,3,Vector3(.60,.96,.42))
	hoard("wd_radio",Vector3(3.04,F2+.96,-.62),PI,Vector3(.44,.32,.22))
	chest(Vector3(1.02,F2,-.40),PI,4,Vector3(.80,.52,.40))
	pot(Vector3(.86,F2+.52,-.42),1,2,.44)
	card("wd_dish2",Vector3(1.22,F2+.52,-.44),PI,.34,.02)
	chest(Vector3(-1.02,F2,-.36),PI,2,Vector3(.80,.62,.36))
	card("wd_doll",Vector3(-.86,F2+.62,-.36),PI,.34,.09)
	hoard("wd_sewing",Vector3(-1.18,F2+.62,-.36),PI,Vector3(.40,.30,.13))
	for k: Array in [["wd_frame2",1.0],["wd_frame0",-1.0]]:
		var e: Vector2 = town.extent(k[0])
		once(k[0],Vector3(k[1]+.18,F2+1.72,-.11),Vector3.LEFT,Vector3.DOWN,Vector2(.44*e.x/e.y,.44))
	# 가운데 섬: 쌓아 올린 궤
	for k: Array in [[1.52,-4.35,0,.80],[.74,-4.42,2,.92]]:
		chest(Vector3(k[0],F2,k[1]),-PI*.5,k[2],Vector3(.62,k[3],.46))
	hoard("wd_trunk",Vector3(1.50,F2+.80,-4.36),-PI*.5+.1,Vector3(.58,.34,.40))
	hoard("wd_books",Vector3(1.48,F2+1.14,-4.36),-PI*.4,Vector3(.30,.16,.20))
	kettle(Vector3(.74,F2+.92,-4.42),1.1)
	hoard("wd_teabox",Vector3(1.96,F2,-5.86),-PI*.5+.1,Vector3(.44,.40,.36))
	hoard("wd_teabox",Vector3(1.94,F2+.40,-5.88),-PI*.5-.1,Vector3(.40,.36,.32))
	pot(Vector3(1.86,F2,-5.18),5,0,.52)
	pot(Vector3(2.02,F2,-3.72),3,1,.58)
	pot(Vector3(2.30,F2,-3.40),0,0,.44)
	town.actor("watcher_watch",Vector3(-2.72,F2,-3.93),.12,.0)
	town.actor("grandkid_watch",Vector3(-1.95,F2,-3.78),-.08,.4)
	dusk = beam(Vector3(9.4,F2+4.1,4.3),Vector3(1.0,F2+.25,-2.4),12.,9.,UP,UP)

# 들보와 서까래에 매단 등들. 그림의 glow 로 밝고, 진짜 빛은 몇 곳에만 둔다
func lamps_() -> void:
	var n := 0
	for z: float in [-1.30,-1.95,-2.55,-3.10,-3.65,-4.25,-4.85,-5.40,-5.95,-6.55,-7.15]:
		for i in 8:
			var x := -3.05+i*.84+(.36 if n%2 else 0.)
			n += 1
			if x>3.1 or (x>2.0 and z<-4.6) or (x<-1.2 and x>-3.0 and z>-5.4 and z<-1.7) or (n*7)%11==2:
				continue
			var roof: float = lerpf(RIDGE.y,EAVE+(.2 if z>-4. else 0.),absf(z-RIDGE.x)/3.95)-.08
			var y := F2+dice.randf_range(1.95,2.45)
			if absf(x+.35)<.62 or z>-1.7 or z<-6.8:      # 길 위에서는 머리에 닿지 않게 올려 건다
				y = maxf(y,F2+2.30+dice.randf()*.2)
			y = minf(y,roof-.06)
			var k := dice.randi()%7
			var cord := roof-y
			hung_.append(piece(Vector3(x,roof,z),0.,func() -> void: shade(Vector3(0,-cord,0),k,dice.randf_range(.62,.84),cord)))
	for k: Array in [[Vector3(-.30,F2+1.80,-6.6),"ffb868",1.5,3.6,true],[Vector3(1.4,F2+1.75,-5.3),"ff9a68",1.3,3.4,false],[Vector3(1.6,F2+1.80,-3.2),"ffc070",1.6,3.8,true],[Vector3(2.4,F2+1.80,-1.6),"b0d8b8",.9,3.0,false],[Vector3(-.35,F2+1.9,-2.0),"ffb868",1.3,3.4,false],[Vector3(-2.6,F2+1.7,-6.6),"ff9070",1.3,3.2,false],[Vector3(-.6,F2+1.9,-4.4),"ffc880",1.1,3.2,false]]:
		town.lamp(k[0],k[1],k[2],k[3],k[4])
	# 바닥에 세워 둔 행등과 초롱
	for k: Array in [[Vector3(-1.15,F2+.44,-6.35),2],[Vector3(-1.75,F2+.46,-6.75),3],[Vector3(-2.35,F2+.44,-6.30),2],[Vector3(-2.95,F2+.44,-6.85),6],[Vector3(.45,F2+.44,-2.80),2],[Vector3(3.0,F2+.46,-1.10),3]]:
		shade(k[0],k[1],1.05,.02)
	town.lamp(Vector3(-1.6,F2+.35,-6.1),"ffb060",.7,2.0)
	chest(Vector3(-2.2,F2,BACK+.32),.0,2,Vector3(1.9,.70,.44))
	for i in 5:
		shade(Vector3(-3.0+i*.40,F2+.70+[.30,.26,.44,.28,.34][i],BACK+.32),[0,4,3,5,6][i],.95,.02)

# 환등기와 광목. 여덟 초마다 유리판이 바뀐다
const SCREEN := Vector3(-2.15,F2+1.18,-1.55)
func theatre() -> void:
	var s := SCREEN
	sheet_("wd_sheet",s+Vector3(.98,-.74,-.012),s+Vector3(-.98,-.74,-.012),s+Vector3(-.98,.74,-.012),s+Vector3(.98,.74,-.012))
	sheet_("wd_sheet",s+Vector3(-.98,-.74,.012),s+Vector3(.98,-.74,.012),s+Vector3(.98,.74,.012),s+Vector3(-.98,.74,.012))
	bar(s+Vector3(-1.04,.76,0),s+Vector3(1.04,.76,0),.035,"wd_dark")
	bar(s+Vector3(-.98,-.76,0),s+Vector3(.98,-.76,0),.03,"wd_dark")
	for q: float in [-.9,.9]:
		bar(s+Vector3(q,.76,0),Vector3(s.x+q,F2+2.04,-2.05),.012,"wd_iron")
	slide_ = piece(Vector3.ZERO,0.,func() -> void: once("wd_slide0",s+Vector3(.80,.60,-.016),Vector3.LEFT,Vector3.DOWN,Vector2(1.60,1.20))).get_child(0)
	# 상 위의 환등기
	var p := Vector3(-2.15,F2+.72,-5.05)
	slab("wd_wood",p+Vector3(0,-.04,0),Vector3(.74,.04,.52))
	for a: float in [-.32,.32]:
		for b: float in [-.21,.21]:
			slab("wd_dark",p+Vector3(a,-.72,b),Vector3(.05,.68,.05))
	slab("wd_iron",p+Vector3(0,.03,-.05),Vector3(.20,.24,.30))
	slab("wd_iron",p+Vector3(0,0,0),Vector3(.24,.03,.46))
	tube(p+Vector3(0,.15,.10),p+Vector3(0,.15,.30),.055,.065,"wd_brass","wd_bulb",12)
	tube(p+Vector3(0,.27,-.08),p+Vector3(0,.42,-.08),.05,.045,"wd_iron","",10)
	tube(p+Vector3(0,.42,-.08),p+Vector3(0,.45,-.08),.07,.03,"wd_iron","wd_iron",10)
	hoard("wd_books",p+Vector3(.26,0,-.06),.1,Vector3(.16,.10,.26))
	throw_ = SpotLight3D.new()
	throw_.transform = Transform3D(Basis.IDENTITY,p+Vector3(0,.15,.34)).looking_at(SCREEN,Vector3.UP)
	throw_.light_color = Color("ffdfa8")
	throw_.spot_range = 5.
	throw_.spot_angle = 15.
	throw_.spot_attenuation = .2
	throw_.light_cull_mask = UP
	throw_.shadow_enabled = false
	throw_.light_volumetric_fog_energy = 4.
	town.stage.add_child(throw_)
	for k: Array in [[-2.72,-3.9,.12],[-1.95,-3.75,-.08],[-2.80,-3.0,.2]]:
		chair(Vector3(k[0],F2,k[1]),k[2])

# ---- 문. 두 짝이 양옆으로 밀린다
func entrance() -> void:
	var s := Vector2(.88,2.22)
	for k in 2:
		var node := Node3D.new()
		node.position = Vector3(PORCH[0]+k*.85,.03,-.05)
		add_child(node)
		town.stage = node
		town.bins = {}
		once("wd_door",Vector3(0,s.y,.018),Vector3.RIGHT,Vector3.DOWN,s)
		once("wd_door",Vector3(s.x,s.y,-.018),Vector3.LEFT,Vector3.DOWN,s)
		for x: float in [0.,s.x]:
			slab("wd_dark",Vector3(x,0,0),Vector3(.012,s.y,.036))
		town.pack()
		for child in node.get_children():
			child.layers = 4|ROOM
			child.set_instance_shader_parameter("fold",Vector4(0,0,1.2,-2.))
		pane(Vector3(.09,s.y-.09,0),Vector3.RIGHT,Vector2(s.x-.18,1.44),node)
		leaves_.append(node)
	for q: float in [-2.15,2.15]:
		pane(Vector3(q-1.0,2.32,-.03),Vector3.RIGHT,Vector2(2.0,1.82),self)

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
	return near and p.z<.75 and p.z>BACK and absf(p.x)<3.48 and p.y<7.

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
	near = absf(p.x)<24. and p.z<14.
	visible = near
	if not near:
		return
	if hold>=0.:
		wanted = hold>.5
	else:
		wanted = p.z>-1.0 and p.z<(1.5 if not wanted else 1.9) and absf(p.x)<(1. if p.z>0. else 1.2) and p.y<2.5
	gap = move_toward(gap,1. if wanted else 0.,delta/1.0)
	settle()
	var clock: float = town.clock
	var now: float = floorf(clock*15.)/15.
	for i in hung_.size():
		hung_[i].rotation = Vector3(.012*sin(now*.8+i*1.7),0,.016*sin(now*.65+i*2.3))
	# 인형: 찻잔을 받쳐 들고 끝까지 가서 멈추고, 돌아서 되돌아온다. 한 바퀴가 스물네 초다
	var t := fposmod(now,24.)/24.
	var go_ := step_(t,[[0.,0.],[.04,0.],[.38,1.],[.54,1.],[.88,0.],[1.,0.]])
	var turned := step_(t,[[0.,0.],[.42,0.],[.50,1.],[.90,1.],[.98,2.],[1.,2.]])
	var moving := (t>.04 and t<.38) or (t>.54 and t<.88)
	doll_.position = Vector3(lerpf(-.85,.72,go_),.706,-5.40)
	doll_.rotation = Vector3(.10*maxf(0.,sin(PI*clampf((t-.40)/.05,0.,1.))),PI*.5+PI*turned,.03*sin(now*11.) if moving else 0.)
	# 환등기: 유리판이 바뀌는 사이 잠깐 어두워진다
	var u := fposmod(now,8.)
	slide_.material_override = town.skin("wd_slide%d"%(int(now/8.)%4)) if u>.3 else town.skin("wd_sheet")
	throw_.light_energy = (1.5+.10*sin(now*13.)) if u>.3 else .1
	ray.light_energy = 8.*(1.+.05*sin(now*.5))
	dusk.light_energy = 9.*(1.+.04*sin(now*.45))

func settle() -> void:
	for i in 2:
		leaves_[i].position.x = PORCH[0]+i*.85+(-1. if i==0 else 1.)*.74*ease_door(gap)
