extends "res://pixel/Shop.gd"
## 오락실 流星 과 위층 撞球場 白球. 푸르스름한 잔타일을 바른 육십 년대 이층집이고, 이층의 긴 창에 금박 글자가 있다.
## 아래층은 불을 낮춘 옛 오락실이다. 화면 넷은 그림이 아니라 그때그때 점을 찍어 놀이가 정말로 돌아간다(play_0 ~ play_3).
## 위층은 왼쪽 열린 계단으로만 오른다. 네 알 당구를 혼자 치는 사람이 공을 따라 당구대를 돌며, 공은 미리 굴려 본 길(gm_rolls.json)대로 부딪힌다.
## 모두 시계(town.clock)만 보고 자리를 정하므로 중간부터 이어 찍어도 어긋나지 않는다.
## 이 노드의 +z 가 거리, +x 가 동쪽이다.
const LOT := [-10.,-4.,-1]
const FLANK := -10.      # 골목 쪽 옆벽을 스스로 세운다
const WALK := [Vector2(-6.5,-1.8),Vector2(-6.5,-4.05),Vector2(-7.3,-4.15),Vector2(-7.3,-8.2),Vector2(-5.6,-8.3),Vector2(-5.5,-4.05),Vector2(-6.5,-4.05),Vector2(-6.5,-2.6),Vector2(-9.4,-2.6),Vector2(-9.4,-7.9),Vector2(-9.4,-8.6),Vector2(-8.1,-8.7),Vector2(-8.1,-4.2),Vector2(-5.2,-4.2),Vector2(-8.1,-4.2),Vector2(-8.1,-8.7),Vector2(-9.4,-8.6),Vector2(-9.4,-7.6),Vector2(-9.4,-2.6),Vector2(-10.6,-.4)]
const FILM := {"clock":0.,"take":[[0.,Vector3(-10.2,1.60,.90),Vector3(-6.8,3.30,-3.4)],[4.5,Vector3(-7.9,1.60,-.40),Vector3(-6.7,2.70,-3.4)],[7.5,Vector3(-6.55,1.60,-1.90),Vector3(-6.5,1.50,-6.0)],[10.5,Vector3(-6.5,1.60,-3.90),Vector3(-7.6,1.00,-5.8)],[13.,Vector3(-7.15,1.60,-4.20),Vector3(-8.1,.80,-5.6)],[18.,Vector3(-7.30,1.60,-5.30),Vector3(-6.4,.70,-6.3)],[22.,Vector3(-7.30,1.60,-7.30),Vector3(-8.2,1.20,-9.3)],[24.5,Vector3(-7.20,1.60,-8.20),Vector3(-7.2,1.10,-9.4)],[26.5,Vector3(-6.6,1.60,-8.25),Vector3(-5.5,1.00,-9.2)],[30.,Vector3(-5.70,1.60,-8.10),Vector3(-5.1,1.05,-8.9)],[34.,Vector3(-5.45,1.60,-6.60),Vector3(-4.3,1.30,-5.9)],[38.,Vector3(-5.45,1.60,-5.00),Vector3(-4.4,1.30,-5.4)],[39.6,Vector3(-5.66,1.60,-4.12),Vector3(-5.2,1.40,-2.4)],[41.5,Vector3(-6.45,1.60,-4.05),Vector3(-7.0,1.50,-1.0)],[44.,Vector3(-6.60,1.60,-2.45),Vector3(-9.2,1.80,-2.6)],[47.,Vector3(-9.1,1.60,-2.55),Vector3(-9.4,2.60,-6.6)],[48.5,Vector3(-9.4,1.60,-3.85),Vector3(-9.4,3.40,-7.6)],[54.5,Vector3(-9.4,4.60,-7.70),Vector3(-8.6,4.40,-9.0)],[57.5,Vector3(-9.0,4.60,-8.55),Vector3(-6.4,3.90,-6.8)],[61.,Vector3(-7.95,4.60,-8.20),Vector3(-6.3,3.80,-6.2)],[67.,Vector3(-7.95,4.60,-6.40),Vector3(-6.3,3.75,-6.4)],[73.,Vector3(-8.00,4.60,-4.60),Vector3(-6.1,3.80,-6.8)],[79.,Vector3(-7.00,4.60,-4.15),Vector3(-6.3,3.75,-6.6)],[84.,Vector3(-5.60,4.55,-4.12),Vector3(-6.7,3.90,-7.6)]]}
const ROOM := 512        # 오뎅집과 같은 층. 열세 걸음 떨어졌다
const UP := 256          # 위층. 붕어빵집과 같은 층
const HALF := 2.95
const SPLIT := -1.90     # 계단과 가게를 가르는 벽
const BACK := -6.35
const F2 := 3.0
const LID := 2.75
const TOP := 5.80
const PORCH := [-.05,1.05]
const TABLE := Vector3(.65,F2+.79,-3.10)       # 당구대 천 한가운데
const WAYS := [
	[-2.95,2.95,.7,.95,0.,0.,0],[.28,.72,-.85,.95,0.,0.,0],[-1.6,1.95,-.98,-.62,0.,0.,0],[-.58,-.02,-5.15,-.62,0.,0.,0],[1.12,1.85,-5.15,-.62,0.,0.,0],[-.58,1.85,-5.15,-4.72,0.,0.,0],
	[-2.65,-2.15,-.52,.95,0.,0.,0],[-2.65,-2.15,-4.15,-.50,F2,0.,12],[-2.65,-2.15,-5.9,-4.08,F2,F2,0],[-2.65,-.85,-5.9,-4.62,F2,F2,0],[-1.5,-.72,-5.9,-.45,F2,F2,0],[-1.5,2.1,-1.12,-.45,F2,F2,0],[-1.5,2.2,-5.9,-5.2,F2,F2,0]]
var floors: Array[Node3D] = []
var door: Node3D
var ray: SpotLight3D
var dusk: SpotLight3D
var hung_: Array[Node3D] = []
var screens: Array[Image] = []
var glass_: Array[ImageTexture] = []
var glows: Array[OmniLight3D] = []
var rolls: Dictionary
var turns: Array = []
var lap := 0.
var balls: Array[Node3D] = []
var cueman: MeshInstance3D
var cue: Node3D
var beads: Array[Node3D] = []
var pill: Node3D
var flips: Array[Node3D] = []
var bumps: Array[Node3D] = []
var drawn := -1
var dice := RandomNumberGenerator.new()

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "game"
	own = true
	deep = -BACK
	position = at
	name = "game"
	dice.seed = 24
	rolls = town.note("gm_rolls")
	town.street.add_child(self)
	var kept: Dictionary = town.bins
	town.eye.cull_mask |= ROOM|UP
	town.under.cull_mask |= ROOM|UP
	for i in 4:
		var im := Image.create(SCREEN.x,SCREEN.y,false,Image.FORMAT_RGB8)
		var lit := Image.create(4,4,false,Image.FORMAT_L8)
		lit.fill(Color(.8,.8,.8))
		screens.append(im)
		glass_.append(ImageTexture.create_from_image(im))
		var mat: ShaderMaterial = town.skin("gm_screen%d"%i)
		mat.set_shader_parameter("art",glass_[i])
		mat.set_shader_parameter("glow",ImageTexture.create_from_image(lit))
		mat.set_shader_parameter("dots",Vector2(SCREEN))
	storey(1,0.,front_)
	storey(ROOM,1.25,shop_)
	storey(UP,1.15,upper_)
	cues()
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

func bar(a: Vector3,b: Vector3,w := .03,title := "gm_iron") -> void:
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
	wall("gm_tiles",Vector2(-3,0),Vector2(3,0),2.95,6.40,[[.55,5.45,F2+.85,F2+2.25]])
	wall("gm_tiles",Vector2(-3,0),Vector2(3,0),0.,2.95,[[.15,1.05,0.,2.50],[1.30,2.75,.55,2.38],[2.95,4.05,0.,2.32],[4.25,5.75,.55,2.38]])
	# 층 사이의 시멘트 띠와 얕은 차양, 머리띠
	slab("gm_concrete",Vector3(0,2.52,.22),Vector3(6.,.10,.50))
	slab("gm_concrete",Vector3(0,F2+.74,.05),Vector3(5.2,.10,.16))
	slab("gm_concrete",Vector3(0,F2+2.25,.05),Vector3(5.2,.10,.16))
	slab("gm_concrete",Vector3(0,6.26,.05),Vector3(6.,.16,.18))
	for x: float in [-2.96,2.96]:
		slab("gm_concrete",Vector3(x,0,.02),Vector3(.10,6.3,.12))
	town.crate("gm_name","gm_dark",Vector3(.62,2.66,.36),.08,0.,false)
	town.crate("gm_blade","gm_dark",Vector3(-1.72,2.70,.52),.12,PI*.5,true)
	for y: float in [2.95,4.3]:
		bar(Vector3(-1.72,y,.05),Vector3(-1.72,y,.40),.025,"gm_iron")
	# 이층 긴 창. 다섯 칸 나무틀에 금박 글자
	for i in 6:
		slab("gm_dark",Vector3(-2.45+i*.98,F2+.85,-.02),Vector3(.06,1.40,.08))
	for y: float in [F2+.85,F2+1.86,F2+2.20]:
		slab("gm_dark",Vector3(0,y,-.02),Vector3(4.9,.05,.08))
	pane(Vector3(-2.45,F2+2.25,-.04),Vector3.RIGHT,Vector2(4.9,1.40),node)
	for i in 4:
		var s: Vector2 = town.extent("gm_gilt%d"%i)
		once("gm_gilt%d"%i,Vector3(-1.96+(i+int(i>1))*.98-s.x*.5,F2+1.80,-.02),Vector3.RIGHT,Vector3.DOWN,s)
	# 아래층 진열창 둘과 붙여 놓은 그림
	for k: Array in [[-1.70,1.45],[1.25,1.50]]:
		slab("gm_stone",Vector3(k[0]+k[1]*.5,.50,.04),Vector3(k[1]+.08,.06,.16))
		for i in 3:
			slab("gm_dark",Vector3(k[0]+k[1]*i*.5,.55,-.01),Vector3(.05,1.83,.07))
		slab("gm_dark",Vector3(k[0]+k[1]*.5,2.33,-.01),Vector3(k[1],.05,.07))
		slab("gm_dark",Vector3(k[0]+k[1]*.5,.55,-.01),Vector3(k[1],.05,.07))
		pane(Vector3(k[0],2.38,-.04),Vector3.RIGHT,Vector2(k[1],1.83),node)
	once("gm_poster0",Vector3(-.92,1.95,-.02),Vector3.RIGHT,Vector3.DOWN)
	once("gm_poster1",Vector3(1.30,1.95,-.02),Vector3.RIGHT,Vector3.DOWN)
	for x: float in [PORCH[0]-.03,PORCH[1]+.03]:
		slab("gm_dark",Vector3(x,0,.0),Vector3(.07,2.32,.12))
	slab("gm_dark",Vector3(.5,2.29,.0),Vector3(1.2,.07,.12))
	deck("gm_stone",PORCH[0],PORCH[1],-.12,.05,.022)
	# 계단 어귀. 돌 조각을 섞어 간 턱과 요금표
	deck("gm_stone",-2.85,-1.95,-.60,.12,.022)
	town.crate("gm_price","gm_dark",Vector3(-1.82,1.12,.10),.03,0.,false,Vector2(.30,.40))
	ashcan(Vector3(2.0,0,.52))
	town.lamp(Vector3(-2.4,2.25,.35),"ffcf90",.8,2.2)
	town.lamp(Vector3(.6,2.35,.95),"ffd9a8",.8,2.6)
	town.lamp(Vector3(.2,F2+1.9,1.2),"ffdcae",.8,3.2)

# 재떨이와 물 양동이. 문 앞에 늘 있다
func ashcan(at: Vector3) -> void:
	lathe("gm_steel",at,[[0.,.13],[.02,.13],[.03,.03],[.56,.03],[.58,.11],[.66,.12],[.66,.02]])
	lathe("gm_seat",at+Vector3(-.42,0,.05),[[0.,.11],[.26,.14],[.27,.13],[.24,.02]])

# ---- 아래층
func stool(at: Vector3) -> void:
	lathe("gm_iron",at,[[0.,.17],[.02,.17],[.03,.025],[.38,.025]])
	lathe("gm_seat",at+Vector3.UP*.38,[[0.,.15],[.03,.17],[.07,.165],[.085,.12],[.09,.005]])

# 상처럼 생긴 오락기. n 번째 화면을 거리 쪽에 앉은 사람이 바로 본다
func low_table(at: Vector3,n: int) -> void:
	piece(at,0.,func() -> void:
		slab("gm_flank%d"%n,Vector3(0,.10,0),Vector3(.50,.50,.62))
		slab("gm_iron",Vector3(0,.0,0),Vector3(.40,.10,.40))
		slab("gm_dark",Vector3(0,.60,0),Vector3(.66,.10,.86))
		slab("gm_iron",Vector3(0,.698,0),Vector3(.62,.006,.82))
		for x: float in [-.322,.322]:
			slab("gm_steel",Vector3(x,.695,0),Vector3(.020,.014,.86))
		for z: float in [-.422,.422]:
			slab("gm_steel",Vector3(0,.695,z),Vector3(.66,.014,.020))
		once("gm_screen%d"%n,Vector3(-.23,.7065,-.17),Vector3.RIGHT,Vector3.BACK,Vector2(.46,.34))
		for k: float in [-1.,1.]:
			slab("gm_dark",Vector3(0,.53,k*.44),Vector3(.44,.08,.12))
			once("gm_panel%d"%n,Vector3(-.21*k,.612,k*.385),Vector3.RIGHT*k,Vector3.BACK*k,Vector2(.42,.115))
			bar(Vector3(-.11*k,.61,k*.44),Vector3(-.11*k,.675,k*.44),.010,"gm_steel")
			lathe("gm_seat",Vector3(-.11*k,.665,k*.44),[[0.,.008],[.012,.018],[.028,.014],[.034,.002]])
		once("gm_coin",Vector3(-.16,.50,.3112),Vector3.RIGHT,Vector3.DOWN,Vector2(.32,.35)))
	for k: float in [-.80,.80]:
		stool(at+Vector3(0,0,k))

func flank(title: String,x: float,pts: PackedVector2Array,way: float) -> void:
	town.skin(title)
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = town.bins[title]
	var idx := Geometry2D.triangulate_polygon(pts)
	for i in range(0,idx.size(),3):
		var t := [pts[idx[i]],pts[idx[i+1]],pts[idx[i+2]]]
		var turn: float = (t[1]-t[0]).cross(t[2]-t[0])
		if (turn>0.)==(way>0.):
			t = [t[0],t[2],t[1]]
		for v: Vector2 in t:
			tool.set_normal(Vector3(way,0,0))
			tool.set_tangent(Plane(Vector3(0,0,-way),1.))
			tool.set_uv(Vector2(.5-way*v.x*1.0,1.-v.y/1.86))
			tool.add_vertex(Vector3(x,v.y,v.x))

# 세워 둔 오락기. 앞이 +z
func upright(at: Vector3,turned: float,n: int) -> void:
	piece(at,turned,func() -> void:
		var side := PackedVector2Array([Vector2(.34,.06),Vector2(.34,.80),Vector2(.48,.90),Vector2(.46,.98),Vector2(.16,1.06),Vector2(.02,1.50),Vector2(.26,1.62),Vector2(.26,1.86),Vector2(-.36,1.86),Vector2(-.36,.06)])
		for k: float in [-1.,1.]:
			flank("gm_flank%d"%n,k*.33,side,k)
			flank("gm_flank%d"%n,k*.31,side,-k)
			for i in side.size()-1:
				var a := Vector3(k*.32,side[i].y,side[i].x)
				var b := Vector3(k*.32,side[i+1].y,side[i+1].x)
				bar(a,b,.022,"gm_iron")
		once("gm_coin",Vector3(-.31,.80,.33),Vector3.RIGHT,Vector3.DOWN,Vector2(.62,.74))
		sheet_("gm_dark",Vector3(-.31,.80,.33),Vector3(.31,.80,.33),Vector3(.31,.90,.47),Vector3(-.31,.90,.47))
		var tip := (Vector3(0,.965,.45)-Vector3(0,1.055,.17)).normalized()
		once("gm_panel%d"%n,Vector3(-.31,1.055,.17),Vector3.RIGHT,tip,Vector2(.62,.29))
		bar(Vector3(-.155,1.0,.33),Vector3(-.155,1.085,.35),.012,"gm_steel")
		lathe("gm_seat",Vector3(-.155,1.075,.35),[[0.,.010],[.014,.022],[.034,.018],[.042,.002]])
		var down := (Vector3(0,1.06,.15)-Vector3(0,1.50,.01)).normalized()
		sheet_("gm_iron",Vector3(-.31,1.05,.15),Vector3(.31,1.05,.15),Vector3(.31,1.51,.0),Vector3(-.31,1.51,.0))
		once("gm_screen%d"%n,Vector3(-.25,1.475,.024),Vector3.RIGHT,down,Vector2(.50,.38))
		sheet_("gm_iron",Vector3(-.31,1.50,.01),Vector3(.31,1.50,.01),Vector3(.31,1.62,.25),Vector3(-.31,1.62,.25))
		once("gm_marquee%d"%n,Vector3(-.31,1.855,.25),Vector3.RIGHT,Vector3.DOWN,Vector2(.62,.235))
		slab("gm_iron",Vector3(0,1.85,-.05),Vector3(.66,.02,.64)))

# 핀볼. 앞이 +z. 판 위의 공과 튀기는 것은 tick 이 움직인다
const PIN := Vector3(1.86,0,-5.62)
const TILT := .115
func field(x: float,y: float,up := 0.) -> Vector3:
	return Vector3(-.28+x,.98-(y-.0)*TILT+up,-.52+y)

func pinball_(at: Vector3) -> void:
	piece(at,0.,func() -> void:
		for x: float in [-.30,.30]:
			sheet_("gm_flank0",Vector3(x,.66,-.54),Vector3(x,.66,.54),Vector3(x,.93,.54),Vector3(x,1.05,-.54))
			sheet_("gm_flank0",Vector3(x,.66,.54),Vector3(x,.66,-.54),Vector3(x,1.05,-.54),Vector3(x,.93,.54))
			bar(Vector3(x,1.05,-.54),Vector3(x,.93,.54),.022,"gm_steel")
			for z: float in [-.46,.46]:
				bar(Vector3(x*.9,0,z),Vector3(x*.9,.68,z),.045,"gm_iron")
			slab("gm_seat",Vector3(x*1.07,.80,.44),Vector3(.02,.03,.03))
		sheet_("gm_flank0",Vector3(-.30,.66,.54),Vector3(.30,.66,.54),Vector3(.30,.93,.54),Vector3(-.30,.93,.54))
		slab("gm_steel",Vector3(0,.86,.545),Vector3(.60,.07,.012))
		var down := (field(0,1.05)-field(0,0)).normalized()
		once("gm_field",field(0,0),Vector3.RIGHT,down,Vector2(.56,1.06))
		slab("gm_flank0",Vector3(0,.98,-.60),Vector3(.64,.62,.13))
		once("gm_back",Vector3(-.31,1.58,-.533),Vector3.RIGHT,Vector3.DOWN,Vector2(.62,.56))
		for k: Array in [[.02,.80,.17,.883],[.515,.80,.365,.883]]:
			bar(field(k[0],k[1],.012),field(k[2],k[3],.012),.018,"gm_steel"))
	town.stage = floors[1]
	var kept: Dictionary = town.bins
	for i in 2:
		town.bins = {}
		var f := piece(at+field(.175 if i==0 else .360,.888,.012),0.,func() -> void:
			bar(Vector3.ZERO,Vector3(.075 if i==0 else -.075,0,0),.016,"gm_white"))
		flips.append(f)
	for k: Array in [[.19,.24],[.36,.22],[.275,.38]]:
		var s := .094
		lathe("gm_seat",at+field(k[0],k[1],-.004),[[0.,.030],[.026,.030]])
		for lit in 2:
			bumps.append(piece(at+field(k[0],k[1],.026+lit*.002),0.,func() -> void:
				once("gm_bumplit" if lit else "gm_bump",Vector3(-s*.5,0,-s*.5),Vector3.RIGHT,Vector3.BACK,Vector2(s,s))))
	pill = piece(at,0.,func() -> void:
		lathe("gm_white",Vector3.DOWN*.012,[[0.,.004],[.006,.012],[.013,.0135],[.020,.011],[.026,.002]]))
	town.bins = kept

func shop_(_node: Node3D) -> void:
	const Z := -.05
	deck("gm_lino",SPLIT,HALF,BACK,Z,.02)
	deck("gm_ceil",SPLIT,HALF,BACK,Z,LID)
	wall("gm_teal",Vector2(SPLIT,Z),Vector2(SPLIT,BACK),0.,LID)
	wall("gm_teal",Vector2(HALF,BACK),Vector2(HALF,Z),0.,LID)
	wall("gm_teal",Vector2(SPLIT,BACK),Vector2(HALF,BACK),0.,LID,[[.21,1.31,.97,1.55]])
	wall("gm_dark",Vector2(HALF,-.02),Vector2(SPLIT,-.02),0.,LID,[[.20,1.70,.55,2.38],[1.90,3.0,0.,2.30],[3.20,4.65,.55,2.38]])
	# 계단 쪽: 벽 두 짝과 디딤판
	wall("gm_wall",Vector2(-HALF+.05,Z),Vector2(-HALF+.05,-4.6),0.,TOP)
	wall("gm_wall",Vector2(SPLIT-.05,-4.15),Vector2(SPLIT-.05,Z),0.,F2)
	const N := 12
	for i in N:
		var y := F2/N*(i+1)
		var z := -.50-.3042*i
		var a := Vector3(-2.88,y,z)
		town.face("gm_stone",a,Vector3.RIGHT,Vector3.DOWN,Vector2(.94,F2/N))
		town.face("gm_stone",a+Vector3(0,0,-.31),Vector3.RIGHT,Vector3.BACK,Vector2(.94,.32))
		slab("gm_brass",a+Vector3(.47,-.012,.0),Vector3(.94,.016,.03))
	for x: float in [-2.83,-2.0]:
		bar(Vector3(x,.92,-.45),Vector3(x,F2+.90,-4.10),.045,"gm_wood")
		for i in 4:
			bar(Vector3(x+.06*signf(x+2.4),1.00+i*.93,-.75-i*1.05),Vector3(x,1.05+i*.93,-.75-i*1.05),.02,"gm_brass")
	town.lamp(Vector3(-2.4,2.6,-1.5),"ffcf90",.6,2.4)
	once("gm_photo",Vector3(-2.88,2.35,-1.2),Vector3.FORWARD,Vector3.DOWN)
	# 상 오락기 넷
	for k: Array in [[Vector3(-1.12,0,-1.95),1],[Vector3(-1.12,0,-3.85),2],[Vector3(.52,0,-1.95),3],[Vector3(.52,0,-3.75),0]]:
		low_table(k[0],k[1])
	town.actor("joy_a_play",Vector3(-1.12,-.02,-1.18),PI,.1)
	town.actor("joy_b_play",Vector3(-1.12,-.02,-2.72),0.,.45)
	town.actor("joy_b_play",Vector3(.52,-.02,-2.98),PI,.7)
	# 오른쪽 벽의 세운 오락기 넷
	for i in 4:
		upright(Vector3(2.54,0,-1.25-i*.82),-PI*.5,[0,3,2,1][i])
	town.actor("joy_c_play",Vector3(1.90,0,-2.07),PI*.5,.2)
	pinball_(PIN)
	town.actor("pinner_push",Vector3(1.86,0,-4.72),PI,.3)
	pinball_dark(Vector3(1.02,0,-5.62))
	# 동전 바꾸는 창구
	once("gm_booth",Vector3(-1.82,1.68,BACK+.03),Vector3.RIGHT,Vector3.DOWN)
	slab("gm_wood",Vector3(-1.08,.92,BACK+.12),Vector3(1.5,.05,.26))
	once("gm_note",Vector3(-.24,1.62,BACK+.02),Vector3.RIGHT,Vector3.DOWN)
	for i in 5:
		lathe("gm_brass",Vector3(-1.45+i*.10,.97,BACK+.10+.03*(i%2)),[[0.,.012],[.012+.010*((i*3)%5),.012],[.013+.010*((i*3)%5),.002]])
	wall("gm_wall",Vector2(-1.85,-7.4),Vector2(-.3,-7.4),0.,2.2)
	wall("gm_wall",Vector2(-1.85,BACK),Vector2(-1.85,-7.4),0.,2.2)
	wall("gm_wall",Vector2(-.3,-7.4),Vector2(-.3,BACK),0.,2.2)
	deck("gm_ceil",-1.9,-.3,-7.4,BACK,2.2)
	town.actor("coinlady_count",Vector3(-1.10,.10,-6.86),0.,.1)
	town.lamp(Vector3(-1.0,1.95,-6.75),"ffcf8a",.9,1.9)
	town.crate("gm_poster1","gm_dark",Vector3(.20,1.35,BACK+.05),.02,0.,false)
	once("gm_clock",Vector3(1.10,2.48,BACK+.02),Vector3.RIGHT,Vector3.DOWN)
	for k: Array in [[Vector3(-1.12,2.05,-2.75),.75,true],[Vector3(.52,2.05,-2.85),.75,false],[Vector3(1.5,2.10,-4.85),.6,false]]:
		hung_.append(quiet(piece(Vector3(k[0].x,LID-.02,k[0].z),0.,func() -> void:
			var h: float = town.extent("gm_lamp").y
			slab("gm_iron",Vector3(0,k[0].y+h-LID,0),Vector3(.012,LID-.02-k[0].y-h+.02,.012))
			town.loose("gm_lamp",Vector3(0,k[0].y-LID+.02,0))
			town.lamp(Vector3(0,k[0].y-LID-.01,0),"ffc478",k[1],2.8,k[2]))))
	# 화면이 얼굴과 벽에 던지는 빛
	for k: Array in [[Vector3(-1.12,.95,-1.95),"8ab8c8",.45,1.3],[Vector3(.52,.95,-1.95),"b8c890",.40,1.3],[Vector3(2.12,1.30,-1.65),"9ab4d8",.5,1.6],[Vector3(2.12,1.30,-3.30),"d8b088",.45,1.6]]:
		glows.append(town.lamp(k[0],k[1],k[2],k[3]))
	ray = beam(Vector3(3.6,3.0,5.4),Vector3(.0,.3,-2.2),13.,4.2,ROOM,ROOM)

# 옆의 고장 난 핀볼. 천을 덮어 두었다
func pinball_dark(at: Vector3) -> void:
	piece(at,0.,func() -> void:
		for x: float in [-.27,.27]:
			for z: float in [-.46,.46]:
				bar(Vector3(x,0,z),Vector3(x,.62,z),.045,"gm_iron")
		var top := [Vector3(-.34,1.07,-.56),Vector3(.34,1.07,-.56),Vector3(.34,.96,.58),Vector3(-.34,.96,.58)]
		var low := [Vector3(-.36,.50,-.58),Vector3(.36,.52,-.58),Vector3(.37,.44,.61),Vector3(-.37,.47,.61)]
		sheet_("gm_shroud",top[3],top[2],top[1],top[0])
		sheet_("gm_shroud",low[3],low[2],top[2],top[3])
		sheet_("gm_shroud",low[2],low[1],top[1],top[2])
		sheet_("gm_shroud",low[0],low[3],top[3],top[0])
		slab("gm_shroud",Vector3(0,1.0,-.60),Vector3(.66,.60,.15)))

# ---- 위층
func upper_(_node: Node3D) -> void:
	const Z := -.05
	deck("gm_plank",SPLIT,HALF,BACK,Z,F2)
	deck("gm_plank",-HALF,SPLIT,BACK,-4.15,F2)
	deck("gm_ceil",-HALF-.05,HALF+.05,BACK,.0,TOP)
	wall("gm_wall",Vector2(-HALF,Z),Vector2(-HALF,BACK),F2-.2,TOP)
	wall("gm_wall",Vector2(HALF,BACK),Vector2(HALF,Z),F2,TOP)
	wall("gm_wall",Vector2(-HALF,BACK),Vector2(HALF,BACK),F2,TOP)
	wall("gm_wall",Vector2(HALF,-.03),Vector2(-HALF,-.03),F2,TOP,[[.50,5.40,F2+.85,F2+2.25]])
	slab("gm_dark",Vector3(.52,F2,-.07),Vector3(4.86,.12,.05))
	slab("gm_wood",Vector3(0,F2+.82,-.10),Vector3(4.9,.04,.16))
	for i in 5:
		slab("gm_dark",Vector3(0,TOP-.12,-.7-i*1.25),Vector3(5.9,.12,.10))
	# 계단 구멍의 난간
	bar(Vector3(SPLIT,F2+.90,-.08),Vector3(SPLIT,F2+.90,-4.12),.05,"gm_wood")
	for i in 29:
		bar(Vector3(SPLIT,F2,-.12-i*.142),Vector3(SPLIT,F2+.90,-.12-i*.142),.026,"gm_wood")
	slab("gm_wood",Vector3(SPLIT,F2,-4.14),Vector3(.09,1.02,.09))
	pool()
	# 벽의 큐 걸이, 주판알 점수판, 규칙, 사진
	slab("gm_dark",Vector3(HALF-.05,F2+.55,-2.3),Vector3(.08,.06,1.1))
	slab("gm_dark",Vector3(HALF-.05,F2+1.45,-2.3),Vector3(.08,.06,1.1))
	slab("gm_dark",Vector3(HALF-.03,F2+.55,-2.3),Vector3(.02,.96,1.1))
	for i in 7:
		if i==3:
			continue
		var z := -1.84-i*.155
		bar(Vector3(HALF-.12,F2+.46,z),Vector3(HALF-.12,F2+.92,z),.026,"gm_butt")
		bar(Vector3(HALF-.12,F2+.92,z),Vector3(HALF-.09,F2+1.86,z),.016,"gm_cue")
	once("gm_rules",Vector3(HALF-.02,F2+2.10,-3.85),Vector3.BACK,Vector3.DOWN,Vector2(.72,.72))
	once("gm_photo",Vector3(-.2,F2+2.05,BACK+.02),Vector3.RIGHT,Vector3.DOWN)
	once("gm_photo",Vector3(.95,F2+2.10,BACK+.02),Vector3.RIGHT,Vector3.DOWN,Vector2(.70,.55))
	once("gm_clock",Vector3(-1.5,F2+2.2,BACK+.02),Vector3.RIGHT,Vector3.DOWN)
	for k in 2:
		bar(Vector3(-2.2,TOP-.62-k*.20,-5.95),Vector3(2.6,TOP-.62-k*.20,-5.95),.008,"gm_brass")
	once("gm_tally",Vector3(-2.86,TOP-.55,-5.94),Vector3.RIGHT,Vector3.DOWN)
	# 긴 의자와 구경꾼, 분필을 바르는 사람
	slab("gm_seat",Vector3(2.62,F2+.38,-4.75),Vector3(.46,.09,1.9))
	slab("gm_seat",Vector3(2.86,F2+.55,-4.75),Vector3(.08,.42,1.9))
	slab("gm_dark",Vector3(2.64,F2+.28,-4.75),Vector3(.46,.10,1.9))
	for z: float in [-3.88,-5.62]:
		slab("gm_dark",Vector3(2.64,F2,z),Vector3(.40,.30,.06))
	town.actor("benchman_tea",Vector3(2.62,F2,-4.45),-PI*.5,.2)
	town.actor("chalker_chalk",Vector3(2.38,F2,-1.05),-PI*.62,.55)
	lathe("gm_steel",Vector3(2.35,F2,-5.75),[[0.,.12],[.02,.12],[.03,.02],[.52,.02],[.54,.09],[.60,.10],[.60,.01]])
	slab("gm_wood",Vector3(-2.35,F2,BACK+.24),Vector3(.95,.86,.38))      # 문간의 작은 계산대
	slab("gm_wood",Vector3(-2.35,F2+.86,BACK+.24),Vector3(1.02,.04,.44))
	for i in 3:
		lathe("gm_white",Vector3(-2.65+i*.12,F2+.90,BACK+.26),[[0.,.022],[.05,.030],[.05,.004]])
	town.lamp(Vector3(-2.3,F2+1.7,-5.7),"ffbe78",.55,2.2)
	town.lamp(Vector3(2.3,F2+1.9,-4.7),"ffbe78",.35,1.8)
	dusk = beam(Vector3(-4.6,8.2,5.2),Vector3(.9,F2+.4,-2.6),17.,3.6,UP,UP)

# 네 알 당구대. 구멍이 없다
func pool() -> void:
	const X := .635
	const L := 1.27
	const O := .14
	var c := TABLE
	deck("gm_cloth",c.x-X-.02,c.x+X+.02,c.z-L-.02,c.z+L+.02,c.y)
	for k: float in [-1.,1.]:
		# 천을 씌운 턱과 나무 테
		var a := Vector3(c.x+k*X,c.y,c.z-k*L)
		var b := Vector3(c.x+k*X,c.y,c.z+k*L)
		var o := Vector3(k*.045,.037,0)
		sheet_("gm_cloth",b,a,a+o,b+o)
		slab("gm_wood",Vector3(c.x+k*(X+.045+.05),c.y-.07,c.z),Vector3(.10,.112,(L+O)*2.))
		a = Vector3(c.x-k*X,c.y,c.z+k*L)
		b = Vector3(c.x+k*X,c.y,c.z+k*L)
		o = Vector3(0,.037,k*.045)
		sheet_("gm_cloth",a,b,b+o,a+o)
		slab("gm_wood",Vector3(c.x,c.y-.07,c.z+k*(L+.045+.05)),Vector3((X+.045)*2.,.112,.10))
		for i in 9:
			slab("gm_white",Vector3(c.x+k*(X+.095),c.y+.0415,c.z+(i-4)*L*.25),Vector3(.014,.002,.014))
		for i in 5:
			slab("gm_white",Vector3(c.x+(i-2)*X*.5,c.y+.0415,c.z+k*(L+.095)),Vector3(.014,.002,.014))
		slab("gm_dark",Vector3(c.x+k*(X+.05),c.y-.30,c.z),Vector3(.10,.24,(L+.05)*2.))
		slab("gm_dark",Vector3(c.x,c.y-.30,c.z+k*(L+.05)),Vector3((X+.05)*2.,.24,.10))
		for z: float in [-1.,0.,1.]:
			lathe("gm_wood",Vector3(c.x+k*(X-.04),F2,c.z+z*(L-.10)),[[0.,.09],[.05,.09],[.08,.055],[.22,.095],[.34,.085],[.42,.05],[.50,.09]])
	# 위에 낮게 매단 긴 등
	var y := c.y+.86
	for k: float in [-1.,1.]:
		var low := .30
		sheet_("gm_flank3",Vector3(c.x+k*low,y,c.z+k*.95),Vector3(c.x+k*low,y,c.z-k*.95),Vector3(c.x+k*.07,y+.24,c.z-k*.85),Vector3(c.x+k*.07,y+.24,c.z+k*.85))
		sheet_("gm_flank3",Vector3(c.x-k*low,y,c.z+k*.95),Vector3(c.x+k*low,y,c.z+k*.95),Vector3(c.x+k*.07,y+.24,c.z+k*.85),Vector3(c.x-k*.07,y+.24,c.z+k*.85))
		sheet_("gm_white",Vector3(c.x+k*low,y,c.z-k*.95),Vector3(c.x+k*low,y,c.z+k*.95),Vector3(c.x+k*.07,y+.235,c.z+k*.85),Vector3(c.x+k*.07,y+.235,c.z-k*.85))
		slab("gm_brass",Vector3(c.x+k*low,y-.012,c.z),Vector3(.018,.024,1.90))
		slab("gm_brass",Vector3(c.x,y-.012,c.z+k*.95),Vector3(.60,.024,.018))
		bar(Vector3(c.x,y+.24,c.z+k*.55),Vector3(c.x,TOP,c.z+k*.55),.014,"gm_iron")
	slab("gm_wood",Vector3(c.x,y+.235,c.z),Vector3(.15,.03,1.72))
	for z: float in [-.60,0.,.60]:
		lathe("gm_bulb",Vector3(c.x,y+.03,c.z+z),[[0.,.004],[.01,.028],[.04,.038],[.08,.024],[.10,.018]])
		town.lamp(Vector3(c.x,y+.0,c.z+z),"ffdca0",.75,2.7,z==0.)

# 공, 큐, 주판알, 치는 사람
func cues() -> void:
	town.stage = floors[2]
	town.lamp_layers = UP
	for i in 4:
		var ball := piece(TABLE,0.,func() -> void:
			var ring := []
			for k in 9:
				var a := PI*k/8.
				ring.append([.0327-.0327*cos(a),maxf(.0327*sin(a),.001)])
			lathe("gm_ball%d"%i,Vector3.ZERO,ring))
		paint(ball,UP,1.15)
		balls.append(ball)
	cue = piece(TABLE,0.,func() -> void:      # 끝이 원점, 몸통은 -z 쪽
		bar(Vector3.ZERO,Vector3(0,.0,-.012),.012,"gm_ball0")
		bar(Vector3(0,0,-.012),Vector3(0,0,-.80),.014,"gm_cue")
		bar(Vector3(0,0,-.80),Vector3(0,0,-1.42),.024,"gm_butt"))
	paint(cue,UP,1.15)
	for i in 28:
		var bead := piece(Vector3.ZERO,0.,func() -> void:
			var r := .034
			bar(Vector3(-.018,0,0),Vector3(.018,0,0),r*1.6,"gm_seat" if i%7==6 else "gm_wood"))
		paint(bead,UP,1.15)
		beads.append(bead)
	cueman = town.actor("cueman_stand",TABLE,0.,0.)
	cueman.layers = UP
	cueman.set_instance_shader_parameter("fold",Vector4(0,0,1.15,-2.))
	for t: Dictionary in rolls.cue.turns:
		var k := {"from":lap,"path":t.path,"foot":Vector2(t.foot[0],t.foot[1]),"aim":t.aim,"track":t.track,"good":t.good}
		k.walk = lap+far_of(t.path)/.92
		k.hit = k.walk+3.2
		k.rest = k.hit+t.track.size()/30.+.9
		lap = k.rest
		turns.append(k)
	lap += 9.

func far_of(pts: Array) -> float:
	var s := 0.
	for i in pts.size()-1:
		s += Vector2(pts[i][0],pts[i][1]).distance_to(Vector2(pts[i+1][0],pts[i+1][1]))
	return s

func on_path(pts: Array,s: float) -> Array:
	for i in pts.size()-1:
		var a := Vector2(pts[i][0],pts[i][1])
		var b := Vector2(pts[i+1][0],pts[i+1][1])
		var l := a.distance_to(b)
		if s<l or i==pts.size()-2:
			return [a.lerp(b,clampf(s/maxf(l,.001),0.,1.)),(b-a).normalized()]
		s -= l
	return [Vector2(pts[0][0],pts[0][1]),Vector2.DOWN]

func put_balls(a: Array,b: Array,t: float) -> void:
	for i in 4:
		balls[i].position = TABLE+Vector3(lerpf(a[i*2],b[i*2],t),.0,lerpf(a[i*2+1],b[i*2+1],t))

func act(clip: String,at: Vector2,way: float) -> void:
	if cueman.get_meta("clip")!=clip:
		town.play(cueman,clip)
	cueman.position = Vector3(TABLE.x+at.x,F2,TABLE.z+at.y)
	cueman.set_meta("heading",way)

func shoot_pool(now: float) -> void:
	var t := fposmod(now,lap)
	var score := 0.
	var last: Array = rolls.cue.first
	for k: Dictionary in turns:
		if t>=k.rest:
			last = k.track[-1]
			score += 2.*float(k.good)
			continue
		cue.visible = false
		var d := Vector2(cos(k.aim),sin(k.aim))
		var way := atan2(d.x,d.y)
		if t<k.walk:
			var p := on_path(k.path,(t-k.from)*.92)
			act("cueman_walk",p[0],atan2(p[1].x,p[1].y))
			put_balls(last,last,0.)
		elif t<k.hit+.55:
			# 길에서 공 앞으로 반걸음 들어서며 엎드린다
			var near_: float = smoothstep(0.,.5,t-k.walk)
			act("cueman_aim",on_path(k.path,99.)[0].lerp(k.foot,near_),way)
			var u: float = t-k.hit
			var s := .075-.045*sin(TAU*2.*now*10./16.)
			if u>-.30:
				s = lerpf(s,.12,smoothstep(-.30,-.14,u))
				s = lerpf(s,-.10,smoothstep(-.10,.05,u))
			cue.visible = t>k.walk+.35
			var tip := Vector2(last[0],last[1])-d*(.0327+s)
			cue.position = TABLE+Vector3(tip.x,.040,tip.y)
			cue.basis = Basis(Vector3.UP,way)*Basis(Vector3.RIGHT,.045)
			if u<0.:
				put_balls(last,last,0.)
			else:
				follow(k.track,u*30.)
		else:
			act("cueman_stand",on_path(k.path,99.)[0].lerp(k.foot,1.-smoothstep(.55,.95,t-k.hit)),way)
			follow(k.track,(t-k.hit)*30.)
			score += 2.*float(k.good)*smoothstep(k.rest-.8,k.rest-.2,t)
		tally(score)
		return
	# 한 판이 끝나면 공을 처음 자리로 모아 놓는다
	cue.visible = false
	var u: float = t-(lap-9.)
	var home: Array = rolls.cue.home
	var p := on_path(home,u*.92)
	var there: bool = u*.92>=far_of(home)
	act("cueman_stand" if there else "cueman_walk",p[0],PI*.5 if there else atan2(p[1].x,p[1].y))
	put_balls(last,rolls.cue.first,smoothstep(5.6,8.2,u))
	tally(score*(1.-smoothstep(6.,7.5,u)))

func follow(track: Array,s: float) -> void:
	var i := clampi(int(s),0,track.size()-1)
	put_balls(track[i],track[mini(i+1,track.size()-1)],clampf(s-i,0.,1.))

func tally(score: float) -> void:
	for i in beads.size():
		var over := clampf(score-i,0.,1.) if i<14 else float(i<20)
		beads[i].position = Vector3(lerpf(2.45-(i%14)*.046,-2.10+(i%14)*.046,over) if i<14 else lerpf(2.45-(i-14)*.046,-2.10+(i-14)*.046,over),TOP-.62-(i/14)*.20,-5.95)

func pin_roll(now: float) -> void:
	var way: Array = rolls.pin.way
	var t := fposmod(now,way.size()/30.-.05)
	var i := int(t*30.)
	var a: Array = way[i]
	var b: Array = way[mini(i+1,way.size()-1)]
	var far_ := absf(a[0]-b[0])+absf(a[1]-b[1])>.3
	var f := 0. if far_ else t*30.-i
	pill.position = PIN+field(lerpf(a[0],b[0],f),lerpf(a[1],b[1],f),.014)
	for k in 2:
		var on := 0.
		for h: float in rolls.pin.flips[k]:
			on = maxf(on,1.-smoothstep(.05,.18,absf(t-h)))
		flips[k].rotation.y = (-.45+1.0*on)*(1. if k==0 else -1.)
	for k in 3:
		var lit := false
		for h: float in rolls.pin.hits[k]:
			lit = lit or (t>=h and t<h+.16)
		bumps[k*2+1].visible = lit

# ---- 화면 속 놀이. 모두 시각만으로 그린다
const SCREEN := Vector2i(54,40)
func dab(n: int,x: float,y: float,w: int,h: int,tint: String) -> void:
	screens[n].fill_rect(Rect2i(roundi(x),roundi(y),w,h),Color(tint))

func rnd(i: int) -> float: return fposmod(sin(i*12.9898+4.1)*43758.5453,1.)

func digits(n: int,x: int,y: int,number: int,tint: String) -> void:
	const F := ["757","262","747","717","551","616","647","711","777","751"]      # 자리마다 가운데 두 줄을 어림한 숫자
	var s := "%05d"%number
	for i in s.length():
		var f: String = F[int(s[i])]
		for r in 3:
			for c in 3:
				if int(f[r])>>(2-c)&1:
					dab(n,x+i*4+c,y+r*2,1,2 if r<2 else 1,tint)

# 流れ星: 떨어지는 별을 아래에서 쏘아 맞힌다
func play_0(t: float) -> void:
	screens[0].fill(Color("0b1220"))
	for i in 22:
		dab(0,rnd(i)*54,fposmod(rnd(i+50)*40.+t*(2.+i%3),40.),1,1,"4a5a70" if i%3 else "a8b4b8")
	var ship := 26.
	for i in 6:
		var life := 3.6
		var u := fposmod(t+i*life/6.,life)
		var n := int(floorf((t+i*life/6.)/life))*7+i
		var x := 6.+rnd(n)*42.
		if u<2.7:
			var y := 6.+u*8.
			for k in 4:
				dab(0,x-k,y-k*1.5,2,1,["f6e0a4","d4933a","ab6727","75401b"][k])
			dab(0,x,y,2,2,"eee4cc")
			if u>2.25:
				ship = x
			if u>2.35:
				dab(0,x+.5,34.-(u-2.35)*30.,1,3,"8fd0c0")
		elif u<3.0:
			var r := (u-2.7)*16.
			for k in 6:
				dab(0,x+cos(k*TAU/6.)*r,27.6+sin(k*TAU/6.)*r,1,1,"ecbd62")
	ship = 27.+20.*sin(t*1.1)*.6+(ship-27.)*.4
	dab(0,ship-2,36,6,2,"c4cfc4")
	dab(0,ship,34,2,2,"c4683f")
	digits(0,2,2,int(t)*30%99990,"ecbd62")

# 夜釣り: 배에서 줄을 내려 물고기를 낚는다
func play_1(t: float) -> void:
	screens[1].fill(Color("10283a"))
	dab(1,0,0,54,10,"1c1a2e")
	dab(1,42,2,4,4,"f6e0a4")
	for i in 14:
		dab(1,fposmod(i*4.+t*1.5,54.),10+(i%2),3,1,"56727c")
	var boat := 24.+6.*sin(t*.5)
	dab(1,boat-5,7,12,2,"93694a")
	dab(1,boat-3,9,8,1,"6b4830")
	dab(1,boat-1,3,2,4,"c4683f")
	dab(1,boat-1,2,2,1,"e0a06c")
	var u := fposmod(t,6.)
	var down := smoothstep(.4,2.4,u)*(1.-smoothstep(3.2,5.2,u))
	var x := boat+7.
	dab(1,x,4,1,int(3+down*26.),"d0c6ae")
	dab(1,boat+1,4,7,1,"bd9870")
	for i in 5:
		var y := 14.+i*5.
		var way := 1. if i%2 else -1.
		var fx := fposmod(rnd(i)*70.+way*t*(5.+i*1.6),70.)-8.
		if i==2 and u>2.6 and u<5.4:
			fx = x-2.
			y = 6.+down*26.
		dab(1,fx,y,6,3,["8fa88c","d4933a","c4683f","8ba3a2","bdb46c"][i])
		dab(1,fx+(-2. if way>0. else 6.),y-1,2,5,["547666","ab6727","a23f2b","56727c","8a8c4a"][i])
		dab(1,fx+(4. if way>0. else 1.),y+1,1,1,"0c090b")
	digits(1,2,2,int(t/6.)*120%99990,"eee4cc")

# 石くずし: 공으로 벽돌을 깬다
func bounce(s: float,span: float) -> float: return span-absf(fposmod(s,span*2.)-span)
func play_2(t: float) -> void:
	screens[2].fill(Color("151012"))
	dab(2,0,8,54,1,"5a5651")
	var u := fposmod(t,40.)
	var broken := int(u*1.15)
	for r in 5:
		for c in 9:
			var turn := (r*9+c*7+r*r*5)%45
			if turn>=broken:
				dab(2,c*6,10+r*3,5,2,["c4683f","d4933a","bdb46c","8fa88c","8ba3a2"][r])
	var bx := bounce(u*19.,52.)
	var by := 25.+bounce(u*15.,11.)
	dab(2,clampf(bx-4.+2.*sin(u*3.),0.,45.),38,9,1,"eee4cc")
	dab(2,bx,by,2,2,"eee4cc")
	digits(2,2,2,broken*50,"d4933a")

# 下り坂: 굽은 비탈길을 자전거로 내려간다
func play_3(t: float) -> void:
	screens[3].fill(Color("262f1e"))
	var bend := func(s: float) -> float: return 27.+11.*sin(s*.045)+5.*sin(s*.11+1.)
	for y in 40:
		var s := t*22.-y
		var x: float = bend.call(s)
		dab(3,x-9,y,18,1,"5a5651")
		dab(3,x-10,y,1,1,"d0c6ae" if posmod(int(floorf(s)),6)<3 else "a23f2b")
		dab(3,x+9,y,1,1,"d0c6ae" if posmod(int(floorf(s)),6)<3 else "a23f2b")
		if posmod(int(floorf(s)),8)<3:
			dab(3,x,y,1,1,"d4933a")
	for i in 7:
		var row := int(floorf((t*22.)/10.))-i+2
		var y := t*22.-row*10.
		var x: float = bend.call(row*10.)+(14. if row%2 else -17.)+rnd(row)*4.
		dab(3,x,y,4,4,"5b6638")
		dab(3,x+1,y-1,2,2,"8a8c4a")
	var me: float = bend.call(t*22.-31.)+3.*sin(t*1.7)
	dab(3,me,29,1,6,"0c090b")
	dab(3,me-1,31,3,2,"c4683f")
	dab(3,me,30,1,1,"e0a06c")
	digits(3,2,2,int(t*22.)%99990,"eee4cc")

# ---- 문. 안으로 열린다
func entrance() -> void:
	door = Node3D.new()
	door.position = Vector3(PORCH[0]+.01,.02,-.08)
	add_child(door)
	town.stage = door
	town.bins = {}
	var s := Vector2(1.08,2.26)
	once("gm_door",Vector3(0,s.y,.02),Vector3.RIGHT,Vector3.DOWN,s)
	once("gm_door",Vector3(s.x,s.y,-.02),Vector3.LEFT,Vector3.DOWN,s)
	town.face("gm_dark",Vector3(s.x,s.y,.02),Vector3.FORWARD,Vector3.DOWN,Vector2(.04,s.y))
	town.pack()
	for node in door.get_children():
		node.layers = 4|ROOM
		node.set_instance_shader_parameter("fold",Vector4(0,0,1.2,-2.))
	pane(Vector3(.12,s.y-.13,0),Vector3.RIGHT,Vector2(s.x-.24,1.57),door)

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
	if p.z<.12 and p.z>-.75 and gap<.8 and p.y<2.5 and p.x>SPLIT:
		return false
	return not under(p).is_empty()

func stand(p: Vector3) -> float:
	var h := under(p)
	return h[0] if h else clampf(p.y-1.6,0.,F2)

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
		wanted = p.z>-1.3 and p.z<(1.5 if not wanted else 1.9) and absf(p.x-.5)<(.8 if p.z>0. else 1.) and p.y<2.5
	gap = move_toward(gap,1. if wanted else 0.,delta/1.0)
	settle()
	var clock: float = town.clock
	var now: float = floorf(clock*15.)/15.
	for i in hung_.size():
		hung_[i].rotation.z = .010*sin(now*.8+i*2.3)
	if int(now*15.+.5)!=drawn:
		drawn = int(now*15.+.5)
		play_0(now)
		play_1(now)
		play_2(now)
		play_3(now)
		for i in 4:
			glass_[i].update(screens[i])
	for i in glows.size():
		glows[i].light_energy = [.45,.40,.5,.45][i]*(1.+.10*sin(now*7.+i*2.)+.06*sin(now*17.+i))
	pin_roll(clock)
	shoot_pool(clock)
	ray.light_energy = 4.2*(1.+.04*sin(now*.5))
	dusk.light_energy = 3.6*(1.+.04*sin(now*.45))

func settle() -> void:
	door.rotation.y = 1.45*smoothstep(0.,1.,smoothstep(.05,1.,gap))
