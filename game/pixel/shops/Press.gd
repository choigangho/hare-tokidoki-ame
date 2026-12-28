extends "res://pixel/Shop.gd"
## 활판 인쇄소 鉛雨舎. 줄을 긁은 타일을 붙인 좁은 이층집이고, 간판은 거꾸로 새긴 커다란 활자 세 개다.
## 창 바로 안에서 손으로 먹이는 인쇄기가 돈다. 잉크 판이 한 칸씩 돌고, 롤러가 판을 훑고, 종이를 얹은 판이 닫혔다 열린다.
## 안쪽 벽은 활자 서랍이다. 원고를 든 사람이 한 자씩 골라 담는다. 머리 위 줄에는 갓 찍은 종이가 마른다.
## 위층은 편지 쓰는 방이다. 창가의 긴 상에 셋이 앉고, 볕이 색잉크 병을 지난다. 벽 하나가 봉투를 꽂은 칸이다.
## 이 노드의 +z 가 거리, +x 가 서쪽이다.
const LOT := [36.4,40.9,1]
const WALK := [Vector2(39.85,2.6),Vector2(39.85,5.4),Vector2(39.4,6.45),Vector2(39.4,10.15),Vector2(37.6,10.2),Vector2(39.4,10.15),Vector2(39.4,6.5),Vector2(40.42,6.5),Vector2(40.42,10.15),Vector2(39.15,10.15),Vector2(39.15,6.1),Vector2(37.6,6.1),Vector2(40.4,6.1),Vector2(39.15,6.1),Vector2(39.15,10.15),Vector2(40.42,10.15),Vector2(40.42,6.5),Vector2(39.6,5.6),Vector2(39.85,5.0),Vector2(39.85,2.0)]
const FILM := {"clock":1.,"take":[[0.,Vector3(35.4,1.60,-.60),Vector3(38.7,3.90,4.2)],[4.,Vector3(37.4,1.60,.90),Vector3(38.5,3.60,4.2)],[7.5,Vector3(38.3,1.60,2.70),Vector3(37.6,1.05,5.4)],[12.5,Vector3(38.7,1.60,2.85),Vector3(37.6,1.05,5.5)],[15.5,Vector3(39.85,1.60,2.40),Vector3(39.7,1.60,6.5)],[18.5,Vector3(39.85,1.60,4.90),Vector3(38.2,1.20,6.0)],[22.,Vector3(39.4,1.60,5.40),Vector3(37.6,.98,5.5)],[28.,Vector3(39.2,1.60,5.90),Vector3(37.6,1.00,5.6)],[32.,Vector3(39.2,1.60,7.30),Vector3(37.0,1.20,8.8)],[37.,Vector3(39.2,1.60,8.80),Vector3(36.7,1.30,9.0)],[41.,Vector3(39.1,1.60,10.10),Vector3(37.6,1.40,10.7)],[44.5,Vector3(39.3,1.60,9.40),Vector3(38.6,1.90,6.0)],[48.,Vector3(39.4,1.60,6.52),Vector3(40.4,1.70,8.0)],[49.5,Vector3(40.42,1.60,6.75),Vector3(40.42,2.80,9.6)],[54.5,Vector3(40.42,4.55,9.95),Vector3(39.6,4.60,11.0)],[56.,Vector3(40.2,4.55,10.15),Vector3(38.4,4.40,8.0)],[58.5,Vector3(39.2,4.55,10.10),Vector3(38.0,4.20,6.0)],[62.,Vector3(39.15,4.55,8.80),Vector3(37.0,4.20,8.0)],[67.,Vector3(39.15,4.55,7.20),Vector3(38.2,3.95,5.0)],[71.,Vector3(38.9,4.55,6.12),Vector3(39.4,3.80,4.7)],[76.,Vector3(37.9,4.55,6.15),Vector3(38.9,3.90,4.4)],[82.,Vector3(39.1,4.55,6.30),Vector3(37.4,4.20,9.2)]]}
const ROOM := 256
const UP := 512
const HALF := 2.18
const BACK := -6.55
const F2 := 2.95
const LID := 2.70
const TOP := 5.35
const PORCH := [-1.66,-.78]
const PRESS := Vector3(1.02,.02,-1.30)
const WAYS := [
	[-3.,2.2,.6,.98,0.,0.,0],[-1.44,-1.0,-1.0,.98,0.,0.,0],[-1.52,-.45,-2.62,-.80,0.,0.,0],[-1.95,-.45,-2.62,-2.12,0.,0.,0],[-1.12,-.45,-6.05,-2.5,0.,0.,0],[-1.12,1.25,-6.05,-5.55,0.,0.,0],[-1.98,-1.60,-5.75,-2.58,F2,0.,12],
	[-1.98,.25,-6.15,-5.72,F2,F2,0],[-.80,-.20,-6.15,-1.70,F2,F2,0],[-1.90,1.30,-2.14,-1.68,F2,F2,0]]
var floors: Array[Node3D] = []
var gate: Node3D
var disc_: Node3D
var platen: Node3D
var rolls: Node3D
var wheel: Node3D
var tread: Node3D
var blank: Node3D
var done_: Node3D
var hung_: Array[Node3D] = []
var ray: SpotLight3D
var dusk: SpotLight3D
var dice := RandomNumberGenerator.new()

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "press"
	own = true
	deep = -BACK
	position = at
	rotation.y = PI
	name = "press"
	dice.seed = 31
	town.street.add_child(self)
	var kept: Dictionary = town.bins
	town.eye.cull_mask |= ROOM|UP
	town.under.cull_mask |= ROOM|UP
	storey(1,0.,front_)
	storey(ROOM,1.45,works_)
	storey(ROOM,1.45,machine)
	storey(UP,1.5,letters_)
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

func bar(a: Vector3,b: Vector3,w := .03,title := "pr_iron") -> void:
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
func lamp_(at: Vector3,from: float,energy: float,reach: float,shadow := false) -> void:
	hung_.append(piece(Vector3(at.x,from,at.z),0.,func() -> void:
		var y := at.y-from
		bar(Vector3(0,y+.16,0),Vector3.ZERO,.010,"pr_iron")
		lathe("pr_green",Vector3(0,y,0),[[0.,.17],[.02,.165],[.09,.07],[.13,.03],[.17,.025]])
		lathe("pr_shade",Vector3(0,y-.03,0),[[0.,.005],[.02,.036],[.06,.042],[.11,.02]])
		town.lamp(Vector3(0,y-.10,0),"ffcb88",energy,reach,shadow)))

func ream(at: Vector3,turned: float,e: Vector3,title := "pr_ream") -> void:
	var b := Basis(Vector3.UP,turned)
	block(title,at-b.x*e.x*.5-b.z*e.z*.5,b.x,b.z,e)

func can(at: Vector3) -> void:
	lathe("pr_can",at,[[0.,.062],[.11,.062],[.112,.066],[.125,.066],[.126,.01]],dice.randf()*TAU)

func ink(n: int,at: Vector3) -> void:
	var s: Vector2 = town.extent("pr_ink%d"%n)*.62
	for k in 2:
		var b := Basis(Vector3.UP,k*PI*.5+.25)
		town.face("pr_ink%d"%n,at-b.x*s.x*.5+Vector3.UP*s.y,b.x,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)

func chair(at: Vector3,turned: float) -> void:
	piece(at,turned,func() -> void:
		slab("pr_green",Vector3(0,.435,0),Vector3(.38,.035,.37))
		slab("pr_wood",Vector3(0,.40,0),Vector3(.40,.035,.39))
		for x: float in [-.17,.17]:
			bar(Vector3(x,0,.17),Vector3(x,.40,.16),.034,"pr_wood")
			bar(Vector3(x,0,-.19),Vector3(x,.82,-.22),.034,"pr_wood")
			bar(Vector3(x,.18,.17),Vector3(x,.18,-.19),.02,"pr_wood")
		slab("pr_wood",Vector3(0,.70,-.215),Vector3(.36,.13,.02)))

# 활자 서랍 한 칸. 앞은 out 쪽. 아래는 얕은 서랍 여섯, 그 위로 기울여 세운 활자판 두 장
func case_(at: Vector3,turned: float,w: float,n: int) -> void:
	var b := Basis(Vector3.UP,turned)
	var o := func(x: float,y: float,z: float) -> Vector3: return at+b*Vector3(x,y,z)
	block("pr_dark",o.call(-w*.5,.0,-.20),b.x,b.z,Vector3(w,.72,.38))
	for i in 6:
		once("pr_drawer",o.call(-w*.5+.03,.71-i*.115,.183),b.x,Vector3.DOWN,Vector2(w-.06,.108))
	block("pr_wood",o.call(-w*.5,.72,-.20),b.x,b.z,Vector3(w,.03,.44))
	for x: float in [-w*.5+.015,w*.5-.015]:
		bar(o.call(x,.75,.18),o.call(x,2.06,-.06),.030,"pr_wood")
		bar(o.call(x,.75,-.17),o.call(x,2.06,-.17),.030,"pr_wood")
	for k in 2:
		var lo: Vector3 = o.call(-w*.5+.03,.78+k*.64,.165-k*.117)
		var hi: Vector3 = o.call(-w*.5+.03,1.38+k*.64,.055-k*.117)
		var down := (lo-hi).normalized()
		once("pr_case%d"%((n+k*2)%4),hi,b.x,down,Vector2(w-.06,hi.distance_to(lo)))
		sheet_("pr_dark",o.call(w*.5-.03,.78+k*.64,.150-k*.117),o.call(-w*.5+.03,.78+k*.64,.150-k*.117),o.call(-w*.5+.03,1.38+k*.64,.040-k*.117),o.call(w*.5-.03,1.38+k*.64,.040-k*.117))
		block("pr_wood",o.call(-w*.5+.02,.755+k*.64,.13-k*.117),b.x,b.z,Vector3(w-.04,.025,.06))
	block("pr_wood",o.call(-w*.5,2.05,-.20),b.x,b.z,Vector3(w,.025,.20))
	for i in 3:
		if dice.randf()<.8:
			once("pr_drawer",o.call(-w*.5+.05+i*w*.31,2.075+.12,-.03),b.x,Vector3.DOWN,Vector2(w*.28,.12))
			block("pr_wood",o.call(-w*.5+.05+i*w*.31,2.075,-.19),b.x,b.z,Vector3(w*.28,.12,.155))

# ---- 거리에서 보이는 겉
func front_(node: Node3D) -> void:
	# 아래층은 타일, 위층 이마는 긁은 몰탈. 왼쪽 끝에 타일 기둥이 처마 위까지 오른다
	wall("pr_tile",Vector2(-2.25,0),Vector2(2.25,0),0.,3.55,[[.52,1.54,0.,2.34],[1.80,4.22,.78,2.42]])
	wall("pr_tile",Vector2(-2.25,0),Vector2(2.25,0),3.55,5.02,[[.60,4.10,3.72,4.86]])
	wall("pr_mortar",Vector2(-2.25,0),Vector2(2.25,0),5.02,6.50)
	slab("pr_tile",Vector3(-2.02,0,.10),Vector3(.46,7.0,.24))
	slab("pr_mortar",Vector3(-2.02,7.0,.10),Vector3(.54,.09,.32))
	for y: float in [2.62,3.50,5.00]:
		slab("pr_mortar",Vector3(.24,y,.07),Vector3(4.06,.09,.20))
	slab("pr_mortar",Vector3(.24,6.48,.10),Vector3(4.10,.12,.30))
	slab("pr_mortar",Vector3(.76,.70,.09),Vector3(2.62,.08,.26))
	# 처마 대신 내민 얇은 차양
	slab("pr_steel",Vector3(.24,2.72,.42),Vector3(4.06,.05,.86),"pr_green")
	for x: float in [-1.5,.4,2.1]:
		bar(Vector3(x,3.40,.04),Vector3(x,2.76,.80),.018)
	# 활자 간판. 판에 물린 듯 높이가 조금씩 다르다
	for i in 3:
		var y: float = [5.34,5.31,5.35][i]
		var x := -.78+i*.90
		town.crate("pr_type%d"%i,"pr_steel",Vector3(x,y,.18),.36+[.0,.05,.02][i],0.,false)
		slab("pr_steel",Vector3(x,y-.045,.20),Vector3(.60,.045,.34))
	slab("pr_wood",Vector3(.12,5.20,.20),Vector3(3.0,.07,.42))
	for q: float in [-1.36,1.60]:
		slab("pr_wood",Vector3(q,5.27,.20),Vector3(.06,.60,.40))
	town.lamp(Vector3(.12,5.05,1.15),"ffd8a0",1.1,2.6)
	# 창틀
	for k: Array in [[-.45,1.97,.78,2.42,5,.0],[-1.65,1.85,3.72,4.86,7,.0]]:
		for i in k[4]+1:
			slab("pr_green",Vector3(lerpf(k[0],k[1],i/float(k[4])),k[2],-.02),Vector3(.045,k[3]-k[2],.06))
		for y: float in [k[2],k[3]-.05,lerpf(k[2],k[3],.68)]:
			slab("pr_green",Vector3((k[0]+k[1])*.5,y,-.02),Vector3(k[1]-k[0],.045,.06))
		pane(Vector3(k[0],k[3],-.05),Vector3.RIGHT,Vector2(k[1]-k[0],k[3]-k[2]),node)
	once("pr_glass",Vector3(.26,2.28,.015),Vector3.RIGHT,Vector3.DOWN,Vector2(1.0,.375))
	slab("pr_green",Vector3(-1.22,2.30,.0),Vector3(1.02,.06,.12))
	slab("pr_mortar",Vector3(-1.22,-.02,.06),Vector3(1.02,.05,.30))
	# 세로 간판과 창턱에 세운 견본
	town.crate("pr_sign","pr_dark",Vector3(-2.02,3.02,.25),.06,0.,false)
	ream(Vector3(1.62,.78,.09),.1,Vector3(.30,.05,.20))
	town.lamp(Vector3(-1.2,2.55,.75),"ffc884",1.0,2.6)
	town.lamp(Vector3(1.2,2.55,.75),"ffc884",.8,2.6)

# ---- 아래층: 활자와 종이
func works_(_node: Node3D) -> void:
	const Z := -.09
	var x := HALF
	deck("pr_floor",-x,x,BACK,.02,.015)
	deck("pr_ceil",-1.42,x,BACK,Z,LID)
	deck("pr_ceil",-x,-1.42,-2.62,Z,LID)
	wall("pr_wall",Vector2(-x,Z),Vector2(-x,BACK),0.,LID+.3)
	wall("pr_wall",Vector2(x,BACK),Vector2(x,Z),0.,LID)
	wall("pr_wall",Vector2(-x,BACK),Vector2(x,BACK),0.,LID)
	wall("pr_wall",Vector2(x,Z),Vector2(-x,Z),0.,LID,[[.21,2.63,.78,2.42],[2.89,3.91,0.,2.34]])
	for z: float in [-1.15,-2.60,-4.05,-5.5]:
		slab("pr_dark",Vector3(.38,LID-.17,z),Vector3(3.6,.17,.14))
	# 왼쪽 벽의 종이 선반
	for y: float in [.10,.52,.94,1.36,1.78,2.20]:
		slab("pr_wood",Vector3(-1.98,y,-1.18),Vector3(.38,.025,1.72))
		if y<2.:
			for i in 4:
				var h := dice.randf_range(.10,.34)
				var k := dice.randi()%5
				ream(Vector3(-1.98,y+.025,-.54-i*.42),PI*.5+dice.randf_range(-.05,.05),Vector3(.36,h,.30),"pr_env%d"%[0,2,6,4,7][k] if k<2 else ["pr_ream","pr_paper","pr_ream"][k-2])
	for z: float in [-.32,-1.18,-2.04]:
		slab("pr_dark",Vector3(-1.98,0,z),Vector3(.38,2.30,.035))
	# 오른쪽 벽과 뒷벽의 활자 서랍
	for i in 4:
		case_(Vector3(x-.22,.015,-2.98-i*.80),-PI*.5,.78,i)
	for i in 3:
		case_(Vector3(-.92+i*.86,.015,BACK+.24),0.,.84,i+1)
	# 인쇄기 옆 벽: 잉크 통 선반과 견본
	for y: float in [1.38,1.74,2.10]:
		slab("pr_wood",Vector3(x-.12,y,-1.36),Vector3(.24,.025,1.90))
		for i in 11:
			if dice.randf()<.86:
				can(Vector3(x-.12+dice.randf_range(-.02,.02),y+.025,-2.22+i*.170))
	for z: float in [-2.28,-.44]:
		slab("pr_wood",Vector3(x-.12,1.30,z),Vector3(.22,.90,.025))
	for i in 4:
		once("pr_print%d"%[3,1,5,2][i],Vector3(x-.012,1.24,-2.20+i*.46),Vector3.BACK,Vector3.DOWN,Vector2(.34,.48))
	# 짜 맞추는 돌판. 위에 판과 활자 상자, 끈, 집게
	slab("pr_dark",Vector3(.28,.02,-3.55),Vector3(.72,.84,1.40))
	for i in 3:
		for j in 2:
			once("pr_drawer",Vector3(-.082,.80-i*.17,-4.22+j*.70),Vector3.BACK,Vector3.DOWN,Vector2(.64,.15))
	slab("pr_steel",Vector3(.28,.86,-3.55),Vector3(.82,.07,1.50))
	for k: Array in [[.24,-3.12,.1],[.34,-3.74,-.06]]:
		var b := Basis(Vector3.UP,PI*.5+k[2])
		var c := Vector3(k[0],.955,k[1])
		once("pr_forme",c-b.x*.26-b.z*.18,b.x,b.z,Vector2(.52,.36))
		block("pr_iron",c-b.x*.28-b.z*.20-Vector3.UP*.025,b.x,b.z,Vector3(.56,.022,.40))
	for k: Array in [[.46,-4.12],[.12,-4.10]]:
		once("pr_box",Vector3(k[0]-.12,.962,k[1]-.08),Vector3.RIGHT,Vector3.BACK,Vector2(.25,.156))
		slab("pr_wood",Vector3(k[0],.93,k[1]),Vector3(.26,.03,.165))
	can(Vector3(.58,.93,-2.92))
	town.actor("picker_pick",Vector3(1.24,.015,-4.62),PI*.5,.0)
	# 머리 위 줄에 널어 말리는 종이
	for j in 3:
		var z := -2.90-j*.62
		var a := Vector3(-1.38,2.44,z)
		var c := Vector3(1.90,2.44,z)
		for i in 8:
			var p := a.lerp(c,i/8.)
			var q := a.lerp(c,(i+1)/8.)
			var sag := func(t: float) -> Vector3: return Vector3(0,-.10*sin(PI*t),0)
			bar(p+sag.call(i/8.),q+sag.call((i+1)/8.),.006,"pr_iron")
		for i in 7:
			var t := (i+.7)/7.6
			var n := (i*2+j*3)%6
			hung_.append(piece(a.lerp(c,t)+Vector3(0,-.10*sin(PI*t),0),dice.randf_range(-.10,.10),func() -> void:
				once("pr_print%d"%n,Vector3(-.15,-.015,.002),Vector3.RIGHT,Vector3.DOWN,Vector2(.30,.42))
				once("pr_ream",Vector3(.15,-.015,-.002),Vector3.LEFT,Vector3.DOWN,Vector2(.30,.42))
				slab("pr_wood",Vector3(0,-.035,0),Vector3(.022,.06,.022))))
	# 계단과 그 밑의 종이 더미
	for i in 12:
		var z := -2.60-i*.2625
		var y := (i+1)*F2/12.
		slab("pr_wood",Vector3(-1.80,y-.035,z-.13),Vector3(.72,.035,.29))
		slab("pr_dark",Vector3(-1.80,i*F2/12.,z-.014),Vector3(.70,F2/12.-.03,.018))
	for i in 6:
		var h := (i+1)*.42
		for j in int(h/.21):
			ream(Vector3(-1.62,j*.20,-3.34-i*.42),PI*.5+dice.randf_range(-.04,.04),Vector3(.36,.19,.30),["pr_ream","pr_paper","pr_env2","pr_ream","pr_env0"][dice.randi()%5])
	bar(Vector3(-1.43,.92,-2.62),Vector3(-1.43,F2+.86,-5.70),.045,"pr_wood")
	bar(Vector3(-1.43,0,-2.62),Vector3(-1.43,.96,-2.62),.065,"pr_wood")
	lamp_(Vector3(.70,2.02,-1.75),LID,1.15,3.0,true)
	lamp_(Vector3(.30,2.05,-3.50),LID,1.05,3.0,true)
	lamp_(Vector3(1.05,2.05,-5.05),LID,1.0,2.8)
	lamp_(Vector3(-1.05,2.20,-1.40),LID,.75,2.6)
	town.lamp(Vector3(-1.7,F2+.9,-4.6),"ffcb88",.6,2.6)
	ray = beam(Vector3(5.4,4.6,3.6),Vector3(.55,.75,-1.9),9.,9.,ROOM,ROOM)

# ---- 손으로 먹이는 인쇄기. 일하는 사람은 뒤에서 거리를 보고 선다
func machine(_node: Node3D) -> void:
	var p := PRESS
	town.actor("printer_work",Vector3(p.x,.015,p.z-.76),.0,.0)
	for s: float in [-1.,1.]:
		slab("pr_green",p+Vector3(s*.30,.0,.02),Vector3(.12,.07,.86))
		slab("pr_green",p+Vector3(s*.28,.07,.10),Vector3(.065,.95,.30))
		bar(p+Vector3(s*.28,.10,-.34),p+Vector3(s*.28,.66,.0),.055,"pr_green")
		bar(p+Vector3(s*.28,.98,.12),p+Vector3(s*.20,1.30,.24),.045,"pr_green")
		lathe("pr_brass",p+Vector3(s*.28,1.02,.02),[[0.,.03],[.03,.02],[.05,.004]])
	slab("pr_green",p+Vector3(0,.10,.16),Vector3(.52,.06,.10))
	bar(p+Vector3(-.42,.62,.12),p+Vector3(.42,.62,.12),.05,"pr_steel")
	bar(p+Vector3(-.30,.66,-.10),p+Vector3(.30,.66,-.10),.035,"pr_steel")
	# 판을 물린 자리. 활자의 얼굴이 일하는 사람 쪽을 본다
	slab("pr_green",p+Vector3(0,.68,.08),Vector3(.50,.42,.09))
	once("pr_forme",p+Vector3(.23,1.06,.03),Vector3.LEFT,Vector3.DOWN,Vector2(.46,.34))
	# 거리 쪽에서 보이는 등판의 살과 이름쇠
	for x: float in [-.14,0.,.14]:
		slab("pr_green",p+Vector3(x,.70,.13),Vector3(.03,.38,.03))
	slab("pr_brass",p+Vector3(0,.84,.15),Vector3(.20,.07,.012))
	disc_ = piece(p+Vector3(0,1.34,.16),0.,func() -> void:
		once("pr_disc",Vector3(-.22,.012,-.22),Vector3.RIGHT,Vector3.BACK,Vector2(.44,.44))
		lathe("pr_iron",Vector3(0,-.035,0),[[0.,.20],[.01,.22],[.044,.22]])
		lathe("pr_steel",Vector3(0,-.10,0),[[0.,.03],[.07,.04]]))
	disc_.set_meta("tilt",Basis(Vector3.RIGHT,-.85))
	platen = piece(p+Vector3(0,.67,-.09),0.,func() -> void:
		slab("pr_steel",Vector3(0,.0,-.045),Vector3(.50,.42,.05),"pr_green")
		slab("pr_ream",Vector3(0,.02,-.016),Vector3(.44,.38,.008))
		blank = piece(Vector3(0,.0,.0),0.,func() -> void: once("pr_paper",Vector3(-.13,.38,-.006),Vector3.RIGHT,Vector3.DOWN,Vector2(.26,.34)))
		done_ = piece(Vector3(0,.0,.0),0.,func() -> void: once("pr_print0",Vector3(-.13,.38,-.006),Vector3.RIGHT,Vector3.DOWN,Vector2(.26,.34)))
		for x: float in [-.10,.10]:
			slab("pr_brass",Vector3(x,.03,-.004),Vector3(.02,.05,.006)))
	rolls = piece(p,0.,func() -> void:
		for y: float in [0.,-.075]:
			bar(Vector3(-.25,y,0),Vector3(.25,y,0),.052,"pr_roller")
			for s: float in [-1.,1.]:
				bar(Vector3(s*.25,y,0),Vector3(s*.30,y,0),.02,"pr_steel")
		for s: float in [-1.,1.]:
			slab("pr_steel",Vector3(s*.30,-.11,0),Vector3(.018,.16,.05)))
	wheel = piece(p+Vector3(.44,.62,.12),0.,func() -> void:
		once("pr_wheel",Vector3(.022,.40,.40),Vector3.FORWARD,Vector3.DOWN,Vector2(.80,.80))
		once("pr_wheel",Vector3(-.022,.40,-.40),Vector3.BACK,Vector3.DOWN,Vector2(.80,.80))
		for i in 20:
			var a := TAU*i/20.
			var b := TAU*(i+1)/20.
			bar(Vector3(0,sin(a),cos(a))*.375,Vector3(0,sin(b),cos(b))*.375,.045,"pr_green"))
	tread = piece(p+Vector3(.10,.06,-.10),0.,func() -> void:
		slab("pr_iron",Vector3(0,0,-.36),Vector3(.24,.02,.20))
		bar(Vector3(0,.01,-.36),Vector3(0,.02,.16),.03,"pr_iron"))
	# 흰 종이와 찍은 종이를 두는 옆 판
	for s: float in [-1.,1.]:
		slab("pr_wood",p+Vector3(s*.47,.92,-.56),Vector3(.34,.025,.38))
		bar(p+Vector3(s*.47,.0,-.56),p+Vector3(s*.47,.92,-.56),.05,"pr_green")
		slab("pr_iron",p+Vector3(s*.47,.0,-.56),Vector3(.26,.03,.26))
	ream(p+Vector3(.47,.945,-.56),.03,Vector3(.27,.10,.32),"pr_paper")
	ream(p+Vector3(-.47,.945,-.56),-.03,Vector3(.27,.045,.32),"pr_paper")
	once("pr_print0",p+Vector3(-.34,.993,-.40),Vector3.LEFT,Vector3.FORWARD,Vector2(.26,.33))
	for i in 3:
		can(p+Vector3(.78+.0*i,.0+i*.13,.42))

# ---- 위층: 편지 쓰는 방
func letters_(_node: Node3D) -> void:
	const Z := -.09
	var x := HALF
	deck("pr_wood",-1.43,x,BACK,Z,F2)
	deck("pr_wood",-x,-1.43,-2.62,Z,F2)
	deck("pr_wood",-x,-1.43,BACK,-5.74,F2)
	deck("pr_ceil",-x,x,BACK,Z,TOP)
	wall("pr_wall",Vector2(-x,Z),Vector2(-x,BACK),F2-.25,TOP)
	wall("pr_wall",Vector2(x,BACK),Vector2(x,Z),F2,TOP)
	wall("pr_wall",Vector2(-x,BACK),Vector2(x,BACK),F2,TOP)
	wall("pr_wall",Vector2(x,Z),Vector2(-x,Z),F2,TOP,[[.33,3.83,3.72,4.86]])
	for z: float in [-1.6,-3.2,-4.8]:
		slab("pr_dark",Vector3(0,TOP-.14,z),Vector3(x*2.,.14,.13))
	for k: Array in [[-x+.02,Z,BACK]]:
		slab("pr_dark",Vector3(k[0],F2,(k[1]+k[2])*.5),Vector3(.03,.14,k[1]-k[2]))
	# 난간
	for i in 13:
		var z := -2.66-i*.255
		bar(Vector3(-1.43,F2,z),Vector3(-1.43,F2+.86,z),.05 if i%4==0 else .018,"pr_dark" if i%4==0 else "pr_iron")
	bar(Vector3(-1.43,F2+.86,-2.64),Vector3(-1.43,F2+.86,-5.74),.05,"pr_wood")
	bar(Vector3(-1.43,F2+.86,-2.64),Vector3(-x,F2+.86,-2.64),.05,"pr_wood")
	# 창가의 긴 상
	slab("pr_wood",Vector3(0,F2+.70,-.60),Vector3(4.1,.045,.62))
	for q: float in [-1.95,-.62,.62,1.95]:
		slab("pr_dark",Vector3(q,F2,-.60),Vector3(.06,.70,.50))
	slab("pr_wood",Vector3(.10,F2+.745,-.22),Vector3(3.5,.13,.14))
	for i in 17:
		ink((i*5+i/4)%6,Vector3(-1.52+i*.205,F2+.875,-.22))
	for k: Array in [[-1.22,"granny_write",.0,0],[.02,"poet_write",.2,1],[1.24,"lady_seal",.0,2]]:
		var c := Vector3(k[0],F2,-1.10)
		chair(c,0.)
		town.actor(k[1],c+Vector3(0,.0,.02),.0,k[2])
		var top := Vector3(k[0],F2+.7465,-.74)
		once("pr_draft",top+Vector3(-.10,.001,-.16),Vector3.RIGHT,Vector3.BACK,Vector2(.22,.29))
		ream(top+Vector3(-.36,0,.06),.15,Vector3(.20,.03,.15),"pr_env%d"%(k[3]*2+1))
		ink(k[3]*2%6,top+Vector3(.28,0,.10))
		# 종이 갓을 씌운 책상 등
		if k[3]!=1:
			var l := top+Vector3(.46,0,.14)
			lathe("pr_iron",l,[[0.,.07],[.015,.06],[.02,.012]])
			bar(l+Vector3(0,.01,0),l+Vector3(0,.26,0),.012,"pr_iron")
			lathe("pr_shade",l+Vector3(0,.20,0),[[0.,.11],[.13,.06],[.131,.01]])
			town.lamp(l+Vector3(0,.18,-.12),"ffc880",.55,1.5)
	# 오른쪽 벽: 봉투를 꽂은 칸
	slab("pr_dark",Vector3(x-.20,F2,-4.10),Vector3(.38,.80,3.60))
	slab("pr_wood",Vector3(x-.22,F2+.80,-4.10),Vector3(.44,.03,3.64))
	for i in 5:
		for j in 3:
			once("pr_drawer",Vector3(x-.394,F2+.76-j*.24,-5.86+i*.71),Vector3.BACK,Vector3.DOWN,Vector2(.68,.20))
	for j in 7:
		var y := F2+.86+j*.185
		slab("pr_wood",Vector3(x-.13,y,-4.10),Vector3(.24,.014,3.60))
		for i in 15:
			var z := -5.80+i*.240
			var n := (i*3+j*5+(i*j)%4)%8
			for d in 1+dice.randi()%3:
				var a := Vector3(x-.12-d*.022,y+.158-.02*dice.randf()-d*.012,z+.012+dice.randf_range(-.008,.008))
				once("pr_env%d"%n,a,Vector3.BACK,Vector3(-.16,-1,0).normalized(),Vector2(.205,.137))
	for i in 16:
		slab("pr_wood",Vector3(x-.13,F2+.86,-5.90+i*.240),Vector3(.24,1.31,.012))
	slab("pr_wood",Vector3(x-.13,F2+2.15,-4.10),Vector3(.26,.03,3.64))
	town.actor("chooser_choose",Vector3(1.28,F2,-3.72),PI*.5,.0)
	# 가운데 진열대: 편지지, 펜, 잉크
	slab("pr_dark",Vector3(.50,F2,-4.00),Vector3(.56,.76,2.30))
	slab("pr_wood",Vector3(.50,F2+.76,-4.00),Vector3(.64,.035,2.40))
	slab("pr_wood",Vector3(.56,F2+.795,-4.00),Vector3(.30,.10,2.30))
	slab("pr_wood",Vector3(.62,F2+.895,-4.00),Vector3(.16,.10,2.30))
	for i in 11:
		ink((i*4+1)%6,Vector3(.60,F2+.995,-5.05+i*.21))
	for i in 9:
		ream(Vector3(.475,F2+.895,-5.02+i*.255),PI*.5+dice.randf_range(-.08,.08),Vector3(.20,.02+.05*dice.randf(),.12),"pr_env%d"%((i*3)%8))
	for i in 7:
		ream(Vector3(.30,F2+.795,-5.00+i*.33),PI*.5+dice.randf_range(-.06,.06),Vector3(.26,.03+.05*dice.randf(),.18),["pr_paper","pr_ream","pr_env0","pr_paper","pr_env6"][i%5])
	for i in 3:
		once("pr_drawer",Vector3(.216,F2+.70,-5.12+i*.75),Vector3.BACK,Vector3.DOWN,Vector2(.70,.20))
	# 뒷벽: 액자, 방 이름, 우체통
	for i in 4:
		var c := Vector3(-.90+i*.52,F2+2.0,BACK+.03)
		once("pr_print%d"%[1,3,5,2][i],c,Vector3.RIGHT,Vector3.DOWN,Vector2(.36,.51))
		slab("pr_dark",c+Vector3(.18,-.54,-.02),Vector3(.42,.57,.02))
	town.crate("pr_post","pr_post",Vector3(1.45,F2+.62,BACK+.30),.34,0.,true)
	slab("pr_iron",Vector3(1.45,F2,BACK+.30),Vector3(.12,.62,.12))
	slab("pr_iron",Vector3(1.45,F2,BACK+.30),Vector3(.36,.04,.30))
	town.crate("pr_room","pr_wood",Vector3(-x+.02,F2+1.35,-1.55),.012,PI*.5)
	# 왼쪽 벽 앞의 낮은 책장과 화분 자리
	for y: float in [.02,.40,.78]:
		slab("pr_wood",Vector3(-x+.18,F2+y,-1.95),Vector3(.30,.025,1.10))
		if y<.7:
			for i in 9:
				ream(Vector3(-x+.18,F2+y+.025,-2.40+i*.112),0.,Vector3(.22,dice.randf_range(.22,.32),.09),["pr_env2","pr_ream","pr_env4","pr_env0","pr_dark","pr_env6"][dice.randi()%6])
	for z: float in [-1.41,-2.49]:
		slab("pr_dark",Vector3(-x+.18,F2,z),Vector3(.30,.80,.03))
	lamp_(Vector3(-.50,F2+1.92,-2.0),TOP,1.15,3.2,true)
	lamp_(Vector3(.95,F2+1.85,-3.6),TOP,1.2,3.2,true)
	lamp_(Vector3(-.2,F2+1.92,-5.3),TOP,1.0,3.0)
	dusk = beam(Vector3(4.6,F2+3.7,4.8),Vector3(.1,F2+.4,-2.0),12.,9.,UP,UP)

# ---- 문. 안으로 열리는 외짝문
func entrance() -> void:
	gate = Node3D.new()
	gate.position = Vector3(PORCH[0],.03,-.06)
	add_child(gate)
	town.stage = gate
	town.bins = {}
	var s := Vector2(.90,2.26)
	once("pr_door",Vector3(0,s.y,.02),Vector3.RIGHT,Vector3.DOWN,s)
	once("pr_door",Vector3(s.x,s.y,-.02),Vector3.LEFT,Vector3.DOWN,s)
	for x: float in [0.,s.x]:
		slab("pr_green",Vector3(x,0,0),Vector3(.012,s.y,.04))
	bar(Vector3(s.x-.08,.98,.03),Vector3(s.x-.08,1.14,.03),.022,"pr_brass")
	town.pack()
	for child in gate.get_children():
		child.layers = 4|ROOM
		child.set_instance_shader_parameter("fold",Vector4(0,0,1.2,-2.))
	pane(Vector3(.11,s.y-.13,0),Vector3.RIGHT,Vector2(s.x-.22,1.36),gate)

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
	return near and p.z<.75 and p.z>BACK and absf(p.x)<2.25 and p.y<7.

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
		wanted = p.z>-1.5 and p.z<(1.6 if not wanted else 1.9) and absf(p.x+1.22)<(.9 if p.z>0. else 1.0) and p.y<2.5
	gap = move_toward(gap,1. if wanted else 0.,delta/1.0)
	settle()
	var clock: float = town.clock
	var now: float = floorf(clock*15.)/15.
	for i in hung_.size():
		hung_[i].rotation.x = .035*sin(now*.9+i*1.3)*sin(now*.37+i)
		hung_[i].rotation.z = .010*sin(now*.7+i*2.1)
	# 인쇄기. 사람의 동작(마흔 장, 1초에 열 장)과 한 바퀴가 같다
	var t := fposmod(clock,4.)/4.
	var shut := step_(t,[[0.,0.],[.20,0.],[.42,1.],[.50,1.],[.72,0.],[1.,0.]])
	platen.rotation.x = -.95*(1.-shut)
	blank.visible = t>.07 and t<.48
	done_.visible = t>=.48 and t<.80
	# 롤러는 판이 열린 사이 잉크 판에서 내려와 활자를 훑고 돌아간다
	var down := step_(t,[[0.,.0],[.58,.0],[.70,1.],[.74,1.],[.86,0.],[1.,0.]])
	var path := [Vector3(0,1.40,.02),Vector3(0,1.17,-.045),Vector3(0,.78,-.035)]
	rolls.position = PRESS+(path[0].lerp(path[1],down*2.) if down<.5 else path[1].lerp(path[2],down*2.-1.))
	rolls.rotation.x = -.85*(1.-minf(1.,down*2.))
	# 잉크 판은 한 장마다 한 칸 돈다
	var turn_ := floorf(clock/4.)+step_(t,[[0.,0.],[.88,0.],[.98,1.],[1.,1.]])
	disc_.basis = (disc_.get_meta("tilt") as Basis)*Basis(Vector3.UP,turn_*TAU/7.)
	wheel.rotation.x = clock*TAU/2.
	tread.rotation.x = .09*sin(clock*TAU/2.)
	ray.light_energy = 9.*(1.+.04*sin(now*.5))
	dusk.light_energy = 9.*(1.+.05*sin(now*.43))

func settle() -> void:
	gate.rotation.y = 1.5*ease_door(gap)
