extends "res://pixel/Shop.gd"
## 붕어빵집 たいやき みなと. 길가에는 지붕 낮은 굽는 칸만 나와 있고, 그 옆 좁은 마당 끝에 먹고 가는 방이 있다.
## 꾸밈은 한 마리씩 굽는 옛 붕어빵집 그대로다: 무쇠 틀과 가스불, 팥 솥, 식힘망, 안쪽의 둥근 의자와 무쇠 난로.
## 굽는 칸은 길에서 다 보인다. 방은 김 서린 미닫이에 불빛으로만 비치다가 문을 밀면 보인다. 물건은 하나도 움직이지 않는다.
## 이 노드의 +z 가 거리, +x 가 골목 쪽이다.
const LOT := [-20.6,-16.1,-1]
const FLANK := -16.1
const WALK := [Vector2(-17.6,-1.6),Vector2(-17.6,-3.),Vector2(-17.6,-4.6),Vector2(-17.62,-5.8),Vector2(-17.65,-7.9),Vector2(-17.62,-5.6),Vector2(-17.6,-3.),Vector2(-20.,-1.)]
const FILM := {"clock":18.,"take":[[0.,Vector3(-23.6,1.6,1.4),Vector3(-19.2,2.1,-3.6)],[3.6,Vector3(-21.,1.6,-.4),Vector3(-19.2,1.7,-3.8)],[6.4,Vector3(-19.45,1.6,-1.75),Vector3(-19.5,1.2,-3.9)],[11.,Vector3(-19.2,1.6,-1.8),Vector3(-19.1,1.15,-3.9)],[13.6,Vector3(-17.7,1.6,-2.1),Vector3(-17.5,1.6,-5.)],[15.6,Vector3(-17.6,1.6,-3.2),Vector3(-18.4,1.2,-4.3)],[17.8,Vector3(-17.6,1.6,-4.0),Vector3(-17.6,1.5,-7.)],[20.,Vector3(-17.62,1.6,-5.3),Vector3(-17.9,1.4,-8.6)],[22.6,Vector3(-17.7,1.6,-6.3),Vector3(-18.4,1.25,-8.8)],[25.4,Vector3(-17.8,1.6,-7.3),Vector3(-19.8,1.15,-7.7)],[28.4,Vector3(-17.95,1.6,-7.85),Vector3(-18.25,.95,-8.9)],[31.4,Vector3(-17.95,1.6,-7.95),Vector3(-16.8,1.2,-6.6)],[34.6,Vector3(-18.,1.6,-7.95),Vector3(-18.3,1.35,-5.)],[37.4,Vector3(-18.,1.6,-7.95),Vector3(-18.3,1.35,-5.)]]}
const ROOM := 256
const AMBIENT := 1.7
const FRONT_Z := -2.0625     # 안채 앞면
const BACK := -6.3
const TOP := 2.5625
const HALF := 2.12
const EDGE := -.10           # 굽는 칸의 마당 쪽 끝
const COUNTER := .90
const DOOR_X := .30
const FLIPS := [.04,.26,.48] # own/taiyaki.py 의 FLIPS 와 같다
var room: Node3D
var outer: Node3D
var door: Node3D
var irons: Array[Node3D] = []
var fires: Array[OmniLight3D] = []
var ember: OmniLight3D
var glow_out: OmniLight3D
var cloth: Node3D
var strips: Node3D
var tree: Node3D

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "taiyaki"
	own = true
	deep = -BACK
	position = at
	name = "taiyaki"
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
	booth()
	yard()
	town.pack()
	town.bins = {}
	room = Node3D.new()
	add_child(room)
	town.stage = room
	town.lamp_layers = ROOM
	walls()
	seats()
	hearth()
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

# 스스로 움직이는 부품. 다 만들면 town.stage 를 되돌린다.
func part(at: Vector3,parent: Node3D) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	town.stage = node
	return node

func slab(title: String,flank: String,at: Vector3,size_in: Vector3) -> void:
	town.crate(title,flank,at,size_in.z,0.,false,Vector2(size_in.x,size_in.y))

func fog(at: Vector3,size_in: Vector2,thick: float,seed_in: float,parent: Node3D) -> void:
	steam(at,size_in,thick,seed_in,"f0e6d6")
	get_child(get_child_count()-1).reparent(parent,false)

# ---- 안채의 바깥
func building() -> void:
	var s: Vector2 = town.extent("ty_house")
	town.face("ty_house",Vector3(-2.25,s.y,FRONT_Z),Vector3.RIGHT,Vector3.DOWN,s)
	town.face("ty_flank",Vector3(2.25,s.y,FRONT_Z),Vector3.FORWARD,Vector3.DOWN,Vector2(-BACK+FRONT_Z,s.y))
	town.face("ty_roof",Vector3(-2.3,5.36,BACK-.2),Vector3.RIGHT,Vector3(0,.035,1.).normalized(),Vector2(4.75,4.75))
	slab("ty_dark","ty_dark",Vector3(.05,5.36,FRONT_Z+.33),Vector3(4.7,.14,.05))
	# 이웃 건물의 드러난 옆벽
	town.face("lane",Vector3(-2.25,7.,0),Vector3.FORWARD,Vector3.DOWN,Vector2(8.,7.),Vector2(0,-1.))
	# 문틀의 두께
	for x: float in [DOOR_X,2.1]:
		town.face("ty_dark",Vector3(x,1.95,FRONT_Z),Vector3.FORWARD,Vector3.DOWN,Vector2(.12,1.95))
	town.face("ty_dark",Vector3(DOOR_X,1.95,FRONT_Z-.12),Vector3.RIGHT,Vector3.BACK,Vector2(1.8,.12))
	slab("ty_dark","ty_dark",Vector3(1.2,0,FRONT_Z-.05),Vector3(1.8,.035,.14))

# ---- 길가의 굽는 칸
func booth() -> void:
	var w := EDGE+2.25
	var mid := (EDGE-2.25)*.5
	town.face("ty_floor",Vector3(-2.25,.02,FRONT_Z),Vector3.RIGHT,Vector3.BACK,Vector2(w,-FRONT_Z))
	town.face("ty_pale",Vector3(-2.2,2.75,0),Vector3.FORWARD,Vector3.DOWN,Vector2(-FRONT_Z,2.75))
	town.face("ty_shelf",Vector3(-2.18,2.22,-.32),Vector3.FORWARD,Vector3.DOWN,town.extent("ty_shelf"))
	# 타일 붙인 앞과 옆
	town.face("ty_tile",Vector3(-2.25,COUNTER,0),Vector3.RIGHT,Vector3.DOWN,Vector2(w,COUNTER))
	town.face("ty_tile",Vector3(EDGE,COUNTER,0),Vector3.FORWARD,Vector3.DOWN,Vector2(1.55,COUNTER))
	town.face("ty_tile",Vector3(EDGE-.06,COUNTER,-1.55),Vector3.BACK,Vector3.DOWN,Vector2(1.55,COUNTER))
	slab("ty_table","ty_eave",Vector3(mid+.02,COUNTER,.06),Vector3(w+.06,.035,.30))
	slab("ty_table","ty_eave",Vector3(EDGE-.05,COUNTER,-.80),Vector3(.28,.035,1.5))
	for k: Array in [[-2.19,-.03],[EDGE-.04,-.03],[EDGE-.04,-1.56]]:
		slab("ty_dark","ty_dark",Vector3(k[0],0,k[1]),Vector3(.09,2.52,.09))
	slab("ty_dark","ty_dark",Vector3(mid,2.16,-.03),Vector3(w,.12,.08))
	slab("ty_dark","ty_dark",Vector3(EDGE-.04,2.3,-1.03),Vector3(.08,.12,2.0))
	# 낮은 함석지붕
	var slope := Vector3(0,-.50,2.60)
	for k: Array in [["ty_roof",.05],["ty_eave",0.]]:
		town.face(k[0],Vector3(-2.25,2.80+k[1],FRONT_Z),Vector3.RIGHT,slope.normalized(),Vector2(w+.22,slope.length()))
	slab("ty_dark","ty_dark",Vector3(mid+.11,2.28,.54),Vector3(w+.22,.09,.03))
	for x: float in [-2.25,EDGE+.22]:
		town.face("ty_dark",Vector3(x,2.86,FRONT_Z),slope.normalized(),Vector3.DOWN,Vector2(slope.length(),.07))
	for i in 5:
		town.face("ty_fishsign",Vector3(-2.02,3.17,.45+i/96.),Vector3.RIGHT,Vector3.DOWN,town.extent("ty_fishsign")*.76,Vector2.ZERO,null,Vector2i.ONE,true)
	slab("ty_eave","ty_eave",Vector3(EDGE+.19,1.156,.045),Vector3(.42,.924,.028))
	town.face("ty_price",Vector3(EDGE-.02,2.08,.061),Vector3.RIGHT,Vector3.DOWN,Vector2(.42,.924),Vector2.ZERO,null,Vector2i.ONE,true)
	# 화덕: 틀 다섯을 가스불 위에 나란히
	slab("ut_black","ut_black",Vector3(-1.45,.62,-.44),Vector3(1.52,.24,.52))
	slab("ut_black","ut_black",Vector3(-1.45,0,-.44),Vector3(1.40,.62,.46))
	for z: float in [-.60,-.30]:
		var f: MeshInstance3D = town.loose("ty_flame0",Vector3(-1.45,.86,z),false)
		town.frames[f] = [["ty_flame0","ty_flame1","ty_flame2","ty_flame3"],9.]
	for title: String in ["ty_flame1","ty_flame2","ty_flame3"]:
		town.skin(title)
	for z: float in [-.68,-.20]:
		slab("metal","metal",Vector3(-1.45,.945,z),Vector3(1.52,.02,.03))
	for i in 5:
		var pivot := part(Vector3(-2.03+i*.29,.99,-.44),outer)
		iron()
		irons.append(pivot)
	town.stage = outer
	for x: float in [-1.75,-1.1]:
		fires.append(town.lamp(Vector3(x,1.12,-.55),"ff9440",.42,1.8))
	# 식힘망과 봉투
	for k: Array in [[-.14,0.],[-.05,.10]]:
		town.face("ty_rack",Vector3(k[0],COUNTER+.53,-.08-k[1]),Vector3.FORWARD,Vector3.DOWN,Vector2(1.40,.5))
	for k: Array in [[-.68,-.24],[-.58,-.15],[-.66,-.06]]:       # 방금 껍질을 다듬은 것
		town.loose("ty_fish",Vector3(k[0],COUNTER+.035,k[1])).scale = Vector3.ONE*.72
	town.loose("ty_bags",Vector3(-.28,COUNTER+.035,.12)).scale = Vector3.ONE*.62
	town.loose("ty_batter",Vector3(-.80,COUNTER+.03,-.62)).scale = Vector3.ONE*.62
	# 팥 솥과 밀가루
	slab("ty_dark","ty_dark",Vector3(-1.93,0,-1.72),Vector3(.5,.72,.5))
	town.loose("ty_pot",Vector3(-1.93,.72,-1.70))
	fog(Vector3(-1.93,1.2,-1.66),Vector2(.5,.9),.30,5.,outer)
	fog(Vector3(-1.45,1.05,-.36),Vector2(1.3,1.0),.24,11.,outer)
	town.loose("ty_sacks",Vector3(-.48,.02,-1.86))
	town.actor("baker_flip",Vector3(-1.45,.02,-1.10),0.,0.)
	town.actor("wife_trim",Vector3(-.55,.02,-.86),.25,.3)
	for k: Array in [[-1.55,-.72],[-.62,-.28]]:
		town.loose("ty_bulb",Vector3(k[0],1.98,k[1]))
		town.lamp(Vector3(k[0],1.92,k[1]),"ffd9a0",1.05,3.2,k[0]<-1.)
	# 방으로 통하는 짧은 천
	cloth = part(Vector3(-1.2,1.90,FRONT_Z+.03),outer)
	town.loose("ty_noren",Vector3(0,-.625,0),false)
	town.stage = outer

# 한 마리짜리 무쇠 틀. 긴 쪽이 앞뒤이고 손잡이가 굽는 이 쪽으로 나온다.
func iron() -> void:
	var kept: Dictionary = town.bins
	town.bins = {}
	for y: float in [.028,-.028]:
		town.face("ty_iron",Vector3(.12,y,-.25),Vector3.BACK,Vector3.LEFT,Vector2(.5,.24),Vector2.ZERO,null,Vector2i.ONE,true)
	slab("ut_black","ut_black",Vector3(0,-.024,0),Vector3(.24,.048,.5))
	for x: float in [-.03,.03]:
		slab("metal","metal",Vector3(x,-.006,-.33),Vector3(.012,.012,.18))
		slab("ty_eave","ty_eave",Vector3(x,-.012,-.46),Vector3(.024,.024,.14))
	town.pack()
	town.bins = kept

# ---- 마당
func yard() -> void:
	town.face("ty_yard",Vector3(EDGE+.12,.012,FRONT_Z),Vector3.RIGHT,Vector3.BACK,Vector2(2.23,-FRONT_Z))
	town.crate("ty_fence","ty_fence",Vector3(2.22,0,FRONT_Z*.5),.05,PI*.5,true,Vector2(-FRONT_Z,1.625))
	slab("ty_dark","ty_dark",Vector3(2.2,0,-.02),Vector3(.10,1.72,.10))
	town.crate("ty_trunk","ty_trunk",Vector3(1.86,0,-1.42),.13,.4,true,Vector2(.15,1.9))
	tree = part(Vector3(1.86,1.78,-1.42),outer)
	town.loose("ty_tree",Vector3.ZERO)
	town.stage = outer
	town.actor("pupil_nibble",Vector3(1.52,.01,-.62),-1.15,.1)
	glow_out = town.lamp(Vector3(.9,1.5,FRONT_Z+.45),"f8c480",.8,3.4)
	town.lamp(Vector3(-1.1,2.75,1.35),"ffc88a",.9,2.6)
	town.lamp(Vector3(.45,2.0,.75),"ffcf98",.6,2.0)

# ---- 먹고 가는 방
func walls() -> void:
	var z := FRONT_Z-.12
	var long := z-BACK
	town.face("ty_floor",Vector3(-HALF,.02,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(HALF*2.,long))
	town.face("ty_ceil",Vector3(-HALF,TOP,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(HALF*2.,long))
	town.face("ty_jade",Vector3(-HALF,TOP,z),Vector3.FORWARD,Vector3.DOWN,Vector2(long,TOP))
	town.face("ty_jade",Vector3(HALF,TOP,BACK),Vector3.BACK,Vector3.DOWN,Vector2(long,TOP))
	town.face("ty_jade",Vector3(-HALF,TOP,BACK),Vector3.RIGHT,Vector3.DOWN,Vector2(HALF*2.,TOP))
	for k: Array in [[-HALF,HALF,1.95,TOP],[-HALF,-1.6,0.,1.95],[-.8,DOOR_X,0.,1.95]]:
		town.face("ty_jade",Vector3(k[1],k[3],z),Vector3.LEFT,Vector3.DOWN,Vector2(k[1]-k[0],k[3]-k[2]),Vector2(HALF-k[1],TOP-k[3]))
	for d: float in [-3.4,-4.9]:
		slab("ty_dark","ty_dark",Vector3(0,TOP-.13,d),Vector3(HALF*2.,.13,.11))
	town.face("ty_coats",Vector3(.20,1.78,z-.03),Vector3.LEFT,Vector3.DOWN,town.extent("ty_coats")*.86,Vector2.ZERO,null,Vector2i.ONE,true)
	town.crate("ty_clock","ty_dark",Vector3(1.2,2.02,z-.03),.04,PI)
	town.crate("ty_books","ty_dark",Vector3(HALF-.09,.95,-2.85),.16,-PI*.5)
	for x: float in [-1.6,-.8]:
		town.face("ty_dark",Vector3(x,1.95,z-.005),Vector3.LEFT,Vector3.DOWN,Vector2(.06,1.95))
	town.crate("ty_print","ty_dark",Vector3(HALF-.02,1.30,-4.55),.03,-PI*.5)
	strips = part(Vector3(-HALF+.02,2.22,-4.1),room)
	town.loose("ty_strips",Vector3(0,-.75,0),false).rotation.y = PI*.5
	town.stage = room
	town.face("ty_calendar",Vector3(.62,1.95,BACK+.015),Vector3.RIGHT,Vector3.DOWN,town.extent("ty_calendar"))
	town.crate("ty_cupboard","ty_dark",Vector3(-1.32,.02,BACK+.22),.40)
	slab("ty_eave","ty_dark",Vector3(1.62,.02,BACK+.30),Vector3(.72,.72,.46))
	town.loose("ty_ice",Vector3(1.62,.74,BACK+.30))

func bench(at: Vector3) -> void:
	town.face("ty_table",at+Vector3(-.40,.70,-.31),Vector3.RIGHT,Vector3.BACK,town.extent("ty_table"))
	slab("ty_eave","ty_eave",at+Vector3(0,.645,0),Vector3(.8125,.053,.625))
	for x: float in [-.35,.35]:
		for z: float in [-.26,.26]:
			slab("ty_eave","ty_eave",at+Vector3(x,.02,z),Vector3(.05,.63,.05))

func seats() -> void:
	bench(Vector3(-1.15,0,-4.15))
	bench(Vector3(1.62,0,-3.95))
	for k: Array in [[-1.80,-4.15],[-1.1,-3.55],[1.62,-3.28],[1.58,-4.62]]:
		town.loose("ty_stool",Vector3(k[0],.02,k[1]))
	town.actor("elder_warm",Vector3(-1.80,.02,-4.15),PI*.5,0.)
	town.actor("boy_nibble",Vector3(1.62,.02,-3.28),PI,.4)
	town.loose("ty_plate",Vector3(-1.08,.70,-4.2))
	town.loose("ty_plate",Vector3(1.50,.70,-4.0))
	for k: Array in [[-.95,-3.98],[1.84,-3.86]]:
		town.loose("ty_tea",Vector3(k[0],.70,k[1]))
	fog(Vector3(1.84,.84,-3.86),Vector2(.16,.35),.22,31.,room)
	for k: Array in [[-1.05,-4.1],[1.35,-3.9]]:
		town.loose("ty_bulb",Vector3(k[0],1.92,k[1]))
		slab("ut_black","ut_black",Vector3(k[0],2.30,k[1]),Vector3(.01,TOP-2.30,.01))
		town.lamp(Vector3(k[0]*.62,1.80,k[1]),"ffdca4",.95,3.8)

func hearth() -> void:
	const X := .12
	const Z := -5.45
	town.crate("ty_floor","ty_floor",Vector3(X,.02,Z),.86,0.,false,Vector2(.92,.05))
	town.loose("ty_stove",Vector3(X,.06,Z))
	town.loose("ty_kettle",Vector3(X+.06,.93,Z+.02))
	town.loose("ty_flue",Vector3(X-.14,.92,Z-.05))
	fog(Vector3(X+.12,1.22,Z+.05),Vector2(.42,1.0),.34,23.,room)
	ember = town.lamp(Vector3(X,.55,Z+.55),"ff8a3c",.9,3.0,true)
	town.lamp(Vector3(X,1.9,Z+.2),"ffdca4",.7,3.2)

# ---- 김 서린 미닫이. 왼짝이 오른짝 뒤로 미끄러진다.
func entrance() -> void:
	var s: Vector2 = town.extent("ty_door")
	for i in 2:
		var leaf_ := part(Vector3(DOOR_X+i*(1.8-s.x),0,FRONT_Z-(.085 if i==0 else .035)),self)
		town.bins = {}
		for z: float in [-.015,.015]:
			town.face("ty_door",Vector3(0,s.y,z),Vector3.RIGHT,Vector3.DOWN,s)
		for x: float in [0.,s.x]:
			town.face("ty_dark",Vector3(x,s.y,.015),Vector3.FORWARD,Vector3.DOWN,Vector2(.03,s.y))
		town.pack()
		for node in leaf_.get_children():
			node.layers = 4|ROOM
			node.set_instance_shader_parameter("fold",Vector4(0,0,1.1,-2.))
		for z: float in [-.004,.004]:
			var glass := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(s.x-.12,1.32)
			glass.mesh = quad
			var mat := ShaderMaterial.new()
			mat.shader = load("res://pixel/pane.gdshader")
			mat.set_shader_parameter("size",quad.size)
			mat.set_shader_parameter("tint",Color("e8c794"))
			glass.material_override = mat
			glass.position = Vector3(s.x*.5,s.y-.74,z)
			glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			leaf_.add_child(glass)
			glass.set_instance_shader_parameter("shift",i*.61+z*40.)
			glass.set_instance_shader_parameter("mist",1.8)
		if i==0:
			door = leaf_

# ---- 걷는 자리
func covers(p: Vector3) -> bool:
	return near and p.z<.5 and p.z>BACK and absf(p.x)<2.25 and p.y<3.

func stand(_p: Vector3) -> float: return 0.

func allows(p: Vector3) -> bool:
	if p.z>.36:
		return true
	if p.z>-.05:
		return p.x>EDGE+.62 and p.x<1.9
	if p.z>FRONT_Z+.28:      # 마당
		return p.x>EDGE+.45 and p.x<(1.2 if p.z>-1.1 else 1.45)
	if p.z>FRONT_Z-.40:      # 문지방
		return gap>.8 and p.x>DOOR_X+.24 and p.x<DOOR_X+.66
	if p.z>-3.0:
		return p.x>-.6 and p.x<1.7
	return p.z>-4.75 and p.x>-.42 and p.x<.98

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
		wanted = p.z<(-.62 if not wanted else -.30) and p.z>BACK and p.x>-.7 and p.x<2.2
	gap = move_toward(gap,1. if wanted else 0.,delta/1.0)
	settle()
	var now: float = floorf(town.clock*15.)/15.
	# 가운데 세 틀은 굽는 이가 손댄 순간에 뒤집힌다(baker_flip 은 40칸을 1초에 10칸).
	var turn_: float = town.clock*10./40.
	var phase := fposmod(turn_,1.)
	for i in 3:
		var u := smoothstep(0.,1.,clampf((phase-FLIPS[i])/.13,0.,1.))
		irons[i+1].rotation.z = -PI*(floorf(turn_)+u)
		irons[i+1].position.y = .99+.10*sin(u*PI)
	for i in fires.size():
		fires[i].light_energy = .42+.05*sin(now*9.+i*2.)+.03*sin(now*23.+i)
	ember.light_energy = .9+.12*sin(now*3.1)+.08*sin(now*7.7)
	cloth.rotation.x = .05*sin(now*1.2)+.03*sin(now*2.9)
	strips.rotation.z = .012*sin(now*1.1)+.03*sin(gap*PI)*sin(now*9.)
	tree.rotation.z = .012*sin(now*.8)+.006*sin(now*2.3)

func settle() -> void:
	var e := ease_door(gap)
	door.position.x = DOOR_X+.85*e
	glow_out.light_energy = lerpf(.8,1.3,e)
