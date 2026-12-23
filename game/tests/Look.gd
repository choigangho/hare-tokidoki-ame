extends SceneTree
## 재질과 조명의 전후를 같은 시점에서 찍는다. 창이나 가상 화면이 필요하다.
## --out 폴더, --modes before,after,wet_before,wet, --only 0,2
const Town := preload("res://world/Town.gd")
# 자리(x, z), 바닥 위 눈높이, 방위(북 0·동 90), 위아래. N117·N120·N126·N130 근처
const VIEWS := [
	[Vector2(275.83,-164.8),1.6,262.,2.],
	[Vector2(268.66,-162.44),1.6,82.,4.],
	[Vector2(270.6,-163.1),1.6,190.,6.],
	[Vector2(262.62,-160.64),1.6,150.,2.],
	[Vector2(259.57,-159.44),1.6,82.,0.],
	[Vector2(251.6,-156.0),1.6,75.,2.],
]

func _initialize() -> void:
	call_deferred("run")

func option(flag: String,fallback: String) -> String:
	var args := OS.get_cmdline_user_args()
	var i := args.find(flag)
	return args[i+1] if i>=0 and i+1<args.size() else fallback

func run() -> void:
	var out := option("--out","/tmp/look")
	var only := option("--only","")
	DirAccess.make_dir_recursive_absolute(out)
	var town := Town.new()
	root.add_child(town)
	town.preview = true
	town.set_physics_process(false)
	var look: HareLook
	var last := -1
	var was_fresh := false
	# 클라우드에서는 그래픽 메모리를 본체와 나눠 쓴다. 보이지 않을 먼 물건은 그리기 전에 지운다.
	if "--near" in OS.get_cmdline_user_args():
		trim(town,HareLook.TRIAL.grow(float(option("--near","60"))))
	print("[look] 메모리 ",OS.get_static_memory_usage()/1048576," MB")
	print("[look] 준비 ",Time.get_ticks_msec())
	for mode: String in option("--modes","before,after").split(","):
		var weather: int = {"cloudy":1,"wet":2,"clearing":3,"dusk":4}.get(mode.get_slice("@",0).get_slice("_",0),0)
		var fresh := not mode.ends_with("before")
		if fresh and not look:
			look = HareLook.new()
			town.add_child(look)
			look.build(town)
		elif look and not fresh:
			look.leave()
			look = null
		if look:
			var tune := option("--tune","")
			if tune!="" and "@" in mode:
				HareLook.AIR[weather] = JSON.parse_string(FileAccess.get_file_as_string(tune))[int(mode.get_slice("@",1))]
			look.set_weather(weather)
		else:
			town.set_air(weather)
		# 반사 상자는 화면에 들어온 동안에만 한 면씩 찍힌다. 모든 시점을 작게 두 번 돌며 셰이더 준비도 함께 기다린다.
		root.scaling_3d_scale = .25
		if weather!=last or fresh!=was_fresh:
			for turn in 2:
				for i in VIEWS.size():
					if only=="" or str(i) in only.split(","):
						aim(town,i)
						for k in 7:
							await RenderingServer.frame_post_draw
		root.scaling_3d_scale = 1.
		last = weather
		was_fresh = fresh
		for i in VIEWS.size():
			if only!="" and str(i) not in only.split(","):
				continue
			var ground := aim(town,i)
			for k in 2:
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("%s_%d.png" % [mode,i]))
			print("[look] ",mode," ",i," 바닥 ",ground," ",Time.get_ticks_msec())
	quit()

func aim(town: Town,i: int) -> float:
	var v: Array = VIEWS[i]
	var at: Vector2 = v[0]
	var ground: float = town.walker.height_at(at)
	town.camera.fov = 75.
	town.camera.position = Vector3(at.x,ground+v[1],at.y)
	town.camera.rotation = Vector3(deg_to_rad(v[3]),-deg_to_rad(v[2]),0)
	return ground

func trim(town: Node3D,keep: AABB) -> void:
	var gone := 0
	for node: GeometryInstance3D in town.find_children("*","GeometryInstance3D",true,false):
		if node.get_parent()==town.camera or not is_instance_valid(node):
			continue
		var box := node.global_transform*node.get_aabb()
		if box.size.length()<140. and not keep.intersects(box):
			node.free()
			gone += 1
	print("[look] 먼 물건 ",gone,"개를 뺌")
