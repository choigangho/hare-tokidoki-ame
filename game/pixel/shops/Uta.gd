extends "res://pixel/Shop.gd"
## 음악다방 坂のうた. 뒷골목 동쪽의 검은 목조집(본편 N315) 2층. 아래층은 닫힌 살림집이고, 오른쪽 문간의 나무 계단으로 올라간다.
## 자리는 시험 삼아 잡은 것이다. 방 안은 라멘집 2층에 있던 그대로이고, 겉과 계단(front_, alley)만 새로 지었다.
## 꾸밈은 오래된 음악다방 그대로다: 안벽에 큰 스피커 한 쌍, 왼쪽에 음반장을 등진 카운터, 나머지는 우단 의자와 낮은 탁자.
## 짙은 커튼을 쳐서 어둑하고, 벌어진 틈으로 빛 한 줄기가 든다.
## 문을 열면 빛줄기만 보이고, 걸어 들어간 만큼 눈이 어둠에 익어 방이 떠오른다. 말소리 금지라 대사가 없다.
## 좌표는 이 집의 것이다(+z 골목 쪽, 2층 바닥이 FLOOR). 뒷골목은 큰길보다 낮고 틀어져 있어 SPOT 을 Lanes.gd 의 축으로 돌려 앉힌다.
const ROOM := 16
const SPOT := Vector3(-17.0,-.80,22.7)      # 틀기 전의 뒷골목 좌표
const WALK := [Vector2(-18.60,1.00),Vector2(-19.40,16.00),Vector2(-19.10,19.40),Vector2(-18.92,21.99),Vector2(-19.18,25.19),Vector2(-17.80,25.39),Vector2(-12.95,26.09),Vector2(-12.77,25.01),Vector2(-12.48,22.52),Vector2(-16.49,21.94),Vector2(-12.48,22.52),Vector2(-12.77,25.01),Vector2(-12.95,26.09),Vector2(-17.80,25.39),Vector2(-19.18,25.19),Vector2(-19.10,19.40),Vector2(-19.40,16.00),Vector2(-18.60,1.00)]
# 뒷골목을 내려와 문간의 계단을 올라, 스피커 앞을 지나 창가까지 걸어가 돌아본다
const FILM := {"clock":20.,"take":[[0.,Vector3(-19.2,1.6,9.5),Vector3(-18.6,1.5,16.)],[5.,Vector3(-19.3,1.35,17.6),Vector3(-18.3,1.6,25.)],[8.0,Vector3(-20.13,0.80,24.75),Vector3(-17.37,1.80,24.54)],[10.6,Vector3(-18.89,0.80,25.23),Vector3(-14.04,2.00,25.94)],[12.0,Vector3(-17.50,0.95,25.43),Vector3(-13.05,2.80,26.08)],[17.0,Vector3(-13.44,4.30,26.02),Vector3(-11.99,4.30,25.73)],[18.6,Vector3(-12.94,4.30,26.04),Vector3(-12.45,4.25,23.34)],[20.6,Vector3(-12.92,4.30,25.90),Vector3(-12.45,4.25,23.34)],[23.2,Vector3(-12.68,4.30,24.62),Vector3(-12.72,4.20,21.73)],[26.0,Vector3(-12.68,4.30,23.56),Vector3(-13.35,4.00,21.24)],[29.2,Vector3(-12.69,4.30,22.95),Vector3(-16.66,3.90,21.76)],[32.0,Vector3(-13.36,4.30,22.65),Vector3(-16.98,3.80,22.53)],[35.6,Vector3(-15.31,4.30,22.16),Vector3(-16.56,3.70,23.80)],[38.2,Vector3(-16.39,4.30,21.96),Vector3(-13.72,3.90,20.98)],[41.2,Vector3(-16.75,4.30,22.00),Vector3(-11.29,3.85,23.05)],[46.0,Vector3(-16.80,4.30,22.00),Vector3(-11.29,3.85,23.05)]]}
const FLOOR := 3.5
const TOP := 6.59375
const LEFT := -3.1
const RIGHT := 1.6
const FLANK := 1.75        # 다방과 계단 사이의 벽
const ACROSS := 3.25       # 계단의 바깥벽
const BACK := -6.28        # 스피커가 등진 벽
const FOOT := -.55         # 계단이 시작되는 z
const RISE := .21875
const DOOR_Z := Vector2(-5.5625,-4.65625)
const BOX := Rect2(.82,-4.45,.78,1.55)     # 주인집 계단이 지나는 칸(x, z)
var lane: Node3D
var room: Node3D
var door: Node3D
var sign_: Node3D
var disc: Node3D
var arm: Node3D
var ray: SpotLight3D
var cones: Array[Node3D] = []
var dim: Array = []        # [등, 다 익었을 때의 세기]
var adapt := 0.            # 눈이 어둠에 익은 정도

func open_up(town_in: Control,at: Vector3,turned := PI) -> void:
	town = town_in
	trade = "uta"
	own = true
	deep = 7.4
	wide = .9
	position = at
	rotation.y = turned
	name = "uta"
	town.street.add_child(self)
	var kept: Dictionary = town.bins
	town.bins = {}
	lane = Node3D.new()
	lane.transform = transform
	town.street.add_child(lane)
	town.stage = lane
	town.lamp_layers = 7
	alley()
	front_()
	town.pack()
	town.bins = {}
	room = Node3D.new()
	add_child(room)
	town.stage = room
	town.lamp_layers = ROOM
	walls()
	speakers()
	slit()
	counter()
	seats()
	town.pack()
	paint(room)
	leather()
	town.stage = town.street
	town.lamp_layers = 0
	town.bins = kept
	settle()

func paint(node: Node) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			child.layers = ROOM
			skins.append(child)
		paint(child)

# 어둠에 익은 뒤에야 보이는 옅은 빛
func faint(at: Vector3,tint: String,energy: float,reach: float) -> void:
	dim.append([town.lamp(at,tint,energy,reach),energy])

# ---- 계단. 문짝 없는 문간에서 곧장 2층으로 오르는 좁은 나무 계단
func alley() -> void:
	var w := ACROSS-FLANK
	for i in 16:
		var y := RISE*(i+1)
		var z := FOOT-.25*i
		town.face("mu_beam",Vector3(FLANK,y-.03,z-.015),Vector3.RIGHT,Vector3.DOWN,Vector2(w,RISE-.03),Vector2(i*.37,.1))
		# 디딤판은 발길에 닳아 앞 모서리가 밝다
		town.face("mu_tread",Vector3(FLANK,y,z-.27),Vector3.RIGHT,Vector3.BACK,Vector2(w,.29),Vector2.ZERO,null,Vector2i.ONE,true)
		town.crate("mu_frame","mu_frame",Vector3(FLANK+w*.5,y-.034,z+.008),.025,0.,true,Vector2(w,.034))
	town.face("mu_floor",Vector3(FLANK,FLOOR+.002,-5.75),Vector3.RIGHT,Vector3.BACK,Vector2(w,1.45))
	town.face("al_pave",Vector3(FLANK,.012,FOOT),Vector3.RIGHT,Vector3.BACK,Vector2(w,-FOOT))
	var side := func(at: Vector3,right: Vector3,long: float,high: float) -> void:
		town.face("kt_plaster",at,right,Vector3.DOWN,Vector2(long,high),Vector2(at.z+8.,TOP-at.y))
	side.call(Vector3(FLANK,TOP,0),Vector3.FORWARD,-DOOR_Z.y,TOP)
	side.call(Vector3(FLANK,TOP,DOOR_Z.y),Vector3.FORWARD,DOOR_Z.y-DOOR_Z.x,TOP-FLOOR-2.0625)
	side.call(Vector3(FLANK,TOP,DOOR_Z.x),Vector3.FORWARD,DOOR_Z.x+5.75,TOP-FLOOR)
	side.call(Vector3(ACROSS,TOP,-5.75),Vector3.BACK,5.75,TOP)
	side.call(Vector3(FLANK,TOP,-5.75),Vector3.RIGHT,w,TOP-FLOOR)
	side.call(Vector3(ACROSS,TOP,-.03),Vector3.LEFT,w,TOP-2.3)
	town.face("rm_ceil",Vector3(FLANK,TOP,-5.75),Vector3.RIGHT,Vector3.BACK,Vector2(w,5.75))
	for x: float in [FLANK+.05,ACROSS-.05]:
		town.crate("mu_beam","mu_beam",Vector3(x,FLOOR,-5.69),.1,0.,true,Vector2(.1,TOP-FLOOR))
	# 계단을 따라 오르는 손잡이
	stick(Vector3(ACROSS-.09,RISE+.86,FOOT),Vector3(ACROSS-.09,FLOOR+.86,FOOT-3.75),.05,"mu_frame")
	stick(Vector3(ACROSS-.09,FLOOR+.86,FOOT-3.75),Vector3(ACROSS-.09,FLOOR+.86,-5.6),.05,"mu_frame")
	for i in 5:
		var p := Vector3(ACROSS-.09,RISE+.84,FOOT).lerp(Vector3(ACROSS-.09,FLOOR+.84,FOOT-3.75),.06+i*.22)
		stick(p,p+Vector3(.09,-.05,0),.025,"metal")
	for k: Array in [[2.75,-1.25],[4.05,-2.7]]:
		town.face("ut_bills",Vector3(FLANK+.015,k[0],k[1]),Vector3.FORWARD,Vector3.DOWN,Vector2(1.0625,1.25))
	# 문틀과 그 위의 알전구 하나
	for z: float in [DOOR_Z.x-.05,DOOR_Z.y+.05]:
		town.crate("ut_black","ut_black",Vector3(FLANK-.05,FLOOR,z),.1,0.,false,Vector2(.24,2.16))
	town.crate("ut_black","ut_black",Vector3(FLANK-.05,FLOOR+2.06,-5.11),1.,0.,false,Vector2(.24,.1))
	town.crate("ut_step","ut_step",Vector3(FLANK-.06,FLOOR-.03,-5.11),.92,0.,false,Vector2(.3,.05))
	town.crate("metal","metal",Vector3(FLANK+.14,FLOOR+2.34,-5.11),.16,0.,false,Vector2(.26,.05))
	town.lamp(Vector3(FLANK+.34,FLOOR+2.2,-5.05),"eef0e2",1.0,2.8)
	town.lamp(Vector3(2.5,2.6,-.9),"ffdca8",.6,3.)
	town.loose("plant2",Vector3(2.98,FLOOR,-5.5)).scale = Vector3.ONE*.7

func stick(a: Vector3,b: Vector3,w: float,title: String) -> void:
	town.lanes.bar(title,a,b,w)

# ---- 겉: 흰 가리개를 친 유리 미닫이, 기와 처마, 물결 모양 쇠살을 두른 난간
func front_() -> void:
	town.face("kt_front",Vector3(-3.5,6.90625,0),Vector3.RIGHT,Vector3.DOWN,town.extent("kt_front"))
	var hull = load("res://pixel/Hull.gd").new()
	hull.town = town
	hull.home = lane
	var walls_ := {"x":[-3.5,3.69],"p":[[0.,6.9],[-3.1,8.05],[-6.7,6.72]],"w":"hu_char","base":["hu_conc",.45],"y0":-.6,"s":"LRB"}
	hull.body(walls_)
	hull.body({"x":[-3.5,3.69],"p":[[.55,6.72],[-3.1,8.05],[-6.7,6.72]],"w":"hu_char","y0":6.7,"roof":"hu_tile","s":""})
	for d: Array in [["hu_win","B",-1.6,4.2,.06],["hu_bath","B",1.4,1.7,.05],["hu_vent","B",.2,2.6,.06],["gutter","B",3.4,6.6],["hu_slit","L",-2.6,4.4,.05]]:
		hull.hang(d,{"v":[walls_]})
	for i in 10:      # 큰 지붕의 서까래
		town.crate("mu_beam","mu_beam",Vector3(-3.35+i*.765,6.62,.26),.52,0.,true,Vector2(.08,.10))
	# 기와를 얹은 아래 처마
	var y := 3.02
	var slope := Vector3(0,-.30,.80)
	town.face("rm_tile",Vector3(-3.56,y,0),Vector3.RIGHT,slope.normalized(),Vector2(7.32,slope.length()))
	town.face("rm_tile_end",slope+Vector3(-3.56,y+.05,.01),Vector3.RIGHT,Vector3.DOWN,Vector2(7.32,.156))
	town.face("rm_eave",Vector3(-3.56,y-.1,0),Vector3.RIGHT,slope.normalized(),Vector2(7.32,slope.length()))
	for x: float in [-3.42,-.05,1.74,3.60]:
		stick(Vector3(x,2.30,.01),Vector3(x,2.62,.66),.06,"mu_beam")
		stick(Vector3(x,2.86,.0),Vector3(x,2.62,.72),.07,"mu_beam")
	# 난간. 세로살은 가운데가 불룩하게 휘었다
	var a := -3.2
	var b := 1.62
	var out := .62
	var f := 3.34
	town.crate("mu_beam","mu_beam",Vector3((a+b)*.5,f,out*.5),out,0.,true,Vector2(b-a,.07))
	for h: float in [.12,.92]:
		stick(Vector3(a,f+h,out-.03),Vector3(b,f+h,out-.03),.045,"kt_iron")
		for x: float in [a,b]:
			stick(Vector3(x,f+h,0),Vector3(x,f+h,out-.03),.045,"kt_iron")
	for i in 4:
		var x := lerpf(a,b,i/3.)
		stick(Vector3(x,f,out-.03),Vector3(x,f+.96,out-.03),.05,"kt_iron")
	for i in 37:
		if i%12==0:
			continue
		var x := lerpf(a,b,i/36.)
		var last := Vector3(x,f+.12,out-.03)
		for k in range(1,6):
			var t := k/5.
			var p := Vector3(x+.028*sin(t*TAU),f+.12+.80*t,out-.03+.075*sin(minf(t*1.5,1.)*PI))
			stick(last,p,.02,"kt_iron")
			last = p
	for z: float in [.16,.32,.48]:
		for x: float in [a,b]:
			stick(Vector3(x,f+.12,z),Vector3(x,f+.92,z),.02,"kt_iron")
	town.crate("aircon","metal",Vector3(.62,f+.08,.26),.30,0.)
	town.loose("plant1",Vector3(-2.7,f+.07,.34)).scale = Vector3.ONE*.6
	town.loose("plant0",Vector3(-1.9,f+.07,.36)).scale = Vector3.ONE*.55
	# 문간 옆: 짐수레 바퀴와 화분
	var wheel: MeshInstance3D = town.loose("kt_wheel",Vector3(.72,.0,.20),false)
	wheel.rotation.x = -.20
	town.loose("plant0",Vector3(1.38,0,.30)).scale = Vector3.ONE*.9
	town.loose("plant2",Vector3(-3.1,0,.28)).scale = Vector3.ONE*.8
	# 처마 밑에 매단 간판. 골목을 걸어오는 쪽을 보고 천천히 흔들린다
	stick(Vector3(1.74,2.52,0),Vector3(1.74,2.52,.68),.03,"metal")
	sign_ = Node3D.new()
	sign_.position = Vector3(1.74,2.51,.36)
	lane.add_child(sign_)
	town.stage = sign_
	for z: float in [-.012,.012]:
		var plate: MeshInstance3D = town.loose("ut_sign",Vector3(0,-.70,z),false)
		plate.scale = Vector3.ONE*.78
		plate.rotation.y = 0. if z>0. else PI
	town.stage = lane
	town.lamp(Vector3(1.9,2.2,.8),"ffcf90",.9,3.2)
	town.lamp(Vector3(-1.2,2.1,.9),"ffd8a0",.35,3.)
	town.lamp(Vector3(-.8,4.9,1.5),"ffcfa0",.55,3.4)

# ---- 문: 솜을 넣고 가죽을 댄 방음문. 안쪽으로 무겁게 열린다.
func leather() -> void:
	door = Node3D.new()
	door.position = Vector3(FLANK-.06,FLOOR,DOOR_Z.x)
	add_child(door)
	town.stage = door
	town.bins = {}
	var w := DOOR_Z.y-DOOR_Z.x
	town.face("ut_door",Vector3(.04,2.0625,w),Vector3.FORWARD,Vector3.DOWN,Vector2(w,2.0625))
	town.face("ut_door",Vector3(-.04,2.0625,w),Vector3.FORWARD,Vector3.DOWN,Vector2(w,2.0625))
	town.face("ut_black",Vector3(-.04,2.0625,w),Vector3.RIGHT,Vector3.DOWN,Vector2(.08,2.0625))
	town.pack()
	for node in door.get_children():
		node.layers = 4|ROOM

# ---- 방
func wall(at: Vector3,right: Vector3,w: float,h := TOP-FLOOR,slide := 0.) -> void:
	town.face("ut_wall",at,right,Vector3.DOWN,Vector2(w,h),Vector2(slide,TOP-at.y))

func walls() -> void:
	town.face("ut_carpet",Vector3(LEFT,FLOOR,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(RIGHT-LEFT,-BACK))
	town.face("ut_ceil",Vector3(LEFT,TOP,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(RIGHT-LEFT,-BACK))
	wall(Vector3(LEFT,TOP,0),Vector3.FORWARD,-BACK)
	wall(Vector3(RIGHT,TOP,DOOR_Z.y),Vector3.BACK,-DOOR_Z.y)
	wall(Vector3(RIGHT,TOP,BACK),Vector3.BACK,DOOR_Z.x-BACK)
	wall(Vector3(RIGHT,TOP,DOOR_Z.x),Vector3.BACK,DOOR_Z.y-DOOR_Z.x,TOP-FLOOR-2.0625)
	town.face("ut_front",Vector3(RIGHT,TOP,-.08),Vector3.LEFT,Vector3.DOWN,Vector2(RIGHT-LEFT,TOP-FLOOR))
	wall(Vector3(LEFT,TOP,BACK),Vector3.RIGHT,RIGHT-LEFT)
	for k: Array in [["ut_frame0",-.33,1.62],["ut_frame1",-1.25,1.72],["ut_frame3",.72,1.72]]:
		picture_(k[0],Vector3(k[1],FLOOR+k[2],BACK+.03),0.)
	for k: Array in [["ut_frame2",-.75,1.5],["ut_frame0",-1.55,1.42],["ut_frame1",-2.35,1.55]]:
		picture_(k[0],Vector3(RIGHT-.03,FLOOR+k[2],k[1]),-PI*.5)
	picture_("ut_frame3",Vector3(BOX.position.x-.03,FLOOR+1.45,-3.7),-PI*.5)
	# 주인집 계단이 지나는 칸. 벽으로 막혀 있고 외투를 건다.
	wall(Vector3(BOX.position.x,TOP,BOX.end.y),Vector3.FORWARD,BOX.size.y)
	wall(Vector3(RIGHT,TOP,BOX.position.y),Vector3.LEFT,BOX.size.x)
	wall(Vector3(BOX.position.x,TOP,BOX.end.y),Vector3.RIGHT,BOX.size.x)
	town.loose("ut_coats",Vector3(1.2,FLOOR+.75,BOX.position.y-.03),false).rotation.y = PI
	faint(Vector3(-1.,TOP-.5,-3.),"b4cdbb",1.25,5.6)
	faint(Vector3(.9,FLOOR+1.7,-5.2),"c3cdbd",.55,2.8)

func picture_(title: String,at: Vector3,turned: float) -> void:
	town.crate(title,"ut_black",at,.03,turned)

# 큰 스피커 한 쌍과 그 사이의 낮은 장. 앰프와 지금 걸린 음반의 표지를 올려 둔다.
func speakers() -> void:
	for x: float in [-1.32,.66]:
		town.crate("ut_black","ut_black",Vector3(x,FLOOR,BACK+.36),.5,0.,false,Vector2(.9,.12))
		town.crate("ut_speaker","ut_wood",Vector3(x,FLOOR+.12,BACK+.36),.56)
		var cone := Node3D.new()
		cone.position = Vector3(x,FLOOR+.12+.606,BACK+.648)
		room.add_child(cone)
		town.stage = cone
		town.loose("ut_cone",Vector3(0,-.3125,0),false)
		town.stage = room
		cones.append(cone)
	town.crate("ut_wood","ut_wood",Vector3(-.33,FLOOR,BACK+.3),.44,0.,false,Vector2(.94,.62))
	town.crate("ut_amp","ut_black",Vector3(-.33,FLOOR+.62,BACK+.32),.32)
	town.crate("ut_now","ut_black",Vector3(-.33,FLOOR+.94,BACK+.30),.02)
	faint(Vector3(-.33,FLOOR+1.5,BACK+1.5),"dcdcc6",.62,2.9)

# 커튼 틈과 거기서 안벽까지 뻗는 빛줄기
func slit() -> void:
	var from := Vector3(-1.36,5.05,-.02)
	var to := Vector3(-.42,4.72,BACK)
	var sky: MeshInstance3D = town.loose("ut_sky",Vector3(-1.52,4.,-.03),false)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ray = SpotLight3D.new()
	ray.light_color = Color("ffe6c6")
	ray.light_energy = 5.6
	ray.spot_range = 9.
	ray.spot_angle = 11.
	ray.spot_attenuation = .15
	ray.spot_angle_attenuation = .1
	ray.light_volumetric_fog_energy = 0.
	ray.shadow_enabled = true
	ray.shadow_bias = .04
	ray.light_cull_mask = ROOM
	ray.shadow_caster_mask = ROOM
	ray.light_projector = ImageTexture.create_from_image(town.picture("ut_gobo"))
	ray.transform = Transform3D(Basis.IDENTITY,from+Vector3(0,0,-.12)).looking_at(to,Vector3.UP)
	room.add_child(ray)
	var way := to-from
	for k in 2:
		var quad := QuadMesh.new()
		quad.size = Vector2(way.length(),1.25)
		var node := MeshInstance3D.new()
		node.mesh = quad
		var mat := ShaderMaterial.new()
		mat.shader = load("res://pixel/mote.gdshader")
		mat.set_shader_parameter("size",quad.size)
		mat.set_shader_parameter("seed",k*13.)
		mat.set_shader_parameter("beam",.040)
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position = (from+to)*.5+Vector3((k-.5)*.16,0,0)
		node.rotation.y = atan2(-way.z,way.x)
		room.add_child(node)

# 음반장을 등진 카운터. 주인은 말없이 상판을 닦고, 끝에서 음반이 돈다.
func counter() -> void:
	var z0 := -5.75
	var long := 2.75
	town.crate("ut_wood","ut_wood",Vector3(-2.2,FLOOR,z0+long*.5),long,0.,true,Vector2(.42,.96))
	town.face("ut_wood",Vector3(-1.985,FLOOR+.96,z0+long),Vector3.FORWARD,Vector3.DOWN,Vector2(long,.96))
	town.face("ut_top",Vector3(-2.5,FLOOR+1.,z0-.04),Vector3.BACK,Vector3.RIGHT,Vector2(long+.08,.62))
	town.face("ut_top",Vector3(-1.88,FLOOR+1.,z0+long+.04),Vector3.FORWARD,Vector3.DOWN,Vector2(long+.08,.05))
	town.face("ut_top",Vector3(-2.5,FLOOR+1.,z0+long+.04),Vector3.RIGHT,Vector3.DOWN,Vector2(.62,.05))
	town.face("ut_shelf",Vector3(LEFT+.02,FLOOR+2.75,-2.9),Vector3.FORWARD,Vector3.DOWN,Vector2(3.,1.25))
	town.face("ut_cups",Vector3(LEFT+.05,FLOOR+1.46,-2.9),Vector3.FORWARD,Vector3.DOWN,Vector2(3.,.4375))
	town.face("ut_deck",Vector3(-2.40,FLOOR+1.006,-5.42),Vector3.BACK,Vector3.RIGHT,Vector2(.46875,.375))
	disc = Node3D.new()
	disc.position = Vector3(-2.21,FLOOR+1.022,-5.223)
	room.add_child(disc)
	town.stage = disc
	town.loose("ut_disc",Vector3(0,0,.172),false).rotation.x = -PI*.5
	arm = Node3D.new()
	arm.position = Vector3(-2.07,FLOOR+1.045,-5.01)
	room.add_child(arm)
	town.stage = arm
	town.loose("ut_arm",Vector3(-.13,0,0),false)
	town.stage = room
	var siphon: MeshInstance3D = town.loose("ut_siphon0",Vector3(-2.2,FLOOR+1.005,-3.45))
	town.frames[siphon] = [["ut_siphon0","ut_siphon1","ut_siphon2","ut_siphon3"],9.]
	for z: float in [-3.6,-4.3,-5.0]:
		town.loose("ut_stool",Vector3(-1.55,FLOOR,z))
	town.loose("ut_cup",Vector3(-1.98,FLOOR+1.005,-4.12))
	var card: MeshInstance3D = town.loose("ut_card",Vector3(-1.98,FLOOR+1.005,-4.86),false)
	card.rotation.y = PI*.5
	card.scale = Vector3.ONE*.5
	glim(Vector3(-2.15,FLOOR+1.005,-4.6),.55,1.8)
	town.actor("master_polish",Vector3(-2.72,FLOOR,-4.05),PI*.5,.3)
	town.actor("suit_sip",Vector3(-1.57,FLOOR+.17,-4.3),-PI*.5,.2)

# 젖빛 유리 갓을 씌운 손바닥만 한 등
func glim(at: Vector3,energy: float,reach: float) -> void:
	town.loose("ut_lamp",at)
	town.lamp(at+Vector3(0,.30,0),"edf0dc",energy,reach)

func seats() -> void:
	# 오른쪽 벽의 긴 의자와 마주 놓은 의자 둘, 창가의 두 사람 자리
	piece(Vector3(1.24,FLOOR,-1.55),-PI*.5,2.35)
	for z: float in [-.95,-2.15]:
		low_table(Vector3(.52,FLOOR,z))
		piece(Vector3(-.17,FLOOR,z),PI*.5,.62)
	low_table(Vector3(-2.3,FLOOR,-1.5))
	piece(Vector3(-2.3,FLOOR,-.72),PI,.62)
	piece(Vector3(-2.3,FLOOR,-2.28),0.,.62)
	town.actor("grandpa_listen",Vector3(-2.3,FLOOR,-.76),PI,.4)
	town.actor("reader_page",Vector3(1.2,FLOOR,-2.15),-PI*.5,.1)
	town.actor("coat_listen",Vector3(1.2,FLOOR,-.95),-PI*.5,.0)
	glim(Vector3(.62,FLOOR+.52,-2.32),.42,1.4)
	glim(Vector3(-2.46,FLOOR+.52,-1.62),.36,1.3)
	for at: Vector3 in [Vector3(.6,FLOOR+.52,-.9),Vector3(.5,FLOOR+.52,-2.02),Vector3(-2.2,FLOOR+.52,-1.36)]:
		town.loose("ut_cup",at)
	for at: Vector3 in [Vector3(.59,FLOOR+.66,-.9),Vector3(-2.2,FLOOR+1.32,-3.45)]:
		steam(at,Vector2(.2,.42),.26,31.+at.z,"d9dccf")
		get_child(get_child_count()-1).reparent(room,false)

func low_table(at: Vector3) -> void:
	town.crate("ut_top","ut_wood",at+Vector3(0,.465,0),.62,0.,true,Vector2(.6,.05))
	town.face("ut_top",at+Vector3(-.3,.517,-.31),Vector3.RIGHT,Vector3.BACK,Vector2(.6,.62))
	town.crate("ut_black","ut_black",at,.09,0.,true,Vector2(.09,.47))
	town.crate("ut_black","ut_black",at,.36,0.,true,Vector2(.36,.03))

# 단추로 누빈 우단 의자. w 를 늘리면 긴 의자가 된다. heading 은 앉은 사람이 보는 쪽
func piece(at: Vector3,heading: float,w: float) -> void:
	var node := Node3D.new()
	node.position = at
	node.rotation.y = heading
	room.add_child(node)
	var kept: Dictionary = town.bins
	town.bins = {}
	town.stage = node
	town.crate("ut_velvet","ut_velvet",Vector3(0,.13,.02),.54,0.,true,Vector2(w,.28))
	town.face("ut_velvet",Vector3(-w*.5,.412,-.25),Vector3.RIGHT,Vector3.BACK,Vector2(w,.54))
	town.crate("ut_velvet","ut_velvet",Vector3(0,.28,-.29),.13,0.,true,Vector2(w,.60))
	town.face("ut_velvet",Vector3(-w*.5,.882,-.355),Vector3.RIGHT,Vector3.BACK,Vector2(w,.13))
	for s: float in [-.5,.5]:
		town.crate("ut_wood","ut_wood",Vector3(s*(w+.05),0,-.03),.58,0.,true,Vector2(.05,.56))
	town.pack()
	town.bins = kept
	town.stage = room

# ---- 걷는 자리
func covers(p: Vector3) -> bool:
	return near and p.z>-deep and (p.y>2.4 and p.z<0. and p.x>LEFT and p.x<ACROSS or p.x>1.95 and p.x<ACROSS and p.z<.45)

func stand(p: Vector3) -> float:
	return position.y+(FLOOR if p.x<FLANK+.1 else clampf((FOOT+.12-p.z)/4.,0.,1.)*FLOOR)

func allows(p: Vector3) -> bool:
	if p.x>1.4:
		if p.x>2.05:
			return p.x<2.92 and p.z>-5.45
		return gap>.8 and p.z>-5.34 and p.z<-4.9
	if p.y<3.:
		return false
	if p.z<-4.62:       # 스피커 앞을 가로지르는 통로
		return p.x>-1.2 and p.z>-5.35
	if p.z<-2.75:
		return p.x>-1.2 and p.x<BOX.position.x-.22
	return p.x>-1.6 and p.x<-.68 and p.z<-.6

# ---- 움직임
func tick(delta: float,at: Vector3) -> void:
	var p := to_local(at)
	near = town.in_sight(p)
	visible = near and p.z<1.5 and (p.y>2.2 and p.x<ACROSS+.3)
	if not near:
		return
	if hold>=0.:
		wanted = hold>.5
	else:
		wanted = p.y>4.4 and p.z<-3.3 and p.x>.6 and p.x<ACROSS or gap>.5 and p.y>4.4 and p.x>.2 and p.x<ACROSS and p.z<-4.
	gap = move_toward(gap,1. if wanted else 0.,delta/1.5)
	var step := clampf((1.75-p.x)/2.3,0.,1.) if p.y>3.4 else 0.
	adapt = spread if delta==0. else lerpf(adapt,step,1.-exp(-delta*(1.3 if step>adapt else 3.)))
	spread = adapt
	settle()
	var t := floorf(town.clock*15.)/15.
	sign_.rotation.y = PI*.5+.22*sin(t*.55)+.08*sin(t*1.3)
	disc.rotation.y = -t*3.49      # 1분에 서른세 바퀴
	arm.rotation.y = 2.15+.05*fposmod(t/60.,1.)
	for i in cones.size():
		cones[i].scale = Vector3.ONE*(1.+.012*maxf(0.,sin(t*TAU*1.6+i*.2)))
	ray.light_energy = 5.6*(1.+.05*sin(t*.7)+.03*sin(t*1.9))

func settle() -> void:
	# 무겁게 버티다 천천히 밀리는 문
	door.rotation.y = -1.62*smoothstep(0.,1.,smoothstep(.08,1.,gap))
	var see := smoothstep(0.,1.,adapt)
	for node in skins:
		node.set_instance_shader_parameter("fold",Vector4(0,0,lerpf(.05,2.1,see),-2.))
	for k: Array in dim:
		k[0].light_energy = k[1]*lerpf(.04,1.,see)
