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
	# 신사 아랫마당
	[Vector2(268.6,-203.4),1.8,49.,2.],
	# 상점가 지붕 밑
	[Vector2(325,-96.6),1.6,248.2,8.],
	# 시장과 상점가 입구
	[Vector2(265,-75),1.6,247.4,3.],
	# 부두로 가는 길
	[Vector2(274,-30),1.6,164.7,0.],
	# 학교 큰 계단 밑 석축
	[Vector2(231.8,-127.4),1.7,345.,3.],
	# 차고 앞 큰길
	[Vector2(241,-154),1.6,0.0,14.],
	# 신사 뒤 석축
	[Vector2(293,-215),1.6,336.4,6.],
	# 역 앞
	[Vector2(106,20),1.6,48.2,2.],
	# 언덕 전망
	[Vector2(94,-174.875),1.6,173.7,-12.],
	# 신사 옆 갈림길에서 내려다본 기와지붕
	[Vector2(288.4,-265.8),1.6,180.,-4.],
	# 함석집이 있는 동쪽 골목
	[Vector2(331,-254.1),1.6,270.,2.],
	# 비 오는 날 멀리 뻗은 큰길
	[Vector2(305.5,-119.1),1.6,90.,0.],
	# 신사 마당의 소나무 껍질
	[Vector2(266,-201.4),1.6,226.,2.],
	# 거리 사진 N128과 같은 자리와 화각
	[Vector2(259.57,-159.44),1.9,90.,0.,90.],
	[Vector2(259.57,-159.44),1.9,45.,0.,90.],
	[Vector2(259.57,-159.44),1.9,225.,0.,90.],
	[Vector2(259.57,-159.44),1.9,135.,0.,90.],
	# 거리 사진 N187, N190과 같은 큰길
	[Vector2(317.,-122.8),2.,90.,0.,90.],
	[Vector2(299.5,-120.5),2.,270.,0.,90.],
	# 두 선로 사이(N312)에서 본 교차로, 교차로(N319)에서 돌아본 건널목
	[Vector2(192.35,-56.16),1.6,145.,-6.,90.],
	[Vector2(196.45,-45.95),1.6,338.,-6.,90.],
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
	var last := -1
	var was_fresh := false
	# 클라우드에서는 그래픽 메모리를 본체와 나눠 쓴다. 보이지 않을 먼 물건은 그리기 전에 지운다.
	if "--near" in OS.get_cmdline_user_args():
		var keep: AABB
		for i in VIEWS.size():
			if only=="" or str(i) in only.split(","):
				aim(town,i)
				var spot := AABB(town.camera.position,Vector3.ZERO)
				keep = spot if keep==AABB() else keep.merge(spot)
		trim(town,keep.grow(float(option("--near","60"))))
	print("[look] 메모리 ",OS.get_static_memory_usage()/1048576," MB")
	print("[look] 준비 ",Time.get_ticks_msec())
	for mode: String in option("--modes","before,after").split(","):
		var weather: int = {"cloudy":1,"wet":2,"clearing":3,"dusk":4}.get(mode.get_slice("@",0).get_slice("_",0),0)
		var fresh := not mode.ends_with("before")
		var aged := mode.ends_with("aged")
		if aged!=HareFinish.aged:
			HareFinish.aged = aged
			if fresh and town.fresh_look:
				town.toggle_look()
		if fresh!=(town.fresh_look!=null):
			town.toggle_look()
		var tune := option("--tune","")
		if fresh and tune!="" and "@" in mode:
			HareLook.AIR[weather] = JSON.parse_string(FileAccess.get_file_as_string(tune))[int(mode.get_slice("@",1))]
		town.set_air(weather)
		# 모든 시점을 작게 돌며 셰이더 준비를 기다린다.
		root.scaling_3d_scale = .25
		if weather!=last or fresh!=was_fresh:
			for turn in 1:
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
			# 따라다니는 반사 상자가 이 자리를 다 찍을 때까지 기다린다.
			root.scaling_3d_scale = .25
			for k in 34 if fresh else 3:
				await RenderingServer.frame_post_draw
			root.scaling_3d_scale = 1.
			for k in 2:
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("%s_%d.png" % [mode,i]))
			print("[look] ",mode," ",i," 바닥 ",ground," ",Time.get_ticks_msec())
	quit()

func aim(town: Town,i: int) -> float:
	var v: Array = VIEWS[i]
	var at: Vector2 = v[0]
	var ground: float = town.walker.height_at(at)
	town.camera.fov = v[4] if v.size()>4 else 75.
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
