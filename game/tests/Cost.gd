extends SceneTree
## 한 자리에서 하나씩 꺼 보며 무엇이 프레임 시간을 쓰는지 잰다. 창이나 가상 화면이 필요하다.
## --at x,z,방위 (기본은 신사 옆 갈림길), --air 2(비), --rounds 4, --frames 45, --only 이름,이름 (여유는 더 그려도 되는 양)
## --near 45 를 주면 그보다 먼 물건을 비우고 켠다. 메모리가 모자란 컴퓨터에서 쓰며, 비운 만큼 실제보다 빠르게 나오니 같은 값끼리만 견준다.
## --trial 이면 아직 쓰지 않는 효과를 얹어 보며 늘거나 주는 시간을 잰다. 게임의 기본값은 바뀌지 않는다. --keep 폴더 를 붙이면 화면도 남긴다.
## --mood 를 함께 주면 비, 안개, 저녁 불빛(world/Air.gd)만 하나씩 잰다. 그 날씨에 없는 것은 0에 가깝게 나온다.
## 맥이 뜨거워지며 느려지는 몫이 한쪽에 몰리지 않게, 켠 것과 끈 것을 번갈아 여러 번 잰다.
const Town := preload("res://world/Town.gd")
const Shots := preload("res://tests/Shots.gd")
var town: Town

func _initialize() -> void:
	call_deferred("run")

func option(flag: String,fallback: String) -> String:
	var args := OS.get_cmdline_user_args()
	var i := args.find(flag)
	return args[i+1] if i>=0 and i+1<args.size() else fallback

func median(times: Array[float]) -> float:
	times.sort()
	return times[times.size()>>1]

func spend(frames: int) -> float:
	# 바꾼 것이 화면에 닿을 때까지 몇 프레임 흘려보낸다.
	for i in 6:
		await RenderingServer.frame_post_draw
	var times: Array[float] = []
	var last := Time.get_ticks_usec()
	for i in frames:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append((now-last)*.001)
		last = now
	return median(times)

func run() -> void:
	# 게임의 둘에 시험 상자 열둘(alley_boxes)
	if "--trial" in OS.get_cmdline_user_args():
		Shots.more_probes(root,14)
	town = Town.new()
	var at := option("--at","296.6,-264.2,250").split_floats(",")
	var near := float(option("--near","0"))
	if near>0.:
		Shots.thin_town(town,[Vector2(at[0],at[1])],near,.5)
	root.add_child(town)
	town.preview = true
	town.set_physics_process(false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var spot := Vector2(at[0],at[1])
	town.camera.position = Vector3(spot.x,town.walker.height_at(spot)+1.6,spot.y)
	town.camera.fov = 75.
	town.camera.rotation = Vector3(0,-deg_to_rad(at[2]),0)
	var air := int(option("--air","2"))
	town.set_air(air)
	var look: HareLook = town.fresh_look
	if not look:
		push_error("[cost] 새 재질을 켠 채로 재야 합니다")
		quit(1)
		return
	for i in 90:
		await RenderingServer.frame_post_draw
	look.set_process(false)
	# 열차와 동물이 지나가며 시간을 흔들지 않게 멈춘다.
	town.process_mode = Node.PROCESS_MODE_DISABLED
	var env: Environment = town.camera.environment
	var wet: float = town.weather.wet
	var masks := [look.probes[0].reflection_mask,look.probes[1].reflection_mask]
	var fog := env.fog_enabled
	var aa := root.screen_space_aa
	var shade := town.sunlight.shadow_enabled
	var screens: Array = town.find_children("*","GeometryInstance3D",true,false).filter(func(n: GeometryInstance3D) -> bool: return n.layers&HareCover.SCREEN!=0 and n.visible)
	var few := town.sunlight.directional_shadow_mode==DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	var scale_now := root.scaling_3d_scale
	# 이름, 끄기, 되돌리기
	var occluders: HareOccluders = town.get_node("Occluders")
	var parts := [
		["모두 그리기",func() -> void: occluders.switch(false),func() -> void: occluders.switch(true)],
		["젖은 바닥 셈",func() -> void: HareWeather.put("wx_wet",Vector4.ZERO),func() -> void: HareWeather.put("wx_wet",Vector4(wet,town.weather.pour,1.,0.))],
		["화면 전체 그늘",func() -> void: for n: GeometryInstance3D in screens: n.visible = false,func() -> void: for n: GeometryInstance3D in screens: n.visible = true],
		["골짜기 안개",func() -> void: look.air.mist.visible = false,func() -> void: look.air.mist.visible = town.sky.state.get("vale",0.)>.01],
		["처마 물줄기",func() -> void: look.air.splash.visible = false,func() -> void: look.air.splash.visible = town.weather.wet>.08],
		["둘레 비침 상자",func() -> void: for p in look.probes: p.reflection_mask = 0,func() -> void: for i in 2: look.probes[i].reflection_mask = masks[i]],
		["윤기",func() -> void: look.finish.set_sheen(0.),func() -> void: look.finish.set_sheen(1.)],
		["해 그림자",func() -> void: town.sunlight.shadow_enabled = false,func() -> void: town.sunlight.shadow_enabled = shade],
		["그림자 4단→2단",func() -> void: town.set_few_shadows(true),func() -> void: town.set_few_shadows(false)],
		["마을 튕긴 빛",func() -> void: look.spread.on = false; look.spread.wear(),func() -> void: look.spread.on = true; look.spread.wear()],
		["닿는 자리 그림자",func() -> void: town.sunlight.shadow_contact_shadows_allow = false,func() -> void: town.sunlight.shadow_contact_shadows_allow = true],
		["안개",func() -> void: env.fog_enabled = false,func() -> void: env.fog_enabled = fog],
		["가장자리 다듬기",func() -> void: root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED,func() -> void: root.screen_space_aa = aa],
		["돌 틈 깊이",func() -> void: look.finish.set_carve(0.),func() -> void: look.finish.set_carve(1.)],
		["화소 절반",func() -> void: root.scaling_3d_scale = scale_now*.707,func() -> void: root.scaling_3d_scale = scale_now],
	]
	# 신사 뒤 숲에서만 뜻이 있다. --at 238.5,-218,350
	var grove := town.find_children("*","MultiMeshInstance3D",true,false).filter(func(n: Node) -> bool: return n.has_meta("kind"))
	for group: Array in [["숲 큰 나무",["oak","matsu","sugi"]],["숲 어린 나무",["shii","momiji","young"]],["숲 대나무",["take"]],["숲 풀과 낙엽",["tuft","litter","twigs","fern","shrub"]]]:
		var mine := grove.filter(func(n: Node) -> bool: return group[1].any(func(word: String) -> bool: return (n.get_meta("kind") as String).begins_with(word)))
		parts.append([group[0],func() -> void: for n: Node3D in mine: n.visible = false,func() -> void: for n: Node3D in mine: n.visible = true])
	var casters := grove.filter(func(n: GeometryInstance3D) -> bool: return n.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var ways := casters.map(func(n: GeometryInstance3D) -> int: return n.cast_shadow)
	parts.append(["숲 그림자",func() -> void:
		for i in casters.size():
			if ways[i]==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: casters[i].visible = false
			else: casters[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		func() -> void:
			for i in casters.size():
				casters[i].visible = true
				casters[i].cast_shadow = ways[i]])
	if "--mood" in OS.get_cmdline_user_args():
		var said := {"rain":"빗줄기와 물결","haze":"안개와 볕줄기","lamps":"창 불빛"}
		parts.clear()
		for part: String in HareAir.wanted:
			parts.append([said[part],func() -> void: look.air.show_part(part,false),func() -> void: look.air.show_part(part,true)])
		parts.append(["모두",func() -> void: for part: String in HareAir.wanted: look.air.show_part(part,false),func() -> void: for part: String in HareAir.wanted: look.air.show_part(part,true)])
	var frames := int(option("--frames","45"))
	var rounds := int(option("--rounds","4"))
	print("[cost] 그래픽 메모리 ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576," MB, 그리기 ",
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),", 삼각형 ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	print("[cost] ",root.size," 자리 ",at," 날씨 ",air)
	var only := option("--only","")
	if "--trial" in OS.get_cmdline_user_args():
		await trials(frames,rounds,only)
		quit()
		return
	for part: Array in parts:
		if only!="" and part[0] not in only.split(","):
			continue
		town.set_few_shadows(few and part[0]!="그림자 4단→2단")
		var on: Array[float] = []
		var off: Array[float] = []
		for i in rounds:
			on.append(await spend(frames))
			(part[1] as Callable).call()
			off.append(await spend(frames))
			(part[2] as Callable).call()
		var full := median(on)
		var less := median(off)
		print("[cost] %-10s 켬 %.1f ms, 끔 %.1f ms, 몫 %.2f ms" % [part[0],full,less,full-less])
	if only=="" or "여유" in only.split(","):
		await budget(frames,rounds)
	quit()

## 앞으로 얼마나 더 그려도 되는지 어림한다. 눈앞에 잔 삼각형과 작은 물건을 더 놓아 늘어난 시간을 잰다.
func budget(frames: int,rounds: int) -> void:
	var paint := town.fresh_look.finish.coat(StandardMaterial3D.new())
	var front := town.camera.global_transform
	var ball := SphereMesh.new()
	ball.radius = .05
	ball.height = .1
	ball.radial_segments = 100
	ball.rings = 49
	var small := BoxMesh.new()
	small.size = Vector3.ONE*.02
	for kind: Array in [["삼각형 100만",ball,100],["물건 1000",small,1000]]:
		var crowd := Node3D.new()
		town.add_child(crowd)
		for i in kind[2]:
			var node := MeshInstance3D.new()
			node.mesh = kind[1]
			node.material_override = paint
			crowd.add_child(node)
			node.global_position = front*Vector3((i%40-19.5)*.06,(floori(i/40.)-12.)*.06,-3.)
		for shaded: bool in [false,true]:
			for node: MeshInstance3D in crowd.get_children():
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shaded else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var with: Array[float] = []
			var without: Array[float] = []
			for i in rounds:
				crowd.visible = true
				with.append(await spend(frames))
				crowd.visible = false
				without.append(await spend(frames))
			print("[cost] %s개 더%s: %.1f ms" % [kind[0]," (그림자까지)" if shaded else "",median(with)-median(without)])
		crowd.free()

## 다른 프로젝트의 추천안에서 우리 마을에 해당하는 것만 얹어 본다. 이름, 얹기, 되돌리기.
func trials(frames: int,rounds: int,only: String) -> void:
	var env := town.camera.environment
	var look: HareLook = town.fresh_look
	var scale_now := root.scaling_3d_scale
	var shade := town.sunlight.shadow_enabled
	var tall := float(root.size.y)
	var film := film_layer()
	var boxes := await alley_boxes()
	var lamps := lamp_row()
	var masks := [look.probes[0].reflection_mask,look.probes[1].reflection_mask]
	var density := env.fog_density
	var blur := CameraAttributesPractical.new()
	blur.dof_blur_far_enabled = true
	blur.dof_blur_far_distance = 9.
	blur.dof_blur_far_transition = 12.
	blur.dof_blur_amount = .06
	var attributes := town.camera.attributes
	var glow := func(on: bool) -> void:
		env.glow_enabled = on
		env.glow_intensity = .6
		env.glow_bloom = .05
	var boxes_on := func(on: bool) -> void:
		for box: ReflectionProbe in boxes:
			box.reflection_mask = HareLook.ALL if on else 0
		for i in 2:
			look.probes[i].reflection_mask = 0 if on else masks[i]
	var quads := func(split: Viewport.PositionalShadowAtlasQuadrantSubdiv) -> void:
		for i in 4:
			root.set_positional_shadow_atlas_quadrant_subdiv(i,split)
	var normal: Array = range(4).map(func(i: int) -> int: return root.get_positional_shadow_atlas_quadrant_subdiv(i))
	var lamps_on := func(on: bool,shadow: bool) -> void:
		for lamp: OmniLight3D in lamps:
			lamp.visible = on
			lamp.shadow_enabled = shadow
	var quads_back := func() -> void:
		for i in 4:
			root.set_positional_shadow_atlas_quadrant_subdiv(i,normal[i])
	var everything := func(on: bool) -> void:
		root.scaling_3d_scale = 480./tall if on else scale_now
		film.visible = on
		boxes_on.call(on)
		glow.call(on)
		env.fog_density = density*1.5 if on else density
		town.camera.attributes = blur if on else attributes
	var list := [
		["해상도 세로 720",func() -> void: root.scaling_3d_scale = 720./tall,func() -> void: root.scaling_3d_scale = scale_now],
		["해상도 세로 600",func() -> void: root.scaling_3d_scale = 600./tall,func() -> void: root.scaling_3d_scale = scale_now],
		["해상도 세로 480",func() -> void: root.scaling_3d_scale = 480./tall,func() -> void: root.scaling_3d_scale = scale_now],
		["윤곽 강조와 알갱이",func() -> void: film.visible = true,func() -> void: film.visible = false],
		["해 그림자 없음",func() -> void: town.sunlight.shadow_enabled = false,func() -> void: town.sunlight.shadow_enabled = shade],
		["햇빛 없음",func() -> void: town.sunlight.visible = false,func() -> void: town.sunlight.visible = true],
		["비침 상자 12개",func() -> void: boxes_on.call(true),func() -> void: boxes_on.call(false)],
		["등 8개",func() -> void: lamps_on.call(true,false),func() -> void: lamps_on.call(false,false)],
		["등 8개 그림자",func() -> void: lamps_on.call(true,true),func() -> void: lamps_on.call(false,false)],
		["등 8개 그림자 16칸",func() -> void: quads.call(Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16); lamps_on.call(true,true),func() -> void: lamps_on.call(false,false); quads_back.call()],
		["안개 1.5배",func() -> void: env.fog_density = density*1.5,func() -> void: env.fog_density = density],
		["밝은 곳 번짐",func() -> void: glow.call(true),func() -> void: glow.call(false)],
		["9m부터 흐림",func() -> void: town.camera.attributes = blur,func() -> void: town.camera.attributes = attributes],
		["함께(해는 그대로)",func() -> void: everything.call(true),func() -> void: everything.call(false)],
	]
	var folder := option("--keep","")
	for one: Array in list:
		if only!="" and one[0] not in only.split(","):
			continue
		if one[0].begins_with("해상도") and one[0].get_slice(" ",2).to_float()>=tall*scale_now:
			print("[trial] %s: 지금이 세로 %d라 건너뜀" % [one[0],tall*scale_now])
			continue
		var before: Array[float] = []
		var after: Array[float] = []
		for i in rounds:
			before.append(await turning(lamps,frames))
			(one[1] as Callable).call()
			after.append(await turning(lamps,frames))
			if i==0 and folder!="":
				root.get_texture().get_image().save_png(folder.path_join(str(one[0]).replace(" ","_")+".png"))
			(one[2] as Callable).call()
		var was := median(before)
		var now := median(after)
		print("[trial] %s: 지금 %.1f ms, 얹으면 %.1f ms, 차이 %+.1f ms" % [one[0],was,now,now-was])
	if folder!="":
		await spend(4)
		root.get_texture().get_image().save_png(folder.path_join("지금.png"))
	print("[trial] 그래픽 메모리 ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576," MB")

# 등 그림자는 등이나 물건이 움직일 때만 다시 그린다. 걷는 동안처럼 조금씩 흔들며 잰다.
func turning(lamps: Array[OmniLight3D],frames: int) -> float:
	var sway := func() -> void:
		for lamp in lamps:
			if lamp.visible:
				lamp.position.y += .002 if Engine.get_process_frames()%2==0 else -.002
	process_frame.connect(sway)
	var time := await spend(frames)
	process_frame.disconnect(sway)
	return time

func film_layer() -> CanvasLayer:
	var code := Shader.new()
	code.code = """shader_type canvas_item;
uniform sampler2D view : hint_screen_texture, filter_linear, repeat_disable;
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 c = texture(view,SCREEN_UV).rgb;
	vec3 near = texture(view,SCREEN_UV+vec2(px.x,0.)).rgb+texture(view,SCREEN_UV-vec2(px.x,0.)).rgb
		+texture(view,SCREEN_UV+vec2(0.,px.y)).rgb+texture(view,SCREEN_UV-vec2(0.,px.y)).rgb;
	float grain = fract(sin(dot(floor(FRAGCOORD.xy)+floor(TIME*24.),vec2(12.9898,78.233)))*43758.5453)-.5;
	COLOR = vec4(c+(c-near*.25)*.35+grain*.025,1.);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = code
	var sheet := ColorRect.new()
	sheet.material = mat
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	layer.add_child(sheet)
	layer.visible = false
	root.add_child(layer)
	return layer

# 보는 쪽으로 3.6m마다 한 번만 찍는 상자. 찍는 동안 가장 길게 멈춘 프레임도 적는다.
func alley_boxes() -> Array[ReflectionProbe]:
	var out: Array[ReflectionProbe] = []
	var ahead := -town.camera.global_basis.z
	for i in 12:
		var box := ReflectionProbe.new()
		box.size = Vector3(7.2,6.,7.2)
		box.box_projection = true
		box.intensity = 2.6
		box.max_distance = 30.
		box.update_mode = ReflectionProbe.UPDATE_ONCE
		box.cull_mask = HareLook.ALL&~HareCover.SCREEN
		box.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		box.reflection_mask = 0
		town.add_child(box)
		box.global_position = town.camera.global_position+ahead*3.6*i+Vector3.UP*.6
		out.append(box)
	var worst := 0
	var last := Time.get_ticks_usec()
	for i in 130:
		await RenderingServer.frame_post_draw
		worst = maxi(worst,Time.get_ticks_usec()-last)
		last = Time.get_ticks_usec()
	print("[trial] 비침 상자 12개를 찍는 동안 가장 긴 프레임 %.0f ms" % (worst*.001))
	return out

func lamp_row() -> Array[OmniLight3D]:
	var out: Array[OmniLight3D] = []
	var frame := town.camera.global_transform
	for i in 8:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ffd9a0")
		lamp.light_energy = 1.2
		lamp.omni_range = 7.
		lamp.visible = false
		town.add_child(lamp)
		lamp.global_position = frame*Vector3(1.2 if i%2 else -1.2,1.2,-3.-i*2.5)
		out.append(lamp)
	return out
