extends SceneTree
## 게임을 켜 둔 채 구역을 올리고, 고친 조각만 다시 짓고, 보이는 화면을 그대로 담는다(tests/Area.gd).
## godot --path game --script res://tests/Live.gd -- --desk 폴더 [--area N297]
## 폴더의 todo.txt 에 한 줄씩 적으면 차례로 하고 done.txt 에 답을 남긴다.
##   at x z 눈높이 방위 위아래 화각 | air clear 13 | shot 파일.jpg [크기] [장수] | again [조각 ...] | area 이름 | shader | bare 파일.tsv [거리] | quit
## 창을 누르면 사람이 직접 걷는다(tests/Hands.gd).
const Area := preload("res://tests/Area.gd")
const Hands := preload("res://tests/Hands.gd")
var town: Area
var desk := ""
var now := {"kind":"clear","hour":13.}

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	desk = args[args.find("--desk")+1]
	Engine.max_fps = 30
	var i := args.find("--area")
	start.call_deferred(args[i+1] if i>=0 else "N297")

func start(key: String) -> void:
	await enter(key)
	var hands := Hands.new()
	hands.desk = desk
	root.add_child(hands)

func enter(key: String) -> void:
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
	still = open_sky()

## 구름이 지나가면 같은 자리도 찍을 때마다 밝기가 다르다. 상점가에 볕이 가장 잘 드는 구름 자리를 찾아 찍을 때마다 그리로 되돌린다.
var still := Vector2.ZERO
func open_sky() -> Vector2:
	var best := Vector2.ZERO
	var least := INF
	for i in 256:
		town.weather.cloud = Vector2(i%16,i/16)/16.
		var shade := 0.
		for at: Vector3 in ([Vector3(place_at().x-8,42,place_at().y),Vector3(place_at().x,42,place_at().y),Vector3(place_at().x+10,34,place_at().y+12)] if town.place.get("hill",false) or town.place.get("open",false) else [Vector3(250,5,-66),Vector3(268,5,-74),Vector3(284,5,-80),Vector3(300,5,-86),Vector3(330,5,-98)]):
			shade += town.sky.passing(at)
		if shade<least-.001:
			least = shade
			best = town.weather.cloud
	town.weather.cloud = best
	return best

func place_at() -> Vector2:
	return town.place.at

func stance(v: Array) -> Transform3D:
	var flat := Vector2(float(v[0]),float(v[1]))
	var ground: float = town.walker.height_at(flat)
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(float(v[4])),-deg_to_rad(float(v[3])),0)),
		Vector3(flat.x,float(str(v[2]).substr(1)) if str(v[2]).begins_with("=") else (ground if is_finite(ground) else 3.3)+float(v[2]),flat.y))

func stand(v: Array) -> void:
	town.camera.fov = float(v[5])
	town.camera.global_transform = stance(v)

func shoot(path: String,big: int,count: int) -> void:
	var was := root.size
	town.weather.cloud = still
	# 유리에 비치는 둘레는 자리를 옮긴 뒤 여러 프레임에 걸쳐 찍힌다. 다 찍히기 전에 담으면 유리가 하늘색 판으로 보인다.
	if town.fresh_look:
		await frames(2)
		for i in 80:
			if town.fresh_look.waited<0:
				break
			await frames(1)
	# 창 크기와 상관없이 정한 크기로 그린다.
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size = Vector2i(big,big)
	await frames(count)
	if town.fresh_look:
		town.fresh_look._process(8.)
	await frames(3)
	root.get_texture().get_image().save_jpg(path,.93)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = was
