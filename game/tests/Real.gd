extends "res://tests/Limit.gd"
## 상점가 입구 한 장면에 현실감 효과를 골라 얹어 그린다. 게임의 기본값은 바뀌지 않는다.
## --looks "지금;빛;빛=1.6+바탕=.35;바닥" 처럼 적으면 한 번 켜서 차례로 찍는다. 더하기로 이은 것은 함께 켜고, = 뒤는 세기다.
## 바탕 = 사방에서 고루 드는 빛의 몫(1이 지금), 빛 = 천창에서 내려오는 넓은 빛, 등 = 형광등의 세기(1이 지금)
## 튐 = 벽과 바닥이 서로 물들이는 빛(VoxelGI), 고른튐 = 같은 일을 하는 다른 방식(SDFGI), 잔튐 = 화면 안의 되비침(SSIL)
## 바닥 = 짙은 알갱이와 판마다 다른 색과 때, 비침 = 화면 반사(SSR), 윤 = 쇠와 칠한 면의 거칠기에 곱하는 값, 상자 = 비침 상자 촘촘히
## 노출, 대비, 채도 = 사진기의 몫(1이 지금)
## 세월의 흔적은 마을을 세울 때 정해지므로 --aged 를 함께 주고 켠다.
## 자리와 날씨는 Limit.gd 와 같다. --at x,z,방위 --airs 0,2 --near 60(둘레만 남긴다)
const EVERY := {"바탕":.55,"빛":1.,"등":.6,"튐":1.,"고른튐":1.,"잔튐":1.,"바닥":1.,"비침":1.,"윤":.7,"상자":1.,"노출":.85,"대비":1.12,"채도":.92}
var panes: Array[AreaLight3D] = []
var dulled := {}

## 구역을 하나 세울 때마다 먼 물건의 모양을 바로 비워, 다 세울 때까지 메모리가 쌓이지 않게 한다.
## 마감(Look.gd)이 재질을 바꾸기 전이라 셰이더와 그림도 그만큼 덜 든다.
func run() -> void:
	folder = option("--out","/tmp/hare-real")
	DirAccess.make_dir_recursive_absolute(folder)
	root.msaa_3d = {"2":Viewport.MSAA_2X,"4":Viewport.MSAA_4X}.get(option("--msaa","2"),Viewport.MSAA_DISABLED)
	var at := option("--at","257.5,-71,45").split_floats(",")
	var spot := Vector2(at[0],at[1])
	var near := float(option("--near","60"))
	town = Town.new()
	var line: Array[Node] = []
	town.child_entered_tree.connect(func(child: Node) -> void:
		if child is HareLook:
			thin(town,spot,near)
			return
		line.append(child)
		if line.size()>3:
			var old: Node = line.pop_front()
			if is_instance_valid(old) and old.get_script() and old is Node3D:
				thin(old,spot,near))
	root.add_child(town)
	town.preview = true
	town.set_physics_process(false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	town.camera.position = Vector3(spot.x,town.walker.height_at(spot)+float(option("--eye","2.05")),spot.y)
	town.camera.rotation = Vector3(deg_to_rad(float(option("--pitch","0"))),-deg_to_rad(at[2]),0)
	town.camera.fov = float(option("--fov","90"))
	env = town.camera.environment
	var look: HareLook = town.fresh_look
	if "--bake-only" in OS.get_cmdline_user_args():
		air = int(option("--airs","0"))
		town.set_air(air)
		town.sky.step = 1.
		town.sky.apply()
		bounce()
		OS.kill(OS.get_process_id())
		return
	# 첫 그림을 그리기 전에 효과를 켜 둔다. 켜기 전 모습의 셰이더까지 준비하면 메모리가 두 배로 뛴다.
	# 묶음을 하나만 주면 그 모습만 준비한다. 메모리가 모자라면 묶음마다 게임을 새로 켠다.
	root.disable_3d = true
	while look.sky_map and not look.sky_map.image:
		await process_frame
	for text in option("--airs","0").split(","):
		air = int(text)
		town.set_air(air)
		town.sky.step = 1.
		town.sky.apply()
		await frames(6)
		look._process(8.)
		town.process_mode = Node.PROCESS_MODE_DISABLED
		Engine.time_scale = 0.
		before = null
		await climb()
		Engine.time_scale = 1.
		town.process_mode = Node.PROCESS_MODE_INHERIT
	print("[real] 끝")
	OS.kill(OS.get_process_id())

func thin(from: Node,spot: Vector2,reach: float) -> void:
	for node: GeometryInstance3D in from.find_children("*","GeometryInstance3D",true,false):
		if node.get_parent() is Camera3D or node.layers&HareCover.SCREEN or not (node is MeshInstance3D and node.mesh or node is MultiMeshInstance3D and node.multimesh):
			continue
		var box: AABB = node.global_transform*node.get_aabb()
		if Rect2(box.position.x,box.position.z,box.size.x,box.size.z).grow(reach).has_point(spot):
			continue
		node.material_override = null
		if node is MeshInstance3D:
			node.mesh = null
		else:
			node.multimesh = null

func climb() -> void:
	lamps.assign(town.find_children("*","OmniLight3D",true,false)+town.find_children("*","SpotLight3D",true,false))
	var bare := [env.ambient_light_energy,town.fresh_look.exposure,env.adjustment_enabled,env.adjustment_contrast,env.adjustment_saturation]
	for text in option("--looks","지금;바탕+빛;바탕+빛+튐;바닥;비침+윤;바탕+빛+튐+바닥+비침+윤").split(";",false):
		var worn := {}
		for part in text.split("+",false):
			var title := part.get_slice("=",0)
			if title in EVERY:
				worn[title] = float(part.get_slice("=",1)) if part.contains("=") else float(EVERY[title])
			elif title!="지금":
				push_error("[real] 모르는 효과 "+part)
		print("[real] 시작 ",air," ",text)
		for part: String in EVERY:
			if part in worn:
				await wear(part,worn[part])
		root.disable_3d = false
		if "고른튐" in worn:
			await frames(int(option("--gather","60")))
		await note(text)
		clear()
		for part: String in worn:
			shed(part,bare)
		await frames(6)

func wear(part: String,power: float) -> void:
	match part:
		"바탕": env.ambient_light_energy *= power
		"빛": skylight(power)
		"등":
			for lamp: OmniLight3D in town.get_tree().get_nodes_in_group("arcade_lamps"):
				lamp.set_meta("bare",lamp.light_energy)
				lamp.light_energy *= power
		"튐":
			bounce()
			for node in made:
				if node is VoxelGI and node.data:
					node.data.energy = power
					node.data.interior = true
					node.data.use_two_bounces = true
			# 튀는 빛이 그늘을 스스로 만드니 하늘빛 지도의 몫을 줄인다.
			town.fresh_look.finish.set_sky(null,float(option("--map",".4")))
		"고른튐":
			env.sdfgi_enabled = true
			env.sdfgi_use_occlusion = true
			env.sdfgi_read_sky_light = true
			env.sdfgi_bounce_feedback = .6
			env.sdfgi_cascades = 4
			env.sdfgi_min_cell_size = .2
			env.sdfgi_energy = power
			town.fresh_look.finish.set_sky(null,float(option("--map",".4")))
		"잔튐":
			env.ssil_enabled = true
			env.ssil_radius = 4.
			env.ssil_intensity = power
		"바닥": lay(power)
		"비침": mirror(true)
		"윤": gloss(power)
		"상자": await boxes()
		# 눈이 익는 몫을 Look.gd 가 장마다 다시 셈하므로 그 바탕값을 바꾼다.
		"노출":
			town.fresh_look.exposure *= power
			await frames(3)
			env.tonemap_exposure = town.fresh_look.exposure*town.fresh_look.used_to
		"대비":
			env.adjustment_enabled = true
			env.adjustment_contrast *= power
		"채도":
			env.adjustment_enabled = true
			env.adjustment_saturation *= power

func shed(part: String,bare: Array) -> void:
	match part:
		"바탕": env.ambient_light_energy = bare[0]
		"빛": panes.clear()
		"등":
			for lamp: OmniLight3D in town.get_tree().get_nodes_in_group("arcade_lamps"):
				lamp.light_energy = lamp.get_meta("bare")
		"튐": town.fresh_look.finish.set_sky(null,1.)
		"고른튐":
			env.sdfgi_enabled = false
			town.fresh_look.finish.set_sky(null,1.)
		"잔튐": env.ssil_enabled = false
		"바닥": lay(0.)
		"비침": mirror(false)
		"윤":
			for mat: ShaderMaterial in dulled:
				mat.set_shader_parameter("rough",dulled[mat])
			dulled.clear()
		"노출":
			town.fresh_look.exposure = bare[1]
			env.tonemap_exposure = bare[1]*town.fresh_look.used_to
		"대비","채도":
			env.adjustment_enabled = bare[2]
			env.adjustment_contrast = bare[3]
			env.adjustment_saturation = bare[4]

func lay(power: float) -> void:
	for mat: ShaderMaterial in town.fresh_look.finish.coated+town.fresh_look.finish.shaded:
		if mat.shader and mat.shader.code.contains("uniform float real_floor"):
			mat.set_shader_parameter("real_floor",power)

## 천창의 칸마다 아래로 비추는 넓은 빛을 단다. 길 가운데와 간판의 윗면은 밝고 처마 안쪽 벽은 어두워진다.
func skylight(power: float) -> void:
	var arcade: Node3D = town.get_node("Arcade")
	const LONG := 9.
	var day: float = town.sky.state.roof
	for i in 13:
		var at: float = arcade.WEST+LONG*(i+.5)
		arcade.turn_at(at)
		var place: Transform3D = arcade.wall*Transform3D(Basis.IDENTITY,Vector3(at,arcade.RIM-.25,(arcade.GLASS_N+arcade.GLASS_S)*.5))
		if place.origin.distance_to(town.camera.position)>45.:
			continue
		var pane := AreaLight3D.new()
		pane.area_size = Vector2(LONG-.3,arcade.GLASS_S-arcade.GLASS_N-.2)
		pane.area_range = 16.
		pane.area_normalize_energy = true
		pane.light_color = Color("eaf1f2")
		pane.light_energy = power*8.*day
		pane.light_specular = .4
		pane.shadow_enabled = true
		town.add_child(pane)
		made.append(pane)
		# 넓은 빛은 제 -Z 쪽을 비춘다.
		pane.global_transform = place*Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3.ZERO)
		panes.append(pane)
	arcade.wall = arcade.straight
	print("[real] 천창 빛 ",panes.size())

## 굽는 데 메모리가 많이 든다. 자리마다 한 번만 구워 파일로 남기고 다음부터는 그것을 읽는다(--gi 파일).
## 40 m 를 128칸으로 나눈다. 한 칸이 31 cm 라 벽과 바닥, 간판까지 잡힌다. --bake-only 이면 굽기만 하고 끝낸다.
func bounce() -> void:
	var kept := option("--gi",folder.path_join("bounce_%d.res" % air))
	var gi := VoxelGI.new()
	gi.size = Vector3(40,15,40)
	gi.subdiv = VoxelGI.SUBDIV_128
	var ahead := -town.camera.global_basis.z
	gi.position = town.camera.position+Vector3(ahead.x,0,ahead.z).normalized()*14.+Vector3(0,4.5,0)
	town.add_child(gi)
	made.append(gi)
	if FileAccess.file_exists(kept):
		gi.data = ResourceLoader.load(kept)
	else:
		var stand := stand_in(AABB(gi.position-gi.size*.5,gi.size))
		gi.bake(stand)
		stand.free()
		if gi.data:
			print("[real] 튀는 빛을 구워 남김 ",kept," ",ResourceSaver.save(gi.data,kept,ResourceSaver.FLAG_COMPRESS))
	if not gi.data:
		push_error("[real] 튀는 빛을 굽지 못함")
		return
	gi.data.propagation = .6
	RenderingServer.voxel_gi_set_quality(RenderingServer.VOXEL_GI_QUALITY_HIGH)

## 튀는 빛을 구울 때 천창의 유리는 스스로 빛나는 판으로 세운다.
func stand_in(area: AABB) -> Node3D:
	var out := super.stand_in(area)
	var arcade: Node3D = town.get_node("Arcade")
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color.BLACK
	glow.emission_enabled = true
	glow.emission = Color("eaf1f2")
	glow.emission_energy_multiplier = 1.5*float(town.sky.state.roof)
	var sheet := BoxMesh.new()
	sheet.size = Vector3(3.6,.12,arcade.GLASS_S-arcade.GLASS_N)
	sheet.material = glow
	for i in 32:
		var at: float = arcade.WEST+3.6*(i+.5)
		arcade.turn_at(at)
		var node := MeshInstance3D.new()
		node.mesh = sheet
		out.add_child(node)
		node.global_transform = arcade.wall*Transform3D(Basis.IDENTITY,Vector3(at,arcade.RIM+.12,(arcade.GLASS_N+arcade.GLASS_S)*.5))
	arcade.wall = arcade.straight
	return out

## 칠한 쇠와 유리, 타일처럼 원래 조금 매끈한 것만 더 매끈하게 한다. 흙과 돌은 그대로 둔다.
func gloss(power: float) -> void:
	for mat: ShaderMaterial in town.fresh_look.finish.coated:
		var rough = mat.get_shader_parameter("rough")
		if rough is float and rough>.12 and rough<.72:
			dulled[mat] = rough
			mat.set_shader_parameter("rough",rough*power)
