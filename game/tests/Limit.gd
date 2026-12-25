extends SceneTree
## 한 장면에 빛 설정과 폴리곤을 한 단계씩 더 얹으며 그림, 한 장 그리는 시간, 메모리를 남긴다. 게임의 기본값은 바뀌지 않는다.
## 맥에서는 tools/agent/limit.py 로 켠다. 메모리가 모자라면 거기서 끈다. 단계마다 바로 저장하므로 꺼져도 앞의 결과는 남는다.
## --out 폴더, --airs 0,2, --at x,z,방위 (기본은 상점가 입구), --eye 2.05, --fov 90, --only 이름,이름 (앞 단계를 쌓지 않고 그것만)
## --only-stack 이름,이름 (고른 것만 차례로 얹는다), --msaa 2 (켤 때부터 끝까지)
## --near 45 이면 둘레만 남긴다(메모리가 작은 클라우드에서). --heavy 이면 삼각형을 늘려 가는 시험까지 한다.
const Town := preload("res://world/Town.gd")
const Shots := preload("res://tests/Shots.gd")
var town: Town
var env: Environment
var folder := ""
var lamps: Array[Light3D] = []
var made: Array[Node] = []
var before: Image
var rows: Array[Dictionary] = []
var air := 0

func _initialize() -> void:
	call_deferred("run")

func option(flag: String,fallback: String) -> String:
	var args := OS.get_cmdline_user_args()
	var i := args.find(flag)
	return args[i+1] if i>=0 and i+1<args.size() else fallback

func frames(count: int) -> void:
	for i in count:
		await RenderingServer.frame_post_draw

func run() -> void:
	if RenderingServer.get_current_rendering_method()!="forward_plus":
		push_error("[limit] --rendering-method forward_plus 로 켜야 합니다")
		quit(1)
		return
	folder = option("--out","/tmp/hare-limit")
	DirAccess.make_dir_recursive_absolute(folder)
	# 도중에 바꾸면 모든 셰이더를 한꺼번에 다시 번역하느라 메모리가 튄다. 마을을 세우기 전에 정한다.
	# 따로 주지 않으면 게임의 기본값 그대로다.
	if option("--msaa","")!="":
		root.msaa_3d = {"2":Viewport.MSAA_2X,"4":Viewport.MSAA_4X}.get(option("--msaa",""),Viewport.MSAA_DISABLED)
	# 게임의 둘에 시험 상자 여섯(boxes). 다른 묶음은 게임과 같은 메모리로 잰다.
	var only := option("--only-stack",option("--only",""))
	if only=="" or "비침 상자 촘촘히" in only.split(","):
		Shots.more_probes(root,8)
	town = Town.new()
	root.add_child(town)
	town.preview = true
	town.set_physics_process(false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	var at := option("--at","257.5,-71,45").split_floats(",")
	var spot := Vector2(at[0],at[1])
	town.camera.position = Vector3(spot.x,town.walker.height_at(spot)+float(option("--eye","2.05")),spot.y)
	town.camera.rotation = Vector3(0,-deg_to_rad(at[2]),0)
	town.camera.fov = float(option("--fov","90"))
	env = town.camera.environment
	var near := float(option("--near","0"))
	if near>0.:
		trim(near)
	# 하늘빛 지도가 다 만들어질 때까지
	var look: HareLook = town.fresh_look
	while look.sky_map and not look.sky_map.image:
		await process_frame
	for text in option("--airs","0,2").split(","):
		air = int(text)
		town.set_air(air)
		await frames(60 if near<=0. else 16)
		# 비와 구름, 나뭇잎이 움직이면 단계끼리 견줄 수 없어 멈춰 둔다.
		town.process_mode = Node.PROCESS_MODE_DISABLED
		Engine.time_scale = 0.
		before = null
		await climb()
		Engine.time_scale = 1.
		town.process_mode = Node.PROCESS_MODE_INHERIT
	print("[limit] 끝")
	OS.kill(OS.get_process_id())

func trim(near: float) -> void:
	var air_node := town.fresh_look.air
	# 지운 것을 움직이려다 오류가 쌓이지 않게 마을의 움직임을 멈춘다. 비침 상자와 빛 지도는 그대로 돈다.
	for node: Node in town.find_children("*","",true,false):
		if node!=town.fresh_look and not town.fresh_look.is_ancestor_of(node):
			node.set_process(false)
			node.set_physics_process(false)
	town.set_process(false)
	for node: GeometryInstance3D in town.find_children("*","GeometryInstance3D",true,false):
		if node.layers&HareCover.SCREEN or air_node.is_ancestor_of(node):
			continue
		var box := node.global_transform*node.get_aabb()
		if box.get_center().distance_to(town.camera.position)-box.size.length()*.5>near:
			node.queue_free()
	var finish: HareFinish = town.fresh_look.finish
	finish.airy = finish.airy.filter(func(n) -> bool: return is_instance_valid(n) and not n.is_queued_for_deletion())

# 이름, 얹기, 되돌리기. 앞의 것을 켠 채 다음 것을 얹는다.
func climb() -> void:
	var sun := town.sunlight
	var wide: float = HareLook.AIR[air][9]
	var width := sun.light_angular_distance
	var reach := sun.directional_shadow_max_distance
	var blur := sun.shadow_blur
	var haze: float = town.sky.state.haze
	lamps.assign(town.find_children("*","OmniLight3D",true,false)+town.find_children("*","SpotLight3D",true,false))
	var list := [
		["지금",func() -> void: pass,func() -> void: pass],
		["구석 그늘",corners.bind(true,wide),corners.bind(false,wide)],
		["화면 반사",mirror.bind(true),mirror.bind(false)],
		["입체 안개",mist.bind(true,haze),mist.bind(false,haze)],
		["번지는 해 그림자",func() -> void:
			sun.light_angular_distance = .5
			sun.shadow_blur = 1.
			sun.directional_shadow_max_distance = 90.
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
			RenderingServer.directional_shadow_atlas_set_size(8192,false)
			,func() -> void:
			sun.light_angular_distance = width
			sun.shadow_blur = blur
			sun.directional_shadow_max_distance = reach
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
			RenderingServer.directional_shadow_atlas_set_size(4096,false)],
		["등불 그림자",lamp_shade.bind(true),lamp_shade.bind(false)],
		["창마다 등",window_lamps,clear],
		["가까이 되비치는 빛",func() -> void: env.ssil_enabled = true,func() -> void: env.ssil_enabled = false],
		["비침 상자 촘촘히",boxes,clear],
		["먼 모형 그대로",detail.bind(true),detail.bind(false)],
	]
	# --only 는 하나씩 켰다 끄고, --only-stack 은 고른 것을 차례로 얹는다.
	var chosen := option("--only-stack","")
	var stacked := chosen!="" or option("--only","")==""
	var only := chosen if chosen!="" else option("--only","")
	var skip := option("--skip","").split(",",false)
	# 이미 기본으로 켜진 것은 꺼 두고 시작해야 얹었을 때의 차이가 나온다.
	if only=="" or "구석 그늘" in only.split(","):
		corners(false,wide)
	if only=="" or "화면 반사" in only.split(","):
		mirror(false)
	var worn: Array[Callable] = []
	for step: Array in list:
		if only!="" and step[0]!="지금" and step[0] not in only.split(",") or step[0] in skip:
			continue
		print("[limit] 시작 ",air," ",step[0])
		await (step[1] as Callable).call()
		await note(step[0])
		if stacked:
			worn.push_front(step[2])
		else:
			await (step[2] as Callable).call()
			clear()
			await frames(4)
	if (only=="" or "겹치기" in only.split(",")) and "겹치기" not in skip:
		for count: String in option("--stack","16,64").split(","):
			await gather(int(count))
	# 메모리를 가장 많이 쓰는 것은 끝에 둔다. 여기서 꺼져도 앞의 결과는 다 남는다.
	if (only=="" or "되비치는 빛" in only.split(",")) and "되비치는 빛" not in skip:
		print("[limit] 시작 ",air," 되비치는 빛")
		bounce()
		await note("되비치는 빛")
	if "--heavy" in OS.get_cmdline_user_args() and air==0:
		await load_up()
	for undo in worn:
		await undo.call()
	clear()

## 화면이 자리를 잡은 뒤 시간과 메모리를 적고 그림을 남긴다. 앞 단계와 달라진 정도도 함께 적는다.
func note(title: String) -> void:
	await frames(int(option("--settle","40")))
	var times: Array[float] = []
	var last := Time.get_ticks_usec()
	for i in int(option("--frames","30")):
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append((now-last)*.001)
		last = now
	times.sort()
	write(title,times[times.size()>>1],root.get_texture().get_image())

func write(title: String,ms: float,image: Image) -> void:
	image.convert(Image.FORMAT_RGB8)
	var row := {"날씨":air,"단계":title,"ms":snappedf(ms,.1),"그래픽MB":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576,
		"프로그램MB":OS.get_static_memory_usage()/1048576,"삼각형":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		"달라짐":snappedf(changed(image),.01)}
	rows.append(row)
	before = image
	image.save_png(folder.path_join("%d_%02d_%s.png" % [air,rows.size(),title.replace(" ","_")]))
	var out := FileAccess.open(folder.path_join("limit.json"),FileAccess.WRITE)
	out.store_string(JSON.stringify(rows,"\t"))
	out.close()
	print("[limit] ",JSON.stringify(row))

# 앞 그림과 다른 정도(0~100). 눈에 띄는지는 그림으로 본다.
func changed(image: Image) -> float:
	if not before:
		return 0.
	var sum := 0.
	var a := before.get_data()
	var b := image.get_data()
	for i in range(0,a.size(),7):
		sum += absi(a[i]-b[i])
	return sum/ceilf(a.size()/7.)/2.55

func corners(on: bool,wide: float) -> void:
	env.ssao_enabled = on
	env.ssao_radius = 2.5
	env.ssao_intensity = 3.
	env.ssao_power = 1.5
	town.contact_material.set_shader_parameter("wide_shade",0. if on else wide)

func mirror(on: bool) -> void:
	env.ssr_enabled = on
	env.ssr_max_steps = 256
	env.ssr_depth_tolerance = 1.
	env.ssr_fade_in = 0.
	env.ssr_fade_out = 1.
	RenderingServer.environment_set_ssr_half_size(false)

# 화면에 덧칠하던 안개 대신 빛을 받는 안개. 천창과 등불 둘레가 뿌옇게 밝아진다.
func mist(on: bool,haze: float) -> void:
	RenderingServer.environment_set_volumetric_fog_volume_size(128,128)
	env.volumetric_fog_enabled = on
	env.volumetric_fog_density = float(option("--fog",".025" if air==2 else ".010"))
	env.volumetric_fog_length = 70.
	env.volumetric_fog_anisotropy = .55
	env.volumetric_fog_ambient_inject = .6
	env.volumetric_fog_sky_affect = .3
	town.contact_material.set_shader_parameter("haze",0. if on else haze)

func lamp_shade(on: bool) -> void:
	root.positional_shadow_atlas_size = 8192 if on else 2048
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if on else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	for lamp in lamps:
		if lamp.global_position.distance_to(town.camera.position)<45.:
			lamp.shadow_enabled = on
			lamp.light_size = .12 if on else 0.

func clear() -> void:
	for node in made:
		node.queue_free()
	made.clear()

## 비 오는 날과 저녁에 불 켜진 창에서 길로 새는 빛. 가까운 창 스물네 곳에만 놓는다.
func window_lamps() -> void:
	var glow: MeshInstance3D = town.fresh_look.air.glow
	if not glow or town.sky.state.lamp<=0.:
		return
	var data := glow.mesh.surface_get_arrays(0)
	var base: PackedFloat32Array = data[Mesh.ARRAY_CUSTOM0]
	var front: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var spots := []
	for i in range(0,front.size(),6):
		var at := Vector3(base[i*3],base[i*3+1],base[i*3+2])
		spots.append([at.distance_to(town.camera.position),at+front[i]*.35])
	spots.sort_custom(func(a: Array,b: Array) -> bool: return a[0]<b[0])
	for spot: Array in spots.slice(0,24):
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ffc489")
		lamp.light_energy = .8*town.sky.state.lamp
		lamp.omni_range = 5.
		lamp.light_size = .3
		lamp.shadow_enabled = true
		town.add_child(lamp)
		lamp.global_position = spot[1]
		made.append(lamp)

## 길을 따라 6m마다 제자리의 비침을 담는다. 걷는 사람을 따라다니는 큰 상자보다 비친 모습이 제자리에 맞는다.
func boxes() -> void:
	var ahead := -town.camera.global_basis.z
	for i in 6:
		var probe := ReflectionProbe.new()
		probe.size = Vector3(14,9,14)
		probe.box_projection = true
		probe.blend_distance = 3.
		probe.max_distance = 60.
		probe.enable_shadows = true
		probe.cull_mask = HareLook.ALL&~HareCover.SCREEN
		probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		probe.position = town.camera.position+ahead*i*6.
		town.add_child(probe)
		made.append(probe)
	await frames(60 if option("--near","0")=="0" else 40)

## 둘레 40m 의 벽과 바닥이 서로 물들이는 빛. 우리 재질은 셰이더라 원래 색의 평균으로 대신 굽는다.
func bounce() -> void:
	var gi := VoxelGI.new()
	gi.size = Vector3(48,20,48)
	gi.subdiv = VoxelGI.SUBDIV_256
	gi.position = town.camera.position-town.camera.global_basis.z*14.+Vector3(0,6,0)
	town.add_child(gi)
	made.append(gi)
	var stand := stand_in(AABB(gi.position-gi.size*.5,gi.size))
	gi.bake(stand)
	stand.queue_free()
	if not gi.data:
		push_error("[limit] 되비치는 빛을 굽지 못함")
		return
	gi.data.interior = false
	gi.data.energy = float(option("--bounce","1.0"))
	gi.data.propagation = .6
	RenderingServer.voxel_gi_set_quality(RenderingServer.VOXEL_GI_QUALITY_HIGH)

func stand_in(area: AABB) -> Node3D:
	var origin := {}
	var finish: HareFinish = town.fresh_look.finish
	for old: Material in finish.swaps:
		if finish.swaps[old] and old!=finish.swaps[old]:
			origin[finish.swaps[old]] = old
	var plain := {}
	var out := Node3D.new()
	town.add_child(out)
	for node: GeometryInstance3D in town.find_children("*","GeometryInstance3D",true,false):
		# 20cm 남짓한 칸으로 나누므로 그보다 작은 물건은 빛에 티가 나지 않는다.
		if not node.is_visible_in_tree() or node.layers&HareCover.SCREEN or node.get_aabb().get_longest_axis_size()*node.global_basis.get_scale().x<.4 or not area.intersects(node.global_transform*node.get_aabb()):
			continue
		if node is MeshInstance3D and node.mesh:
			copy(out,node.mesh,node.global_transform,node,origin,plain)
		elif node is MultiMeshInstance3D and node.multimesh and node.multimesh.mesh:
			for i in node.multimesh.instance_count:
				var place: Transform3D = node.global_transform*node.multimesh.get_instance_transform(i)
				if area.has_point(place.origin) and (place*node.multimesh.mesh.get_aabb()).get_longest_axis_size()>=.4:
					copy(out,node.multimesh.mesh,place,node,origin,plain)
	print("[limit] 빛을 되비칠 물건 ",out.get_child_count())
	return out

func copy(out: Node3D,mesh: Mesh,place: Transform3D,source: GeometryInstance3D,origin: Dictionary,plain: Dictionary) -> void:
	var twin := MeshInstance3D.new()
	twin.mesh = mesh
	out.add_child(twin)
	twin.global_transform = place
	for i in mesh.get_surface_count():
		var mat: Material = source.material_override if source.material_override else (source.get_active_material(i) if source is MeshInstance3D else mesh.surface_get_material(i))
		if not plain.has(mat):
			var flat := StandardMaterial3D.new()
			flat.albedo_color = Color(.36,.34,.31)
			var old: Material = origin.get(mat,mat)
			if old is StandardMaterial3D:
				flat.albedo_color = old.albedo_color
				if old.albedo_texture:
					var small: Image = old.albedo_texture.get_image()
					if small.is_compressed():
						small.decompress()
					small.resize(1,1,Image.INTERPOLATE_TRILINEAR)
					flat.albedo_color *= small.get_pixel(0,0)
				if old.emission_enabled:
					flat.emission_enabled = true
					flat.emission = old.emission
					flat.emission_energy_multiplier = old.emission_energy_multiplier
			plain[mat] = flat
		twin.set_surface_override_material(i,plain[mat])

# 멀어지면 단순한 모형으로 바꾸거나 감추던 거리를 두 배로 늘린다.
func detail(on: bool) -> void:
	root.mesh_lod_threshold = 0. if on else 1.
	for node: GeometryInstance3D in town.find_children("*","GeometryInstance3D",true,false):
		if node.visibility_range_end>0. or node.visibility_range_begin>0.:
			var by := 2. if on else .5
			node.visibility_range_end *= by
			node.visibility_range_begin *= by

## 카메라와 해와 등을 조금씩 흔들며 여러 번 그려 평균한다. 사진을 찍을 때만 쓴다.
## 가장자리가 매끈해지고, 그림자는 멀수록 번지고, 초점이 맞는 곳에서 멀어지면 흐려진다. 메모리는 거의 늘지 않는다.
func gather(count: int) -> void:
	var size := root.get_texture().get_size()
	# 엔진 안에서 쌓으면 다른 효과를 켰다 끈 뒤 몇 줄이 까맣게 빠졌다. 장마다 남겨 두고 limit.py 가 평균을 낸다.
	var sheets := folder.path_join("%d_%d장_겹치기" % [air,count])
	DirAccess.make_dir_recursive_absolute(sheets)
	var eye := town.camera
	var home := eye.global_transform
	var fov := eye.fov
	var sun_home := town.sunlight.global_transform
	var soft := town.sunlight.light_angular_distance
	var smooth := root.screen_space_aa
	var focus := float(option("--focus","9"))
	var lens := float(option("--lens","0.006"))
	var half := tan(deg_to_rad(fov*.5))
	town.sunlight.light_angular_distance = 0.
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	root.texture_mipmap_bias = -.7
	var places := lamps.map(func(l: Light3D) -> Vector3: return l.position)
	var start := Time.get_ticks_usec()
	for i in count:
		# 고루 흩어지는 수열
		var a := Vector2(fposmod(.5+i*.7548777,1.),fposmod(.5+i*.5698403,1.))-Vector2(.5,.5)
		var b := i*2.39996
		var c := sqrt((i+.5)/count)
		var ring := Vector2(cos(b),sin(b))*c
		var tilt := Vector2(cos(b*1.7),sin(b*1.7))*sqrt(fposmod(.5+i*.6180340,1.))
		var step := ring*lens
		eye.global_position = home.origin+home.basis.x*step.x+home.basis.y*step.y
		var unit := 2.*half*eye.near/size.y
		eye.set_frustum(2.*half*eye.near,a*unit-step*eye.near/focus,eye.near,eye.far)
		town.sunlight.global_basis = sun_home.basis.rotated(sun_home.basis.x.normalized(),deg_to_rad(.27)*tilt.x).rotated(sun_home.basis.y.normalized(),deg_to_rad(.27)*tilt.y)
		for k in lamps.size():
			if lamps[k].shadow_enabled:
				lamps[k].position = places[k]+Vector3(tilt.x,ring.x,tilt.y)*.06
		await frames(3 if i==0 else 2)
		var image := root.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		image.save_png(sheets.path_join("%03d.png" % i))
	var ms := (Time.get_ticks_usec()-start)*.001
	eye.set_perspective(fov,eye.near,eye.far)
	eye.global_transform = home
	town.sunlight.global_transform = sun_home
	town.sunlight.light_angular_distance = soft
	root.screen_space_aa = smooth
	root.texture_mipmap_bias = 0.
	for k in lamps.size():
		lamps[k].position = places[k]
	print("[limit] %d %d장 겹치기 %.0fms" % [air,count,ms])

## 눈앞에 저마다 다른 모형을 더 놓아 삼각형을 얼마나 늘려도 되는지 본다. 같은 것을 여러 번 놓는 것보다 메모리가 많이 든다.
func load_up() -> void:
	var paint := town.fresh_look.finish.coat(StandardMaterial3D.new())
	var front := town.camera.global_transform
	var total := 0
	for goal: int in [2,5,10,20,30,40]:
		while total<goal*10:
			var ball := SphereMesh.new()
			ball.radius = .05
			ball.height = .1
			ball.radial_segments = 250
			ball.rings = 199
			var own := ArrayMesh.new()
			own.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ball.get_mesh_arrays())
			var node := MeshInstance3D.new()
			node.mesh = own
			node.material_override = paint
			town.add_child(node)
			node.global_position = front*Vector3((total%25-12)*.11,(floori(total/25.)-8)*.11,-3.)
			made.append(node)
			total += 1
		await note("삼각형 %d만 더" % (goal*100))
	clear()
