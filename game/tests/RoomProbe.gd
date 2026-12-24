extends SceneTree
## 방이 물건에 비친 모습을 구울 재료를 찍는다. 이어서 tools/rooms/probe.py 가 거칠기마다 흐려 game/assets/rooms 에 담는다.
## --room kiriya --out 폴더
const SIZE := 256
const GAIN := 3.
# 앞, 뒤, 위, 아래, 왼쪽, 오른쪽. probe.py 의 VIEW 와 순서가 같다
const TURN := [[Vector3.RIGHT,Vector3.UP],[Vector3.LEFT,Vector3.UP],[Vector3.UP,Vector3.BACK],[Vector3.DOWN,Vector3.FORWARD],[Vector3.BACK,Vector3.UP],[Vector3.FORWARD,Vector3.UP]]

func _initialize() -> void:
	call_deferred("run")

func option(flag: String,fallback: String) -> String:
	var args := OS.get_cmdline_user_args()
	var i := args.find(flag)
	return args[i+1] if i>=0 and i+1<args.size() else fallback

func run() -> void:
	var out := option("--out","/tmp/probe")
	DirAccess.make_dir_recursive_absolute(out)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.use_hdr_2d = true
	view.size = Vector2i(SIZE,SIZE)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	camera.fov = 90.
	camera.near = .02
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color.BLACK
	view.add_child(camera)
	camera.make_current()
	var room := HareRoom.new()
	view.add_child(room)
	room.build(option("--room","kiriya"))
	room.set_air(0)
	room.set_process(false)
	room.put("glint",0.)
	room.put("blaze",4.)
	room.put("lit",Vector4(1.,1.,1.,0.))
	room.put("gain",GAIN)
	room.put("sun",Vector3.ZERO)
	for i: int in room.facts.probe.size():
		var spot: Array = room.facts.probe[i]
		camera.position = Vector3(spot[0],spot[1],spot[2])
		room.put("eye",camera.position)
		for layer: String in (["day","tube"] if i==0 else ["safe"]):
			for name: String in ["day","tube","safe"]:
				room.put(name,Vector3.ONE if name==layer else Vector3.ZERO)
			for key: String in room.glows:
				if key.begins_with("tube") or key=="safe":
					# 전구 알은 셰이더가 또렷하게 따로 비추므로 뺀다
					(room.glows[key] as StandardMaterial3D).albedo_color = Color.BLACK
			for k in TURN.size():
				camera.basis = Basis.looking_at(TURN[k][0],TURN[k][1])
				for wait in 3:
					await RenderingServer.frame_post_draw
				var image := view.get_texture().get_image()
				image.convert(Image.FORMAT_RGBF)
				var file := FileAccess.open(out.path_join("%d_%s_%d.raw" % [i,layer,k]),FileAccess.WRITE)
				file.store_buffer(image.get_data())
				file.close()
	print("[probe] ",room.facts.probe.size())
	OS.kill(OS.get_process_id())
