class_name HareLook extends Node3D
## 재질과 조명의 기준(2026-12-23 사용자가 마을 전체 기준으로 정함).
## 하늘빛이 방향을 갖고, 걷는 사람을 따라다니는 반사 상자가 둘레를 비추고, 모든 재질에 공통 마감이 덧입혀진다.
# 하늘빛 비율, 하늘빛 세기, 한 색 하늘빛, 햇빛 배수, 바닥 되비침 배수, 노출 배수, 대비, 채도, (안 씀. 젖음은 Weather.gd), 넓은 그늘, 햇빛 빛깔
static var AIR := [
	[.25,1.0,"e0d8c8",1.32,2.0,.97,1.07,1.03,0.,2.4,"ffeccf"],
	[.45,.95,"d3d6d8",1.0,1.4,1.0,1.05,1.0,.12,1.5,"ffefd8"],
	[.50,1.0,"bccad6",1.0,1.0,1.02,1.07,.97,1.,1.5,"d3e0ee"],
	[.40,.75,"cfd9da",1.12,1.7,1.0,1.05,1.03,.62,1.6,"ffe7c0"],
	[.45,.72,"c8bdcf",1.08,1.6,1.0,1.06,1.04,0.,1.6,"ffa050"],
	[.50,1.05,"a9b8c4",1.0,1.0,1.02,1.09,.95,0.,1.6,"d3e0ee"],
	[.50,1.0,"b4bfc8",1.0,1.0,1.02,1.06,.93,0.,1.5,"d3e0ee"],
	[.45,.62,"6f86b4",1.0,1.0,1.0,1.05,1.02,0.,1.5,"a9b8e0"],
	[.40,.80,"cdd3da",1.12,1.7,1.0,1.05,1.03,0.,1.8,"ffd29a"],
	[.40,.40,"5a74ac",1.0,1.0,1.0,1.06,.95,0.,1.4,"a9c0ea"],
	[.55,1.0,"d6dcde",1.0,1.0,1.0,.98,.94,0.,1.2,"fff1dc"],
	[.45,.60,"8d82ac",1.0,1.0,1.0,1.05,1.03,0.,1.5,"d9b0c8"],
]
# 이만큼 움직이면 반사를 새로 찍는다(m). 상자는 그보다 넉넉해야 한다.
const STEP := 9.
const BOX := Vector3(32,18,32)
# 여섯 면을 한 프레임에 하나씩 찍고 흐린 단계까지 만드는 데 드는 프레임
const SHOOT := 9
# 새 상자로 갈아타는 시간(초). 단번에 바꾸면 유리에 비친 풍경이 튄다.
const MELT := .7
const ALL := 0xFFFFF
var finish := HareFinish.new()
var air := HareAir.new()
var lamps := HareLamps.new()
# 벽과 바닥에서 튕긴 빛과 넓은 면에서 나오는 빛(상점가)
var bounced := HareBounce.new()
var wide := HareWideLamps.new()
# 마을 길 둘레의 튕긴 빛
var spread := HareTownLight.new()
var sky_map: HareSkyMap
var probes: Array[ReflectionProbe] = []
# 마을 전체를 한 번씩 찍는 지붕 지도와 하늘빛 지도가 끝나면 알린다. 그 뒤에야 먼 모형을 버릴 수 있다(Stream.gd).
signal mapped
var maps_left := 0
var town: Node3D
var shown := 0
var waited := -1
var melted := 0.
var stale := true
# 화면 반사와 구석 그늘을 엔진이 해 주는 렌더러인지
static var deep := RenderingServer.get_current_rendering_method()=="forward_plus"
# 날씨가 정한 노출과 지금 눈이 익은 정도
var exposure := 0.
var used_to := 1.
# 높은 지붕 밑에 든 정도. 구석 그늘의 짙기를 정한다.
var roofed := 0.
# 튕긴 빛이 있는 지붕 밑에서 노출에 곱하는 몫. .9 면 맑은 낮 바닥이 원본에 더 가깝지만 비 오는 날 처마 안쪽이 새까매진다.
var roof_open := 1.
var arcade: Node3D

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

## 맑은 유리와 집 창에 둘레가 비칠지(shaders/GlassGleam.gdshaderinc). 견줄 때 --no-glass 나 F1 창으로 끈다.
static var glass := "--no-glass" not in OS.get_cmdline_user_args()
static func set_glass(on: bool) -> void:
	glass = on
	RenderingServer.global_shader_parameter_set("wx_glass",float(on))

func build(target: Node3D) -> void:
	town = target
	set_glass(glass)
	arcade = town.get_node_or_null("Arcade")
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
	if deep:
		depth(true)
	HareLamps.measure()
	var count := finish.apply(target)
	print("[look] 재질 ",count,"곳을 공통 마감 ",finish.coated.size(),"종으로 바꿈")
	add_child(air)
	air.build(target,finish)
	add_child(lamps)
	lamps.build(target)
	if deep:
		add_child(bounced)
		if "--no-bounce" in OS.get_cmdline_user_args() or not bounced.build(target):
			bounced.raw.clear()
		add_child(spread)
		if "--no-bounce" not in OS.get_cmdline_user_args() and spread.build(target):
			spread.wear()
		add_child(wide)
		wide.build(target)
		wide.wear(town.fine_detail)
	shelter()
	if "--no-sky-map" not in OS.get_cmdline_user_args():
		daylight()

## 구석은 푸른 막(wide_shade) 대신 제 색을 지닌 채 어두워진다. Mobile 에는 없는 기능이다.
## 고인 물의 비침은 Mirror.gdshader 가 맡는다. 엔진의 화면 반사(SSR)는 함께 켜도 달라 보이지 않아 쓰지 않는다.
func depth(on: bool) -> void:
	var env: Environment = town.camera.environment
	env.ssao_enabled = on
	# 셔터 살과 난간 뒤, 처마 밑처럼 좁은 틈에 그늘이 고인다. 넓게 잡으면 벽 밑동이 검게 그을린 듯 번진다.
	env.ssao_radius = .8
	settle(0.)

## 구석 그늘의 짙기. under 는 상점가처럼 높은 지붕 밑이면 1, 트인 길이면 0.
## 지붕 밑은 등 빛이 대부분이라 짙어야 보이고, 바깥에서 그만큼 짙으면 벽의 틈이 먹선처럼 검어진다.
func settle(under: float) -> void:
	var env: Environment = town.camera.environment
	env.ssao_intensity = lerpf(4.,8.,under)
	env.ssao_power = lerpf(1.2,1.5,under)
	env.ssao_detail = lerpf(1.,2.,under)
	env.ssao_light_affect = lerpf(.5,1.,under)
	# 튕긴 빛이 구석까지 밝히므로 사진처럼 조금 눌러 담고, 등 둘레는 은은하게 번지게 한다.
	if bounced.made and not town.sky.state.is_empty():
		var s: Dictionary = town.sky.state
		env.adjustment_contrast = s.contrast*lerpf(1.,1.1,under)
		if town.sky.moods.lamps:
			env.glow_enabled = true
			env.glow_intensity = lerpf(s.bloom,.9,under)
			env.glow_bloom = lerpf(0.,.03,under)
			env.glow_hdr_threshold = lerpf(s.bloom_from,.85,under)

func daylight() -> void:
	maps_left += 1
	sky_map = HareSkyMap.new()
	add_child(sky_map)
	var map := await sky_map.take(town,finish.airy)
	if map and is_inside_tree():
		finish.set_sky(map,1.)
		stale = true
	map_done()

func map_done() -> void:
	maps_left -= 1
	if maps_left==0 and is_inside_tree():
		mapped.emit()

func shelter() -> void:
	maps_left += 1
	var cover := HareCover.new()
	add_child(cover)
	var map := await cover.take(town,finish.airy)
	if map and is_inside_tree():
		var area := Vector4(HareCover.CORNER.x,HareCover.CORNER.y,1./HareCover.WIDTH,0)
		finish.set_cover(map,area)
		air.set_cover(map,area)
		air.sound.skins = cover.skins
		air.splash.set_skins(cover.skins)
	map_done()

## 두 상자가 번갈아 앞서간다. 새로 찍는 동안에는 앞의 것만 비친다.
## 엔진은 눈에 가까운 상자부터 겹치고 모자란 몫만 뒤의 상자로 채운다. 새 상자가 늘 더 가까우므로 그 세기만 올리면 옛것 위로 고르게 번진다.
func _process(delta: float) -> void:
	if deep and wide.on!=town.fine_detail:
		wide.wear(town.fine_detail)
	var eye: Vector3 = town.camera.global_position
	spread.move(eye)
	# 어둑한 곳에 들어서면 눈이 천천히 익는다. 머리 위 6 m 가 막힌 지붕 밑은 등이 켜져 있어 덜 익는다.
	if sky_map and exposure>0.:
		var above := smoothstep(.62,.85,sky_map.open_at(eye+Vector3(0,6,0)))
		var around := smoothstep(.15,.29,sky_map.open_at(eye))
		var pace := 1.-exp(-delta*1.4)
		used_to = lerpf(used_to,lerpf(lerpf(1.3,1.65,above),1.,around),pace)
		if deep:
			# 하늘이 보이는 몫으로는 좁은 골목과 상점가가 갈리지 않아 지붕의 자리로 가린다.
			roofed = lerpf(roofed,arcade.within(eye) if arcade else 0.,pace)
			settle(roofed)
		town.camera.environment.tonemap_exposure = exposure*seen()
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
		melted = 0.
		probes[1-shown].intensity = 0.
		probes[1-shown].reflection_mask = ALL&~HareCover.SEA
	elif waited>SHOOT:
		melted = minf(melted+delta/MELT,1.)
		probes[1-shown].intensity = smoothstep(0.,1.,melted)
		# 다섯 프레임은 겹쳐 보인 뒤에 옛것을 끈다.
		if melted<1. or waited<SHOOT+5:
			return
		probes[shown].reflection_mask = 0
		shown = 1-shown
		waited = -1

## 눈이 익은 몫. 튕긴 빛이 있는 지붕 밑은 따로 맞춘다.
func seen() -> float:
	return used_to*(lerpf(1.,roof_open,roofed) if bounced.made else 1.)

## 천창, 가게 안의 불, 윤나는 바닥. 하늘(world/weather/Sky.gd)이 섞은 값을 받는다.
func follow(s: Dictionary) -> void:
	exposure = s.exposure
	finish.set_day(clampf(s.roof/.98,0.,1.))
	# 한낮의 상점가는 천창의 흰빛이 이긴다. 어두울수록 형광등의 노란빛이 제 몫을 한다.
	for lamp: OmniLight3D in town.get_tree().get_nodes_in_group("arcade_lamps"):
		lamp.light_energy = lerpf(1.,.6,finish.day)
		lamp.light_color = Color("ffe3bd").lerp(Color("ffe9c8"),finish.day)
	spread.follow(s)
	if deep and lamp_one():
		bounced.follow(s,lamp_one(),finish)
		wide.follow(lamp_one(),s.lit_glow)
	if skylight:
		skylight.set_shader_parameter("day",s.roof)
		skylight.set_shader_parameter("sky_tint",s.pane_tint)
	for room in rooms:
		room.set_shader_parameter("lamp",s.shop)
	if HareFinish.polished.is_empty():
		return
	var middles := PackedVector4Array()
	var sides := PackedVector3Array()
	for lit: Array in HareFinish.windows.slice(0,4):
		middles.append(Vector4(lit[0].x,lit[0].y,lit[0].z,lit[2]))
		sides.append(lit[1])
	var count := middles.size()
	middles.resize(4)
	sides.resize(4)
	for floor_stone in HareFinish.polished:
		floor_stone.set_shader_parameter("sky_glow",s.pane)
		floor_stone.set_shader_parameter("tracked",s.tracked)
		floor_stone.set_shader_parameter("lit_count",count)
		floor_stone.set_shader_parameter("lit_at",middles)
		floor_stone.set_shader_parameter("lit_side",sides)
		floor_stone.set_shader_parameter("lit_glow",s.lit_glow)

func lamp_one() -> OmniLight3D:
	return town.get_tree().get_first_node_in_group("arcade_lamps")

func leave() -> void:
	if deep:
		wide.wear(false)
	air.leave()
	if deep:
		depth(false)
	finish.undo()
	queue_free()
