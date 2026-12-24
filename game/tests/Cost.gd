extends SceneTree
## 한 자리에서 하나씩 꺼 보며 무엇이 프레임 시간을 쓰는지 잰다. 창이나 가상 화면이 필요하다.
## --at x,z,방위 (기본은 신사 옆 갈림길), --air 2(비), --rounds 4, --frames 45
## --mood 를 함께 주면 비, 안개, 저녁 불빛(world/Air.gd)만 하나씩 잰다. 그 날씨에 없는 것은 0에 가깝게 나온다.
## 맥이 뜨거워지며 느려지는 몫이 한쪽에 몰리지 않게, 켠 것과 끈 것을 번갈아 여러 번 잰다.
const Town := preload("res://world/Town.gd")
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
	town = Town.new()
	root.add_child(town)
	town.preview = true
	town.set_physics_process(false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var at := option("--at","296.6,-264.2,250").split_floats(",")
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
	# 이름, 끄기, 되돌리기
	var occluders: HareOccluders = town.get_node("Occluders")
	var parts := [
		["모두 그리기",func() -> void: occluders.switch(false),func() -> void: occluders.switch(true)],
		["젖은 바닥 셈",func() -> void: HareWeather.put("wx_wet",Vector4.ZERO),func() -> void: HareWeather.put("wx_wet",Vector4(wet,town.weather.pour,1.,0.))],
		["화면 전체 그늘",func() -> void: for n: GeometryInstance3D in screens: n.visible = false,func() -> void: for n: GeometryInstance3D in screens: n.visible = true],
		["둘레 비침 상자",func() -> void: for p in look.probes: p.reflection_mask = 0,func() -> void: for i in 2: look.probes[i].reflection_mask = masks[i]],
		["해 그림자",func() -> void: town.sunlight.shadow_enabled = false,func() -> void: town.sunlight.shadow_enabled = shade],
		["그림자 4단→2단",func() -> void: town.set_few_shadows(true),func() -> void: town.set_few_shadows(false)],
		["안개",func() -> void: env.fog_enabled = false,func() -> void: env.fog_enabled = fog],
		["가장자리 다듬기",func() -> void: root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED,func() -> void: root.screen_space_aa = aa],
		["화소 절반",func() -> void: root.scaling_3d_scale = .707,func() -> void: root.scaling_3d_scale = 1.],
	]
	if "--mood" in OS.get_cmdline_user_args():
		var said := {"rain":"빗줄기와 물결","haze":"안개와 볕줄기","lamps":"창 불빛"}
		parts.clear()
		for part: String in HareAir.wanted:
			parts.append([said[part],func() -> void: look.air.show_part(part,false),func() -> void: look.air.show_part(part,true)])
		parts.append(["모두",func() -> void: for part: String in HareAir.wanted: look.air.show_part(part,false),func() -> void: for part: String in HareAir.wanted: look.air.show_part(part,true)])
	var frames := int(option("--frames","45"))
	var rounds := int(option("--rounds","4"))
	print("[cost] ",root.size," 자리 ",at," 날씨 ",air)
	for part: Array in parts:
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
	quit()
