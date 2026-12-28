extends "res://pixel/Shop.gd"
## 사진관 柳瀬写真館. 빛바랜 푸른 널을 댄 이층집이고, 위층 앞이 통째로 비스듬한 유리다. 옛 사진관은 전깃불 대신 하늘빛으로 찍었다.
## 본편에서는 오래전에 문을 닫은 가게다. 여기서는 할아버지가 아직 사진을 찍던 때의 모습이다. 대기실에는 다리를 흔들며 누군가를 기다리는 아이가 있다.
## 위층에서는 가족사진을 찍는다. 검은 천에서 나와 손을 들고, 셋에 불이 번쩍인다. 열두 초에 한 번이고 거리에서도 보인다.
## 이 노드의 +z 가 거리, +x 가 동쪽이다.
const LOT := [32.5,38.5,-1]
const WALK := [Vector2(36.92,-1.2),Vector2(36.92,-4.6),Vector2(36.0,-4.8),Vector2(36.0,-7.1),Vector2(36.0,-4.9),Vector2(34.7,-4.9),Vector2(37.0,-5.3),Vector2(37.98,-5.4),Vector2(37.98,-9.3),Vector2(35.5,-9.25),Vector2(37.26,-9.25),Vector2(37.26,-4.5),Vector2(35.5,-4.5),Vector2(38.0,-4.5),Vector2(37.26,-4.6),Vector2(37.26,-9.2),Vector2(37.98,-9.25),Vector2(37.98,-5.4),Vector2(36.92,-5.0),Vector2(36.92,-4.0),Vector2(36.92,-1.2)]
const FILM := {"clock":1.,"take":[[0.,Vector3(31.6,1.60,2.40),Vector3(35.4,4.20,-3.4)],[5.,Vector3(33.6,1.60,.90),Vector3(35.0,4.60,-3.8)],[9.,Vector3(34.4,1.60,-1.20),Vector3(34.5,1.25,-4.4)],[13.,Vector3(35.6,1.60,-1.30),Vector3(34.6,1.20,-4.6)],[15.5,Vector3(36.92,1.60,-1.40),Vector3(36.7,1.60,-6.0)],[18.5,Vector3(36.92,1.60,-4.50),Vector3(34.6,1.40,-6.2)],[21.5,Vector3(36.0,1.60,-4.95),Vector3(33.2,1.10,-5.8)],[26.,Vector3(35.9,1.60,-5.90),Vector3(33.0,1.60,-5.6)],[30.,Vector3(35.9,1.60,-6.90),Vector3(34.4,1.35,-8.4)],[34.5,Vector3(36.0,1.60,-6.50),Vector3(37.5,1.45,-7.4)],[38.,Vector3(36.4,1.60,-5.40),Vector3(38.0,1.70,-7.0)],[40.,Vector3(37.98,1.60,-5.62),Vector3(37.98,2.80,-8.6)],[45.,Vector3(37.98,4.60,-8.95),Vector3(36.6,4.80,-9.6)],[46.5,Vector3(37.8,4.60,-9.30),Vector3(35.4,4.60,-8.0)],[50.,Vector3(36.7,4.60,-9.35),Vector3(34.4,4.40,-7.2)],[56.5,Vector3(36.2,4.60,-9.35),Vector3(34.2,4.30,-7.0)],[60.,Vector3(37.2,4.60,-9.25),Vector3(36.0,4.50,-7.4)],[64.,Vector3(37.26,4.60,-7.60),Vector3(36.4,4.50,-3.6)],[69.,Vector3(37.26,4.60,-4.90),Vector3(34.4,4.50,-7.4)],[75.,Vector3(35.6,4.60,-4.55),Vector3(35.0,4.50,-8.2)],[81.,Vector3(35.5,4.60,-4.75),Vector3(36.6,4.45,-8.2)]]}
const ROOM := 4096
const UP := 16384
const HALF := 2.92
const BACK := -6.45
const F2 := 3.0
const LID := 2.74
const EAVE := F2+.95       # 유리가 시작하는 높이
const TOP := F2+3.15
const FALL := -2.70        # 유리가 끝나는 자리
const PORCH := [.94,1.90]
const FLASH := .70
const EYE_ := Vector3(.52,F2+1.18,-4.15)      # 사진기 렌즈
const WAYS := [
	[-3.,3.,.6,.98,0.,0.,0],[1.20,1.64,-1.2,.98,0.,0.,0],[-1.05,1.75,-1.90,-1.0,0.,0.,0],[.12,.95,-3.85,-1.0,0.,0.,0],[.90,2.70,-2.40,-1.72,0.,0.,0],[2.28,2.70,-5.58,-2.34,F2,0.,12],
	[-.25,2.75,-6.15,-5.52,F2,F2,0],[1.62,1.90,-6.15,-.70,F2,F2,0],[-.25,2.65,-1.40,-.70,F2,F2,0]]
var floors: Array[Node3D] = []
var gate: Node3D
var hung_: Array[Node3D] = []
var burst: Array[OmniLight3D] = []
var ray: SpotLight3D
var dusk: SpotLight3D
var dice := RandomNumberGenerator.new()

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "studio"
	own = true
	deep = -BACK
	position = at
	name = "studio"
	dice.seed = 37
	town.street.add_child(self)
	var kept: Dictionary = town.bins
	town.eye.cull_mask |= ROOM|UP
	town.under.cull_mask |= ROOM|UP
	storey(1,0.,front_)
	storey(ROOM,1.4,parlour)
	storey(UP,1.5,daylight)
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

func bar(a: Vector3,b: Vector3,w := .03,title := "ys_iron") -> void:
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
		bar(Vector3(0,y+.12,0),Vector3.ZERO,.010,"ys_brass")
		lathe("ys_shade",Vector3(0,y,0),[[0.,.12],[.03,.15],[.10,.13],[.15,.05]])
		lathe("ys_brass",Vector3(0,y+.14,0),[[0.,.055],[.02,.04],[.04,.012]])
		town.lamp(Vector3(0,y-.06,0),"ffcb88",energy,reach,shadow)))

# 벽에 건 사진. r 은 앞에서 볼 때 오른쪽, h 는 액자의 키
func photo(n: int,mid: Vector3,r: Vector3,h: float) -> float:
	var e: Vector2 = town.extent("ys_photo%d"%n)
	var s := Vector2(h*e.x/e.y,h)
	var out := r.cross(Vector3.UP)
	once("ys_photo%d"%n,mid-r*s.x*.5+Vector3.UP*h*.5+out*.022,r,Vector3.DOWN,s)
	block("ys_dark",mid-r*s.x*.5-Vector3.UP*h*.5,r,out,Vector3(s.x,h,.020))
	return s.x

# 벽 하나를 사진으로 메운다. 줄마다 키를 바꾸고 틈은 손가락 두 마디쯤
func gallery(a: Vector3,r: Vector3,l: float,rows: Array,from: int) -> void:
	var n := from
	var y := a.y
	for h: float in rows:
		var u := 0.
		while u<l-.16:
			var k := (n*5+3)%12
			var e: Vector2 = town.extent("ys_photo%d"%k)
			var tall_ := h*dice.randf_range(.82,1.)
			var w := tall_*e.x/e.y
			if u+w>l:
				k = [1,3,4,10][n%4]
				e = town.extent("ys_photo%d"%k)
				w = tall_*e.x/e.y
				if u+w>l:
					break
			photo(k,Vector3(a.x,y+h*.5+dice.randf_range(-.012,.012),a.z)+r*(u+w*.5),r,tall_)
			u += w+.045
			n += 1
		y += h+.05

func bear(at: Vector3,turned: float,h: float) -> void:
	var b := Basis(Vector3.UP,turned)
	var s := Vector2(h*12./14.,h)
	for i in 3:
		once("ys_bear",at-b.x*s.x*.5+b.z*(.03-i*.03)+Vector3.UP*h,b.x,Vector3.DOWN,s)

# ---- 거리에서 보이는 겉
func front_(node: Node3D) -> void:
	wall("ys_clap",Vector2(-3,0),Vector2(3,0),.42,EAVE,[[.40,3.55,.62,2.45],[3.92,4.92,.42,2.36]])
	wall("ys_trim",Vector2(-3,.03),Vector2(3,.03),0.,.42,[[3.92,4.92,0.,.42]])
	for x: float in [-2.92,.76,2.10,2.92]:
		slab("ys_trim",Vector3(x,0,.05),Vector3(.15,EAVE,.12))
	for y: float in [2.56,EAVE-.10]:
		slab("ys_trim",Vector3(0,y,.09),Vector3(6.1,.12,.22))
	for i in 25:      # 처마 밑의 잇단 까치발
		slab("ys_trim",Vector3(-2.88+i*.24,EAVE-.20,.09),Vector3(.07,.11,.16))
	# 진열창과 문의 테두리
	for k: Array in [[-2.60,.55,.62,2.45]]:
		for x: float in [k[0],-1.55,-.50,k[1]]:
			slab("ys_wood",Vector3(x,k[2],.02),Vector3(.06,k[3]-k[2],.10))
		slab("ys_wood",Vector3((k[0]+k[1])*.5,k[2]-.05,.08),Vector3(k[1]-k[0]+.16,.06,.24))
		slab("ys_wood",Vector3((k[0]+k[1])*.5,k[3],.03),Vector3(k[1]-k[0]+.16,.07,.14))
		slab("ys_wood",Vector3((k[0]+k[1])*.5,2.02,.01),Vector3(k[1]-k[0],.035,.06))
		pane(Vector3(k[0],k[3],-.03),Vector3.RIGHT,Vector2(k[1]-k[0],k[3]-k[2]),node)
	once("ys_glass",Vector3(-1.72,2.36,.0),Vector3.RIGHT,Vector3.DOWN,Vector2(.98,.30))
	slab("ys_wood",Vector3(1.42,2.33,.03),Vector3(1.12,.07,.16))
	slab("ys_trim",Vector3(1.42,-.02,.12),Vector3(1.20,.05,.44))
	# 문 위에 내민 박공 처마
	for s: float in [-1.,1.]:
		sheet_("ys_roof",Vector3(1.42,3.02,.02),Vector3(1.42,3.02,.74),Vector3(1.42+s*.78,2.66,.74),Vector3(1.42+s*.78,2.66,.02)) if s<0. else sheet_("ys_roof",Vector3(1.42,3.02,.74),Vector3(1.42,3.02,.02),Vector3(1.42+s*.78,2.66,.02),Vector3(1.42+s*.78,2.66,.74))
		bar(Vector3(1.42,3.0,.74),Vector3(1.42+s*.78,2.64,.74),.06,"ys_trim")
		bar(Vector3(1.42+s*.62,2.36,.05),Vector3(1.42+s*.62,2.68,.62),.05,"ys_trim")
	lathe("ys_shade",Vector3(1.42,2.44,.48),[[0.,.03],[.03,.09],[.12,.10],[.18,.05]])
	bar(Vector3(1.42,2.60,.48),Vector3(1.42,2.86,.48),.014,"ys_brass")
	town.lamp(Vector3(1.42,2.35,.62),"ffc884",1.2,2.8)
	# 간판. 위에서 비추는 등 셋
	town.crate("ys_name","ys_dark",Vector3(-1.02,2.86,.14),.08,0.,false)
	for x: float in [-2.2,-1.02,.16]:
		bar(Vector3(x,3.66,.04),Vector3(x,3.72,.46),.018,"ys_iron")
		lathe("ys_iron",Vector3(x,3.62,.48),[[0.,.09],[.08,.03],[.11,.02]])
		town.lamp(Vector3(x,3.52,.52),"ffd49a",.55,1.6)
	once("ys_flag",Vector3(2.30,2.36,.12),Vector3.RIGHT,Vector3.DOWN,Vector2(.46,1.32))
	# 비스듬한 유리 지붕. 살은 얇고 촘촘하다
	var lo := Vector3(0,EAVE,-.02)
	var hi := Vector3(0,TOP,FALL)
	var up := (hi-lo).normalized()
	for i in 10:
		var x := -2.94+i*.6533
		bar(lo+Vector3.RIGHT*x,hi+Vector3.RIGHT*x,.05,"ys_trim")
	for i in 5:
		var p := lo.lerp(hi,i/4.)
		bar(p+Vector3.LEFT*2.96,p+Vector3.RIGHT*2.96,.05 if i in [0,4] else .032,"ys_trim")
	var glass := QuadMesh.new()
	glass.size = Vector2(5.9,lo.distance_to(hi))
	var over := MeshInstance3D.new()
	over.mesh = glass
	over.basis = Basis(Vector3.RIGHT,up,Vector3.RIGHT.cross(up))
	over.position = (lo+hi)*.5+over.basis.z*.03
	over.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(over)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/sheen.gdshader")
	mat.set_shader_parameter("across",town.skin("yo_across").get_shader_parameter("art"))
	mat.set_shader_parameter("out_way",over.global_basis.z.normalized())
	over.material_override = mat
	for s: float in [-1.,1.]:
		var a := Vector3(s*3.,EAVE,-.0)
		var b := Vector3(s*3.,EAVE,FALL)
		var c := Vector3(s*3.,TOP+.06,FALL)
		if s>0.:
			sheet_("ys_clap",a,b,c,a+Vector3.UP*.01)
		else:
			sheet_("ys_clap",b,a,a+Vector3.UP*.01,c)
	wall("ys_clap",Vector2(-3,FALL-.02),Vector2(3,FALL-.02),TOP,TOP+.42)
	slab("ys_trim",Vector3(0,TOP+.40,FALL+.02),Vector3(6.1,.10,.20))
	sheet_("ys_roof",Vector3(-3,TOP+.44,FALL),Vector3(3,TOP+.44,FALL),Vector3(3,TOP+.6,BACK),Vector3(-3,TOP+.6,BACK))

# ---- 아래층: 진열창과 대기실
func parlour(_node: Node3D) -> void:
	const Z := -.09
	var x := HALF
	deck("ys_lino",-x,x,BACK,.02,.015)
	deck("ys_ceil",-x,2.04,BACK,Z,LID)
	deck("ys_ceil",2.04,x,-2.38,Z,LID)
	wall("ys_wall",Vector2(-x,Z),Vector2(-x,-5.40),0.,LID)
	wall("ys_wall",Vector2(x,BACK),Vector2(x,Z),0.,F2+.1)
	wall("ys_wall",Vector2(-x,-5.40),Vector2(2.06,-5.40),0.,LID)
	wall("ys_wall",Vector2(x,Z),Vector2(-x,Z),0.,LID,[[1.02,1.98,0.,2.36],[2.37,5.52,.62,2.45]])
	# 허리 높이의 널벽
	for k: Array in [[Vector2(-x+.02,-.80),Vector2(-x+.02,-5.38)],[Vector2(-x,-5.38),Vector2(2.04,-5.38)]]:
		wall("ys_wood",k[0],k[1],0.,.92)
	slab("ys_dark",Vector3(-x+.03,.92,-3.1),Vector3(.06,.05,4.6))
	slab("ys_dark",Vector3(-.44,.92,-5.37),Vector3(4.96,.05,.06))
	for z: float in [-1.9,-3.65]:
		slab("ys_dark",Vector3(-.44,LID-.14,z),Vector3(4.96,.14,.13))
	# 진열창: 벨벳을 깐 세 단에 바랜 사진들
	for i in 3:
		slab("ys_velvet",Vector3(-1.02,.0,-.28-i*.19),Vector3(3.10,.60+i*.17,.20))
	slab("ys_dark",Vector3(-1.02,0,-.80),Vector3(3.14,1.02,.03))
	for k: Array in [[0,-2.05,.78,-.66,.62],[5,-1.02,.78,-.66,.52],[11,-.02,.78,-.66,.56],[1,-2.32,.62,-.42,.38],[2,-1.58,.62,-.42,.44],[7,-.52,.62,-.42,.40],[8,.24,.62,-.42,.38],[10,-1.95,.60,-.24,.28],[3,-1.08,.60,-.24,.32],[4,-.16,.60,-.24,.30]]:
		photo(k[0],Vector3(k[1],k[2]+k[4]*.5+(.17 if k[3]<-.6 else .15 if k[3]<-.4 else .0),k[3]),Vector3.RIGHT,k[4])
	once("ys_ident",Vector3(.10,.66,-.20),Vector3.RIGHT,Vector3(0,-.3,1).normalized(),Vector2(.30,.20))
	bear(Vector3(-2.44,.60,-.24),.1,.26)
	# 양탄자, 긴 의자, 사진첩을 얹은 낮은 상
	once("ys_carpet",Vector3(-2.35,.018,-3.55),Vector3.RIGHT,Vector3.BACK,Vector2(2.35,1.80))
	piece(Vector3(-2.52,0,-2.62),PI*.5,func() -> void:
		slab("ys_velvet",Vector3(0,.26,.0),Vector3(1.66,.17,.58))
		slab("ys_dark",Vector3(0,.12,.0),Vector3(1.74,.14,.62))
		slab("ys_velvet",Vector3(0,.43,-.24),Vector3(1.66,.42,.14))
		slab("ys_dark",Vector3(0,.84,-.25),Vector3(1.74,.05,.16))
		for q: float in [-1.,1.]:
			slab("ys_dark",Vector3(q*.86,.26,.0),Vector3(.07,.36,.60))
			for w: float in [-.24,.24]:
				bar(Vector3(q*.80,0,w),Vector3(q*.80,.13,w),.05,"ys_dark"))
	town.actor("waiter_wait",Vector3(-2.40,0,-2.34),PI*.5,.0)
	slab("ys_wood",Vector3(-1.55,.36,-2.62),Vector3(.50,.04,.92))
	for k: Array in [[-.20,-.40],[.20,-.40],[-.20,.40],[.20,.40]]:
		bar(Vector3(-1.55+k[0],0,-2.62+k[1]),Vector3(-1.55+k[0],.36,-2.62+k[1]),.04,"ys_dark")
	for k: Array in [[-1.56,-2.86,.1,0.],[-1.54,-2.42,-.2,0.],[-1.55,-2.42,.15,.035]]:
		var b := Basis(Vector3.UP,PI*.5+k[2])
		block("ys_paper",Vector3(k[0],.40+k[3],k[1])-b.x*.15-b.z*.105,b.x,b.z,Vector3(.30,.03,.21))
		once("ys_album",Vector3(k[0],.432+k[3],k[1])-b.x*.15-b.z*.105,b.x,b.z,Vector2(.30,.21))
	# 난로
	lathe("ys_iron",Vector3(-.42,0,-4.02),[[0.,.20],[.04,.20],[.06,.15],[.44,.16],[.48,.19],[.52,.17],[.53,.02]])
	bar(Vector3(-.42,.52,-4.02),Vector3(-.42,LID,-4.02),.09,"ys_iron")
	town.lamp(Vector3(-.42,.34,-3.76),"ff8a40",.6,1.5)
	# 접수대와 재단기
	slab("ys_wood",Vector3(-1.72,.0,-4.42),Vector3(2.0,.94,.44))
	for i in 3:
		once("ys_panel",Vector3(-2.66+i*.64,.80,-4.196),Vector3.RIGHT,Vector3.DOWN,Vector2(.60,.62))
	slab("ys_dark",Vector3(-1.72,.94,-4.42),Vector3(2.12,.045,.54))
	town.actor("clip_snip",Vector3(-1.62,0,-4.98),0.,.0)
	slab("ys_dark",Vector3(-1.50,.985,-4.48),Vector3(.36,.025,.28))
	bar(Vector3(-1.33,1.01,-4.60),Vector3(-1.30,1.16,-4.36),.022,"ys_brass")
	once("ys_ident",Vector3(-2.18,.987,-4.56),Vector3.RIGHT,Vector3.BACK,Vector2(.32,.22))
	for i in 4:
		once("ys_ident",Vector3(-.98+i*.02,.987+i*.003,-4.52+i*.03),Vector3.RIGHT,Vector3.BACK,Vector2(.26,.18))
	lathe("ys_brass",Vector3(-2.52,.985,-4.36),[[0.,.05],[.01,.05],[.03,.035],[.045,.012],[.055,.012],[.056,.002]])
	bear(Vector3(-2.36,.985,-4.34),.3,.20)
	# 접수대 뒤: 봉투 칸과 시계
	slab("ys_dark",Vector3(-1.90,1.12,-5.30),Vector3(1.86,1.02,.16))
	for i in 3:
		once("ys_dpe",Vector3(-2.80+i*.60,2.10,-5.215),Vector3.RIGHT,Vector3.DOWN,Vector2(.58,.96))
	once("ys_clock",Vector3(-2.12,2.66,-5.36),Vector3.RIGHT,Vector3.DOWN,Vector2(.44,.44))
	# 벽을 메운 사진. 왼쪽 벽과 뒷벽, 계단 옆구리
	gallery(Vector3(-x+.01,1.02,-.95),Vector3.FORWARD,3.30,[.40,.52,.40],1)
	gallery(Vector3(-.52,.99,-5.39),Vector3.RIGHT,2.42,[.44,.54,.44],4)
	slab("ys_wood",Vector3(2.06,0,-3.98),Vector3(.05,.42,3.20))
	for i in 10:
		var z := -2.62-i*.2625
		var h := minf((i+1)*F2/12.+.12,LID)
		wall("ys_wall",Vector2(2.04,z-.2625),Vector2(2.04,z),0.,h)
		wall("ys_wall",Vector2(2.08,z),Vector2(2.08,z-.2625),0.,h)
	gallery(Vector3(2.035,.50,-5.34),Vector3.BACK,1.92,[.42],2)
	gallery(Vector3(2.035,.98,-5.34),Vector3.BACK,1.40,[.46],7)
	gallery(Vector3(2.035,1.50,-5.34),Vector3.BACK,.94,[.44],3)
	gallery(Vector3(2.035,2.00,-5.34),Vector3.BACK,.52,[.42],9)
	town.actor("caller2_admire",Vector3(1.40,0,-4.42),PI*.5,.0)
	town.crate("ys_notice","ys_wood",Vector3(x-.03,1.62,-1.75),.02,-PI*.5)
	# 계단
	for i in 12:
		var z := -2.36-i*.2658
		var y := (i+1)*F2/12.
		slab("ys_wood",Vector3(2.49,y-.035,z-.13),Vector3(.84,.035,.29))
		slab("ys_dark",Vector3(2.49,i*F2/12.,z-.014),Vector3(.82,F2/12.-.03,.018))
	bar(Vector3(2.10,.94,-2.38),Vector3(2.10,F2+.86,-5.54),.05,"ys_dark")
	lathe("ys_dark",Vector3(2.10,0,-2.38),[[0.,.07],[.10,.07],[.12,.045],[.80,.045],[.86,.07],[.96,.06],[1.02,.01]])
	lamp_(Vector3(-1.30,2.06,-2.72),LID,1.25,3.2,true)
	lamp_(Vector3(.55,2.10,-3.95),LID,1.15,3.2,true)
	lamp_(Vector3(-1.70,2.12,-4.72),LID,.9,2.4)
	lamp_(Vector3(1.40,2.20,-1.45),LID,.9,2.6)
	town.lamp(Vector3(2.5,F2+1.,-4.6),"ffd6a0",.7,2.8)
	town.lamp(Vector3(-1.02,1.95,-.45),"ffc884",1.5,2.4)
	# 진열창 사진에 해가 바로 닿으면 얼굴이 하얗게 날아간다. 보이지 않는 가림판이 사진 몫의 햇살만 막는다
	var blind := MeshInstance3D.new()
	blind.name = "blind"
	var board := BoxMesh.new()
	board.size = Vector3(2.50,1.62,.02)
	blind.mesh = board
	blind.position = Vector3(-1.68,1.28,.30)
	blind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	town.stage.add_child(blind)
	ray = beam(Vector3(-4.6,4.4,4.6),Vector3(-.6,.4,-2.9),12.,8.,ROOM,ROOM)

# ---- 위층: 유리 지붕 밑의 사진방
func daylight(_node: Node3D) -> void:
	const Z := -.09
	var x := HALF
	deck("ys_floor",-x,2.04,BACK,Z,F2)
	deck("ys_floor",2.04,x,-2.36,Z,F2)
	deck("ys_floor",2.04,x,BACK,-5.54,F2)
	deck("ys_ceil",-x,x,BACK,FALL,TOP)
	wall("ys_room",Vector2(-x,Z),Vector2(-x,BACK),F2-.2,EAVE)
	wall("ys_room",Vector2(x,BACK),Vector2(x,Z),F2-.2,EAVE)
	wall("ys_room",Vector2(-x,FALL),Vector2(-x,BACK),EAVE,TOP)
	wall("ys_room",Vector2(x,BACK),Vector2(x,FALL),EAVE,TOP)
	sheet_("ys_room",Vector3(-x,EAVE,Z),Vector3(-x,EAVE,FALL),Vector3(-x,TOP,FALL),Vector3(-x,EAVE+.01,Z))
	sheet_("ys_room",Vector3(x,EAVE,FALL),Vector3(x,EAVE,Z),Vector3(x,EAVE+.01,Z),Vector3(x,TOP,FALL))
	wall("ys_room",Vector2(-x,BACK),Vector2(x,BACK),F2,TOP)
	wall("ys_wood",Vector2(x,Z),Vector2(-x,Z),F2,EAVE)
	slab("ys_dark",Vector3(0,EAVE-.03,Z-.06),Vector3(x*2.,.05,.16))
	slab("ys_dark",Vector3(0,TOP-.16,FALL),Vector3(x*2.,.18,.16))
	for z: float in [-4.5]:
		slab("ys_dark",Vector3(0,TOP-.15,z),Vector3(x*2.,.15,.14))
	# 유리 밑으로 치는 광목. 빛을 고르느라 자락마다 걷은 만큼이 다르다
	var lo := Vector3(0,EAVE+.02,-.16)
	var hi := Vector3(0,TOP-.12,FALL+.02)
	for i in 6:
		var a := -2.86+i*.955
		var t0: float = [.44,.30,.62,.50,.26,.70][i]
		var o := func(u: float,q: float) -> Vector3: return lo.lerp(hi,u)+Vector3.RIGHT*q
		sheet_("ys_blind",o.call(t0,a+.93),o.call(t0,a),o.call(1.,a),o.call(1.,a+.93))
		sheet_("ys_blind",o.call(t0,a),o.call(t0,a+.93),o.call(1.,a+.93),o.call(1.,a))
		bar(o.call(t0,a),o.call(t0,a+.93),.03,"ys_dark")
		bar(o.call(t0,a+.46),o.call(t0,a+.46)+Vector3.DOWN*.20,.005,"ys_iron")
	for q: float in [-2.88,-.95,.96,2.88]:
		bar(lo+Vector3.RIGHT*q,hi+Vector3.RIGHT*q,.012,"ys_iron")
	# 배경 그림. 왼쪽 벽에 걸어 바닥까지 끌어 내렸다
	var d := Vector3(-2.72,F2+2.86,-2.68)
	once("ys_drop0",d,Vector3.FORWARD,Vector3.DOWN,Vector2(2.96,2.84))
	once("ys_drop1",Vector3(-2.72,F2+.012,-2.68),Vector3.FORWARD,Vector3.RIGHT,Vector2(2.96,.02))
	for k: Array in [[-2.70,2.90,.07],[-2.80,3.02,.09],[-2.62,3.03,.08]]:
		bar(Vector3(k[0],F2+k[1],-2.70),Vector3(k[0],F2+k[1],-5.74),k[2],"ys_dark" if k[2]<.08 else "ys_paper")
	once("ys_carpet",Vector3(-2.60,F2+.012,-5.40),Vector3.RIGHT,Vector3.BACK,Vector2(2.10,2.50))
	# 찍히는 가족
	town.actor("papa_pose",Vector3(-1.98,F2+.01,-4.47),PI*.5,.0)
	town.actor("mama_pose",Vector3(-1.98,F2+.01,-3.71),PI*.5,.0)
	town.actor("nana_pose",Vector3(-1.52,F2+.01,-4.23),PI*.5,.0)
	town.actor("tot_pose",Vector3(-1.40,F2+.01,-3.67),PI*.5,.0)
	piece(Vector3(-1.56,F2,-4.23),PI*.5,func() -> void:
		slab("ys_velvet",Vector3(0,.38,0),Vector3(.50,.09,.46))
		slab("ys_dark",Vector3(0,.31,0),Vector3(.54,.07,.50))
		slab("ys_velvet",Vector3(0,.56,-.23),Vector3(.40,.50,.05))
		for s: float in [-1.,1.]:
			bar(Vector3(s*.25,0,.22),Vector3(s*.25,.64,.22),.045,"ys_dark")
			bar(Vector3(s*.25,0,-.24),Vector3(s*.25,1.14,-.26),.045,"ys_dark")
			bar(Vector3(s*.25,.64,.24),Vector3(s*.25,.66,-.24),.05,"ys_dark")
			lathe("ys_dark",Vector3(s*.25,1.13,-.26),[[0.,.03],[.03,.035],[.07,.004]])
		slab("ys_dark",Vector3(0,1.04,-.25),Vector3(.50,.08,.05)))
	# 커다란 나무 사진기
	var e := EYE_
	piece(Vector3(e.x,F2,e.z),-PI*.5,func() -> void:
		slab("ys_dark",Vector3(0,.0,.22),Vector3(.62,.06,.10))
		slab("ys_dark",Vector3(0,.0,-.42),Vector3(.62,.06,.10))
		for s: float in [-1.,1.]:
			bar(Vector3(s*.26,.05,.22),Vector3(s*.20,.90,.05),.05,"ys_wood")
			bar(Vector3(s*.26,.05,-.42),Vector3(s*.20,.90,-.24),.05,"ys_wood")
			bar(Vector3(s*.24,.40,.16),Vector3(s*.24,.40,-.36),.035,"ys_wood")
			lathe("ys_brass",Vector3(s*.27,.0,.22),[[0.,.03],[.05,.03]])
		bar(Vector3(0,.30,-.10),Vector3(0,.92,-.10),.06,"ys_brass")
		slab("ys_wood",Vector3(0,.90,-.10),Vector3(.44,.05,.74))
		slab("ys_brass",Vector3(-.16,.952,-.10),Vector3(.015,.012,.72))
		slab("ys_brass",Vector3(.16,.952,-.10),Vector3(.015,.012,.72))
		# 앞판과 주름상자, 뒤판의 젖빛 유리
		boxed("ys_lens","ys_wood",Vector3(0,.96,.22),.05,0.,Vector2(.44,.44))
		tube(Vector3(0,1.18,.24),Vector3(0,1.18,.36),.080,.080,"ys_dark","",18)
		tube(Vector3(0,1.18,.34),Vector3(0,1.18,.375),.090,.094,"ys_brass","",18)
		once("ys_eye",Vector3(-.085,1.265,.355),Vector3.RIGHT,Vector3.DOWN,Vector2(.17,.17))
		for i in 7:
			var w := .36+.018*i
			slab("ys_bellows",Vector3(0,1.18-w*.5,.165-i*.055),Vector3(w,w,.034))
			slab("ys_iron",Vector3(0,1.18-w*.5+.02,.14-i*.055),Vector3(w-.04,w-.04,.022))
		slab("ys_wood",Vector3(0,.95,-.27),Vector3(.52,.50,.05))
		once("ys_ground",Vector3(.20,1.38,-.297),Vector3.LEFT,Vector3.DOWN,Vector2(.40,.40))
		# 걷어 둔 검은 천
		slab("ys_cloth",Vector3(0,1.42,-.20),Vector3(.60,.05,.34))
		sheet_("ys_cloth",Vector3(-.31,1.04,-.02),Vector3(-.31,1.04,-.36),Vector3(-.30,1.46,-.36),Vector3(-.30,1.46,-.02))
		sheet_("ys_cloth",Vector3(.31,.98,-.36),Vector3(.31,.98,-.02),Vector3(.30,1.46,-.02),Vector3(.30,1.46,-.36)))
	town.actor("yanase_shoot",Vector3(1.20,F2,-4.09),-PI*.5,.0)
	# 불을 터뜨리는 등 둘
	for k: Array in [[Vector3(-1.20,F2+2.05,-5.80),2.2],[Vector3(-1.05,F2+2.0,-2.35),-1.0]]:
		var c: Vector3 = k[0]
		var aim := (Vector3(-1.8,F2+1.1,-4.05)-c).normalized()
		bar(Vector3(c.x,F2,c.z),c,.035,"ys_iron")
		for i in 3:
			var a := TAU*i/3.+.4
			bar(Vector3(c.x,F2+.42,c.z),Vector3(c.x+cos(a)*.34,F2+.01,c.z+sin(a)*.34),.025,"ys_iron")
		tube(c-aim*.10,c+aim*.16,.06,.23,"ys_iron","",16)
		tube(c+aim*.165,c+aim*.150,.215,.215,"ys_flash","ys_flash",16)
		var light := OmniLight3D.new()
		light.position = c+aim*.35
		light.light_color = Color("fff2dc")
		light.omni_range = 7.
		light.omni_attenuation = .7
		light.light_energy = 0.
		light.light_cull_mask = UP
		light.shadow_enabled = false
		town.stage.add_child(light)
		burst.append(light)
	# 뒷벽: 빌려 입는 나들이옷과 소품
	bar(Vector3(-2.80,F2+1.94,BACK+.20),Vector3(-.50,F2+1.94,BACK+.20),.04,"ys_dark")
	for i in 3:
		once("ys_robe%d"%i,Vector3(-2.78+i*.78,F2+1.90,BACK+.16+i*.03),Vector3.RIGHT,Vector3.DOWN,Vector2(1.18,1.30))
	slab("ys_dark",Vector3(.62,F2,BACK+.24),Vector3(1.60,.80,.40))
	slab("ys_wood",Vector3(.62,F2+.80,BACK+.24),Vector3(1.68,.04,.46))
	for i in 2:
		once("ys_panel",Vector3(-.12+i*.76,F2+.72,BACK+.445),Vector3.RIGHT,Vector3.DOWN,Vector2(.72,.62))
	bear(Vector3(.10,F2+.84,BACK+.26),.1,.32)
	bear(Vector3(.40,F2+.84,BACK+.22),-.2,.24)
	lathe("ys_velvet",Vector3(.72,F2+.84,BACK+.26),[[0.,.03],[.05,.09],[.13,.10],[.19,.07],[.22,.01]])
	for i in 4:
		block("ys_album",Vector3(.92+i*.012,F2+.84+i*.035,BACK+.12),Vector3.RIGHT,Vector3.BACK,Vector3(.32,.033,.24))
	gallery(Vector3(-.10,F2+1.30,BACK+.01),Vector3.RIGHT,2.45,[.42,.36],5)
	# 앞쪽: 손질하는 책상과 말아 둔 배경 종이
	slab("ys_wood",Vector3(-1.45,F2+.70,-.50),Vector3(1.50,.04,.52))
	for k: Array in [[-2.12,-.70],[-.78,-.70],[-2.12,-.30],[-.78,-.30]]:
		bar(Vector3(k[0],F2,k[1]),Vector3(k[0],F2+.70,k[1]),.05,"ys_dark")
	for i in 5:
		once("ys_ident",Vector3(-2.02+i*.22,F2+.742+i*.001,-.66+(i%2)*.10),Vector3.RIGHT,Vector3.BACK,Vector2(.20,.14))
	piece(Vector3(-1.10,F2+.74,-.44),PI,func() -> void:
		slab("ys_wood",Vector3(0,0,0),Vector3(.44,.03,.36))
		slab("ys_wood",Vector3(0,.03,-.10),Vector3(.40,.34,.02))
		once("ys_ground",Vector3(-.15,.34,-.086),Vector3.RIGHT,Vector3.DOWN,Vector2(.30,.28)))
	for k: Array in [[2.72,BACK+.20,"ys_paper",2.0],[2.56,BACK+.16,"ys_room",1.8],[2.76,BACK+.40,"ys_drop1",1.9]]:
		bar(Vector3(k[0],F2,k[1]),Vector3(k[0]-.04,F2+k[3],k[1]+.03),.10,k[2])
	for s: float in [0.,1.]:      # 난간 모양의 소품
		slab("ys_trim",Vector3(.75+s*.0,F2+(.0 if s==0. else .74),-1.86),Vector3(1.0,.07,.20))
	for i in 5:
		lathe("ys_trim",Vector3(.35+i*.20,F2+.07,-1.86),[[0.,.05],[.05,.05],[.09,.03],[.26,.065],[.44,.03],[.60,.05],[.67,.05]])
	# 층계참 난간
	for i in 13:
		var z := -2.40-i*.262
		bar(Vector3(2.04,F2,z),Vector3(2.04,F2+.86,z),.05 if i%4==0 else .02,"ys_dark")
	bar(Vector3(2.04,F2+.86,-2.38),Vector3(2.04,F2+.86,-5.54),.05,"ys_dark")
	bar(Vector3(2.04,F2+.86,-2.38),Vector3(x,F2+.86,-2.38),.05,"ys_dark")
	lamp_(Vector3(.9,F2+2.35,-5.5),TOP,1.1,3.4)
	town.lamp(Vector3(-.9,F2+2.3,-3.8),"ffe6c4",2.0,4.2)
	town.lamp(Vector3(1.4,F2+2.2,-2.6),"ffdcae",1.7,4.2,true)
	town.lamp(Vector3(.6,F2+2.0,-5.2),"ffd6a0",1.0,3.2)
	dusk = beam(Vector3(-4.8,F2+5.4,6.4),Vector3(-.8,F2+.6,-3.9),15.,10.,UP,UP)

# ---- 문. 안으로 열리는 외짝문
func entrance() -> void:
	gate = Node3D.new()
	gate.position = Vector3(PORCH[1],.03,-.06)
	add_child(gate)
	town.stage = gate
	town.bins = {}
	var s := Vector2(.96,2.30)
	once("ys_door",Vector3(-s.x,s.y,.02),Vector3.RIGHT,Vector3.DOWN,s)
	once("ys_door",Vector3(0,s.y,-.02),Vector3.LEFT,Vector3.DOWN,s)
	for x: float in [0.,-s.x]:
		slab("ys_wood",Vector3(x,0,0),Vector3(.012,s.y,.04))
	town.pack()
	for child in gate.get_children():
		child.layers = 4|ROOM
		child.set_instance_shader_parameter("fold",Vector4(0,0,1.2,-2.))
	pane(Vector3(-s.x+.13,s.y-.13,0),Vector3.RIGHT,Vector2(s.x-.26,1.32),gate)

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
	return near and p.z<.75 and p.z>BACK and absf(p.x)<3. and p.y<7.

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
		wanted = p.z>-1.5 and p.z<(1.6 if not wanted else 1.9) and absf(p.x-1.42)<(.9 if p.z>0. else 1.0) and p.y<2.5
	gap = move_toward(gap,1. if wanted else 0.,delta/1.0)
	settle()
	var clock: float = town.clock
	var now: float = floorf(clock*15.)/15.
	for i in hung_.size():
		hung_[i].rotation.z = .010*sin(now*.7+i*2.1)
	# 번쩍. 사람 그림의 0.70 과 같은 때
	var t := fposmod(clock,12.)-FLASH*12.
	var f := exp(-t*9.) if t>=0. else 0.
	for light in burst:
		light.light_energy = 3.2*f
		light.visible = f>.004
	ray.light_energy = 8.*(1.+.04*sin(now*.5))
	dusk.light_energy = 11.*(1.+.05*sin(now*.41))

func settle() -> void:
	gate.rotation.y = -1.5*ease_door(gap)
