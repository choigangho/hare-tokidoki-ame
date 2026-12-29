extends "res://pixel/Shop.gd"
## 정육점 夕霜精肉店 과 그 이층의 스키야키집. 상점가의 끝집이다. 아래는 흰 타일을 붙인 가게, 위는 난간을 두른 나무집이다.
## 길가 창에서 고로케를 튀겨 종이에 싸 건넨다(파는 사람과 손님의 그림은 같은 때에 돈다). 안에서는 고기를 저미고, 나무 냉장고의 유리 너머로 매단 고기가 보인다.
## 이층은 상 여덟에 냄비가 끓는다. 고기 접시는 아래에서 두레박 승강기(뒷벽의 나무 궤)로 올라온다.
## 이 노드의 +z 가 거리, +x 가 동쪽이다.
const LOT := [38.5,43.5,-1]
const WALK := [Vector2(39.52,-1.2),Vector2(39.52,-4.6),Vector2(40.1,-5.0),Vector2(40.1,-7.4),Vector2(40.1,-5.0),Vector2(39.0,-5.2),Vector2(39.0,-8.95),Vector2(41.49,-8.85),Vector2(42.2,-8.80),Vector2(41.49,-8.80),Vector2(41.49,-4.3),Vector2(41.49,-8.95),Vector2(39.0,-8.95),Vector2(39.0,-5.2),Vector2(39.52,-4.6),Vector2(39.52,-1.0)]
const FILM := {"clock":1.,"take":[[0.,Vector3(37.9,1.60,2.60),Vector3(41.2,3.30,-3.4)],[5.,Vector3(39.6,1.60,1.00),Vector3(41.4,3.60,-3.6)],[8.5,Vector3(40.4,1.60,-1.60),Vector3(41.7,1.30,-3.8)],[12.5,Vector3(40.55,1.60,-2.05),Vector3(41.8,1.20,-3.9)],[16.,Vector3(42.0,1.60,-1.45),Vector3(42.3,1.20,-4.0)],[18.,Vector3(42.75,1.60,-2.05),Vector3(42.4,1.10,-4.0)],[20.5,Vector3(42.7,1.60,-2.10),Vector3(41.9,1.10,-4.0)],[26.5,Vector3(39.52,1.60,-1.50),Vector3(39.6,1.50,-6.0)],[29.5,Vector3(39.52,1.60,-4.50),Vector3(41.4,1.20,-6.2)],[34.,Vector3(39.76,1.60,-5.00),Vector3(42.2,1.15,-6.0)],[38.,Vector3(39.76,1.60,-6.50),Vector3(41.6,1.55,-7.8)],[42.,Vector3(39.80,1.60,-6.95),Vector3(42.4,1.40,-4.4)],[44.3,Vector3(39.74,1.60,-5.30),Vector3(39.2,1.90,-7.0)],[45.4,Vector3(39.3,1.60,-5.15),Vector3(39.0,2.10,-7.0)],[46.7,Vector3(39.0,1.60,-5.45),Vector3(39.0,2.90,-8.6)],[51.5,Vector3(39.0,4.55,-8.75),Vector3(40.4,4.30,-9.4)],[53.5,Vector3(39.4,4.55,-9.14),Vector3(41.6,4.00,-7.4)],[55.4,Vector3(40.6,4.55,-9.20),Vector3(42.5,4.05,-8.7)],[57.,Vector3(41.85,4.55,-8.72),Vector3(42.75,4.00,-9.55)],[60.,Vector3(41.95,4.55,-8.72),Vector3(42.75,3.95,-9.6)],[61.6,Vector3(41.75,4.55,-8.76),Vector3(40.4,4.20,-9.8)],[63.2,Vector3(41.49,4.55,-8.80),Vector3(40.4,3.75,-7.0)],[67.,Vector3(41.49,4.55,-7.30),Vector3(42.7,3.80,-6.0)],[73.,Vector3(41.49,4.55,-5.90),Vector3(40.3,3.80,-4.4)],[79.,Vector3(41.49,4.55,-4.30),Vector3(41.2,4.10,-8.0)],[85.,Vector3(41.49,4.55,-4.20),Vector3(41.9,4.00,-8.4)]]}
const ROOM := 64
const UP := 128
const HALF := 2.42
const BACK := -6.3
const ICE := -4.35       # 냉장고의 앞면
const F2 := 2.95
const LID := 2.70
const TOP := 5.40
const PORCH := [-1.95,-1.02]
const WAYS := [
	[-2.5,2.5,.6,.98,0.,0.,0],[-1.70,-1.26,-1.2,.98,0.,0.,0],[-2.20,-.75,-2.15,-.95,0.,0.,0],[-1.30,-.75,-4.15,-.95,0.,0.,0],[-2.20,-1.80,-5.22,-2.10,F2,0.,12],
	[-2.20,.64,-5.88,-5.16,F2,F2,0],[.50,1.40,-5.62,-5.16,F2,F2,0],[.34,.64,-5.88,-.60,F2,F2,0]]
const TRIP := 16.        # 승강기가 한 번 오르내리는 동안(초)
var floors: Array[Node3D] = []
var gate: Node3D
var hung_: Array[Node3D] = []
var fries: Array[Node3D] = []
var lift: Node3D
var ray: SpotLight3D
var dusk: SpotLight3D
var dice := RandomNumberGenerator.new()

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "butcher"
	own = true
	deep = -BACK
	position = at
	name = "butcher"
	dice.seed = 41
	town.street.add_child(self)
	var kept: Dictionary = town.bins
	town.eye.cull_mask |= ROOM|UP
	town.under.cull_mask |= ROOM|UP
	storey(1,0.,front_)
	storey(ROOM,1.5,counter)
	storey(UP,1.4,hotpot)
	entrance()
	town.stage = town.street
	town.lamp_layers = 0
	town.bins = kept
	curtain("fs_noren",.94,.53,2.03,3)
	cloths[0].position = Vector3((PORCH[0]+PORCH[1])*.5,0,.07)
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

func bar(a: Vector3,b: Vector3,w := .03,title := "fs_iron") -> void:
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
func lamp_(at: Vector3,from: float,energy: float,reach: float,shadow := false,tint := "ffc884") -> void:
	hung_.append(piece(Vector3(at.x,from,at.z),0.,func() -> void:
		var y := at.y-from
		bar(Vector3(0,y+.12,0),Vector3.ZERO,.010,"fs_iron")
		lathe("fs_shade",Vector3(0,y,0),[[0.,.13],[.03,.16],[.09,.12],[.13,.04]])
		lathe("fs_iron",Vector3(0,y+.12,0),[[0.,.045],[.03,.03],[.05,.010]])
		town.lamp(Vector3(0,y-.06,0),tint,energy,reach,shadow)))

# 고기 쟁반: 법랑 쟁반에 살을 겹겹이 기대어 눕힌다. r 은 앞에서 볼 때 오른쪽
func tray_(at: Vector3,turned: float,s: Vector2,kind: String,n: int,tag: int) -> void:
	var b := Basis(Vector3.UP,turned)
	block("fs_white",at-b.x*s.x*.5-b.z*s.y*.5,b.x,b.z,Vector3(s.x,.022,s.y))
	block("fs_blue",at-b.x*s.x*.5+b.z*(s.y*.5-.006),b.x,b.z,Vector3(s.x,.030,.008))
	for i in n:
		var u := (i+.5)/n-.5
		if kind=="fs_croq":
			for j in 3:
				var o := at+b.x*u*(s.x-.05)+b.z*((j-1)*s.y*.30+dice.randf_range(-.008,.008))
				lathe("fs_crumb",o+Vector3.UP*.022,[[0.,.030],[.010,.042],[.022,.042],[.032,.028],[.033,.002]],dice.randf()*6.)
			if i%2==0:
				lathe("fs_crumb",at+b.x*u*(s.x-.08)+Vector3.UP*.052,[[0.,.030],[.010,.042],[.022,.042],[.032,.028],[.033,.002]],dice.randf()*6.)
		else:
			for j in 2:
				var o := at+b.x*(u*(s.x-.04))+b.z*((j-.5)*s.y*.46)+Vector3.UP*.022
				var h := .055+dice.randf()*.012
				var lean := (Vector3.UP*h+b.x*.05).normalized()
				once(kind,o-b.z*s.y*.20+lean*h*1.2,b.z,-lean,Vector2(s.y*.42,h*1.2))
				once(kind,o+b.z*s.y*.22+lean*h*1.2,-b.z,-lean,Vector2(s.y*.42,h*1.2))
	if tag>=0:
		once("fs_tag%d"%tag,at-b.x*.06+b.z*(s.y*.5-.02)+Vector3.UP*.13,b.x,Vector3(0,-1,0),Vector2(.12,.076))
		bar(at+b.z*(s.y*.5-.024)+Vector3.UP*.02,at+b.z*(s.y*.5-.024)+Vector3.UP*.06,.006,"fs_steel")

func chair(at: Vector3,turned: float) -> void:
	var b := Basis(Vector3.UP,turned)
	var o := func(x: float,y: float,z: float) -> Vector3: return at+b*Vector3(x,y,z)
	block("fs_pad",o.call(-.18,.425,-.18),b.x,b.z,Vector3(.36,.04,.36))
	for x: float in [-.165,.165]:
		bar(o.call(x,0,.165),o.call(x,.42,.165),.034,"fs_dark")
		bar(o.call(x,0,-.18),o.call(x,.82,-.215),.034,"fs_dark")
		bar(o.call(x,.17,.165),o.call(x,.17,-.18),.02,"fs_dark")
	for y: float in [.56,.66,.76]:
		block("fs_dark",o.call(-.18,y,-.22),b.x,b.z,Vector3(.36,.045,.02))

func beer_(at: Vector3) -> void:
	lathe("fs_dark",at,[[0.,.034],[.15,.034],[.19,.014],[.25,.013],[.252,.002]])
	once("fs_tag0",at+Vector3(-.03,.12,.036),Vector3.RIGHT,Vector3.DOWN,Vector2(.06,.05))

# 전골 상: 한가운데 화덕과 무쇠 냄비, 고기와 채소 접시, 달걀 그릇. seats 는 [서쪽인가, 거리 쪽인가, 그림, 어긋난 때]
func board(at: Vector3,seats: Array) -> void:
	slab("fs_wood",at+Vector3(0,.665,0),Vector3(.66,.04,1.06))
	for x: float in [-.27,.27]:
		for z: float in [-.46,.46]:
			slab("fs_dark",at+Vector3(x,0,z),Vector3(.05,.665,.05))
	for s: float in [-1.,1.]:
		slab("fs_dark",at+Vector3(s*.27,.60,0),Vector3(.025,.065,.90))
		for f: float in [-1.,1.]:
			chair(at+Vector3(s*.58,0,f*.27),-PI*.5*s)
	for k: Array in seats:
		var s := -1. if k[0] else 1.
		var f := 1. if k[1] else -1.
		town.actor(k[2],at+Vector3(s*.57,0,f*.27),-PI*.5*s,k[3])
	var p := at+Vector3(0,.705,0)
	lathe("fs_steel",p,[[0.,.12],[.03,.12],[.035,.10]])
	for i in 12:
		var a := TAU*i/12.
		slab("fs_gas",p+Vector3(cos(a)*.075,.034,sin(a)*.075),Vector3(.010,.016,.010))
	lathe("fs_iron",p+Vector3(0,.050,0),[[0.,.13],[.01,.155],[.055,.165],[.058,.150],[.045,.148]])
	once("fs_stew",p+Vector3(-.148,.092,-.148),Vector3.RIGHT,Vector3.BACK,Vector2(.296,.296))
	for s: float in [-1.,1.]:
		bar(p+Vector3(0,.10,s*.16),p+Vector3(0,.115,s*.21),.016,"fs_iron")
	steam(floors.back().position+p+Vector3(0,.10,0),Vector2(.46,.95),.40,dice.randf()*20.,"f4dcb8")
	once("fs_plate",p+Vector3(-.16,.026,.24),Vector3.RIGHT,Vector3.BACK,Vector2(.32,.22))
	slab("fs_blue",p+Vector3(0,.0,.35),Vector3(.32,.024,.22))
	once("fs_greens",p+Vector3(-.16,.026,-.47),Vector3.RIGHT,Vector3.BACK,Vector2(.32,.22))
	slab("fs_blue",p+Vector3(0,.0,-.36),Vector3(.32,.024,.22))
	if dice.randf()<.7:
		beer_(p+Vector3(.24,0,-.02+dice.randf_range(-.04,.04)))
	lathe("fs_white",p+Vector3(-.25,0,.02),[[0.,.030],[.02,.040],[.05,.042],[.052,.034]])

# ---- 거리에서 보이는 겉
func front_(node: Node3D) -> void:
	wall("fs_tile",Vector2(-2.5,0),Vector2(2.5,0),.36,2.95,[[.55,1.48,.36,2.36],[1.72,3.55,.46,2.28],[3.55,4.75,1.02,2.28]])
	wall("fs_blue",Vector2(-2.5,.02),Vector2(2.5,.02),0.,.36,[[.55,1.48,0.,.36]])
	slab("fs_wood",Vector3(-1.485,2.32,.03),Vector3(1.05,.07,.14))
	for x: float in [-1.98,-.99]:
		slab("fs_wood",Vector3(x,0,.03),Vector3(.07,2.36,.12))
	slab("fs_floor",Vector3(-1.485,-.02,.10),Vector3(1.10,.045,.40))
	# 파는 창: 창턱, 틀, 밑의 진열장 유리
	slab("fs_wood",Vector3(.735,.985,.06),Vector3(3.12,.045,.30))
	slab("fs_steel",Vector3(.735,2.27,.03),Vector3(3.10,.05,.12))
	for x: float in [-.79,2.27]:
		slab("fs_steel",Vector3(x,.98,.02),Vector3(.05,1.30,.10))
	pane(Vector3(-.78,.97,.0),Vector3.RIGHT,Vector2(1.83,.51),node)
	slab("fs_steel",Vector3(.135,.44,.02),Vector3(1.88,.035,.08))
	for x: float in [-.79,.13,1.06]:
		slab("fs_steel",Vector3(x,.46,.01),Vector3(.03,.52,.05))
	# 튀김 앞의 유리 가림
	pane(Vector3(1.16,1.62,-.02),Vector3.RIGHT,Vector2(1.10,.58),node)
	bar(Vector3(1.16,1.02,-.02),Vector3(1.16,1.63,-.02),.022,"fs_steel")
	bar(Vector3(1.16,1.63,-.02),Vector3(2.27,1.63,-.02),.022,"fs_steel")
	# 차양과 간판
	sheet_("fs_awning",Vector3(-.95,2.05,.86),Vector3(2.45,2.05,.86),Vector3(2.45,2.44,.06),Vector3(-.95,2.44,.06))
	sheet_("fs_awning",Vector3(2.45,2.04,.86),Vector3(-.95,2.04,.86),Vector3(-.95,2.43,.06),Vector3(2.45,2.43,.06))
	for i in 17:
		slab("fs_awning",Vector3(-.85+i*.2,1.95+.012*(i%2),.86),Vector3(.196,.10,.012))
	for x: float in [-.93,2.43]:
		bar(Vector3(x,2.02,.04),Vector3(x,2.06,.86),.022,"fs_iron")
	bar(Vector3(-.95,2.05,.86),Vector3(2.45,2.05,.86),.022,"fs_iron")
	boxed("fs_name","fs_dark",Vector3(.75,2.455,.06),.06,0.,Vector2(2.62,.45))
	for i in 2:
		once("fs_tag%d"%i,Vector3(1.66+i*.30,1.98,.03),Vector3.RIGHT,Vector3.DOWN,Vector2(.28,.18))
	# 이층: 내민 마루와 난간, 장지를 반쯤 연 창
	slab("fs_dark",Vector3(0,2.97,.20),Vector3(5.0,.09,.46))
	for i in 11:
		slab("fs_dark",Vector3(-2.4+i*.48,2.90,.20),Vector3(.07,.08,.44))
	for y: float in [3.14,3.72]:
		bar(Vector3(-2.46,y,.38),Vector3(2.46,y,.38),.055,"fs_wood")
	bar(Vector3(-2.46,3.52,.38),Vector3(2.46,3.52,.38),.035,"fs_wood")
	for i in 6:
		var x := -2.44+i*.976
		slab("fs_wood",Vector3(x,3.04,.38),Vector3(.075,.80,.075))
		lathe("fs_brass",Vector3(x,3.84,.38),[[0.,.04],[.03,.045],[.07,.02],[.09,.004]])
		if i<5:
			for j in 4:
				bar(Vector3(x+.195*(j+1),3.14,.38),Vector3(x+.195*(j+1),3.52,.38),.022,"fs_wood")
	wall("fs_dark",Vector2(-2.5,0),Vector2(2.5,0),2.95,5.50,[[.35,2.35,3.36,4.86],[2.65,4.65,3.36,4.86]])
	for k: float in [-1.15,1.15]:
		for x: float in [-1.02,1.02]:
			slab("fs_wood",Vector3(k+x,3.32,.02),Vector3(.07,1.58,.10))
		for y: float in [3.32,4.86]:
			slab("fs_wood",Vector3(k,y,.02),Vector3(2.10,.06,.12))
		for s: float in [-1.,1.]:
			once("fs_shoji",Vector3(k+s*.76-.24,4.86,-.03),Vector3.RIGHT,Vector3.DOWN,Vector2(.48,1.50))
			once("fs_shoji",Vector3(k+s*.76+.24,4.86,-.05),Vector3.LEFT,Vector3.DOWN,Vector2(.48,1.50))
			slab("fs_wood",Vector3(k+s*.515,3.36,-.04),Vector3(.035,1.50,.04))
	boxed("fs_side_sign","fs_dark",Vector3(-2.24,3.42,.46),.07,0.,Vector2(.42,1.48))
	sheet_("fs_roof",Vector3(-2.62,5.18,.72),Vector3(2.62,5.18,.72),Vector3(2.62,5.62,-.05),Vector3(-2.62,5.62,-.05))
	sheet_("fs_dark",Vector3(2.62,5.15,.72),Vector3(-2.62,5.15,.72),Vector3(-2.62,5.56,-.05),Vector3(2.62,5.56,-.05))
	bar(Vector3(-2.62,5.16,.71),Vector3(2.62,5.16,.71),.06,"fs_dark")
	sheet_("fs_roof",Vector3(-2.62,5.62,-.05),Vector3(2.62,5.62,-.05),Vector3(2.62,6.9,-3.2),Vector3(-2.62,6.9,-3.2))
	bar(Vector3(-2.62,6.92,-3.2),Vector3(2.62,6.92,-3.2),.14,"fs_roof")
	for x: float in [-2.1,0.,2.1]:
		lathe("fs_shade",Vector3(x,4.88,.40),[[0.,.03],[.03,.08],[.14,.09],[.19,.04]])
		bar(Vector3(x,5.05,.40),Vector3(x,5.28,.40),.012,"fs_iron")
		town.lamp(Vector3(x,4.80,.44),"ffb870",.7,2.2)
	town.lamp(Vector3(.7,1.90,.50),"ffc27a",1.3,2.6)

# ---- 아래층
func counter(_node: Node3D) -> void:
	const Z := -.09
	var x := HALF
	deck("fs_floor",-x,x,BACK,.02,.015)
	deck("fs_ceil",-1.58,x,ICE,Z,LID)
	deck("fs_ceil",-x,-1.58,-2.1,Z,LID)
	wall("fs_tile",Vector2(-x,Z),Vector2(-x,BACK),0.,F2+.1)
	wall("fs_tile",Vector2(x,BACK),Vector2(x,Z),0.,LID)
	wall("fs_tile",Vector2(x,Z),Vector2(-x,Z),0.,LID,[[.15,1.35,1.02,2.28],[1.35,3.20,.46,2.28],[3.44,4.37,0.,2.36]])
	wall("fs_tile",Vector2(-x,-5.3),Vector2(-1.58,-5.3),0.,LID)
	for k: Array in [[Vector2(-x+.012,Z),Vector2(-x+.012,-2.2)],[Vector2(x-.012,ICE),Vector2(x-.012,Z)]]:
		wall("fs_blue",k[0],k[1],.96,1.10)
	# 길가 진열장: 두 단에 고로케와 고기
	slab("fs_white",Vector3(.135,.40,-.24),Vector3(1.84,.05,.34))
	slab("fs_steel",Vector3(.135,.70,-.27),Vector3(1.82,.012,.26))
	slab("fs_wood",Vector3(.735,.97,-.23),Vector3(3.10,.05,.36))
	slab("fs_white",Vector3(.735,.0,-.40),Vector3(3.06,.40,.05))
	for i in 4:
		tray_(Vector3(-.54+i*.45,.45,-.21),0.,Vector2(.42,.25),["fs_beef","fs_lean","fs_pork","fs_beef"][i],8,[3,2,5,3][i])
		tray_(Vector3(-.54+i*.45,.712,-.24),0.,Vector2(.42,.21),"fs_croq",4,[0,1,0,1][i])
	town.lamp(Vector3(.13,.93,-.12),"fff0dc",.35,1.3)
	tray_(Vector3(.32,1.02,-.22),0.,Vector2(.40,.24),"fs_croq",4,0)
	tray_(Vector3(-.12,1.02,-.22),0.,Vector2(.40,.24),"fs_croq",4,1)
	block("fs_paper",Vector3(-.62,1.02,-.32),Vector3.RIGHT,Vector3.BACK,Vector3(.20,.07,.18))
	# 튀김솥
	slab("fs_steel",Vector3(1.72,.0,-.36),Vector3(.98,.90,.50))
	for k: Array in [[Vector3(1.72,.90,-.12),Vector3(.98,.10,.02)],[Vector3(1.72,.90,-.60),Vector3(.98,.10,.02)],[Vector3(1.24,.90,-.36),Vector3(.02,.10,.50)],[Vector3(2.20,.90,-.36),Vector3(.02,.10,.50)]]:
		slab("fs_steel",k[0],k[1])
	once("fs_oil",Vector3(1.25,.955,-.59),Vector3.RIGHT,Vector3.BACK,Vector2(.94,.46))
	town.lamp(Vector3(1.72,1.14,-.36),"ffb050",.5,1.0)
	for i in 14:
		var o := Vector3(1.36+(i%7)*.12+dice.randf_range(-.02,.02),.950,-.46+(i/7)*.19+dice.randf_range(-.03,.03))
		fries.append(piece(o,dice.randf()*6.,func() -> void: lathe("fs_crumb",Vector3.ZERO,[[-.014,.030],[0.,.044],[.010,.042],[.018,.026],[.019,.002]])))
	steam(Vector3(1.70,.98,-.36),Vector2(.80,1.05),.34,3.,"f6e2c0")
	# 솥 위의 후드
	sheet_("fs_steel",Vector3(1.14,1.98,-.72),Vector3(1.14,1.98,-.10),Vector3(1.40,2.36,-.20),Vector3(1.40,2.36,-.62))
	sheet_("fs_steel",Vector3(2.36,1.98,-.72),Vector3(1.14,1.98,-.72),Vector3(1.40,2.36,-.62),Vector3(2.20,2.36,-.62))
	slab("fs_steel",Vector3(1.75,1.92,-.72),Vector3(1.24,.07,.02))
	slab("fs_steel",Vector3(1.14,1.92,-.41),Vector3(.02,.07,.62))
	tube(Vector3(1.80,2.34,-.42),Vector3(1.80,LID,-.42),.13,.13,"fs_steel")
	town.actor("fryman_fry",Vector3(1.66,.02,-1.02),0.,.0)
	town.actor("madam_sell",Vector3(.62,.02,-.76),0.,.0)
	town.actor("pupil_buy",Vector3(.62,0,.50),PI,.0)
	# 안쪽 진열장: 비스듬한 유리와 세 쟁반
	slab("fs_tile",Vector3(.14,.0,-2.62),Vector3(.44,.62,2.10))
	slab("fs_blue",Vector3(-.09,.02,-2.62),Vector3(.02,.14,2.12))
	slab("fs_white",Vector3(.14,.62,-2.62),Vector3(.46,.03,2.12))
	slab("fs_steel",Vector3(.20,1.12,-2.62),Vector3(.34,.03,2.14))
	for z: float in [-1.57,-2.62,-3.67]:
		bar(Vector3(-.08,.65,z),Vector3(.04,1.13,z),.022,"fs_steel")
		bar(Vector3(.35,.65,z),Vector3(.35,1.12,z),.022,"fs_steel")
	for i in 5:
		tray_(Vector3(.10,.66,-1.80-i*.41),-PI*.5,Vector2(.38,.32),["fs_beef","fs_lean","fs_pork","fs_beef","fs_pork"][i],8,[3,2,5,4,5][i])
	town.lamp(Vector3(.06,1.06,-2.1),"ffeede",.12,1.2)
	town.lamp(Vector3(.06,1.06,-3.2),"ffeede",.12,1.2)
	# 바늘 저울과 종이
	slab("fs_steel",Vector3(.20,1.15,-3.36),Vector3(.24,.05,.22))
	bar(Vector3(.24,1.19,-3.36),Vector3(.24,1.32,-3.36),.05,"fs_steel")
	once("fs_dial",Vector3(.10,1.60,-3.50),Vector3.BACK,Vector3.DOWN,Vector2(.28,.28))
	lathe("fs_steel",Vector3(.20,1.62,-3.36),[[0.,.04],[.01,.14],[.03,.15],[.031,.14]])
	for i in 4:
		block("fs_paper",Vector3(.10,1.15+i*.006,-1.86+i*.012),Vector3.RIGHT,Vector3.BACK,Vector3(.22,.005,.26))
	tube(Vector3(.22,1.26,-2.36),Vector3(.22,1.26,-2.02),.055,.055,"fs_paper","fs_white",12)
	for z: float in [-2.36,-2.02]:
		bar(Vector3(.22,1.15,z),Vector3(.22,1.28,z),.02,"fs_iron")
	# 도마에서 고기를 저민다
	lathe("fs_wood",Vector3(.86,.0,-2.70),[[0.,.05],[.02,.05],[.55,.05],[.56,.34],[.90,.35],[.92,.34],[.921,.002]])
	for i in 4:
		var a := TAU*i/4.+.6
		bar(Vector3(.86+cos(a)*.24,0,-2.70+sin(a)*.24),Vector3(.86+cos(a)*.24,.58,-2.70+sin(a)*.24),.06,"fs_dark")
	block("fs_beef",Vector3(.70,.922,-2.86),Vector3.RIGHT,Vector3.BACK,Vector3(.26,.12,.18))
	for i in 5:
		once("fs_beef",Vector3(.62+i*.018,.925+i*.004,-2.62+i*.012),Vector3.RIGHT,Vector3.BACK,Vector2(.18,.12))
	town.actor("carver_carve",Vector3(1.18,.02,-2.74),-PI*.5,.0)
	town.actor("wife_pick",Vector3(-.44,.02,-2.30),PI*.5,.1)
	# 갈고리와 칼, 부위 그림
	bar(Vector3(x-.10,2.06,-3.9),Vector3(x-.10,2.06,-1.5),.022,"fs_steel")
	for i in 7:
		var z := -3.8+i*.20
		bar(Vector3(x-.10,2.05,z),Vector3(x-.10,1.96,z),.010,"fs_steel")
		if i<4:
			slab("fs_steel",Vector3(x-.10,1.62-.03*i,z),Vector3(.006,.24+.03*i,.045+.01*i))
			slab("fs_dark",Vector3(x-.10,1.86,z),Vector3(.018,.11,.028))
		else:
			lathe("fs_steel",Vector3(x-.10,1.70,z),[[0.,.01],[.02,.05],[.05,.06],[.052,.05]])
			bar(Vector3(x-.10,1.74,z),Vector3(x-.10,1.97,z),.008,"fs_steel")
	once("fs_chart",Vector3(x-.02,1.92,-2.36),Vector3.BACK,Vector3.DOWN,Vector2(1.10,.76))
	slab("fs_steel",Vector3(x-.26,.86,-2.6),Vector3(.50,.03,2.3))
	slab("fs_white",Vector3(x-.24,.0,-2.6),Vector3(.44,.86,2.2))
	# 고기 가는 기계
	lathe("fs_iron",Vector3(2.12,.89,-3.24),[[0.,.09],[.04,.09],[.06,.05],[.18,.06],[.20,.10],[.32,.11],[.34,.09],[.44,.05],[.46,.13],[.50,.15],[.505,.13]])
	tube(Vector3(2.10,1.15,-3.24),Vector3(1.90,1.15,-3.24),.075,.085,"fs_steel","fs_iron")
	tray_(Vector3(1.98,.89,-1.90),-PI*.5,Vector2(.40,.28),"fs_pork",7,-1)
	# 나무 냉장고
	wall("fs_dark",Vector2(-1.58,ICE),Vector2(x,ICE),0.,LID,[[.38,1.12,1.18,2.02],[1.66,2.40,1.18,2.02]])
	for u: float in [-1.35,-.07]:
		once("fs_icebox",Vector3(u,2.24,ICE+.05),Vector3.RIGHT,Vector3.DOWN,Vector2(1.06,2.18))
		pane(Vector3(u+.18,2.03,ICE+.02),Vector3.RIGHT,Vector2(.70,.86),floors.back())
	once("fs_icebox",Vector3(1.21,2.24,ICE+.05),Vector3.RIGHT,Vector3.DOWN,Vector2(1.06,2.18))
	slab("fs_dark",Vector3(1.74,1.10,ICE+.02),Vector3(.72,.98,.03))
	slab("fs_brass",Vector3(.42,2.30,ICE+.05),Vector3(3.90,.05,.05))
	deck("fs_tile",-1.55,x,BACK,ICE-.02,2.60)
	wall("fs_tile",Vector2(-1.55,-5.7),Vector2(x,-5.7),0.,2.6)
	wall("fs_tile",Vector2(-1.55,ICE),Vector2(-1.55,-5.7),0.,2.6)
	wall("fs_tile",Vector2(x,-5.7),Vector2(x,ICE),0.,2.6)
	for i in 6:
		hung_.append(piece(Vector3(-1.10+i*.50,2.42,-4.98-.14*(i%2)),.5-i*.2,func() -> void:
			bar(Vector3.ZERO,Vector3(0,-.18,0),.014,"fs_steel")
			once("fs_side",Vector3(-.28,-.14,.05),Vector3.RIGHT,Vector3.DOWN,Vector2(.56,1.36))
			once("fs_side",Vector3(.28,-.14,-.05),Vector3.LEFT,Vector3.DOWN,Vector2(.56,1.36))))
	bar(Vector3(-1.5,2.44,-5.0),Vector3(x,2.44,-5.0),.03,"fs_steel")
	town.lamp(Vector3(-.7,2.3,-4.6),"e2ecf0",1.1,2.4)
	town.lamp(Vector3(.6,2.3,-4.6),"e2ecf0",1.0,2.4)
	# 계단과 옆벽
	for i in 12:
		var z := -2.12-i*.2565
		var y := (i+1)*F2/12.
		slab("fs_wood",Vector3(-2.0,y-.035,z-.13),Vector3(.82,.035,.29))
		slab("fs_dark",Vector3(-2.0,i*F2/12.,z-.014),Vector3(.80,F2/12.-.03,.018))
	wall("fs_tile",Vector2(-1.56,ICE),Vector2(-1.56,-2.12),0.,LID)
	wall("fs_tile",Vector2(-1.60,-2.12),Vector2(-1.60,-5.3),0.,LID)
	slab("fs_wood",Vector3(-1.58,0,-2.10),Vector3(.09,LID,.07))
	bar(Vector3(-1.66,.92,-2.12),Vector3(-1.66,F2+.80,-5.16),.045,"fs_wood")
	boxed("fs_plaque","fs_dark",Vector3(-2.0,2.10,-2.06),.04,0.,Vector2(.74,.48))
	for i in 3:
		once("fs_menu%d"%i,Vector3(-x+.02,1.86,-1.0-i*.24),Vector3.FORWARD,Vector3.DOWN,Vector2(.18,.62))
	once("fs_board",Vector3(-1.54,2.12,-3.30),Vector3.BACK,Vector3.DOWN,Vector2(.72,.96))
	lamp_(Vector3(.36,2.16,-1.72),LID,.75,3.,true)
	lamp_(Vector3(.36,2.16,-3.10),LID,.75,3.,true)
	lamp_(Vector3(1.40,2.14,-2.40),LID,.7,2.8)
	lamp_(Vector3(-1.90,2.12,-1.20),LID,.8,2.4)
	town.lamp(Vector3(-2.0,F2+1.2,-4.2),"ffce90",.8,3.)
	town.lamp(Vector3(.7,2.10,-.95),"ffd09a",.7,2.2)
	ray = beam(Vector3(-4.2,4.2,4.6),Vector3(-.4,.7,-2.4),12.,7.,ROOM,ROOM)

# ---- 위층: 스키야키
func hotpot(_node: Node3D) -> void:
	const Z := -.09
	var x := HALF
	deck("fs_plank",-1.60,x,BACK,Z,F2)
	deck("fs_plank",-x,-1.60,-2.10,Z,F2)
	deck("fs_plank",-x,-1.60,BACK,-5.18,F2)
	deck("fs_ceil",-x,x,BACK,Z,TOP)
	wall("fs_room",Vector2(-x,Z),Vector2(-x,BACK),F2-.2,TOP)
	wall("fs_room",Vector2(x,BACK),Vector2(x,Z),F2,TOP)
	wall("fs_room",Vector2(-x,BACK),Vector2(x,BACK),F2,TOP)
	wall("fs_room",Vector2(x,Z),Vector2(-x,Z),F2,TOP,[[.27,2.27,3.36,4.86],[2.57,4.57,3.36,4.86]])
	for k: Array in [[Vector2(-x+.02,Z),Vector2(-x+.02,BACK)],[Vector2(x-.02,BACK),Vector2(x-.02,Z)],[Vector2(-x,BACK+.02),Vector2(x,BACK+.02)]]:
		wall("fs_dark",k[0],k[1],F2,F2+.86)
	for s: float in [-1.,1.]:
		slab("fs_wood",Vector3(s*(x-.03),F2+.86,(Z+BACK)*.5),Vector3(.06,.05,6.2))
	slab("fs_wood",Vector3(0,F2+.86,BACK+.03),Vector3(x*2.,.05,.06))
	for z: float in [-1.35,-2.55,-3.75,-4.95]:
		slab("fs_dark",Vector3(0,TOP-.13,z),Vector3(x*2.,.13,.13))
	for q: float in [-1.60]:
		slab("fs_dark",Vector3(q,F2,-2.06),Vector3(.11,TOP-F2,.11))
		slab("fs_dark",Vector3(q,F2,-5.14),Vector3(.11,TOP-F2,.11))
	# 상 여덟
	var who := [
		[[1,1,"son_tend",0.],[1,0,"bride_laugh",.2],[0,1,"granpa_dip",0.],[0,0,"boy_dip",0.]],
		[[1,1,"chief_cheer",0.],[1,0,"clerk2_tend",.3],[0,1,"typist_cheer",0.],[0,0,"pal_laugh",.1]],
		[[1,1,"driver2_puff",0.],[1,0,"nurse_dip",.1],[0,1,"pal_dip",.4],[0,0,"son_tend",.5]],
		[[1,1,"granma_beat",0.],[1,0,"granpa_dip",.5],[0,1,"clerk2_tend",.7],[0,0,"driver2_call",0.]],
		[[1,1,"typist_chat",0.],[1,0,"chief_pour",.2],[0,1,"nurse_dip",.6],[0,0,"driver2_puff",.5]],
		[[1,1,"pal_laugh",.6],[1,0,"typist_chat",.5],[0,1,"son_tend",.2],[0,0,"bride_laugh",.7]],
		[[1,1,"clerk2_tend",.5],[0,1,"granma_elbow",.0],[1,0,"boy_dip",.5],[0,0,"nurse_dip",.4]],
		[[1,1,"driver2_call",.5],[0,1,"pal_dip",.0],[1,0,"bride_laugh",.45],[0,0,"chief_cheer",.5]]]
	for i in 8:
		board(Vector3([-.52,1.50][i%2],F2,-.74-(i/2)*1.18),who[i])
	town.actor("nakai_serve",Vector3(-.52,F2,-5.02),.0,.0)
	# 고기 접시가 올라오는 궤. 아래에서 줄을 당긴다
	slab("fs_dark",Vector3(1.75,F2,BACK+.24),Vector3(.96,.80,.44))
	for u: float in [1.31,2.19]:
		slab("fs_dark",Vector3(u,F2+.80,BACK+.24),Vector3(.08,1.10,.44))
	slab("fs_dark",Vector3(1.75,F2+1.52,BACK+.24),Vector3(.96,.60,.44))
	slab("fs_wood",Vector3(1.75,F2+.80,BACK+.26),Vector3(1.0,.04,.50))
	slab("fs_wood",Vector3(1.75,F2+1.50,BACK+.47),Vector3(1.0,.05,.04))
	once("fs_plaque",Vector3(1.45,F2+1.96,BACK+.475),Vector3.RIGHT,Vector3.DOWN,Vector2(.60,.39))
	lift = piece(Vector3(1.75,F2+.84,BACK+.26),0.,func() -> void:
		slab("fs_wood",Vector3.ZERO,Vector3(.74,.03,.34))
		slab("fs_wood",Vector3(0,.32,0),Vector3(.74,.02,.34))
		for s: float in [-1.,1.]:
			bar(Vector3(s*.35,0,0),Vector3(s*.35,.66,0),.022,"fs_wood")
			slab("fs_blue",Vector3(s*.17,.03,.02),Vector3(.30,.022,.21))
			once("fs_plate",Vector3(s*.17-.15,.054,-.085),Vector3.RIGHT,Vector3.BACK,Vector2(.30,.21))
			slab("fs_blue",Vector3(s*.17,.34,.02),Vector3(.30,.022,.21))
			once("fs_plate" if s<0. else "fs_greens",Vector3(s*.17-.15,.364,-.085),Vector3.RIGHT,Vector3.BACK,Vector2(.30,.21)))
	town.lamp(Vector3(1.75,F2+1.44,BACK+.44),"ffcf90",.6,1.3)
	for i in 6:
		once("fs_menu%d"%i,Vector3(-1.10+i*.24,F2+1.84,BACK+.03),Vector3.RIGHT,Vector3.DOWN,Vector2(.19,.65))
	once("fs_chart",Vector3(x-.02,F2+1.90,-3.4),Vector3.BACK,Vector3.DOWN,Vector2(.95,.66))
	for i in 6:
		once("fs_menu%d"%((i*5+1)%6),Vector3(x-.02,F2+1.84,-1.9+i*.23),Vector3.BACK,Vector3.DOWN,Vector2(.18,.62))
	# 계단 옆 난간, 앞쪽 구석의 술 상자와 밥통
	for i in 12:
		bar(Vector3(-1.60,F2,-2.30-i*.255),Vector3(-1.60,F2+.80,-2.30-i*.255),.024,"fs_wood")
	bar(Vector3(-1.60,F2+.80,-2.06),Vector3(-1.60,F2+.80,-5.14),.05,"fs_wood")
	bar(Vector3(-1.60,F2+.80,-2.06),Vector3(-x,F2+.80,-2.06),.05,"fs_wood")
	slab("fs_dark",Vector3(-2.16,F2,-1.10),Vector3(.44,.62,1.50))
	for i in 5:
		beer_(Vector3(-2.24+(i%2)*.12,F2+.62,-1.70+i*.13))
	lathe("fs_wood",Vector3(-2.16,F2+.62,-.78),[[0.,.15],[.20,.16],[.21,.17],[.24,.17],[.241,.002]])
	for i in 3:
		lathe("fs_white",Vector3(-2.18,F2+.62+i*.035,-.46),[[0.,.03],[.02,.055],[.045,.062],[.046,.05]])
	for i in 8:
		lamp_(Vector3([-.52,1.50][i%2],F2+1.60,-.74-(i/2)*1.18),TOP,.95 if i in [0,3,4,7] else .75,2.3,i in [3,4],"ffb468")
	town.lamp(Vector3(-2.0,F2+1.9,-3.4),"ffc888",.8,2.8)
	town.lamp(Vector3(-.6,F2+1.9,-5.7),"ffc888",.8,2.6)
	dusk = beam(Vector3(-4.6,F2+3.6,5.2),Vector3(-.2,F2+.7,-2.6),15.,8.,UP,UP)

# ---- 문. 안으로 열리는 외짝문
func entrance() -> void:
	gate = Node3D.new()
	gate.position = Vector3(PORCH[0],.03,-.06)
	add_child(gate)
	town.stage = gate
	town.bins = {}
	var s := Vector2(.93,2.30)
	once("fs_door",Vector3(0,s.y,.02),Vector3.RIGHT,Vector3.DOWN,s)
	once("fs_door",Vector3(s.x,s.y,-.02),Vector3.LEFT,Vector3.DOWN,s)
	for x: float in [0.,s.x]:
		slab("fs_wood",Vector3(x,0,0),Vector3(.012,s.y,.04))
	town.pack()
	for child in gate.get_children():
		child.layers = 4|ROOM
		child.set_instance_shader_parameter("fold",Vector4(0,0,1.2,-2.))
	pane(Vector3(.10,s.y-.10,0),Vector3.RIGHT,Vector2(s.x-.20,.86),gate)
	pane(Vector3(.10,s.y-1.02,0),Vector3.RIGHT,Vector2(s.x-.20,.56),gate)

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
	return near and p.z<.75 and p.z>BACK and absf(p.x)<2.5 and p.y<7.

func allows(p: Vector3) -> bool:
	if p.z<.12 and p.z>-.9 and gap<.8 and p.y<2.5:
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
		wanted = p.z>-1.5 and p.z<(1.6 if not wanted else 1.9) and absf(p.x+1.485)<(.9 if p.z>0. else 1.0) and p.y<2.5
	gap = move_toward(gap,1. if wanted else 0.,delta/1.0)
	settle()
	cloths[0].move(delta,p,Vector2(PORCH[0],PORCH[1]))
	var clock: float = town.clock
	var now: float = floorf(clock*15.)/15.
	for i in hung_.size():
		hung_[i].rotation.z = .010*sin(now*.7+i*2.1)
	# 기름에 뜬 고로케는 거품에 밀려 끄떡인다
	for i in fries.size():
		fries[i].position.y = .950+.004*sin(now*9.+i*1.7)
		fries[i].rotation.z = .10*sin(now*6.1+i*2.3)
	# 승강기: 올라와 머물렀다가 내려간다
	var t := fposmod(clock,TRIP)/TRIP
	var h := smoothstep(.06,.24,t)*(1.-smoothstep(.70,.86,t))
	lift.position.y = F2+.84-.74*(1.-h)
	ray.light_energy = 2.6*(1.+.04*sin(now*.5))
	dusk.light_energy = 1.3*(1.+.05*sin(now*.41))

func settle() -> void:
	gate.rotation.y = 1.5*ease_door(gap)
