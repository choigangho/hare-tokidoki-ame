extends "res://pixel/Shop.gd"
## 중고 카메라와 커피를 파는 霧屋. 폭 4m 의 벽돌 타일 집이다. 문을 열면 네 단 내려가 반지하 찻집이고, 그 뒤로 여섯 단 올라앉은 다락에 카메라가 있다.
## 두 층이 한 천장 아래 엇갈려 있어 어디에 서든 서로 보인다. 찻집에서는 길을 걷는 사람들의 발이 창으로 보인다.
## 길가 창에 놓인 큰 나무 사진기는 정말로 길을 비춘다. 뒤의 초점유리에 뒤집힌 상점가가 살아 움직인다(finder 가 찍고 lens.gdshader 가 뒤집는다).
## 다락 구석 암실에서는 접시 속 인화지에 상이 떠오른다.
## 이 노드의 +z 가 거리, +x 가 서쪽이다.
const LOT := [32.4,36.4,1]
const WALK := [Vector2(33.4,2.7),Vector2(33.4,5.0),Vector2(33.35,6.6),Vector2(33.75,6.65),Vector2(33.75,8.3),Vector2(33.2,8.4),Vector2(33.2,10.5),Vector2(34.8,10.5),Vector2(35.3,9.4),Vector2(33.75,9.4),Vector2(33.75,10.4),Vector2(33.2,10.4),Vector2(33.2,8.3),Vector2(33.75,8.1),Vector2(33.75,6.6),Vector2(33.35,6.5),Vector2(33.4,4.9),Vector2(33.4,2.6),Vector2(36.6,.4)]
const FILM := {"clock":3.,"take":[[0.,Vector3(37.6,1.60,-.60),Vector3(34.2,3.00,4.2)],[4.5,Vector3(35.0,1.60,1.10),Vector3(34.5,2.40,4.2)],[7.5,Vector3(33.5,1.60,2.30),Vector3(33.5,1.45,6.0)],[10.5,Vector3(33.4,1.60,4.75),Vector3(35.0,.80,7.6)],[13.5,Vector3(33.35,.95,6.10),Vector3(35.6,.40,7.2)],[17.,Vector3(33.75,.70,6.75),Vector3(35.9,.35,7.2)],[21.,Vector3(34.05,.70,6.70),Vector3(34.85,.98,4.6)],[25.5,Vector3(34.08,.72,6.45),Vector3(34.75,1.00,4.6)],[29.,Vector3(33.75,.70,7.20),Vector3(36.0,.60,8.0)],[31.,Vector3(33.66,.70,8.10),Vector3(34.6,1.20,10.2)],[33.,Vector3(33.20,.75,8.22),Vector3(33.2,1.80,10.6)],[36.,Vector3(33.2,2.15,10.45),Vector3(35.4,1.75,10.8)],[40.,Vector3(34.55,2.15,10.40),Vector3(36.0,1.50,10.9)],[44.,Vector3(34.9,2.15,10.30),Vector3(36.0,1.45,10.7)],[48.,Vector3(35.22,2.15,9.70),Vector3(34.3,1.40,9.8)],[52.,Vector3(34.85,2.15,9.35),Vector3(34.6,.60,5.0)],[57.,Vector3(34.2,2.15,9.35),Vector3(35.4,.30,5.6)]]}
const ROOM := 1024       # 장난감 가게와 같은 층. 서른 걸음 넘게 떨어졌다
const HALF := 1.88
const BACK := -7.05
const L1 := -.90         # 찻집 바닥
const L2 := .55          # 다락 바닥
const EDGE := -4.75      # 다락의 앞 끝
const TOP := 3.60
const PORCH := [.52,1.48]
const GLASS := Vector3(-.42,1.02,-.60)       # 초점유리의 가운데
const POT := Vector3(-1.02,.17,-2.92)        # 커피를 내리는 자리
const WAYS := [
	[-1.9,1.9,.6,.98,0.,0.,0],[.80,1.20,-1.18,.98,0.,0.,0],[.80,1.30,-2.20,-1.14,L1,0.,4],[.12,1.25,-2.62,-2.16,L1,L1,0],[.45,.85,-4.15,-2.16,L1,L1,0],[.45,1.40,-4.15,-3.85,L1,L1,0],
	[1.0,1.42,-5.70,-4.10,L2,L1,6],[-.75,1.42,-6.55,-5.66,L2,L2,0],[-1.15,-.62,-6.30,-5.0,L2,L2,0],[-1.15,.82,-5.35,-5.0,L2,L2,0],[.50,.82,-6.3,-5.0,L2,L2,0]]
var floors: Array[Node3D] = []
var door: Node3D
var ray: SpotLight3D
var hung_: Array[Node3D] = []
var clips_: Array[Node3D] = []
var finder: SubViewport
var glass_: MeshInstance3D
var print_: MeshInstance3D
var stream: MeshInstance3D
var red_: OmniLight3D
var dice := RandomNumberGenerator.new()

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "camera"
	own = true
	deep = -BACK
	position = at
	rotation.y = PI
	name = "camera"
	dice.seed = 28
	town.street.add_child(self)
	town.skin("floor").set_shader_parameter("pit_fog",Vector4(at.x-HALF,at.z+.12,at.x+HALF,at.z-EDGE))
	var kept: Dictionary = town.bins
	town.eye.cull_mask |= ROOM
	town.under.cull_mask |= ROOM
	storey(1,0.,front_)
	storey(ROOM,1.65,cafe_)
	storey(ROOM,1.55,loft_)
	big_camera()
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

func bar(a: Vector3,b: Vector3,w := .03,title := "kr_iron") -> void:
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

# 사진기 한 대. at 은 바닥 가운데, turned 는 렌즈가 보는 쪽(0이면 +z), long 은 렌즈 통의 길이
func snap(at: Vector3,turned: float,n: int,long := .045,s := 1.,tag := false) -> void:
	s *= .56
	var e: Vector2 = town.extent("kr_cam%d"%n)*s
	var b := Basis(Vector3.UP,turned)
	var t := (.17 if n==3 else .085)*s
	boxed("kr_cam%d"%n,"kr_iron",at,t,turned,e)
	town.face("kr_chrome",at-b.x*e.x*.49+b.z*t*.48+Vector3.UP*(e.y+.001),b.x,-b.z,Vector2(e.x*.98,t*.96))
	tube(at+b.x*e.x*.32+Vector3.UP*e.y,at+b.x*e.x*.32+Vector3.UP*(e.y+.010*s),.010*s,.010*s,"kr_chrome","kr_chrome",8)
	tube(at-b.x*e.x*.30+Vector3.UP*e.y,at-b.x*e.x*.30+Vector3.UP*(e.y+.008*s),.014*s,.014*s,"kr_chrome","kr_chrome",8)
	if n==3:
		var o := at+Vector3.UP*e.y*.31+b.z*t*.5
		tube(o,o+b.z*.02*s,.034*s,.032*s,"kr_barrel","kr_eye",10)
		slab("kr_iron",at+Vector3.UP*e.y,Vector3(e.x*.8,.035*s,.04))
	else:
		var cx: float = [7,6.6,7.3,0,6.2,7,5.4,6.5][n]/32.*s-e.x*.5
		var o: Vector3 = at+b.x*cx+Vector3.UP*(e.y-[4.6,5.,5.,0,4.2,5.2,4.2,5.4][n]/32.*s)+b.z*t*.5
		tube(o,o+b.z*long*.55,.042*s,.040*s,"kr_barrel","",10)
		tube(o+b.z*long*.55,o+b.z*long,.036*s,.038*s,"kr_barrel","kr_eye",10)
	if tag:
		once("kr_tag",at+b.x*(e.x*.18)+b.z*(t*.5+.05)+Vector3.UP*.055,b.x,Vector3.DOWN,Vector2(.085,.055))

func mug(at: Vector3,n: int,s := 1.) -> void:
	lathe("kr_white",at,[[0.,.030*s],[.004,.062*s],[.010,.066*s],[.008,.04*s]])
	lathe("kr_cup%d"%n,at+Vector3.UP*.010,[[0.,.022*s],[.012*s,.032*s],[.055*s,.040*s],[.055*s,.036*s],[.046*s,.034*s]])
	lathe("kr_dark",at+Vector3.UP*(.010+.044*s),[[0.,.035*s],[.001,.002]])
	tube(at+Vector3(.040*s,.028,0),at+Vector3(.058*s,.036,0),.005,.005,"kr_cup%d"%n,"",6)

func light_(at: Vector3,energy: float,reach: float,shadow := false,top := TOP) -> void:
	slab("kr_iron",at+Vector3.UP*.28,Vector3(.012,top-at.y-.28,.012))
	town.loose("kr_lamp",at)
	town.lamp(at-Vector3.UP*.03,"ffc478",energy,reach,shadow)

# ---- 거리에서 보이는 겉
func front_(_node: Node3D) -> void:
	# 벽돌 타일의 아랫도리와 안개빛 회벽, 두 층 높이의 유리
	wall("kr_brick",Vector2(-2,0),Vector2(.46,0),0.,2.62,[[.18,2.28,.44,2.40]])
	wall("kr_brick",Vector2(.46,0),Vector2(2,0),0.,2.62,[[.0,1.08,0.,2.36]])
	wall("kr_stucco",Vector2(-2,0),Vector2(2,0),2.62,6.10,[[.62,2.17,2.95,4.95]])
	for i in 2:
		once("kr_high",Vector3(-1.38+i*.775,4.95,-.05),Vector3.RIGHT,Vector3.DOWN,Vector2(.775,2.0))
	for x: float in [-1.40,.19]:
		slab("kr_dark",Vector3(x,2.92,.02),Vector3(.07,2.06,.12))
	slab("kr_dark",Vector3(-.605,2.90,.05),Vector3(1.75,.06,.16))
	slab("kr_dark",Vector3(-.605,4.94,.03),Vector3(1.66,.06,.12))
	# 길가 창틀과 문틀
	slab("kr_dark",Vector3(-.77,.40,.04),Vector3(2.22,.06,.20))
	slab("kr_dark",Vector3(-.77,2.38,.02),Vector3(2.16,.06,.12))
	for x: float in [-1.80,.27]:
		slab("kr_dark",Vector3(x,.44,.01),Vector3(.06,1.96,.10))
	for x: float in [.49,1.51]:
		slab("kr_dark",Vector3(x,0,.0),Vector3(.07,2.38,.12))
	slab("kr_dark",Vector3(1.0,2.34,.0),Vector3(1.09,.08,.12))
	slab("kr_stucco",Vector3(1.0,-.02,.10),Vector3(1.16,.07,.36))
	# 청록 기와 차양
	sheet_("kr_tin",Vector3(-2.05,2.60,.66),Vector3(2.05,2.60,.66),Vector3(2.05,3.0,.0),Vector3(-2.05,3.0,.0))
	sheet_("kr_dark",Vector3(2.05,2.56,.66),Vector3(-2.05,2.56,.66),Vector3(-2.05,2.94,.0),Vector3(2.05,2.94,.0))
	slab("kr_dark",Vector3(0,2.53,.63),Vector3(4.12,.07,.05))
	# 간판: 나무 현판과 렌즈
	town.crate("kr_name","kr_dark",Vector3(1.12,3.10,.34),.06,0.,false)
	tube(Vector3(-1.72,3.62,.44),Vector3(-1.72,3.62,.62),.33,.36,"kr_barrel","kr_lens",20)
	tube(Vector3(-1.72,3.62,.56),Vector3(-1.72,3.62,.60),.385,.385,"kr_brass","",20)
	bar(Vector3(-1.72,3.62,.0),Vector3(-1.72,3.62,.46),.05,"kr_iron")
	# 지붕 끝과 옆으로 난 굴뚝
	slab("kr_dark",Vector3(0,6.08,-.10),Vector3(4.05,.12,.34))
	for k in 5:
		slab("kr_iron",Vector3(1.66,3.75+k*.46,.09),Vector3(.13,.44,.13))
		slab("kr_iron",Vector3(1.66,4.16+k*.46,.09),Vector3(.155,.03,.155))
	# 문 앞의 화분과 칠판
	town.loose("plant1",Vector3(-1.62,0,.36)).scale = Vector3.ONE*.8
	town.crate("kr_menu","kr_dark",Vector3(1.74,.02,.40),.05,-.30,false)
	town.lamp(Vector3(.95,2.42,.5),"ffcf90",.9,2.6)
	town.lamp(Vector3(-1.0,2.3,.45),"ffcf90",.6,2.2)

# ---- 반지하 찻집
func cafe_(_node: Node3D) -> void:
	const Z := -.09
	var x := HALF
	# 문간의 디딤판과 네 단
	deck("kr_wood",.36,x,-1.16,.0,.012)
	for i in 4:
		var y := -.225*(i+1)
		slab("kr_wood",Vector3(1.05,y-.02,-1.16-(i+.5)*.26),Vector3(.98,.03,.28))
		slab("kr_dark",Vector3(1.05,y-.01,-1.155-i*.26),Vector3(.96,.225,.02))
	slab("kr_dark",Vector3(.53,L1,-1.62),Vector3(.05,1.0,1.10))
	bar(Vector3(.53,.86,-1.12),Vector3(.53,-.02,-2.16),.030,"kr_brass")
	bar(Vector3(.53,.0,-1.12),Vector3(.53,.86,-1.12),.030,"kr_brass")
	bar(Vector3(.53,L1,-2.16),Vector3(.53,-.02,-2.16),.030,"kr_brass")
	deck("kr_floor",-x,x,EDGE,Z,L1)
	wall("kr_dark",Vector2(-x,Z),Vector2(-x,EDGE),L1,.12)
	wall("kr_wall",Vector2(-x,Z),Vector2(-x,EDGE),.12,TOP)
	wall("kr_dark",Vector2(x,EDGE),Vector2(x,Z),L1,.12)
	wall("kr_wall",Vector2(x,EDGE),Vector2(x,Z),.12,TOP)
	wall("kr_dark",Vector2(x,Z),Vector2(-x,Z),L1,.0)
	wall("kr_wall",Vector2(x,Z),Vector2(.44,Z),0.,2.64,[[.40,1.36,0.,2.36]])
	wall("kr_wall",Vector2(.44,Z),Vector2(-x,Z),0.,2.64,[[.16,2.26,.44,2.40]])
	wall("kr_wall",Vector2(x,Z),Vector2(-x,Z),2.64,TOP+.9,[[1.71,3.26,2.95,4.95]])
	town.face("kr_ceil",Vector3(-x,TOP,-7.05),Vector3.RIGHT,Vector3.BACK,Vector2(x*2.,5.9))
	sheet_("kr_ceil",Vector3(x,TOP+.85,Z),Vector3(-x,TOP+.85,Z),Vector3(-x,TOP,-1.15),Vector3(x,TOP,-1.15))
	for side_: float in [-1.,1.]:
		wall("kr_wall",Vector2(side_*x,Z if side_<0. else -1.2),Vector2(side_*x,-1.2 if side_<0. else Z),TOP,TOP+.9)
		slab("kr_dark",Vector3(side_*(x-.01),.10,-2.4),Vector3(.05,.06,4.7))
	for z: float in [-1.9,-3.35,-4.80]:
		slab("kr_dark",Vector3(0,TOP-.18,z),Vector3(x*2.,.18,.16))
	# 다락 밑의 앞면: 원두 자루와 서랍
	wall("kr_dark",Vector2(-x,EDGE),Vector2(.95,EDGE),L1,L2-.02)
	for i in 3:
		for j in 2:
			slab("kr_drawer",Vector3(-.06+(i-1)*.78,L1+.12+j*.50,EDGE+.02),Vector3(.74,.44,.03))
	window_()
	counter()
	showcase()
	# 길가 창 앞의 두 사람 자리
	light_(Vector3(-.98,1.28,-2.35),1.2,3.4,true)
	light_(Vector3(-.98,1.28,-3.75),1.05,3.4)
	light_(Vector3(.95,1.60,-3.10),1.0,3.4,true)
	ray = beam(Vector3(6.4,6.6,3.1),Vector3(-1.2,.55,-2.75),11.,8.5,ROOM,ROOM)
	town.lamp(Vector3(-.4,1.7,-.7),"f0b890",.45,2.2)

# 길가 창의 선반. 큰 사진기 곁에 렌즈와 상자를 두었다
func window_() -> void:
	slab("kr_wood",Vector3(-.77,.36,-.52),Vector3(2.20,.05,.86))
	slab("kr_dark",Vector3(-.77,L1,-.92),Vector3(2.20,1.26,.05))
	for k: Array in [[-1.66,-.30,0,.2,.05],[-1.38,-.26,5,-.1,.09],[-1.12,-.32,1,.1,.04],[-1.60,-.60,3,2.9,.04],[-1.30,-.72,2,2.7,.05],[-1.02,-.66,6,2.9,.04],[.10,-.30,7,-.3,.05],[-.02,-.30,3,-.1,.03]]:
		snap(Vector3(k[0],.41,k[1]),k[3],k[2],k[4],1.05,k[1]>-.5)
	for i in 4:
		tube(Vector3(.02+(i%2)*.11,.41,-.58-(i/2)*.12),Vector3(.02+(i%2)*.11,.50+.03*(i%3),-.58-(i/2)*.12),.042,.046,"kr_barrel","kr_eye",10)

# 카운터와 그 뒤. 넬 드립을 내리는 주인
func counter() -> void:
	var z0 := -1.55
	var l := 2.95
	slab("kr_dark",Vector3(-.98,L1,z0-l*.5),Vector3(.42,.98,l))
	slab("kr_wood",Vector3(-.98,L1+.98,z0-l*.5),Vector3(.62,.055,l+.10))
	for i in 5:
		slab("kr_wood",Vector3(-.76,L1+.10,z0-.32-i*.58),Vector3(.02,.80,.50))
	bar(Vector3(-.62,L1+.20,z0),Vector3(-.62,L1+.20,z0-l),.035,"kr_brass")
	for i in 4:
		var c := Vector3(-.40,L1,-1.95-i*.68)
		lathe("kr_brass",c,[[0.,.15],[.02,.15],[.03,.03],[.54,.025]])
		lathe("kr_velvet",c+Vector3.UP*.54,[[0.,.14],[.01,.165],[.055,.165],[.075,.13],[.08,.01]])
	# 카운터 위: 드리퍼, 잔, 계산대, 설탕, 필름 상자
	lathe("kr_iron",POT+Vector3(0,-.035,0),[[0.,.085],[.012,.085],[.013,.002]])
	lathe("kr_white",POT+Vector3(0,-.02,0),[[0.,.055],[.02,.068],[.09,.066],[.12,.035],[.125,.034]])
	lathe("kr_dark",POT+Vector3(0,-.012,0),[[0.,.058],[.05,.066],[.051,.004]])
	bar(POT+Vector3(-.09,-.03,-.06),POT+Vector3(-.09,.24,-.06),.012,"kr_brass")
	lathe("kr_white",POT+Vector3(0,.13,0),[[0.,.012],[.07,.058],[.10,.066],[.10,.060],[.075,.050]])
	lathe("kr_dark",POT+Vector3(0,.195,0),[[0.,.050],[.012,.02],[.013,.002]])
	boxed("kr_till","kr_wall",Vector3(-1.02,.135,-1.86),.26,PI*.5,Vector2(.36,.23))
	slab("kr_wall",Vector3(-1.08,.365,-1.86),Vector3(.12,.07,.28))
	mug(Vector3(-.82,.135,-2.62),1)
	mug(Vector3(-.80,.135,-3.98),0)
	mug(Vector3(-1.12,.135,-3.30),2)
	for i in 3:
		lathe("kr_white",Vector3(-1.10+(i%2)*.10,.135,-4.22-i*.07),[[0.,.03],[.07,.032],[.075,.02],[.09,.02],[.091,.002]])
	boxed("kr_film","kr_white",Vector3(-1.08,.135,-2.28),.12,PI*.5,Vector2(.26,.21))
	snap(Vector3(-.84,.135,-3.36),1.2,4,.05,1.05)
	# 뒷선반: 잔과 원두 병
	slab("kr_wood",Vector3(-1.72,L1+.82,z0-l*.5),Vector3(.30,.05,l))
	slab("kr_dark",Vector3(-1.72,L1,z0-l*.5),Vector3(.28,.82,l))
	for y: float in [.72,1.12,1.52]:
		slab("kr_wood",Vector3(-1.76,y,-3.05),Vector3(.22,.03,2.7))
		for i in 13:
			var z := -1.82-i*.205
			if y<1.0:
				lathe("kr_beans",Vector3(-1.76,y+.03,z),[[0.,.062],[.02,.068],[.15,.068],[.17,.055],[.19,.055],[.195,.004]])
			elif (i*5+int(y*10.))%7!=2:
				mug(Vector3(-1.76,y+.03,z),(i*3+int(y*9.))%4,1.1)
	for z: float in [-1.74,-3.05,-4.36]:
		slab("kr_dark",Vector3(-1.76,.0,z),Vector3(.20,1.86,.035))
	once("kr_menu",Vector3(-x_(),2.86,-1.30),Vector3.FORWARD,Vector3.DOWN,Vector2(.72,.94))
	once("kr_photo1",Vector3(-x_(),2.30,-2.62),Vector3.FORWARD,Vector3.DOWN,Vector2(.74,.54))
	once("kr_photo3",Vector3(-x_(),2.34,-3.60),Vector3.FORWARD,Vector3.DOWN,Vector2(.62,.44))
	lathe("kr_chrome",Vector3(-1.70,L1+.87,-3.62),[[0.,.09],[.10,.10],[.16,.07],[.17,.02],[.20,.015],[.201,.002]])
	town.actor("fogman_drip",Vector3(-1.42,L1,-2.80),PI*.5,.0)
	town.actor("lensman_peer",Vector3(-.40,L1,-3.99),-PI*.62,.0)
	stream = quiet(piece(POT+Vector3(-.02,.20,0),0.,func() -> void: bar(Vector3.ZERO,Vector3(-.03,.12,.0),.004,"kr_brass"))).get_child(0)
	steam(POT+Vector3(0,.46,0),Vector2(.30,.52),.30,3.,"f0e2c6")

func x_() -> float: return HALF-.015

# 서쪽 벽의 유리 진열장
func showcase() -> void:
	slab("kr_dark",Vector3(1.66,L1,-3.05),Vector3(.40,.52,1.55))
	slab("kr_dark",Vector3(1.66,1.30,-3.05),Vector3(.42,.07,1.60))
	for z: float in [-2.27,-3.83]:
		slab("kr_dark",Vector3(1.66,L1+.52,z),Vector3(.40,1.70,.04))
	slab("kr_dark",Vector3(1.48,L1+.52,-3.05),Vector3(.03,1.70,.03))
	for j in 4:
		var y := L1+.54+j*.42
		slab("kr_wood",Vector3(1.68,y-.02,-3.05),Vector3(.34,.022,1.5))
		for i in 7:
			snap(Vector3(1.62+.03*(i%2),y,-2.40-i*.215),-PI*.5+dice.randf_range(-.12,.12),(i*3+j*5)%8,dice.randf_range(.035,.10),1.,i%2==0)
	town.lamp(Vector3(1.44,1.16,-3.05),"ffd9a0",.55,1.6)
	for k: Array in [["kr_photo0",2.14,-2.44,.62],["kr_photo2",2.24,-3.16,.46],["kr_photo4",2.10,-3.72,.44]]:
		var e: Vector2 = town.extent(k[0])
		once(k[0],Vector3(x_(),k[1],k[2]-k[3]*.5),Vector3.BACK,Vector3.DOWN,Vector2(k[3],k[3]*e.y/e.x))

# ---- 다락
func loft_(_node: Node3D) -> void:
	var x := HALF
	deck("kr_wood",-x,.98,BACK,EDGE,L2)
	deck("kr_wood",.98,x,BACK,-5.70,L2)
	slab("kr_dark",Vector3(-.45,L2-.16,EDGE+.02),Vector3(2.86,.16,.06))
	wall("kr_wall",Vector2(-x,EDGE),Vector2(-x,BACK),L1,TOP)
	wall("kr_wall",Vector2(x,BACK),Vector2(x,EDGE),L1,TOP)
	wall("kr_cream",Vector2(-x,BACK),Vector2(x,BACK),L2,TOP)
	# 오르는 여섯 단
	for i in 6:
		var y := L1+(L2-L1)/6.*(i+1)
		var z := -4.10-i*.267
		slab("kr_wood",Vector3(1.42,y-.035,z-.133),Vector3(.88,.035,.29))
		slab("kr_dark",Vector3(1.42,y-.24,z-.01),Vector3(.86,.21,.02))
	bar(Vector3(.96,L1,-4.08),Vector3(.96,.02,-4.08),.030,"kr_brass")
	bar(Vector3(.96,.02,-4.08),Vector3(.96,L2+.88,-5.68),.030,"kr_brass")
	# 난간
	for i in 9:
		bar(Vector3(-1.84+i*.35,L2,EDGE+.03),Vector3(-1.84+i*.35,L2+.86,EDGE+.03),.022,"kr_brass")
	bar(Vector3(-1.88,L2+.87,EDGE+.03),Vector3(.98,L2+.87,EDGE+.03),.055,"kr_wood")
	bar(Vector3(.96,L2,EDGE+.03),Vector3(.96,L2+.92,EDGE+.03),.030,"kr_brass")
	bar(Vector3(.96,L2+.87,EDGE+.03),Vector3(.96,L2+.87,-5.68),.030,"kr_brass")
	# 뒷벽을 메운 카메라 칸
	slab("kr_dark",Vector3(.42,L2,BACK+.19),Vector3(2.84,.40,.36))
	for i in 4:
		slab("kr_drawer",Vector3(-.62+i*.70,L2+.05,BACK+.38),Vector3(.66,.30,.02))
	for j in 7:
		var y := L2+.42+j*.30
		slab("kr_wood",Vector3(.42,y-.022,BACK+.17),Vector3(2.80,.022,.30))
		for i in 11:
			if j==6 or (i*7+j*4)%13==5:
				continue
			snap(Vector3(-.80+i*.248,y,BACK+.18),dice.randf_range(-.14,.14),(i*5+j*3+i/4)%8,dice.randf_range(.035,.13),1.02,(i+j)%3==0)
	for i in 5:
		slab("kr_dark",Vector3(-.98+i*.70,L2+.40,BACK+.17),Vector3(.030,1.84,.30))
	for k: Array in [[-.60,"kr_photo0"],[.30,"kr_photo3"],[1.20,"kr_photo1"]]:
		once(k[1],Vector3(k[0]-.27,L2+2.80,BACK+.02),Vector3.RIGHT,Vector3.DOWN,Vector2(.58,.44))
	# 빛 상자를 얹은 상과 걸상
	table_()
	darkroom()
	light_(Vector3(-.05,L2+1.60,-5.55),.95,3.0,true)
	light_(Vector3(1.15,L2+1.75,-6.35),.75,2.6)

func table_() -> void:
	var c := Vector3(-.09,L2,-5.62)
	slab("kr_wood",c+Vector3(0,.68,0),Vector3(.86,.045,.42))
	for x: float in [-.38,.38]:
		for z: float in [-.16,.16]:
			slab("kr_dark",c+Vector3(x,0,z),Vector3(.045,.68,.045))
	slab("kr_iron",c+Vector3(-.12,.725,.02),Vector3(.46,.05,.32))
	once("kr_table",c+Vector3(-.33,.777,-.12),Vector3.RIGHT,Vector3.BACK,Vector2(.42,.28))
	tube(c+Vector3(.02,.778,.06),c+Vector3(.02,.82,.06),.03,.034,"kr_barrel","kr_eye",10)
	snap(c+Vector3(.30,.725,-.04),.5,0,.09,1.1)
	town.lamp(c+Vector3(-.12,.95,.02),"ffe6b0",.45,1.2)

# 다락 구석의 암실. 붉은 등 아래 접시 셋
func darkroom() -> void:
	var x := -HALF
	var z := -5.72
	wall("kr_dark",Vector2(x,z),Vector2(-1.02,z),L2,L2+2.1)
	wall("kr_dark",Vector2(-1.02,z-.02),Vector2(x,z-.02),L2,L2+2.1)
	wall("kr_dark",Vector2(-1.02,-6.92),Vector2(-1.02,BACK),L2,L2+2.1)
	slab("kr_dark",Vector3(-1.02,L2+2.02,-6.38),Vector3(.06,.10,1.34))
	town.face("kr_dark",Vector3(x,L2+2.10,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(.88,1.35))
	hung_.append(piece(Vector3(-1.00,L2+2.02,-5.90),0.,func() -> void:      # 한쪽으로 걷어 둔 두꺼운 휘장
		for i in 5:
			var a := Vector3((.03 if i%2 else -.03),0,-i*.05)
			var b := Vector3((-.03 if i%2 else .03),0,-(i+1)*.05)
			sheet_("kr_velvet",a+Vector3.DOWN*1.9,b+Vector3.DOWN*1.9,b,a)))
	slab("kr_wood",Vector3(-1.66,L2+.82,-6.40),Vector3(.42,.04,1.28))
	slab("kr_dark",Vector3(-1.70,L2,-6.40),Vector3(.34,.82,1.24))
	for i in 3:
		var c := Vector3(-1.62,L2+.862,-6.02-i*.40)
		slab("kr_white",c,Vector3(.32,.012,.34))
		for s: float in [-1.,1.]:
			slab("kr_white",c+Vector3(s*.155,0,0),Vector3(.012,.05,.34))
			slab("kr_white",c+Vector3(0,0,s*.165),Vector3(.32,.05,.012))
		slab("kr_velvet",c+Vector3(0,.012,0),Vector3(.30,.016,.32))
	for i in 5:
		lathe("kr_beans" if i%2 else "kr_iron",Vector3(-1.78,L2+1.42,-5.92-i*.20),[[0.,.05],[.02,.055],[.16,.055],[.19,.02],[.22,.02],[.221,.002]])
	slab("kr_wood",Vector3(-1.78,L2+1.39,-6.36),Vector3(.18,.03,1.2))
	town.actor("soaker_tray",Vector3(-1.20,L2,-6.42),-PI*.5,.0)
	red_ = town.lamp(Vector3(-1.45,L2+1.72,-6.30),"ff2a18",1.5,1.8)
	red_.light_color = Color("ff3018")
	tube(Vector3(-1.45,L2+2.08,-6.30),Vector3(-1.45,L2+1.84,-6.30),.02,.055,"kr_iron","kr_velvet",10)
	# 접시 속에서 떠오르는 인화지
	print_ = piece(Vector3(-1.62,L2+.893,-6.42),0.,func() -> void:
		once("kr_dev0",Vector3(.10,0,-.13),Vector3.BACK,Vector3.LEFT,Vector2(.26,.20))).get_child(0)
	# 빨랫줄에 집어 둔 사진. 다락을 가로지른다
	bar(Vector3(-1.02,L2+1.98,-5.30),Vector3(.96,L2+1.98,-5.10),.006,"kr_white")
	for i in 7:
		clips_.append(piece(Vector3(-.80+i*.25,L2+1.98,-5.28+i*.025),dice.randf_range(-.14,.14),func() -> void:
			slab("kr_wood",Vector3(0,-.03,0),Vector3(.014,.05,.016))
			once("kr_print%d"%(i%5),Vector3(-.075,-.02,.004),Vector3.RIGHT,Vector3.DOWN,Vector2(.15,.19))
			once("kr_white",Vector3(.075,-.02,-.004),Vector3.LEFT,Vector3.DOWN,Vector2(.15,.19))))

# ---- 길을 비추는 큰 나무 사진기. 렌즈는 거리를, 초점유리는 찻집을 본다
func big_camera() -> void:
	var g := GLASS
	storey(ROOM,1.65,func(_node: Node3D) -> void:
		for s: float in [-1.,1.]:      # 세 발 가운데 둘은 앞, 하나는 뒤
			bar(Vector3(g.x+s*.20,.41,g.z+.42),Vector3(g.x+s*.05,g.y-.20,g.z+.20),.030,"kr_wood")
		bar(Vector3(g.x,.41,g.z-.16),Vector3(g.x,g.y-.20,g.z+.14),.030,"kr_wood")
		slab("kr_wood",Vector3(g.x,g.y-.215,g.z+.17),Vector3(.30,.03,.44))
		for k in [0,1]:
			var z: float = [g.z-.005,g.z+.34][k]
			var r: Vector2 = [Vector2(.20,.165),Vector2(.13,.13)][k]
			for s: float in [-1.,1.]:
				slab("kr_wood",Vector3(g.x+s*r.x,g.y-r.y-.02,z+.02),Vector3(.035,r.y*2.+.04,.05))
				slab("kr_wood",Vector3(g.x,g.y+s*r.y-.0175,z+.02),Vector3(r.x*2.,.035,.05))
				bar(Vector3(g.x+s*r.x,g.y+r.y+.005,z+.045),Vector3(g.x+s*r.x,g.y+r.y+.03,z+.045),.022,"kr_brass")
		# 주름상자
		for i in 7:
			var a := float(i)/7.
			var b := float(i+1)/7.
			var wa := lerpf(.185,.115,a)+(.012 if i%2 else -.008)
			var wb := lerpf(.185,.115,b)+(-.008 if i%2 else .012)
			var ha := wa*.86
			var hb := wb*.86
			var za := lerpf(g.z+.05,g.z+.33,a)
			var zb := lerpf(g.z+.05,g.z+.33,b)
			var p := [Vector3(-wa,-ha,za),Vector3(wa,-ha,za),Vector3(wa,ha,za),Vector3(-wa,ha,za)]
			var q := [Vector3(-wb,-hb,zb),Vector3(wb,-hb,zb),Vector3(wb,hb,zb),Vector3(-wb,hb,zb)]
			for k in 4:
				var m := (k+1)%4
				var o := Vector3(g.x,g.y,0)
				sheet_("kr_velvet",o+q[k],o+q[m],o+p[m],o+p[k])
		slab("kr_iron",Vector3(g.x,g.y-.115,g.z+.36),Vector3(.23,.23,.02))
		tube(Vector3(g.x,g.y,g.z+.37),Vector3(g.x,g.y,g.z+.46),.062,.066,"kr_brass","kr_eye",16)
		# 어깨에 걸쳐 둔 검은 보
		sheet_("kr_iron",Vector3(g.x-.21,g.y+.20,g.z+.16),Vector3(g.x+.21,g.y+.20,g.z+.16),Vector3(g.x+.20,g.y+.205,g.z-.02),Vector3(g.x-.20,g.y+.205,g.z-.02))
		sheet_("kr_iron",Vector3(g.x-.23,g.y-.02,g.z+.12),Vector3(g.x-.225,g.y-.06,g.z+.02),Vector3(g.x-.205,g.y+.205,g.z-.02),Vector3(g.x-.21,g.y+.20,g.z+.16))
		)
	finder = SubViewport.new()
	finder.size = Vector2i(264,204)
	finder.render_target_update_mode = SubViewport.UPDATE_DISABLED
	finder.world_3d = town.world.find_world_3d()
	finder.positional_shadow_atlas_size = 1024
	town.world.add_child(finder)
	var look_ := Camera3D.new()
	look_.cull_mask = 0b10111
	look_.fov = 58.
	look_.near = .2
	look_.far = 120.
	finder.add_child(look_)
	look_.global_transform = Transform3D(Basis.IDENTITY,to_global(Vector3(GLASS.x,1.35,.30))).looking_at(to_global(Vector3(1.6,1.75,7.6)),Vector3.UP)
	var mesh := QuadMesh.new()
	mesh.size = Vector2(.345,.268)
	glass_ = MeshInstance3D.new()
	glass_.mesh = mesh
	glass_.position = GLASS+Vector3(0,0,-.012)
	glass_.rotation.y = PI
	glass_.layers = ROOM
	glass_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/lens.gdshader")
	mat.set_shader_parameter("view",finder.get_texture())
	mat.set_shader_parameter("bright",1.7)
	glass_.material_override = mat
	add_child(glass_)
	town.stage = town.street

# ---- 문. 안쪽 디딤판 위로 열린다
func entrance() -> void:
	door = Node3D.new()
	door.position = Vector3(PORCH[1],.03,-.04)
	add_child(door)
	town.stage = door
	town.bins = {}
	var s := Vector2(.96,2.26)
	once("kr_door",Vector3(-s.x,s.y,.02),Vector3.RIGHT,Vector3.DOWN,s)
	once("kr_door",Vector3(0,s.y,-.02),Vector3.LEFT,Vector3.DOWN,s)
	town.face("kr_dark",Vector3(-s.x,s.y,-.02),Vector3.BACK,Vector3.DOWN,Vector2(.04,s.y))
	tube(Vector3(-s.x+.10,1.02,.02),Vector3(-s.x+.10,1.02,.07),.02,.02,"kr_brass","kr_brass",8)
	town.pack()
	for node in door.get_children():
		node.layers = 4|ROOM
		node.set_instance_shader_parameter("fold",Vector4(0,0,1.2,-2.))
	pane(Vector3(-s.x+.16,s.y-.19,0),Vector3.RIGHT,Vector2(.64,1.06),door)
	pane(Vector3(-1.78,2.40,-.02),Vector3.RIGHT,Vector2(2.04,1.94),self)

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
	return near and p.z<.75 and p.z>BACK and absf(p.x)<1.98 and p.y<5.

func allows(p: Vector3) -> bool:
	if p.z<.12 and p.z>-1.0 and gap<.8:
		return false
	return not under(p).is_empty()

func stand(p: Vector3) -> float:
	var h := under(p)
	return h[0] if h else clampf(p.y-1.6,L1,L2)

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
	# 초점유리는 볼 수 있는 자리에 왔을 때만 찍는다
	var seen := near and absf(p.x)<2.2 and p.z<.4 and p.z>-7.2
	finder.render_target_update_mode = SubViewport.UPDATE_ALWAYS if seen else SubViewport.UPDATE_DISABLED
	if not near:
		return
	if hold>=0.:
		wanted = hold>.5
	else:
		wanted = p.z>-1.7 and p.z<(1.5 if not wanted else 1.9) and absf(p.x-1.)<(.8 if p.z>0. else 1.)
	gap = move_toward(gap,1. if wanted else 0.,delta/1.0)
	settle()
	var clock: float = town.clock
	var now: float = floorf(clock*15.)/15.
	hung_[0].rotation.x = .010*sin(now*.7)
	for i in clips_.size():
		clips_[i].rotation.x = .07*sin(now*1.1+i*1.9)
	# 물줄기: 주인이 기울인 동안만 떨어진다(own/camera.py 의 drip)
	var t := fposmod(clock*9./80.,1.)
	stream.visible = step_(t,[[0.,0.],[.12,1.],[.40,1.],[.48,0.],[.58,0.],[.66,1.],[.88,1.],[.96,0.],[1.,0.]])>.75
	# 인화지: 스물네 초마다 새 종이에 상이 떠오른다
	var d := fposmod(now,24.)
	print_.material_override = town.skin("kr_dev%d"%clampi(int((d-3.)/2.2),0,6))
	red_.light_energy = 1.5*(1.+.03*sin(now*9.))
	ray.light_energy = 8.5*(1.+.05*sin(now*.5))

func settle() -> void:
	door.rotation.y = -1.45*smoothstep(0.,1.,smoothstep(.05,1.,gap))
