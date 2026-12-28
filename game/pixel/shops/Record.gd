extends "res://pixel/Shop.gd"
## 음반 가게 レコード 夜風. 작은 타일을 붙인 납작한 옛 건물의 반지하. 길에서는 낮은 창으로 음반 상자와 사람 머리가 내려다보이고,
## 문을 밀고 들어서서 세 단을 내려가면 그 방에 선다.
## 꾸밈은 오래된 중고 음반집 그대로다: 손으로 넘기는 상자, 벽의 재킷, 계산대의 턴테이블과 앰프, 헤드폰으로 들어 보는 자리.
## 다른 가게보다 밝고 고른 우윳빛이다. 물건은 처음부터 제자리에 있다. 이 노드의 +z 가 거리, +x 가 동쪽이다.
const LOT := [16.5,22.5,-1]
const WALK := [Vector2(21.35,-1.2),Vector2(21.35,-3.),Vector2(21.35,-4.4),Vector2(21.35,-5.9),Vector2(19.55,-6.2),Vector2(19.55,-9.),Vector2(19.55,-6.2),Vector2(21.35,-5.9),Vector2(21.35,-4.2),Vector2(21.35,-2.2),Vector2(18.6,-1.)]
const FILM := {"clock":20.,"take":[[0.,Vector3(14.8,1.6,.8),Vector3(19.6,2.2,-3.4)],[4.,Vector3(17.8,1.6,-1.3),Vector3(19.4,1.2,-4.2)],[7.4,Vector3(19.2,1.6,-2.25),Vector3(19.4,.35,-6.6)],[10.2,Vector3(20.9,1.6,-2.),Vector3(21.3,1.3,-5.)],[12.6,Vector3(21.35,1.6,-3.4),Vector3(21.2,1.1,-7.)],[15.,Vector3(21.35,1.6,-4.45),Vector3(19.6,.35,-8.3)],[17.4,Vector3(21.35,1.06,-5.6),Vector3(21.1,.5,-7.9)],[21.,Vector3(21.2,1.06,-6.),Vector3(20.8,.35,-7.8)],[24.,Vector3(19.7,1.06,-6.15),Vector3(19.4,.75,-10.)],[27.,Vector3(19.5,1.06,-7.6),Vector3(20.2,.5,-10.)],[29.6,Vector3(19.5,1.06,-8.7),Vector3(18.,.65,-9.4)],[32.6,Vector3(19.5,1.06,-8.95),Vector3(20.1,.55,-6.2)],[36.2,Vector3(19.5,1.06,-8.1),Vector3(19.1,.65,-4.6)],[40.,Vector3(19.5,1.06,-6.3),Vector3(19.35,.6,-4.7)],[42.4,Vector3(19.5,1.06,-6.3),Vector3(19.35,.6,-4.7)]]}
const ROOM := 1024
const AMBIENT := 1.7
const LOW := -.54            # 방바닥의 높이
const HALF := 2.85
const BACK := -7.
const TOP := 2.30
const WALL := .20
const PANE := [-2.6,1.,.35,2.]
const HOLE := [1.35,2.35,2.1]
const LAND := -1.25          # 층계참의 끝
const STEP := .30            # 디딤판
const DIPS := [.06,.18,.30,.42,.54]      # own/record.py 의 DIPS 와 같다
const DIG := Vector3(1.71,LOW,-4.35)
var room: Node3D
var outer: Node3D
var door: Node3D
var platter: Node3D
var arm: Node3D
var loose_ones: Array[Node3D] = []
var globes: Array[Node3D] = []
var tag: Node3D

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "record"
	own = true
	deep = -BACK
	position = at
	name = "record"
	town.street.add_child(self)
	town.eye.cull_mask |= ROOM
	town.skin("floor").set_shader_parameter("pit",Vector4(at.x-HALF,at.z+BACK,at.x+HALF,at.z-WALL))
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
	stairs()
	crates()
	counter()
	corner()
	town.pack()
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

func glass(at: Vector3,size_in: Vector2,parent: Node3D,seed_in: float) -> void:
	var quad := QuadMesh.new()
	quad.size = size_in
	var node := MeshInstance3D.new()
	node.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/pane.gdshader")
	mat.set_shader_parameter("size",size_in)
	mat.set_shader_parameter("tint",Color("efe2c8"))
	node.material_override = mat
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.set_instance_shader_parameter("mist",.14)
	node.set_instance_shader_parameter("shift",seed_in)

# ---- 바깥
func building() -> void:
	var s: Vector2 = town.extent("rc_front")
	town.face("rc_front",Vector3(-3.,s.y,0),Vector3.RIGHT,Vector3.DOWN,s)
	town.face("rc_concrete",Vector3(-3.,s.y,-8.),Vector3.RIGHT,Vector3.BACK,Vector2(6.,8.))
	for x: float in [-3.,3.]:
		town.face("lane",Vector3(x,7.,0),Vector3.FORWARD,Vector3.DOWN,Vector2(8.,2.5),Vector2(0,-1.))
	slab("rc_walnut","rc_walnut",Vector3(0,s.y-.02,-.02),Vector3(6.,.07,.16))
	# 문과 창 위로 길게 내민 얇은 콘크리트 차양
	slab("rc_concrete","rc_concrete",Vector3(0,2.36,.42),Vector3(5.7,.10,.84))
	slab("rc_walnut","rc_walnut",Vector3(0,2.44,.845),Vector3(5.72,.035,.02))
	for i in 3:
		town.face("rc_name",Vector3(-1.05,3.42,.02+i/96.),Vector3.RIGHT,Vector3.DOWN,town.extent("rc_name"))
	# 구멍의 두께와 나무 창틀
	for k: Array in [PANE,[HOLE[0],HOLE[1],0.,HOLE[2]]]:
		var w: float = k[1]-k[0]
		var h: float = k[3]-k[2]
		town.face("rc_walnut",Vector3(k[0],k[3],0),Vector3.FORWARD,Vector3.DOWN,Vector2(WALL,h))
		town.face("rc_walnut",Vector3(k[1],k[3],-WALL),Vector3.BACK,Vector3.DOWN,Vector2(WALL,h))
		town.face("rc_walnut",Vector3(k[0],k[3],-WALL),Vector3.RIGHT,Vector3.BACK,Vector2(w,WALL))
		town.face("rc_walnut" if k[2]>0. else "rc_concrete",Vector3(k[0],k[2]+.012,-WALL),Vector3.RIGHT,Vector3.BACK,Vector2(w,WALL))
	for x: float in [PANE[0]+.03,-.8,PANE[1]-.03]:
		slab("rc_walnut","rc_walnut",Vector3(x,PANE[2],-.10),Vector3(.055,1.65,.07))
	for y: float in [PANE[2],PANE[3]-.06]:
		slab("rc_walnut","rc_walnut",Vector3(-.8,y,-.10),Vector3(3.6,.06,.07))
	glass(Vector3(-1.7,1.175,-.10),Vector2(1.75,1.55),outer,.2)
	glass(Vector3(.1,1.175,-.10),Vector2(1.75,1.55),outer,.7)
	# 창턱에 세운 재킷 셋과 바닥의 백 엔 상자
	for i in 3:
		sleeve(Vector3(-2.2+i*.42,PANE[2]+.02,-.26),Vector3.RIGHT,.16,4+i*7)
	town.crate("rc_cheap","rc_walnut",Vector3(-2.35,0,.30),.40,.0,false,Vector2(.69,.625))
	for x: float in [-1.7,.4,1.85]:
		town.lamp(Vector3(x,2.22,.5),"f8e6c8",.42,2.3)
	town.lamp(Vector3(-1.0,2.95,1.0),"ffd9a8",.55,2.6)
	spill = SpotLight3D.new()       # 낮은 창에서 길바닥으로 번지는 빛
	spill.transform = Transform3D(Basis.IDENTITY,Vector3(-.6,2.2,-3.2)).looking_at(Vector3(-.6,.0,1.6),Vector3.UP)
	spill.spot_range = 9.
	spill.spot_angle = 38.
	spill.spot_attenuation = .7
	spill.light_color = Color("ffe6c0")
	spill.light_energy = 2.6
	spill.light_cull_mask = 7
	spill.shadow_enabled = true
	spill.shadow_bias = .04
	spill.light_volumetric_fog_energy = .5
	outer.add_child(spill)

# 재킷 한 장. right 를 따라 31cm, lean 만큼 뒤로 누웠다.
func sleeve(at: Vector3,right: Vector3,lean: float,which: int,into: SurfaceTool = null) -> void:
	var back := Vector3.UP.cross(right)       # 앞에서 뒤로
	var down := (Vector3.DOWN*cos(lean)-right.cross(Vector3.UP)*-sin(lean)).normalized()
	if back==Vector3.ZERO:
		return
	const S := .3125
	town.face("rc_covers",at-right*S*.5-down*S,right,down,Vector2(S,S),Vector2(which%8,which/8%4)*S,into)

# ---- 방
func walls() -> void:
	var z := -WALL
	var long := z-BACK
	var tall_ := TOP-LOW
	town.face("rc_carpet",Vector3(-HALF,LOW,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(HALF*2.,long))
	town.face("rc_ceil",Vector3(-HALF,TOP,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(HALF*2.,long))
	town.face("rc_cream",Vector3(-HALF,TOP,z),Vector3.FORWARD,Vector3.DOWN,Vector2(long,tall_))
	town.face("rc_cream",Vector3(HALF,TOP,BACK),Vector3.BACK,Vector3.DOWN,Vector2(long,tall_))
	town.face("rc_cream",Vector3(-HALF,TOP,BACK),Vector3.RIGHT,Vector3.DOWN,Vector2(HALF*2.,tall_))
	for k: Array in [[-HALF,PANE[0],LOW,TOP],[PANE[1],HOLE[0],LOW,TOP],[HOLE[1],HALF,LOW,TOP],[PANE[0],PANE[1],LOW,PANE[2]],[PANE[0],PANE[1],PANE[3],TOP],[HOLE[0],HOLE[1],HOLE[2],TOP]]:
		town.face("rc_cream",Vector3(k[1],k[3],z),Vector3.LEFT,Vector3.DOWN,Vector2(k[1]-k[0],k[3]-k[2]),Vector2(HALF-k[1],TOP-k[3]))
	town.face("rc_walnut",Vector3(PANE[0],PANE[2]+.012,-.38),Vector3.RIGHT,Vector3.BACK,Vector2(3.6,.19))
	slab("rc_walnut","rc_walnut",Vector3(-.8,PANE[2]-.03,-.38),Vector3(3.6,.04,.02))
	for d: float in [-2.45,-4.75]:
		slab("rc_cream","rc_cream",Vector3(0,TOP-.16,d),Vector3(HALF*2.,.16,.24))
	town.face("rc_wall0",Vector3(-HALF+.02,1.62,-2.55),Vector3.FORWARD,Vector3.DOWN,town.extent("rc_wall0"))
	town.face("rc_wall1",Vector3(HALF-.02,1.72,-5.25),Vector3.BACK,Vector3.DOWN,town.extent("rc_wall1"))
	town.face("rc_poster1",Vector3(HALF-.02,1.72,-6.45),Vector3.BACK,Vector3.DOWN,town.extent("rc_poster1"))
	town.face("rc_poster0",Vector3(-HALF+.02,1.60,-1.0),Vector3.FORWARD,Vector3.DOWN,town.extent("rc_poster0"))
	# 우윳빛 유리공 등 넷
	for k: Array in [[-1.55,-3.2],[.45,-3.4],[-1.55,-5.6],[.45,-5.8]]:
		var pivot := part(Vector3(k[0],TOP,k[1]),room)
		town.crate("ut_black","ut_black",Vector3(0,-.36,0),.012,0.,false,Vector2(.012,.36))
		town.loose("rc_globe",Vector3(0,-.74,0))
		globes.append(pivot)
		town.stage = room
		town.lamp(Vector3(k[0],TOP-.62,k[1]),"ffd9a2",1.10,4.2,k[0]>0. and k[1]>-4.)

func stairs() -> void:
	var x0 := 1.15
	var w := HALF-x0
	town.face("rc_step",Vector3(x0,.012,LAND),Vector3.RIGHT,Vector3.BACK,Vector2(w,-WALL-LAND))
	for i in 3:
		var y := -.18*i
		town.face("rc_step",Vector3(x0,y+.012,LAND-STEP*i),Vector3.RIGHT,Vector3.DOWN,Vector2(w,.192))
		slab("rc_walnut","rc_walnut",Vector3(x0+w*.5,y-.006,LAND-STEP*i+.0),Vector3(w,.02,.05))
		if i>0:
			town.face("rc_step",Vector3(x0,y+.012,LAND-STEP*i),Vector3.RIGHT,Vector3.BACK,Vector2(w,STEP))
	town.face("rc_step",Vector3(x0,.012,LAND),Vector3.BACK,Vector3.DOWN,Vector2(-WALL-LAND,.56))
	for i in 2:
		town.face("rc_step",Vector3(x0,-.18*(i+1)+.012,LAND-STEP*(i+1)),Vector3.BACK,Vector3.DOWN,Vector2(STEP,.56-.18*(i+1)))
	# 난간
	for k: Array in [[-.35,.0],[LAND,.0],[LAND-STEP*2.,-.36]]:
		slab("ut_black","ut_black",Vector3(x0+.03,k[1],k[0]),Vector3(.03,.86,.03))
	slab("rc_walnut","rc_walnut",Vector3(x0+.03,.85,(LAND-.35)*.5),Vector3(.05,.045,-.35-LAND))
	var way := Vector3(0,-.36,-STEP*2.)
	for x: float in [x0+.005,x0+.055]:
		town.face("rc_walnut",Vector3(x,.895,LAND),way.normalized(),Vector3.DOWN,Vector2(way.length(),.05))
	town.face("rc_walnut",Vector3(x0+.005,.895,LAND),way.normalized(),Vector3.RIGHT,Vector2(way.length(),.05))
	for z: float in [-.62,-.92]:
		slab("ut_black","ut_black",Vector3(x0+.03,.02,z),Vector3(.015,.84,.015))
	town.crate("rc_easel","rc_walnut",Vector3(2.56,.012,-.62),.04,.25)
	town.lamp(Vector3(1.95,1.9,-1.1),"ffd9a2",.55,2.4)

# 음반 상자 한 줄. x 는 등을 맞댄 쪽, way 는 앞이 보는 쪽(±1), z0 에서 안쪽으로 n 칸
func bin_row(x: float,way: float,z0: float,n: int,seed_in: int,spare := -1) -> void:
	const CELL := .345
	const DEEP := .46
	var y := LOW+.60
	var long := CELL*n+.03
	var mid := z0-long*.5
	var cx := x+way*DEEP*.5
	town.crate("rc_walnut","rc_walnut",Vector3(cx,LOW+.10,mid),DEEP,PI*.5,true,Vector2(long,.50))
	town.crate("ut_black","ut_black",Vector3(cx-way*.03,LOW,mid),DEEP-.10,PI*.5,false,Vector2(long-.06,.10))
	town.crate("rc_walnut","rc_walnut",Vector3(x+way*(DEEP-.012),y,mid),.024,PI*.5,true,Vector2(long,.17))
	town.crate("rc_walnut","rc_walnut",Vector3(x+way*.012,y,mid),.024,PI*.5,true,Vector2(long,.30))
	for i in n+1:
		town.crate("rc_walnut","rc_walnut",Vector3(cx,y,z0-.015-CELL*i),.018,0.,false,Vector2(DEEP,.17))
	var right := Vector3(0,0,-way)
	for i in n:
		var z := z0-.015-CELL*(i+.5)
		var count := 9+(i*5+seed_in)%4
		for k in count:
			if i==spare and k>=count-5:
				continue
			var d := .05+.034*k
			sleeve(Vector3(x+way*d,y+.005*((k*7+i)%3),z+.004*((k*5+i*3)%5-2)),right,.20,(k*11+i*5+seed_in)%32)
		if i%2==0:
			var s := Vector2(.1875,.094)
			town.face("rc_tab",Vector3(x+way*(.05+.034*(3+i%3)),y+.40,z-right.z*.02)-right*s.x*.5,right,Vector3.DOWN,s,Vector2(.03125+.34375*((i/2+seed_in)%8),0))

func crates() -> void:
	bin_row(-HALF+.02,1.,-2.5,11,3)
	bin_row(-1.02,-1.,-3.0,7,9)
	bin_row(-1.02,1.,-3.0,7,14)
	bin_row(.92,-1.,-3.0,7,21)
	bin_row(.92,1.,-3.0,7,6,3)
	for x: float in [-1.02,.92]:       # 등을 맞댄 줄 가운데에 세운 칸막이 위 재킷
		for i in 3:
			sleeve(Vector3(x+.02,LOW+.92,-3.35-i*.82),Vector3(0,0,-1),.10,int(absf(x)*9.)+i*5)
			sleeve(Vector3(x-.02,LOW+.92,-3.35-i*.82),Vector3(0,0,1),.10,int(absf(x)*7.)+i*9)
	# 손님이 지금 넘기고 있는 다섯 장
	for i in 5:
		var node := part(Vector3(.92+.27+.034*i,LOW+.60,DIG.z),room)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		sleeve(Vector3.ZERO,Vector3(0,0,-1),0.,(i*9+5)%32,tool)
		var card := MeshInstance3D.new()
		card.mesh = tool.commit()
		card.material_override = town.skin("rc_covers")
		node.add_child(card)
		loose_ones.append(node)
	town.stage = room
	town.actor("digger_dig",DIG,-PI*.5,0.)
	town.actor("perser_study",Vector3(-1.86,LOW,-5.35),.5,.2)
	town.crate("rc_cheap","rc_walnut",Vector3(-.05,LOW,-5.95),.42)

# 창 밑의 계산대. 주인은 창을 등지고 서서 방을 본다.
func counter() -> void:
	const X := -.55
	const Z := -1.50
	town.crate("rc_walnut","rc_walnut",Vector3(X,LOW,Z),.52,PI,true,Vector2(2.5,.92))
	slab("rc_walnut","rc_walnut",Vector3(X,LOW+.92,Z),Vector3(2.6,.04,.60))
	var y := LOW+.96
	for i in 5:
		sleeve(Vector3(X-1.0+i*.36,LOW+.36,Z-.275),Vector3.LEFT,.04,i*6+2)
	slab("rc_walnut","rc_walnut",Vector3(X,LOW+.33,Z-.29),Vector3(2.4,.03,.06))
	# 턴테이블. 판이 돌고 바늘이 조금씩 안으로 간다.
	slab("rc_walnut","rc_walnut",Vector3(X+.62,y,Z),Vector3(.48,.09,.38))
	town.face("rc_deck",Vector3(X+.86,y+.092,Z+.19),Vector3.LEFT,Vector3.FORWARD,Vector2(.48,.38),Vector2.ZERO,null,Vector2i.ONE,true)
	platter = part(Vector3(X+.66,y+.115,Z),room)
	var d: MeshInstance3D = town.loose("rc_disc0",Vector3(0,0,.156),false)
	d.rotation.x = -PI*.5
	arm = part(Vector3(X+.44,y+.14,Z+.13),room)
	town.crate("metal","metal",Vector3(0,0,-.11),.22,0.,false,Vector2(.012,.012))
	town.stage = room
	slab("metal","metal",Vector3(X+.44,y+.09,Z+.13),Vector3(.035,.055,.035))
	town.crate("rc_amp","rc_walnut",Vector3(X-.12,y,Z+.02),.32,PI)
	town.crate("rc_till","rc_walnut",Vector3(X-.92,y,Z+.02),.34,PI)
	town.loose("rc_note",Vector3(X-.45,y,Z-.12))
	town.actor("keeper_polish",Vector3(X+.52,LOW,Z+.66),PI,0.)
	town.lamp(Vector3(X+.1,1.75,Z-.35),"ffd9a2",.62,2.6)

# 안쪽: 스피커 한 쌍과 헤드폰으로 들어 보는 자리
func corner() -> void:
	const Z := BACK+.30
	slab("rc_walnut","rc_walnut",Vector3(1.55,LOW,Z),Vector3(1.9,.74,.50))
	var y := LOW+.74
	for x: float in [1.0,2.1]:
		town.face("rc_deck",Vector3(x-.24,y+.012,Z-.18),Vector3.RIGHT,Vector3.BACK,town.extent("rc_deck"))
		town.loose("rc_phones",Vector3(x+.38,y,Z-.05)).scale = Vector3.ONE*.62
		town.loose("rc_stool",Vector3(x,LOW,Z+.62))
	town.actor("hearer_tune",Vector3(1.0,LOW,Z+.62),PI,.3)
	for x: float in [-2.45,-.35]:
		town.crate("rc_speaker","rc_walnut",Vector3(x,LOW+.34,Z),.34)
		slab("ut_black","ut_black",Vector3(x,LOW,Z),Vector3(.44,.34,.34))
	slab("rc_walnut","rc_walnut",Vector3(-1.4,LOW,Z-.02),Vector3(1.3,.60,.40))
	town.crate("rc_amp","rc_walnut",Vector3(-1.4,LOW+.60,Z),.30)
	town.face("rc_wall1",Vector3(-2.47,1.62,BACK+.02),Vector3.RIGHT,Vector3.DOWN,Vector2(2.17,.84))
	town.face("rc_wall0",Vector3(.42,1.66,BACK+.02),Vector3.RIGHT,Vector3.DOWN,Vector2(2.17,.84))

# ---- 문: 안으로 열리는 유리문
func entrance() -> void:
	door = part(Vector3(HOLE[1]-.01,0,-WALL*.5),self)
	town.bins = {}
	var s: Vector2 = town.extent("rc_door")
	for z: float in [-.02,.02]:
		town.face("rc_door",Vector3(0,s.y,z),Vector3.LEFT,Vector3.DOWN,Vector2(.98,s.y),Vector2.ZERO,null,Vector2i.ONE,true)
	town.face("rc_walnut",Vector3(-.98,s.y,-.02),Vector3.BACK,Vector3.DOWN,Vector2(.04,s.y))
	town.pack()
	for node in door.get_children():
		node.layers = 4|ROOM
		node.set_instance_shader_parameter("fold",Vector4(0,0,1.2,-2.))
	glass(Vector3(-.49,1.26,0),Vector2(.74,1.44),door,.4)
	tag = part(Vector3(-.49,1.72,.03),door)
	var sign_: MeshInstance3D = town.loose("rc_open",Vector3(0,-.28,0),false)
	sign_.layers = 4|ROOM
	var other: MeshInstance3D = town.loose("rc_shut",Vector3(0,-.28,-.012),false)      # 뒤집으면 준비 중
	other.rotation.y = PI
	other.layers = 4|ROOM

# ---- 걷는 자리
func covers(p: Vector3) -> bool:
	return near and p.z<.55 and p.z>BACK and absf(p.x)<3. and p.y<3.

func stand(p: Vector3) -> float:
	if p.z>LAND:
		return 0.
	return clampf((p.z-LAND)/(STEP*3.),-1.,0.)*-LOW

func allows(p: Vector3) -> bool:
	if p.z>-.05-WALL:
		return absf(p.x-1.85)<.26 and (gap>.8 or p.z>.25) or p.z>.5
	if p.z>LAND-STEP*2.-.25:      # 층계참과 계단
		return p.x>1.42 and p.x<2.35 and (gap>.8 or p.z<-1.)
	if p.z>-2.78:                 # 계산대 앞을 가로지르는 통로
		return p.x>-2.0 and p.x<2.4
	if p.z>-5.62:                 # 상자 사이
		return absf(p.x+.05)<.26 or p.x>1.62 and p.x<2.4 and p.z>-3.6 or absf(p.x+1.93)<.2 and p.z>-4.6
	return p.z>-5.75 and absf(p.x+.05)<.4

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
		wanted = p.z<(1.1 if not wanted else 1.5) and p.z>-1.9 and absf(p.x-1.85)<.8
	gap = move_toward(gap,1. if wanted else 0.,delta/1.15)
	settle()
	var now: float = floorf(town.clock*15.)/15.
	platter.rotation.y = -town.clock*3.49        # 1분에 33과 3분의 1바퀴
	arm.rotation.y = .34+.10*fposmod(town.clock/150.,1.)+.004*sin(now*3.5)
	tag.rotation.z = .06*sin(gap*PI)*sin(now*15.)
	for i in globes.size():
		globes[i].rotation.z = .008*sin(now*.7+i*1.3)
	# 손끝이 닿은 순간에 한 장씩 앞으로 넘어가고, 끝나면 한꺼번에 되돌아온다(digger_dig 는 40칸을 1초에 8칸).
	var t := fposmod(town.clock*8./40.,1.)
	for i in 5:
		var fall := smoothstep(0.,1.,clampf((t-DIPS[i])/.10,0.,1.))*(1.-smoothstep(.72,.84,t))
		loose_ones[4-i].rotation.z = lerpf(.20,-.30,fall)

func settle() -> void:
	door.rotation.y = 1.5*smoothstep(0.,1.,smoothstep(.08,1.,gap))
