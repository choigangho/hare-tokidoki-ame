extends "res://pixel/Shop.gd"
## 금붕어 가게 水無月. 대나무 발에 덩굴을 올린 나지막한 단층집이다. 문은 옆으로 미는 유리문이다.
## 안은 짙은 남빛이고 천장 가운데가 유리다. 거기서 떨어진 볕이 물에 닿아 벽과 천장에 일렁인다(ripple.gdshader).
## 금붕어는 한 마리씩 입체로 헤엄친다(school). 나무 수조에서는 등을, 유리 수조에서는 옆을 보게 된다. 자리는 모두 시각만으로 정한다.
## 이 노드의 +z 가 거리, +x 가 동쪽이다.
const LOT := [27.,32.5,-1]
const WALK := [Vector2(30.35,-1.8),Vector2(30.35,-4.1),Vector2(31.0,-4.2),Vector2(31.0,-8.6),Vector2(28.4,-8.6),Vector2(28.4,-4.1),Vector2(30.35,-4.1),Vector2(30.35,-1.8),Vector2(26.9,-.4)]
const FILM := {"clock":3.,"take":[[0.,Vector3(26.6,1.60,.80),Vector3(30.2,1.90,-3.4)],[4.5,Vector3(29.2,1.60,-.60),Vector3(30.2,1.90,-3.6)],[7.5,Vector3(30.3,1.60,-1.80),Vector3(29.9,1.40,-6.0)],[10.5,Vector3(30.35,1.60,-3.80),Vector3(29.6,.60,-6.0)],[14.,Vector3(30.90,1.60,-4.20),Vector3(29.7,.50,-5.6)],[19.,Vector3(30.90,1.45,-5.50),Vector3(29.7,.45,-5.9)],[24.,Vector3(30.95,1.50,-6.80),Vector3(31.9,1.20,-7.3)],[28.,Vector3(30.80,1.50,-8.40),Vector3(29.9,1.25,-9.6)],[34.,Vector3(29.50,1.45,-8.55),Vector3(29.4,1.25,-9.7)],[38.,Vector3(28.45,1.50,-8.40),Vector3(27.5,1.30,-7.4)],[43.,Vector3(28.40,1.50,-6.40),Vector3(27.3,1.25,-5.9)],[47.,Vector3(28.35,1.55,-5.00),Vector3(29.8,.50,-6.6)],[52.,Vector3(28.50,1.60,-4.12),Vector3(29.9,2.60,-7.4)]]}
const ROOM := 32         # 과자 가게와 같은 층. 열여덟 걸음 떨어졌다
const HALF := 2.62
const BACK := -6.35
const TOP := 3.15
const PORCH := [-.62,1.36]          # 유리문 두 짝이 든 자리
const POOLS := [Rect2(-.55,-3.05,1.10,1.75),Rect2(-.55,-4.75,1.10,1.40)]
const DIP := .46         # 나무 수조의 수면
const WALL_TANK := AABB(Vector3(-1.45,.72,-6.28),Vector3(2.9,1.10,.62))
const WAYS := [
	[-2.7,2.7,.7,.95,0.,0.,0],[.45,.95,-.95,.95,0.,0.,0],[-1.62,1.55,-.92,-.60,0.,0.,0],[-1.62,-.86,-5.32,-.60,0.,0.,0],[.86,1.45,-5.32,-.60,0.,0.,0],[-1.62,1.45,-5.32,-5.05,0.,0.,0]]
var floors: Array[Node3D] = []
var door: Node3D
var ray: SpotLight3D
var hung_: Array[Node3D] = []
var moving: Array[ShaderMaterial] = []
var shoals: Array[Dictionary] = []
var weeds: Array[Node3D] = []
var bubbles: MultiMeshInstance3D
var wells: Array[Vector3] = []
var dice := RandomNumberGenerator.new()

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "fish"
	own = true
	deep = -BACK
	position = at
	name = "fish"
	dice.seed = 26
	town.street.add_child(self)
	var kept: Dictionary = town.bins
	town.eye.cull_mask |= ROOM
	town.under.cull_mask |= ROOM
	storey(1,0.,front_)
	storey(ROOM,1.15,shop_)
	storey(ROOM,1.6,water_)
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

func bar(a: Vector3,b: Vector3,w := .03,title := "kg_iron") -> void:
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
	wall("kg_board",Vector2(-2.75,0),Vector2(2.75,0),0.,3.30,[[.30,1.95,.72,2.10],[2.13,4.11,0.,2.24],[4.30,5.25,.72,2.10]])
	for k: Array in [[-2.45,1.65],[1.55,.95]]:
		pane(Vector3(k[0],2.10,-.03),Vector3.RIGHT,Vector2(k[1],1.38),node)
		slab("kg_wood",Vector3(k[0]+k[1]*.5,.69,.02),Vector3(k[1]+.1,.05,.12))
	for x: float in [PORCH[0]-.04,PORCH[1]+.04]:
		slab("kg_dark",Vector3(x,0,.0),Vector3(.09,2.3,.14))
	slab("kg_dark",Vector3(.37,2.22,.0),Vector3(2.1,.09,.14))
	slab("kg_wood",Vector3(.37,-.02,.0),Vector3(2.0,.05,.18))
	# 골 함석 지붕
	sheet_("kg_roof",Vector3(-2.82,3.22,.95),Vector3(2.82,3.22,.95),Vector3(2.82,4.0,-1.4),Vector3(-2.82,4.0,-1.4))
	sheet_("kg_dark",Vector3(2.82,3.18,.95),Vector3(-2.82,3.18,.95),Vector3(-2.82,3.46,.0),Vector3(2.82,3.46,.0))
	slab("kg_dark",Vector3(0,3.12,.93),Vector3(5.6,.10,.05))
	for i in 8:
		bar(Vector3(-2.6+i*.743,3.17,.90),Vector3(-2.6+i*.743,3.44,.0),.045,"kg_dark")
	town.crate("kg_name","kg_dark",Vector3(.37,2.42,.12),.07,0.,false)
	# 대나무 발과 덩굴
	for side: Array in [[-2.72,-1.02],[1.66,2.72]]:
		var x0: float = side[0]
		var x1: float = side[1]
		var n := int((x1-x0)/.21)
		for i in n+1:
			var x := lerpf(x0,x1,float(i)/n)
			bar(Vector3(x,.05,.78),Vector3(x,3.14,.90),.022,"kg_bamboo")
		for i in 10:
			var y := .30+i*.30
			bar(Vector3(x0-.03,y,.80+y*.035),Vector3(x1+.03,y,.80+y*.035),.018,"kg_bamboo")
		slab("kg_board",Vector3((x0+x1)*.5,.0,.80),Vector3(x1-x0+.08,.26,.26))
		for i in int((x1-x0)*120.):
			var y := 3.12-pow(dice.randf(),1.35)*2.9
			var x := dice.randf_range(x0-.08,x1+.08)
			if absf((x-x0)/(x1-x0)-.5)<.24 and y>.95 and y<2.0 and dice.randf()<.72:      # 창 앞은 성기게
				continue
			frond(Vector3(x,y,.83+y*.035+dice.randf_range(-.03,.09)),[0,1,1,3,0,2,1,0][dice.randi()%8],dice.randf_range(.8,1.35))
		for i in int((x1-x0)*7.):
			var y := dice.randf_range(.5,3.0)
			frond(Vector3(dice.randf_range(x0,x1),y,.93+y*.035),-1,1.2)
	for i in 150:      # 처마 끝으로 늘어진 덩굴
		var x := dice.randf_range(-2.8,2.8)
		var y := 3.26-pow(dice.randf(),2.2)*(.62 if absf(x-.35)>1.3 else .24)
		frond(Vector3(x,y,.97+dice.randf_range(-.04,.06)),[0,1,3,1,2,0][dice.randi()%6],dice.randf_range(.8,1.3))
	# 처마 밑 유리 어항
	for i in 5:
		var x: float = [-2.45,-1.95,-1.42,1.98,2.42][i]
		var g := piece(Vector3(x,3.12,1.10+.05*(i%2)),0.,func() -> void:
			var s: Vector2 = town.extent("kg_globe%d"%(i%2))*1.15
			bar(Vector3.ZERO,Vector3(0,-.10-.09*(i%3),0),.004,"kg_iron")
			town.loose("kg_globe%d"%(i%2),Vector3(0,-.10-.09*(i%3)-s.y,0)))
		hung_.append(g)
	# 문 앞 수조와 양동이
	tub(Rect2(-.98,.16,.34,.42),.30,.24)
	town.crate("kg_flag","kg_dark",Vector3(1.58,1.40,1.02),.01,PI*.5,true)
	bar(Vector3(1.58,2.80,1.24),Vector3(1.58,2.80,.86),.02,"kg_bamboo")
	town.lamp(Vector3(.4,2.75,.80),"ffcf90",.9,2.6)
	town.lamp(Vector3(-1.9,2.3,1.5),"ffdcae",.8,2.6)
	town.lamp(Vector3(2.2,2.3,1.5),"ffdcae",.6,2.2)

func frond(at: Vector3,n: int,s: float) -> void:
	var title := "kg_bloom" if n<0 else "kg_leaf%d"%n
	var b := Basis.from_euler(Vector3(dice.randf_range(-.7,.4),dice.randf_range(-.8,.8),dice.randf_range(-.9,.9)))
	var e: Vector2 = town.extent(title)*s
	once(title,at-b.x*e.x*.5+b.y*e.y*.5,b.x,-b.y,e)

# 판자로 짠 네모난 수조. y0 은 바닥 높이, h 는 물 깊이
func tub(r: Rect2,y0: float,h: float) -> void:
	var c := r.get_center()
	var top := y0+h+.05
	deck("kg_deep",r.position.x,r.end.x,r.position.y,r.end.y,y0+.02)
	for k: float in [-1.,1.]:
		slab("kg_tub",Vector3(c.x+k*(r.size.x*.5+.02),y0-.03,c.y),Vector3(.04,top-y0+.03,r.size.y+.08))
		slab("kg_tub",Vector3(c.x,y0-.03,c.y+k*(r.size.y*.5+.02)),Vector3(r.size.x+.08,top-y0+.03,.04))
		for z: float in [r.position.y+.12,r.end.y-.12]:
			slab("kg_dark",Vector3(c.x+k*(r.size.x*.5-.06),0,z),Vector3(.08,y0,.08))
		for a: float in [-.3,.3]:
			slab("kg_iron",Vector3(c.x+k*(r.size.x*.5+.043),y0+.06,c.y+a*r.size.y),Vector3(.006,.03,.05))

# ---- 가게 안
func shop_(node: Node3D) -> void:
	const Z := -.05
	deck("kg_floor",-HALF,HALF,BACK,Z,.02)
	wall("kg_wall",Vector2(-HALF,Z),Vector2(-HALF,BACK),0.,TOP)
	wall("kg_wall",Vector2(HALF,BACK),Vector2(HALF,Z),0.,TOP)
	wall("kg_wall",Vector2(-HALF,BACK),Vector2(HALF,BACK),0.,TOP)
	wall("kg_board",Vector2(HALF,-.03),Vector2(-HALF,-.03),0.,TOP,[[.12,1.07,.72,2.10],[1.26,3.24,0.,2.24],[3.42,5.07,.72,2.10]])
	# 가운데가 유리인 천장
	const GX := .95
	const G0 := -5.0
	const G1 := -1.25
	deck("kg_ceil",-HALF,-GX,BACK,Z,TOP)
	deck("kg_ceil",GX,HALF,BACK,Z,TOP)
	deck("kg_ceil",-GX,GX,BACK,G0,TOP)
	deck("kg_ceil",-GX,GX,G1,Z,TOP)
	for x: float in [-GX,0.,GX]:
		slab("kg_dark",Vector3(x,TOP-.10,(G0+G1)*.5),Vector3(.07,.16,G1-G0+.06))
	for i in 6:
		slab("kg_dark",Vector3(0,TOP-.08,lerpf(G0,G1,i/5.)),Vector3(GX*2.,.12,.05))
	for z: float in [G0-.05,G1+.05,-.35]:
		slab("kg_dark",Vector3(0,TOP-.18,z),Vector3(HALF*2.,.18,.12))
	for r: Rect2 in POOLS:
		tub(r,.22,DIP-.22)
	racks()
	shelves()
	great(node)
	town.actor("squatter_look",Vector3(-.42,0,-.93),PI,.1)
	town.actor("netman_scoop",Vector3(-.10,0,-5.42),0.,.0)
	town.actor("gazer__tank",Vector3(1.62,0,-5.42),PI*1.12,.2)
	# 바닥의 고무관과 양동이
	for i in 16:
		var a := i*.36
		bar(Vector3(1.9+cos(a)*(.16+i*.004),.04,-.62+sin(a)*(.16+i*.004)),Vector3(1.9+cos(a+.36)*(.164+i*.004),.04,-.62+sin(a+.36)*(.164+i*.004)),.022,"kg_enamel")
	lathe("kg_enamel",Vector3(-2.25,.02,-.55),[[0.,.12],[.24,.15],[.25,.155],[.24,.14],[.03,.11]])
	for k: Array in [[Vector3(0.,2.02,-1.05),.8,false],[Vector3(-1.4,2.10,-3.2),.55,false],[Vector3(1.35,2.10,-3.6),.55,false]]:
		hung_.append(quiet(piece(Vector3(k[0].x,TOP-.02,k[0].z),0.,func() -> void:
			var h: float = town.extent("kg_lamp").y
			slab("kg_iron",Vector3(0,k[0].y+h-TOP,0),Vector3(.012,TOP-.02-k[0].y-h+.02,.012))
			town.loose("kg_lamp",Vector3(0,k[0].y-TOP+.02,0))
			town.lamp(Vector3(0,k[0].y-TOP-.01,0),"ffc478",k[1],2.6,k[2]))))
	ray = beam(Vector3(-3.4,9.4,-.8),Vector3(.25,.4,-3.2),12.5,8.,ROOM,ROOM)

# 왼쪽 쇠 선반의 유리 수조. 세 단에 네 개씩
const CELL := Vector3(.42,.34,.92)      # 깊이, 높이, 너비
func cell(k: int,i: int) -> Vector3:      # 수조의 뒤 왼쪽 아래
	return Vector3(-HALF+.06,.42+k*.62,-1.28-(i+1)*.98)

func racks() -> void:
	for z: float in [-1.22,-3.20,-5.22]:
		for x: float in [-HALF+.05,-HALF+.52]:
			slab("kg_iron",Vector3(x,0,z),Vector3(.04,2.42,.04))
	for k in 4:
		slab("kg_iron",Vector3(-HALF+.285,.38+k*.62,-3.22),Vector3(.50,.035,4.04))
	for k in 3:
		for i in 4:
			var a := cell(k,i)
			var c := a+Vector3(CELL.x*.5,0,CELL.z*.5)
			once("kg_water%d"%((i+k)%3),a+Vector3(.005,CELL.y,CELL.z),Vector3.FORWARD,Vector3.DOWN,Vector2(CELL.z,CELL.y))
			deck("kg_gravel",a.x,a.x+CELL.x,a.z,a.z+CELL.z,a.y+.035)
			slab("kg_gravel",c+Vector3(CELL.x*.5-.012,.012,0),Vector3(.008,.026,CELL.z-.02))
			for z: float in [a.z+.004,a.z+CELL.z-.004]:
				for x: float in [a.x+.006,a.x+CELL.x-.006]:
					slab("kg_iron",Vector3(x,a.y,z),Vector3(.014,CELL.y,.014))
			for y: float in [a.y,a.y+CELL.y-.008]:
				slab("kg_iron",Vector3(a.x+CELL.x-.006,y,c.z),Vector3(.014,.014,CELL.z))
			for j in 2+(i+k)%2:
				weed(Vector3(a.x+.06+.10*j,a.y+.03,a.z+.14+j*.30+.1*(k%2)),(i+j)%3,.95)
			pane(Vector3(a.x+CELL.x,a.y+CELL.y,a.z+CELL.z),Vector3.FORWARD,Vector2(CELL.z,CELL.y),town.stage)
			wells.append(Vector3(a.x+.10,a.y+.04,a.z+CELL.z-.08))
			if (i+k)%2==0:
				once("kg_tag%d"%((i+k*2)%3),Vector3(a.x+CELL.x+.012,a.y-.0,c.z+.12),Vector3.FORWARD,Vector3.DOWN,Vector2(.24,.155)*.8)
	for i in 2:
		town.lamp(Vector3(-HALF+.75,1.25,-2.1-i*2.),"86c8bc",.65,1.7)

func weed(at: Vector3,n: int,s: float) -> void:
	weeds.append(piece(at,dice.randf()*3.,func() -> void:
		var e: Vector2 = town.extent("kg_weed%d"%n)*s*Vector2(.62,.40 if s<1. else 1.)
		for k in 2:
			var d := Basis(Vector3.UP,k*PI*.5).x
			once("kg_weed%d"%n,Vector3(0,e.y,0)-d*e.x*.5,d,Vector3.DOWN,e)))

# 오른쪽: 유리 어항과 도구를 놓은 나무 선반, 물 받는 돌 개수대
func shelves() -> void:
	for k in 4:
		var y := .55+k*.50
		slab("kg_wood",Vector3(HALF-.20,y-.03,-2.75),Vector3(.38,.03,3.1))
		for i in 6:
			var z := -1.40-i*.53
			if (i+k)%3==0:
				bowl_(Vector3(HALF-.22,y,z),dice.randf_range(.85,1.1))
			elif (i+k)%3==1:
				lathe("kg_enamel",Vector3(HALF-.22,y,z),[[0.,.09],[.10,.13],[.11,.135],[.10,.12],[.02,.08]])
				lathe("kg_deep",Vector3(HALF-.22,y+.08,z),[[0.,.12],[.004,.002]])
			else:
				for j in 3:
					lathe("kg_bamboo" if j%2 else "kg_tub",Vector3(HALF-.24+.03*j,y,z-.10+j*.10),[[0.,.034],[.11+.03*j,.036],[.112+.03*j,.004]])
	for z: float in [-1.17,-2.75,-4.33]:
		slab("kg_dark",Vector3(HALF-.20,.02,z),Vector3(.36,2.20,.035))
	# 벽에 건 뜰채
	for i in 5:
		var z := -4.62-i*.17
		bar(Vector3(HALF-.03,1.10,z),Vector3(HALF-.03,1.95,z),.018,"kg_bamboo")
		lathe_ring(Vector3(HALF-.04,1.02,z),.075)
	slab("kg_floor",Vector3(HALF-.28,0,-5.05),Vector3(.55,.62,.62))
	slab("kg_deep",Vector3(HALF-.28,.60,-5.05),Vector3(.43,.03,.50))
	bar(Vector3(HALF-.04,1.02,-5.05),Vector3(HALF-.26,1.02,-5.05),.03,"kg_iron")
	bar(Vector3(HALF-.26,1.02,-5.05),Vector3(HALF-.26,.92,-5.05),.03,"kg_iron")

func lathe_ring(at: Vector3,r: float) -> void:
	for i in 12:
		var a := TAU*i/12.
		var b := TAU*(i+1)/12.
		bar(at+Vector3(0,cos(a),sin(a))*r,at+Vector3(0,cos(b),sin(b))*r,.010,"kg_bamboo")

# 둥근 유리 어항. 물과 자갈이 들었다
func bowl_(at: Vector3,s: float) -> void:
	lathe("kg_gravel",at,[[0.,.07*s],[.03*s,.115*s],[.045*s,.11*s],[.05*s,.004]])
	lathe("kg_iron",at+Vector3.UP*.225*s,[[0.,.075*s],[.012*s,.078*s],[.014*s,.066*s],[.0,.064*s]])
	var ball := SphereMesh.new()
	ball.radius = .135*s
	ball.height = .235*s
	ball.radial_segments = 14
	ball.rings = 7
	var node := MeshInstance3D.new()
	node.mesh = ball
	node.position = at+Vector3.UP*.118*s
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(.42,.66,.68,.26)
	glass.roughness = .12
	glass.metallic_specular = .8
	node.material_override = glass
	town.stage.add_child(node)
	shoals_at.append([at+Vector3(0,.12*s,0),s])

var shoals_at := []
# 안쪽 벽의 큰 수조
func great(node: Node3D) -> void:
	var a := WALL_TANK.position
	var s := WALL_TANK.size
	slab("kg_dark",Vector3(a.x+s.x*.5,0,a.z+s.z*.5),Vector3(s.x+.14,a.y,s.z+.10))
	for i in 5:
		slab("kg_wood",Vector3(a.x+.29+i*.58,.10,a.z+s.z+.055),Vector3(.52,.54,.012))
		slab("kg_iron",Vector3(a.x+.29+i*.58,.40,a.z+s.z+.065),Vector3(.08,.02,.014))
	once("kg_big",Vector3(a.x,a.y+s.y,a.z+.02),Vector3.RIGHT,Vector3.DOWN,Vector2(s.x,s.y))
	for k: Array in [[a.x,Vector3.FORWARD],[a.x+s.x,Vector3.BACK]]:
		once("kg_big",Vector3(k[0]+(.004 if k[1]==Vector3.FORWARD else -.004),a.y+s.y,a.z+s.z if k[1]==Vector3.FORWARD else a.z),k[1],Vector3.DOWN,Vector2(s.z,s.y))
	deck("kg_gravel",a.x,a.x+s.x,a.z,a.z+s.z,a.y+.05)
	slab("kg_gravel",Vector3(a.x+s.x*.5,a.y+.0,a.z+s.z-.012),Vector3(s.x,.052,.012))
	for i in 5:      # 돌과 물풀
		lathe("kg_floor",Vector3(a.x+.3+i*.56,a.y+.04,a.z+.18+.14*(i%2)),[[0.,.10],[.05+.03*(i%3),.085],[.09+.04*(i%3),.03],[.10+.04*(i%3),.002]])
	for i in 9:
		weed(Vector3(a.x+.16+i*.33,a.y+.05,a.z+.12+.11*(i%3)),i%3,1.05-.02*(i%4))
	for x: float in [a.x-.03,a.x+s.x+.03]:
		slab("kg_dark",Vector3(x,a.y,a.z+s.z),Vector3(.07,s.y+.05,.07))
	slab("kg_dark",Vector3(a.x+s.x*.5,a.y+s.y,a.z+s.z*.5),Vector3(s.x+.14,.10,s.z+.10))
	slab("kg_dark",Vector3(a.x+s.x*.5,a.y-.03,a.z+s.z+.01),Vector3(s.x+.10,.05,.06))
	pane(Vector3(a.x,a.y+s.y,a.z+s.z+.01),Vector3.RIGHT,Vector2(s.x,s.y),node)
	node.get_child(-1).material_override.set_shader_parameter("veil",.12)      # 코앞에서 물속을 보는 유리라 맞은편 집이 네모로 비치면 판처럼 보인다
	for i in 3:
		wells.append(Vector3(a.x+.45+i*1.0,a.y+.06,a.z+.20))
	town.lamp(Vector3(-.75,a.y+s.y-.10,a.z+s.z*.5),"9adcd0",.85,1.9)
	town.lamp(Vector3(.75,a.y+s.y-.10,a.z+s.z*.5),"9adcd0",.85,1.9)
	town.lamp(Vector3(0,1.3,-5.15),"7cc4c0",.55,2.4)
	once("kg_tag1",Vector3(-1.0,.70,a.z+s.z+.045),Vector3.RIGHT,Vector3.DOWN,Vector2(.34,.22))

# ---- 물에서 일렁이는 것과 금붕어
func glint(kind: int,at: Vector3,right: Vector3,down: Vector3,size_in: Vector2,power: float,tint := "ffc875") -> void:
	var mesh := QuadMesh.new()
	mesh.size = size_in
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.basis = Basis(right,-down,right.cross(-down))
	node.position = at+right*size_in.x*.5+down*size_in.y*.5
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/ripple.gdshader")
	mat.set_shader_parameter("size",size_in)
	mat.set_shader_parameter("kind",kind)
	mat.set_shader_parameter("power",power)
	mat.set_shader_parameter("tint",Color(tint))
	node.material_override = mat
	town.stage.add_child(node)
	moving.append(mat)

func water_(_node: Node3D) -> void:
	for r: Rect2 in POOLS:
		glint(1,Vector3(r.position.x-.25,DIP,r.position.y-.35),Vector3.RIGHT,Vector3.BACK,r.size+Vector2(.5,.7),.24)
	glint(1,Vector3(-HALF+.02,3.1,-.9),Vector3.FORWARD,Vector3.DOWN,Vector2(4.4,1.5),.16)
	glint(1,Vector3(HALF-.02,3.1,-5.3),Vector3.BACK,Vector3.DOWN,Vector2(4.4,1.6),.28)
	glint(1,Vector3(-2.5,TOP-.02,-6.3),Vector3.RIGHT,Vector3.BACK,Vector2(5.,2.2),.24,"8ed0c4")
	glint(1,Vector3(-2.3,.04,-6.0),Vector3.RIGHT,Vector3.BACK,Vector2(4.6,2.0),.16,"8ed0c4")
	# 떼마다: 어느 물, 몇 마리, 크기. 물의 위쪽을 조금 남긴다
	for i in 2:
		var r: Rect2 = POOLS[i]
		var box := AABB(Vector3(r.position.x+.08,DIP-.15,r.position.y+.08),Vector3(r.size.x-.16,.10,r.size.y-.16))
		school(box,[0,1][i],18-i*4,.135,.8)
		school(box,[3,0][i],8,.125,.8)
		school(box,2,5,.14,.7)
	var a := WALL_TANK
	var box := AABB(a.position+Vector3(.16,.22,.14),a.size-Vector3(.32,.42,.26))
	school(box,0,6,.17,.55)
	school(box,1,6,.19,.5)
	school(box,2,3,.18,.45)
	school(box,3,4,.17,.55)
	for k in 3:
		for i in 4:
			var c := cell(k,i)
			school(AABB(c+Vector3(.08,.10,.10),Vector3(CELL.x-.16,CELL.y-.18,CELL.z-.20)),(i+k*2)%4,4+(i+k)%3,.075+.015*(i%2),.6)
	for k: Array in shoals_at:
		school(AABB(k[0]-Vector3(.055,.025,.055)*k[1],Vector3(.11,.05,.11)*k[1]),[0,3,1][dice.randi()%3],1,.062,.5)
	# 공기 방울
	var ball := BoxMesh.new()
	ball.size = Vector3.ONE*.011
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = ball
	many.instance_count = wells.size()*9
	bubbles = MultiMeshInstance3D.new()
	bubbles.multimesh = many
	bubbles.material_override = town.skin("kg_bubble")
	bubbles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	town.stage.add_child(bubbles)

# 금붕어 몸 하나. 길이 1, 머리가 +z. 가로 무늬의 한가운데가 등이다
func body_(n: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [[.50,.03,.03],[.44,.10,.10],[.32,.155,.18],[.12,.185,.235],[-.10,.155,.205],[-.30,.085,.12],[-.42,.04,.07]]
	const M := 10
	for i in rings.size()-1:
		for j in M:
			var q := []
			for c: Array in [[i,j],[i+1,j],[i+1,j+1],[i,j+1]]:
				var u: float = float(c[1])/M
				var k: Array = rings[c[0]]
				q.append([Vector3(sin(TAU*u)*k[1],-cos(TAU*u)*k[2],k[0]),Vector3(sin(TAU*u)/k[1],-cos(TAU*u)/k[2],.0).normalized(),Vector2(u,(.5-k[0])/.92)])
			for t: int in [0,2,1,0,3,2]:
				tool.set_normal(q[t][1])
				tool.set_tangent(Plane(Vector3(0,0,1),1.))
				tool.set_uv(q[t][2])
				tool.add_vertex(q[t][0])
	return tool.commit()

# 꼬리와 지느러미. 뿌리가 원점이고 -z 로 뻗는다
func veil(n: int,fins: bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var card := func(at: Vector3,right: Vector3,down: Vector3,w: float,h: float) -> void:
		var out := right.cross(-down).normalized()
		var p := [at-right*w*.5,at+right*w*.5,at+right*w*.5+down*h,at-right*w*.5+down*h]
		var uv := [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]
		for t: int in [0,1,2,0,2,3,0,2,1,0,3,2]:
			tool.set_normal(out)
			tool.set_tangent(Plane(right,1.))
			tool.set_uv(uv[t])
			tool.add_vertex(p[t])
	if fins:
		card.call(Vector3(0,.12,.06),Vector3(0,0,-1),Vector3(0,.8,-.6),.30,.26)
		for k: float in [-1.,1.]:
			card.call(Vector3(k*.12,-.10,.16),Vector3(.3*k,0,-1).normalized(),Vector3(k*.75,-.5,-.4).normalized(),.16,.22)
	else:
		for k: float in [-1.,1.]:
			card.call(Vector3(0,0,.02),Vector3(k*.55,1,0).normalized(),Vector3(k*.45,-.12,-1).normalized(),.52,.62)
	return tool.commit()

func school(box: AABB,n: int,count: int,size_in: float,hurry: float) -> void:
	var seeds := []
	for i in count:
		seeds.append([dice.randf()*TAU,dice.randf()*TAU,dice.randf()*TAU,dice.randf_range(.75,1.2),dice.randf_range(.55,1.),dice.randf_range(.55,1.)])
	var parts := []
	for k in 3:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = body_(n) if k==0 else veil(n,k==2)
		many.instance_count = count
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = town.skin("kg_scale%d"%n if k==0 else "kg_tail%d"%n)
		node.custom_aabb = box.grow(.3)
		if box.size.x<.6:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		town.stage.add_child(node)
		parts.append(many)
	# 눈: 양쪽 볼에 검은 눈동자
	var dot := BoxMesh.new()
	dot.size = Vector3(.335,.052,.052)
	var eyes := MultiMesh.new()
	eyes.transform_format = MultiMesh.TRANSFORM_3D
	eyes.mesh = dot
	eyes.instance_count = count
	var look := MultiMeshInstance3D.new()
	look.multimesh = eyes
	look.material_override = town.skin("kg_dark")
	look.custom_aabb = box.grow(.3)
	look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	town.stage.add_child(look)
	parts.append(eyes)
	shoals.append({"box":box,"seeds":seeds,"size":size_in,"hurry":hurry,"parts":parts})

func swim(k: Dictionary,s: Array,t: float) -> Vector3:
	# 미끄러지다 멎고 다시 나아간다
	var u: float = t*k.hurry*s[3]*.42+.35*sin(t*.9*s[3]+s[2])
	var b: AABB = k.box
	return b.get_center()+Vector3(b.size.x*.5*s[4]*sin(u+s[0]+.5*sin(u*.37+s[1])),b.size.y*.5*sin(u*.61+s[2]),b.size.z*.5*s[5]*sin(u*.73+s[1]+.6*sin(u*.29+s[0])))

func swim_all(t: float) -> void:
	for k: Dictionary in shoals:
		for i in k.seeds.size():
			var s: Array = k.seeds[i]
			var p := swim(k,s,t)
			var v := swim(k,s,t+.12)-p
			var pace: float = v.length()/.12/k.size
			v.y *= .4
			var way := v.normalized() if v.length()>.00001 else Vector3.BACK
			var wave := sin(t*(5.+s[3]*3.)+s[0]*3.)*(.16+minf(pace,2.)*.12)
			var b := Basis.looking_at(-way,Vector3.UP)*Basis(Vector3.UP,wave*.35)
			var z: float = k.size*s[3]
			k.parts[0].set_instance_transform(i,Transform3D(b.scaled_local(Vector3.ONE*z),p))
			k.parts[2].set_instance_transform(i,Transform3D(b.scaled_local(Vector3.ONE*z),p))
			k.parts[3].set_instance_transform(i,Transform3D(b.scaled_local(Vector3.ONE*z),p+b*Vector3(0,.022*z,.315*z)))
			var root := p+b*Vector3(0,0,-.40*z)
			k.parts[1].set_instance_transform(i,Transform3D((b*Basis(Vector3.UP,-wave*1.6)).scaled_local(Vector3.ONE*z),root))

# ---- 문. 옆으로 민다
func entrance() -> void:
	var s := Vector2(1.02,2.20)
	for k in 2:
		var leaf_ := Node3D.new()
		leaf_.position = Vector3(PORCH[0]+k*.96,.03,-.10+k*.05)
		add_child(leaf_)
		town.stage = leaf_
		town.bins = {}
		once("kg_door",Vector3(0,s.y,.018),Vector3.RIGHT,Vector3.DOWN,s)
		once("kg_door",Vector3(s.x,s.y,-.018),Vector3.LEFT,Vector3.DOWN,s)
		for x: float in [0.,s.x]:
			slab("kg_dark",Vector3(x,0,0),Vector3(.012,s.y,.036))
		town.pack()
		for node in leaf_.get_children():
			node.layers = 4|ROOM
			node.set_instance_shader_parameter("fold",Vector4(0,0,1.2,-2.))
		pane(Vector3(.07,s.y-.09,0),Vector3.RIGHT,Vector2(s.x-.14,1.40),leaf_)
		door = leaf_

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
	return near and p.z<.75 and p.z>BACK and absf(p.x)<2.75 and p.y<5.

func allows(p: Vector3) -> bool:
	if p.z<.15 and p.z>-.30 and gap<.85 and absf(p.x-.4)<1.2:
		return false
	return not under(p).is_empty()

func stand(p: Vector3) -> float:
	var h := under(p)
	return h[0] if h else 0.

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
		wanted = p.z>-1.1 and p.z<(1.5 if not wanted else 1.9) and absf(p.x-.6)<(.8 if p.z>0. else 1.)
	gap = move_toward(gap,1. if wanted else 0.,delta/1.0)
	settle()
	var now: float = floorf(town.clock*15.)/15.
	for i in hung_.size():
		hung_[i].rotation.z = (.05 if i<5 else .010)*sin(now*.9+i*2.3)
	if p.length()<13.:
		swim_all(town.clock)
		for i in weeds.size():
			weeds[i].rotation.x = .07*sin(now*.8+i*1.3)
			weeds[i].rotation.z = .06*sin(now*.63+i*2.1)
		for i in bubbles.multimesh.instance_count:
			var w: Vector3 = wells[i/9]
			var tall := 1.0 if w.z<-5.6 else .27
			var u := fposmod(now*(.22 if tall>.5 else .5)+(i%9)/9.+(i/9)*.37,1.)
			bubbles.multimesh.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*(.7+.7*u)),w+Vector3(.014*sin(u*20.+i),u*tall,.012*cos(u*17.+i*2.))))
	for mat in moving:
		mat.set_shader_parameter("now",now)
	ray.light_energy = 8.*(1.+.05*sin(now*.5))

func settle() -> void:
	door.position.x = PORCH[0]+.96-.93*smoothstep(0.,1.,smoothstep(.05,1.,gap))
