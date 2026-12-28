extends "res://pixel/Shop.gd"
## 음악다방 坂のうた. 라멘집 2층이지만 라멘집과는 이어지지 않고, 콘크리트 집과의 사이 골목 계단으로만 올라간다.
## 꾸밈은 오래된 음악다방 그대로다: 안벽에 큰 스피커 한 쌍, 왼쪽에 음반장을 등진 카운터, 나머지는 우단 의자와 낮은 탁자.
## 짙은 커튼을 쳐서 어둑하고, 벌어진 틈으로 빛 한 줄기가 든다.
## 문을 열면 빛줄기만 보이고, 걸어 들어간 만큼 눈이 어둠에 익어 방이 떠오른다. 말소리 금지라 대사가 없다.
## 좌표는 라멘집과 같다(+z 거리 쪽, 2층 바닥이 FLOOR).
const ROOM := 16
const WALK := [Vector2(-31.,1.),Vector2(-29.9,3.2),Vector2(-29.35,4.6),Vector2(-29.35,8.9),Vector2(-29.3,9.32),Vector2(-28.,9.32),Vector2(-25.68,9.2),Vector2(-25.68,5.1),Vector2(-25.68,9.2),Vector2(-28.,9.32),Vector2(-29.35,9.3),Vector2(-29.35,4.6),Vector2(-30.5,2.),Vector2(-34.,0.)]
const FLOOR := 3.5
const TOP := 6.59375
const LEFT := -3.1
const RIGHT := 1.6
const FLANK := 1.75        # 라멘집 옆벽
const ACROSS := 3.25       # 맞은편 콘크리트 벽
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

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "uta"
	own = true
	deep = 7.4
	wide = .9
	position = at
	rotation.y = PI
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

# ---- 골목
func alley() -> void:
	var w := ACROSS-FLANK-.02
	for i in 16:
		var y := RISE*(i+1)
		var z := FOOT-.25*i
		town.face("ut_step",Vector3(FLANK+.01,y,z-.25),Vector3.RIGHT,Vector3.BACK,Vector2(w,.25))
		town.face("ut_step",Vector3(FLANK+.01,y,z),Vector3.RIGHT,Vector3.DOWN,Vector2(w,RISE),Vector2(0,.25))
	town.face("ut_side",Vector3(FLANK,FLOOR,-5.75),Vector3.RIGHT,Vector3.BACK,Vector2(w+.02,1.2))
	town.face("ut_side",Vector3(FLANK,FLOOR+2.3,-5.75),Vector3.RIGHT,Vector3.DOWN,Vector2(w+.02,2.3))
	town.face("s_concrete_side",Vector3(ACROSS,7.,-.6),Vector3.FORWARD,Vector3.DOWN,Vector2(5.2,7.))
	# 계단을 따라 오르는 쇠 난간
	var up := Vector3(0,FLOOR,-4.).normalized()
	for k: Array in [[.86,.045],[.45,.025]]:
		for face_: Vector3 in [Vector3.DOWN,Vector3.LEFT]:
			town.face("metal",Vector3(ACROSS-.09,RISE+k[0],FOOT),up,face_,Vector2(5.2,k[1]))
	for i in 5:
		town.crate("metal","metal",Vector3(ACROSS-.1,RISE*(i*4+1),FOOT-.12-i),.03,0.,false,Vector2(.03,.88))
	town.crate("metal","metal",Vector3(ACROSS-.1,FLOOR+.85,-5.1),1.2,0.,false,Vector2(.045,.045))
	town.crate("ut_pipe","ut_pipe",Vector3(ACROSS-.07,.3,-.75),.09,0.,false,Vector2(.09375,1.875))
	town.crate("ut_pipe","ut_pipe",Vector3(ACROSS-.07,2.175,-.75),.09,0.,false,Vector2(.09375,1.875))
	for k: Array in [[2.75,-1.25],[4.05,-2.7]]:
		town.face("ut_bills",Vector3(FLANK+.015,k[0],k[1]),Vector3.FORWARD,Vector3.DOWN,Vector2(1.0625,1.25))
	# 문틀과 그 위의 알전구 하나
	for z: float in [DOOR_Z.x-.05,DOOR_Z.y+.05]:
		town.crate("ut_black","ut_black",Vector3(FLANK-.05,FLOOR,z),.1,0.,false,Vector2(.24,2.16))
	town.crate("ut_black","ut_black",Vector3(FLANK-.05,FLOOR+2.06,-5.11),1.,0.,false,Vector2(.24,.1))
	town.crate("ut_step","ut_step",Vector3(FLANK-.06,FLOOR-.03,-5.11),.92,0.,false,Vector2(.3,.05))
	town.crate("metal","metal",Vector3(FLANK+.14,FLOOR+2.34,-5.11),.16,0.,false,Vector2(.26,.05))
	town.lamp(Vector3(FLANK+.34,FLOOR+2.2,-5.05),"eef0e2",1.0,2.8)
	town.lamp(Vector3(2.5,2.9,-.2),"eef0e2",.38,2.6)
	town.loose("plant2",Vector3(2.98,FLOOR,-5.5)).scale = Vector3.ONE*.7
	# 골목 어귀에 매단 간판. 바람에 천천히 돈다.
	town.crate("metal","metal",Vector3(2.12,2.93,.12),.03,0.,false,Vector2(.74,.03))
	sign_ = Node3D.new()
	sign_.position = Vector3(2.42,2.93,.12)
	lane.add_child(sign_)
	town.stage = sign_
	for z: float in [-.012,.012]:
		var plate: MeshInstance3D = town.loose("ut_sign",Vector3(0,-.70,z),false)
		plate.scale = Vector3.ONE*.78
		plate.rotation.y = 0. if z>0. else PI
	town.stage = lane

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
	return FLOOR if p.x<FLANK+.1 else clampf((FOOT+.12-p.z)/4.,0.,1.)*FLOOR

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
	near = absf(p.x)<24. and p.z<14.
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
	sign_.rotation.y = .30*sin(t*.55)+.10*sin(t*1.3)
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
