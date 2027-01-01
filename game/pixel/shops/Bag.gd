extends "res://pixel/Shop.gd"
## 가방 가게 帆影鞄店. 푸른 녹이 든 구리판을 두른 옛 간판집이고, 양옆 진열창 사이로 물러난 문을 밀고 들어간다.
## 꾸밈은 정석 그대로다: 벽을 채운 선반과 서랍, 가운데 진열 탁자, 놋쇠 갓등, 안쪽의 계산대와 가죽 꿰매는 자리.
## 이 가게에서는 가죽의 윤기가 볼거리다. 부풀린 가방마다 등불이 맺혀 걸음을 따라 미끄러진다(hide.gdshader).
## 이 노드의 +z 가 거리, +x 가 서쪽이다.
const LOT := [-11.6,-4.6,1]
const WALK := [Vector2(-8.1,2.),Vector2(-8.1,4.4),Vector2(-8.1,6.6),Vector2(-10.1,6.7),Vector2(-10.1,9.2),Vector2(-8.1,9.3),Vector2(-8.1,11.2),Vector2(-8.1,9.3),Vector2(-10.1,9.2),Vector2(-10.1,6.6),Vector2(-8.1,6.5),Vector2(-8.1,3.),Vector2(-12.,.6)]
const FILM := {"clock":12.,"take":[[0.,Vector3(-13.4,1.6,-.6),Vector3(-8.4,2.7,4.2)],[4.,Vector3(-10.2,1.6,.6),Vector3(-8.2,2.,4.6)],[7.,Vector3(-8.3,1.6,2.6),Vector3(-8.2,1.5,7.)],[9.,Vector3(-8.1,1.6,4.1),Vector3(-9.6,1.05,5.)],[12.,Vector3(-8.1,1.6,4.7),Vector3(-8.1,1.4,9.)],[14.6,Vector3(-8.1,1.6,6.5),Vector3(-8.6,1.3,10.)],[17.,Vector3(-9.9,1.6,6.9),Vector3(-11.3,1.35,8.)],[21.,Vector3(-10.1,1.6,8.2),Vector3(-11.3,1.3,8.9)],[24.,Vector3(-10.,1.6,9.),Vector3(-10.,1.,11.)],[29.5,Vector3(-9.6,1.55,9.15),Vector3(-10.,1.,11.)],[32.4,Vector3(-8.2,1.55,9.8),Vector3(-9.9,.95,10.9)],[37.,Vector3(-8.,1.5,10.7),Vector3(-9.9,.95,10.9)],[40.,Vector3(-8.1,1.55,11.1),Vector3(-7.2,1.3,8.2)],[45.,Vector3(-8.1,1.55,11.2),Vector3(-7.6,1.35,8.)]]}
const ROOM := 4096
const AMBIENT := 1.5
const HALF := 3.3
const PORCH := -1.5
const BACK := -8.
const CEIL := 3.3
const HEAD := 2.5          # 진열창과 문 위 인방
const SILL := .5
const MOUTH := .95         # 문간의 바깥 너비 절반
const THROAT := .62        # 문 쪽 너비 절반
const TABLE := Rect2(-.72,-4.35,1.44,1.3)
const BENCH := .68
# 가방의 옆모습: [높이 비율, 두께 비율]. 아래에서 위로.
const SHAPES := {
	"box":[[0.,.90],[.03,.98],[.08,1.],[.92,1.],[.97,.98],[1.,.90]],
	"soft":[[0.,.84],[.05,.97],[.22,1.],[.5,.95],[.72,.76],[.88,.48],[.97,.24],[1.,.10]],
	"flat":[[0.,.80],[.06,1.],[.5,.98],[.85,.74],[.96,.50],[1.,.20]],
	"open":[[0.,.86],[.05,1.],[.5,.92],[1.,.66]]}
# 이름: 옆모습, 너비, 두께, 높이(그림의 32분의 1 m), 손잡이 [반너비, 솟은 높이, 앞뒤로 벌어진 정도]
const GOODS := {
	"trunk":["box",26.,8.,17.,[.08,.045,0.]],"case":["box",20.,6.,13.6,[.07,.045,0.]],"case2":["box",19.,6.,13.,[.07,.045,0.]],
	"boston":["soft",16.,8.,10.,[.09,.13,.045]],"boston2":["soft",15.,7.6,9.4,[.085,.13,.045]],"boston3":["soft",15.,7.6,9.4,[.085,.12,.045]],
	"dulles":["soft",14.,6.4,10.4,[.07,.065,0.]],"dulles2":["soft",14.,6.4,10.4,[.07,.065,0.]],
	"brief":["flat",13.6,3.2,9.6,[.06,.055,0.]],"brief2":["flat",13.6,3.2,9.6,[.06,.055,0.]],
	"satchel":["flat",9.,3.2,7.4,[.125,.22,0.]],"satchel2":["flat",9.,3.2,7.4,[.125,.20,0.]],
	"clasp":["soft",9.,3.6,6.4,[.09,.11,0.]],"clasp2":["soft",9.,3.6,6.4,[.09,.11,0.]],
	"tote":["open",12.,4.,11.,[.08,.19,.04]],"randoseru":["box",7.6,5.4,10.,[.03,.03,0.]],"randoseru2":["box",7.6,5.4,10.,[.03,.03,0.]]}
const COLOR := {"trunk":0,"case":1,"case2":4,"boston":2,"boston2":1,"boston3":0,"dulles":3,"dulles2":0,"brief":1,"brief2":2,"satchel":3,"satchel2":0,"clasp":2,"clasp2":4,"tote":0,"randoseru":2,"randoseru2":3}
var room: Node3D
var outer: Node3D
var doors: Array[Node3D] = []
var tags: Array[Node3D] = []
var bench_lamp: Node3D
var ray: SpotLight3D

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "bag"
	own = true
	deep = -BACK
	position = at
	rotation.y = PI
	name = "bag"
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
	building()
	town.pack()
	town.bins = {}
	room = Node3D.new()
	add_child(room)
	town.stage = room
	town.lamp_layers = ROOM
	walls()
	windows()
	shelves()
	table_()
	counter()
	workshop()
	town.pack()
	swinging()
	paint(room)
	entrance()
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

# ---- 부풀린 가죽
func hide_bin(title: String) -> SurfaceTool:
	town.skin(title,"hide")
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	return town.bins[title]

# 네 귀 [자리, 방향, 그림 자리]를 네모로. way 는 그림의 가로 방향
func quad(tool: SurfaceTool,v: Array,way: Vector3) -> void:
	# 뒤집힌 면은 엔진이 빛 받는 쪽을 거꾸로 셈하므로 도는 차례를 바깥쪽에 맞춘다.
	var flip: bool = (v[1][0]-v[0][0]).cross(v[2][0]-v[0][0]).dot(v[0][1]+v[2][1])>0.
	for i: int in ([0,2,1,0,3,2] if flip else [0,1,2,0,2,3]):
		tool.set_normal(v[i][1])
		tool.set_tangent(Plane(way,1.))
		tool.set_uv(v[i][2])
		tool.add_vertex(v[i][0])

func tube(title: String,line: Array,r: float,size_in := Vector2(.6,.12)) -> void:
	var tool := hide_bin(title)
	const N := 7
	var far := 0.
	for i in line.size()-1:
		var a: Vector3 = line[i]
		var b: Vector3 = line[i+1]
		var rings := []
		for k in 2:
			var j: int = i+k
			var d: Vector3 = (line[mini(j+1,line.size()-1)]-line[maxi(j-1,0)]).normalized()
			var u := d.cross(Vector3(.31,.23,.92)).normalized()
			rings.append([u,d.cross(u)])
		var l := (b-a).length()
		for n in N:
			var v := []
			for c: Array in [[0,n],[1,n],[1,n+1],[0,n+1]]:
				var t: float = TAU*c[1]/N
				var o: Vector3 = rings[c[0]][0]*cos(t)+rings[c[0]][1]*sin(t)
				v.append([(a if c[0]==0 else b)+o*r,o,Vector2((far+l*c[0])/size_in.x,TAU*r*c[1]/N/size_in.y)])
			quad(tool,v,(b-a).normalized())
		far += l

func bag(title: String,at: Vector3,turned := 0.,tip := 0.) -> Vector3:
	var g: Array = GOODS[title]
	var w: float = g[1]/32.
	var d: float = g[2]/32.
	var h: float = g[3]/32.
	var b := Basis(Vector3.UP,turned)*Basis(Vector3.RIGHT,tip)
	var shape: Array = SHAPES[g[0]]
	var n := shape.size()
	var norms: Array[Vector3] = []
	for i in n:
		var p: Array = shape[maxi(i-1,0)]
		var q: Array = shape[mini(i+1,n-1)]
		norms.append(Vector3(0,(p[1]-q[1])*d*.5,(q[0]-p[0])*h).normalized())
	norms[0] = (norms[0]+Vector3.DOWN*.6).normalized()
	norms[n-1] = (norms[n-1]+Vector3.UP*.8).normalized()
	var tool := hide_bin("kb_"+title)
	var cols := [[-.5,-.75],[-.44,-.12],[.44,.12],[.5,.75]]
	for way: float in [1.,-1.]:
		for i in n-1:
			for c in 3:
				var v := []
				for k: Array in [[c,i],[c+1,i],[c+1,i+1],[c,i+1]]:
					var x: Array = cols[k[0]]
					var s: Array = shape[k[1]]
					var o: Vector3 = norms[k[1]]
					v.append([at+b*Vector3(x[0]*w*way,s[0]*h,s[1]*d*.5*way),b*Vector3(x[1]*way,o.y,o.z*way).normalized(),Vector2(x[0]+.5,1.-s[0])])
				quad(tool,v,b*Vector3(way,0,0))
	var top: float = shape[n-1][1]*d*.5
	var lid := []
	for k: Array in [[-.5,1.],[.5,1.],[.5,-1.],[-.5,-1.]]:
		lid.append([at+b*Vector3(k[0]*w,h,k[1]*top),b*Vector3(k[0]*.8,1.,k[1]*.5).normalized(),Vector2(k[0]+.5,.5+k[1]*.04)])
	quad(tool,lid,b.x)
	tool = hide_bin("kb_"+title+"_side")
	for way: float in [1.,-1.]:
		for i in n-1:
			var v := []
			for k: Array in [[-1.,i],[1.,i],[1.,i+1],[-1.,i+1]]:
				var s: Array = shape[k[1]]
				v.append([at+b*Vector3(way*w*.5,s[0]*h,-way*k[0]*s[1]*d*.5),b*Vector3(way,.12,-way*k[0]*.45).normalized(),Vector2(.5+.5*k[0]*s[1],1.-s[0])])
			quad(tool,v,b*Vector3(0,0,-way))
	var grip: Array = g[4]
	for z: float in ([0.] if grip[2]==0. else [-1.,1.]):
		var line := []
		for i in 11:
			var t := PI*i/10.
			line.append(at+b*Vector3(-cos(t)*grip[0],h-.012+pow(sin(t),.7)*grip[1],z*grip[2]*(1.+.5*sin(t))))
		tube("kb_hide%d"%COLOR[title],line,.0085)
	return at+b*Vector3(grip[0]*.8,h+grip[1]*.3,d*.30)

# ---- 거리에서 보이는 건물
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

func building() -> void:
	var s: Vector2 = town.extent("kb_front")
	town.face("kb_front",Vector3(-3.5,s.y,0),Vector3.RIGHT,Vector3.DOWN,s)
	slab("kb_copper","kb_copper",Vector3(0,6.70,.09),Vector3(7.,.16,.20))
	slab("kb_copper","kb_copper",Vector3(0,3.44,.07),Vector3(7.,.07,.16))
	town.crate("kb_name","kb_walnut",Vector3(0,2.77,.06),.07)
	var slant := Vector3(MOUTH-THROAT,0,PORCH)
	for way: float in [1.,-1.]:
		# 진열창 밑의 돌, 놋쇠 띠, 모서리 기둥
		var a := Vector3(way*MOUTH,0,0)
		var b := Vector3(way*THROAT,0,PORCH)
		town.face("kb_stone",Vector3(MOUTH if way>0. else -3.22,SILL,0),Vector3.RIGHT,Vector3.DOWN,Vector2(3.22-MOUTH,SILL))
		var from := (b if way>0. else a)+Vector3.UP*SILL
		var to := (a if way>0. else b)+Vector3.UP*SILL
		var along := (to-from).normalized()
		town.face("kb_stone",from,along,Vector3.DOWN,Vector2((to-from).length(),SILL))
		slab("kb_oak","kb_oak",Vector3(way*(MOUTH+3.22)*.5,SILL-.03,-.01),Vector3(3.22-MOUTH,.07,.09))
		slab("kb_oak","kb_oak",Vector3(way*(MOUTH+3.22)*.5,HEAD-.05,-.01),Vector3(3.22-MOUTH,.12,.09))
		for y: float in [SILL-.03,HEAD-.05]:
			town.crate("kb_oak","kb_oak",(from+to)*.5*Vector3(1,0,1)+Vector3.UP*y,.07,atan2(-along.z,along.x),false,Vector2((to-from).length(),.07 if y<1. else .12))
		for p: Vector3 in [a+Vector3(0,0,-.02),b,Vector3(way*3.19,0,-.02)]:
			slab("kb_oak","kb_oak",p,Vector3(.065,HEAD+.1,.065))
		pane(Vector3(MOUTH if way>0. else -3.19,HEAD-.05,-.02),Vector3.RIGHT,Vector2(3.19-MOUTH,HEAD-SILL-.09),outer)
		pane(from*Vector3(1,0,1)+Vector3.UP*(HEAD-.05),along,Vector2((to-from).length(),HEAD-SILL-.09),outer)
	town.face("kb_gilt",Vector3(1.55,2.36,.0),Vector3.RIGHT,Vector3.DOWN,town.extent("kb_gilt"))
	# 문간의 바닥과 천장
	town.face("kb_tile",Vector3(-MOUTH,.015,PORCH),Vector3.RIGHT,Vector3.BACK,Vector2(MOUTH*2.,-PORCH+.02))
	town.face("kb_ceil",Vector3(-MOUTH,HEAD+.06,PORCH),Vector3.RIGHT,Vector3.BACK,Vector2(MOUTH*2.,-PORCH))
	slab("kb_oak","kb_oak",Vector3(0,2.10,PORCH),Vector3(THROAT*2.,.07,.09))
	pane(Vector3(-THROAT,HEAD,PORCH),Vector3.RIGHT,Vector2(THROAT*2.,.33),outer)
	town.loose("kb_bulb",Vector3(0,HEAD-.09,-.75))
	town.lamp(Vector3(0,2.2,-.6),"ffdca4",.85,2.8)
	for x: float in [-2.1,2.1]:
		town.lamp(Vector3(x,3.75,1.1),"ffd6a0",.55,3.6)

# ---- 방
func walls() -> void:
	var long := PORCH-BACK
	town.face("kb_parquet",Vector3(-HALF,.02,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(HALF*2.,long))
	town.face("kb_ceil",Vector3(-HALF,CEIL,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(HALF*2.,long))
	town.face("kb_plaster",Vector3(-HALF,CEIL,PORCH),Vector3.FORWARD,Vector3.DOWN,Vector2(long,CEIL))
	town.face("kb_plaster",Vector3(HALF,CEIL,BACK),Vector3.BACK,Vector3.DOWN,Vector2(long,CEIL))
	town.face("kb_plaster",Vector3(-HALF,CEIL,BACK),Vector3.RIGHT,Vector3.DOWN,Vector2(HALF*2.,CEIL))
	town.face("kb_plaster",Vector3(HALF,CEIL,PORCH-.05),Vector3.LEFT,Vector3.DOWN,Vector2(HALF*2.,CEIL-HEAD-.06))
	slab("kb_walnut","kb_walnut",Vector3(0,HEAD-.03,PORCH-.07),Vector3(HALF*2.,.14,.08))
	for z: float in [-2.7,-4.75,-6.8]:
		slab("kb_walnut","kb_walnut",Vector3(0,CEIL-.2,z),Vector3(HALF*2.,.2,.16))
	# 허리 높이의 호두나무 널
	town.face("kb_walnut",Vector3(-HALF,1.,BACK+.02),Vector3.RIGHT,Vector3.DOWN,Vector2(HALF*2.,1.))
	slab("kb_oak","kb_oak",Vector3(0,1.,BACK+.03),Vector3(HALF*2.,.05,.07))
	for way: float in [1.,-1.]:
		town.face("kb_walnut",Vector3(way*(HALF-.02),1.,-5.5 if way<0. else BACK),Vector3.BACK if way>0. else Vector3.FORWARD,Vector3.DOWN,Vector2(2.5,1.))
	town.lamp(Vector3(0,2.6,-3.),"ffd9a0",.8,5.5)
	town.lamp(Vector3(0,2.7,-6.9),"ffcf92",.35,4.)
	# 서쪽 진열창을 지나 탁자까지 뻗는 낮은 볕
	var way_ := Vector3(-.55,-.36,-1.).normalized()
	var aim := Vector3(2.,1.55,0)
	ray = SpotLight3D.new()
	ray.light_color = Color("ffc284")
	ray.light_energy = 4.2
	ray.spot_range = 13.
	ray.spot_angle = 17.
	ray.spot_attenuation = .15
	ray.light_volumetric_fog_energy = 0.
	ray.shadow_enabled = true
	ray.shadow_bias = .04
	ray.light_cull_mask = ROOM
	ray.transform = Transform3D(Basis.IDENTITY,aim-way_*4.4).looking_at(aim,Vector3.UP)
	room.add_child(ray)
	for k in 3:
		var from := Vector3(1.4+k*.6,1.95,-.1)
		var mesh := QuadMesh.new()
		mesh.size = Vector2(3.8,.9)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		var mat := ShaderMaterial.new()
		mat.shader = load("res://pixel/mote.gdshader")
		mat.set_shader_parameter("size",mesh.size)
		mat.set_shader_parameter("seed",k*11.+3.)
		mat.set_shader_parameter("beam",.03)
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.basis = Basis(way_,Vector3.UP.slide(way_).normalized(),way_.cross(Vector3.UP.slide(way_).normalized()))
		node.position = from+way_*1.9
		room.add_child(node)

# ---- 진열창 안
func windows() -> void:
	for way: float in [1.,-1.]:
		var lo := MOUTH if way>0. else -HALF
		town.face("kb_oak",Vector3(lo,SILL+.01,PORCH),Vector3.RIGHT,Vector3.BACK,Vector2(HALF-MOUTH,-PORCH-.03))
		for i in 6:      # 비스듬한 모서리 쪽 바닥은 좁은 널로 채운다
			var z := PORCH+i*.25
			var x := lerpf(THROAT,MOUTH,(i+1)/6.)
			town.face("kb_oak",Vector3(x if way>0. else -MOUTH,SILL+.01,z),Vector3.RIGHT,Vector3.BACK,Vector2(MOUTH-x,.25))
		town.face("kb_ceil",Vector3(THROAT if way>0. else -HALF,HEAD,PORCH),Vector3.RIGHT,Vector3.BACK,Vector2(HALF-THROAT,-PORCH-.03))
		town.face("kb_plaster",Vector3(way*(HALF-.03),HEAD,PORCH if way>0. else 0.),Vector3.BACK if way>0. else Vector3.FORWARD,Vector3.DOWN,Vector2(-PORCH,HEAD-SILL))
		slab("kb_walnut","kb_walnut",Vector3(way*(THROAT+HALF)*.5,0,PORCH-.02),Vector3(HALF-THROAT,.96,.05))
		slab("kb_oak","kb_oak",Vector3(way*(THROAT+HALF)*.5,.95,PORCH-.02),Vector3(HALF-THROAT,.04,.09))
		town.lamp(Vector3(way*2.,2.2,-.55),"ffdfac",.95,2.5)
		town.loose("kb_bulb",Vector3(way*2.,HEAD-.15,-.55))
	# 서쪽 창: 여행 가방을 쌓고 그 위에 보스턴백. 동쪽 창: 손가방과 책가방
	for k: Array in [[2.35,-.82,1.05,.30,.62],[1.42,-.60,.52,.46,.46],[2.95,-.36,.40,.20,.36],[-1.45,-.52,.48,.34,.42],[-2.15,-.86,.62,.58,.42],[-2.75,-.44,.50,.22,.42]]:
		slab("kb_velvet","kb_velvet",Vector3(k[0],SILL+.01,k[1]),Vector3(k[2],k[3],k[4]))
	for k: Array in [["trunk",2.35,.81,-.86,-.10],["case2",2.38,1.345,-.86,.06],["boston",1.42,.97,-.60,-.32],["clasp",2.95,.71,-.36,-.2],["satchel2",1.85,.51,-.24,-.25],["clasp2",-1.45,.85,-.52,.35],["dulles",-2.15,1.09,-.86,.12],["randoseru",-2.75,.73,-.44,.30],["brief",-1.95,.51,-.32,.18],["tote",-2.95,.51,-1.05,.3]]:
		var tip: Vector3 = bag(k[0],Vector3(k[1],k[2],k[3]),k[4])
		if k[0] in ["boston","case2","clasp2","dulles","randoseru"]:
			tags.append(part(tip,room))
			town.stage = room

# ---- 양 벽의 선반
func shelves() -> void:
	const NEAR := -1.75
	const LONG := 3.625
	var rows := [
		[1.,.60,["case","dulles2","boston2","trunk"]],[1.,1.17,["boston","brief2","dulles","boston3","clasp"]],[1.,1.66,["satchel2","clasp2","brief","satchel","clasp","brief2"]],[1.,2.14,["trunk","case2","case"]],
		[-1.,.60,["trunk","tote","boston3","case2"]],[-1.,1.17,["randoseru","randoseru2","randoseru","boston2","brief"]],[-1.,1.66,["clasp","satchel","clasp2","satchel2","brief2","clasp"]],[-1.,2.14,["case","trunk","case2"]]]
	var mid := NEAR-LONG*.5
	for way: float in [1.,-1.]:
		var x := way*(HALF-.22)
		town.crate("kb_drawers","kb_walnut",Vector3(x,.02,mid),.44,-way*PI*.5)
		town.face("kb_walnut",Vector3(way*(HALF-.02),2.75,NEAR if way<0. else NEAR-LONG),Vector3.FORWARD if way<0. else Vector3.BACK,Vector3.DOWN,Vector2(LONG,2.2))
		for y: float in [.57,1.14,1.63,2.11]:
			slab("kb_oak","kb_oak",Vector3(x,y,mid),Vector3(.44,.03,LONG))
		for i in 4:
			slab("kb_oak","kb_oak",Vector3(x,.57,NEAR-LONG*i/3.),Vector3(.42,1.57,.045))
		town.lamp(Vector3(way*2.35,1.95,-2.7),"ffd394",1.15,2.6)
		town.lamp(Vector3(way*2.35,1.95,-4.4),"ffd394",1.15,2.6)
	for r: Array in rows:
		var n: int = r[2].size()
		for i in n:
			var z: float = NEAR-LONG*(i+.5)/n
			var post: float = roundf((NEAR-z)/LONG*3.)/3.*LONG      # 세로 칸막이를 비켜 놓는다
			var half: float = GOODS[r[2][i]][1]/64.+.04
			var off: float = NEAR-z-post
			if r[1]<2. and absf(off)<half:
				z = NEAR-post-(half if off>=0. else -half)
			var wob: float = .16*sin(i*4.1+r[1]*9.)
			var tip := bag(r[2][i],Vector3(r[0]*(HALF-.23+.02*sin(i*2.7)),r[1],z),-r[0]*PI*.5+wob)
			if (i+int(r[1]*10.))%3==0:
				tags.append(part(tip,room))
				tags[-1].rotation.y = -r[0]*PI*.5
				town.stage = room

# ---- 가운데 탁자
func table_() -> void:
	var c := TABLE.get_center()
	slab("kb_oak","kb_oak",Vector3(c.x,.76,c.y),Vector3(TABLE.size.x,.05,TABLE.size.y))
	slab("kb_walnut","kb_walnut",Vector3(c.x,.62,c.y),Vector3(TABLE.size.x-.12,.14,TABLE.size.y-.12))
	slab("kb_oak","kb_oak",Vector3(c.x,.20,c.y),Vector3(TABLE.size.x-.16,.035,TABLE.size.y-.16))
	for x: float in [-1.,1.]:
		for z: float in [-1.,1.]:
			slab("kb_walnut","kb_walnut",Vector3(c.x+x*(TABLE.size.x*.5-.09),.0,c.y+z*(TABLE.size.y*.5-.09)),Vector3(.075,.76,.075))
	slab("kb_velvet","kb_velvet",Vector3(-.12,.81,-3.72),Vector3(.62,.12,.46))
	for k: Array in [["boston2",-.12,.93,-3.72,.18],["satchel",.42,.81,-3.32,.5],["clasp2",.45,.81,-4.05,1.1],["dulles2",-.36,.81,-3.26,-.15],["clasp",-.42,.81,-4.14,-.4],["trunk",-.12,.24,-3.5,.05],["case",.02,.24,-3.95,-.08]]:
		bag(k[0],Vector3(k[1],k[2],k[3]),k[4])
	for i in 4:
		town.crate("kb_purse%d"%i,"kb_hide%d"%[2,0,3,1][i],Vector3(.02+i*.02,.812+i*.022,-3.20),.13,.3*i,false,Vector2(.2,.02))
	town.actor("chooser_weigh",Vector3(1.12,.02,-3.70),-PI*.5,.2)
	town.actor("firstgrader_try",Vector3(-1.45,.02,-4.35),.5,0.)
	town.actor("nana_fond",Vector3(-2.05,.02,-4.95),.75,.3)

func hang_shade(at: Vector3,energy: float,reach: float,shadow := false) -> Node3D:
	var pivot := part(Vector3(at.x,CEIL,at.z),room)
	var kept: Dictionary = town.bins
	town.bins = {}
	town.crate("ut_black","ut_black",Vector3(0,at.y+.27-CEIL,0),.012,0.,false,Vector2(.012,CEIL-at.y-.27))
	town.pack()
	town.bins = kept
	town.loose("kb_bulb",Vector3(0,at.y-CEIL-.09,0))
	town.loose("kb_shade",Vector3(0,at.y-CEIL,0))
	town.lamp(Vector3(0,at.y-CEIL-.12,0),"ffd08a",energy,reach,shadow)
	for node in pivot.get_children():
		if node is GeometryInstance3D:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	town.stage = room
	return pivot

# ---- 계산대
func counter() -> void:
	const Z := -5.95
	slab("kb_walnut","kb_walnut",Vector3(-2.08,.02,Z),Vector3(2.36,.86,.50))
	slab("kb_oak","kb_oak",Vector3(-2.08,.88,Z),Vector3(2.46,.05,.60))
	for i in 3:
		slab("kb_oak","kb_oak",Vector3(-2.88+i*.80,.12,Z+.26),Vector3(.70,.62,.02))
		slab("kb_walnut","kb_walnut",Vector3(-2.88+i*.80,.18,Z+.265),Vector3(.58,.50,.02))
	bag("boston",Vector3(-1.72,.93,Z-.03),PI+.06)
	for i in 4:
		town.crate("kb_purse%d"%i,"kb_hide%d"%[2,0,3,1][i],Vector3(-2.95+i*.23,.93,Z+.10),.03,.12*(i-1.5))
	town.loose("kb_cup",Vector3(-1.05,.93,Z-.08)).scale = Vector3.ONE*.55
	town.crate("kb_note","kb_oak",Vector3(-2.05,1.50,BACK+.03),.03)
	town.actor("bagwife_buff",Vector3(-1.72,.02,Z-.46),0.,.1)
	# 벽 앞의 낮은 장과 찾아갈 가방
	slab("kb_walnut","kb_walnut",Vector3(-2.35,.02,BACK+.24),Vector3(1.8,.95,.42))
	slab("kb_oak","kb_oak",Vector3(-2.35,.97,BACK+.24),Vector3(1.86,.04,.46))
	for k: Array in [["dulles",-2.95,.1],["brief",-2.05,-.12],["satchel2",-1.62,.2]]:
		tags.append(part(bag(k[0],Vector3(k[1],1.01,BACK+.24),k[2]),room))
		town.stage = room
	hang_shade(Vector3(-1.9,1.98,Z+.05),1.5,3.4)

# ---- 가죽 꿰매는 자리
func workshop() -> void:
	const Z := -6.02
	slab("kb_oak","kb_oak",Vector3(2.1,BENCH-.06,Z),Vector3(2.3,.06,.62))
	for x: float in [1.05,3.12]:
		for z: float in [-.25,.25]:
			slab("kb_walnut","kb_walnut",Vector3(x,0,Z+z),Vector3(.08,BENCH-.06,.08))
	slab("kb_walnut","kb_walnut",Vector3(2.1,.16,Z),Vector3(2.1,.03,.44))
	town.face("kb_mat",Vector3(1.55,BENCH+.004,Z-.24),Vector3.RIGHT,Vector3.BACK,Vector2(.94,.5))
	town.face("kb_bits",Vector3(1.55,BENCH+.009,Z-.22),Vector3.RIGHT,Vector3.BACK,Vector2(.94,.5))
	# 얇은 판이라 그림자가 밑동에서 떨어져 떠 보인다. 그림자를 끄고 조금 묻는다
	for at: Vector3 in [Vector3(1.22,BENCH-.008,Z-.1),Vector3(1.34,BENCH-.008,Z+.14)]:
		var cup: MeshInstance3D = town.loose("kb_cup",at)
		cup.scale = Vector3.ONE*(.55 if at.z<Z else .45)
		cup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bag("brief2",Vector3(2.82,BENCH,Z+.06),-.35)
	for i in 3:
		tube("kb_hide%d"%[0,2,4][i],[Vector3(1.15,.24+(.13 if i==2 else 0.),Z-.12+i*.13),Vector3(1.75+.1*i,.24+(.13 if i==2 else 0.),Z-.12+i*.13)],.065,Vector2(1.,.75))
	town.loose("kb_stool",Vector3(1.95,.02,-6.80)).scale = Vector3(.8,.82,1.)
	town.actor("bagsmith_stitch",Vector3(1.95,.02,-6.76),-.12,0.)
	# 두루마리 가죽을 쌓은 시렁. 말린 끝이 앞을 본다
	for x: float in [.98,2.36]:
		slab("kb_oak","kb_oak",Vector3(x,0,-7.62),Vector3(.06,1.72,.6))
	for j in 3:
		var y := .30+j*.50
		slab("kb_oak","kb_oak",Vector3(1.67,y-.04,-7.62),Vector3(1.40,.04,.6))
		for i in 11:
			var low := i<6
			if j==2 and i in [4,5,9,10]:
				continue
			var kind: int = [0,1,0,2,3,4,0,1,4,2,0][(i+j*4)%11]
			var c := Vector3(1.13+(i if low else i-6)*.215+(0. if low else .107),y+.10+(0. if low else .183),-7.32+.03*sin(i*3.+j))
			tube("kb_hide%d"%kind,[c,c+Vector3(0,0,-.58)],.098,Vector2(1.,.75))
			town.face("kb_roll%d"%kind,c+Vector3(-.0985,.0985,.004),Vector3.RIGHT,Vector3.DOWN,Vector2(.197,.197),Vector2.ZERO,null,Vector2i.ONE,true)
	# 연장 널과 재봉틀, 벽에 건 가죽
	town.crate("kb_tools","kb_walnut",Vector3(HALF-.03,1.18,-6.75),.04,-PI*.5)
	slab("kb_walnut","kb_walnut",Vector3(2.86,0,-7.55),Vector3(.62,.72,.46))
	slab("kb_oak","kb_oak",Vector3(2.86,.72,-7.55),Vector3(.68,.04,.52))
	for i in 9:
		town.face("kb_sew",Vector3(2.86-.28,1.26,-7.60+i/90.),Vector3.RIGHT,Vector3.DOWN,town.extent("kb_sew"))
	for i in 3:
		town.face("kb_wheel",Vector3(3.10,1.30,-7.72+i*.012),Vector3.FORWARD,Vector3.DOWN,town.extent("kb_wheel")*.8,Vector2.ZERO,null,Vector2i.ONE,true)
	bench_lamp = hang_shade(Vector3(1.92,1.70,Z-.12),1.7,4.4,true)

# 벽에 건 가죽과 가방마다 달린 꼬리표. 바람에 아주 조금 흔들린다
func swinging() -> void:
	for node in tags:
		town.stage = node
		var tag: MeshInstance3D = town.loose("kb_tag",Vector3(0,-.085,.03),false)
		tag.scale = Vector3.ONE*.6
	town.skin("kb_skin","hide")
	for k: Array in [[-.62,2.62,.03,1.],[.42,2.55,.06,.92]]:
		var skin_ := part(Vector3(k[0],k[1],BACK+k[2]),room)
		var s: Vector2 = town.extent("kb_skin")
		var hide_: MeshInstance3D = town.loose("kb_skin",Vector3(0,-s.y*k[3],0),false)
		hide_.scale = Vector3.ONE*k[3]
	town.stage = room

# ---- 두 짝 여닫이
func entrance() -> void:
	for way: float in [1.,-1.]:
		var leaf_ := part(Vector3(-way*(THROAT-.03),0,PORCH),self)
		town.bins = {}
		var s := Vector2(THROAT-.035,2.10)
		for z: float in [-.018,.018]:
			town.face("kb_door",Vector3(0,s.y,z),Vector3(way,0,0),Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
		for x: float in [0.,s.x]:
			town.face("kb_oak",Vector3(way*x,s.y,-.018),Vector3.BACK,Vector3.DOWN,Vector2(.036,s.y))
		town.pack()
		for node in leaf_.get_children():
			node.layers = 4|ROOM
			node.set_instance_shader_parameter("fold",Vector4(0,0,1.2,-2.))
		pane(Vector3(.10 if way>0. else -s.x+.10,1.97,0),Vector3.RIGHT,Vector2(s.x-.2,1.31),leaf_)
		doors.append(leaf_)

# ---- 걷는 자리
func covers(p: Vector3) -> bool:
	return near and p.z<.5 and p.z>BACK and absf(p.x)<3.5 and p.y<3.

func stand(_p: Vector3) -> float: return 0.

func allows(p: Vector3) -> bool:
	var x := absf(p.x)
	if p.z>.25:
		return true
	if p.z>PORCH+.2:
		return x<lerpf(MOUTH,THROAT,clampf(p.z/PORCH,0.,1.))-.22
	if p.z>-2.02:
		return gap>.8 and x<.34
	if p.z>-2.78:
		return x<2.55
	if p.z>-4.65:
		return p.x>1.62 and p.x<2.58 or p.x<-1.02 and p.x>-2.58 and p.z>-3.75
	if p.z>-5.45:
		return p.x>-.75 and p.x<2.58
	return p.z>-7.05 and x<.6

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
		wanted = p.z>BACK and absf(p.x)<(1.1 if p.z>PORCH else 3.4) and p.z<(.5 if not wanted else .9)
	gap = move_toward(gap,1. if wanted else 0.,delta/1.1)
	settle()
	var now: float = floorf(town.clock*15.)/15.
	var draught := sin(gap*PI)
	for i in tags.size():
		tags[i].rotation.z = (.05+.22*draught)*sin(now*1.7+i*2.1)+.02*sin(now*4.3+i)
	bench_lamp.rotation.z = .006*sin(now*.9)+.02*draught*sin(now*2.2)
	ray.light_energy = 4.2*(1.+.05*sin(now*.6)+.03*sin(now*1.7))

func settle() -> void:
	for i in doors.size():
		doors[i].rotation.y = (1.5 if i==0 else -1.5)*smoothstep(0.,1.,smoothstep(.08+.05*i,.95+.05*i,gap))
