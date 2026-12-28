extends "res://pixel/Shop.gd"
## 오뎅집 おでん 夜汐. 흰 회벽 곳간을 고쳐 쓰는 집이라 벽이 두껍고 지붕이 뾰족하며, 안은 서까래까지 트여 있다.
## 꾸밈은 오래된 오뎅집 그대로다: ㄱ자 카운터와 구리 냄비, 됫병 선반, 벽의 나무 차림패, 안쪽 다다미와 고타쓰.
## 문은 가는 나무 살을 촘촘히 세운 살창이다. 비스듬히 지나갈 때는 살이 겹쳐 막히고, 마주 서면 틈이 트여 안이 보인다.
## 빛은 냄비 위에 낮게 매단 등 하나가 이끈다. 물건은 하나도 움직이지 않는다.
## 이 노드의 +z 가 거리, +x 가 서쪽이다.
const LOT := [4.4,8.9,1]
const WALK := [Vector2(5.57,2.2),Vector2(5.57,3.6),Vector2(5.57,4.4),Vector2(5.5,5.4),Vector2(5.5,8.4),Vector2(5.5,5.2),Vector2(5.57,3.6),Vector2(5.4,1.6),Vector2(2.6,1.)]
const FILM := {"clock":20.,"take":[[0.,Vector3(1.2,1.6,-1.),Vector3(6.6,3.1,4.2)],[3.8,Vector3(4.2,1.6,.4),Vector3(6.7,2.3,4.4)],[6.4,Vector3(5.5,1.6,2.),Vector3(6.2,1.55,5.)],[8.6,Vector3(5.57,1.6,3.),Vector3(5.8,1.5,7.)],[11.,Vector3(5.57,1.6,4.5),Vector3(6.7,1.5,7.6)],[13.4,Vector3(5.55,1.6,5.2),Vector3(7.1,2.9,7.7)],[16.2,Vector3(5.5,1.6,5.6),Vector3(7.4,1.15,7.)],[20.6,Vector3(5.45,1.6,6.3),Vector3(7.45,1.1,7.1)],[24.4,Vector3(5.4,1.6,7.),Vector3(6.6,1.1,7.2)],[27.4,Vector3(5.35,1.6,7.7),Vector3(5.75,.95,10.)],[30.4,Vector3(5.4,1.6,8.2),Vector3(5.8,.9,10.1)],[33.4,Vector3(5.4,1.6,8.4),Vector3(7.3,1.2,7.6)],[36.6,Vector3(5.35,1.6,8.45),Vector3(6.3,1.35,5.4)],[39.4,Vector3(5.35,1.6,8.45),Vector3(6.3,1.35,5.4)]]}
const ROOM := 512
const AMBIENT := 1.15
const WALL := .34            # 회벽의 두께
const HALF := 1.95
const BACK := -6.3
const EAVE := 4.45
const RIDGE := 6.2
const HOLE := [.62,1.54,2.0] # 문구멍: 왼쪽, 오른쪽, 높이
const PANE := [-1.75,-.5,1.05,1.85]
const POT := Vector3(-.85,.93,-2.74)
const TOP := .88             # 카운터 높이
var room: Node3D
var outer: Node3D
var door: Node3D
var lantern: Node3D
var shade: Node3D
var pot_light: OmniLight3D
var broth: OmniLight3D

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "oden"
	own = true
	deep = -BACK
	position = at
	rotation.y = PI
	name = "oden"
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
	counter()
	kitchen()
	zashiki()
	town.pack()
	paint(room)
	entrance()
	town.stage = self
	curtain("od_noren",1.0625,.50,1.985,4)
	cloths[0].position = Vector3((HOLE[0]+HOLE[1])*.5,0,.05)
	for node in get_children():
		if node.position==Vector3.ZERO and node is MeshInstance3D and node!=cloths[0]:
			node.position = cloths[0].position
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

func fog(at: Vector3,size_in: Vector2,thick: float,seed_in: float) -> void:
	steam(at,size_in,thick,seed_in,"f2ddb8")
	get_child(get_child_count()-1).reparent(room,false)

# ---- 곳간의 바깥
func building() -> void:
	var s: Vector2 = town.extent("od_front")
	town.face("od_front",Vector3(-2.25,s.y,0),Vector3.RIGHT,Vector3.DOWN,s)
	for x: float in [-2.25,2.25]:
		town.face("od_flank",Vector3(x,4.65,0 if x>0. else -8.),Vector3.FORWARD if x>0. else Vector3.BACK,Vector3.DOWN,Vector2(8.,4.65))
		# 이웃집들의 드러난 옆벽
		town.face("lane",Vector3(x,7.,0),Vector3.FORWARD,Vector3.DOWN,Vector2(8.,2.6),Vector2(0,-1.))
	for way: float in [-1.,1.]:
		var slope := Vector3(way*2.44,-2.114,0)
		town.face("od_tile",Vector3(0,6.72,.42 if way<0. else -8.),Vector3.FORWARD if way<0. else Vector3.BACK,slope.normalized(),Vector2(8.42,slope.length()))
		town.face("od_white",Vector3(0,6.64,.40),slope.normalized(),Vector3.DOWN,Vector2(slope.length(),.10))
		town.face("od_white",Vector3(0,6.60,0),Vector3.BACK,slope.normalized(),Vector2(.40,slope.length()))
	town.crate("od_tile","od_tile",Vector3(0,6.66,-3.8),8.5,0.,false,Vector2(.24,.16))
	# 두꺼운 벽을 파낸 문과 창. 가장자리는 계단처럼 세 번 물러난다.
	for k: Array in [[HOLE[0],HOLE[1],0.,HOLE[2]],PANE]:
		var w: float = k[1]-k[0]
		var h: float = k[3]-k[2]
		town.face("od_white",Vector3(k[0],k[3],0),Vector3.FORWARD,Vector3.DOWN,Vector2(WALL,h))
		town.face("od_white",Vector3(k[1],k[3],-WALL),Vector3.BACK,Vector3.DOWN,Vector2(WALL,h))
		town.face("od_white",Vector3(k[0],k[3],-WALL),Vector3.RIGHT,Vector3.BACK,Vector2(w,WALL))
		town.face("od_black",Vector3(k[0],k[2]+.015,-WALL),Vector3.RIGHT,Vector3.BACK,Vector2(w,WALL))
		for i in 2:
			var o := .07+.07*i
			var t := .075-.035*i
			for x: float in [k[0]-o+.035,k[1]+o-.035]:
				slab("od_white","od_white",Vector3(x,k[2],t*.5),Vector3(.07,h+o,t))
			slab("od_white","od_white",Vector3((k[0]+k[1])*.5,k[3]+o-.07,t*.5),Vector3(w+o*2.,.07,t))
	slab("od_black","od_black",Vector3(-1.125,PANE[2]-.06,.06),Vector3(1.6,.06,.16))
	for i in 14:
		slab("od_black","od_black",Vector3(PANE[0]+.05+i*.0885,PANE[2],-.10),Vector3(.026,.8,.035))
	slab("od_black","od_black",Vector3(-1.125,1.44,-.10),Vector3(1.25,.03,.025))
	# 창살 뒤의 종이에 방의 불빛이 밴다
	town.face("od_paper",Vector3(PANE[0],PANE[3],-.16),Vector3.RIGHT,Vector3.DOWN,Vector2(1.25,.8))
	town.lamp(Vector3(-1.12,1.5,.35),"ffbe78",.55,1.9)
	# 등 하나, 소금 두 무더기
	slab("metal","metal",Vector3(.28,2.32,.14),Vector3(.02,.02,.28))
	lantern = part(Vector3(.28,2.32,.25),outer)
	town.loose("od_chochin",Vector3(0,-.625,0))
	town.stage = outer
	town.lamp(Vector3(.28,1.98,.42),"ffdca6",.55,2.6)
	for x: float in [HOLE[0]-.16,HOLE[1]+.16]:
		town.loose("od_salt",Vector3(x,0,.16))
	town.lamp(Vector3(1.08,1.5,.5),"f6b870",.45,2.4)
	spill = SpotLight3D.new()      # 살창 틈으로 길에 떨어지는 줄무늬 빛
	spill.transform = Transform3D(Basis.IDENTITY,Vector3(1.08,2.2,-2.0)).looking_at(Vector3(1.08,0.,1.5),Vector3.UP)
	spill.spot_range = 7.
	spill.spot_angle = 26.
	spill.light_color = Color("ffc888")
	spill.light_energy = 3.2
	spill.light_cull_mask = 7
	spill.shadow_enabled = true
	spill.shadow_bias = .02
	spill.light_volumetric_fog_energy = .6
	outer.add_child(spill)

# ---- 방
func walls() -> void:
	var z := -WALL
	var long := z-BACK
	town.face("od_floor",Vector3(-HALF,.02,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(HALF*2.,long))
	town.face("od_soot",Vector3(-HALF,4.5,z),Vector3.FORWARD,Vector3.DOWN,Vector2(long,4.5))
	town.face("od_soot",Vector3(HALF,4.5,BACK),Vector3.BACK,Vector3.DOWN,Vector2(long,4.5))
	town.face("od_soot",Vector3(-HALF,RIDGE,BACK),Vector3.RIGHT,Vector3.DOWN,Vector2(HALF*2.,RIDGE-4.5),Vector2(0,.0),null,Vector2i.ONE,true)
	town.face("od_soot",Vector3(-HALF,4.5,BACK),Vector3.RIGHT,Vector3.DOWN,Vector2(HALF*2.,4.5))
	# 문과 창을 비운 앞벽의 안쪽
	for k: Array in [[-HALF,PANE[0],0.,4.5],[PANE[1],HOLE[0],0.,4.5],[HOLE[1],HALF,0.,4.5],[PANE[0],PANE[1],0.,PANE[2]],[PANE[0],PANE[1],PANE[3],4.5],[HOLE[0],HOLE[1],HOLE[2],4.5],[-HALF,HALF,4.5,RIDGE]]:
		town.face("od_soot",Vector3(k[1],k[3],z),Vector3.LEFT,Vector3.DOWN,Vector2(k[1]-k[0],k[3]-k[2]),Vector2(HALF-k[1],maxf(0.,4.5-k[3])))
	# 서까래까지 트인 지붕 밑과 굵은 들보
	for way: float in [-1.,1.]:
		var slope := Vector3(way*(HALF+.05),EAVE-RIDGE-.05,0)
		town.face("od_black",Vector3(0,RIDGE,BACK if way>0. else z),Vector3.BACK if way>0. else Vector3.FORWARD,slope.normalized(),Vector2(long,slope.length()))
		var d := -.8
		while d>BACK:
			town.face("od_beam",Vector3(0,RIDGE-.09,d),slope.normalized(),Vector3.DOWN,Vector2(slope.length(),.09))
			town.face("od_beam",Vector3(0,RIDGE-.13,d-.08),slope.normalized(),Vector3.BACK,Vector2(slope.length(),.08))
			d -= .62
	for d: float in [-1.5,-3.0,-4.6]:
		slab("od_beam","od_beam",Vector3(0,2.86,d),Vector3(HALF*2.,.26,.22))
		slab("od_beam","od_beam",Vector3(0,3.12,d),Vector3(.16,RIDGE-3.2,.16))
	town.crate("od_beam","od_beam",Vector3(0,3.10,-3.3),.24,PI*.5,false,Vector2(5.8,.22))
	town.face("od_plaques",Vector3(HALF-.02,2.12,-5.45),Vector3.BACK,Vector3.DOWN,town.extent("od_plaques"))
	town.face("od_poster",Vector3(HALF-.02,2.05,-1.62),Vector3.BACK,Vector3.DOWN,town.extent("od_poster"))
	town.lamp(Vector3(1.25,2.3,-2.2),"ffcf94",.80,3.2)
	town.loose("od_brolly",Vector3(1.74,.02,-.62))

# ㄱ자 카운터. 앞쪽 토막은 창을 등지고, 옆쪽 토막은 통로를 등지고 앉는다.
func counter() -> void:
	town.face("od_counter",Vector3(-HALF,TOP,-2.36),Vector3.RIGHT,Vector3.BACK,Vector2(2.11,.4375))
	town.face("od_counter",Vector3(-.28,TOP+.001,-2.36),Vector3.FORWARD,Vector3.RIGHT,Vector2(2.0,.4375))
	town.face("od_counter",Vector3(-HALF,TOP,-1.925),Vector3.RIGHT,Vector3.DOWN,Vector2(2.11,.07))
	town.face("od_counter",Vector3(.16,TOP,-1.925),Vector3.FORWARD,Vector3.DOWN,Vector2(2.435,.07))
	town.face("od_skirt",Vector3(-HALF,TOP-.07,-2.05),Vector3.RIGHT,Vector3.DOWN,Vector2(1.98,TOP-.07))
	town.face("od_skirt",Vector3(.03,TOP-.07,-2.05),Vector3.FORWARD,Vector3.DOWN,Vector2(2.31,TOP-.07))
	town.face("od_skirt",Vector3(-.28,TOP,-4.36),Vector3.RIGHT,Vector3.DOWN,Vector2(.44,TOP))
	town.face("od_skirt",Vector3(-.28,TOP,-4.36),Vector3.BACK,Vector3.DOWN,Vector2(2.0,TOP))
	for k: Array in [[-1.45,-1.62],[-.72,-1.62],[.46,-2.55],[.46,-3.2],[.46,-3.9]]:
		town.loose("od_stool",Vector3(k[0],.02,k[1]))
	town.actor("nurse_blow",Vector3(-1.45,.02,-1.62),PI,0.)
	town.actor("clerk_pour",Vector3(.46,.02,-2.55),-PI*.5,0.)
	town.actor("boss_receive",Vector3(.46,.02,-3.2),-PI*.5,0.)
	for k: Array in [["od_dish",-1.36,-2.06],["od_choko",-1.62,-2.02],["od_dish",.02,-2.70],["od_dish",.0,-3.30],["od_choko",.06,-2.46],["od_sticks",-.02,-2.98],["od_jar",-.14,-2.94],["od_sticks",-.95,-2.12],["od_jar",-1.06,-2.16],["od_tokkuri",-.08,-3.52],["od_tokkuri",-.02,-3.62]]:
		town.loose(k[0],Vector3(k[1],TOP,k[2]))

# 냄비와 술병 선반이 있는 안쪽 자리
func kitchen() -> void:
	var p := POT
	town.crate("od_copper","od_copper",Vector3(p.x,p.y-.36,p.z),.54,0.,false,Vector2(1.0,.36))
	slab("ut_black","ut_black",Vector3(p.x,0,p.z),Vector3(1.06,p.y-.36,.56))
	for title: String in ["od_stew1","od_stew2","od_stew3"]:
		town.skin(title)
	var soup: MeshInstance3D = town.loose("od_stew0",Vector3(p.x,p.y+.004,p.z+.27),false)
	soup.rotation.x = -PI*.5
	soup.scale = Vector3(.89,.86,1.)
	town.frames[soup] = [["od_stew0","od_stew1","od_stew2","od_stew3"],6.]
	town.crate("od_lid","od_lid",Vector3(-1.78,TOP,-2.62),.03,.5,true)
	fog(Vector3(p.x-.1,p.y+.05,p.z+.05),Vector2(1.0,1.3),.34,7.)
	fog(Vector3(p.x+.2,p.y+.05,p.z-.1),Vector2(.8,1.7),.26,19.)
	town.actor("okami_tend",Vector3(p.x,.02,p.z-.64),0.,0.)
	slab("od_skirt","od_skirt",Vector3(-1.72,.02,-3.55),Vector3(.44,.84,1.3))
	town.loose("od_kan",Vector3(-1.66,.86,-3.35))
	fog(Vector3(-1.66,1.12,-3.33),Vector2(.4,.5),.18,41.)
	town.crate("od_sake","od_black",Vector3(-1.13,.02,-4.62),.24)
	town.face("od_soot",Vector3(-HALF,2.86,-4.74),Vector3.RIGHT,Vector3.DOWN,Vector2(1.68,2.86))
	town.face("od_soot",Vector3(-.27,2.86,-4.74),Vector3.LEFT,Vector3.DOWN,Vector2(1.68,2.86))
	slab("od_beam","od_beam",Vector3(-.23,.02,-4.68),Vector3(.13,2.86,.13))
	# 냄비 위에 낮게 매단 등
	shade = part(Vector3(p.x+.05,2.86,p.z+.02),room)
	town.crate("ut_black","ut_black",Vector3(0,-.72,0),.012,0.,false,Vector2(.012,.72))
	town.loose("od_shade",Vector3(0,-1.04,0))
	town.stage = room
	pot_light = town.lamp(Vector3(p.x+.05,1.80,p.z+.04),"ffd394",1.75,4.6,true)
	broth = town.lamp(Vector3(p.x,1.12,p.z+.02),"ff9a3e",.45,1.6)
	town.lamp(Vector3(-1.05,1.9,-4.2),"ffcf94",.42,1.8)

# 안쪽의 한 단 높은 다다미. 고타쓰에 발을 넣은 단골이 꾸벅거린다.
func zashiki() -> void:
	const H := .30
	town.face("od_tatami",Vector3(-.2,H,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(2.15,1.50))
	slab("od_beam","od_beam",Vector3(.875,.02,-4.80),Vector3(2.15,H-.01,.10))
	slab("od_low","od_low",Vector3(.86,H+.36,-5.42),Vector3(.875,.035,.75))
	slab("od_quilt","od_quilt",Vector3(.86,H,-5.42),Vector3(1.06,.36,.92))
	town.face("od_low",Vector3(.4225,H+.397,-5.795),Vector3.RIGHT,Vector3.BACK,Vector2(.875,.75))
	town.actor("gramps_doze",Vector3(.90,H,-5.98),0.,0.)
	town.face("od_scroll",Vector3(1.02,2.12,BACK+.02),Vector3.RIGHT,Vector3.DOWN,town.extent("od_scroll"))
	slab("od_beam","od_beam",Vector3(.25,1.34,BACK+.12),Vector3(.72,.03,.22))
	town.crate("od_radio","od_black",Vector3(.20,1.37,BACK+.13),.15)
	town.loose("od_tokkuri",Vector3(.50,1.37,BACK+.12))
	for x: float in [.0,1.66]:
		slab("od_zabu","od_zabu",Vector3(x,H,-5.45),Vector3(.44,.06,.5))
		town.face("od_zabu",Vector3(x-.22,H+.062,-5.70),Vector3.RIGHT,Vector3.BACK,Vector2(.44,.5))
	town.loose("od_mikan",Vector3(.70,H+.40,-5.40))
	town.loose("od_tokkuri",Vector3(1.08,H+.40,-5.52))
	town.loose("od_choko",Vector3(1.16,H+.40,-5.40))
	town.crate("ut_black","ut_black",Vector3(.9,2.25,-5.4),.012,0.,false,Vector2(.012,1.0))
	town.loose("od_shade",Vector3(.9,1.94,-5.4))
	town.lamp(Vector3(.9,1.88,-5.36),"ffd394",1.25,3.2)

# ---- 살창 미닫이. 살마다 두께가 있어 비스듬히는 막히고 마주 서면 트인다.
func entrance() -> void:
	door = part(Vector3(HOLE[0]-.02,0,-WALL-.04),self)
	town.bins = {}
	const WIDE := .96
	for x: float in [.03,WIDE-.03]:
		slab("od_beam","od_beam",Vector3(x,0,0),Vector3(.06,2.02,.04))
	for k: Array in [[0.,.34],[.98,.04],[1.95,.07]]:
		slab("od_beam","od_beam",Vector3(WIDE*.5,k[0],0),Vector3(WIDE-.12,k[1],.026))
	for i in 17:
		slab("od_black","od_black",Vector3(.085+i*.0494,.34,0),Vector3(.017,1.62,.036))
	slab("od_black","od_black",Vector3(.90,.92,.024),Vector3(.03,.16,.012))
	town.pack()
	for node in door.get_children():
		node.layers = 4|ROOM
		node.set_instance_shader_parameter("fold",Vector4(0,0,1.,-2.))

# ---- 걷는 자리
func covers(p: Vector3) -> bool:
	return near and p.z<.6 and p.z>BACK and absf(p.x)<2.25 and p.y<3.

func stand(_p: Vector3) -> float: return 0.

func allows(p: Vector3) -> bool:
	if p.z>.4:
		return absf(p.x-1.08)<.5 or p.z>.52
	if p.z>-.75:
		return gap>.8 and p.x>HOLE[0]+.20 and p.x<HOLE[1]-.20
	if p.z>-1.25:
		return p.x>-1.5 and p.x<1.5
	return p.z>-4.5 and p.x>.82 and p.x<1.62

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
		wanted = p.z<(1.25 if not wanted else 1.6) and p.z>BACK and (p.z<-WALL or absf(p.x-1.08)<.7)
	gap = move_toward(gap,1. if wanted else 0.,delta/1.05)
	settle()
	# 문 위의 천은 지나가는 어깨에 밀린다.
	var w := exp(-pow(maxf(0.,absf(p.z-.10)-.12)*1.9,2.)) if absf(p.x-1.08)<.7 else 0.
	w = lerpf(cloths[0].get_meta("was",0.),w,clampf(delta*7.,0.,1.))
	cloths[0].set_meta("was",w)
	cloths[0].set_instance_shader_parameter("push",Vector4(at.x,0,clampf(-p.z*4.+.6,-1.,1.),w))
	var now: float = floorf(town.clock*15.)/15.
	lantern.rotation.z = .035*sin(now*1.1)+.015*sin(now*2.9)
	shade.rotation.z = .010*sin(now*.9)+.02*sin(gap*PI)*sin(now*3.)
	broth.light_energy = .45+.06*sin(now*5.3)+.04*sin(now*11.)
	pot_light.light_energy = 1.75+.03*sin(now*2.1)

func settle() -> void:
	door.position.x = HOLE[0]-.02-.93*ease_door(gap)
