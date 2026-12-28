extends "res://pixel/Shop.gd"
## 시계방 時雨時計店. 씻은돌로 앞을 꾸민 폭 좁은 집이고, 안은 천장이 높다. 가운데 문을 두고 좌우가 맞는다.
## 꾸밈은 시계방의 정석 그대로다: 벽을 메운 시계 스무 갈래, 유리 진열대, 안쪽 고치는 책상과 부속 서랍.
## 남빛 회벽과 기둥과 널 천장은 일본 집의 것이고, 키 큰 괘종시계 맞은편에는 야구라시계가, 기둥에는 자시계가 있다.
## 볼거리는 문 위의 큰 시계다. 판을 비우고 쇠테와 숫자만 남겨서, 저녁볕이 지나며 바늘까지 그대로 바닥에 떨어진다.
## 바늘과 추는 tick.gdshader 가 점으로 얹고, 큰 시계만 진짜 바늘을 단다. 모두 같은 시각을 가리킨다.
## 이 노드의 +z 가 거리, +x 가 서쪽이다.
const LOT := [.4,4.4,1]
const WALK := [Vector2(2.4,2.),Vector2(2.4,4.),Vector2(2.4,5.4),Vector2(2.85,6.3),Vector2(2.4,7.9),Vector2(1.9,7.2),Vector2(2.4,5.6),Vector2(2.4,3.6),Vector2(2.4,2.),Vector2(-.4,.6)]
const FILM := {"clock":6.,"take":[[0.,Vector3(-2.9,1.6,-1.3),Vector3(2.7,3.1,4.2)],[4.4,Vector3(1.3,1.6,.3),Vector3(2.5,2.9,4.2)],[7.4,Vector3(2.4,1.6,1.9),Vector3(2.4,1.9,4.2)],[10.,Vector3(2.4,1.6,3.5),Vector3(2.4,1.5,8.)],[12.4,Vector3(2.4,1.6,5.),Vector3(2.4,1.3,8.8)],[15.,Vector3(2.4,1.6,5.5),Vector3(1.,1.9,7.1)],[19.,Vector3(2.35,1.6,6.1),Vector3(.9,2.1,7.4)],[22.,Vector3(2.35,1.6,6.6),Vector3(3.9,1.2,7.6)],[25.6,Vector3(2.5,1.55,7.1),Vector3(3.9,1.,7.4)],[28.6,Vector3(2.4,1.6,7.5),Vector3(2.4,1.05,9.3)],[34.4,Vector3(2.4,1.5,7.95),Vector3(2.4,1.0,9.3)],[37.6,Vector3(2.2,1.6,7.9),Vector3(2.6,.7,6.2)],[40.6,Vector3(2.05,1.6,8.),Vector3(2.5,2.2,4.3)],[46.,Vector3(2.,1.6,8.),Vector3(2.5,2.6,4.3)]]}
const ROOM := 16384
const AMBIENT := 1.30
const HALF := 1.92
const BACK := -5.9
const CEIL := 4.6
const HOLE := [.469,2.4375]
const HEART := Vector3(0,3.52,0)
const START := 62412.       # 다섯 시 이십 분. 바늘이 넓게 벌어진 시각이다
## 글자판 가운데와 반지름, 추 자리·길이·굵기, 흔들림, 유리창(모두 눈금), 몸 두께(m), 겉모양
const WORKS := {
	"a":[[7.9,7.9,5.2],[7.9,8.5,11.,1.5],[.12,1.30],[4.4,15.6,10.6,21.2],.12,[4.4,0,10.6,0,15,4.4,15,10.6,11.8,14,11.8,22,10,24,5,24,3.2,22,3.2,14,0,10.6,0,4.4]],
	"b":[[6.4,9.4,4.2],[6.,9.,12.6,1.7],[.12,1.42],[2.6,15.6,9.4,24.6],.13,[6,0,12,3,12,24.6,10,27,2,27,0,24.6,0,3]],
	"c":[[6.9,6.9,4.6],[6.5,7.,9.,1.3],[.12,1.16],[4.,13.8,9.,18.4],.11,[4,0,9,0,13,4,13,9,10.6,12.4,11,17,8.6,20.6,4.4,20.6,2,17,2.4,12.4,0,9,0,4]],
	"d":[[5.8,5.8,4.2],[0,0,0,0],[0,1],[0,0,0,0],.07,[3.2,0,7.8,0,11,3.2,11,7.8,7.8,11,3.2,11,0,7.8,0,3.2]],
	"e":[[6.9,10.8,3.1],[0,0,0,0],[0,1],[0,0,0,0],.12,[6.5,0,13,5.8,12,7.6,12,15,6.5,17,1,15,1,7.6,0,5.8]],
	"g":[[8.9,11.4,5.8],[8.5,12.,33.,2.5],[.055,2.],[4.,23.,13.,51.],.28,[5,1.4,8.5,0,12,1.4,17,5,17,68,0,68,0,5]],
	"m":[[9.4,5.1,3.5],[0,0,0,0],[0,1],[0,0,0,0],.13,[6,1,9,0,12,1,14,5.4,18,7.6,18,9,0,9,0,7.6,4,5.4]],
	"t":[[3.9,5.4,2.3],[0,0,0,0],[0,1],[0,0,0,0],.10,[1,1.2,6,1.2,6.6,2,6.6,8.2,7,9,0,9,.4,8.2,.4,2]],
	"bell":[[3.8,4.9,2.8],[0,0,0,0],[0,1],[0,0,0,0],.05,[3.4,1.6,5.6,2.6,6.3,4.6,5.6,6.6,3.4,7.4,1.2,6.6,.5,4.6,1.2,2.6]],
	"r":[[6.9,6.6,4.2],[6.5,7.,10.,1.4],[.12,1.22],[4.2,14.6,8.8,19.6],.12,[4,0,9,0,12.6,3.6,12.6,8.8,11,10.8,13,12.4,11,14.2,10.6,18.6,8.4,21,4.6,21,2.4,18.6,2,14.2,0,12.4,2,10.8,0.4,8.8,0.4,3.6]],
	"k":[[5.4,5.6,3.8],[5.,6.,21.,2.2],[.07,1.7],[1.6,11.4,8.4,31.],.13,[0,0,10,0,10,34,0,34]],
	"s":[[12.4,12.4,4.6],[0,0,0,0],[0,1],[0,0,0,0],.05,[12,0.1,13.1,6.3,15.6,3.3,15.2,7.2,20.4,3.6,16.8,8.8,20.7,8.4,17.7,10.9,23.9,12,17.7,13.1,20.7,15.6,16.8,15.2,20.4,20.4,15.2,16.8,15.6,20.7,13.1,17.7,12,23.9,10.9,17.7,8.4,20.7,8.8,16.8,3.6,20.4,7.2,15.2,3.3,15.6,6.3,13.1,0.1,12,6.3,10.9,3.3,8.4,7.2,8.8,3.6,3.6,8.8,7.2,8.4,3.3,10.9,6.3]],
	"q":[[6.4,6.4,4.4],[0,0,0,0],[0,1],[0,0,0,0],.06,[2.4,0,9.6,0,11.3,0.7,12,2.4,12,9.6,11.3,11.3,9.6,12,2.4,12,0.7,11.3,0,9.6,0,2.4,0.7,0.7]],
	"p":[[8.9,8.9,6.8],[0,0,0,0],[0,1],[0,0,0,0],.08,[9.8,0.1,12.4,0.9,14.5,2.5,16.1,4.6,16.9,7.2,16.9,9.8,16.1,12.4,14.5,14.5,12.4,16.1,9.8,16.9,7.2,16.9,4.6,16.1,2.5,14.5,0.9,12.4,0.1,9.8,0.1,7.2,0.9,4.6,2.5,2.5,4.6,0.9,7.2,0.1]],
	"o":[[7.4,7.4,4.2],[0,0,0,0],[0,1],[0,0,0,0],.09,[8.4,0.1,10.9,1.2,12.8,3.1,13.9,5.6,13.9,8.4,12.8,10.9,10.9,12.8,8.4,13.9,5.6,13.9,3.1,12.8,1.2,10.9,0.1,8.4,0.1,5.6,1.2,3.1,3.1,1.2,5.6,0.1]],
	"v":[[5.9,5.9,3.8],[0,0,0,0],[0,1],[0,0,0,0],.07,[3.6,0,7.4,0,9.9,1.1,11,3.6,11,7.4,9.9,9.9,7.4,11,3.6,11,1.1,9.9,0,7.4,0,3.6,1.1,1.1]],
	"w":[[6.4,20.4,4.2],[0,0,0,0],[0,1],[0,0,0,0],.05,[2,0,10,0,10,14.6,12,18,12,22,10,25.4,10,42,8,44,4,44,2,42,2,25.4,0,22,0,18,2,14.6]],
	"n":[[9.4,5.,3.3],[0,0,0,0],[0,1],[0,0,0,0],.13,[0,0,18,0,18,9,0,9]],
	"f":[[0,0,0],[0,0,0,0],[0,1],[0,0,0,0],.11,[1,0,14,0,14.7,0.3,15,1,15,7,14.7,7.7,14,8,1,8,0.3,7.7,0,7,0,1,0.3,0.3]],
	"y":[[10.4,14.4,4.8],[0,0,0,0],[0,1],[0,0,0,0],.30,[9,0.4,11,0.4,14.4,5,16,6,16,24,17,24,17,26,20,54,20,56,0,56,0,54,3,26,3,24,4,24,4,6,5.6,5]],
	"hang":[[12.2,12.2,9.],[0,0,0,0],[0,1],[0,0,0,0],.0,[]]}
## 옆면의 재료와 바늘 색이 다른 것
const FLESH := {"t":"ck_brass","bell":"ck_brass","s":"ck_brass","o":"ck_brass","q":"ck_mint","v":"ck_orange","f":"ck_orange","p":"ck_iron"}
const PALE := {"s":Color("f0c878"),"o":Color("ece6d6")}
var room: Node3D
var outer: Node3D
var door: Node3D
var hands: Array[Node3D] = []
var lamps: Array[Node3D] = []
var faces := {}
var ray: SpotLight3D
var leaves: Array[MeshInstance3D] = []
var shown_at := -1
var dice := RandomNumberGenerator.new()

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "clock"
	own = true
	deep = -BACK
	position = at
	rotation.y = PI
	name = "clock"
	dice.seed = 12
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
	hung()
	cases()
	bench()
	shown()
	town.pack()
	paint(room)
	heart()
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

func pane(at: Vector3,right: Vector3,down: Vector3,size_in: Vector2,parent: Node3D) -> void:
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
	mat.set_shader_parameter("out_way",node.global_basis.z.normalized())
	node.material_override = mat
	node.layers = 1

# 시계 한 개. at 은 등판의 아래 가운데, turned 는 보는 쪽. 몸은 겉모양을 따라 두께를 세운다.
func clock(kind: String,at: Vector3,turned := 0.,late := 0.) -> MeshInstance3D:
	var title := "ck_"+kind
	var w: Array = WORKS[kind]
	var mat: ShaderMaterial = town.skin(title,"tick")
	var s: Vector2 = town.extent(title)
	var b := Basis(Vector3.UP,turned)
	var corner: Vector3 = at+b.z*w[4]-b.x*s.x*.5+Vector3.UP*s.y
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	town.face(title,Vector3.ZERO,b.x,Vector3.DOWN,s,Vector2.ZERO,tool)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.position = corner
	if title not in faces:
		faces[title] = mat
		var v := func(k: Array) -> Array: return k.map(func(x: float) -> float: return x*3.)
		var d: Array = v.call(w[0])
		var r: Array = v.call(w[1])
		var g: Array = v.call(w[3])
		mat.set_shader_parameter("dial",Vector3(d[0],d[1],d[2]))
		if kind in PALE:
			mat.set_shader_parameter("ink",PALE[kind])
		mat.set_shader_parameter("rod",Vector4(r[0],r[1],r[2],r[3]))
		mat.set_shader_parameter("swing",Vector2(w[2][0],w[2][1]))
		mat.set_shader_parameter("pit",Vector4(g[0],g[1],g[2],g[3]))
	node.material_override = mat
	town.stage.add_child(node)
	node.set_instance_shader_parameter("beat",Vector2(dice.randf(),late))
	var pts: Array = w[5]
	for i in range(0,pts.size(),2):
		var p: Vector3 = corner+(b.x*pts[i]+Vector3.DOWN*pts[i+1])/32.
		var j := (i+2)%pts.size()
		var q: Vector3 = corner+(b.x*pts[j]+Vector3.DOWN*pts[j+1])/32.
		town.face(FLESH.get(kind,"ck_case"),q,(p-q).normalized(),-b.z,Vector2(p.distance_to(q),w[4]),Vector2(i*.07,0))
	return node

# 숫자판이 한 장씩 넘어가는 시계. 글자는 tick() 이 갈아 끼운다
func flip(at: Vector3,turned: float) -> void:
	clock("f",at,turned)
	var b := Basis(Vector3.UP,turned)
	for i in 4:
		var mesh := QuadMesh.new()
		mesh.size = Vector2(2.7,4.4)/32.
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.basis = b
		node.position = at+b.z*.113+b.x*[-4.6,-1.7,1.7,4.6][i]/32.+Vector3.UP*4.1/32.
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		town.stage.add_child(node)
		leaves.append(node)

# ---- 거리에서 보이는 건물
func building() -> void:
	var s: Vector2 = town.extent("ck_front")
	town.face("ck_front",Vector3(-2.,s.y,0),Vector3.RIGHT,Vector3.DOWN,s)
	slab("ck_stone","ck_stone",Vector3(0,6.80,.12),Vector3(4.,.20,.26))
	slab("ck_stone","ck_stone",Vector3(0,5.30,.07),Vector3(4.,.14,.16))
	for x: float in [-1.84,1.84]:
		slab("ck_stone","ck_stone",Vector3(x,0,.05),Vector3(.30,5.30,.12))
	for x: float in [-1.125,1.125]:
		slab("ck_stone","ck_stone",Vector3(x,.68,.07),Vector3(1.12,.09,.18))
	town.face("ck_name",Vector3(-1.31,5.06,.03),Vector3.RIGHT,Vector3.DOWN,town.extent("ck_name"))
	# 두꺼운 벽의 구멍 옆면
	for i in 28:
		var a := i*TAU/28.
		var p := HEART+Vector3(sin(a),cos(a),0)*.77
		town.face("ck_stone",p,Vector3(cos(a),-sin(a),0),Vector3.FORWARD,Vector2(.176,.12))
	for x: float in [-HOLE[0],HOLE[0]]:
		town.face("ck_case",Vector3(x,HOLE[1],0),Vector3.FORWARD,Vector3.DOWN,Vector2(.12,HOLE[1]))
	town.face("ck_case",Vector3(-HOLE[0],HOLE[1],0),Vector3.RIGHT,Vector3.FORWARD,Vector2(HOLE[0]*2.,.12))
	for way: float in [-1.,1.]:
		pane(Vector3(way*1.125-.47,2.52,-.03),Vector3.RIGHT,Vector3.DOWN,Vector2(.94,1.76),outer)
	pane(HEART+Vector3(-.77,.77,-.07),Vector3.RIGHT,Vector3.DOWN,Vector2(1.54,1.54),outer)
	town.face("kb_stone",Vector3(-HOLE[0],.02,0),Vector3.RIGHT,Vector3.BACK,Vector2(HOLE[0]*2.,.34))
	# 길로 내민 양면 시계
	slab("ck_iron","ck_iron",Vector3(-1.72,4.02,.40),Vector3(.035,.035,.80))
	slab("ck_iron","ck_iron",Vector3(-1.72,3.86,.52),Vector3(.02,.17,.02))
	for way: float in [-1.,1.]:
		clock("hang",Vector3(-1.72+way*.05,3.12,.52),way*PI*.5)
	var c := Vector3(-1.72,3.12+.375,.52)
	for i in 20:
		var a := i*TAU/20.
		town.face("ck_iron",c+Vector3(-.05,cos(a)*.362,sin(a)*.362),Vector3(0,-sin(a),cos(a)),Vector3.RIGHT,Vector2(.115,.10))
	town.lamp(Vector3(-1.2,3.9,1.1),"ffe2b0",.8,3.2)
	town.lamp(Vector3(.9,3.4,1.2),"ffd49a",.9,3.6)

# 문 위의 큰 시계. 방의 볕을 막아 그림자를 던지므로 두 층에 다 든다
func heart() -> void:
	var keep := part(HEART+Vector3(0,0,-.03),self)
	town.bins = {}
	var s: Vector2 = town.extent("ck_dial")
	town.face("ck_dial",Vector3(-s.x*.5,s.y*.5,0),Vector3.RIGHT,Vector3.DOWN,s)
	town.pack()
	for k: Array in [["hour",2.4,.02],["minute",2.4,.035],["second",7.,.05]]:
		var pin := part(Vector3(0,0,k[2]),keep)
		var h: Vector2 = town.extent("ck_"+k[0])
		town.face("ck_"+k[0],Vector3(-h.x*.5,h.y-k[1]/32.,0),Vector3.RIGHT,Vector3.DOWN,h)
		town.pack()
		hands.append(pin)
	for node in keep.find_children("*","GeometryInstance3D",true,false):
		node.layers = 1|ROOM

# ---- 방
func walls() -> void:
	const Z := -.12
	town.face("ck_floor",Vector3(-HALF,.02,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(HALF*2.,Z-BACK),Vector2(.0,.1))
	town.face("ck_ceil",Vector3(-HALF,CEIL,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(HALF*2.,Z-BACK))
	for k: Array in [[Vector3(-HALF,CEIL,Z),Vector3.FORWARD,Z-BACK],[Vector3(HALF,CEIL,BACK),Vector3.BACK,Z-BACK],[Vector3(-HALF,CEIL,BACK),Vector3.RIGHT,HALF*2.]]:
		town.face("ck_paper",k[0],k[1],Vector3.DOWN,Vector2(k[2],CEIL-1.))
		town.face("ck_dado",k[0]+Vector3.DOWN*(CEIL-1.),k[1],Vector3.DOWN,Vector2(k[2],1.))
	town.face("ck_inner",Vector3(2.,CEIL+.025,Z),Vector3.LEFT,Vector3.DOWN,town.extent("ck_inner"))
	for k: Array in [[Vector3(-HALF+.05,0,0),PI*.5],[Vector3(HALF-.05,0,0),PI*.5]]:
		town.crate("ck_wood","ck_wood",Vector3(k[0].x,CEIL-.13,(Z+BACK)*.5),.12,k[1],false,Vector2(Z-BACK,.13))
		town.crate("ck_wood","ck_wood",Vector3(k[0].x,3.98,(Z+BACK)*.5),.07,k[1],false,Vector2(Z-BACK,.045))
	slab("ck_wood","ck_wood",Vector3(0,CEIL-.13,BACK+.05),Vector3(HALF*2.,.13,.12))
	slab("ck_wood","ck_wood",Vector3(0,3.98,BACK+.03),Vector3(HALF*2.,.045,.07))
	town.lamp(Vector3(0,3.95,-1.1),"ffdcae",1.5,2.6).light_volumetric_fog_energy = .4      # 천장을 비춰 큰 시계가 밖에서도 밝은 바탕 위에 뜬다
	town.lamp(Vector3(0,3.4,-1.8),"ffd9a4",.45,3.8).light_volumetric_fog_energy = .6
	town.lamp(Vector3(0,3.2,-4.0),"ffd9a4",.5,3.8).light_volumetric_fog_energy = .6
	# 드러난 기둥
	for x: float in [-HALF+.03,HALF-.03]:
		for z: float in [-2.80,BACK+.05]:
			slab("ck_wood","ck_wood",Vector3(x,0,z),Vector3(.11,CEIL,.10))
	for k: Array in [["ck_note0",-3.62,3.62],["ck_note2",-.66,3.24]]:
		town.crate(k[0],"ck_wood",Vector3(HALF-.02,k[2],k[1]),.01,-PI*.5)
	town.crate("ck_calendar","ck_wood",Vector3(-HALF+.02,3.44,-1.40),.01,PI*.5)
	# 큰 시계를 지나온 볕
	var aim := Vector3(-.12,0,-2.75)
	var way := (HEART-aim).normalized()
	ray = SpotLight3D.new()
	ray.transform = Transform3D(Basis.IDENTITY,HEART+way*4.6).looking_at(aim,Vector3.UP)
	ray.light_color = Color("ffcf94")
	ray.light_energy = 15.
	ray.spot_range = 14.
	ray.spot_angle = 11.5
	ray.spot_attenuation = .1
	ray.spot_angle_attenuation = .2
	ray.light_cull_mask = ROOM
	ray.shadow_enabled = true
	ray.shadow_bias = .02
	ray.shadow_blur = .5
	ray.light_volumetric_fog_energy = 2.2
	room.add_child(ray)
	for k in 1:
		var mesh := QuadMesh.new()
		mesh.size = Vector2(4.2,1.4)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		var mat := ShaderMaterial.new()
		mat.shader = load("res://pixel/mote.gdshader")
		mat.set_shader_parameter("size",mesh.size)
		mat.set_shader_parameter("seed",k*9.+2.)
		mat.set_shader_parameter("beam",0.)
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var over := (Vector3.RIGHT if k==0 else Vector3.RIGHT.cross(way)).normalized()
		node.basis = Basis(-way,over,(-way).cross(over))
		node.position = HEART-way*2.25
		room.add_child(node)
		node.set_meta("dust",true)

# ---- 벽을 메운 시계
func hung() -> void:
	const WEST := [["p",1.44,"b",2.06],["r",1.46,"d",2.26,"s",3.02],["a",1.42,"v",2.30,"c",2.74],["b",1.40,"o",2.36,"r",2.92],["q",1.50,"k",1.98,"d",3.20],["c",1.44,"e",2.22,"p",2.90],["a",1.44,"q",2.32,"b",2.84]]
	const EAST := [["a",1.44,"o",2.32,"c",2.90],["d",1.46,"w",1.92],["v",1.52,"b",1.98,"p",2.96],["b",1.18,"d",2.16,"s",2.62],["q",1.50,"r",1.98,"v",3.34],["p",1.48,"a",2.14,"d",3.02],["c",1.50,"k",2.28]]
	for side_ in 2:
		var x := HALF if side_==0 else -HALF
		var turned := -PI*.5 if side_==0 else PI*.5
		for i in 7:
			var row: Array = (WEST if side_==0 else EAST)[i]
			for j in range(0,row.size(),2):
				clock(row[j],Vector3(x,row[j+1]+dice.randf_range(-.03,.03),-.86-i*.535-(.13 if i>3 else 0.)+dice.randf_range(-.03,.03)),turned,dice.randf_range(-40.,40.))
	clock("g",Vector3(-1.60,.02,BACK+.02),0.,-14.)
	clock("y",Vector3(1.55,.02,BACK+.03))
	# 자시계. 추가 천천히 내려가며 시각을 가리킨다
	town.crate("ck_shaku","ck_wood",Vector3(HALF-.125,1.42,-2.80),.03,-PI*.5)
	town.crate("ck_weight","ck_brass",Vector3(HALF-.150,1.72,-2.80),.03,-PI*.5)

# ---- 서쪽의 유리 진열대와 동쪽의 낮은 장
func cases() -> void:
	const L := 3.25
	const Z0 := -4.05
	var x := HALF-.26
	town.crate("ck_wood","ck_wood",Vector3(x,.02,Z0+L*.5),.48,-PI*.5,false,Vector2(L,.70))
	for i in 2:
		town.face("ck_tray",Vector3(HALF-.02,.76,Z0+i*1.625),Vector3.BACK,Vector3.LEFT,Vector2(1.625,.47))
	for z: float in [Z0+.012,Z0+L*.5,Z0+L-.012]:
		town.crate("ck_brass","ck_brass",Vector3(HALF-.49,.72,z),.02,0.,false,Vector2(.02,.26))
	for y: float in [.72,.96]:
		town.crate("ck_brass","ck_brass",Vector3(HALF-.49,y,Z0+L*.5),.02,-PI*.5,false,Vector2(L,.018))
	for z: float in [Z0,Z0+L]:
		town.crate("ck_brass","ck_brass",Vector3(x,.96,z),.018,0.,false,Vector2(.46,.018))
	for i in 5:
		town.crate("ck_dado","ck_dado",Vector3(HALF-.505,.06,Z0+.33+i*.65),.012,-PI*.5,false,Vector2(.60,.60))
	for z: float in [Z0+.7,Z0+2.5]:
		town.lamp(Vector3(HALF-.34,.93,z),"ffe0ac",.55,1.1)
	town.loose("ck_card",Vector3(HALF-.20,.985,Z0+.30),false).rotation.y = -PI*.5+.2
	clock("m",Vector3(HALF-.08,.985,Z0+L-.40),-PI*.5-.1)
	town.actor("pensioner_ear",Vector3(.96,.02,-2.72),PI*.5-.35,.1)
	# 동쪽 낮은 장. 태엽 감는 자리는 비운다
	for k: Array in [[-.72,1.25],[-3.05,1.15]]:
		var z: float = k[0]-k[1]*.5
		town.crate("ck_dado","ck_wood",Vector3(-HALF+.20,.02,z),.38,PI*.5,false,Vector2(k[1],.90))
		town.crate("ck_wood","ck_wood",Vector3(-HALF+.21,.92,z),.43,PI*.5,false,Vector2(k[1]+.05,.035))
	for k: Array in [["n",-1.02,.0],["t",-1.42,.2],["bell",-1.70,-.2],["bell",-3.16,.25],["m",-4.02,-.05]]:
		clock(k[0],Vector3(-HALF+.14,.955,k[1]),PI*.5+k[2],dice.randf_range(-30.,30.))
	flip(Vector3(-HALF+.18,.955,-3.58),PI*.5-.12)
	town.crate("ck_stool","ck_stool",Vector3(-1.40,.02,-2.46),.40,PI*.5,false,Vector2(.56,.24))
	town.actor("winder_key",Vector3(-1.40,.26,-2.46),-PI*.5,.0)

# ---- 안쪽: 고치는 책상
func bench() -> void:
	const Z := -4.62
	slab("ck_wood","ck_wood",Vector3(0,.74,Z),Vector3(1.90,.05,.62))
	slab("ck_dado","ck_wood",Vector3(0,.02,Z+.24),Vector3(1.80,.72,.05))
	for x: float in [-.88,.88]:
		slab("ck_wood","ck_wood",Vector3(x,.02,Z),Vector3(.06,.72,.54))
	town.face("ck_mat",Vector3(-.47,.797,Z-.27),Vector3.RIGHT,Vector3.BACK,town.extent("ck_mat"))
	town.actor("horologist_loupe",Vector3(0,.02,Z-.52),0.,.0)
	town.loose("ck_arm",Vector3(.62,.79,Z-.10))
	town.lamp(Vector3(.50,1.06,Z+.06),"ffdc9c",.45,1.5)
	clock("bell",Vector3(.80,.79,Z-.06),-.2)
	clock("t",Vector3(-.88,.79,Z+.10),.25)
	town.face("ck_drawers",Vector3(-1.30,2.36,BACK+.10),Vector3.RIGHT,Vector3.DOWN,Vector2(2.6,2.25))
	slab("ck_wood","ck_wood",Vector3(0,2.36,BACK+.10),Vector3(2.66,.05,.24))
	for x: float in [-1.31,1.31]:
		slab("ck_wood","ck_wood",Vector3(x,.02,BACK+.06),Vector3(.04,2.36,.13))
	for k: Array in [["n",-.8,0.],["r",0.,3.],["m",.8,0.]]:
		clock(k[0],Vector3(k[1],2.41,BACK+.05),0.,k[2])
	var pivot := part(Vector3(0,CEIL-.02,Z+.10),room)
	var kept: Dictionary = town.bins
	town.bins = {}
	town.crate("ck_iron","ck_iron",Vector3(0,2.12-CEIL,0),.012,0.,false,Vector2(.012,CEIL-2.12))
	town.pack()
	town.bins = kept
	town.loose("ck_lamp",Vector3(0,1.86-CEIL,0))
	town.lamp(Vector3(0,1.84-CEIL,0),"ffd394",1.0,3.6,true)
	for node in pivot.get_children():
		if node is GeometryInstance3D:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamps.append(pivot)
	town.stage = room

# ---- 진열창 두 칸
func shown() -> void:
	for way: float in [-1.,1.]:
		var x := way*1.125
		slab("ck_wood","ck_wood",Vector3(x,.70,-.36),Vector3(1.02,.05,.48))
		slab("ck_dado","ck_dado",Vector3(x,.02,-.58),Vector3(1.02,.70,.04))
		slab("ck_wood","ck_wood",Vector3(x,.75,-.40),Vector3(.86,.13,.22))
		town.lamp(Vector3(x,2.2,-.34),"ffdda6",.8,1.9)
	for k: Array in [["m",-1.12,.88,-.46,0.],["t",-1.44,.75,-.24,.2],["bell",-.84,.75,-.24,-.2],["b",1.12,.88,-.50,0.],["bell",1.46,.88,-.46,.15],["t",.80,.88,-.46,-.1],["n",1.10,.75,-.28,.05]]:
		clock(k[0],Vector3(k[1],k[2],k[3]),k[4],dice.randf_range(-20.,20.))

# ---- 유리문
func entrance() -> void:
	door = part(Vector3(-HOLE[0]+.01,.02,-.10),self)
	town.bins = {}
	var s: Vector2 = town.extent("ck_door")-Vector2(.02,.03)
	for z: float in [-.02,.02]:
		town.face("ck_door",Vector3(0,s.y,z),Vector3.RIGHT,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
	for x: float in [0.,s.x]:
		town.face("ck_case",Vector3(x,s.y,-.02),Vector3.BACK,Vector3.DOWN,Vector2(.04,s.y))
	town.pack()
	for node in door.get_children():
		node.layers = 4
		node.set_instance_shader_parameter("fold",Vector4(0,0,1.1,-2.))
	pane(Vector3(.13,s.y-.15,0),Vector3.RIGHT,Vector3.DOWN,Vector2(.68,1.40),door)

# ---- 걷는 자리
func covers(p: Vector3) -> bool:
	return near and p.z<1. and p.z>BACK and absf(p.x)<2. and p.y<4.

func allows(p: Vector3) -> bool:
	if p.z>.45:
		return true
	if p.z>-.72:
		return absf(p.x)<.24 and (p.z>.32 or gap>.8)
	if p.z<-4.02 or p.x<-1.22 or p.x>1.18:
		return false
	return Vector2(p.x-.96,p.z+2.72).length()>.48 and Vector2(p.x+1.40,p.z+2.46).length()>.50

# ---- 움직임
func tick(delta: float,at: Vector3) -> void:
	var p := to_local(at)
	near = absf(p.x)<24. and p.z<14.
	visible = near
	var now: float = START+floorf(town.clock*15.)/15.
	if absf(p.x)<30.:
		for title: String in faces:
			faces[title].set_shader_parameter("now",now)
		# 초침은 한 눈금씩 튀고 끝에서 살짝 떤다
		var s := fposmod(now,1.)
		var jump := floorf(now)-exp(-s*16.)*cos(s*46.)
		for k: Array in [[0,now/43200.],[1,now/3600.],[2,jump/60.]]:
			hands[k[0]].rotation.z = -fposmod(k[1],1.)*TAU
		var minute := int(now/60.)%1440
		if minute!=shown_at:
			shown_at = minute
			var digits := "%02d%02d"%[minute/60,minute%60]
			for i in leaves.size():
				leaves[i].material_override = town.skin("ck_n"+digits[i])
	if not near:
		return
	if hold>=0.:
		wanted = hold>.5
	else:
		wanted = p.z>BACK and p.z<(1.5 if not wanted else 1.8) and (p.z<-.1 or absf(p.x)<.7)
	gap = move_toward(gap,1. if wanted else 0.,delta/1.1)
	settle()
	for i in lamps.size():
		lamps[i].rotation.z = .006*sin(now*.9)+.014*sin(gap*PI)*sin(now*2.4)
	ray.light_energy = 15.*(1.+.03*sin(now*.5)+.03*sin(now*1.3))

func settle() -> void:
	door.rotation.y = 1.5*smoothstep(0.,1.,gap)
