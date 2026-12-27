class_name HareDawn extends Node3D
## 새벽 산. 갓길의 차에서 숲길을 올라 빈터를 파고, 땅속의 집에 들어갔다 나와 도로 덮는 데까지.
## 켜기: Godot --path game res://story/mountain/Dawn.tscn
enum Stage { CAR, HAUL, DIG, ROOF, INSIDE, OUT, COVER, END }
const SHAKES := 3
## 주인공 몸만 있는 그림 층
const FIGURE := 4
var stage := Stage.CAR
var body: HareBody
var slope := HareSlope.new()
var grave := HareGrave.new()
var house := HareSunkenHouse.new()
var bundle := HareBundle.new()
var car := HareStoryCar.new()
var guide := HareStoryPrompt.new()
var air: Environment
var sun: DirectionalLight3D
var torch: SpotLight3D
var glow: OmniLight3D
var bounce: OmniLight3D
var hole_light: SpotLight3D
var dust: CPUParticles3D
var motes: CPUParticles3D
var rumble: AudioStreamPlayer
var birds: AudioStreamPlayer
var tint: ProceduralSkyMaterial
## 짐칸 받침이 쓰는 충돌 층
const TRAY := 32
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
var stowed: Node3D
var pushes := 0
var carried: MeshInstance3D
## 걷어서 옆에 쌓아 둔 기와. 덮을 때 하나씩 도로 쓴다.
var stacked: Array[MeshInstance3D] = []
var over := 0.
var clock := 0.
var bird_next := 6.
var dice := RandomNumberGenerator.new()

func _ready() -> void:
	dice.seed = 2
	weather()
	add_child(slope)
	slope.build(HareGrave.area())
	add_child(grave)
	grave.build(slope)
	add_child(house)
	house.build()
	add_child(car)
	car.position = Vector3(5.7,.02,-3.95)
	car.rotation.y = -PI/2.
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
	body = HareBody.new()
	add_child(body)
	body.place(Vector3(.9,.06,-1.6),-2.05)
	body.use = use
	for shown: MeshInstance3D in body.figure.find_children("*","MeshInstance3D",true,false):
		shown.layers = FIGURE
	stow_shovel()
	lights()
	guide.body = body
	add_child(guide)
	grave.opened.connect(broke)
	grave.cracked.connect(func() -> void: fall_dust(grave.hole_middle()+Vector3.UP*.2,14))
	if "--play" in OS.get_cmdline_user_args():
		var pilot: Node = load("res://tests/BodyPlay.gd").new()
		pilot.set("yard",self)
		add_child(pilot)
	elif "--check" in OS.get_cmdline_user_args():
		var checker: Node = load("res://tests/CheckBody.gd").new()
		checker.set("yard",self)
		add_child(checker)

## 마구 누르기 검사가 시작할 자리와 벗어나면 안 되는 범위
func starts() -> Array[Vector3]:
	var out: Array[Vector3] = [Vector3(1,.1,-1.6),Vector3(-6,.1,1)]
	for far: float in [8.,20.,30.,38.]:
		var p := slope.on_trail(far)
		out.append(Vector3(p.x,slope.ground(p.x,p.y)+.12,p.y))
	for p: Vector3 in [Vector3(0,HareSunkenHouse.FLOOR,1),Vector3(3,HareSunkenHouse.FLOOR,-.5),Vector3(-3.2,HareSunkenHouse.YARD,0),Vector3(-1,HareSunkenHouse.LOFT,.4)]:
		out.append(house.at(p.x,p.y+.06,p.z))
	return out

func room() -> AABB:
	return AABB(Vector3(-27,-4,-56),Vector3(54,40,61))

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
	air.ambient_light_energy = lerpf(.6,1.,d)*lerpf(1.,.02,under)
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
	soften()
	rumble = AudioStreamPlayer.new()
	rumble.stream = growl()
	add_child(rumble)
	birds = AudioStreamPlayer.new()
	birds.volume_db = -20.
	add_child(birds)

# 삽질과 울림이 겹칠 때 소리가 찢어지지 않게 끝에서 눌러 준다. 장면을 나가면 뺀다.
func soften() -> void:
	var limit := AudioEffectHardLimiter.new()
	limit.pre_gain_db = -5.
	limit.ceiling_db = -1.
	AudioServer.add_bus_effect(0,limit)
	tree_exited.connect(func() -> void:
		for i in range(AudioServer.get_bus_effect_count(0)):
			if AudioServer.get_bus_effect(0,i)==limit:
				AudioServer.remove_bus_effect(0,i)
				return)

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
	made.scale_amount_min = .3
	made.scale_amount_max = 1.5
	var bit := SphereMesh.new()
	bit.radius = size
	bit.height = size*2.
	bit.radial_segments = 5
	bit.rings = 3
	var skin := StandardMaterial3D.new()
	skin.albedo_color = color
	skin.roughness = 1.
	skin.ao_enabled = true
	skin.ao_texture = HareForm.night()
	bit.material = skin
	made.mesh = bit
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(made)
	return made

# 낮게 두두두 울리는 소리. 흙 무게가 들보를 누르는 소리와 삐걱임을 겹친다.
func growl() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate*3.4)
	var bytes := PackedByteArray()
	bytes.resize(count*2)
	var low := 0.
	var lower := 0.
	var phase := 0.
	for i in range(count):
		var t := i/float(rate)
		low = lerpf(low,dice.randf_range(-1,1),.045)
		lower = lerpf(lower,low,.05)
		var knock := pow(absf(sin(PI*t*(7.5+sin(t*2.)*1.3))),5.)
		var shape := smoothstep(0.,.35,t)*smoothstep(3.4,1.9,t)
		var creak := 0.
		for from: float in [.5,1.35,2.2]:
			var c := (t-from)/.55
			if c>0. and c<1.:
				phase += (95.+140.*c+30.*sin(c*11.))/rate
				creak += (fposmod(phase,1.)*2.-1.)*sin(c*PI)*.085*(.4+.6*absf(sin(c*70.)))
		var value := (low-lower)*2.6*(.3+knock)*shape+lower*5.*shape+creak
		bytes.encode_s16(i*2,int(clampf(value,-1.,1.)*30000))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = rate
	sound.data = bytes
	return sound

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_L:
		torch.visible = not torch.visible
		bounce.visible = torch.visible
		glow.visible = torch.visible
		body.sound.step("metal",.12)

# 손전등은 가슴에 꽂아 두 손이 빈다. 고개보다 조금 늦게 따라온다.
func _process(dt: float) -> void:
	var eye := body.camera.global_transform
	var chest := eye.origin+eye.basis.y*-.16+eye.basis.x*.1-eye.basis.z*.12
	var goal := (eye.basis*Basis(Vector3.RIGHT,-.07)).orthonormalized()
	var soft := 1.-exp(-11.*dt)
	torch.global_transform = Transform3D(torch.global_basis.orthonormalized().slerp(goal,soft),chest)
	glow.global_position = eye.origin-eye.basis.z*1.15+Vector3.UP*.1+eye.basis.x*.45
	var inside := 1. if in_house(body.camera.global_position) else 0.
	under = move_toward(under,inside,dt*1.6)
	brighten()
	bounce.light_energy = lerpf(.3,1.3,under)
	motes.emitting = under>.5
	motes.global_position = eye.origin-eye.basis.z*1.6
	hole_light.light_energy = lerpf(1.2,4.,day) if grave.broken else 0.

func in_house(p: Vector3) -> bool:
	return absf(p.x-house.middle.x)<HareSunkenHouse.X and absf(p.z-house.middle.y)<HareSunkenHouse.Z and p.y<grave.plane(p.z)-HareGrave.DECK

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
	var hit := body.ray(eye,eye-body.now.basis.z*2.6)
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
	shake(dt)
	drop_in(dt)
	body.collision_mask = 1|(16 if stage==Stage.OUT else 0)|(2 if body.act!=HareBody.Act.HAUL and not close_to_bundle(.36) else 0)
	if body.act==HareBody.Act.HAUL:
		guide.hint = "WASD  끌기    E  놓기"
		return
	if body.act!=HareBody.Act.WALK or body.busy>0.:
		return
	choose()

# 구멍에 발이 빠지면 앞으로 날아가거나 턱에 얹히지 않고 가운데로 내려선다.
func drop_in(dt: float) -> void:
	if body.act not in [HareBody.Act.WALK,HareBody.Act.AIR] or body.velocity.y>.5:
		return
	var here := body.global_position
	if grave.broken and stage<Stage.OUT and grave.over_hole(here,0. if body.is_on_floor() else .12) and here.y>HareSunkenHouse.LOFT+.05:
		if body.shovel.held:
			set_shovel_by(grave.hole_middle())
		draw_to(grave.hole_middle(),dt)
	# 다락에 내려서면 허리를 굽힌다. 선 채로는 구멍 턱에 머리가 걸려 움직이지 못한다.
	if body.pose==HareBody.Pose.STAND and body.is_on_floor() and here.y>HareSunkenHouse.LOFT-.1 and in_house(here+Vector3.UP*.3):
		body.set_pose(HareBody.Pose.CROUCH)
	var hatch := HareSunkenHouse.HATCH
	var spot := Vector2(here.x-house.middle.x,here.z-house.middle.y)
	if hatch.grow(-.06).has_point(spot) and here.y>HareSunkenHouse.FLOOR+HareSunkenHouse.SHELF+.05 and here.y<HareSunkenHouse.LOFT+.5:
		draw_to(house.at(hatch.get_center().x,0,hatch.get_center().y),dt)

func draw_to(p: Vector3,dt: float) -> void:
	var by := p-body.global_position
	var level := Vector2(body.velocity.x,body.velocity.z).move_toward(Vector2(by.x,by.z)*5.,26.*dt)
	body.velocity.x = level.x
	body.velocity.z = level.y
	# 턱을 두 손으로 짚고 몸을 내린다.
	if body.is_on_floor():
		body.velocity.y = minf(body.velocity.y,-.5)
	else:
		body.velocity.y = maxf(body.velocity.y,-1.9)

# 두 손을 써야 할 때 삽을 구멍 옆 땅에 꽂아 둔다.
func set_shovel_by(p: Vector3) -> void:
	var out := Vector3(1.05 if body.global_position.x>=p.x-.2 else -1.05,0,.1)
	p += out
	p.y = (grave.height(p) if HareGrave.area().has_point(Vector2(p.x,p.z)) else slope.ground(p.x,p.z))-.16
	body.shovel.leave_at(p,Vector3(.16,1.,.1))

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
	var hole := grave.hole_middle() if grave.block.size()>0 else Vector3.INF
	if stage==Stage.OUT and grave.broken:
		if bundle.middle().y<hole.y-.35 and highest()<hole.y+.05:
			if flat(here,hole)<1.9 and not grave.over_hole(here,.1):
				suggest("E  판자와 기와 도로 덮기",close_roof)
			return
		if nearest(hole)<1.35 and close_to_bundle(1.1):
			suggest("E  구멍으로 밀어 넣기",shove_in)
			return
	if stowed and flat(here,clearing())<4.6 and close_to_bundle(1.):
		suggest("E  삽 빼 들기",take_shovel)
		return
	if stage in [Stage.DIG,Stage.ROOF] and grave.patch_near(here):
		var n := grave.pick(looked())
		if n>=0:
			suggest("E  기와 들어내기",lift_tile.bind(n))
			return
	if body.shovel.held:
		if stage==Stage.COVER:
			guide.hint = "F  흙 떠서 덮기"
		elif stage in [Stage.DIG,Stage.ROOF] and grave.inside(here):
			guide.hint = "F  땅 파기" if not grave.ready_to_break() else "F  판자 깨기"
		return
	if trunk_ready and flat(here,ankles)<1.25 and absf(ankles.y-here.y)<1.4 and facing(ankles,.1) and stage<Stage.COVER:
		suggest("E  발목 잡고 끌기",grab_bundle)

func clearing() -> Vector3:
	return Vector3(HareSlope.REST.x,HareSlope.TOP,HareSlope.REST.y)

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
	body.haul.begin(bundle)

# 삽은 시체를 묶은 끈에 끼워 함께 끌고 온다.
func stow_shovel() -> void:
	body.shovel.model.visible = false
	stowed = body.shovel.build()
	var chest: RigidBody3D = bundle.parts.chest
	stowed.transform = (bundle.rests.chest as Transform3D).affine_inverse()*Transform3D(Basis(Vector3.RIGHT,.05)*Basis(Vector3.UP,.1),Vector3(.05,.72,.185))
	chest.add_child(stowed)

func take_shovel() -> void:
	stowed.queue_free()
	stowed = null
	body.shovel.held = true
	body.sound.step("metal",.4)
	body.sound.step("leaves",.4)
	body.sense.hit(Vector3(0,.3,.1),Vector3(.2,0,.1),0.)
	stage = maxi(stage,Stage.DIG) as Stage

# --- 기와 ---

func lift_tile(n: int) -> void:
	var shovel := body.shovel
	if shovel.held:
		var side := Vector3(cos(body.look.x),0,-sin(body.look.x))
		var p := body.global_position+side*.75
		p.y = grave.height(p)-.16 if HareGrave.area().has_point(Vector2(p.x,p.z)) else slope.ground(p.x,p.z)-.16
		shovel.leave_at(p,Vector3(.16,1.,.1))
	stage = Stage.ROOF
	var from := grave.places[n]
	grave.lift(n)
	carried = MeshInstance3D.new()
	carried.mesh = grave.tiles.mesh
	add_child(carried)
	stacked.append(carried)
	carried.global_transform = from
	body.busy = 1.25
	body.sound.play_made("tear",.5,1.4)
	var way := (body.global_position-from.origin)*Vector3(1,0,1)
	way = way.normalized() if way.length()>.1 else Vector3.BACK
	var out := way.cross(Vector3.UP)*(1. if grave.lifted.size()%2 else -1.)
	var stack := Vector3(body.global_position.x,0,body.global_position.z)+out*(.62+.07*(grave.lifted.size()/2))-way*.05*grave.lifted.size()
	stack.y = (grave.height(stack) if HareGrave.area().has_point(Vector2(stack.x,stack.z)) else slope.ground(stack.x,stack.z))+.05
	var laid := Transform3D(Basis.from_euler(Vector3(dice.randf_range(-.2,.2),dice.randf()*TAU,dice.randf_range(-.2,.2))),stack)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(t: float) -> void:
		body.bend = sin(minf(t*1.3,1.)*PI*.5)*(1.-smoothstep(.8,1.,t))
		var w := smoothstep(.3,.88,t)
		var here := from.interpolate_with(laid,w)
		here.origin.y = lerpf(from.origin.y,laid.origin.y,w)+sin(w*PI)*.28+smoothstep(.12,.3,t)*.05*(1.-w)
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
		if grave.lifted.size()>=9:
			body.notice = "기와 밑에 썩은 판자가 있음")

func broke() -> void:
	house.clear_rafters(grave.hole)
	# 한 번 나온 뒤에는 구멍에 도로 빠지지 않게 가장자리에서 멈춘다.
	var brink := StaticBody3D.new()
	brink.collision_layer = 16
	brink.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(grave.hole.size.x-.3,2.4,grave.hole.size.y-.3)
	var holder := CollisionShape3D.new()
	holder.shape = shape
	brink.add_child(holder)
	brink.position = grave.hole_middle()+Vector3.UP*.7
	add_child(brink)
	hole_light.global_position = grave.hole_middle()+Vector3.UP*1.1
	body.sound.thud("wood",.9)
	body.sound.play_made("board",1.,.6)
	body.sense.hit(Vector3(0,-1.1,0),Vector3(-.5,0,.3),.5)
	fall_dust(grave.hole_middle(),60)
	stage = Stage.INSIDE

func fall_dust(at: Vector3,_count: int) -> void:
	dust.global_position = at
	dust.emission_box_extents = Vector3(.4,.05,.35)
	dust.one_shot = true
	dust.restart()

# --- 집 안 ---

func inside_offers(here: Vector3) -> void:
	var hole := grave.hole_middle()
	if grave.broken and here.y>HareSunkenHouse.LOFT-.3 and flat(here,hole)<.75:
		suggest("E  밖으로 올라가기",climb_out)
		return
	var hatch := house.at(HareSunkenHouse.HATCH.get_center().x,HareSunkenHouse.LOFT,HareSunkenHouse.HATCH.get_center().y)
	if here.y<HareSunkenHouse.LOFT-.8 and here.y>HareSunkenHouse.FLOOR+.5 and flat(here,hatch)<.8:
		suggest("E  다락으로 올라가기",climb_loft)
		return
	if here.y<HareSunkenHouse.FLOOR+.3 and here.y>HareSunkenHouse.FLOOR-.2 and here.z>hatch.z+.3 and flat(here,hatch)<1.6 and facing(hatch+Vector3.DOWN*1.5,.3):
		suggest("E  벽장에 올라서기",climb_shelf)
		return
	var door := house.at(-3.15,HareSunkenHouse.YARD+1.,HareSunkenHouse.Z)
	if stage==Stage.INSIDE and tries<SHAKES and flat(here,door)<1.15 and here.y<HareSunkenHouse.FLOOR and facing(door,.5):
		suggest("E  문 열기" if tries==0 else "E  다시 열기",try_door)

func climb_out() -> void:
	var middle := grave.hole_middle()
	var best := Vector3.INF
	var least := INF
	for i in range(64):
		var way := Vector2.from_angle(i/16.*TAU)
		var far := grave.hole.size*.5+Vector2.ONE*(.3+.16*(i/16))
		var p := Vector3(middle.x+way.x*far.x,0,middle.z+way.y*far.y)
		p.y = grave.height(p)
		# 파낸 비탈에 발을 디디므로 몸 둘레의 가장 높은 흙에 맞춘다.
		for by: Vector2 in [Vector2(.2,0),Vector2(-.2,0),Vector2(0,.2),Vector2(0,-.2)]:
			p.y = maxf(p.y,grave.height(p+Vector3(by.x,0,by.y))-.05)
		p.y += .05
		if not body.fits(p,HareBody.GIRTH,HareBody.TALL[HareBody.Pose.STAND]):
			continue
		# 보는 쪽이면서 낮은 자리를 고른다.
		var cost := p.y-(p-middle).normalized().dot(-body.now.basis.z)*.25+.2*(i/16)
		if cost<least:
			least = cost
			best = p
	if best.is_finite() and body.climb_to(best,1.5):
		if tries>0 and quake>0.:
			quake = 0.
			stage = Stage.OUT
	else:
		body.notice = "올라설 자리가 없음"

func climb_shelf() -> void:
	var c := HareSunkenHouse.HATCH.get_center()
	if not body.climb_to(house.at(c.x,HareSunkenHouse.FLOOR+HareSunkenHouse.SHELF+.01,c.y),.9):
		body.notice = "올라설 자리가 없음"

func climb_loft() -> void:
	for by: Vector2 in [Vector2(.75,.1),Vector2(-.75,.1),Vector2(0,.75),Vector2(.6,.5),Vector2(-.6,.5)]:
		var c := HareSunkenHouse.HATCH.get_center()+by
		if body.climb_to(house.at(c.x,HareSunkenHouse.LOFT+.01,c.y),1.5):
			return
	body.notice = "올라설 자리가 없음"

# 문은 꿈쩍도 하지 않는다. 세 번째에 천장이 울기 시작한다.
func try_door() -> void:
	tries += 1
	body.busy = 1.2
	var leaf := house.door
	var grip := house.at(-2.98,HareSunkenHouse.YARD+1.05,HareSunkenHouse.Z-.07)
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
		leaf.position = Vector3.ZERO)
	for i in range(3):
		get_tree().create_timer(.1+i*.36,true,true).timeout.connect(func() -> void:
			body.sound.play("res://assets/audio/sfx/wood_close.ogg",.45+.12*tries,.8)
			body.sound.play_made("tear",.25+.1*tries,.8))
	fall_dust(house.at(-3.1,HareSunkenHouse.YARD+1.95,HareSunkenHouse.Z-.15),20)
	if tries>=SHAKES:
		quake = .01
		quake_next = clock+1.1

# 흔들릴 뿐 무너지지는 않는다. 밖으로 나가면 멎는다.
func shake(dt: float) -> void:
	shaken = maxf(0.,shaken-dt)
	if quake<=0.:
		return
	quake += dt
	if clock>=quake_next:
		shaken = 2.7
		quake_next = clock+dice.randf_range(5.,7.5)
		rumble.volume_db = -11.
		rumble.pitch_scale = dice.randf_range(.86,1.02)
		rumble.play()
		dust.one_shot = true
		dust.emission_box_extents = Vector3(2.6,.02,2.2)
		dust.global_position = Vector3(body.global_position.x,(HareSunkenHouse.LOFT-.08) if body.global_position.y<HareSunkenHouse.LOFT-.5 else grave.plane(body.global_position.z)-.2,body.global_position.z)
		dust.restart()
		for i in range(5):
			crumb()
	if shaken>0.:
		body.sense.tremble(.62*smoothstep(0.,.8,shaken)*smoothstep(2.7,2.3,shaken)+.12)

func crumb() -> void:
	var p := body.global_position+Vector3(dice.randf_range(-1.6,1.6),0,dice.randf_range(-1.6,1.6))
	p.x = clampf(p.x,house.middle.x-4.2,house.middle.x+4.2)
	p.z = clampf(p.z,house.middle.y-2.4,house.middle.y+2.4)
	p.y = HareSunkenHouse.LOFT-.14 if body.global_position.y<HareSunkenHouse.LOFT-.5 else grave.plane(p.z)-.25
	var clod := RigidBody3D.new()
	clod.mass = .3
	clod.collision_layer = 4
	clod.set_meta("surface","dirt")
	var r := dice.randf_range(.012,.035)
	var shape := SphereShape3D.new()
	shape.radius = r
	var holder := CollisionShape3D.new()
	holder.shape = shape
	clod.add_child(holder)
	var ball := SphereMesh.new()
	ball.radius = r
	ball.height = r*1.7
	ball.radial_segments = 7
	ball.rings = 4
	var shown := MeshInstance3D.new()
	shown.mesh = ball
	shown.material_override = HareForm.skin(HareForm.KINDS.earth,true)
	clod.add_child(shown)
	add_child(clod)
	clod.global_position = p

# --- 두고 덮기 ---

func nearest(p: Vector3) -> float:
	var best := INF
	for q in bundle.spots():
		best = minf(best,flat(p,q))
	return best

func highest() -> float:
	var best := -INF
	for q in bundle.spots():
		best = maxf(best,q.y)
	return best

# 어깨로 받쳐 구멍 쪽으로 민다. 한 번에 다 들어가지 않는다.
func shove_in() -> void:
	pushes += 1
	body.busy = 1.
	body.sound.thud("leaves",.4)
	body.sense.hit(Vector3(0,-.4,-.5),Vector3(-.35,0,.1),.12)
	var hole := grave.hole_middle()
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(t: float) -> void:
		body.bend = sin(t*PI)
		var close := bundle.middle()
		var least := INF
		for label: String in bundle.parts:
			var part: RigidBody3D = bundle.parts[label]
			part.sleeping = false
			var gap := hole-part.global_position
			var level := Vector2(gap.x,gap.z).length()
			if part.global_position.y>hole.y-.1 and level>.12:
				var push := Vector3(gap.x,0,gap.z).normalized()*lerpf(17.,9.,clampf(level,0.,1.))
				if level>.45:
					push.y = 4.2
				part.apply_central_force(push*part.mass*sin(t*PI))
			if part.global_position.distance_to(body.global_position)<least:
				least = part.global_position.distance_to(body.global_position)
				close = part.global_position
		var side := Vector3(cos(body.look.x),0,-sin(body.look.x))
		body.figure.grasp = [close-side*.14+Vector3.UP*.08,close+side*.14+Vector3.UP*.08]
		,0.,1.,.95)
	tween.tween_callback(func() -> void:
		body.bend = 0.
		body.figure.grasp = [])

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
	var goal: float = [0.,.12,.34,.42,.5,.62,.8,1.][stage]
	if stage==Stage.HAUL:
		goal = lerpf(.0,.2,clampf(-body.global_position.z/40.,0.,1.))
	day = move_toward(day,goal,dt*.02)
	if clock>bird_next and under<.5:
		bird_next = clock+lerpf(14.,3.5,day)*dice.randf_range(.6,1.4)
		birds.stream = body.sound.clip("res://assets/audio/animals/sparrow_%d.ogg"%(dice.randi()%12))
		birds.volume_db = lerpf(-34.,-19.,day)+dice.randf_range(-4.,2.)
		birds.pitch_scale = dice.randf_range(.8,1.1)
		birds.play()
	if stage==Stage.COVER and grave.buried_by()>.16:
		stage = Stage.END
	if stage==Stage.END and over<9.:
		over += dt
		guide.veil.color.a = smoothstep(2.5,5.5,over)
		if over>6.:
			guide.words.visible = true
			guide.words.text = "첫 장면은 여기까지"
