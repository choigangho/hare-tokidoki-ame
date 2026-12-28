extends "res://pixel/Shop.gd"
## 음악다방 坂のうた. 라멘집 2층이지만 라멘집과는 이어지지 않고, 콘크리트 집과의 사이 골목 계단으로만 올라간다.
## 커튼을 다 친 캄캄한 방이다. 벌어진 틈으로 든 빛 한 줄기가 벽만 한 나팔에 닿고, 의자는 모두 그쪽을 본다.
## 문을 열면 빛줄기만 보이고, 걸어 들어간 만큼 눈이 어둠에 익어 방이 떠오른다. 말소리 금지라 대사가 없다.
## 좌표는 라멘집과 같다(+z 거리 쪽, 2층 바닥이 FLOOR).
const ROOM := 16
const FLOOR := 3.5
const TOP := 6.59375
const LEFT := -3.1
const RIGHT := 1.6
const FLANK := 1.75        # 라멘집 옆벽
const ACROSS := 3.25       # 맞은편 콘크리트 벽
const HORN_Z := -6.28
const HORN := Vector2(-1.006,5.0)          # 나팔 입의 한가운데(tools/pixel/uta.py 의 HORN)
const MOUTH := Vector2(1.656,1.3)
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
	horn()
	slit()
	booth()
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
	town.face("ut_carpet",Vector3(LEFT,FLOOR,HORN_Z),Vector3.RIGHT,Vector3.BACK,Vector2(RIGHT-LEFT,-HORN_Z))
	town.face("ut_ceil",Vector3(LEFT,TOP,HORN_Z),Vector3.RIGHT,Vector3.BACK,Vector2(RIGHT-LEFT,-HORN_Z))
	wall(Vector3(LEFT,TOP,0),Vector3.FORWARD,-HORN_Z)
	wall(Vector3(RIGHT,TOP,DOOR_Z.y),Vector3.BACK,-DOOR_Z.y)
	wall(Vector3(RIGHT,TOP,HORN_Z),Vector3.BACK,DOOR_Z.x-HORN_Z)
	wall(Vector3(RIGHT,TOP,DOOR_Z.x),Vector3.BACK,DOOR_Z.y-DOOR_Z.x,TOP-FLOOR-2.0625)
	town.face("ut_front",Vector3(RIGHT,TOP,-.08),Vector3.LEFT,Vector3.DOWN,Vector2(RIGHT-LEFT,TOP-FLOOR))
	town.face("ut_baffle",Vector3(LEFT,TOP,HORN_Z),Vector3.RIGHT,Vector3.DOWN,Vector2(RIGHT-LEFT,TOP-FLOOR))
	# 주인집 계단이 지나는 칸. 벽으로 막혀 있고 외투를 건다.
	wall(Vector3(BOX.position.x,TOP,BOX.end.y),Vector3.FORWARD,BOX.size.y)
	wall(Vector3(RIGHT,TOP,BOX.position.y),Vector3.LEFT,BOX.size.x)
	wall(Vector3(BOX.position.x,TOP,BOX.end.y),Vector3.RIGHT,BOX.size.x)
	town.loose("ut_coats",Vector3(1.2,FLOOR+.75,BOX.position.y-.03),false).rotation.y = PI
	faint(Vector3(-1.,TOP-.5,-3.),"b4cdbb",1.25,5.6)
	faint(Vector3(.9,FLOOR+1.7,-5.2),"c3cdbd",.55,2.8)

# 벽만 한 나팔. 얇은 널을 휘어 붙인 안쪽 면을 고리로 이어 만든다.
func horn() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(t: float,k: int) -> Vector3:
		var a := TAU*k/64.
		var s := .10+.90*pow(1.-t,2.3)
		return Vector3(HORN.x+MOUTH.x*s*signf(cos(a))*pow(absf(cos(a)),.667),HORN.y+MOUTH.y*s*signf(sin(a))*pow(absf(sin(a)),.667),HORN_Z-1.05*t)
	var run := 0.
	for i in 18:
		var t0 := i/18.
		var t1 := (i+1)/18.
		var long: float = (ring.call(t0,8) as Vector3).distance_to(ring.call(t1,8))
		for k in 64:
			var p: Array = [ring.call(t0,k),ring.call(t0,k+1),ring.call(t1,k+1),ring.call(t1,k)]
			var right: Vector3 = (p[1]-p[0]).normalized()
			var down: Vector3 = (p[3]-p[0]).normalized()
			var n := right.cross(down).normalized()
			if n.dot(Vector3(HORN.x,HORN.y,HORN_Z)-p[0])<0.:
				n = -n
			var order := [0,1,2,0,2,3] if n.dot(right.cross(down))<0. else [0,2,1,0,3,2]
			for q: int in order:
				tool.set_normal(n)
				tool.set_tangent(Plane(right,1. if n.cross(right).dot(down)>0. else -1.))
				tool.set_uv(Vector2((k+(1. if q in [1,2] else 0.))/64.*3.,(run+(long if q>1 else 0.))/3.))
				tool.add_vertex(p[q])
		run += long
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = town.skin("ut_horn")
	room.add_child(node)
	town.face("ut_ceil",Vector3(HORN.x-.2,HORN.y+.2,HORN_Z-1.04),Vector3.RIGHT,Vector3.DOWN,Vector2(.4,.4))
	faint(Vector3(HORN.x,HORN.y-.5,HORN_Z+1.3),"dcdcc6",.85,3.2)

# 커튼 틈과 거기서 나팔까지 뻗는 빛줄기
func slit() -> void:
	var from := Vector3(-1.36,5.05,-.02)
	var to := Vector3(-1.12,4.92,HORN_Z-.4)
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

# 음반을 거는 자리. 주인은 말없이 판을 닦는다.
func booth() -> void:
	town.crate("ut_black","ut_black",Vector3(-2.08,FLOOR,-5.2),1.5,0.,true,Vector2(.4,.98))
	town.face("ut_black",Vector3(-2.3,FLOOR+.985,-5.97),Vector3.BACK,Vector3.RIGHT,Vector2(1.54,.44))
	town.face("ut_shelf",Vector3(LEFT+.02,FLOOR+2.35,-4.25),Vector3.FORWARD,Vector3.DOWN,Vector2(2.,1.25))
	town.face("ut_deck",Vector3(-2.28,FLOOR+.992,-4.98),Vector3.BACK,Vector3.RIGHT,Vector2(.46875,.375))
	disc = Node3D.new()
	disc.position = Vector3(-2.09,FLOOR+1.01,-4.783)
	room.add_child(disc)
	town.stage = disc
	town.loose("ut_disc",Vector3(0,0,.172),false).rotation.x = -PI*.5
	arm = Node3D.new()
	arm.position = Vector3(-1.95,FLOOR+1.035,-4.57)
	room.add_child(arm)
	town.stage = arm
	town.loose("ut_arm",Vector3(-.13,0,0),false)
	town.stage = room
	town.loose("ut_card",Vector3(-1.95,FLOOR+.99,-5.62),false).rotation.y = PI*.5
	glim(Vector3(-2.12,FLOOR+.99,-5.25),.55,1.7)
	town.actor("master_polish",Vector3(-2.68,FLOOR,-5.15),PI*.5,.3)

# 젖빛 유리 갓을 씌운 손바닥만 한 등
func glim(at: Vector3,energy: float,reach: float) -> void:
	town.loose("ut_lamp",at)
	town.lamp(at+Vector3(0,.30,0),"edf0dc",energy,reach)

func seats() -> void:
	for z: float in [-3.75,-2.55,-1.35]:
		for x: float in [-2.25,-.05]:
			bench(x,z)
	town.actor("coat_listen",Vector3(-1.93,FLOOR,-3.75),PI,.0)
	town.actor("grandpa_listen",Vector3(-.38,FLOOR,-2.55),PI,.4)
	town.actor("student_page",Vector3(-2.58,FLOOR,-2.55),PI,.1)
	glim(Vector3(-2.3,FLOOR+.76,-3.25),.42,1.25)
	glim(Vector3(.05,FLOOR+.76,-3.25),.30,1.1)
	for at: Vector3 in [Vector3(-.5,FLOOR+.76,-3.24),Vector3(-2.72,FLOOR+.76,-3.22),Vector3(-1.85,FLOOR+.76,-4.42)]:
		town.loose("ut_cup",at)
	steam(Vector3(-1.86,FLOOR+.9,-4.42),Vector2(.2,.42),.26,31.,"d9dccf")
	get_child(get_child_count()-1).reparent(room,false)

# 기차 좌석처럼 등이 높은 두 사람 자리. 머리맡에 흰 뜨개 덮개를 씌웠고, 등 뒤에 뒷사람의 선반이 달렸다.
func bench(x: float,z: float) -> void:
	var w := 1.3
	town.crate("ut_cord","ut_cord",Vector3(x,FLOOR+.14,z),.5,0.,true,Vector2(w,.27))
	town.face("ut_cord",Vector3(x-w*.5,FLOOR+.412,z-.25),Vector3.RIGHT,Vector3.BACK,Vector2(w,.5))
	town.crate("ut_cord","ut_cord",Vector3(x,FLOOR+.3,z+.30),.13,0.,true,Vector2(w,.86))
	town.crate("ut_black","ut_black",Vector3(x,FLOOR+1.15,z+.30),.17,0.,true,Vector2(w+.1,.05))
	for s: float in [-.33,.33]:
		town.face("ut_lace",Vector3(x+s+.234,FLOOR+1.14,z+.228),Vector3.LEFT,Vector3.DOWN,Vector2(.46875,.375))
	for s: float in [-.5,.5]:
		town.crate("ut_black","ut_black",Vector3(x+s*(w+.06),FLOOR,z+.05),.66,0.,true,Vector2(.06,.62))
	town.crate("ut_black","ut_black",Vector3(x,FLOOR+.72,z+.48),.24,0.,true,Vector2(w,.035))
	if z<-3.5:
		town.crate("ut_black","ut_black",Vector3(x,FLOOR+.72,z-.68),.24,0.,true,Vector2(w,.035))
		town.crate("ut_black","ut_black",Vector3(x,FLOOR,z-.68),.05,0.,true,Vector2(w*.8,.72))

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
	if p.z<-4.62:       # 나팔 앞을 가로지르는 통로
		return p.x>-1.62 and p.z>-5.85
	return p.x>-1.42 and p.x<-.92 and p.z<-.6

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
	ray.light_energy = 5.6*(1.+.05*sin(t*.7)+.03*sin(t*1.9))

func settle() -> void:
	# 무겁게 버티다 천천히 밀리는 문
	door.rotation.y = -1.62*smoothstep(0.,1.,smoothstep(.08,1.,gap))
	var see := smoothstep(0.,1.,adapt)
	for node in skins:
		node.set_instance_shader_parameter("fold",Vector4(0,0,lerpf(.05,2.1,see),-2.))
	for k: Array in dim:
		k[0].light_energy = k[1]*lerpf(.04,1.,see)
