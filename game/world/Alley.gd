extends Node3D
## 오노미치 역 뒤 LN144. 지도 (동, 북, 높이) → (동, 높이, -북).
const StairPath := preload("res://world/roads/StairPath.gd")
var surfaces: Dictionary = {}
var camera := Camera3D.new()
var sunlight := DirectionalLight3D.new()
# 햇빛 받은 바닥에서 위로 되비치는 약한 빛. 그림자를 만들지 않는다.
var bounce := DirectionalLight3D.new()
var compact_shadows := false
var fine_detail := false
## 사진을 찍을 때의 고화질. 1.5배로 그려 줄이고 번지는 그림자의 표본을 두 배로 늘린다. 걸을 때는 두 배쯤 느리고 거의 같아 보인다.
var finest := "--finest-detail" in OS.get_cmdline_user_args()
var previous_compact := false
var contact_material: ShaderMaterial
var plants: Dictionary = {}
var world: Dictionary

func material(tint: String, tex: String) -> StandardMaterial3D:
	var key := tint + tex
	if not surfaces.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tint)
		if tex != "":
			var path := ProjectSettings.globalize_path("res://").path_join("assets/textures/cc0/%s/%s_1K-JPG_Color.jpg" % [tex, tex])
			var img := HarePictures.file(path)
			if img:
				mat.albedo_texture = img
				mat.uv1_triplanar = true
				mat.uv1_world_triplanar = true
				mat.uv1_scale = Vector3.ONE * 0.45
		surfaces[key] = mat
	return surfaces[key]

func block(p: Vector3, extent: Vector3, tint: String, tex: String = "") -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = extent
	var part := MeshInstance3D.new()
	part.mesh = box
	part.material_override = material(tint,tex)
	part.position = p
	add_child(part)
	return part

func _ready() -> void:
	build_alley(false)

# 구름은 한 번만 생성한다. 카메라가 움직여도 마을의 같은 지점에 그늘이 남는다.
func cloud_field() -> Texture2D:
	var field := FastNoiseLite.new()
	field.seed = 1208
	field.frequency = .0034
	field.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	field.fractal_octaves = 7
	field.fractal_gain = .54
	var image := field.get_seamless_image(1024,1024,false,false,.18)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func add_contact_shade(clouds: Texture2D) -> void:
	var screen := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2,2)
	screen.mesh = quad
	screen.extra_cull_margin = 32.0
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://shaders/Contact.gdshader")
	shade.set_shader_parameter("summer_clouds",clouds)
	shade.set_shader_parameter("sun_ray",sunlight.global_basis.z)
	shade.render_priority = -120
	contact_material = shade
	screen.material_override = shade
	screen.layers = HareCover.SCREEN
	camera.add_child(screen)

# 실제 플레이는 고사양 윈도우 PC 에서 한다. 따로 단 그래픽카드가 있으면 고화질로 시작하고, 맥처럼 확인만 하는 기기는 G 로 켤 때만 쓴다.
static func strong_card() -> bool:
	return HareLook.deep and RenderingServer.get_video_adapter_type()==RenderingDevice.DEVICE_TYPE_DISCRETE_GPU

# 고화질에서 안쪽을 그리는 크기. --render-scale .77 처럼 정하면 창 크기와 상관없이 따르고, --full-scale 이면 줄이지 않는다.
func inner_scale() -> float:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--render-scale")
	if i>=0 and i+1<args.size() and args[i+1].is_valid_float():
		return clampf(args[i+1].to_float(),.5,1.5)
	if finest:
		return 1.5
	return .77 if HareLook.deep and get_window().size.y>=1080 and "--full-scale" not in args else 1.

# 기기별 기본값과 사용자가 고른 그림자 크기는 고화질을 끄면 복원한다.
func set_fine_detail(enabled: bool) -> void:
	if enabled==fine_detail:
		return
	if enabled:
		previous_compact = compact_shadows
	fine_detail = enabled
	var viewport := get_viewport()
	# 고화질은 안쪽을 조금 작게 그려 늘린다. 77% 아래로는 전선이 끊기고 간판 글씨가 뭉개진다.
	var inner := inner_scale() if enabled else 1.
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if inner<1. else Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = inner
	viewport.mesh_lod_threshold = .5 if enabled else 1.
	if HareLook.deep:
		viewport.msaa_3d = Viewport.MSAA_4X if enabled else Viewport.MSAA_2X
		# 난간 살 하나하나의 그늘은 화면 크기 그대로 셈할 때만 또렷하다.
		RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH if enabled else RenderingServer.ENV_SSAO_QUALITY_MEDIUM,not enabled,.5,2,50.,300.)
	if contact_material:
		contact_material.set_shader_parameter("fine_detail",enabled)
	set_compact_shadows(false if enabled else previous_compact)
	print("[town] 고화질 ",enabled)

# 전체 마을의 나무와 그림자 거리는 그대로 두고 첫 두 구간을 눈앞 계단에 집중한다.
func set_compact_shadows(enabled: bool) -> void:
	compact_shadows = enabled
	RenderingServer.directional_shadow_atlas_set_size(2048 if enabled else 4096,false)
	sunlight.directional_shadow_split_2 = .18 if enabled else .2
	sunlight.directional_shadow_split_3 = .42 if enabled else .5
	sunlight.directional_shadow_blend_splits = enabled
	sunlight.shadow_blur = .83 if enabled else 1.3
	sunlight.directional_shadow_max_distance = 48.
	if fine_detail and not enabled:
		sunlight.directional_shadow_max_distance = 72.
		sunlight.directional_shadow_split_2 = .16
		sunlight.directional_shadow_split_3 = .41
		sunlight.directional_shadow_blend_splits = true
		sunlight.shadow_blur = 1.05
	# 가까운 그림자는 또렷하고, 처마나 천창처럼 먼 것이 드리운 그림자는 가장자리가 번진다. 맥에서는 14ms 더 든다.
	var melting := HareLook.deep and fine_detail and not enabled
	if melting:
		RenderingServer.directional_shadow_atlas_set_size(8192,false)
		sunlight.directional_shadow_max_distance = 90.
		sunlight.directional_shadow_split_2 = .13
		sunlight.directional_shadow_split_3 = .33
		sunlight.shadow_blur = 1.
	sunlight.light_angular_distance = .5 if melting else 0.
	RenderingServer.directional_soft_shadow_filter_set_quality((RenderingServer.SHADOW_QUALITY_SOFT_ULTRA if finest else RenderingServer.SHADOW_QUALITY_SOFT_HIGH) if melting else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	set_few_shadows(shadows_can_be_few())
	print("[town] 햇빛 그림자 ",2048 if enabled else 8192 if melting else 4096)

# 숲(Grove.gd) 안에 서 있다. 볕이 잎 사이로 어른거려 그림자 가장자리가 본래 흐리다.
var wooded := false

func enter_wood(inside: bool) -> void:
	wooded = inside
	set_few_shadows(shadows_can_be_few())

# 비·흐린 날은 그림자가 옅고 숲은 그늘이 뭉개져, 네 번 나눠 그리나 두 번 나눠 그리나 똑같아 보인다.
# 맥 상점가에서 1.7ms, 학교 PC 고화질 숲길에서 10ms 준다.
func shadows_can_be_few() -> bool:
	return wooded or sky.state.get("overcast",0.)>.6

func set_few_shadows(enabled: bool) -> void:
	sunlight.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if enabled else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	if enabled:
		sunlight.directional_shadow_split_1 = .10 if HareLook.deep and fine_detail else .25
	elif fine_detail and not compact_shadows:
		sunlight.directional_shadow_split_1 = .052 if HareLook.deep else .065
	else:
		sunlight.directional_shadow_split_1 = .075 if compact_shadows else .1

# 고도, 방위, 직사광, 세기, 하늘빛, 세기, 안개색, 끝 거리, 안개 농도, 구름 비율, 바닥 되비침, 세기, 노출
# 맑은 날은 거리 사진 다섯 곳과 견주어 그늘의 푸른 기를 빼고 바닥에서 되튀는 빛을 더했다.
const AIR := [
	[-47.,-32.,"ffe4b6",2.30,"d0d5d6",.42,"a4c7e2",570.,.36,.0,"e8cfa6",.24,1.40],
	[-52.,-32.,"ffefd8",.54,"d6dbdf",.66,"b9c7d2",348.,.52,.68,"d9d2c4",.06,1.34],
	[-52.,-32.,"d3e0ee",.18,"b4cbe1",.62,"9baec6",236.,.79,.91,"000000",0.,1.32],
	[-36.,-48.,"ffdda2",1.92,"cbdadd",.50,"c0d7dc",950.,.22,.28,"e8cfa0",.20,1.37],
	[-9.,-103.,"ffb36a",3.14,"c3bbd6",.41,"e6ac9e",410.,.52,.10,"e8a878",.16,1.34],
	# 소나기, 태풍
	[-52.,-32.,"d3e0ee",.10,"9fb2c6",.55,"8797a8",190.,.84,.95,"000000",0.,1.36],
	[-52.,-32.,"d3e0ee",.14,"aebfd0",.60,"97a5b2",165.,.86,.95,"000000",0.,1.32],
	# 새벽, 아침, 밤(달빛)
	[-24.,112.,"b9c4e8",.16,"8ea3cc",.40,"7f8fb4",420.,.50,.04,"000000",0.,1.62],
	[-17.,99.,"ffdcab",2.35,"ccd3dc",.42,"cfd6da",400.,.46,.02,"e8cfa6",.20,1.38],
	[-41.,38.,"a9c0ea",.36,"6f86b8",.40,"232c40",420.,.60,.04,"000000",0.,1.75],
	# 해무, 해가 진 뒤
	[-47.,-32.,"fff1dc",.62,"dfe4e6",.70,"c9d1d3",95.,.95,.30,"d9d2c4",.05,1.26],
	[-20.,-109.,"d9b6d0",.20,"a59ac2",.42,"a08fa8",420.,.50,.06,"000000",0.,1.56],
]
var air_index := 0
var sky := HareSky.new()

## 마을(Town.gd)에서는 날씨와 함께 바꾼다.
func set_air(index: int) -> void:
	air_index = index
	if not sky.is_inside_tree():
		add_child(sky)
		sky.build(self)
	sky.turn(index)

## 집과 길의 지도를 읽는다. 구역만 세우는 화면(tests/Area.gd)도 쓴다.
func read_world() -> String:
	var data := ProjectSettings.globalize_path("res://").path_join("assets/map/")
	world = JSON.parse_string(FileAccess.get_file_as_string(data + "world_v11.json"))
	# 헐고 주차장으로 바꾼 가게(roads/CarPark.gd)와 새로 지은 흰 집(roads/PlazaHouse.gd), 빈집(west/EmptyHouse.gd), 덮밥집 서쪽 세 집(west/GarageRow.gd), 큰길 서쪽 끝 다섯 집(west/ParkRow.gd), 공원 앞 모퉁이 두 집(west/ParkCorner.gd), 돌계단 어귀 세 집(west/StepCorner.gd), 숲 그늘 갈림길의 두 집(west/ShadeHomes.gd), 주차장 오른쪽 흰 집(west/NorthRow.gd). 원본 지도에는 굽기용으로 남아 있다.
	world.houses = world.houses.filter(func(house: Dictionary) -> bool: return house.id not in ["B2490","B2396","B2494","B2518","B2519","B2522","B2533","B2534","B2506","B2508","B2509","B2512","B2513","B2514","B2487","B2485","B2503","B2486.1","B2486.2","B2486.3","B2539","B2547","B2256","B2311","B2312","B2314","B2402","B2293","B2294","B2296","B2298","B2299","B2289","B1656","B2303","B2304","B2316","B2253","B2254"])
	return data

func build_alley(in_town: bool,lighting_only := false) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var summer := ShaderMaterial.new()
	summer.shader = preload("res://shaders/Summer.gdshader")
	env.sky.sky_material = summer
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.fog_sky_affect = 0.05
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c9d8e5") if in_town else Color("b7cfea")
	env.ambient_light_energy = .55 if in_town else .445
	env.fog_enabled = true
	env.fog_density = .00165 if in_town else 0.00143
	env.fog_light_color = Color("9bbcd1") if in_town else Color("afd1e9")
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.075
	env.adjustment_saturation = 1.10
	if in_town:
		env.tonemap_mode = Environment.TONE_MAPPER_AGX
		env.tonemap_exposure = 1.32
		env.adjustment_contrast = 1.06
		env.adjustment_saturation = 1.03
	camera.environment = env
	add_child(camera)
	var sun := sunlight
	add_child(sun)
	bounce.visible = false
	bounce.shadow_enabled = false
	bounce.light_specular = 0.
	bounce.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(bounce)
	sun.rotation_degrees = Vector3(-49,28,0)
	if DisplayServer.get_name()!="headless":
		var clouds := cloud_field()
		summer.set_shader_parameter("summer_clouds",clouds)
		if in_town:
			add_contact_shade(clouds)
	sun.light_color = Color("ffeacb")
	sun.light_energy = 1.64 if in_town else 2.02
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 48
	sun.shadow_blur = 1.3
	if in_town and DisplayServer.get_name()!="headless":
		var args := OS.get_cmdline_user_args()
		set_air(["--cloudy","--rain-air","--clearing","--dusk"].find_custom(func(flag): return flag in args)+1)
		var m2 := RenderingServer.get_video_adapter_name().get_slice(" (",0)=="Apple M2"
		if (m2 or "--compact-shadows" in args) and "--full-shadows" not in args:
			set_compact_shadows(true)
		if finest or "--fine-detail" in args or strong_card() and "--plain-detail" not in args:
			# 엔진은 화면이 아니라 프로젝트 설정의 배수로 셰이더를 미리 준비한다. 2배로 두면 쓰지 않는 2배 것까지 램에 쌓인다.
			if HareLook.deep:
				ProjectSettings.set_setting("rendering/anti_aliasing/quality/msaa_3d",Viewport.MSAA_4X)
			set_fine_detail(true)
	if lighting_only:
		return
	var data := read_world()
	var house_begin := get_child_count()
	for house: Dictionary in world["houses"]:
		if house.id in ["B2385","B2386","B2388","B2390","B2392"]:
			var shape := PackedVector2Array()
			for pt: Array in house.poly:
				shape.append(Vector2(pt[0],pt[1]))
			shape.resize(shape.size()-1)
			house_polys.append(shape)
			build_house(house)
	for i in range(house_begin,get_child_count()):
		get_child(i).add_to_group("house_geometry")
	for house: Dictionary in world.houses:
		if house.id=="B2392":
			var fittings := preload("res://world/districts/hillside/BendService.gd").new()
			add_child(fittings)
			fittings.build(house)
			break
	for lane: Dictionary in world["lanes"]:
		if lane.id == "LN144":
			make_lane(lane)
			break
	# 큰길과 뒤쪽 비탈의 임시 바탕
	if not in_town:
		block(Vector3(185,3.45,-65),Vector3(70,2,20),"afa9a0","Concrete034")
	# B2392의 동쪽 끝은 실제 도로가 집 아래까지 올라온다. 계단 받침을 집 안에서 끝낸다.
	block(Vector3(177.5,2.9,-84),Vector3(23,3,18),"b5a699","Concrete034")
	# 화단 가운데만 뒤로 물려서 옆집 아래 지면은 그대로 두고 흙 위로 기초가 나오지 않게 한다.
	block(Vector3(182,4,-91.45),Vector3(30,6,11.4),"9e978a","Concrete034")
	for ends: Vector2 in [Vector2(167.,180.85),Vector2(185.,197.)]:
		block(Vector3((ends.x+ends.y)*.5,4,-85.45),Vector3(ends.y-ends.x,6,.6),"9e978a","Concrete034")
	var garden_begin := get_child_count()
	garden(data)
	for i in range(garden_begin,get_child_count()):
		var part := get_child(i) as MeshInstance3D
		if part and part.mesh is BoxMesh:
			part.add_to_group("garden_stone")
	block(Vector3(184,7,-89),Vector3(2.1,7,3),"d9c6ae","Plaster001")
	if not in_town:
		# 아래 큰길 끝의 임시 난간과 전선.
		for n in range(21):
			block(Vector3(183+n*1.8,4.98,-66),Vector3(0.06,1.06,0.06),"524d49")
		for y: float in [4.82,5.48]:
			block(Vector3(201,y,-66),Vector3(36,0.05,0.05),"484647")
		for x: float in [186.0,198.0,210.0]:
			block(Vector3(x,8.25,-65),Vector3(0.19,7.6,0.19),"867e73","Concrete034")
			block(Vector3(x,11.71,-65),Vector3(0.1,0.1,1.45),"373738")
			if x < 210:
				for wire: float in [-0.6,0.0,0.6]:
					var last := Vector3(x,11.76,-65+wire)
					for j in range(1,9):
						var point := Vector3(x+1.5*j,11.76-0.38*sin(PI*j/8),-65+wire)
						beam(last,point,0.022,0.022,"313236")
						last = point
	block(Vector3(184,0,80),Vector3(3200,0.1,3200),"40879a")
	plant(data,"shrub",Vector3(183.0,4.6,-78.59),0.74)
	var wash := preload("res://world/districts/hillside/BendWash.gd").new()
	add_child(wash)
	wash.build(rail[0]-Vector3.UP*.87,material("ffffff","Concrete048").albedo_texture)
	# 수국집 옆창 아래. 경사면에 바로 뿌리가 드러나지 않게 단차를 두고 놓는다.
	pot(Vector3(184.41,4.707,-76.72),.189,"a86042")
	pot(Vector3(184.29,4.744,-77.19),.14,"bba581")
	pot(Vector3(185.43,5.01,-79.8),0.21,"c17c52")
	pot(Vector3(185.32,4.95,-79.35),0.14,"d5b692")
	pot(Vector3(185.5,4.89,-78.88),0.18,"885941")
	if in_town:
		return
	view(1)
	if "--shot" in OS.get_cmdline_user_args():
		for i in range(5):
			view(i)
			await get_tree().create_timer(0.35).timeout
			await RenderingServer.frame_post_draw
			var folder := OS.get_user_data_dir() if OS.get_name()=="Windows" else "/tmp"
			var file := folder.path_join("hare-ln144-%d.png" % i)
			var result := get_viewport().get_texture().get_image().save_png(file)
			assert(result == OK)
		get_tree().quit()

func plant(data: String, species: String, at: Vector3, factor: float, height_factor := 1.0) -> void:
	var tree := MeshInstance3D.new()
	if not plants.has(species):
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file(data + "trees/TR_" + species + ".glb", state) != OK:
			push_error("[town] 나무를 읽지 못함 " + species)
			return
		tree.mesh = state.get_meshes()[0].mesh.get_mesh()
		preload("res://world/Districts.gd").prepare_tree(tree.mesh,true)
		plants[species] = tree.mesh
	else:
		tree.mesh = plants[species]
	tree.scale = Vector3(1.,height_factor,1.) * factor
	tree.position = at
	add_child(tree)

func surface(points: PackedVector3Array, indices: PackedInt32Array, tint: String, tex: String) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(0,indices.size(),3):
		var a := points[indices[j]]
		var b := points[indices[j+1]]
		var c := points[indices[j+2]]
		if (b-a).cross(c-a).y > 0:
			st.add_vertex(a)
			st.add_vertex(c)
			st.add_vertex(b)
		else:
			st.add_vertex(a)
			st.add_vertex(b)
			st.add_vertex(c)
	st.generate_normals()
	var panel := MeshInstance3D.new()
	panel.mesh = st.commit()
	panel.material_override = material(tint,tex)
	add_child(panel)
	return panel

func beam(a: Vector3, b: Vector3, width: float, height: float, color: String, tex: String = "") -> void:
	var p := block((a+b)/2,Vector3(width,height,a.distance_to(b)),color,tex)
	p.look_at(b)

var line := PackedVector3Array()
var stair_start := 0
var rail := PackedVector3Array()
var landing := PackedVector3Array()
var stair_path := StairPath.new()
var house_polys: Array[PackedVector2Array] = []

func at_height(pt: Vector2, h: float) -> Vector3:
	return Vector3(pt.x,h,-pt.y)

# 입구와 계단 직전의 안쪽 모서리를 각각 이웃 단면까지 보간한다. 2.6 m를 일괄 적용하면
# 수국 화단 쪽 모서리가 진입로 위로 되접히며 발밑에 얇은 판이 뜬다.
func lane_edge(i: int,side: float) -> Vector3:
	if i<4:
		var start := Vector3(184.46,0,-74.18) if side<0 else Vector3(188.46,0,-75.13)
		var edge := start.lerp(line[4]+across(4)*2.6*side,i*.25)
		edge.y = line[i].y
		return edge
	if side>0 and i==stair_start-1:
		var edge := lane_edge(i-1,side).lerp(lane_edge(i+1,side),.5)
		edge.y = line[i].y
		return edge
	return line[i]+across(i)*2.6*side

func lane_panel(points: PackedVector3Array) -> void:
	surface(points,[0,1,2,0,2,3],"d7cfc1","Concrete034")

func make_lane(lane: Dictionary) -> void:
	var pts: Array = lane.pts
	var stair: Dictionary = lane.segs.back()
	var count: int = stair.steps
	var h0: float = stair.z[0]
	var rise: float = stair.rise
	stair_start = roundi(float(stair.t[0])/float(lane.len)*(pts.size()-1))
	for i in range(stair_start):
		var pt: Array = pts[i]
		line.append(Vector3(pt[0],pt[2],-pt[1]))
	var samples := PackedVector2Array()
	for j in range(count+1):
		var f := float(j)*(pts.size()-1-stair_start)/count
		var idx := stair_start+floori(f)
		var a: Array = pts[idx]
		var b: Array = pts[mini(idx+1,pts.size()-1)]
		samples.append(Vector2(a[0],a[1]).lerp(Vector2(b[0],b[1]), f-floorf(f)))
	var last := line[-1]
	stair_path.solve(samples,Vector2(last.x,-last.z),stair.w,house_polys)
	for j in range(count+1):
		line.append(at_height(stair_path.center[j], h0+rise*mini(j+1,count)))
	for i in range(stair_start):
		var left := lane_edge(i+1,-1.)
		var right := lane_edge(i+1,1.)
		if i+1 == stair_start:
			left.y = h0
			right.y = h0
		lane_panel([lane_edge(i,-1.),lane_edge(i,1.),right,left])
	var steps := SurfaceTool.new()
	steps.begin(Mesh.PRIMITIVE_TRIANGLES)
	steps.set_smooth_group(-1)
	var leaves := preload("res://world/nature/StepLeaves.gd").new()
	rail.clear()
	for k in range(count+1):
		var top := line[stair_start+k].y
		var left := at_height(stair_path.inner[k],top)
		var right := at_height(stair_path.outer[k],top)
		rail.append(right+Vector3.UP*0.87)
		if k == count:
			make_landing(left,right)
			entry(top)
			break
		var next_l := at_height(stair_path.inner[k+1],top)
		var next_r := at_height(stair_path.outer[k+1],top)
		StairPath.step_faces(steps,left,right,next_l,next_r,rise,k+1==count)
		# 부채꼴 안쪽은 디딤 폭이 좁다. 잎 끝까지 경계석과 단 코 안에 둔다.
		var safe := Geometry2D.offset_polygon(PackedVector2Array([stair_path.inner[k],stair_path.outer[k],
			stair_path.outer[k+1],stair_path.inner[k+1]]),-.122)
		if not safe.is_empty():
			var up := Vector3.UP.cross(left.direction_to(right))
			leaves.scatter([[left.x,-left.z,top,right.x,-right.z,top,up.x,-up.z]],
				func(q: Vector2) -> float:
					return top if Geometry2D.is_point_in_polygon(Vector2(q.x,-q.y),safe[0]) else -INF)
		var climb := Vector3.UP*(rise if k+1 < count else 0.0)
		curb(left,next_l+climb,stair_start+k)
		curb(right,next_r+climb,stair_start+k)
	leaves.finish(self)
	steps.generate_normals()
	var flight := MeshInstance3D.new()
	flight.name = "BendSteps"
	flight.mesh = steps.commit()
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://shaders/BendSteps.gdshader")
	finish.set_shader_parameter("cement",material("ffffff","Concrete048").albedo_texture)
	finish.set_shader_parameter("grit",material("ffffff","Concrete034").albedo_texture)
	flight.material_override = finish
	add_child(flight)
	make_rail(rail)

func across(i: int) -> Vector3:
	var tangent := line[mini(i+1,line.size()-1)]-line[maxi(0,i-1)]
	return tangent.cross(Vector3.UP).normalized()

func curb(a: Vector3, b: Vector3, ia: int) -> void:
	# 각 횡단선에서 옆벽 양 끝을 공유하면 굽이의 벌어진 틈이 없어진다.
	var ib := ia+1
	var l := across(ia)*StairPath.CURB_HALF
	var r := across(ib)*StairPath.CURB_HALF
	var top := Vector3.UP*0.115
	var pts := PackedVector3Array([a-l+top,a+l+top,b+r+top,b-r+top])
	surface(pts,[0,1,2,0,2,3],"d1c5b2","Concrete048")
	for j in range(4):
		if (j == 1 and ia != stair_start) or (j == 3 and ib != line.size()-1):
			continue
		var u := pts[j-1]
		var v := pts[j]
		var uk := Vector3(u.x,4.12,u.z)
		var vk := Vector3(v.x,4.12,v.z)
		surface([u,v,vk,uk],[0,1,2,0,2,3],"a69d90","Concrete034")

func pipe(a: Vector3,b: Vector3,radius: float,tint: String) -> void:
	var tube := CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = a.distance_to(b)
	tube.radial_segments = 12
	var part := MeshInstance3D.new()
	part.mesh = tube
	part.material_override = material(tint,"")
	part.position = (a+b)/2
	part.basis = Basis(Quaternion(Vector3.UP,a.direction_to(b)))
	add_child(part)

func make_rail(points: PackedVector3Array) -> void:
	# 양 끝의 손잡이를 기둥 쪽으로 돌려 내리고, 굽이마다 같은 단면을 공유한다.
	var curve := PackedVector3Array([points[0]+Vector3.DOWN*.18])
	var posts := preload("res://world/buildings/Structure.gd").new()
	add_child(posts)
	var tubes := {}
	var dist := 0.0
	for i in range(points.size()):
		var p := points[i]
		var end := i==0 or i==points.size()-1
		var a := p+Vector3.DOWN*.12 if i==0 else p.move_toward(points[i-1],.103)
		var b := p+Vector3.DOWN*.12 if i==points.size()-1 else p.move_toward(points[i+1],.103)
		var count := 9 if end else 4
		for j in range(count+1):
			var t := float(j)/count
			curve.append(a.lerp(p,t).lerp(p.lerp(b,t),t))
		if i>0:
			dist += p.distance_to(points[i-1])
		if end or (dist>1. and points[-1].distance_to(p)>.56):
			var height := .60 if end else .765
			var base := p+Vector3.DOWN*.77
			posts.tube(tubes,base+Vector3.UP*(height*.5),.019,height,"4d4a41")
			posts.tube(tubes,base+Vector3.UP*.029,.044,.068,"56534c")
			posts.tube(tubes,base+Vector3.UP*.067,.032,.014,"757168")
			posts.tube(tubes,p+Vector3.DOWN*(.18 if end else .046),.026,.034,"837868")
			dist = 0.
	posts.finish_tubes(tubes)
	curve.append(points[-1]+Vector3.DOWN*.18)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := points[0].direction_to(points[1]).cross(Vector3.UP).normalized()
	const SIDES := 16
	for i in curve.size():
		var axis := curve[maxi(0,i-1)].direction_to(curve[mini(i+1,curve.size()-1)])
		side = side.slide(axis).normalized()
		var up := axis.cross(side)
		for j in SIDES:
			var angle := TAU*j/SIDES
			var normal := side*cos(angle)+up*sin(angle)
			st.set_normal(normal)
			st.add_vertex(curve[i]+normal*.024)
			if i>0:
				var u := (i-1)*SIDES+j
				var v := (i-1)*SIDES+(j+1)%SIDES
				for idx: int in [u,u+SIDES,v,v,u+SIDES,v+SIDES]:
					st.add_index(idx)
	var grip := MeshInstance3D.new()
	grip.name = "BendGrip"
	grip.mesh = st.commit()
	var coat := StandardMaterial3D.new()
	coat.albedo_color = Color("77503a")
	coat.roughness = .46
	grip.material_override = coat
	add_child(grip)

func make_landing(left: Vector3,right: Vector3) -> void:
	# 2층 현관과 옆집 기초 사이에 맞춘 층계참. 첫 변은 마지막 단과 일치한다.
	var end_l := Vector3(179.41,left.y,-83.08)
	var end_r := Vector3(179.41,left.y,-84.31)
	landing = PackedVector3Array([left,right,end_r,end_l])
	surface(landing,[0,1,2,0,2,3],"e6dfd1","Concrete034")
	for pair: Array in [[right,end_r],[end_r,end_l],[end_l,left]]:
		var shift := Vector3.UP*1.45
		beam(pair[0]-shift,pair[1]-shift,0.035,2.9,"9d9587","Concrete034")
	# 문지방의 콘크리트와 층계참 사이를 받침돌로 닫는다.
	block(Vector3(end_l.x-.058,left.y-.082,-83.69),Vector3(.123,.159,1.236),"968e82","Concrete048")

func entry(h: float) -> void:
	# 비탈을 따라 올라온 길이 2층 문턱에 닿는 집.
	var at := Vector3(179.09,h,-83.68)
	block(at+Vector3(0.18,-0.134,0),Vector3(0.38,0.31,1.37),"b8b0a0","Concrete048")
	block(at+Vector3(0.1,1.04,0),Vector3(0.11,2.06,1.51),"51372a")
	var frosted := ShaderMaterial.new()
	frosted.shader = preload("res://shaders/PorchPane.gdshader")
	frosted.set_shader_parameter("grit",material("ffffff","Concrete048").albedo_texture)
	for side: float in [-1.0,1.0]:
		var leaf := at+Vector3(0.165+side*0.018,1.03,side*0.34)
		block(leaf,Vector3(0.036,1.94,0.68),"89634b","Wood098")
		block(leaf+Vector3(0.023,0.15,0),Vector3(0.012,1.41,0.594),"96a29b").material_override = frosted
		for n in range(-3,4):
			block(leaf+Vector3(0.035,0.15,n*0.078),Vector3(0.023,1.44,0.017),"533c2c")
		for n in range(-1,2):
			block(leaf+Vector3(0.039,0.15+n*0.48,0),Vector3(0.017,0.027,0.62),"5b4432")
	block(at+Vector3(0.232,1.0,0.05),Vector3(0.036,0.21,0.03),"b7a17b")
	block(at+Vector3(0.41,2.24,0),Vector3(0.88,0.085,1.91),"434745").rotation.z = -0.1
	block(at+Vector3(0.81,2.165,0),Vector3(0.054,0.09,1.93),"604931")
	var details := preload("res://world/buildings/Structure.gd").new()
	add_child(details)
	details.position = at
	for x: float in [.232,.303]:
		details.piece(Vector3(x,.029,0),Vector3(.017,.021,1.345),"79746b")
	for side: float in [-1.,1.]:
		details.piece(Vector3(.17,1.03,.708*side),Vector3(.101,2.07,.066),"704934")
		details.piece(Vector3(.48,2.144,.755*side),Vector3(.62,.063,.056),"604931",Basis(Vector3.BACK,-.1))
		for i in range(5):
			details.piece(Vector3(.194+side*.018,.248,side*(.093+.122*i)),Vector3(.014,.306,.115),"704934")
	details.piece(Vector3(.36,2.165,0),Vector3(.243,.067,.351),"494945")
	details.piece(Vector3(.36,2.105,0),Vector3(.191,.075,.298),"ffe1aa")
	for z: float in [-.128,.128]:
		details.piece(Vector3(.36,2.103,z),Vector3(.196,.081,.011),"615c52")
	# 현관 옆 외벽에 우편함과 초인종을 붙인다.
	details.piece(Vector3(.49,1.145,.868),Vector3(.376,.271,.141),"894137")
	details.piece(Vector3(.49,1.293,.851),Vector3(.407,.031,.19),"643a33",Basis(Vector3.RIGHT,-.14))
	details.piece(Vector3(.49,1.221,.793),Vector3(.29,.031,.014),"312f2a")
	details.piece(Vector3(.49,1.117,.794),Vector3(.167,.048,.014),"d5cdb9")
	details.piece(Vector3(.49,1.522,.91),Vector3(.101,.163,.051),"615c52")
	details.piece(Vector3(.49,1.492,.879),Vector3(.051,.041,.02),"d5cdb9")
	for j in range(3):
		details.piece(Vector3(.49,1.549+j*.013,.882),Vector3(.066,.006,.009),"312f2a")
	details.finish_parts()
	pot(Vector3(179.59,h,-84.18),0.112,"965934")

func garden(data: String) -> void:
	# 녹나무 아래 흙과 석축. 앞면과 계단 쪽을 엇갈려 쌓는다.
	block(Vector3(186.16,4.87,-84.8),Vector3(2.6,4.1,5.4),"877e73","Concrete034")
	block(Vector3(185.68,6.929,-83.86),Vector3(1.6,0.03,3.47),"6b5237","Ground037")
	for row in range(6):
		var y := 6.67-row*0.328
		for side: int in range(2):
			var shift := 0.36 if (row+side)%2 else 0.0
			for n in range(5):
				var begin := maxf(0.0,n*0.72-shift)
				var end := minf(2.6,(n+1)*0.72-shift)
				if end-begin < 0.05:
					continue
				var mid := (begin+end)*0.5
				var x := 184.862 if side else 184.86+mid
				var z := -82.1-mid if side else -82.098
				var stone := Vector3(end-begin-0.012,0.317,0.085)
				if side:
					stone = Vector3(stone.z,stone.y,stone.x)
				var tint: String = ["b5ae9d","b3aa97","bcb5a6"][(row*2+n)%3]
				block(Vector3(x,y,z),stone,tint,"Concrete048")
	block(Vector3(184.90,6.907,-84.0),Vector3(0.20,0.142,3.95),"ccc5b5","Concrete034")
	block(Vector3(186.24,6.907,-82.10),Vector3(2.48,0.142,0.20),"ccc5b5","Concrete034")
	plant(data,"kusu",Vector3(185.73,6.92,-83.9),0.69)
	plant(data,"shrub",Vector3(185.24,6.94,-82.68),0.67)
	plant(data,"shrub",Vector3(185.95,6.94,-82.52),0.47)
	plant(data,"shrub",Vector3(185.13,6.94,-83.3),0.41)
	plant(data,"shrub",Vector3(185.29,6.94,-84.94),0.57)
	for house: Dictionary in world.houses:
		if house.id=="B2385":
			var corner := Vector3(house.poly[0][0],0,-house.poly[0][1])
			var behind := Vector3(house.poly[1][0],0,-house.poly[1][1])
			var upper := preload("res://world/districts/hillside/UpperGarden.gd").new()
			add_child(upper)
			upper.build(corner,behind.direction_to(corner),material("ffffff","Concrete048").albedo_texture,material("ffffff","Wood098").albedo_texture)
			break

var alley_windows := preload("res://world/buildings/AlleyWindow.gd").new()

func build_house(house: Dictionary) -> void:
	var poly := PackedVector2Array()
	var roof := PackedVector3Array()
	var z: float = house.z
	var levels := 1 if house.id == "B2385" else 2
	var old: bool = house.id in ["B2388","B2386"]
	var corner_shop: bool = house.id=="B2388"
	var pale: bool = house.id=="B2392" or corner_shop
	var h := levels*2.64
	for i in range(house.poly.size()-1):
		var pt: Array = house.poly[i]
		poly.append(Vector2(pt[0],-float(pt[1])))
		roof.append(Vector3(pt[0],z+h,-float(pt[1])))
	surface(roof,Geometry2D.triangulate_polygon(poly),"454751","Concrete034")
	for i in range(roof.size()):
		var a := roof[i]-Vector3.UP*h
		var b := roof[(i+1)%roof.size()]-Vector3.UP*h
		var d := (b-a).normalized()
		var out := d.cross(Vector3.UP)
		if not Geometry2D.is_polygon_clockwise(poly):
			out = -out
		var base := z-2.0
		beam(a-Vector3.UP*base/2,b-Vector3.UP*base/2,0.14,base,"afa391","Concrete034")
		if corner_shop and i==1:
			beam(a+Vector3.UP*h/2,b+Vector3.UP*h/2,.09,h,"563c38","WoodSiding009")
			# N308 측면의 낮은 박공. 앞 간판 뒤에 숨는 지붕 깊이는 추정.
			var eaves := a+Vector3.UP*h
			var back := b+Vector3.UP*h
			var peak := eaves.lerp(back,.45)+Vector3.UP*1.03
			var end := peak-out*4.72
			surface(PackedVector3Array([eaves,peak,back]),PackedInt32Array([0,1,2,2,1,0]),"563c38","WoodSiding009")
			for edge: Vector3 in [eaves,back]:
				var far := roof[0] if edge==eaves else roof[3]
				var lip := edge+out*.17
				surface(PackedVector3Array([lip,peak+out*.17,end,far]),PackedInt32Array([0,1,2,0,2,3]),"393941","Concrete034")
				beam(edge+out*.082,peak+out*.082,.21,.12,"373237")
			surface(PackedVector3Array([roof[0],end,roof[3]]),PackedInt32Array([0,1,2]),"393941","Concrete034")
			for j in 24:
				var batten := a.lerp(b,(j+.5)/24.)+out*.054+Vector3.UP*h*.5
				block(batten,Vector3(.024,h,.024),"453232")
		else:
			beam(a+Vector3.UP*h/2,b+Vector3.UP*h/2,0.09,h,"fffefa" if pale else ("fbe8ca" if old else "e6e1cf"),"Plaster001")
		for level in range(levels):
			var origin := a+Vector3.UP*level*2.64
			var end := b+Vector3.UP*level*2.64
			var by_stair: bool = house.id == "B2386" and i in [0,1,5] and level == 0
			var overhang := 0.16 if by_stair or (pale and i in [0,1]) else 0.55
			var eave := Vector3.UP*2.58 + out*(overhang*0.5-0.075)
			beam(origin+eave-d*0.075,end+eave+d*0.075,overhang,0.12,"c9c6ba" if pale else "424650")
			if old and level == 0 and not corner_shop:
				var skirt := Vector3.UP*0.58 + out*0.06
				beam(origin+skirt,end+skirt,0.06,1.16,"a0836b","WoodSiding009")
			var n := floori(a.distance_to(b)/2.18)
			for j in range(n):
				var center := origin.lerp(end,(j+0.5)/n)+Vector3.UP*1.65
				# 안쪽 계단과 맞닿은 벽은 1층 창이 층계참 아래에 묻힌다.
				if corner_shop and i==1 and (level==0 or j!=0):
					continue
				if i==0 and (house.id=="B2392" or (house.id=="B2386" and level==0)):
					continue
				add_child(alley_windows.build(house.id,i,level,j,center,out))
		block(a+d*0.2+out*0.16+Vector3.UP*h/2,Vector3(0.073,h,0.073),"d4d0bd" if pale else "605950")

func pot(at: Vector3, radius: float, color: String) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius*0.71
	mesh.top_radius = radius
	mesh.height = radius*1.35
	mesh.radial_segments = 20
	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	obj.material_override = material(color,"Concrete034")
	obj.position = at+Vector3.UP*mesh.height*0.5
	add_child(obj)
	var data := ProjectSettings.globalize_path("res://").path_join("assets/map/")
	var rim := at+Vector3.UP*mesh.height
	pipe(rim-Vector3.UP*.04,rim+Vector3.UP*.006,radius*1.07,color)
	pipe(rim+Vector3.UP*.005,rim+Vector3.UP*.009,radius*.89,"503d32")
	plant(data,"shrub",rim,radius*2.35)

func view(i: int) -> void:
	if i == 3:
		camera.position = line[-1]+Vector3.UP*1.56
		camera.look_at(line[stair_start+4]+Vector3.UP*0.25)
		return
	if i == 4:
		camera.position = line[stair_start+3]+Vector3.UP*1.56
		camera.look_at(line[-2]+Vector3.UP*0.93)
		return
	var positions := [1,9,stair_start+4]
	var idx: int = positions[i]
	camera.position = line[idx]+Vector3.UP*1.56
	camera.look_at(line[stair_start+2 if i < 2 else 3]+Vector3.UP*(1.96 if i < 2 else 1.05))

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode >= KEY_1 and event.keycode <= KEY_5:
			view(event.keycode-KEY_1)
		if event.keycode == KEY_ESCAPE:
			get_tree().quit()

func _process(delta: float) -> void:
	camera.rotation.y += Input.get_axis("ui_right","ui_left") * delta
