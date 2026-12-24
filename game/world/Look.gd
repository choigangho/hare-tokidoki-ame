class_name HareLook extends Node3D
## 재질과 조명의 기준(2026-12-23 사용자가 마을 전체 기준으로 정함).
## 하늘빛이 방향을 갖고, 걷는 사람을 따라다니는 반사 상자가 둘레를 비추고, 모든 재질에 공통 마감이 덧입혀진다.
# 하늘빛 비율, 하늘빛 세기, 한 색 하늘빛, 햇빛 배수, 바닥 되비침 배수, 노출 배수, 대비, 채도, (안 씀. 젖음은 Weather.gd), 넓은 그늘, 햇빛 빛깔
static var AIR := [
	[.25,1.0,"e0d8c8",1.32,2.0,.97,1.07,1.03,0.,2.4,"ffeccf"],
	[.45,.95,"d3d6d8",1.0,1.4,1.0,1.05,1.0,.12,1.5,"ffefd8"],
	[.50,1.0,"bccad6",1.0,1.0,1.02,1.07,.97,1.,1.5,"d3e0ee"],
	[.40,.75,"cfd9da",1.12,1.7,1.0,1.05,1.03,.62,1.6,"ffe7c0"],
	[.45,.72,"c8bdcf",1.08,1.6,1.0,1.06,1.04,0.,1.6,"ffb36a"],
]
# 이만큼 움직이면 반사를 새로 찍는다(m). 상자는 그보다 넉넉해야 한다.
const STEP := 9.
const BOX := Vector3(32,18,32)
# 여섯 면을 한 프레임에 하나씩 찍고 흐린 단계까지 만드는 데 드는 프레임
const SHOOT := 9
const ALL := 0xFFFFF
var finish := HareFinish.new()
var air := HareAir.new()
var sky_map: HareSkyMap
var probes: Array[ReflectionProbe] = []
var town: Node3D
var shown := 0
var waited := -1
var stale := true
# 날씨가 정한 노출과 지금 눈이 익은 정도
var exposure := 0.
var used_to := 1.

# 지붕의 뿌연 유리. 바깥 날씨만큼 밝다.
static var skylight: ShaderMaterial
static func pane(grain: Texture2D) -> ShaderMaterial:
	if not skylight:
		skylight = ShaderMaterial.new()
		skylight.shader = preload("res://shaders/SkyPane.gdshader")
	skylight.set_shader_parameter("grain",grain)
	return skylight

# 유리 너머로 보이는 가게 안(ShopKit.gd). 어두운 날에는 불이 더 밝아 보인다.
static var rooms: Array[ShaderMaterial] = []

func build(target: Node3D) -> void:
	town = target
	for i in 2:
		var probe := ReflectionProbe.new()
		probe.size = BOX
		probe.box_projection = true
		probe.enable_shadows = false
		probe.max_distance = 45.
		probe.mesh_lod_threshold = 6.
		probe.blend_distance = 5.
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		# 화면 전체에 씌우는 그늘 판은 찍지 않는다.
		probe.cull_mask = ALL&~HareCover.SCREEN
		probe.reflection_mask = 0
		# 하늘빛은 환경에서 그대로 받고 비침만 이 상자가 맡는다.
		probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		add_child(probe)
		probes.append(probe)
	var count := finish.apply(target)
	print("[look] 재질 ",count,"곳을 공통 마감 ",finish.coated.size(),"종으로 바꿈")
	add_child(air)
	air.build(target,finish)
	shelter()
	if "--no-sky-map" not in OS.get_cmdline_user_args():
		daylight()

func daylight() -> void:
	sky_map = HareSkyMap.new()
	add_child(sky_map)
	var map := await sky_map.take(town,finish.airy)
	if map and is_inside_tree():
		finish.set_sky(map,1.)
		stale = true

func shelter() -> void:
	var cover := HareCover.new()
	add_child(cover)
	var map := await cover.take(town,finish.airy)
	if map and is_inside_tree():
		var area := Vector4(HareCover.CORNER.x,HareCover.CORNER.y,1./HareCover.WIDTH,0)
		finish.set_cover(map,area)
		air.set_cover(map,area)

## 두 상자가 번갈아 앞서간다. 새로 찍는 동안에는 앞의 것만 비친다.
func _process(delta: float) -> void:
	var eye: Vector3 = town.camera.global_position
	# 어둑한 곳에 들어서면 눈이 천천히 익는다. 머리 위 6 m 가 막힌 지붕 밑은 등이 켜져 있어 덜 익는다.
	if sky_map and exposure>0.:
		var want := lerpf(lerpf(1.3,1.65,smoothstep(.62,.85,sky_map.open_at(eye+Vector3(0,6,0)))),1.,smoothstep(.15,.29,sky_map.open_at(eye)))
		used_to = lerpf(used_to,want,1.-exp(-delta*1.4))
		town.camera.environment.tonemap_exposure = exposure*used_to
	if waited<0:
		if not stale and eye.distance_to(probes[shown].position)<STEP:
			return
		stale = false
		var next := probes[1-shown]
		next.reflection_mask = 0
		next.position = eye+Vector3(0,.3,0)
		next.update_mode = ReflectionProbe.UPDATE_ALWAYS
		next.update_mode = ReflectionProbe.UPDATE_ONCE
		waited = 0
		return
	waited += 1
	if waited==SHOOT:
		probes[1-shown].reflection_mask = ALL&~HareCover.SEA
	elif waited==SHOOT+5:
		# 잠깐 겹쳐 보인 뒤 옛것을 끈다.
		probes[shown].reflection_mask = 0
		shown = 1-shown
		waited = -1

## 마을이 날씨를 바꾼 바로 뒤에 부른다.
func set_weather(index: int) -> void:
	var a: Array = AIR[index]
	var env: Environment = town.camera.environment
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = a[0]
	env.ambient_light_energy = a[1]
	env.ambient_light_color = Color(a[2])
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.sky.sky_material.set_shader_parameter("ground_light",1.)
	town.sunlight.light_energy *= a[3]
	town.sunlight.light_color = Color(a[10])
	town.bounce.light_energy *= a[4]
	env.tonemap_exposure *= a[5]
	exposure = env.tonemap_exposure
	if skylight:
		skylight.set_shader_parameter("day",[.98,.80,.70,.86,.38][index])
		skylight.set_shader_parameter("sky_tint",Color(["f1f4ee","e6ebec","dfe6ea","eef1ea","ffc79a"][index]))
	for room in rooms:
		room.set_shader_parameter("lamp",[.55,.8,1.,.7,1.05][index])
	for floor_stone in HareFinish.polished:
		floor_stone.set_shader_parameter("sky_glow",[1.25,.95,.80,1.05,.42][index])
		floor_stone.set_shader_parameter("tracked",[0.,0.,1.,.55,0.][index])
		var middles := PackedVector4Array()
		var sides := PackedVector3Array()
		for lit: Array in HareFinish.windows.slice(0,4):
			middles.append(Vector4(lit[0].x,lit[0].y,lit[0].z,lit[2]))
			sides.append(lit[1])
		floor_stone.set_shader_parameter("lit_count",middles.size())
		middles.resize(4)
		sides.resize(4)
		floor_stone.set_shader_parameter("lit_at",middles)
		floor_stone.set_shader_parameter("lit_side",sides)
		floor_stone.set_shader_parameter("lit_glow",[.25,.45,.8,.45,1.][index])
	env.adjustment_contrast = a[6]
	env.adjustment_saturation = a[7]
	air.set_weather(index)
	stale = true
	if town.contact_material:
		town.contact_material.set_shader_parameter("wide_shade",a[9])

func leave() -> void:
	air.leave()
	finish.undo()
	var env: Environment = town.camera.environment
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution = 1.
	env.sky.sky_material.set_shader_parameter("ground_light",0.)
	if town.contact_material:
		town.contact_material.set_shader_parameter("wide_shade",0.)
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.03
	queue_free()
