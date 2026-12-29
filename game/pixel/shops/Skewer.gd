extends "res://pixel/Shop.gd"
## 꼬치구이집 鳥ごよみ. 그을린 삼나무 이층집이다. 길가 유리 안에서 숯불에 꼬치를 굽고, 안쪽 계단을 거리 쪽으로 되올라가면 의자와 탁자를 촘촘히 놓고 손님이 가득한 방이다.
## 석쇠는 창에 바싹 붙어 있어, 굽는 사람이 제자리에서 팔을 뻗어 창턱 너머 손님에게 꼬치를 건넨다(두 사람의 그림은 같은 때에 돈다).
## 볼거리는 연기가 가는 길이다. 석쇠에서 핀 연기는 후드로만 빨려 들고(draft.gdshader), 덕트는 벽을 뚫고 나가 송풍기를 지나 기와 처마와 상점가 지붕을 차례로 뚫는다.
## 지붕 밖 굴뚝에서 나온 연기는 유리 지붕 너머로 보인다(vent.gdshader). 시장 안에는 연기가 없다.
## 이 노드의 +z 가 거리, +x 가 서쪽이다.
const LOT := [14.9,20.4,1]
const WALK := [Vector2(19.05,2.00),Vector2(19.05,5.00),Vector2(18.65,7.20),Vector2(18.65,9.90),Vector2(19.90,9.95),Vector2(19.90,6.75),Vector2(15.50,6.70),Vector2(17.18,6.70),Vector2(17.18,9.85),Vector2(17.18,6.70),Vector2(19.90,6.75),Vector2(19.90,9.95),Vector2(18.65,9.90),Vector2(18.65,7.20),Vector2(19.05,5.00),Vector2(19.05,2.00)]
const FILM := {"clock":4.,"take":[[0,Vector3(20.25,1.60,0.20),Vector3(17.25,3.60,4.20)],[3.6,Vector3(17.05,1.60,0.60),Vector3(16.15,5.60,3.80)],[6.4,Vector3(16.75,1.60,1.30),Vector3(16.15,8.00,2.60)],[9,Vector3(17.10,1.60,1.70),Vector3(16.35,3.00,4.10)],[12,Vector3(17.40,1.60,2.70),Vector3(16.35,1.22,4.30)],[17,Vector3(17.30,1.60,2.95),Vector3(16.30,1.18,4.25)],[19,Vector3(18.25,1.60,2.50),Vector3(18.95,1.50,4.80)],[21,Vector3(19.05,1.60,2.90),Vector3(19.00,1.50,6.70)],[24,Vector3(19.05,1.60,4.80),Vector3(17.45,1.30,6.60)],[28,Vector3(18.85,1.60,5.70),Vector3(16.05,1.60,5.10)],[33,Vector3(18.65,1.60,6.10),Vector3(15.95,2.10,4.90)],[37,Vector3(18.60,1.60,7.60),Vector3(16.85,1.40,6.40)],[41,Vector3(18.65,1.60,9.50),Vector3(19.25,1.40,10.40)],[43.5,Vector3(19.65,1.60,9.95),Vector3(19.90,1.60,8.60)],[45,Vector3(19.90,1.60,9.85),Vector3(19.90,2.60,7.60)],[50,Vector3(19.90,4.55,6.85),Vector3(18.40,4.10,5.00)],[54,Vector3(19.10,4.55,6.75),Vector3(19.00,3.85,5.00)],[58,Vector3(18.30,4.55,6.72),Vector3(17.60,3.90,5.00)],[62,Vector3(17.35,4.55,6.80),Vector3(16.20,3.80,5.10)],[66,Vector3(17.18,4.55,6.90),Vector3(17.60,3.90,8.60)],[70,Vector3(17.18,4.55,8.00),Vector3(18.40,3.80,8.90)],[74,Vector3(17.18,4.55,9.40),Vector3(16.20,3.85,8.60)],[80,Vector3(17.18,4.55,9.80),Vector3(17.75,4.00,5.60)]]}
const ROOM := 8192       # 술 가게·꽃집과 같은 층을 쓴다. 스무 걸음쯤 떨어져 서로 비치지 않는다
const UP := 32768
const F2 := 2.95
const LID := 2.72        # 아래층 천장
const TOP := 5.45
const HALF := 2.68
const BACK := -6.3
const PORCH := [-1.93,-.87]
const FIRE := Vector3(1.60,1.02,-.29)      # 석쇠 한가운데
const PIPE := .17        # 덕트 반지름
const OUT := .46         # 벽 밖으로 나온 덕트의 자리
# 발 디딜 자리 [x0, x1, za, zb, za 의 높이, zb 의 높이, 단 수]
const WAYS := [
	[-2.7,2.7,.7,.95,0.,0.,0],[-1.62,-1.18,-.8,.95,0.,0.,0],[-1.55,-.52,-5.95,-.70,0.,0.,0],[-2.45,-.52,-5.98,-5.45,0.,0.,0],
	[-2.45,-2.05,-5.5,-2.75,0.,F2,11],[-2.45,2.3,-2.80,-2.12,F2,F2,0],[.22,.72,-5.75,-2.12,F2,F2,0]]
const CORDS := 38        # 새끼줄 발의 가닥과 마디
const KNOTS := 7
var floors: Array[Node3D] = []
var door: Node3D
var ray: SpotLight3D
var ember: OmniLight3D
var fan: Node3D
var crate_: Node3D
var chain: Node3D
var lamps: Array[Node3D] = []
var smoke: Array[ShaderMaterial] = []
var cords: MultiMesh
var knot := PackedVector3Array()
var last := PackedVector3Array()
var was := Vector3.INF
var spare := 0.
var dice := RandomNumberGenerator.new()

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "skewer"
	own = true
	deep = -BACK
	position = at
	rotation.y = PI
	name = "skewer"
	dice.seed = 41
	town.street.add_child(self)
	var kept: Dictionary = town.bins
	town.eye.cull_mask |= ROOM|UP
	town.under.cull_mask |= ROOM|UP
	storey(1,0.,front_)
	storey(ROOM,1.25,ground_)
	storey(UP,1.3,upper_)
	flue()
	ropes()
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

# o 는 뒤 왼쪽 아래 귀, r 은 앞에서 볼 때 오른쪽, out 은 앞. s 는 너비·높이·깊이
func block(title: String,o: Vector3,r: Vector3,out: Vector3,s: Vector3) -> void:
	var up := Vector3.UP
	var j := Vector2(dice.randf(),dice.randf())
	town.face(title,o+out*s.z+up*s.y,r,-up,Vector2(s.x,s.y),j)
	town.face(title,o+up*s.y,r,out,Vector2(s.x,s.z),j)
	town.face(title,o+out*s.z,r,-out,Vector2(s.x,s.z),j)
	town.face(title,o+up*s.y,out,-up,Vector2(s.z,s.y),j)
	town.face(title,o+r*s.x+out*s.z+up*s.y,-out,-up,Vector2(s.z,s.y),j)

func bar(a: Vector3,b: Vector3,w := .03,title := "yt_iron") -> void:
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

func hung(at: Vector3,from: float,energy: float,reach: float,shadow := false) -> void:
	var node := piece(Vector3(at.x,from,at.z),0.,func() -> void:
		var h: float = town.extent("yt_lamp").y
		slab("yt_iron",Vector3(0,at.y+h-.02-from,0),Vector3(.012,from-at.y-h+.02,.012))
		town.loose("yt_lamp",Vector3(0,at.y-from,0))
		town.lamp(Vector3(0,at.y-from-.03,0),"ffcf90",energy,reach,shadow))
	for child in node.get_children():
		if child is GeometryInstance3D:
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamps.append(node)

func rail(a: Vector3,b: Vector3) -> void:
	var up := Vector3.UP
	bar(a+up*.92,b+up*.92,.055,"yt_beam")
	bar(a+up*.12,b+up*.12,.022)
	var n := int(a.distance_to(b)/.13)
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		bar(p,p+up*.92,.05 if i%n==0 else .016,"yt_beam" if i%n==0 else "yt_iron")

# 네 귀를 바로 주는 면. 후드처럼 비스듬한 판에 쓴다. 그림은 미터 그대로 깔린다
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

# 둥근 관 한 토막. 끝마다 이음 띠를 두른다. ends 가 있으면 비스듬히 자른 면의 방향이다
func tube(title: String,a: Vector3,b: Vector3,r: float,cut_a := Vector3.ZERO,cut_b := Vector3.ZERO,shift := 0.) -> void:
	town.skin(title)
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = town.bins[title]
	var s: Vector2 = town.extent(title)
	var d := (b-a).normalized()
	var u := d.cross(Vector3.RIGHT if absf(d.x)<.8 else Vector3.UP).normalized()
	var w := d.cross(u)
	const N := 14
	for i in N:
		var v := []
		for k: Array in [[0,i],[0,i+1],[1,i+1],[1,i]]:
			var t: float = TAU*k[1]/N
			var o := u*cos(t)+w*sin(t)
			var p: Vector3 = (a if k[0]==0 else b)+o*r
			var cut: Vector3 = cut_a if k[0]==0 else cut_b
			if cut!=Vector3.ZERO:
				p -= d*((o*r).dot(cut)/d.dot(cut))
			v.append([p,o,Vector2(k[1]/float(N)*roundf(maxf(TAU*r/s.x,1.)),(a.distance_to(b)*k[0]+shift)/s.y)])
		for j: int in [0,2,1,0,3,2]:
			tool.set_normal(v[j][1])
			tool.set_tangent(Plane((-u*sin(TAU*i/N)+w*cos(TAU*i/N)).normalized(),1.))
			tool.set_uv(v[j][2])
			tool.add_vertex(v[j][0])

# 관을 꺾는 이음. 세 토막을 비스듬히 잘라 잇는다
func elbow(c: Vector3,from: Vector3,to: Vector3,r: float,bend: float) -> void:
	var a := c-from*bend
	var b := c+to*bend
	var m := (from+to).normalized()
	var p := a+from*bend*.41
	var q := b-to*bend*.41
	var j1 := (from+m).normalized()
	var j2 := (m+to).normalized()
	tube("yt_duct",a,p,r,Vector3.ZERO,j1)
	tube("yt_duct",p,q,r,j1,j2,.2)
	tube("yt_duct",q,b,r,j2,Vector3.ZERO,.5)
	for k: Array in [[a,from],[b,to]]:
		tube("yt_band",k[0]-k[1]*.03,k[0]+k[1]*.03,r+.012)

func pipe(a: Vector3,b: Vector3,r: float,every := .92) -> void:
	tube("yt_duct",a,b,r)
	var l := a.distance_to(b)
	var n := maxi(1,roundi(l/every))
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		var d := (b-a).normalized()*.03
		tube("yt_band",p-d,p+d,r+.012)

func skewer(at: Vector3,turned: float,kind: int) -> void:
	var b := Basis(Vector3.UP,turned)
	bar(at+b*Vector3(0,0,.13),at-b*Vector3(0,0,.10),.006,"yt_stick")
	for i in 4:
		var title: String = "yt_leek" if kind==1 and i%2 else ["yt_meat","yt_salt","yt_meat"][kind%3]
		var o := at+b*Vector3(0,0,-.075+i*.042)
		var w := dice.randf_range(.032,.042)
		block(title,o-b*Vector3(w*.5,.012,.017),b.x,b.z,Vector3(w,.026,.036))

func bottle(kind: int,at: Vector3) -> void:
	var n := "yt_bottle%d"%kind
	var s: Vector2 = town.extent(n)
	for k in 2:
		var b := Basis(Vector3.UP,k*PI*.5+.3)
		town.face(n,at-b.x*s.x*.5+Vector3.UP*s.y,b.x,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)

func mug(at: Vector3) -> void:
	slab("yt_beer",at,Vector3(.075,.115,.075))
	bar(at+Vector3(.05,.03,0),at+Vector3(.05,.09,0),.012,"yt_plate")

func dish(at: Vector3,n: int) -> void:
	town.face("yt_plate",at+Vector3(-.13,.022,-.09),Vector3.RIGHT,Vector3.BACK,Vector2(.26,.18),Vector2.ZERO,null,Vector2i.ONE,true)
	slab("yt_plate",at,Vector3(.22,.02,.14))
	for i in n:
		skewer(at+Vector3(-.07+i*.05,.036,.01),.12*(i-1),i)

# ---- 거리에서 보이는 겉
func front_(node: Node3D) -> void:
	# 위층 널벽. 창과 덕트 자리를 비운다
	wall("yt_cedar",Vector2(-2.75,0),Vector2(2.75,0),2.76,7.,[[.62,4.10,3.32,4.92]])
	wall("yt_cedar",Vector2(-2.75,0),Vector2(2.75,0),0.,2.76,[[.82,1.88,0.,2.32],[2.16,3.28,1.00,2.32],[3.52,5.22,1.00,2.20]])
	for x: float in [-2.68,-1.98,-.82,.66,2.62]:
		slab("yt_beam",Vector3(x,0,.0),Vector3(.13,2.80,.16))
	slab("yt_beam",Vector3(0,2.32,.02),Vector3(5.5,.12,.12))
	slab("yt_beam",Vector3(0,5.05,.03),Vector3(5.5,.14,.14))
	slab("yt_beam",Vector3(0,6.80,.05),Vector3(5.5,.20,.20))
	# 기와를 얹은 처마. 덕트가 지나는 자리에는 함석을 댄다
	var a := Vector3(-2.75,2.62,1.02)
	var b := Vector3(2.75,2.62,1.02)
	var rise := Vector3(0,.46,-1.02)
	sheet_("yt_tile",a,b,b+rise,a+rise)
	sheet_("yt_beam",b+Vector3.DOWN*.05,a+Vector3.DOWN*.05,a+rise+Vector3.DOWN*.05,b+rise+Vector3.DOWN*.05)
	slab("yt_beam",Vector3(0,2.55,1.0),Vector3(5.5,.09,.05))
	for i in 12:
		var x := -2.62+i*.476
		bar(Vector3(x,2.55,.98),Vector3(x,2.97,.02),.045,"yt_beam")
	for i in 20:      # 처마 끝의 둥근 기와
		town.face("yt_iron",Vector3(-2.68+i*.2766,2.70,1.03),Vector3.RIGHT,Vector3.DOWN,Vector2(.10,.09))
	# 위층 창의 난간과 반쯤 연 장지
	for k: Array in [[-2.13,.012],[-1.26,-.03],[.47,.012]]:
		town.face("yt_shoji",Vector3(k[0],4.90,-.10+k[1]),Vector3.RIGHT,Vector3.DOWN,Vector2(.875,1.56),Vector2.ZERO,null,Vector2i.ONE,true)
	slab("yt_wood",Vector3(-.39,3.27,.02),Vector3(3.6,.07,.22))
	slab("yt_wood",Vector3(-.39,4.92,.0),Vector3(3.6,.07,.18))
	slab("yt_wood",Vector3(-.39,3.74,.24),Vector3(3.6,.05,.05))
	slab("yt_wood",Vector3(-.39,3.32,.24),Vector3(3.6,.04,.05))
	for i in 25:
		slab("yt_wood",Vector3(-2.16+i*.1475,3.34,.24),Vector3(.022 if i%6 else .05,.41,.022))
	# 간판과 초롱
	town.crate("yt_name","yt_beam",Vector3(-.40,5.30,.10),.07,0.,false)
	for x: float in [-1.2,.4]:
		slab("yt_iron",Vector3(x,5.28,.05),Vector3(.03,.50,.08))
	piece(Vector3(-2.32,2.42,.66),0.,func() -> void:
		for k in 2:
			town.face("yt_lantern",Basis(Vector3.UP,k*PI*.5)*Vector3(-.297,-.10,0),Basis(Vector3.UP,k*PI*.5).x,Vector3.DOWN,town.extent("yt_lantern"),Vector2.ZERO,null,Vector2i.ONE,true)
		slab("yt_iron",Vector3(0,-.10,0),Vector3(.012,.24,.012)))
	town.lamp(Vector3(-2.2,1.95,.95),"ff9a5a",1.0,2.6)
	# 아래층: 살창과 굽는 유리칸
	for i in 8:
		slab("yt_wood",Vector3(-.50+i*.142,1.0,-.02),Vector3(.03,1.34,.05))
	slab("yt_wood",Vector3(-.03,.96,.04),Vector3(1.30,.06,.24))
	slab("yt_steel",Vector3(1.62,.94,.09),Vector3(1.80,.05,.30))
	for x: float in [.78,1.62,2.45]:
		slab("yt_steel",Vector3(x,1.0,-.01),Vector3(.035,1.2,.05))
	pane(Vector3(-.59,2.32,-.06),Vector3.RIGHT,Vector2(1.12,1.32),node)
	pane(Vector3(1.62,2.20,-.05),Vector3.RIGHT,Vector2(.85,1.20),node)      # 왼쪽 반은 열려 있다. 여기로 건넨다
	pane(Vector3(1.60,2.20,-.02),Vector3.RIGHT,Vector2(.85,1.20),node)
	for k: Array in [[-2.05,.02,.42,.0],[-2.05,.335,.42,.05]]:
		slab("yt_crate",Vector3(-2.36+k[3],k[1],.42),Vector3(.44,.312,.34))
	dish(Vector3(1.88,.99,.12),4)
	slab("yt_pot",Vector3(1.60,.99,.12),Vector3(.10,.11,.10))
	for i in 3:
		town.crate("yt_menu%d"%[0,1,2][i],"yt_wall",Vector3(-.40+i*.30,1.42,.06),.006)
	slab("yt_iron",Vector3((PORCH[0]+PORCH[1])*.5,2.12,.10),Vector3(1.12,.025,.025))
	town.face("yt_iron",Vector3(PORCH[0],.022,.04),Vector3.RIGHT,Vector3.FORWARD,Vector2(1.06,.20))
	town.actor("fetcher_take",Vector3(1.50,0,.50),PI,.0)
	town.lamp(Vector3(1.2,2.35,.75),"ffcf90",.9,2.6)
	town.lamp(Vector3(-.4,4.2,1.4),"ffd9a4",1.2,3.8)
	town.lamp(Vector3(1.6,5.6,1.5),"ffdcae",1.0,3.2)

# ---- 연기가 가는 길: 후드, 덕트, 송풍기, 지붕 뚫는 자리
func flue() -> void:
	town.bins = {}
	town.lamp_layers = 0
	var c := FIRE
	var inner := Node3D.new()
	add_child(inner)
	town.stage = inner
	# 후드. 아래로 벌어진 함석 갓이고 앞뒤 자락의 높이가 다르다
	var lo := 1.83
	var hi := 2.22
	var x0 := .72
	var x1 := 2.48
	var z0 := -.62
	var z1 := -.07
	var a := [Vector3(x0,lo,z1),Vector3(x1,lo,z1),Vector3(x1,lo,z0),Vector3(x0,lo,z0)]
	var t := [Vector3(1.22,hi,-.12),Vector3(1.98,hi,-.12),Vector3(1.98,hi,-.46),Vector3(1.22,hi,-.46)]
	for i in 4:
		var j := (i+1)%4
		sheet_("yt_tin",a[i],a[j],t[j],t[i])
		var in_: Vector3 = (Vector3(c.x,lo+.2,c.z)-(a[i]+a[j])*.5).normalized()*.012
		sheet_("yt_filter" if i in [0,2] else "yt_iron",a[j]+in_,a[i]+in_,t[i]+in_,t[j]+in_)
		# 자락에 두른 테와 기름받이 홈
		var r: Vector3 = (a[j]-a[i]).normalized()
		var out := r.cross(Vector3.UP)
		block("yt_steel",a[i]+Vector3.DOWN*.07-out*.005,r,out,Vector3(a[i].distance_to(a[j]),.075,.018))
		block("yt_iron",a[i]+Vector3.DOWN*.07-out*.045,r,out,Vector3(a[i].distance_to(a[j]),.012,.04))
		bar(a[i]+Vector3.DOWN*.02,t[i],.022,"yt_steel")
	sheet_("yt_tin",t[0],t[1],t[2],t[3])
	# 기름이 모이는 작은 통
	for x: float in [x0+.12,x1-.12]:
		bar(Vector3(x,lo-.07,z0-.01),Vector3(x,lo-.13,z0-.01),.012,"yt_iron")
		slab("yt_steel",Vector3(x,lo-.21,z0-.01),Vector3(.07,.085,.07))
	# 천장에 매단 쇠막대
	for k: Array in [[x0+.03,z0+.03],[x1-.03,z0+.03]]:
		bar(Vector3(k[0],lo,k[1]),Vector3(k[0],LID,k[1]),.014)
	# 후드 목과 덕트. 벽으로 꺾어 나간다
	const Y := 2.47
	tube("yt_band",Vector3(c.x,hi-.01,c.z),Vector3(c.x,hi+.05,c.z),PIPE+.03)
	elbow(Vector3(c.x,Y,c.z),Vector3.UP,Vector3.BACK,PIPE,.22)
	pipe(Vector3(c.x,Y,c.z+.22),Vector3(c.x,Y,.06),PIPE,.4)
	# 여닫는 판과 사슬, 덧댄 테이프
	bar(Vector3(c.x+PIPE,2.40,c.z-.02),Vector3(c.x+PIPE+.09,2.40,c.z-.02),.02,"yt_steel")
	town.pack()
	paint(inner,ROOM,1.35)
	chain = piece(Vector3(c.x+PIPE+.085,2.40,c.z-.02),0.,func() -> void:
		for i in 12:
			slab("yt_steel",Vector3(0,-.035*(i+1),0),Vector3(.014 if i%2 else .006,.03,.006 if i%2 else .014))
		slab("yt_pad",Vector3(0,-.47,0),Vector3(.025,.05,.025)))
	paint(chain,ROOM,1.35)
	# 벽 밖
	var outer := Node3D.new()
	add_child(outer)
	town.stage = outer
	town.bins = {}
	slab("yt_steel",Vector3(c.x,Y-.25,.015),Vector3(.50,.50,.03))
	for x: float in [-.21,.21]:
		for y: float in [-.21,.19]:
			slab("yt_iron",Vector3(c.x+x,Y+y,.035),Vector3(.025,.025,.015))
	pipe(Vector3(c.x,Y,.02),Vector3(c.x,Y,OUT-.22),PIPE,.4)
	elbow(Vector3(c.x,Y,OUT),Vector3.BACK,Vector3.UP,PIPE,.22)
	# 기와를 뚫는 자리의 납판
	sheet_("yt_steel",Vector3(c.x-.30,2.70,.86),Vector3(c.x+.30,2.70,.86),Vector3(c.x+.30,3.00,.18),Vector3(c.x-.30,3.00,.18))
	tube("yt_band",Vector3(c.x,2.84,OUT),Vector3(c.x,2.98,OUT),PIPE+.05)
	pipe(Vector3(c.x,Y+.22,OUT),Vector3(c.x,3.49,OUT),PIPE)
	# 송풍기 위로 다시 덕트
	pipe(Vector3(c.x,4.32,OUT),Vector3(c.x,6.98,OUT),PIPE,.88)
	for y: float in [4.62,5.52,6.40]:      # 벽에 붙잡는 띠쇠
		tube("yt_steel",Vector3(c.x,y,OUT),Vector3(c.x,y+.04,OUT),PIPE+.02)
		for x: float in [-.17,.17]:
			bar(Vector3(c.x+x,y+.02,OUT-.04),Vector3(c.x+x*1.3,y+.02,.0),.022)
	for k: Array in [[5.03,.3],[6.02,-.5]]:      # 테이프로 덧댄 이음
		tube("yt_tape",Vector3(c.x,k[0],OUT),Vector3(c.x,k[0]+.09,OUT),PIPE+.006,Vector3(k[1]*.2,1,0).normalized(),Vector3(k[1]*.2,1,0).normalized())
	slab("yt_steel",Vector3(c.x+PIPE*.72,5.70,OUT+PIPE*.72),Vector3(.02,.16,.02))      # 청소하는 뚜껑의 걸쇠
	# 상점가 지붕을 뚫는 자리: 네모 함석, 물매에 맞춘 고깔, 흘러내린 자국
	var town_roof: bool = town.canopy.has_method("bend")      # 원본 거리 지붕은 처마 쪽이 더 가파르다
	var flat: bool = town.canopy.has_method("pane")      # 처마 천장이 거의 평평한 지붕(RoofHyogo.gd)
	var tilt := Vector3(0,town.canopy.lean(OUT/2.2) if town.canopy.has_method("lean") else .057 if flat else .70 if town_roof else .43,1.).normalized()
	var m := Vector3(c.x,town.canopy.bend(1,OUT/2.2).y if town_roof else 6.85+OUT*.95/2.2,OUT)
	tube("yt_tin",Vector3(c.x,6.90,OUT),m,PIPE)
	sheet_("yt_steel",m-Vector3(.42,.035,0)-tilt*.40,m+Vector3(.42,-.035,0)-tilt*.40,m+Vector3(.42,-.035,0)+tilt*.40,m+Vector3(-.42,-.035,0)+tilt*.40)
	for x: float in [-.38,.38]:
		for d: float in [-.36,.36]:
			slab("yt_iron",m+Vector3(x,-.06,0)+tilt*d,Vector3(.03,.03,.03))
	tube("yt_tin",m-Vector3(0,.20,0),m-Vector3(0,.03,0),PIPE+.035)
	tube("yt_band",m-Vector3(0,.24,0),m-Vector3(0,.19,0),PIPE+.045)
	# 송풍기로 가는 전선
	bar(Vector3(c.x-.30,4.0,.06),Vector3(c.x-.30,4.86,.06),.014)
	bar(Vector3(c.x-.30,4.86,.06),Vector3(c.x-.95,4.86,.06),.014)
	slab("yt_steel",Vector3(c.x-.30,3.90,.05),Vector3(.10,.14,.07))
	for k in 2:
		bar(Vector3(c.x-.27+k*.55,3.46,.02),Vector3(c.x-.27+k*.55,3.46,OUT+.22),.04)
	town.pack()
	# 송풍기: 덕트를 가운데에 물린 상자. 앞판에 둥근 구멍이 뚫려 있고, 날개는 그 안 빈 자리에서 돈다. 덕트는 상자 밑과 위에서 끊긴다
	crate_ = piece(Vector3(c.x,3.50,OUT),0.,func() -> void:      # 상자는 살짝 떤다
		var h := .8125
		for x: float in [-.4275,.4275]:
			slab("yt_steel",Vector3(x,0,0),Vector3(.02,h,.46))
		for y: float in [0.,h-.02]:
			slab("yt_steel",Vector3(0,y,0),Vector3(.875,.02,.46))
		slab("yt_steel",Vector3(0,0,-.22),Vector3(.875,h,.02))
		slab("yt_iron",Vector3(0,.02,.05),Vector3(.835,h-.04,.02))      # 날개 뒤의 막이
		town.face("yt_blower",Vector3(-.4375,h,.231),Vector3.RIGHT,Vector3.DOWN,Vector2(.875,h))
		town.face("yt_blower",Vector3(.4375,h,.229),Vector3.LEFT,Vector3.DOWN,Vector2(.875,h))
		tube("yt_iron",Vector3(0,.406,.07),Vector3(0,.406,.11),.06)
		tube("yt_steel",Vector3(0,.406,.20),Vector3(0,.406,.236),.30)
		tube("yt_band",Vector3(0,h,0),Vector3(0,h+.05,0),PIPE+.03)
		tube("yt_band",Vector3(0,-.05,0),Vector3(0,.0,0),PIPE+.03)
		for i in 5:
			var x := -.22+i*.11
			var y := sqrt(.0900-x*x)
			slab("yt_iron",Vector3(x,.406-y,.245),Vector3(.010,y*2.,.010))
		slab("yt_iron",Vector3(0,.401,.252),Vector3(.60,.010,.010)))
	fan = piece(Vector3(c.x,3.50+.406,OUT+.150),0.,func() -> void:
		for i in 5:
			var spoke := TAU*i/5.
			var o := func(r: float,q: float,z: float) -> Vector3: return Vector3(cos(spoke+q)*r,sin(spoke+q)*r,z)
			var v := [o.call(.045,-.3,.012),o.call(.245,-.10,.022),o.call(.245,.62,-.022),o.call(.045,.7,-.012)]
			sheet_("yt_tin",v[0],v[1],v[2],v[3])
			sheet_("yt_tin",v[3],v[2],v[1],v[0])
		tube("yt_steel",Vector3(0,0,-.05),Vector3(0,0,.03),.05,Vector3.ZERO,Vector3.ZERO))
	# 연기
	for k: Array in [[Vector3(c.x,1.03,c.z+.07),0.,Vector2(1.55,1.16),.55,1.],[Vector3(c.x-.05,1.03,c.z-.12),.0,Vector2(1.5,1.14),.5,4.],[Vector3(c.x+.30,1.03,c.z),PI*.5,Vector2(.44,1.12),.4,7.],[Vector3(c.x-.32,1.03,c.z),PI*.5,Vector2(.44,1.12),.4,9.]]:
		var mesh := QuadMesh.new()
		mesh.size = k[2]
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.position = k[0]+Vector3.UP*k[2].y*.5
		node.rotation.y = k[1]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.layers = ROOM
		var mat := ShaderMaterial.new()
		mat.shader = load("res://pixel/draft.gdshader")
		mat.set_shader_parameter("size",k[2])
		mat.set_shader_parameter("thick",k[3])
		mat.set_shader_parameter("seed",k[4])
		node.material_override = mat
		smoke.append(mat)
		add_child(node)
	# 유리 지붕 너머로 보이는 굴뚝과 연기
	var glass := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(5.2,1.62)
	glass.mesh = plane
	var milky: bool = town.canopy.has_method("bend")
	var up := Vector3(0,.44 if milky else .70,1.6).normalized()
	glass.basis = Basis(Vector3.RIGHT,up,Vector3.RIGHT.cross(up))
	glass.position = Vector3(.4,8.13 if milky else 8.02,2.2)+up*(.83 if milky else .86)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var view := ShaderMaterial.new()
	view.shader = load("res://pixel/vent.gdshader")
	view.set_shader_parameter("milk",float(milky))
	add_child(glass)
	view.set_shader_parameter("flue",to_global(Vector3(c.x,9.3,-.6)))
	glass.material_override = view
	if town.canopy.has_method("pane"):      # 둥근 천장의 남쪽 칸 셋에 맞춘 면
		glass.mesh = town.canopy.pane(to_global(glass.position).x-2.6,to_global(glass.position).x+2.6)
		glass.global_transform = Transform3D.IDENTITY
		view.set_shader_parameter("tint",Vector3(.68,.61,.47))
		view.set_shader_parameter("mesh_",0.)
		view.set_shader_parameter("cut",float(town.canopy.has_method("lean")))

# ---- 아래층: 숯불과 카운터
func ground_(_node: Node3D) -> void:
	const Z := -.06
	deck("yt_floor",-HALF,HALF,BACK,Z,.02)
	deck("yt_ceil",-1.80,HALF,BACK,Z,LID)
	deck("yt_ceil",-HALF,-1.80,-2.70,Z,LID)
	wall("yt_soot",Vector2(-HALF,Z),Vector2(-HALF,BACK),0.,LID)
	wall("yt_soot",Vector2(HALF,BACK),Vector2(HALF,Z),0.,LID)
	wall("yt_soot",Vector2(-HALF,BACK),Vector2(HALF,BACK),0.,LID)
	for x: float in [-HALF+.05,HALF-.05]:
		for z: float in [-.14,-2.2,-4.2,BACK+.06]:
			slab("yt_beam",Vector3(x,0,z),Vector3(.12,LID,.12))
	for z: float in [-1.35,-2.6,-3.9,-5.2]:
		slab("yt_beam",Vector3(.44,LID-.15,z),Vector3(4.46,.15,.13))
	# 굽는 자리: 벽돌 대신 쇠를 두른 상, 숯, 석쇠
	slab("yt_steel",Vector3(FIRE.x,.02,FIRE.z),Vector3(1.66,.86,.42),"yt_steel")
	for i in 3:
		slab("yt_iron",Vector3(FIRE.x-.52+i*.52,.16,FIRE.z-.215),Vector3(.44,.50,.02))
		slab("yt_steel",Vector3(FIRE.x-.52+i*.52,.56,FIRE.z-.23),Vector3(.18,.025,.02))
	for z: float in [-.18,.18]:
		slab("yt_iron",FIRE+Vector3(0,-.16,z),Vector3(1.44,.17,.06))
	for x: float in [-.70,.70]:
		slab("yt_iron",FIRE+Vector3(x,-.16,0),Vector3(.06,.17,.38))
	town.face("yt_coal",FIRE+Vector3(-.67,-.045,-.15),Vector3.RIGHT,Vector3.BACK,Vector2(1.34,.30))
	for z: float in [-.10,.10]:
		slab("yt_steel",FIRE+Vector3(0,.0,z),Vector3(1.46,.018,.018))
	for i in 17:
		skewer(FIRE+Vector3(-.60+i*.075,.030,.02),PI+dice.randf_range(-.06,.06),[0,0,1,1,1,2,0][i%7])
	ember = town.lamp(FIRE+Vector3(0,.22,-.02),"ff7a34",1.5,2.3)
	town.lamp(FIRE+Vector3(-.1,.60,-.36),"ffd090",.7,2.0)
	slab("yt_pot",Vector3(2.36,.88,-.80),Vector3(.26,.24,.24))
	slab("yt_steel",Vector3(2.40,.02,-.96),Vector3(.46,.86,.76))
	town.actor("charman_grill",Vector3(1.22,.02,-.72),.22,.0)
	# 카운터. 손님 쪽은 널, 위는 오래 닦은 노송
	slab("yt_wood",Vector3(.42,.02,-2.52),Vector3(.10,.92,3.80))
	block("yt_counter",Vector3(.10,.94,-4.45),Vector3.BACK,Vector3.RIGHT,Vector3(3.85,.055,.52))
	slab("yt_counter",Vector3(.62,1.08,-2.54),Vector3(.22,.04,3.76))
	for z: float in [-.8,-2.5,-4.2]:
		slab("yt_beam",Vector3(.62,.96,z),Vector3(.06,.13,.06))
	bar(Vector3(.26,.24,-.75),Vector3(.26,.24,-4.35),.035,"yt_steel")
	for i in 5:
		var z := -1.22-i*.66
		stool(Vector3(-.12,.02,z),i%2)
	town.actor("gulper_gulp",Vector3(-.12,.02,-1.22),PI*.5,.15)
	town.actor("biter_bite",Vector3(-.12,.02,-1.88),PI*.5,.5)
	town.actor("regular_elbow",Vector3(-.12,.02,-3.20),PI*.5,.0)
	dish(Vector3(.62,1.12,-1.10),3)      # 석쇠에서 손만 뻗으면 놓이는 자리
	dish(Vector3(.34,.997,-2.02),2)
	dish(Vector3(.34,.997,-3.36),2)
	mug(Vector3(.40,.997,-1.62))
	for z: float in [-1.50,-2.60,-4.1]:
		slab("yt_stick",Vector3(.42,.997,z),Vector3(.07,.10,.07),"yt_beam")
		bar(Vector3(.42,1.09,z),Vector3(.44,1.20,z+.02),.008,"yt_stick")
		bottle(3,Vector3(.50,.92,z-.12))
	# 카운터 위로 줄지어 건 품목 쪽지
	slab("yt_wood",Vector3(.62,2.40,-2.90),Vector3(.03,.03,3.0))
	for i in 10:
		town.crate("yt_menu%d"%i,"yt_wall",Vector3(.60,1.66,-1.60-i*.29),.006,-PI*.5)
	hung(Vector3(-.10,2.02,-2.1),LID-.02,.95,3.0,true)
	hung(Vector3(-.10,2.02,-3.7),LID-.02,.85,3.0)
	# 부엌 뒤 선반
	for k: Array in [[1.20,0],[1.62,1],[2.04,2]]:
		slab("yt_wood",Vector3(HALF-.16,k[0],-3.6),Vector3(.30,.035,2.9))
		for i in 11:
			var z := -2.32-i*.25
			if k[1]==0:
				for j in 1+(i*3)%5:
					slab("yt_plate",Vector3(HALF-.17,k[0]+.036+j*.022,z),Vector3(.20,.018,.20))
			else:
				bottle((i*3+k[1])%4,Vector3(HALF-.17,k[0]+.035,z))
	slab("yt_steel",Vector3(HALF-.30,.02,-3.6),Vector3(.56,.88,2.9))
	slab("yt_iron",Vector3(HALF-.30,.86,-3.3),Vector3(.40,.045,.6))
	town.lamp(Vector3(1.9,2.2,-3.6),"ffd9a0",.8,2.8)
	# 뒷벽
	slab("yt_wood",Vector3(.70,.02,BACK+.20),Vector3(1.5,1.05,.34))
	for i in 7:
		bottle(i%4,Vector3(.14+i*.19,1.07,BACK+.20))
	town.crate("yt_upstairs","yt_wood",Vector3(-1.20,1.35,BACK+.03),.015)
	hung(Vector3(-1.3,2.05,-5.3),LID-.02,.8,2.8)
	# 거리 쪽으로 되오르는 계단
	const N := 11
	for i in N:
		var y := F2/N*(i+1)
		var c := Vector3(-2.24,y-.045,-5.5+.25*(i+.5))
		if i<N-1:
			slab("yt_wood",c,Vector3(.84,.042,.28))
			town.face("yt_tread",c+Vector3(-.42,.044,-.14),Vector3.RIGHT,Vector3.BACK,Vector2(.84,.28),Vector2.ZERO,null,Vector2i.ONE,true)
		town.face("yt_beam",c+Vector3(.42,0,-.125),Vector3.LEFT,Vector3.DOWN,Vector2(.84,F2/N-.03))
	for x: float in [-2.63,-1.82]:
		sheet_("yt_beam",Vector3(x,.0,-5.62),Vector3(x,.0,-5.30),Vector3(x,F2+.02,-2.62),Vector3(x,F2+.02,-2.94))
		sheet_("yt_beam",Vector3(x+.03,.0,-5.30),Vector3(x+.03,.0,-5.62),Vector3(x+.03,F2+.02,-2.94),Vector3(x+.03,F2+.02,-2.62))
	bar(Vector3(-1.80,.95,-5.4),Vector3(-1.80,F2+.6,-2.95),.045,"yt_wood")
	# 계단 밑: 맥주 상자와 술독
	for k: Array in [[-2.36,.02,-1.0],[-2.36,.335,-1.0],[-2.36,.65,-1.02],[-2.34,.02,-1.42],[-2.36,.335,-1.40],[-2.36,.02,-1.84]]:
		slab("yt_crate",Vector3(k[0],k[1],k[2]),Vector3(.36,.312,.40))
	for i in 3:
		bottle(i,Vector3(-2.44+i*.10,.34,-1.84))
	town.crate("yt_scroll","yt_wood",Vector3(-HALF+.02,1.25,-1.7),.012,PI*.5)
	town.lamp(Vector3(-1.4,2.2,-1.5),"ffcf90",.6,2.6)

func stool(at: Vector3,kind: int) -> void:
	slab("yt_pad" if kind else "yt_pad1",at+Vector3(0,.57,0),Vector3(.32,.06,.32))
	slab("yt_wood",at+Vector3(0,.53,0),Vector3(.30,.04,.30))
	for x: float in [-1.,1.]:
		for z: float in [-1.,1.]:
			bar(at+Vector3(x*.15,0,z*.15),at+Vector3(x*.11,.54,z*.11),.03,"yt_wood")
	for z: float in [-1.,1.]:
		bar(at+Vector3(-.14,.20,z*.14),at+Vector3(.14,.20,z*.14),.02,"yt_wood")

# ---- 위층: 의자와 탁자를 촘촘히 놓은 방. 저녁을 먹고 이차로 온 손님이 가득하다
func upper_(_node: Node3D) -> void:
	const Z := -.05
	deck("yt_wood",-1.78,HALF,BACK,-2.62,F2)
	deck("yt_wood",-HALF,HALF,-2.62,Z,F2)
	deck("yt_wood",-HALF,-1.78,BACK,-5.55,F2)
	deck("yt_ceil",-HALF-.4,HALF+.4,BACK,.0,TOP)
	wall("yt_wall",Vector2(-HALF,Z),Vector2(-HALF,BACK),LID,TOP)
	wall("yt_wall",Vector2(HALF,BACK),Vector2(HALF,Z),F2,TOP)
	wall("yt_wall",Vector2(-HALF,BACK),Vector2(HALF,BACK),F2,TOP)
	wall("yt_wall",Vector2(HALF,-.02),Vector2(-HALF,-.02),F2,TOP+.02,[[HALF-1.35,HALF+2.13,3.32,4.92]])
	# 허리 높이의 널벽. 의자 등이 닿는 자리라 닳았다
	for k: Array in [[Vector2(HALF-.02,BACK),Vector2(HALF-.02,Z)],[Vector2(-1.78,BACK+.02),Vector2(HALF,BACK+.02)],[Vector2(-HALF+.02,Z),Vector2(-HALF+.02,-2.62)]]:
		wall("yt_cedar",k[0],k[1],F2,F2+.92)
	slab("yt_beam",Vector3(HALF-.03,F2+.92,(Z+BACK)*.5),Vector3(.06,.05,Z-BACK))
	slab("yt_beam",Vector3(.45,F2+.92,BACK+.03),Vector3(4.46,.05,.06))
	for x: float in [-HALF+.05,HALF-.05]:
		for z: float in [-.12,-2.62,-4.4,BACK+.06]:
			slab("yt_beam",Vector3(x,F2,z),Vector3(.11,TOP-F2,.11))
	for z: float in [-.12,-2.62,BACK+.05]:
		slab("yt_beam",Vector3(0,4.96,z),Vector3(HALF*2.,.09,.09))
	for x: float in [-HALF+.04,HALF-.04]:
		slab("yt_beam",Vector3(x,4.96,(Z+BACK)*.5),Vector3(.07,.09,Z-BACK))
	slab("yt_wood",Vector3(-.39,3.26,-.14),Vector3(3.6,.06,.26))
	# 탁자 일곱. 넷씩 앉고, 통로는 한 사람 지나갈 만큼만 남긴다
	# 자리는 [탁자의 왼쪽인가, 창 쪽인가, 사람, 어긋나는 때]
	board(Vector3(-1.78,F2,-.88),[[1,1,"boss_cheer",0.],[1,0,"senior_laugh",.2],[0,1,"junior_cheer",0.],[0,0,"desk_cheer",0.]])
	board(Vector3(0,F2,-.88),[[1,1,"sweet_chat",0.],[0,1,"beau_elbow",.3],[1,0,"caller_call",.1],[0,0,"mason_chomp",0.]])
	board(Vector3(1.78,F2,-.88),[[1,1,"dozer_doze",0.],[1,0,"elder_pour",.4],[0,1,"eater_dig",0.],[0,0,"painter_chat",0.]])
	board(Vector3(-.80,F2,-3.62),[[1,1,"aunty_chat",0.],[1,0,"uncle_dig",.2],[0,1,"mate2_chomp",0.],[0,0,"band_laugh",0.]])
	board(Vector3(1.72,F2,-3.62),[[1,1,"mason_chomp",.5],[1,0,"painter_chat",.6],[0,0,"boss_cheer",.4]])
	board(Vector3(-.80,F2,-5.20),[[1,0,"eater_dig",.5],[0,1,"beau_elbow",.7],[0,0,"senior_laugh",.6]])
	board(Vector3(1.72,F2,-5.20),[[1,1,"sweet_chat",.4],[1,0,"elder_pour",.8],[0,1,"uncle_dig",.6]])
	town.actor("server_serve",Vector3(-.12,F2,-1.86),.0,.0)
	# 벽의 품목 쪽지와 달력, 의자 등 뒤에 건 겉옷
	for i in 10:
		town.crate("yt_menu%d"%i,"yt_wall",Vector3(HALF-.03,F2+1.10,-2.86-i*.30),.006,-PI*.5)
	for i in 6:
		town.crate("yt_menu%d"%((i*3+1)%10),"yt_wall",Vector3(-.75+i*.30,F2+1.10,BACK+.03),.006)
	town.crate("yt_scroll","yt_wood",Vector3(1.75,F2+1.05,BACK+.03),.012)
	slab("yt_wood",Vector3(-HALF+.05,F2+1.52,-1.3),Vector3(.03,.07,1.5))
	for i in 5:
		var z := -.70-i*.30
		bar(Vector3(-HALF+.06,F2+1.54,z),Vector3(-HALF+.13,F2+1.57,z),.015)
		if i!=3:
			slab(["yt_pad1","yt_soot","yt_pot","","yt_beam"][i],Vector3(-HALF+.12,F2+.78,z),Vector3(.10,.76,.24))
			slab(["yt_pad1","yt_soot","yt_pot","","yt_beam"][i],Vector3(-HALF+.12,F2+1.50,z),Vector3(.08,.07,.15))
	# 구석의 맥주 상자
	for k: Array in [[-2.40,0.],[-2.40,.315],[-1.98,0.]]:
		slab("yt_crate",Vector3(k[0],F2+k[1],BACK+.24),Vector3(.38,.312,.36))
	for i in 4:
		bottle(i%3,Vector3(-2.52+i*.09,F2+.62,BACK+.24))
	# 탁자마다 알전구 하나
	for k: Array in [[-1.78,-.90,1.05,true],[0.,-.90,1.0,false],[1.78,-.90,.95,false],[-.80,-3.62,1.05,true],[1.72,-3.62,1.0,false],[-.80,-5.20,.9,false],[1.72,-5.20,.9,false]]:
		hung(Vector3(k[0],F2+1.74,k[1]),TOP-.02,k[2],2.5,k[3])
	for k: Array in [[Vector3(-1.78,F2,-5.55),Vector3(-1.78,F2,-2.95)],[Vector3(-1.78,F2,-5.55),Vector3(-2.62,F2,-5.55)]]:
		rail(k[0],k[1])
	# 난간 너머로 드는 저녁볕
	ray = SpotLight3D.new()
	ray.transform = Transform3D(Basis.IDENTITY,Vector3(2.6,6.5,4.2)).looking_at(Vector3(-1.0,F2,-2.2),Vector3.UP)
	ray.light_color = Color("ffc080")
	ray.light_energy = 2.6
	ray.spot_range = 14.
	ray.spot_angle = 24.
	ray.spot_attenuation = .1
	ray.spot_angle_attenuation = .3
	ray.light_cull_mask = UP
	ray.shadow_caster_mask = UP
	ray.shadow_enabled = true
	ray.shadow_bias = .02
	ray.shadow_blur = .6
	ray.light_volumetric_fog_energy = 1.2
	town.stage.add_child(ray)

# 네 사람 탁자와 의자. seats 의 사람은 서로 마주 본다. 빈자리에도 의자는 있다
func board(at: Vector3,seats: Array) -> void:
	slab("yt_counter",at+Vector3(0,.68,0),Vector3(.60,.035,1.10),"yt_wood")
	for x: float in [-.25,.25]:
		for z: float in [-.49,.49]:
			slab("yt_beam",at+Vector3(x,0,z),Vector3(.05,.68,.05))
	for z: float in [-.49,.49]:
		slab("yt_beam",at+Vector3(0,.60,z),Vector3(.46,.07,.025))
	for s: float in [-1.,1.]:
		for f: float in [-1.,1.]:
			chair(at+Vector3(s*.56,0,f*.28),-PI*.5*s)
	for k: Array in seats:
		var s := -1. if k[0] else 1.
		var f := 1. if k[1] else -1.
		town.actor(k[2],at+Vector3(s*.55,0,f*.28),-PI*.5*s,k[3])
		if dice.randf()<.45:
			mug(at+Vector3(s*.10,.715,f*.28+.13))
	# 상 위: 꼬치 접시, 풋콩, 소스병과 꼬치통
	dish(at+Vector3(-.05,.715,.18),3+dice.randi()%2)
	dish(at+Vector3(.06,.715,-.36),2)
	slab("yt_plate",at+Vector3(.02,.715,-.08),Vector3(.13,.035,.13))
	for i in 9:
		var o := Vector3(dice.randf_range(-.045,.045),.748+.012*(i/4),dice.randf_range(-.045,.045))
		slab("yt_leek",at+Vector3(.02,0,-.08)+o,Vector3(.045,.014,.014) if i%2 else Vector3(.014,.014,.045))
	slab("yt_stick",at+Vector3(.20,.715,.46),Vector3(.055,.10,.055),"yt_beam")
	for i in 4:
		bar(at+Vector3(.20,.80,.46),at+Vector3(.185+i*.012,.93,.445+(i%2)*.03),.006,"yt_stick")
	bottle(dice.randi()%4,at+Vector3(.10,.715,.47))
	if dice.randf()<.6:
		bottle(3,at+Vector3(-.12,.715,-.48))

func chair(at: Vector3,turned: float) -> void:
	var b := Basis(Vector3.UP,turned)
	var o := func(x: float,y: float,z: float) -> Vector3: return at+b*Vector3(x,y,z)
	block("yt_pad" if dice.randf()<.5 else "yt_pad1",o.call(-.18,.435,-.18),b.x,b.z,Vector3(.36,.03,.36))
	block("yt_wood",o.call(-.19,.405,-.19),b.x,b.z,Vector3(.38,.03,.38))
	for x: float in [-.165,.165]:
		bar(o.call(x,0,.165),o.call(x,.41,.165),.034,"yt_wood")
		bar(o.call(x,0,-.18),o.call(x,.84,-.215),.034,"yt_wood")
		bar(o.call(x,.17,.165),o.call(x,.17,-.18),.02,"yt_wood")
	for y: float in [.62,.79]:
		block("yt_wood",o.call(-.18,y,-.22),b.x,b.z,Vector3(.36,.07,.02))

# ---- 새끼줄 발. 가닥마다 매달린 줄이라 몸에 걸리면 갈라지고, 지나가면 저희끼리 흔들리다 멎는다
func ropes() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(.016,.104,.016)
	mesh.material = town.skin("yt_rope")
	cords = MultiMesh.new()
	cords.transform_format = MultiMesh.TRANSFORM_3D
	cords.mesh = mesh
	cords.instance_count = CORDS*(KNOTS-1)
	for i in CORDS:
		for j in KNOTS:
			knot.append(Vector3(lerpf(PORCH[0]+.03,PORCH[1]-.03,i/(CORDS-1.)),2.12-j*.10,.10))
	last = knot.duplicate()
	var node := MultiMeshInstance3D.new()
	node.multimesh = cords
	node.layers = 5|ROOM
	add_child(node)
	braid()

func sway(delta: float,p: Vector3) -> void:
	spare = minf(spare+delta,.1)
	var body := p-Vector3(0,.10,0)
	while spare>=1./60.:
		spare -= 1./60.
		for i in CORDS:
			for j in range(1,KNOTS):
				var k := i*KNOTS+j
				var v := (knot[k]-last[k])*.975
				last[k] = knot[k]
				knot[k] += v+Vector3(sin(town.clock*1.3+i*.5)*.00004,-.0027,0)
				# 머리와 어깨
				var d := Vector2(knot[k].x-body.x,knot[k].z-body.z)
				var r := .16 if knot[k].y>body.y-.12 else .27
				if d.length()<r and p.z<1.:
					d = d.normalized()*r if d.length()>.001 else Vector2(r,0)
					knot[k].x = body.x+d.x
					knot[k].z = body.z+d.y
			for n in 5:
				for j in range(1,KNOTS):
					var k := i*KNOTS+j
					var o := knot[k]-knot[k-1]
					var off := o*(1.-.10/maxf(o.length(),.001))
					if j==1:
						knot[k] -= off
					else:
						knot[k] -= off*.5
						knot[k-1] += off*.5
	braid()

func braid() -> void:
	for i in CORDS:
		for j in KNOTS-1:
			var a := knot[i*KNOTS+j]
			var b := knot[i*KNOTS+j+1]
			var y := (a-b).normalized()
			var x := y.cross(Vector3.BACK).normalized() if absf(y.z)<.95 else Vector3.RIGHT
			cords.set_instance_transform(i*(KNOTS-1)+j,Transform3D(Basis(x,y,x.cross(y)),(a+b)*.5))

# ---- 살을 지른 미닫이. 옆으로 밀린다
func entrance() -> void:
	door = Node3D.new()
	door.position = Vector3(PORCH[0],.02,-.10)
	add_child(door)
	town.stage = door
	town.bins = {}
	var s := Vector2(1.07,2.32)
	for z: float in [-.02,.02]:
		town.face("yt_door",Vector3(0,s.y,z),Vector3.RIGHT,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
	for x: float in [0.,s.x]:
		town.face("yt_beam",Vector3(x,s.y,-.02),Vector3.BACK,Vector3.DOWN,Vector2(.04,s.y))
	town.pack()
	for node in door.get_children():
		node.layers = 4|ROOM
		node.set_instance_shader_parameter("fold",Vector4(0,0,1.2,-2.))
	pane(Vector3(.10,2.22,0),Vector3.RIGHT,Vector2(.87,1.40),door)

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
		wanted = p.z>-1.3 and p.z<(1.6 if not wanted else 1.9) and absf(p.x+1.4)<(.9 if p.z>0. else 1.2) and p.y<2.5
	gap = move_toward(gap,1. if wanted else 0.,delta/1.0)
	settle()
	if absf(p.x+1.4)<8. and p.z<9.:
		sway(delta,p)
	var now: float = floorf(town.clock*15.)/15.
	for i in lamps.size():
		lamps[i].rotation.z = .009*sin(now*.8+i*2.3)
	chain.rotation.z = .05*sin(now*1.9)+.02*sin(now*3.1)
	fan.rotation.z = -now*5.2      # 열다섯 장에 한 바퀴를 못 채우게. 더 빠르면 거꾸로 도는 듯 보인다
	fan.position.x = crate_.position.x
	crate_.position.x = FIRE.x+.0016*sin(now*61.)
	# 기름이 떨어지면 숯이 확 일고 연기가 한 번 짙어진다
	var drop := fposmod(now,5.3)
	var flare := exp(-drop*2.6)*smoothstep(0.,.12,drop)
	for m in smoke:
		m.set_shader_parameter("gust",flare)
	ember.light_energy = 1.35+.22*sin(now*7.3)*sin(now*3.1)+1.1*flare
	ray.light_energy = 2.6*(1.+.04*sin(now*.5)+.02*sin(now*1.3))

func settle() -> void:
	door.position.x = PORCH[0]+1.02*smoothstep(0.,1.,gap)
