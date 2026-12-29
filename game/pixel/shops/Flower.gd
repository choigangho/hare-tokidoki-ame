extends "res://pixel/Shop.gd"
## 꽃집 花みづき. 앞은 천막 밑에 물통을 늘어놓은 마당, 안은 흰 쇠틀에 유리를 끼운 박공 온실이다.
## 꾸밈은 꽃집의 정석 그대로다: 함석 물통, 층층이 놓은 받침, 싸 주는 탁자와 종이 두루마리, 찬 장, 물확.
## 볼거리는 얇은 것을 지나온 볕이다. 서쪽 지붕 유리로 든 낮은 볕이 꽃잎과 잎을 비쳐 물들이고(leaf.gdshader)
## 물확에 닿아 벽과 지붕에 일렁인다(ripple.gdshader). 바닥에는 쇠틀과 잎 그림자가 떨어진다.
## 이 노드의 +z 가 거리, +x 가 서쪽이다.
const LOT := [-16.6,-11.6,1]
const FLANK := -16.6      # 골목 쪽 옆벽을 스스로 세운다
const WALK := [Vector2(-14.8,2.),Vector2(-14.9,4.6),Vector2(-14.92,6.4),Vector2(-14.95,8.2),Vector2(-15.4,7.2),Vector2(-14.92,6.6),Vector2(-14.92,5.2),Vector2(-14.8,2.),Vector2(-12.,.8)]
const FILM := {"clock":7.,"take":[[0.,Vector3(-19.4,1.6,-.6),Vector3(-14.2,2.4,4.6)],[4.,Vector3(-16.6,1.6,.6),Vector3(-13.9,1.9,4.8)],[7.,Vector3(-14.7,1.6,1.9),Vector3(-13.2,1.,4.8)],[10.,Vector3(-14.7,1.55,2.7),Vector3(-13.3,.8,4.9)],[12.6,Vector3(-14.9,1.6,3.9),Vector3(-14.9,1.6,8.)],[15.6,Vector3(-14.92,1.6,6.1),Vector3(-14.3,1.5,9.)],[18.4,Vector3(-14.92,1.6,6.5),Vector3(-12.6,1.2,7.4)],[22.,Vector3(-14.95,1.6,6.9),Vector3(-12.7,1.5,8.)],[25.,Vector3(-14.92,1.6,7.6),Vector3(-13.6,1.1,9.8)],[31.,Vector3(-14.6,1.55,8.2),Vector3(-13.7,1.1,9.8)],[34.,Vector3(-14.7,1.6,8.2),Vector3(-15.5,1.4,10.2)],[37.,Vector3(-15.,1.6,8.3),Vector3(-13.2,3.4,6.8)],[40.,Vector3(-15.1,1.6,8.4),Vector3(-13.9,1.9,4.6)],[45.,Vector3(-15.15,1.6,8.45),Vector3(-13.8,1.7,4.6)]]}
const ROOM := 32768
const AMBIENT := 1.7
const HALF := 2.36
const FRONT := -1.6
const BACK := -6.4
const EAVE := 3.2
const RIDGE := 4.55
const HOLE := [.35,1.29,2.5625]
const LINTEL := 3.27          # 천막이 벽에 닿는 높이
const POOL := Vector3(-.42,.50,-3.35)
var room: Node3D
var outer: Node3D
var door: Node3D
var ray: SpotLight3D
var moving: Array[ShaderMaterial] = []
var lamps: Array[Node3D] = []
var dice := RandomNumberGenerator.new()

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "flower"
	own = true
	deep = -BACK
	position = at
	rotation.y = PI
	name = "flower"
	dice.seed = 31
	town.street.add_child(self)
	town.eye.cull_mask |= ROOM
	town.under.cull_mask |= ROOM
	var kept: Dictionary = town.bins
	town.bins = {}
	outer = Node3D.new()
	outer.transform = transform
	town.street.add_child(outer)
	town.stage = outer
	town.lamp_layers = 7
	frame()
	forecourt()
	tuck()
	town.pack()
	town.bins = {}
	room = Node3D.new()
	add_child(room)
	town.stage = room
	town.lamp_layers = ROOM
	glasshouse()
	benches()
	pool()
	worktable()
	keeper()
	tuck()
	town.pack()
	paint(room)
	entrance()
	for title: String in town.skins:
		if title.begins_with("hn_") and town.skins[title].shader.resource_path.ends_with("leaf.gdshader"):
			moving.append(town.skins[title])
	town.stage = town.street
	town.lamp_layers = 0
	town.bins = kept
	settle()

func paint(node: Node) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			child.layers = ROOM
			child.set_instance_shader_parameter("fold",Vector4(0,0,AMBIENT,-2.))
		paint(child)

func part(at: Vector3,parent: Node3D) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	town.stage = node
	return node

func slab(title: String,flank: String,at: Vector3,size_in: Vector3) -> void:
	town.crate(title,flank,at,size_in.z,0.,false,Vector2(size_in.x,size_in.y))

# 두 점을 잇는 네모난 쇠대
func bar(a: Vector3,b: Vector3,w := .045,title := "hn_iron") -> void:
	var y := (b-a).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z)<.9 else Vector3.UP).normalized()
	var z := x.cross(y)
	for k: Array in [[x,z],[z,-x],[-x,-z],[-z,x]]:
		town.face(title,b+(k[1]-k[0])*w*.5,k[0],-y,Vector2(w,a.distance_to(b)),Vector2(dice.randf(),dice.randf()))

# 물레로 돌린 물건. shape 는 아래에서 위로 [높이, 반지름]
func lathe(title: String,at: Vector3,shape: Array,turned := 0.,sides := 12,wraps := 1.) -> void:
	town.skin(title)
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = town.bins[title]
	var top: float = shape.map(func(k: Array) -> float: return k[0]).max()
	for i in shape.size()-1:
		var a: Array = shape[i]
		var b: Array = shape[i+1]
		var lift := atan2(a[1]-b[1],b[0]-a[0])
		for n in sides:
			var v := []
			for k: Array in [[0,b],[1,b],[1,a],[0,a]]:
				var u: float = float(n+k[0])/sides
				var t := turned-PI+u*TAU
				var o := Vector3(sin(t),0,cos(t))
				v.append([at+o*k[1][1]+Vector3.UP*k[1][0],(o*cos(lift)+Vector3.UP*sin(lift)).normalized(),Vector2(u*wraps,1.-k[1][0]/top),Vector3(cos(t),0,-sin(t))])
			for j: int in [0,1,2,0,2,3]:
				tool.set_normal(v[j][1])
				tool.set_tangent(Plane(v[j][3],1.))
				tool.set_uv(v[j][2])
				tool.add_vertex(v[j][0])

# 벽돌 옆벽을 뚫고 나간 잎 끝은 벽에 눌린 것처럼 안쪽에 붙인다
func tuck() -> void:
	for title: String in town.bins:
		if title in town.skins and town.skins[title].shader.resource_path.ends_with("leaf.gdshader"):
			var parts: Array = town.bins[title].commit_to_arrays()
			var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
			for i in points.size():
				points[i].x = clampf(points[i].x,-2.33,2.33)
			parts[Mesh.ARRAY_VERTEX] = points
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts)
			var tool := SurfaceTool.new()
			tool.create_from(mesh,0)
			town.bins[title] = tool

# 잎이나 꽃 한 장. n 은 보는 쪽, roll 은 제자리에서 돈 각
func blade(title: String,mid: Vector3,n: Vector3,roll := 0.,scale_in := 1.) -> void:
	town.skin(title,"leaf")
	var s: Vector2 = town.extent(title)*scale_in
	var r := (Vector3.UP.cross(n) if absf(n.y)<.98 else Vector3.RIGHT).normalized()
	var d := -n.cross(r).normalized()
	var x := r*cos(roll)+d*sin(roll)
	var y := -r*sin(roll)+d*cos(roll)
	town.face(title,mid-x*s.x*.5-y*s.y*.5,x,y,s,Vector2.ZERO,null,Vector2i.ONE,true)

# 밑동에서 way 쪽으로 자란 잎
func sprout(title: String,root: Vector3,way: Vector3,turned: float,scale_in := 1.) -> void:
	var l: float = town.skin(title,"leaf").get_meta("size").y*scale_in
	var up := way.normalized()
	var side_ := up.cross(Vector3(cos(turned),0,sin(turned))).normalized()
	var s: Vector2 = town.extent(title)*scale_in
	town.face(title,root+up*l-side_*s.x*.5,side_,-up,s,Vector2.ZERO,null,Vector2i.ONE,true)

# 물통에 꽂은 한 다발. at 은 물통 아가리의 가운데
func bunch(kind: int,at: Vector3,n: int,spread: float,high_: float,leafy := 5) -> void:
	for i in leafy:
		var a := i*2.4+dice.randf()
		sprout("hn_l%d"%(i%2),at+Vector3(cos(a),0,sin(a))*.05,Vector3(cos(a)*.7,1.,sin(a)*.7),a+1.57,dice.randf_range(.75,1.)*high_/.40)
	for i in n:
		var a := i*2.4+dice.randf()*.5
		var r := spread*sqrt((i+.4)/n)
		var o := Vector3(cos(a),0,sin(a))
		var head := at+o*r+Vector3.UP*(high_*(1.-.42*pow(r/spread,2.))+dice.randf_range(-.02,.02))
		if i%2==0:
			sprout("hn_stem",at+o*r*.25,head-at-o*r*.25,a,head.distance_to(at)*.98)
		var up := (o*r/spread*1.1+Vector3.UP*.75+Vector3(0,0,.35)).normalized()
		if kind==4:      # 튤립은 옆모습 두 장을 엇갈린다
			for k in 2:
				sprout("hn_f4",head-up*.05,up,a+k*1.57)
		elif kind==6:
			for k in 2:
				sprout("hn_f6",head-up*.20,up,a+k*1.57,.95)
		else:
			var roll := dice.randf()*TAU
			blade("hn_f%d"%kind,head-up*.018,up,roll+.5,1.06)
			blade("hn_f%d"%kind,head,(up+Vector3(dice.randf_range(-.2,.2),0,dice.randf_range(-.2,.2))).normalized(),roll,.86)

func bucket(kind: int,at: Vector3,n := 13,ware := "hn_zinc",size_in := 1.) -> void:
	lathe(ware,at,[[0.,.125*size_in],[.30*size_in,.165*size_in],[.31*size_in,.172*size_in],[.312*size_in,.155*size_in],[.24*size_in,.15*size_in]],dice.randf()*TAU,12)
	bunch(kind,at+Vector3.UP*.27*size_in,n,.20*size_in,.40*size_in)

# 화분에 심은 것
func pot(what: String,at: Vector3,s := 1.) -> void:
	lathe("hn_pot",at,[[0.,.085*s],[.17*s,.115*s],[.171*s,.13*s],[.215*s,.132*s],[.216*s,.11*s],[.19*s,0.]],dice.randf()*TAU,12)
	var root := at+Vector3.UP*.18*s
	match what:
		"fern":
			for i in 11:
				var a := i*2.4
				sprout("hn_fern",root,Vector3(cos(a),1.5-.09*i,sin(a)),a+1.57,s*(.85-.02*i))
		"broad":
			for i in 6:
				var a := i*2.4+.4
				var tip := root+Vector3(cos(a)*.20,.34+.09*i,sin(a)*.20)*s
				sprout("hn_stem",root,tip-root,a,tip.distance_to(root))
				sprout("hn_broad",tip-Vector3(cos(a),.5,sin(a))*.04,Vector3(cos(a),.25,sin(a)),a+1.57,s*.86)
		"ball":
			for i in 7:
				var a := i*2.4
				sprout("hn_l0",root,Vector3(cos(a),.7,sin(a)),a+1.57,s*1.1)
			for i in 5:
				var a := i*2.4+1.
				var o := Vector3(cos(a),0,sin(a))*(.13 if i else 0.)*s
				var head := root+o+Vector3.UP*(.34 if i else .43)*s
				var up := (o*4.+Vector3.UP*.8+Vector3(0,0,.3)).normalized()
				blade("hn_f5",head,up,a,s*.9)
				blade("hn_f5",head-up*.05,(up+Vector3(.5,0,0)).normalized(),a+1.,s)
				blade("hn_f5",head-up*.05,(up-Vector3(.5,0,0)).normalized(),a+2.,s)

func pane(at: Vector3,right: Vector3,down: Vector3,size_in: Vector2,parent: Node3D,strength := 1.) -> void:
	var mesh := QuadMesh.new()
	mesh.size = size_in
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.basis = Basis(right,-down,right.cross(-down))
	node.position = at+right*size_in.x*.5+down*size_in.y*.5
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/sheen.gdshader")
	mat.set_shader_parameter("across",town.skin("yo_across").get_shader_parameter("art"))
	mat.set_shader_parameter("out_way",node.global_basis.z.normalized()*strength)
	node.material_override = mat
	node.layers = 1

# ---- 거리에서 보이는 틀. 온실 앞벽과 천막, 양옆 벽
func roof_at(x: float) -> float: return lerpf(RIDGE,EAVE,absf(x)/HALF)

func frame() -> void:
	var z := FRONT
	for way: float in [-1.,1.]:
		var x := way*2.44
		town.crate("hn_brick","hn_brick",Vector3(x,0,BACK*.5),.12,PI*.5,true,Vector2(-BACK,EAVE+.12))
		bar(Vector3(way*HALF,EAVE,z),Vector3(0,RIDGE,z),.09)
		bar(Vector3(way*HALF,EAVE,z),Vector3(way*HALF,EAVE,BACK),.09)
	for x: float in [-2.33,-1.80,-1.26,-.72,-.18,.31,1.33,1.83,2.33]:
		bar(Vector3(x,.02,z),Vector3(x,roof_at(x),z),.07 if x in [.31,1.33,-2.33,2.33] else .04)
	for y: float in [1.75,2.60,EAVE]:
		for k: Array in ([[-2.33,.31],[1.33,2.33]] if y<2.5 else [[-2.33,2.33]]):
			bar(Vector3(k[0],y,z),Vector3(k[1],y,z),.075 if y>2.5 else .035)
	for k: Array in [[-2.36,.31],[1.33,2.36]]:
		slab("hn_brick","hn_brick",Vector3((k[0]+k[1])*.5,.0,z),Vector3(k[1]-k[0],.58,.12))
		slab("hn_iron","hn_iron",Vector3((k[0]+k[1])*.5,.58,z),Vector3(k[1]-k[0],.05,.16))
		pane(Vector3(k[0],EAVE,z-.01),Vector3.RIGHT,Vector3.DOWN,Vector2(k[1]-k[0],EAVE-.6),outer)
	pane(Vector3(.31,EAVE,z-.01),Vector3.RIGHT,Vector3.DOWN,Vector2(1.02,EAVE-2.6),outer)
	bar(Vector3(0,RIDGE,z+.05),Vector3(0,RIDGE,BACK),.10)
	bar(Vector3(0,RIDGE,z+.03),Vector3(0,RIDGE+.42,z+.03),.035)
	for a: float in [0.,TAU/3.,TAU*2./3.]:
		bar(Vector3(0,RIDGE+.42,z+.03),Vector3(sin(a)*.10,RIDGE+.42+cos(a)*.10,z+.03),.03)
	town.face("hn_floor",Vector3(-2.5,.02,z),Vector3.RIGHT,Vector3.BACK,Vector2(5.,-z+.12),Vector2(.4,1.2))
	# 천막
	var s: Vector2 = town.extent("hn_canvas")
	var fall := Vector3(0,2.70-LINTEL,.62-z-.05)
	town.face("hn_canvas",Vector3(-s.x*.5,LINTEL,z+.05),Vector3.RIGHT,fall.normalized(),Vector2(s.x,fall.length()),Vector2.ZERO,null,Vector2i.ONE,true)
	town.face("hn_valance",Vector3(-s.x*.5,2.70,.625),Vector3.RIGHT,Vector3.DOWN,town.extent("hn_valance"))
	bar(Vector3(-s.x*.5,2.69,.60),Vector3(s.x*.5,2.69,.60),.035)
	for x: float in [-2.36,2.36]:
		bar(Vector3(x,2.68,.58),Vector3(x,2.02,-.02),.03)
		bar(Vector3(x,LINTEL-.02,z+.06),Vector3(x,2.68,.60),.03)

# ---- 앞마당의 물통
func forecourt() -> void:
	const STEP := [[.02,.12],[.30,-.30],[.60,-.76],[.90,-1.24]]
	for i in range(1,4):
		var s: Array = STEP[i]
		for k: Array in [[-2.34,-.22],[1.50,2.34]]:
			slab("hn_wood","hn_wood",Vector3((k[0]+k[1])*.5,s[0]-.035,s[1]),Vector3(k[1]-k[0],.035,.40))
			for x: float in [k[0]+.05,k[1]-.05]:
				slab("hn_wood","hn_wood",Vector3(x,.02,s[1]),Vector3(.05,s[0]-.05,.34))
	const ROWS := [[[5,-2.05],[7,-1.62],[1,-1.18],[6,-.75],[3,-.38],[7,2.02]],[[3,-2.08],[0,-1.60],[6,-1.12],[4,-.62],[1,1.94]],[[2,-2.06],[1,-1.56],[7,-1.08],[0,-.60],[3,1.92]],[[0,-2.05],[6,-1.55],[2,-1.02],[5,-.55],[2,1.92]]]
	for i in 4:
		var s: Array = STEP[i]
		for k: Array in ROWS[i]:
			var at := Vector3(k[1],s[0],s[1])
			if k[0]==5:
				pot("ball",at,1.25)
			else:
				bucket(k[0],at,9 if k[0]==2 else 15,"hn_enamel" if (i+int(k[0]))%4==1 else "hn_zinc",.92)
				town.face("hn_tag",at+Vector3(-.12,.22,.165),Vector3.RIGHT,Vector3.DOWN,town.extent("hn_tag")*.85,Vector2.ZERO,null,Vector2i.ONE,true)
	town.crate("hn_slate","hn_wood",Vector3(1.72,.02,.42),.04,-.25)
	town.actor("helper_water",Vector3(-1.05,.02,.78),PI,.1)
	# 천막 밑의 등
	for x: float in [-1.3,1.55]:
		hang_lamp(Vector3(x,2.34,-.55),2.92,1.35,3.4,outer)
	town.lamp(Vector3(.2,1.9,1.5),"ffd9a8",.8,3.6)
	town.lamp(Vector3(-1.2,1.2,1.3),"ffd2a0",.5,2.4)
	for x: float in [-2.05,-.45,1.55,2.15]:
		blade("hn_ivy",Vector3(x,2.92-.40,-1.47),Vector3(0,0,1),0.,.9+.12*sin(x*7.))

func hang_lamp(at: Vector3,from: float,energy: float,reach: float,parent: Node3D) -> void:
	var pivot := part(Vector3(at.x,from,at.z),parent)
	var kept: Dictionary = town.bins
	town.bins = {}
	town.crate("ut_black","ut_black",Vector3(0,at.y+.26-from,0),.012,0.,false,Vector2(.012,from-at.y-.26))
	tuck()
	town.pack()
	town.bins = kept
	town.loose("hn_lamp",Vector3(0,at.y-from,0))
	town.lamp(Vector3(0,at.y-from-.03,0),"ffd9a0",energy,reach)
	for node in pivot.get_children():
		if node is GeometryInstance3D:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamps.append(pivot)
	town.stage = parent

# ---- 온실 속
func glasshouse() -> void:
	town.face("hn_floor",Vector3(-HALF,.02,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(HALF*2.,FRONT-BACK))
	town.face("hn_brick",Vector3(-HALF-.01,EAVE,FRONT),Vector3.FORWARD,Vector3.DOWN,Vector2(FRONT-BACK,EAVE))
	town.face("hn_brick",Vector3(HALF+.01,EAVE,BACK),Vector3.BACK,Vector3.DOWN,Vector2(FRONT-BACK,EAVE))
	town.face("hn_brick",Vector3(-2.5,RIDGE+.1,BACK),Vector3.RIGHT,Vector3.DOWN,Vector2(5.,RIDGE+.1))
	# 지붕 쇠틀
	for i in 7:
		var z := lerpf(FRONT,BACK,i/6.)
		for way: float in [-1.,1.]:
			if i>0:
				bar(Vector3(way*HALF,EAVE,z),Vector3(0,RIDGE,z),.05)
		if i in [2,4]:
			bar(Vector3(-HALF,EAVE,z),Vector3(HALF,EAVE,z),.045)
			bar(Vector3(0,EAVE,z),Vector3(0,RIDGE,z),.03)
	for way: float in [-1.,1.]:
		for t: float in [.34,.67]:
			bar(Vector3(way*HALF*t,roof_at(HALF*t),FRONT),Vector3(way*HALF*t,roof_at(HALF*t),BACK),.03)
		var down := Vector3(way*HALF,EAVE-RIDGE,0)
		pane(Vector3(0,RIDGE+.03,BACK if way>0. else FRONT),Vector3.BACK if way>0. else Vector3.FORWARD,down.normalized(),Vector2(FRONT-BACK,down.length()),room)
	# 가로대에 늘어뜨린 덩굴과 바구니
	for k: Array in [[-1.9,-3.2],[-1.1,-3.2],[.1,-3.2],[1.5,-3.2],[2.1,-3.2],[-2.1,-4.8],[-.6,-4.8],[.7,-4.8],[1.9,-4.8]]:
		var l := dice.randf_range(.75,1.15)
		for j in 2:
			blade("hn_ivy",Vector3(k[0]+j*.05,EAVE-.46*l,k[1]+.02-j*.04),Vector3(sin(k[0]*5.)*.6+j*1.2,0,1).normalized(),0.,l)
	for k: Array in [[-1.45,2.50,-4.8],[1.15,2.62,-3.2]]:
		var at := Vector3(k[0],k[1],k[2])
		bar(at+Vector3.UP*.2,Vector3(at.x,EAVE,at.z),.012,"ut_black")
		pot("fern",at,1.15)
	# 서쪽 지붕으로 드는 볕
	ray = SpotLight3D.new()
	ray.transform = Transform3D(Basis.IDENTITY,Vector3(6.6,8.6,-1.2)).looking_at(Vector3(-1.15,.9,-3.9),Vector3.UP)
	ray.light_color = Color("ffcb8c")
	ray.light_energy = 6.5
	ray.spot_range = 16.
	ray.spot_angle = 21.
	ray.spot_attenuation = .1
	ray.spot_angle_attenuation = .3
	ray.light_cull_mask = ROOM
	ray.shadow_enabled = true
	ray.shadow_bias = .03
	ray.shadow_caster_mask = ROOM      # 옆 건물은 이 볕을 막지 않는다
	ray.light_volumetric_fog_energy = 1.4
	room.add_child(ray)
	town.lamp(Vector3(.4,3.1,-2.6),"d8dcc8",.55,3.6).light_volumetric_fog_energy = .5
	town.lamp(Vector3(-.6,3.1,-5.),"d8dcc8",.50,3.6).light_volumetric_fog_energy = .5

# 동쪽 벽의 층 받침과 서쪽 벽의 화분 선반
func benches() -> void:
	const TIER := [[.34,-1.62],[.72,-1.90],[1.10,-2.16]]
	for s: Array in TIER:
		town.crate("hn_wood","hn_wood",Vector3(s[1],s[0]-.04,-3.35),.30,PI*.5,false,Vector2(2.9,.04))
		for z: float in [-1.98,-3.35,-4.72]:
			slab("hn_wood","hn_wood",Vector3(s[1],.02,z),Vector3(.26,s[0]-.05,.05))
	for k: Array in [["ball",0,-2.15,1.1],["fern",0,-2.72,.8],["ball",0,-3.95,1.],["fern",0,-4.5,.9],["fern",1,-2.05,1.],["ball",1,-2.60,1.15],["broad",1,-3.15,.9],["fern",1,-3.75,.9],["ball",1,-4.35,1.1],["broad",2,-2.2,1.15],["fern",2,-2.9,1.1],["broad",2,-3.7,1.2],["fern",2,-4.4,1.1]]:
		pot(k[0],Vector3(TIER[k[1]][1],TIER[k[1]][0],k[2]),k[3])
	bucket(2,Vector3(-1.66,.34,-3.32),10,"hn_zinc",.85)
	for y: float in [.55,1.15,1.75]:
		town.crate("hn_wood","hn_wood",Vector3(HALF-.15,y-.035,-3.0),.26,-PI*.5,false,Vector2(2.4,.035))
		for z: float in [-1.95,-4.05]:
			bar(Vector3(HALF-.02,y-.22,z),Vector3(HALF-.24,y-.04,z),.025)
		for i in 5:
			var z := -2.02-i*.48
			var what: String = ["fern","ball","fern","broad","ball"][(i+int(y*2.))%5]
			pot(what,Vector3(HALF-.16,y,z),dice.randf_range(.62,.78))
	for k: Array in [[-1.95,.95],[-2.45,.75],[2.0,.8]]:
		pot("broad" if k[0]<0. else "fern",Vector3(k[0],.02,-5.55 if k[0]<0. else -4.62),k[1]*1.7)
	town.actor("strayer_savour",Vector3(-.98,.02,-2.42),-PI*.5+.2,.25)

# ---- 돌 물확. 물낯이 볕을 받아 둘레에 일렁임을 던진다
func pool() -> void:
	var c := Vector3(POOL.x,.02,POOL.z)
	lathe("hn_stone",c,[[0.,.30],[.10,.34],[.36,.50],[.50,.53],[.52,.50],[.50,.45],[.40,.42]],0.,20,1.6)
	var dark := CylinderMesh.new()
	dark.top_radius = .45
	dark.bottom_radius = .40
	dark.height = .06
	dark.radial_segments = 20
	var body := MeshInstance3D.new()
	body.mesh = dark
	body.position = c+Vector3.UP*.42
	var deep_ := StandardMaterial3D.new()
	deep_.albedo_color = Color("16302e")
	deep_.roughness = .12
	deep_.metallic_specular = .6
	body.material_override = deep_
	room.add_child(body)
	glint(0,c+Vector3.UP*.455,Vector3.RIGHT,Vector3.BACK,Vector2(.88,.88),.55)
	for k: Array in [[.12,.10,0],[-.18,.05,7],[.02,-.20,2],[-.08,.24,3],[.26,-.10,0],[-.28,-.14,7]]:
		blade("hn_f%d"%k[2],c+Vector3(k[0],.475,k[1]),Vector3(.05,1,.12).normalized(),k[0]*20.,.85)
	for a: float in [.4,2.2,4.4]:
		blade("hn_l0",c+Vector3(cos(a)*.2,.466,sin(a)*.2),Vector3.UP,a,.8)
	glint(1,Vector3(-HALF+.02,3.15,-1.9),Vector3.FORWARD,Vector3.DOWN,Vector2(3.4,2.3),.30)
	glint(1,Vector3(-2.2,3.6,BACK+.03),Vector3.RIGHT,Vector3.DOWN,Vector2(3.2,2.6),.26)
	town.lamp(c+Vector3(0,.75,0),"ffd9a0",.45,1.9)

func glint(kind: int,at: Vector3,right: Vector3,down: Vector3,size_in: Vector2,power: float) -> void:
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
	node.material_override = mat
	room.add_child(node)
	moving.append(mat)

# ---- 싸 주는 탁자
func worktable() -> void:
	const Z := -5.12
	const X := -.55
	slab("hn_wood","hn_wood",Vector3(X,.90,Z),Vector3(1.9,.05,.66))
	slab("hn_wood","hn_wood",Vector3(X,.35,Z),Vector3(1.75,.035,.54))
	for x: float in [-.88,.88]:
		for z: float in [-.27,.27]:
			slab("hn_wood","hn_wood",Vector3(X+x,.02,Z+z),Vector3(.07,.88,.07))
	town.face("hn_cuttings",Vector3(X-.42,.957,Z-.22),Vector3.RIGHT,Vector3.BACK,town.extent("hn_cuttings"))
	town.actor("florist_arrange",Vector3(X,.02,Z-.56),0.,.0)
	bucket(0,Vector3(X+.74,.95,Z-.12),12,"hn_enamel",.62)
	bucket(6,Vector3(X-.76,.95,Z-.14),9,"hn_zinc",.62)
	for k: Array in [[-.45,0],[-.05,2],[.40,1]]:      # 탁자 밑 종이 두루마리
		roll(k[1],Vector3(X+k[0]-.25,.43,Z+.05),.5,.055)
	# 뒷벽: 종이걸이, 끈, 칠판
	for i in 3:
		roll(i,Vector3(-1.45,1.46+i*.24,BACK+.16),.86,.065)
		for x: float in [-1.50,-.55]:
			bar(Vector3(x,1.46+i*.24,BACK),Vector3(x,1.46+i*.24,BACK+.18),.025,"ut_black")
	bar(Vector3(-.40,1.80,BACK+.09),Vector3(.32,1.80,BACK+.09),.02,"ut_black")
	for i in 5:
		roll(i,Vector3(-.36+i*.13,1.80,BACK+.09),.09,.062,"hn_reel")
	hang_lamp(Vector3(X,2.16,Z+.02),EAVE,.6,2.9,room)
	town.crate("hn_slate","hn_wood",Vector3(-.02,2.1,BACK+.03),.04)

# 옆으로 누운 두루마리
func roll(n: int,at: Vector3,long: float,r: float,title := "hn_roll") -> void:
	var name_ := "%s%d"%[title,n]
	for i in 10:
		var a := i*TAU/10.
		var b := (i+1)*TAU/10.
		var p := at+Vector3(0,cos(a),sin(a))*r
		var q := at+Vector3(0,cos(b),sin(b))*r
		town.face(name_,p,Vector3.RIGHT,(q-p).normalized(),Vector2(long,p.distance_to(q)),Vector2(0,i*.02))
	for x: float in [0.,long]:
		town.face(name_,at+Vector3(x,r*.8,r*.8 if x==0. else -r*.8),Vector3.FORWARD if x==0. else Vector3.BACK,Vector3.DOWN,Vector2(r*1.6,r*1.6))

# ---- 꽃을 넣어 두는 찬 장
func keeper() -> void:
	var s: Vector2 = town.extent("hn_keeper")*1.12
	var c := Vector3(1.38,.02,BACK+.72)
	town.face("hn_keeper",c+Vector3(-s.x*.5,s.y,0),Vector3.RIGHT,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
	for x: float in [-s.x*.5,s.x*.5]:
		town.face("hn_iron",c+Vector3(x,s.y,0 if x<0. else -.70),Vector3.FORWARD if x<0. else Vector3.BACK,Vector3.DOWN,Vector2(.70,s.y))
	town.face("hn_iron",c+Vector3(-s.x*.5,s.y,-.70),Vector3.RIGHT,Vector3.BACK,Vector2(s.x,.70))
	town.face("hn_cold",c+Vector3(-s.x*.5,s.y,-.66),Vector3.RIGHT,Vector3.DOWN,s)
	for y: float in [.22,1.05]:
		slab("hn_iron","hn_iron",c+Vector3(0,y,-.36),Vector3(s.x-.06,.03,.56))
		for i in 3:
			bucket([[0,4,2],[7,6,0]][0 if y<1. else 1][i],c+Vector3(-.32+i*.32,y+.03,-.34),11,"hn_zinc",.72)
	for y: float in [1.98,1.02]:
		town.lamp(c+Vector3(0,y,-.16),"cfe4e0",.75,1.3)
	pane(c+Vector3(-s.x*.5+.08,s.y-.26,.012),Vector3.RIGHT,Vector3.DOWN,Vector2(s.x-.16,s.y-.45),room)
	pot("fern",c+Vector3(-.2,s.y,-.3),1.)

# ---- 유리문
func entrance() -> void:
	door = part(Vector3(HOLE[1]-.01,.02,FRONT),self)
	town.bins = {}
	var s := Vector2(HOLE[1]-HOLE[0]-.02,HOLE[2]-.03)
	for z: float in [-.018,.018]:
		town.face("hn_door",Vector3(-s.x,s.y,z),Vector3.RIGHT,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
	for x: float in [-s.x,0.]:
		town.face("hn_iron",Vector3(x,s.y,-.018),Vector3.BACK,Vector3.DOWN,Vector2(.036,s.y))
	tuck()
	town.pack()
	for node in door.get_children():
		node.layers = 4
		node.set_instance_shader_parameter("fold",Vector4(0,0,1.2,-2.))
	pane(Vector3(-s.x+.07,s.y-.08,0),Vector3.RIGHT,Vector3.DOWN,Vector2(s.x-.14,1.6),door)

# ---- 걷는 자리
func covers(p: Vector3) -> bool:
	return near and p.z<1.2 and p.z>BACK and absf(p.x)<2.5 and p.y<4.

func allows(p: Vector3) -> bool:
	if p.z>1.25:
		return true
	if Vector2(p.x+1.05,p.z-.78).length()<.52:
		return false
	if p.z>.62:
		return absf(p.x)<2.5 or p.z>.55
	if p.z>-1.10:
		return absf(p.x)>2.5 and p.z>.5 or p.x>.05 and p.x<1.28
	if p.z>-2.02:
		return p.x>HOLE[0]+.24 and p.x<HOLE[1]-.24 and (p.z>-1.2 or gap>.8)
	if p.x>1.80 or p.x<-1.15 or p.z<-4.48:
		return false
	return Vector2(p.x-POOL.x,p.z-POOL.z).length()>.82 and Vector2(p.x+.98,p.z+2.42).length()>.5

# ---- 움직임
func tick(delta: float,at: Vector3) -> void:
	var p := to_local(at)
	near = absf(p.x)<24. and p.z<14.
	visible = near
	if absf(p.x)>30.:
		return
	for mat in moving:
		mat.set_shader_parameter("now",town.clock)
	if hold>=0.:
		wanted = hold>.5
	else:
		wanted = p.z>BACK and p.z<(.3 if not wanted else .6) and (p.z<FRONT-.1 or absf(p.x-.82)<.8)
	gap = move_toward(gap,1. if wanted else 0.,delta/1.1)
	settle()
	var now: float = floorf(town.clock*15.)/15.
	for i in lamps.size():
		lamps[i].rotation.z = .010*sin(now*.9+i*2.)+.012*sin(gap*PI)*sin(now*2.4+i)
	ray.light_energy = 6.5*(1.+.04*sin(now*.5)+.03*sin(now*1.3))

func settle() -> void:
	door.rotation.y = -1.5*smoothstep(0.,1.,gap)
