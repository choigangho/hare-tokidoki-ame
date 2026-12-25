extends SceneTree
## 게임을 켜 둔 채 구역을 올리고, 고친 조각만 다시 짓고, 보이는 화면을 그대로 담는다(tests/Area.gd).
## godot --path game --script res://tests/Live.gd -- --desk 폴더 [--area N297]
## 폴더의 todo.txt 에 한 줄씩 적으면 차례로 하고 done.txt 에 답을 남긴다.
##   at x z 눈높이 방위 위아래 화각 | air clear 13 | shot 파일.jpg [크기] [장수] | again [조각 ...] | area 이름 | shader | quit
const Area := preload("res://tests/Area.gd")
var town: Area
var desk := ""
var busy := false
var waited := 0.
var now := {"kind":"clear","hour":13.}

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	desk = args[args.find("--desk")+1]
	Engine.max_fps = 30
	var i := args.find("--area")
	enter.call_deferred(args[i+1] if i>=0 else "N297")

func _process(delta: float) -> bool:
	waited += delta
	if waited>.2 and not busy:
		waited = 0.
		var path := desk.path_join("todo.txt")
		if FileAccess.file_exists(path):
			var lines := FileAccess.get_file_as_string(path).split("\n",false)
			DirAccess.remove_absolute(path)
			work(lines)
	return false

func enter(key: String) -> void:
	busy = true
	var t := Time.get_ticks_msec()
	if town:
		root.remove_child(town)
		town.free()
	town = Area.new()
	town.key = key
	root.add_child(town)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	town.set_physics_process(false)
	stand([town.place.at.x,town.place.at.y,town.place.eye,90.,0.,90.])
	air(now.kind,now.hour)
	await frames(3)
	tell("구역 %s %.1f초 (켠 지 %.1f초) %s" % [key,(Time.get_ticks_msec()-t)*.001,Time.get_ticks_msec()*.001,town.took])
	busy = false

func tell(text: String) -> void:
	print("[live] ",text)
	var file := FileAccess.open(desk.path_join("done.txt"),FileAccess.READ_WRITE if FileAccess.file_exists(desk.path_join("done.txt")) else FileAccess.WRITE)
	file.seek_end()
	file.store_line(text)

func frames(count: int) -> void:
	for i in count:
		await RenderingServer.frame_post_draw

func air(kind: String,hour: float) -> void:
	now = {"kind":kind,"hour":hour}
	town.set_weather(kind)
	town.weather.settle()
	town.sky.set_hour(hour,true)

func stand(v: Array) -> void:
	var flat := Vector2(float(v[0]),float(v[1]))
	var ground: float = town.walker.height_at(flat)
	town.camera.fov = float(v[5])
	town.camera.global_transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(float(v[4])),-deg_to_rad(float(v[3])),0)),
		Vector3(flat.x,(ground if is_finite(ground) else 3.3)+float(v[2]),flat.y))

func work(lines: PackedStringArray) -> void:
	busy = true
	for line in lines:
		var p := line.strip_edges().split(" ",false)
		if p.is_empty():
			continue
		var t := Time.get_ticks_msec()
		match p[0]:
			"at":
				stand(Array(p.slice(1)))
			"air":
				air(p[1],float(p[2]))
			"again":
				town.again(Array(p.slice(1)))
				air(now.kind,now.hour)
				await frames(2)
			"area":
				await enter(p[1])
				busy = true
			"shot":
				var was := root.size
				# 창 크기와 상관없이 정한 크기로 그린다.
				var big := int(p[2]) if p.size()>2 else 1280
				root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
				root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
				root.content_scale_size = Vector2i(big,big)
				# 그래픽카드가 없는 클라우드는 한 장에 5초쯤 걸리므로 넉 장이면 된다.
				await frames(int(p[3]) if p.size()>3 else 24)
				if town.fresh_look:
					town.fresh_look._process(8.)
				await frames(3)
				root.get_texture().get_image().save_jpg(p[1],.93)
				root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
				root.size = was
			"quit":
				tell("끔")
				OS.kill(OS.get_process_id())
		tell("%s  %.1f초" % [line.strip_edges(),(Time.get_ticks_msec()-t)*.001])
	tell("끝")
	busy = false
