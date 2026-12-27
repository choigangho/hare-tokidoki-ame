class_name HareDawn extends Node3D
## 새벽 산. 갓길의 차에서 풀숲을 헤치고 올라가 땅을 파고, 땅속의 집에 들어갔다 나와 도로 덮는 데까지.
## 켜기: Godot --path game res://story/mountain/Dawn.tscn
enum Stage { CAR, HAUL, DIG, ROOF, INSIDE, OUT, COVER, END }
const SHAKES := 3
## 끌고 오르다 발목을 놓치는 데(z)
const SLIP := -17.4
## 산에 다 올라 땅이 누그러지는 데(z). 여기서부터 판다.
const DEEP := HareSlope.SHELF.y+HareSlope.BROAD.y
## 할 일 한 줄. 흐름(story/flow)이 읽어 화면에 띄운다.
const TASKS := ["트렁크를 연다","풀숲 안쪽, 안 보이는 데까지 끌고 간다","묻을 자리를 판다","구멍을 넓히고 내려가 본다","집 안을 둘러본다","밖으로 나간다","흙을 도로 덮는다",""]
## 할 일마다의 까닭 한 줄. 할 일 아래에 작게 나온다.
const WHYS := ["날이 밝으면 차가 다닌다","길에 있다가 누가 지나가면 끝이다","여섯 시면 첫차가 지나간다","밑이 비어 있으면 묻은 게 꺼진다","누가 사는 집이면 큰일이다","천장이 언제까지 버틸지 모른다","날이 밝아 온다",""]
signal finished
## 주인공 몸만 있는 그림 층
const FIGURE := 4
var stage := Stage.CAR
var goal: String:
	get: return TASKS[stage]
var why: String:
	get: return WHYS[stage]
## 익숙하지 않으면 오래 걸리는 장면이라 건너뛰기를 늦게 권한다.
var patience := 150.
var body: HareBody
var slope := HareSlope.new()
## 판 데마다 하나. 기와를 처음 뺀 구덩이가 grave 가 되고 그 밑에 집이 놓인다.
var pits: Array[HareGrave] = []
var grave: HareGrave
var house := HareSunkenHouse.new()
var bundle := HareBundle.new()
var road := HareStoryRoad.new()
var car := HareStoryCar.new()
var guide := HareStoryPrompt.new()
var air: Environment
var sun: DirectionalLight3D
var torch: SpotLight3D
var glow: OmniLight3D
var fill: OmniLight3D
var bounce: OmniLight3D
var hole_light: SpotLight3D
var dust: CPUParticles3D
var motes: CPUParticles3D
var birds: AudioStreamPlayer
var tint: ProceduralSkyMaterial
## 짐칸 받침이 쓰는 충돌 층
const TRAY := 32
## 트렁크에 실린 삽의 날 끝과 손잡이(차 기준)
const TRUNK_SHOVEL := [Vector3(.50,.42,1.70),Vector3(-.50,.66,1.80)]
var shell: StaticBody3D
var tray: StaticBody3D
var trunk_open := false
var trunk_ready := false
var day := 0.
var under := 0.
var offer := Callable()
var tries := 0
var quake := 0.
var quake_next := 0.
var shaken := 0.
## 시체를 구멍 옆에 반듯이 눕혔는가, 다 내려 넣었는가
var laid := false
var lowered := false
var side_in := Vector3.LEFT
## 등 뒤에서 시체가 구멍으로 미끄러져 들어왔는가, 회람판이 바닥에 떨어졌는가, 덮은 흙을 다졌는가
var slid := false
## 미끄러져 들어온 시체를 한 번 본 뒤에 눈을 떼면, 등 뒤에서 소리가 나고 고개가 들려 있다.
var noticed := false
var stirred := false
var seat := Transform3D()
## 발목을 놓친 뒤로 흐른 시간. 아직 놓치지 않았으면 음수
var slipped := -1.
## 굴러 내려가다 걸릴 나무
var caught := Vector2.INF
var knocked := false
var sighed := false
var dropped := false
var patted := false
## 아래층까지 내려가 보았는가, 창을 열었는가, 들여다보는 중인가
var been := false
var spilled := false
var peering := false
var stooped := false
var pushed := 0.
var peered_for := 0.
var spoken := {}
var carried: MeshInstance3D
## 땅을 겨눈 채 머문 시간
var aimed := 0.
## 덮으며 던진 흙의 수와, 기와가 다 가려졌는가
var filled := 0
var covered := false
## 걷어서 옆에 쌓아 둔 기와. 덮을 때 하나씩 도로 쓴다.
var stacked: Array[MeshInstance3D] = []
## 시체를 끌고 간 자국. [x, z] 의 차례
var track: Array = []
var over := 0.
var built := false
var clock := 0.
var bird_next := 6.
var dice := RandomNumberGenerator.new()

## 앞 장면을 하는 동안 뒤에서 미리 짓는다(STORY.md 의 「기다림 없이 넘기기」).
func build_ahead() -> void:
	if built:
		return
	built = true
	slope.build()
	house.build()

func _ready() -> void:
	dice.seed = 2
	build_ahead()
	weather()
	# 운전 장면이 차를 세운 바로 그 갓길이다. 도로를 차 자리에 맞춰 놓는다.
	road.wild = false
	road.sky = false
	road.transform = HareSlope.seat_of_car()*road.parked().affine_inverse()
	add_child(road)
	for part: MeshInstance3D in road.find_children("*","MeshInstance3D",true,false):
		var skin := part.material_override as ShaderMaterial
		if skin and skin.shader==preload("res://story/road/Concrete.gdshader"):
			skin.set_shader_parameter("tone",.3)
	road.tend(HareStoryRoad.PARK.x,0.,100.)
	add_child(slope)
	# 집은 미리 지어 땅속 깊이 두었다가 기와를 처음 빼는 구덩이 밑에 놓는다.
	add_child(house)
	house.position = Vector3(0,-60,-40)
	add_child(car)
	car.transform = HareSlope.seat_of_car()
	car.wreck()
	shell = car.solid()
	shell.set_meta("surface","metal")
	chute()
	# 짐칸에 모로 누워 무릎을 굽히고 있다. 발이 트렁크 턱 쪽이다.
	add_child(bundle)
	var lying := car.global_transform*Transform3D(Basis(Vector3.DOWN,Vector3.RIGHT,Vector3.BACK),Vector3(-1.19,.59,1.2))
	bundle.build(lying)
	bundle.still(true)
	bundle.pass_by(shell,true)
	bundle.fold(lying,1.5,1.)
	bundle.arms(lying,1.15,.9,.5)
	body = HareBody.new()
	# 운전 장면의 주인공이 입은 짙은 양복
	body.outfit = HareStoryPerson.make("husband")
	add_child(body)
	body.place(Vector3(.6,.06,-3.4),-2.2)
	body.use = use
	for shown: MeshInstance3D in body.figure.find_children("*","MeshInstance3D",true,false):
		shown.layers = FIGURE
	# 그 사람이 들고 있던 삽. 날은 머리 쪽 바닥에 닿고 손잡이는 정강이에 걸쳐 있다.
	place_shovel(car.global_transform*TRUNK_SHOVEL[0],car.global_transform*TRUNK_SHOVEL[1])
	lights()
	guide.body = body
	add_child(guide)
	HareStoryTell.of(self)
	body.shovel.loose = false
	body.shovel.belted = true
	body.shovel.heft = .3
	body.shovel.opens = open_ground
	body.shovel.jabs = board_ahead
	if "--woods" in OS.get_cmdline_user_args():
		woods()
	if "--play" in OS.get_cmdline_user_args():
		var pilot: Node = load("res://tests/BodyPlay.gd").new()
		pilot.set("yard",self)
		add_child(pilot)
	elif "--check" in OS.get_cmdline_user_args():
		# 마구 누르기 검사는 집까지 다 놓인 데서 시작한다.
		var pit := open_ground(Vector3(0,slope.ground(0,-27.),-27.)) as HareGrave
		for tried in range(40):
			if pit and pit.kind==HareGrave.Kind.ROOF:
				break
			pit = open_ground(Vector3(dice.randf_range(-6,6),0,dice.randf_range(-35,-22))) as HareGrave
		settle(pit)
		var checker: Node = load("res://tests/CheckBody.gd").new()
		checker.set("yard",self)
		add_child(checker)

## 막힌 대목을 건너뛴다. 끌고 가는 데까지는 숲에 다 온 것으로, 그 뒤로는 다 덮은 것으로 한다.
func skip() -> void:
	if stage<=Stage.HAUL:
		if body.act==HareBody.Act.WALK:
			woods()
			stage = Stage.DIG
	elif stage!=Stage.END:
		stage = Stage.END

# 거의 다 올라왔을 때 발목을 놓친다. 시체가 올라온 비탈을 몇 미터 굴러 내려가 걸린다.
func slip(dt: float) -> void:
	if slipped<0. and body.act==HareBody.Act.HAUL and body.haul.lead==false and body.global_position.z<SLIP and stage==Stage.HAUL:
		slipped = 0.
		body.haul.drop()
		body.busy = 1.5
		body.sense.hit(Vector3(0,-.5,.5),Vector3(-.4,0,.25),.4)
		body.sound.thud("leaves",.9)
	if slipped<0. or slipped>2.2:
		return
	slipped += dt
	var here := bundle.middle()
	# 아래쪽에 서 있는 나무 가운데 가장 가까운 것에 걸린다.
	var tree := Vector2.INF
	for one: Vector3 in slope.trunks:
		if one.y>here.z+.8 and Vector2(one.x-here.x,one.y-here.z).length()<Vector2(tree.x-here.x,tree.y-here.z).length():
			tree = Vector2(one.x,one.y)
	if slipped<=dt*1.5:
		caught = tree
		knocked = false
	var way := Vector3(caught.x-here.x,0,caught.y-here.z)
	var fast := 3.6*smoothstep(0.,.25,slipped)*smoothstep(.45,.9,way.length()) if slipped<1.9 else 0.
	if way.length()<.75 and not knocked:
		knocked = true
		body.sound.thud("wood",.8)
		body.sound.thud("leaves",.9)
	var way_left := way.length()
	way = way.normalized()
	bundle.wake()
	for label: String in ["hip","chest"]:
		var one: RigidBody3D = bundle.parts[label]
		var goal := way*fast
		one.linear_velocity = Vector3(goal.x,one.linear_velocity.y,goal.z) if fast>.2 else one.linear_velocity*.9
		one.angular_velocity += Vector3.UP.cross(way)*fast*dt*9.
	if fast>.5 and fmod(slipped,.3)<dt:
		body.sound.step("leaves",.8)
	# 구르며 깔아뭉갠 자리는 풀이 누워 어디까지 갔는지 보인다.
	if fmod(slipped,.1)<dt:
		slope.spread(here,1.1 if way_left>.8 else 1.5)
	if slipped>.5:
		watch(here)

# 파려고 내려다본 자리의 풀은 옆으로 눕는다.
func part_grass(dt: float) -> void:
	var here := body.global_position
	var ready := stage in [Stage.HAUL,Stage.DIG] and body.act==HareBody.Act.WALK and body.look.y<-.6 and here.z<DEEP+1.
	aimed = aimed+dt if ready else 0.
	if aimed>.25:
		aimed = 0.
		slope.spread(looked(),1.)

# 끌고 올라오는 길을 건너뛰고 숲에서 시작한다. 만드는 동안에는 -- --woods 로 켠다.
func woods() -> void:
	if not trunk_open:
		open_trunk()
	trunk_ready = true
	bundle.pass_by(shell,false)
	if tray:
		tray.queue_free()
		tray = null
	var lie := Vector3(1.4,slope.ground(1.4,-23.6)+.3,-23.6)
	bundle.still(true)
	bundle.fold(Transform3D(Basis(Vector3.BACK,Vector3.RIGHT,Vector3.UP),lie),.1,.1)
	bundle.arms(Transform3D(Basis(Vector3.BACK,Vector3.RIGHT,Vector3.UP),lie),1.,.4)
	bundle.still(false)
	body.shovel.sling()
	body.place(Vector3(1.1,slope.ground(1.1,-24.)+.05,-24.),.4)
	body.busy = 0.

## 마구 누르기 검사가 시작할 자리와 벗어나면 안 되는 범위
func starts() -> Array[Vector3]:
	var out: Array[Vector3] = [Vector3(1,.1,-2.4),Vector3(-6,.1,1)]
	for far: float in [4.,9.,14.,19.]:
		var p := slope.on_hollow(far)
		out.append(Vector3(p.x,slope.ground(p.x,p.y)+.12,p.y))
	for p: Vector3 in [Vector3(0,HareSunkenHouse.FLOOR,1),Vector3(3,HareSunkenHouse.FLOOR,-.5),Vector3(-3.2,HareSunkenHouse.YARD,0),Vector3(-1,HareSunkenHouse.LOFT,.4)]:
		out.append(house.spot(p.x,p.y+.06,p.z))
	return out

## 키로 몰아 보는 도구(tests/BodyPlay)가 찾는 자리. @x,z 는 집 안의 자리다.
func mark(what: String) -> Vector3:
	if what.begins_with("@"):
		var at := what.substr(1).split(",")
		return house.spot(float(at[0]),HareSunkenHouse.FLOOR+(float(at[2]) if at.size()>2 else 1.),float(at[1]))
	match what:
		"기와":
			for n: int in (grave.block if grave and grave.peered else grave.slit):
				if not grave.lifted.has(n):
					return grave.places[n].origin
		"판자":
			for n in grave.block:
				if grave.lifted.has(n) and not grave.gone.has(n):
					return grave.boards[n].origin
		"할 일":
			if stage==Stage.COVER:
				# 구멍에서 조금 떨어진 옆의 흙을 뜬다.
				var by := (body.global_position-grave.hole_middle())*Vector3(1,0,1)
				var p := body.global_position+by.normalized().rotated(Vector3.UP,1.5)*.8
				return Vector3(p.x,ground_at(p),p.z)
			if grave==null:
				return shovel_mark() if not pits.is_empty() else looked()
			var tile := mark("기와")
			return tile if tile!=grave.hole_middle() else mark("판자")
		"시체": return bundle.middle()
		"주머니": return bundle.parts["hip"].global_position
		"회람판": return house.circular.global_position
		"앉은": return bundle.parts["head"].global_position
		"발목": return (bundle.grips()[0]+bundle.grips()[1])*.5
		"삽": return shovel_mark()
	return grave.hole_middle()

func room() -> AABB:
	return AABB(Vector3(-27,-6,-56),Vector3(54,42,61))

# --- 하늘과 빛 ---

func weather() -> void:
	var world := WorldEnvironment.new()
	air = Environment.new()
	air.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	tint = ProceduralSkyMaterial.new()
	tint.sun_angle_max = 0.
	sky.sky_material = tint
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	air.sky = sky
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.tonemap_mode = Environment.TONE_MAPPER_AGX
	air.ssao_enabled = RenderingServer.get_current_rendering_method()=="forward_plus"
	air.ssao_radius = .7
	air.fog_enabled = true
	air.fog_density = .012
	air.fog_sky_affect = 0.
	air.volumetric_fog_enabled = true
	air.volumetric_fog_density = .018
	air.volumetric_fog_length = 40.
	air.volumetric_fog_ambient_inject = .25
	world.environment = air
	add_child(world)
	# 해 뜨기 전 골짜기 쪽 하늘에서 오는 옅은 빛
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38,28,0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.
	sun.shadow_blur = 2.5
	sun.light_angular_distance = 4.
	sun.light_cull_mask = 1|FIGURE
	add_child(sun)
	brighten()

func brighten() -> void:
	var d := day
	tint.sky_top_color = Color(.03,.055,.12).lerp(Color(.12,.2,.34),d)
	tint.sky_horizon_color = Color(.16,.21,.31).lerp(Color(.62,.52,.46),d)
	tint.ground_horizon_color = tint.sky_horizon_color*.8
	tint.ground_bottom_color = Color(.01,.014,.02)
	air.ambient_light_color = Color(.24,.36,.60).lerp(Color(.52,.60,.72),d)
	air.ambient_light_energy = lerpf(.8,1.05,d)*lerpf(1.,.02,under)
	air.fog_light_color = Color(.06,.085,.13).lerp(Color(.30,.34,.40),d)*lerpf(1.,.05,under)
	air.volumetric_fog_albedo = Color(.75,.82,.95)
	sun.light_color = Color(.50,.66,1.).lerp(Color(1.,.80,.66),d*.8)
	sun.light_energy = lerpf(.32,.9,d)
	for hill: MeshInstance3D in get_tree().get_nodes_in_group("far_hills"):
		(hill.material_override as StandardMaterial3D).albedo_color = (hill.get_meta("tone") as Color)*lerpf(1.6,5.,d)

func lights() -> void:
	torch = SpotLight3D.new()
	torch.light_color = Color(1.,.93,.80)
	torch.light_energy = 8.
	torch.spot_range = 17.
	torch.spot_angle = 48.
	torch.spot_angle_attenuation = 2.4
	torch.spot_attenuation = .55
	torch.shadow_enabled = true
	torch.shadow_bias = .04
	torch.shadow_blur = 1.4
	torch.light_volumetric_fog_energy = .8
	# 가슴의 등은 바로 앞의 제 팔을 하얗게 태우고 큰 그림자를 드리운다. 제 몸은 둘레 빛만 받는다.
	torch.light_cull_mask = ~FIGURE
	torch.shadow_caster_mask = ~FIGURE
	add_child(torch)
	bounce = OmniLight3D.new()
	bounce.light_color = Color(1.,.86,.68)
	bounce.omni_range = 6.5
	bounce.shadow_enabled = false
	add_child(bounce)
	# 손전등에서 뺀 제 몸이 종이처럼 납작해 보이지 않게, 땅에서 되비친 빛만 몸에 따로 준다.
	glow = OmniLight3D.new()
	glow.light_color = Color(1.,.84,.64)
	glow.light_energy = .42
	glow.omni_range = 2.6
	glow.light_cull_mask = FIGURE
	add_child(glow)
	# 되비친 빛은 아래와 앞에서만 온다. 내려다보이는 어깨와 배 위쪽이 까만 구멍처럼 보이지 않게 눈 위에서 아주 옅게 더한다.
	fill = OmniLight3D.new()
	fill.light_color = Color(1.,.88,.72)
	fill.light_energy = .13
	fill.light_specular = 0.
	fill.omni_range = 2.
	fill.light_cull_mask = FIGURE
	add_child(fill)
	hole_light = SpotLight3D.new()
	hole_light.light_color = Color(.5,.68,1.)
	hole_light.light_energy = 0.
	hole_light.spot_range = 5.
	hole_light.spot_angle = 34.
	hole_light.light_cull_mask = 2
	hole_light.rotation.x = -PI/2.
	hole_light.shadow_enabled = true
	add_child(hole_light)
	dust = grains(260,.011,Color(.36,.28,.2),2.2)
	motes = grains(90,.0035,Color(.8,.74,.62),7.)
	motes.gravity = Vector3(0,-.012,0)
	motes.emission_box_extents = Vector3(2.2,1.2,2.2)
	motes.initial_velocity_max = .05
	motes.emitting = false
	birds = AudioStreamPlayer.new()
	birds.volume_db = -20.
	add_child(birds)

func grains(count: int,size: float,color: Color,life: float) -> CPUParticles3D:
	var made := CPUParticles3D.new()
	made.amount = count
	made.lifetime = life
	made.emitting = false
	made.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	made.gravity = Vector3(0,-5.5,0)
	made.direction = Vector3.DOWN
	made.spread = 40.
	made.initial_velocity_max = .4
	made.scale_amount_min = size*.3
	made.scale_amount_max = size*1.5
	var skin := StandardMaterial3D.new()
	skin.albedo_color = color
	skin.roughness = 1.
	skin.ao_enabled = true
	skin.ao_texture = HareForm.night()
	made.material_override = skin
	made.mesh = HareBodyShovel.crumble(2)
	made.particle_flag_rotate_y = true
	made.angle_max = 360.
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(made)
	return made

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_L:
		torch.visible = not torch.visible
		bounce.visible = torch.visible
		glow.visible = torch.visible
		fill.visible = torch.visible
		body.sound.step("metal",.12)

# 손전등은 가슴에 꽂아 두 손이 빈다. 고개보다 조금 늦게 따라온다.
func _process(dt: float) -> void:
	var eye := body.camera.global_transform
	var chest := eye.origin+eye.basis.y*-.16+eye.basis.x*.1-eye.basis.z*.12
	var goal := (eye.basis*Basis(Vector3.RIGHT,-.07)).orthonormalized()
	var soft := 1.-exp(-11.*dt)
	torch.global_transform = Transform3D(torch.global_basis.orthonormalized().slerp(goal,soft),chest)
	glow.global_position = eye.origin-eye.basis.z*1.15+Vector3.UP*.1+eye.basis.x*.45
	fill.global_position = eye.origin+Vector3.UP*.4-eye.basis.x*.2
	var inside := 1. if in_house(body.camera.global_position) else 0.
	under = move_toward(under,inside,dt*1.6)
	brighten()
	bounce.light_energy = lerpf(.3,1.3,under)
	motes.emitting = under>.5
	motes.global_position = eye.origin-eye.basis.z*1.6
	hole_light.light_energy = lerpf(1.2,4.,day) if grave and grave.broken else 0.

func in_house(p: Vector3) -> bool:
	var by := p-house.position
	return grave!=null and absf(by.x)<HareSunkenHouse.X and absf(by.z)<HareSunkenHouse.Z and p.y<grave.plane(p.z)-HareGrave.DECK

func ground_at(p: Vector3) -> float:
	for pit in pits:
		if pit.area().has_point(Vector2(p.x,p.z)):
			return pit.height(p)
	return slope.ground(p.x,p.z)

## 혼잣말. 같은 말은 한 번만 한다.
func think(text: String,again := false) -> void:
	if again or not spoken.has(text):
		spoken[text] = true
		body.notice = text

# --- 지금 할 수 있는 일 ---

func use() -> bool:
	if not offer.is_valid():
		return false
	offer.call()
	return true

func flat(a: Vector3,b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func looked() -> Vector3:
	var eye := body.now.origin
	var line := -body.now.basis.z
	var hit := body.ray(eye,eye+line*2.6)
	# 판자가 부러진 틈을 보고 있으면 시선이 안으로 빠진다. 그때는 지붕 높이에서 본 자리로 친다.
	if grave and line.y<-.2:
		var deep := (grave.hole_middle().y-eye.y)/line.y
		if deep>0. and deep<3.4 and grave.over_hole(eye+line*deep,.1):
			return eye+line*deep
	return hit.position if not hit.is_empty() else eye-body.now.basis.z*1.2

func facing(p: Vector3,least := .35) -> bool:
	return (-body.now.basis.z).dot((p-body.now.origin).normalized())>least

func suggest(text: String,what: Callable) -> void:
	guide.hint = text
	offer = what

func _physics_process(dt: float) -> void:
	clock += dt
	guide.hint = ""
	offer = Callable()
	follow(dt)
	leave_trunk()
	peep(dt)
	press()
	shake(dt)
	stoop_in(dt)
	# 땅을 파기 시작한 뒤로는 옆에 누운 몸에 발이 걸리지 않는다.
	body.collision_mask = 1|16|(2 if stage<Stage.DIG and body.act!=HareBody.Act.HAUL and not close_to_bundle(.36) else 0)
	if stage==Stage.HAUL and body.act==HareBody.Act.HAUL and body.global_position.z<DEEP-1.5:
		think("여기면 되겠다.")
	slip(dt)
	part_grass(dt)
	if body.act==HareBody.Act.HAUL:
		guide.hint = "WASD  끌기    E  놓기"
		return
	if body.act!=HareBody.Act.WALK or body.busy>0.:
		if peering:
			guide.hint = "마우스  둘러보기    E  그만 보기"
		return
	choose()

# 처음 보는 캄캄한 집에서는 조심조심 걷는다. 다락에서는 허리를 굽힌다.
func stoop_in(dt: float) -> void:
	var here := body.global_position
	var inside := in_house(here+Vector3.UP*.3)
	body.sure = inside or pits.any(func(pit: HareGrave) -> bool: return pit.area().has_point(Vector2(here.x,here.z)))
	# 오르내릴 때는 발밑만 보지 않고 짚은 손과 디딜 자리를 본다.
	if body.act==HareBody.Act.CLIMB:
		body.look.x = lerp_angle(body.look.x,body.facing,.045)
		if body.look.y<-.72:
			body.look.y = lerpf(body.look.y,-.72,.07)
	body.calm = .62 if inside and quake<=0. else 1.
	if inside and here.y<house.position.y+HareSunkenHouse.FLOOR+.2:
		been = true
	# 구덩이 벽과 구멍 사이에 끼면 발이 땅에 닿지 않은 채로 있기도 한다.
	if body.act!=HareBody.Act.WALK and not (body.act==HareBody.Act.AIR and body.velocity.length()<1. and body.sure and not inside):
		return
	# 구덩이 벽에 대고 걸으면 짚고 올라선다.
	pushed = pushed+dt if body.sure and not inside and body.wish.length()>.5 and Vector2(body.velocity.x,body.velocity.z).length()<.35 else 0.
	if pushed>.3:
		pushed = 0.
		# 가려는 쪽이 구멍에 막혔으면 그 옆이나 뒤로라도 나온다.
		for turn: float in [0.,.7,-.7,1.4,-1.4,2.2,-2.2,PI]:
			for far: float in [.45,.6,.75,.9]:
				var p := here+body.wish.normalized().rotated(Vector3.UP,turn)*far
				p.y = ground_at(p)+.05
				if p.y-here.y>.25 and p.y-here.y<1.3 and slope.ground(p.x,p.z)-p.y<.2 and body.climb_to(p,.8):
					return
	if not body.is_on_floor():
		return
	# 다락과 벽장 선반에서는 허리를 굽히고, 벗어나면 도로 선다.
	var by := here-house.position
	var low := inside and (by.y>HareSunkenHouse.LOFT-.1 or by.y>HareSunkenHouse.FLOOR+.4 and by.x>0. and by.x<1.8 and by.z>-1.8 and by.z<-.62)
	if low and body.pose==HareBody.Pose.STAND:
		stooped = body.set_pose(HareBody.Pose.CROUCH)
	elif low and body.pose==HareBody.Pose.CROUCH:
		stooped = true
	elif stooped and body.pose==HareBody.Pose.CROUCH:
		stooped = not body.set_pose(HareBody.Pose.STAND)

# --- 땅을 여는 일. 삽(HareBodyShovel)이 부른다. ---

## 아직 파지 않은 땅을 겨눴을 때. 길에서 얼마 들어오지 않은 데서는 파지 않는다.
func open_ground(p: Vector3) -> HareDigPatch:
	if p.z>DEEP+1.:
		think("좀 더 깊은 데 묻는 게 좋을 것 같다.",true)
		return null
	if tray==null and nearest(p)<.5:
		think("몸을 피해서 파자.",true)
		return null
	for pit in pits:
		if pit.area().has_point(Vector2(p.x,p.z)):
			return pit
	var made := HareGrave.new()
	if not made.choose(slope,Vector2(p.x,p.z),grave):
		made.free()
		var best: HareGrave = null
		var least := .8
		for pit in pits:
			var box := pit.area()
			var far := Vector2(p.x,p.z).distance_to(Vector2(p.x,p.z).clamp(box.position,box.end))
			if far<least:
				least = far
				best = pit
		return best
	add_child(made)
	made.build()
	made.settled.connect(settle.bind(made))
	made.cracked.connect(chip)
	made.opened.connect(broke)
	pits.append(made)
	slope.spread(p,1.3)
	stage = maxi(stage,Stage.DIG) as Stage
	return made

## 기와를 처음 뺀 구덩이 밑에 집을 놓는다. 이제부터 집 자리는 바뀌지 않는다.
func settle(pit: HareGrave) -> void:
	grave = pit
	house.position = Vector3(pit.center.x,pit.ridge,pit.center.y)
	for other in pits:
		other.shut = other!=pit
	blocker(Vector3(HareSunkenHouse.HATCH.size.x-.3,.9,HareSunkenHouse.HATCH.size.y-.3),house.spot(HareSunkenHouse.HATCH.get_center().x,HareSunkenHouse.LOFT+.42,HareSunkenHouse.HATCH.get_center().y))

# 구멍에는 발을 헛디뎌 빠지지 않는다. 내려갈 때는 턱을 짚고 내려간다.
func blocker(size: Vector3,at: Vector3) -> void:
	var brink := StaticBody3D.new()
	brink.collision_layer = 16
	brink.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = size
	var holder := CollisionShape3D.new()
	holder.shape = shape
	brink.add_child(holder)
	brink.position = at
	add_child(brink)

## 마지막으로 삽을 댄 자리. 발밑을 똑바로 보고 있지 않아도 방금 판 데를 만질 수 있다.
func shovel_mark() -> Vector3:
	return body.shovel.target

func board_ahead() -> Array:
	if grave==null or stage>Stage.ROOF:
		return []
	var n := grave.board_near(looked())
	if n<0 and flat(shovel_mark(),body.global_position)<1.7:
		n = grave.board_near(shovel_mark())
	if n<0 and flat(grave.hole_middle(),body.global_position)<1.9:
		n = grave.board_near(grave.hole_middle())
	if n<0 or flat(grave.boards[n].origin,body.global_position)>2.:
		return []
	return [grave,n,grave.boards[n].origin]

func chip(at: Vector3,through: bool) -> void:
	fall_dust(at-Vector3.UP*.05,14)
	if through and grave.gone.size()==grave.slit.size():
		blocker(Vector3(grave.hole.size.x-.3,2.2,grave.hole.size.y-.3),grave.hole_middle()+Vector3.UP*1.)
		hole_light.global_position = grave.hole_middle()+Vector3.UP*1.1
		house.clear_rafters(Rect2(grave.hole.position-Vector2(house.position.x,house.position.z),grave.hole.size))
	if through:
		body.sound.thud("wood",.5)
	if through and grave.slit_open() and not grave.peered:
		think("밑이 비어 있다…")

# --- 틈으로 들여다보기. 고개를 틈에 대고 손전등으로 여기저기 비춘다. ---

func peep(dt: float) -> void:
	body.peer = move_toward(body.peer,1. if peering else 0.,dt*1.4)
	# 고개를 틈에 댔을 때 제 몸이 눈앞을 막지 않게 한다.
	if (body.peer>.45)==body.figure.visible:
		body.figure.visible = body.peer<=.45
	if not peering:
		return
	peered_for += dt
	body.busy = .12
	var moved := false
	for key: int in [KEY_W,KEY_A,KEY_S,KEY_D]:
		moved = moved or Input.is_physical_key_pressed(key)
	if peered_for>1.4 and (body.tapped(KEY_E) or moved):
		peering = false
		body.bend = 0.
		grave.peered = true
		think("…뭐야, 여기.")

func look_in() -> void:
	peering = true
	peered_for = 0.
	body.bend = 1.
	var hole := grave.hole_middle()
	var by := (body.global_position-hole)*Vector3(1,0,1)
	body.peer_at = hole+Vector3.UP*.04+by.normalized()*.1
	body.sound.step("leaves",.3)

func close_to_bundle(near: float) -> bool:
	for p in bundle.spots():
		if p.distance_to(body.global_position+Vector3.UP*clampf(p.y-body.global_position.y,0.,1.4))<near:
			return true
	return false

func choose() -> void:
	var here := body.global_position
	var two := bundle.grips()
	var ankles := (two[0]+two[1])*.5
	var inside := in_house(here+Vector3.UP*.3)
	if not trunk_open and flat(here,rear())<1.5 and facing(rear()):
		suggest("E  트렁크 열기",open_trunk)
		return
	if inside:
		inside_offers(here)
		return
	if trunk_ready and pits.is_empty() and stage==Stage.HAUL and not HareStoryBag.has("notebook"):
		var pocket: Vector3 = bundle.parts["hip"].global_position
		if flat(here,pocket)<2.1 and aimed_more(pocket,ankles):
			suggest("E  주머니 보기",look_pocket)
			return
	if grave and stage==Stage.OUT and grave.broken:
		var hole := grave.hole_middle()
		if lowered or slid:
			if flat(here,hole)<1.9 and not grave.over_hole(here,.1):
				suggest("E  판자와 기와 도로 덮기",close_roof)
			return
		if laid:
			if flat(here,bundle.middle())<1.7:
				suggest("E  발부터 내려 넣기",lower_in)
			return
		if nearest(hole)<7. and close_to_bundle(1.7):
			suggest("E  구멍 옆에 눕히기",lay_straight)
			return
	if grave and grave.slit_open() and not grave.peered and flat(here,grave.hole_middle())<1.4:
		suggest("E  안을 들여다보기",look_in)
		return
	if grave and grave.broken and stage<Stage.OUT and flat(here,grave.hole_middle())<1.4:
		suggest("E  내려가기",climb_in)
		return
	if stage in [Stage.DIG,Stage.ROOF]:
		for pit in pits:
			if not pit.patch_near(here):
				continue
			var n := pit.pick(looked())
			if n<0 and flat(shovel_mark(),here)<1.3:
				n = pit.pick(shovel_mark())
			if n<0 and pit==grave and flat(here,grave.hole_middle())<1.9:
				n = pit.next_tile()
			if n>=0:
				suggest("E  빼 보기" if grave==null else "E  기와 들어내기",lift_tile.bind(pit,n))
				return
	var shovel := body.shovel
	if trunk_open and trunk_ready and not shovel.held and not shovel.slung:
		if flat(here,rear())<1.6 and facing(rear(),.1):
			suggest("E  삽 챙기기",shovel.sling)
		return
	# 몸을 보고 있으면 끌기, 땅을 보고 있으면 파기. 둘이 한꺼번에 나오지 않는다.
	var deep := here.z<DEEP-1.
	if pits.is_empty() and trunk_ready and flat(here,ankles)<1.25 and absf(ankles.y-here.y)<1.4 and stage<Stage.DIG and facing(ankles,.1) and (not deep or close_to(looked(),.55)):
		suggest("E  발목 잡고 끌기",grab_bundle)
		return
	if stage==Stage.COVER and grave.patch_near(here):
		if covered:
			suggest("E  흙 다지기",pat_down)
		else:
			suggest("E  흙 덮기",dig)
	elif stage in [Stage.HAUL,Stage.DIG,Stage.ROOF] and deep:
		suggest("E  땅 파기" if board_ahead().is_empty() else "E  삽으로 찌르기",dig)
	elif stage==Stage.OUT and flat(here,ankles)<1.25 and absf(ankles.y-here.y)<1.4 and facing(ankles,.1):
		suggest("E  발목 잡고 끌기",grab_bundle)

## 두 자리 가운데 a 를 더 똑바로 보고 있는가
func aimed_more(a: Vector3,b: Vector3) -> bool:
	var way := -body.now.basis.z
	var eye := body.now.origin
	var near := way.dot((a-eye).normalized())
	return near>.8 and near>way.dot((b-eye).normalized())

func look_pocket() -> void:
	body.sound.step("leaves",.3)
	HareStoryTell.of(self).found("notebook","수첩과 사진","10월 24일  어제보다 두 걸음 북쪽. 안 나옴\n10월 31일  회사 사람이 또 쫓아냄. 이제 밤에만 온다\n11월 7일  비. 자루가 부러짐\n11월 14일  새 삽. 막차\n\n(사이에 사진이 한 장 끼워져 있다. 앞니 빠진 여자아이가 웃고 있다. 뒤에 '치사, 아홉 살'이라고 적혀 있다.)","note")
	think("…딸인가.")

## 삽을 벨트에서 빼는 동안에는 기다렸다가 곧바로 한 삽 뜬다.
func dig() -> void:
	var shovel := body.shovel
	if shovel.slung:
		shovel.draw()
	elif shovel.held and shovel.stow<.05:
		shovel.begin()

func close_to(p: Vector3,near: float) -> bool:
	return nearest(p)<near

func open_trunk() -> void:
	trunk_open = true
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(car.open_trunk,0.,1.,1.1).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: trunk_ready = true)
	body.busy = .7
	body.sound.play("res://assets/audio/sfx/metal_open.ogg",.7,.7)
	stage = Stage.HAUL

func rear() -> Vector3:
	return car.global_transform*Vector3(0,.8,2.3)

# 짐칸 안쪽에서 턱까지 매끈하게 이어지는 받침. 시체만 여기에 닿고, 다 빠져나오면 차 몸체에 닿는다.
func chute() -> void:
	tray = StaticBody3D.new()
	tray.collision_layer = TRAY
	tray.collision_mask = 0
	var slick := PhysicsMaterial.new()
	slick.friction = .2
	tray.physics_material_override = slick
	for side: Array in [[[.7,.15],[.7,.39],[1.8,.39],[1.8,.15]],[[1.75,.15],[1.75,.39],[2.08,.67],[2.16,.67],[2.2,.62],[2.2,.15]],[[.6,.15],[.6,1.1],[.8,1.1],[.8,.15]]]:
		var points := PackedVector3Array()
		for at: Array in side:
			points.append_array([Vector3(-.83,at[1],at[0]),Vector3(.83,at[1],at[0])])
		var block := ConvexPolygonShape3D.new()
		block.points = points
		var shape := CollisionShape3D.new()
		shape.shape = block
		tray.add_child(shape)
	car.add_child(tray)

func leave_trunk() -> void:
	if tray==null or not trunk_ready:
		return
	for label: String in bundle.parts:
		if car.to_local(bundle.parts[label].global_position).z<2.45:
			return
	bundle.pass_by(shell,false)
	tray.queue_free()
	tray = null

func grab_bundle() -> void:
	bundle.still(false)
	laid = false
	if body.haul.begin(bundle) and grave==null:
		think("산속 깊은 데로 옮기자.")
		if slipped>0. and not sighed:
			sighed = true
			# 가슴에 남은 공기가 목을 긁으며 길게 빠진다.
			var around := HareStoryAir.of(self)
			if around:
				around.hush(.05)
				get_tree().create_timer(3.).timeout.connect(around.back.bind(4.))
			HareStoryBank.play(self,"breath_dead")
			await get_tree().create_timer(2.2,false,true).timeout
			think("숨 쉰 거 아니야. 몸에 남은 공기가 빠진 거야.")

func place_shovel(tip: Vector3,grip: Vector3) -> void:
	var shovel := body.shovel
	shovel.held = false
	shovel.model.visible = true
	shovel.stuck_at = Transform3D(shovel.frame(grip-tip,Vector3.UP),tip)
	shovel.model.global_transform = shovel.stuck_at

# 몸이 헤치고 들어간 덤불은 옆으로 벌어지고, 시체가 쓸고 간 자리는 누운 채로 남는다.
func press() -> void:
	var feet := body.global_position
	var rows: Array[Vector4] = [Vector4(feet.x,feet.y,feet.z,.62)]
	if not pits.is_empty() and flat(shovel_mark(),feet)<1.6:
		var mark := shovel_mark()
		rows.append(Vector4(mark.x,feet.y,mark.z,1.))
	if tray==null:
		for p: Vector3 in [(bundle.grips()[0]+bundle.grips()[1])*.5,bundle.middle(),bundle.parts["head"].global_position]:
			rows.append(Vector4(p.x,p.y,p.z,.5))
		if body.act==HareBody.Act.HAUL:
			slope.flatten(bundle.middle(),(bundle.grips()[0]+bundle.grips()[1])*.5-bundle.middle())
			var here := bundle.middle()
			if track.is_empty() or Vector2(track[-1][0],track[-1][1]).distance_to(Vector2(here.x,here.z))>.45:
				track.append([snappedf(here.x,.01),snappedf(here.z,.01)])
	rows.resize(mini(rows.size(),4))
	while rows.size()<4:
		rows.append(Vector4(0,-99,0,.1))
	slope.thicket.set_shader_parameter("press",rows)

# --- 기와 ---

func lift_tile(pit: HareGrave,n: int) -> void:
	if body.shovel.held:
		body.shovel.sling()
	stage = Stage.ROOF
	var from := pit.places[n]
	pit.lift(n)
	carried = loose_tile(from)
	body.busy = 1.25
	body.sound.play_made("tear",.5,1.4)
	var way := (body.global_position-from.origin)*Vector3(1,0,1)
	way = way.normalized() if way.length()>.1 else Vector3.BACK
	var out := way.cross(Vector3.UP)*(1. if grave.lifted.size()%2 else -1.)
	# 몸 앞 비스듬한 데에 내려놓는다. 바로 옆에 놓으면 손이 얼굴 앞을 스친다.
	var stack := Vector3(body.global_position.x,0,body.global_position.z)+out*(.62+.07*(grave.lifted.size()/2))-way*(.22+.05*grave.lifted.size())
	stack.y = ground_at(stack)+.05
	if pit.lifted.size()>1:
		shed(stack)
	var laid := Transform3D(Basis.from_euler(Vector3(dice.randf_range(-.2,.2),dice.randf()*TAU,dice.randf_range(-.2,.2))),stack)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(t: float) -> void:
		body.bend = sin(minf(t*1.3,1.)*PI*.5)*(1.-smoothstep(.5,.95,t))
		var w := smoothstep(.3,.88,t)
		var here := from.interpolate_with(laid,w)
		here.origin.y = lerpf(from.origin.y,laid.origin.y,w)+sin(w*PI)*.12+smoothstep(.12,.3,t)*.05*(1.-w)
		carried.global_transform = here
		var side := Vector3(cos(body.look.x),0,-sin(body.look.x))
		if t<.9:
			body.figure.grasp = [here.origin-side*.13,here.origin+side*.13]
		else:
			body.figure.grasp = []
		,0.,1.,1.2)
	tween.tween_callback(func() -> void:
		body.figure.grasp = []
		body.bend = 0.
		body.sound.play_made("tile",.3,1.25)
		if grave.lifted.size()==1:
			think("기와가 왜 여기서 나오지…"))

func loose_tile(at: Transform3D) -> MeshInstance3D:
	var one := MeshInstance3D.new()
	one.mesh = grave.tiles.mesh
	add_child(one)
	stacked.append(one)
	one.global_transform = at
	return one

# 한 장이 빠지면 맞물려 있던 옆의 것도 따라 나온다.
func shed(stack: Vector3) -> void:
	var with := 0
	while with<2 and grave.next_tile()>=0:
		var n := grave.next_tile()
		var from := grave.places[n]
		grave.lift(n)
		with += 1
		var to := Transform3D(Basis.from_euler(Vector3(dice.randf_range(-.2,.2),dice.randf()*TAU,dice.randf_range(-.2,.2))),stack+Vector3(dice.randf_range(-.12,.12),.035*with,dice.randf_range(-.12,.12)))
		var one := loose_tile(from)
		var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tween.tween_interval(.12*with)
		tween.tween_method(func(t: float) -> void:
			var at := from.interpolate_with(to,smoothstep(0.,1.,t))
			at.origin.y += sin(t*PI)*.16
			one.global_transform = at
			,0.,1.,.55)

func broke() -> void:
	body.sound.thud("wood",.9)
	body.sound.play_made("board",1.,.6)
	body.sense.hit(Vector3(0,-1.1,0),Vector3(-.5,0,.3),.5)
	fall_dust(grave.hole_middle(),60)
	stage = Stage.INSIDE
	slope.clear_round(grave.hole_middle(),.72)

func fall_dust(at: Vector3,_count: int) -> void:
	dust.global_position = at
	dust.emission_box_extents = Vector3(.4,.05,.35)
	dust.one_shot = true
	dust.restart()

# --- 집 안 ---

func inside_offers(here: Vector3) -> void:
	var up := here.y-house.position.y
	if grave.broken and up>HareSunkenHouse.LOFT-.3 and flat(here,grave.hole_middle())<1.05 and body.look.y>-.35:
		suggest("E  밖으로 올라가기",climb_out)
		return
	var c := HareSunkenHouse.HATCH.get_center()
	var hatch := house.spot(c.x,HareSunkenHouse.LOFT,c.y)
	if up>HareSunkenHouse.LOFT-.3 and flat(here,hatch)<1.15 and facing(hatch,.2):
		suggest("E  벽장으로 내려가기",climb_down)
		return
	if up<HareSunkenHouse.LOFT-.8 and up>HareSunkenHouse.FLOOR+.5 and flat(here,hatch)<.8:
		suggest("E  다락으로 올라가기",climb_loft)
		return
	if up<HareSunkenHouse.FLOOR+.3 and up>HareSunkenHouse.FLOOR-.2 and here.z>hatch.z+.3 and flat(here,hatch)<1.6 and facing(hatch+Vector3.DOWN*1.5,.3):
		suggest("E  벽장에 올라서기",climb_shelf)
		return
	if dropped and not HareStoryBag.has("circular") and flat(here,house.circular.global_position)<1.7 and up<HareSunkenHouse.FLOOR+.3:
		suggest("E  떨어진 것 보기",read_circular)
		return
	var hung := house.spot(HareSunkenHouse.BOARD.x,HareSunkenHouse.BOARD.y,HareSunkenHouse.BOARD.z)
	if not dropped and not HareStoryBag.has("circular") and flat(here,hung)<1.3 and facing(hung,.93):
		suggest("E  회람판 보기",read_circular)
		return
	var page := house.spot(HareSunkenHouse.DIARY.x,HareSunkenHouse.DIARY.y,HareSunkenHouse.DIARY.z)
	if flat(here,page)<1.3 and facing(page,.75) and up<HareSunkenHouse.FLOOR+.3:
		suggest("E  그림일기 보기",read_diary)
		return
	var door := house.spot(-3.15,HareSunkenHouse.YARD+1.,HareSunkenHouse.Z)
	if stage==Stage.INSIDE and tries<SHAKES and flat(here,door)<1.15 and up<HareSunkenHouse.FLOOR and facing(door,.5):
		suggest("E  문 열기" if tries==0 else "E  더 세게 당기기",try_door)
		return
	var pane := house.spot(-.525,HareSunkenHouse.FLOOR+1.25,-HareSunkenHouse.Z)
	if not spilled and flat(here,pane)<1.05 and up<HareSunkenHouse.FLOOR+.3 and facing(pane,.5):
		suggest("E  창문 열기",open_window)

# 구멍 턱을 짚고 다락 판자에 발을 디딘다.
func climb_in() -> void:
	if body.shovel.held:
		body.shovel.sling()
	var hole := grave.hole_middle()
	if body.climb_to(Vector3(hole.x,house.position.y+HareSunkenHouse.LOFT+.01,hole.z),2.1):
		body.sound.step("leaves",.4)

func climb_down() -> void:
	var c := HareSunkenHouse.HATCH.get_center()
	if not body.climb_to(house.spot(c.x,HareSunkenHouse.FLOOR+HareSunkenHouse.SHELF+.01,c.y),2.1):
		body.notice = "내려설 자리가 없음"

func climb_out() -> void:
	var middle := grave.hole_middle()
	var best := Vector3.INF
	var least := INF
	for i in range(112):
		var way := Vector2.from_angle(i/16.*TAU)
		var far := grave.hole.size*.5+Vector2.ONE*(.3+.13*(i/16))
		var p := Vector3(middle.x+way.x*far.x,0,middle.z+way.y*far.y)
		# 파낸 비탈에 발을 디디므로 몸 둘레의 가장 높은 흙에 맞춘다.
		p.y = ground_at(p)
		for by: Vector2 in [Vector2(.2,0),Vector2(-.2,0),Vector2(0,.2),Vector2(0,-.2)]:
			p.y = maxf(p.y,ground_at(p+Vector3(by.x,0,by.y))-.05)
		p.y += .05
		if not body.fits(p,HareBody.GIRTH,HareBody.TALL[HareBody.Pose.STAND]):
			continue
		# 구덩이 밖으로 한 번에 나가되 보는 쪽이면서 가까운 자리를 고른다.
		var cost := maxf(0.,slope.ground(p.x,p.z)-p.y-.12)*3.+.13*(i/16)-(p-middle).normalized().dot(-body.now.basis.z)*.3
		if cost<least:
			least = cost
			best = p
	if best.is_finite() and body.climb_to(best,1.9):
		quake = 0.
		if been and HareStoryBag.has("circular"):
			stage = Stage.OUT
	else:
		body.notice = "올라설 자리가 없음"

func climb_shelf() -> void:
	var c := HareSunkenHouse.HATCH.get_center()
	if not body.climb_to(house.spot(c.x,HareSunkenHouse.FLOOR+HareSunkenHouse.SHELF+.01,c.y),.9):
		body.notice = "올라설 자리가 없음"

func climb_loft() -> void:
	for by: Vector2 in [Vector2(.75,.1),Vector2(-.75,.1),Vector2(0,.75),Vector2(.6,.5),Vector2(-.6,.5)]:
		var c := HareSunkenHouse.HATCH.get_center()+by
		if body.climb_to(house.spot(c.x,HareSunkenHouse.LOFT+.01,c.y),1.5):
			return
	body.notice = "올라설 자리가 없음"

func read_circular() -> void:
	house.circular.visible = false
	HareStoryTell.of(self).found("circular","카사네 마을 회람판","윗동네  8월 둘째 주\n\n· 태풍이 온다고 합니다. 배수로 수문은 비 오는 날 꼭 열어 두세요. 잠그면 산이 물을 먹습니다.\n· 이번 주 수문 당번은 미나세 씨입니다.\n· 백중날 수박은 셋째 집에서 자릅니다.\n\n보신 분은 도장을 찍고 옆집으로 돌려 주세요.\n(도장이 세 개 찍혀 있다. 네 번째 칸은 비어 있다.)")
	think("카사네 마을… 여기가 마을이었어?")

func read_diary() -> void:
	HareStoryTell.of(self).found("diary","그림일기","8월 9일  매미를 네 마리 잡았다.\n8월 10일  치사네 집에서 잤다.\n8월 11일  비가 많이 온다. 산에서 우는 소리가 난다. 할머니가 산이 배부른 소리라고 했다.\n\n(그 뒤로는 빈 쪽이다.)","note")

# 문은 꿈쩍도 하지 않는다. 세 번째에, 창을 이미 열었으면 두 번째에 천장이 울기 시작한다.
func try_door() -> void:
	tries += 1
	body.busy = 1.2
	var leaf := house.door
	var grip := house.spot(-2.98,HareSunkenHouse.YARD+1.05,HareSunkenHouse.Z-.07)
	var hard := 1.+tries*.5
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(t: float) -> void:
		var pull := pow(absf(sin(t*PI*3.)),.7)*smoothstep(0.,.15,t)*smoothstep(1.,.85,t)
		leaf.position = Vector3(-.004*pull*hard,0,.003*sin(t*70.)*pull)
		body.figure.grasp = [grip+Vector3(.0,.1,-.01),grip+Vector3(.02,-.12,-.01)]
		if fmod(t,.333)<.03:
			body.sense.hit(Vector3(-.3*hard,-.05,0),Vector3(0,.12,.1*hard),.08*hard)
		,0.,1.,1.15)
	tween.tween_callback(func() -> void:
		body.figure.grasp = []
		leaf.position = Vector3.ZERO
		think("안 열린다." if tries==1 else "흙으로 막혀 있는 듯하다."))
	for i in range(3):
		get_tree().create_timer(.1+i*.36,true,true).timeout.connect(func() -> void:
			body.sound.play_made("door_stuck",minf(.45+.12*tries,.9),.9)
			body.sound.play_made("tear",.25+.1*tries,.8))
	fall_dust(house.spot(-3.1,HareSunkenHouse.YARD+1.95,HareSunkenHouse.Z-.15),20)
	if tries>=2 and not dropped and not HareStoryBag.has("circular"):
		drop_circular()
	if tries>=SHAKES or tries>=2 and spilled:
		stir()

func drop_circular() -> void:
	dropped = true
	var one := house.circular
	var from := one.transform
	var to := Transform3D(Basis.from_euler(Vector3(-PI*.5,0,.5)),Vector3(-2.75,HareSunkenHouse.YARD+.02,HareSunkenHouse.Z-.75))
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_interval(.7)
	tween.tween_method(func(t: float) -> void:
		one.transform = from.interpolate_with(to,t)
		one.position.y = lerpf(from.origin.y,to.origin.y,t*t),0.,1.,.42)
	tween.tween_callback(func() -> void:
		body.sound.thud("wood",.55)
		body.sound.play_made("board",.4,1.4))

# 집이 울 때 구멍 옆에 둔 시체가 흙과 함께 미끄러져 들어와 벽장 앞에 앉는다. 등 뒤에서 소리만 난다.
func slide_in() -> void:
	slid = true
	var c := HareSunkenHouse.HATCH.get_center()
	var at := Transform3D(Basis(Vector3.RIGHT,-.1),house.spot(c.x,HareSunkenHouse.FLOOR-.76,-.66))
	bundle.still(true)
	seat = at
	bundle.fold(at,1.42,.35)
	bundle.arms(at,1.25,.35,.2)
	var head: RigidBody3D = bundle.parts["head"]
	head.transform = at*bundle.about(bundle.where("neck_01"),.62)*(bundle.rests["head"] as Transform3D)
	# 위에는 몸이 쓸고 간 자국이 구멍까지 이어진다.
	var hole := grave.hole_middle()
	if not track.is_empty():
		var from := Vector3(track[-1][0],0,track[-1][1])
		var way := (hole-from)*Vector3(1,0,1)
		for i in range(ceili(way.length()/.45)):
			slope.flatten(from+way.normalized()*i*.45,way,.5)
			track.append([snappedf(from.x+way.normalized().x*i*.45,.01),snappedf(from.z+way.normalized().z*i*.45,.01)])
	for i in range(22):
		var clod := lump_at(house.spot(c.x+dice.randf_range(-.4,.4),HareSunkenHouse.FLOOR+dice.randf_range(.7,2.3),-.75+dice.randf_range(0.,.5)),dice.randf_range(.015,.06))
		clod.linear_velocity = Vector3(dice.randf_range(-.4,.4),-1.,dice.randf_range(.2,1.4))
	HareStoryBank.play(self,"slump",0.,house.spot(c.x,HareSunkenHouse.FLOOR+.6,-.7))
	body.sense.hit(Vector3(0,-.5,-.3),Vector3(-.3,0,.1),.45)

func look_up() -> void:
	var face: Vector3 = bundle.parts["head"].global_position
	if not noticed:
		noticed = flat(body.global_position,face)<3.6 and facing(face,.86)
		return
	if facing(face,.3) and low_floor():
		return
	stirred = true
	bundle.arms(seat,.75,.9,.75)
	var by := seat.affine_inverse()*body.now.origin
	var turn := Basis(Vector3.UP,clampf(atan2(by.x,by.z),-.9,.9))*Basis(Vector3.RIGHT,-.42)
	var head: RigidBody3D = bundle.parts["head"]
	head.transform = seat*bundle.around(bundle.where("neck_01"),turn)*(bundle.rests["head"] as Transform3D)
	HareStoryBank.play(self,"cloth",5.,face)
	HareStoryBank.play(self,"crumbs",0.,face)

func startle() -> void:
	if slid and not stirred and not lowered and stage<Stage.COVER:
		look_up()
	if slid or not been or grave==null or not HareStoryBag.has("circular") or quake<1.2:
		return
	# 벽장을 보고 있지 않고 멀찍이 있을 때만
	var c := HareSunkenHouse.HATCH.get_center()
	var front := house.spot(c.x,HareSunkenHouse.FLOOR+.7,-.7)
	if low_floor() and flat(body.global_position,front)>1.9 and not facing(front,.55):
		slide_in()

## 덮은 흙을 버릇처럼 두 번 토닥인다. 손을 떼면 밑에서 누가 두 번 두드린다.
func pat_down() -> void:
	if body.shovel.held:
		body.shovel.sling()
	body.busy = 7.4
	guide.hint = ""
	var spot := grave.hole_middle()
	spot.y = grave.height(spot)+.03
	var by := (spot-body.global_position)*Vector3(1,0,1)
	if by.length()>.75:
		spot = body.global_position+by.normalized()*.75
		spot.y = ground_at(spot)+.03
	var side := Vector3(cos(body.look.x),0,-sin(body.look.x))
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var hit := [0]
	tween.tween_method(func(t: float) -> void:
		watch(spot)
		body.bend = .95*smoothstep(0.,.14,t)*(1.-smoothstep(.86,1.,t))
		var pat := 0.
		for beat: float in [.27,.336]:
			pat = maxf(pat,smoothstep(beat-.055,beat-.02,t)*(1.-smoothstep(beat-.015,beat,t)))
		if t>.27+.066*hit[0] and hit[0]<2:
			hit[0] += 1
			# 소리 한 벌에 두 번이 다 들어 있다.
			if hit[0]==1:
				HareStoryBank.play(self,"pat")
			body.sense.hit(Vector3(0,-.1,0),Vector3(-.05,0,0),0.)
		body.figure.grasp.clear()
		if t>.1 and t<.6:
			body.figure.grasp.append_array([spot-side*.12+Vector3.UP*.16*pat,spot+side*.12+Vector3.UP*.16*pat]),0.,1.,6.8)
	tween.tween_callback(func() -> void:
		body.figure.grasp = []
		body.bend = 0.
		patted = true)
	await get_tree().create_timer(4.6,false,true).timeout
	HareStoryBank.play(self,"knock_soil")
	for k in range(2):
		body.sense.hit(Vector3(0,.25,.2),Vector3(.2,0,0),.3)
		grave.heave(.03+.045*k)
		await get_tree().create_timer(.7,false,true).timeout

func stir() -> void:
	tries = SHAKES
	quake = .01
	quake_next = clock+.6

# 뻑뻑한 창을 옆으로 밀면 눌려 있던 흙이 방 안으로 쏟아진다.
func open_window() -> void:
	spilled = true
	body.busy = 3.6
	var pane := house.window
	var edge := house.spot(-.86,HareSunkenHouse.FLOOR+1.28,-HareSunkenHouse.Z+.1)
	var state := {"poured":0,"shown":-1.}
	for beat: float in [.15,.6,1.02]:
		get_tree().create_timer(beat,true,true).timeout.connect(func() -> void:
			body.sound.play_made("door_stuck",.4,1.)
			body.sound.play_made("tear",.3,.8)
			body.sense.hit(Vector3(.3,-.05,0),Vector3(0,-.1,-.1),.08))
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(t: float) -> void:
		# 두 번은 꿈틀거리기만 하고 세 번째에 확 밀린다.
		var give := .012*smoothstep(.15,.3,t)+.02*smoothstep(.6,.75,t)+.56*smoothstep(1.02,1.3,t)
		pane.position = Vector3(give,0,.003*sin(t*60.)*(1.-smoothstep(1.2,1.4,t)))
		if t<1.34:
			var at := edge+Vector3(give,0,0)
			body.figure.grasp = [at+Vector3(-.0,.1,0),at+Vector3(.05,-.12,0)]
		else:
			body.figure.grasp = []
		var grown := smoothstep(1.2,2.9,t)
		if grown>0. and grown-state.shown>.035 or grown>=1. and state.shown<1.:
			state.shown = grown
			house.spill(maxf(grown,.02))
		while state.poured<int(64*smoothstep(1.15,2.6,t)):
			state.poured += 1
			var clod := lump_at(house.spot(dice.randf_range(-.84,-.3),HareSunkenHouse.FLOOR+dice.randf_range(.8,1.6),-HareSunkenHouse.Z+.07),dice.randf_range(.016,.06))
			clod.linear_velocity = Vector3(dice.randf_range(-.5,.5),dice.randf_range(-.4,.5),dice.randf_range(.9,2.6))
		# 밀려오는 흙에 뒷걸음친다.
		if t>1.2 and body.global_position.z<house.position.z-HareSunkenHouse.Z+1.32:
			body.move_and_collide(Vector3(0,0,.022))
		,0.,3.2,3.2)
	get_tree().create_timer(1.18,true,true).timeout.connect(func() -> void:
		body.sound.thud("leaves",1.)
		body.sound.play_made("tear",1.,.45)
		body.sense.hit(Vector3(0,.2,.9),Vector3(.5,0,.2),.4)
		fall_dust(house.spot(-.6,HareSunkenHouse.FLOOR+1.5,-HareSunkenHouse.Z+.3),40))
	for beat: float in [1.5,1.8,2.2]:
		get_tree().create_timer(beat,true,true).timeout.connect(func() -> void:
			body.sound.step("dirt",.9)
			body.sound.play_made("tear",.6,.6))
	tween.tween_callback(func() -> void:
		think("창밖이 전부 흙이다.")
		if tries>=2:
			stir())

# 흔들릴 뿐 무너지지는 않는다. 밖으로 나가면 멎는다.
func shake(dt: float) -> void:
	shaken = maxf(0.,shaken-dt)
	if quake<=0.:
		return
	quake += dt
	startle()
	if clock>=quake_next:
		shaken = 2.7
		quake_next = clock+dice.randf_range(5.,7.5)
		# 들보가 버티는 소리와 떨어지는 흙 부스러기. 낮은 울림은 넣지 않는다.
		HareStoryBank.play(self,"strain",4.,body.global_position+Vector3(dice.randf_range(-1.5,1.5),2.,dice.randf_range(-1.5,1.5)))
		HareStoryBank.play(self,"crumbs",3.,body.global_position+Vector3(dice.randf_range(-1.5,1.5),.6,-1.))
		dust.one_shot = true
		dust.emission_box_extents = Vector3(2.6,.02,2.2)
		dust.global_position = Vector3(body.global_position.x,house.position.y+HareSunkenHouse.LOFT-.08 if low_floor() else grave.plane(body.global_position.z)-.2,body.global_position.z)
		dust.restart()
		for i in range(5):
			crumb()
	if shaken>0.:
		body.sense.tremble(.62*smoothstep(0.,.8,shaken)*smoothstep(2.7,2.3,shaken)+.12)

func low_floor() -> bool:
	return body.global_position.y<house.position.y+HareSunkenHouse.LOFT-.5

func crumb() -> void:
	var p := body.global_position+Vector3(dice.randf_range(-1.6,1.6),0,dice.randf_range(-1.6,1.6))
	p.x = clampf(p.x,house.position.x-4.2,house.position.x+4.2)
	p.z = clampf(p.z,house.position.z-2.4,house.position.z+2.4)
	p.y = house.position.y+HareSunkenHouse.LOFT-.14 if low_floor() else grave.plane(p.z)-.25
	lump_at(p,dice.randf_range(.012,.035))

func lump_at(p: Vector3,r: float) -> RigidBody3D:
	var clod := RigidBody3D.new()
	clod.mass = .3
	clod.collision_layer = 4
	clod.set_meta("surface","dirt")
	var shape := SphereShape3D.new()
	shape.radius = r
	var holder := CollisionShape3D.new()
	holder.shape = shape
	clod.add_child(holder)
	var shown := MeshInstance3D.new()
	shown.mesh = HareBodyShovel.crumble(dice.randi()%4)
	shown.scale = Vector3(r,r*.8,r)
	shown.material_override = HareForm.skin(HareSunkenHouse.DAMP,true)
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	clod.add_child(shown)
	add_child(clod)
	clod.global_position = p
	return clod

# --- 두고 덮기 ---

func nearest(p: Vector3) -> float:
	var best := INF
	for q in bundle.spots():
		best = minf(best,flat(p,q))
	return best

## 몸을 곧게 편 자리. feet 는 발끝, up 은 발에서 머리 쪽
func straight(feet: Vector3,up: Vector3) -> void:
	var y := up.normalized()
	var z := (Vector3.UP-y*y.y).normalized() if absf(y.y)<.999 else Vector3.FORWARD
	var at := Transform3D(Basis(y.cross(z),y,z),feet)
	bundle.fold(at,0.,0.)
	bundle.arms(at,1.38,.12,.06)

## 울퉁불퉁한 흙 위에 얹히게 기울기와 높이를 맞춘 발 자리와 머리 쪽(y).
func lie_on(feet: Vector3,way: Vector3) -> Transform3D:
	var lean := (ground_at(feet+way*1.5)-ground_at(feet+way*.1))/1.4
	var across := Vector3(way.z,0,-way.x)*.12
	var base := -INF
	for i in range(9):
		var far := i*.21
		for off: Vector3 in [-across,across]:
			base = maxf(base,ground_at(feet+way*far+off)-lean*far)
	var up := (way+Vector3.UP*lean).normalized()
	return Transform3D(Basis(across.normalized(),up,across.normalized().cross(up)),Vector3(feet.x,base+.12,feet.z))

## 구멍 쪽으로 난 가로 방향. 시체가 있는 쪽에서 구멍으로 넣되 그쪽에 나무가 서 있으면 건너편에서 넣는다.
func inward() -> Vector3:
	var hole := grave.hole_middle()
	var out := 1. if bundle.middle().x>hole.x else -1.
	for far: float in [.7,1.1,1.5,1.9]:
		if slope.trunk_near(Vector2(hole.x+out*far,hole.z))<.32:
			return Vector3(out,0,0)
	return Vector3(-out,0,0)

## 시체 쪽으로 고개를 돌린다.
func watch(p: Vector3) -> void:
	var by := p-body.now.origin
	body.look.x = lerp_angle(body.look.x,atan2(-by.x,-by.z),.05)
	body.facing = body.look.x
	body.look.y = lerpf(body.look.y,clampf(atan2(by.y,Vector2(by.x,by.z).length()),-1.1,-.3),.05)

# 몸이 지나갈 자리에 빼 둔 기와는 손으로 옆에 밀어 놓는다.
func clear_tiles(hole: Vector3,up: Vector3) -> void:
	var n := 0
	for one in stacked:
		var by := one.global_position-hole
		if absf(by.z)>.55 or by.x*up.x<-.3:
			continue
		var side := 1. if by.z>0. else -1.
		var at := one.global_position
		at.z = hole.z+side*(.72+.05*(n%3))
		at.y = ground_at(at)+.05+.03*(n%3)
		create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(one,"global_position",at,.35+.08*n).set_trans(Tween.TRANS_SINE)
		n += 1
	if n>0:
		body.sound.play_made("tile",.35,1.1)

## 두 손으로 몸의 그 자리를 받친다. 멀면 놓는다.
func hold(p: Vector3,on: bool) -> void:
	body.figure.grasp.clear()
	if on and p.distance_to(body.now.origin)<1.5:
		# 눌러 박히지 않게 가슴 위에 얹는다. 왼손은 보는 쪽에서 왼쪽을 잡는다.
		var side := Vector3(cos(body.look.x),0,-sin(body.look.x))
		body.figure.grasp.append_array([p-side*.13+Vector3.UP*.15,p+side*.13+Vector3.UP*.15])

# 발을 구멍 쪽으로 두고 곧게 눕힌다. 주인공은 어깨 옆으로 옮겨 앉는다.
func lay_straight() -> void:
	laid = true
	if body.shovel.held:
		body.shovel.sling()
	var hole := grave.hole_middle()
	side_in = inward()
	var to := side_in
	var feet := hole-to*(grave.hole.size.x*.5+.02)
	# 먼저 있던 자리에서 팔다리를 펴고, 어깨를 잡아 발끝이 구멍을 보게 통째로 돌린다.
	var two := bundle.grips()
	var first: Vector3 = (two[0]+two[1])*.5
	var lies: Vector3 = (bundle.parts["head"].global_position-first)*Vector3(1,0,1)
	var turned := atan2(lies.x,lies.z)
	var aimed := atan2(-to.x,-to.z)
	bundle.still(true)
	var from := {}
	for label: String in bundle.parts:
		from[label] = bundle.parts[label].global_transform
	# 떨어져 있으면 그만큼 더 끌어다 놓는다.
	var long := 3.6+clampf(flat(first,feet)-1.5,0.,6.)*.6
	body.busy = long+.1
	var start := body.global_position
	var hand := signf(start.z-hole.z)*signf(-to.x)
	if hand==0.:
		hand = 1.
	var beside := feet-to*1.28+Vector3(0,0,-.62*signf(to.x)*hand)
	if slope.trunk_near(Vector2(beside.x,beside.z))<.27:
		hand = -hand
	var set_to := func(t: float) -> void:
		var swing := smoothstep(.38,.96,t)
		var angle := lerp_angle(turned,aimed,swing)
		var lie := lie_on(first.lerp(feet,swing),Vector3(sin(angle),0,cos(angle)))
		straight(lie.origin,lie.basis.y)
		# 몸이 놓이고 쓸고 간 자리의 풀은 발치부터 차례로 눕는다.
		slope.flatten(lie.origin+lie.basis.y*minf(t*12.,4.2)*.42,lie.basis.y,.5)
		if swing>0.:
			slope.flatten(lie.origin+lie.basis.y*fmod(t*37.,1.)*1.8,lie.basis.y,.45)
		var w := smoothstep(.08,.42,t)
		if w<1.:
			for label: String in bundle.parts:
				bundle.parts[label].global_transform = (from[label] as Transform3D).interpolate_with(bundle.parts[label].global_transform,w)
		var up := lie.basis.y
		var side := Vector3(up.z,0,-up.x).normalized()*hand
		var at := start.lerp(lie.origin+up*1.28+side*.62,smoothstep(.0,.42,t))
		var hit := body.ray(at*Vector3(1,0,1)+Vector3.UP*(start.y+1.),at*Vector3(1,0,1)+Vector3.UP*(start.y-1.5))
		at.y = (hit.position.y if not hit.is_empty() else ground_at(at))+.02
		body.global_position = at
		body.velocity = Vector3.ZERO
		body.bend = .45*smoothstep(.22,.4,t)*(1.-smoothstep(.9,1.,t))
		body.figure.aside = .62*body.bend/.45
		var chest: Vector3 = bundle.parts["chest"].global_position
		watch(chest-up*.25)
		hold(chest-up*.12,t>.32 and t<.92)
	clear_tiles(hole,-to)
	set_to.call(0.)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(set_to,0.,1.,long)
	tween.tween_callback(func() -> void:
		body.bend = 0.
		body.figure.grasp = [])
	body.sound.thud("leaves",.35)

# 겨드랑이를 받치고 발부터 비스듬히 내려 다락 판자에 곧게 눕힌다.
func lower_in() -> void:
	lowered = true
	body.busy = 5.2
	var hole := grave.hole_middle()
	var to := side_in
	var up: Vector3 = (bundle.parts["head"].global_position-bundle.parts["hip"].global_position).normalized()
	var two := bundle.grips()
	var feet := (two[0]+two[1])*.5-up*.12
	# 몸이 구덩이 옆 흙에 파묻히지 않을 만큼 세운다.
	var clear := .3
	for i in range(2,9):
		var far := i*.2
		clear = maxf(clear,atan2(ground_at(hole-to*far)+.14-hole.y-.13,far))
	clear = minf(clear,1.2)
	var steep := maxf(.92,clear)
	var tall := hole.y-(house.position.y+HareSunkenHouse.LOFT)-.12
	var deep := tall/sin(steep)
	var tilted := func(angle: float) -> Vector3: return -to*cos(angle)+Vector3.UP*sin(angle)
	var stood := body.global_position
	var landed: Vector3 = hole-(tilted.call(steep) as Vector3)*deep
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(t: float) -> void:
		var a := smoothstep(0.,.2,t)
		var b := smoothstep(.14,.68,t)
		var c := smoothstep(.70,.95,t)
		var angle := lerpf(clear,steep,smoothstep(.1,.5,t))*(1.-c)
		var line: Vector3 = tilted.call(angle)
		var at := hole+Vector3.UP*.13*(1.-b)-line*lerpf(.12,deep,b)
		at = at.lerp(landed+to*.12,c)
		straight(feet.lerp(at,a)+Vector3.UP*sin(a*PI)*.12,up.slerp(line,a))
		body.bend = .45*smoothstep(0.,.12,t)*(1.-smoothstep(.74,.9,t))
		body.figure.aside = .62*body.bend/.45
		var chest: Vector3 = bundle.parts["chest"].global_position
		# 어깨를 받친 채 몸을 따라 구멍 옆까지 옮겨 앉는다.
		var by := stood+to*clampf((chest-stood).dot(to)+.1,0.,maxf(0.,(hole-stood).dot(to)-.05))
		by.y = body.global_position.y
		var hit := body.ray(by+Vector3.UP,by+Vector3.DOWN*1.5)
		if not hit.is_empty() and t<.75:
			by.y = hit.position.y+.02
			body.global_position = body.global_position.lerp(by,.12)
			body.velocity = Vector3.ZERO
		hold(chest-line*.18,t<.68)
		watch(hole.lerp(chest,.55))
		,0.,1.,5.)
	tween.tween_callback(func() -> void:
		body.bend = 0.
		body.figure.grasp = [])
	for beat: Array in [[.8,"leaves",.3],[2.,"leaves",.35],[3.3,"wood",.4],[4.6,"wood",.55]]:
		get_tree().create_timer(beat[0],true,true).timeout.connect(func() -> void:
			body.sound.thud(beat[1],beat[2])
			body.sense.hit(Vector3(0,-.25,-.1),Vector3(-.1,0,.05),.08))

func close_roof() -> void:
	body.busy = 3.4
	var left := grave.block.duplicate()
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(t: float) -> void: body.bend = smoothstep(0.,.15,t)*smoothstep(1.,.9,t),0.,1.,3.3)
	for i in range(left.size()):
		get_tree().create_timer(.5+i*.29,true,true).timeout.connect(func() -> void:
			grave.close_over(left[i])
			if not stacked.is_empty():
				stacked.pop_back().queue_free()
			body.sound.play_made("tile" if i%3 else "board",.35,1.1)
			body.sense.hit(Vector3(0,-.12,0),Vector3(-.05,0,.08*(1. if i%2 else -1.)),0.)
			if i==left.size()-1:
				stage = Stage.COVER)

func follow(dt: float) -> void:
	if grave==null and body.act==HareBody.Act.WALK and pits.any(func(pit: HareGrave) -> bool: return pit.kind==HareGrave.Kind.ROOTS and pit.knocks>=3):
		think("나무 밑이라 뿌리가 많네.")
	var goal: float = [0.,.12,.34,.42,.5,.62,.8,1.][stage]
	if stage==Stage.HAUL:
		goal = lerpf(.0,.2,clampf(-body.global_position.z/28.,0.,1.))
	day = move_toward(day,goal,dt*.02)
	if clock>bird_next and under<.5:
		bird_next = clock+lerpf(14.,3.5,day)*dice.randf_range(.6,1.4)
		birds.stream = body.sound.clip("res://assets/audio/animals/sparrow_%d.ogg"%(dice.randi()%12))
		birds.volume_db = lerpf(-34.,-19.,day)+dice.randf_range(-4.,2.)
		birds.pitch_scale = dice.randf_range(.8,1.1)
		birds.play()
	if stage==Stage.COVER and grave.filled>filled:
		filled = grave.filled
		covered = grave.buried_by()>.11 and grave.bare(.05).size()<=5
	if stage==Stage.COVER and patted:
		remember()
		stage = Stage.END
	if stage==Stage.END and over<6.:
		over += dt
		guide.veil.color.a = smoothstep(2.5,5.5,over)
		if over>=6.:
			finished.emit()

## 그날 판 구덩이와 끌고 간 자국을 남긴다. 다시 찾는 장면(story/again)이 같은 산에 그대로 되살린다.
func remember() -> void:
	var left: Array = []
	for one in stacked:
		left.append([snappedf(one.global_position.x,.01),snappedf(one.global_position.z,.01)])
	HareStoryBag.deeds["grave"] = {"pit":grave.keep(),"track":track,"tiles":left}
