extends SceneTree
## 목록에 적은 자리를 게임을 한 번 켜서 이어 찍는다. 밤새 여러 묶음을 나눠 돌리는 데 쓴다(docs/world/SHOTS.md).
## --list 파일 --out 폴더 [--group 묶음] [--near 45] [--big .5] [--size 1280x1280] [--limit 25] [--png] [--again] [--plain-detail]
## 줄: 묶음 이름 x z 눈높이 방위 위아래 화각 날씨 시각 [덧붙임=값 ...]
##   눈높이는 그 자리 바닥에서 잰 m, =12.3 이면 절대 높이. 방위는 북쪽이 0 이고 시계 방향, 위아래는 위가 +.
##   덧붙임: tilt=방위,위아래,기울기 (tools/photo/pose.py 의 값)  frames=30 (이어지는 프레임)  step=2 (몇 프레임마다)  rooms=1 (창문 속 방을 켬. 0 은 끔)  lamp_air=0 (가로등 빛 원뿔과 깜빡임을 끔)  carve=0 (돌벽 줄눈의 깊이를 끔)  glass=0 (유리에 비치는 둘레를 끔)
##   bounce=0 (마을 튕긴 빛 끄기)  mix=.2,.7,4 (튕긴 빛의 lift, bend, sun_gain. TownLight.gd)  contact=0 (닿는 자리 그림자 끄기)
## --near 는 자리 둘레 몇 m 를 남길지, --big 은 큰 물건을 제 크기의 몇 배 거리까지 더 남길지. --near 0 이면 다 남긴다.
## --stay 폴더 를 주면 한 번 켠 채로 모든 묶음을 이어 찍는다. 자리를 옮길 때마다 둘레의 모형만 올리고 나머지는 디스크에 내려놓는다(Roam.gd).
##   목록을 다 찍으면 그 폴더에 새로 들어온 .txt 목록을 이어 받는다. stop 이라는 파일이 생기거나 --idle 초(기본 600) 동안 새 목록이 없으면 끝낸다.
##   --room 2048 은 남겨 둘 램(MB). 모자라면 스스로 끝내고 남은 자리는 다음에 켤 때 이어 찍는다.
## 이미 찍은 자리는 건너뛴다. 찍다가 꺼진 자리는 이름.try 가 남아 다음에 켤 때 맨 뒤로 간다.
const FAR := 9999.
var town: Node3D
var folder := ""
var near := 0.
var big := .5
var eyes: Array[Vector2] = []
var roam: HareRoam

func _initialize() -> void:
	call_deferred("run")

func option(flag: String,fallback: String) -> String:
	var args := OS.get_cmdline_user_args()
	var i := args.find(flag)
	return args[i+1] if i>=0 and i+1<args.size() else fallback

func flag(text: String) -> bool:
	return text in OS.get_cmdline_user_args()

func say(text: String) -> void:
	print("[shots] ",text)

func leave(text: String) -> void:
	say(text)
	say("끝")
	# quit() 은 마을을 치우다 멈추는 일이 있다.
	OS.kill(OS.get_process_id())

func ending() -> String:
	return ".png" if flag("--png") else ".jpg"

## 폴더에 새로 들어온 목록을 이름 차례로 하나 받는다. 받은 것은 .taken, 다 찍은 것은 .done 을 붙인다.
## 도중에 꺼졌으면 다시 켰을 때 .taken 부터 이어 찍는다.
var in_hand := ""
func orders(from: String) -> Array[Dictionary]:
	if in_hand!="":
		DirAccess.rename_absolute(in_hand,in_hand.trim_suffix(".taken")+".done")
		in_hand = ""
	var files := Array(DirAccess.get_files_at(from))
	files.sort()
	for file: String in files.filter(func(f: String) -> bool: return f.ends_with(".txt.taken"))+files.filter(func(f: String) -> bool: return f.ends_with(".txt")):
		var path := from.path_join(file)
		in_hand = path.trim_suffix(".taken")+".taken"
		if path!=in_hand and DirAccess.rename_absolute(path,in_hand)!=OK:
			# 아직 쓰는 중인 파일은 다음에 받는다.
			in_hand = ""
			continue
		var got := read(in_hand)
		say("새 목록 %s, 찍을 자리 %d" % [file,got.size()])
		return got
	return []

func read(path: String) -> Array[Dictionary]:
	var group := option("--group","")
	var out: Array[Dictionary] = []
	var again: Array[Dictionary] = []
	for line: String in FileAccess.get_file_as_string(path).split("\n",false):
		var p := line.strip_edges().split(" ",false)
		if p.is_empty() or p[0].begins_with("#"):
			continue
		if p.size()<10:
			say("줄이 짧아 건너뜀: "+line)
			continue
		if group!="" and p[0]!=group:
			continue
		var s := {"name":p[1],"at":Vector2(float(p[2]),float(p[3])),"eye":p[4],"way":float(p[5]),"up":float(p[6]),
			"fov":float(p[7]),"kind":p[8],"hour":float(p[9])}
		for extra in p.slice(10):
			s[extra.get_slice("=",0)] = extra.get_slice("=",1)
		var base := folder.path_join(s.name)
		var last := base+ending() if not s.has("frames") else "%s_f%03d%s" % [base,int(s.frames)-1,ending()]
		if FileAccess.file_exists(last) and not flag("--again"):
			continue
		(again if FileAccess.file_exists(base+".try") else out).append(s)
	out.append_array(again)
	return out

## 모든 자리에서 near 보다 먼 물건의 모양을 비운다. 멀어도 크게 보이는 산과 바다, 큰 건물은 남긴다.
static func thin(from: Node,eyes: Array[Vector2],near: float,big: float) -> int:
	var gone := 0
	for g: GeometryInstance3D in from.find_children("*","GeometryInstance3D",true,false)+([from] if from is GeometryInstance3D else []):
		if not (g is MeshInstance3D and g.mesh or g is MultiMeshInstance3D and g.multimesh) or g.layers&HareCover.SCREEN or g.get_parent() is Camera3D:
			continue
		var box: AABB = g.global_transform*g.get_aabb()
		var gap := INF
		for e in eyes:
			gap = minf(gap,Vector2(maxf(0.,maxf(box.position.x-e.x,e.x-box.end.x)),maxf(0.,maxf(box.position.z-e.y,e.y-box.end.z))).length())
		if gap<near+box.size.length()*big:
			continue
		gone += 1
		if g is MeshInstance3D and g.mesh is ArrayMesh and g.mesh.get_blend_shape_count()>0 or g is MultiMeshInstance3D and g.get_script():
			# 고양이나 금붕어처럼 스스로 움직이는 모양은 비우면 매 프레임 오류가 난다.
			g.hide()
			continue
		g.material_override = null
		if g is MeshInstance3D:
			g.mesh = null
		else:
			g.multimesh = null
	return gone

## 마을을 세우는 동안 먼 물건의 모양을 비운다. 마을을 root 에 붙이기 전에 부른다. 돌려준 배열의 첫 칸에 비운 수가 쌓인다.
static func thin_town(town: Node,eyes: Array[Vector2],near: float,big: float) -> Array[int]:
	var gone: Array[int] = [0]
	# 구역을 다 세울 때까지 쌓이지 않게, 세운 지 조금 지난 구역부터 비운다. 마감이 재질을 바꾸기 전에 한 번 더 훑는다.
	var line: Array[Node] = []
	town.child_entered_tree.connect(func(n: Node) -> void:
		if n is HareLook:
			gone[0] += thin(town,eyes,near,big)
			return
		line.append(n)
		if line.size()>3:
			var old: Variant = line.pop_front()
			if is_instance_valid(old) and old is Node3D:
				gone[0] += thin(old,eyes,near,big))
	return gone

## 게임은 비침 상자 자리를 둘만 잡는다(project.godot). 상자를 더 놓고 재는 시험은 마을을 세우기 전에 자리를 늘린다.
static func more_probes(root: Window,count: int) -> void:
	ProjectSettings.set_setting("rendering/reflections/reflection_atlas/reflection_count",count)
	# 자리 수는 세계를 만들 때 한 번만 읽는다.
	root.world_3d = World3D.new()

func frames(count: int) -> void:
	for i in count:
		await RenderingServer.frame_post_draw

func aim(s: Dictionary) -> bool:
	var ground: float = town.walker.height_at(s.at)
	# 사진 자리가 담이나 화단에 걸리면 가장 가까운 걷는 바닥의 높이를 쓴다. 자리는 옮기지 않는다.
	for ring in range(1,13):
		if is_finite(ground):
			break
		for i in 12:
			var h: float = town.walker.height_at(s.at+Vector2.from_angle(TAU*i/12.)*ring*.25)
			if is_finite(h):
				ground = h
				break
	var text: String = s.eye
	if not text.begins_with("=") and not is_finite(ground):
		return false
	var y := float(text.substr(1)) if text.begins_with("=") else ground+float(text)
	var turn := Basis.from_euler(Vector3(deg_to_rad(s.up),-deg_to_rad(s.way),0))
	if s.has("tilt"):
		var t: PackedFloat64Array = String(s.tilt).split_floats(",")
		turn = Basis(Vector3.UP,-deg_to_rad(t[0]))*Basis(Vector3.RIGHT,deg_to_rad(t[1]))*Basis(Vector3.BACK,deg_to_rad(t[2]))*turn
	town.camera.fov = s.fov
	town.camera.global_transform = Transform3D(turn,Vector3(s.at.x,y,s.at.y))
	return true

func save(name: String) -> void:
	var picture := root.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	# 쓰다 꺼진 반쪽 그림이 찍은 것으로 남지 않게 다 쓴 뒤에 이름을 붙인다.
	var half := folder.path_join(name+".part")
	if flag("--png"):
		picture.save_png(half)
	else:
		picture.save_jpg(half,.93)
	DirAccess.rename_absolute(half,folder.path_join(name+ending()))

func still(on: bool) -> void:
	town.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT

func run() -> void:
	folder = option("--out","/tmp/hare-shots")
	DirAccess.make_dir_recursive_absolute(folder)
	near = float(option("--near","45"))
	big = float(option("--big",".5"))
	var stay := option("--stay","")
	var list := read(option("--list",""))
	if stay=="" and not FileAccess.file_exists(option("--list","")):
		leave("목록 파일이 없음: "+option("--list",""))
		return
	if list.is_empty() and stay=="":
		leave("찍을 자리가 없음")
		return
	for s in list:
		if s.at not in eyes:
			eyes.append(s.at)
	# 앞서 이 묶음을 찍다 꺼졌으면 둘레를 줄여 다시 해 본다.
	var mark := folder.path_join("켜는중_%s.on" % option("--group","전체"))
	if FileAccess.file_exists(mark):
		near *= .7
		say("앞서 끝내지 못한 묶음이라 둘레 %.0f m 로 줄임" % near)
	FileAccess.open(mark,FileAccess.WRITE).store_string("찍는 중")
	# 1080 화면보다 큰 정사각형도 창 크기와 상관없이 그린다.
	var size := option("--size","1280x1280")
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size = Vector2i(int(size.get_slice("x",0)),int(size.get_slice("x",1)))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var began := Time.get_ticks_msec()
	town = load("res://world/Town.gd").new()
	var gone: Array[int] = [0]
	if near>0. and stay=="":
		gone = thin_town(town,eyes,near,big)
	root.add_child(town)
	if stay!="":
		roam = HareRoam.new()
		roam.reach = near if near>0. else FAR
		roam.big = big
		town.add_child(roam)
		# 매어 둔 배가 이번 프레임 끝에 모형을 읽은 다음, 첫 화면 전에 모두 떼어 둔다.
		roam.fold.call_deferred(town,town.camera)
	town.preview = true
	town.set_physics_process(false)
	# 첫 그림 전에 날씨와 하늘을 정해 두어, 쓰지 않을 모습의 셰이더까지 준비하느라 메모리를 쓰지 않게 한다.
	root.disable_3d = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not is_instance_valid(town.get_node_or_null("Districts")):
		leave("마을 자료가 없음. tools/world/bake.py 를 먼저 돌려야 함")
		return
	for layer: CanvasLayer in town.find_children("*","CanvasLayer",true,false):
		layer.visible = false
	say("자리 %d, 비운 모양 %d, 켜는 데 %.0f초, 엔진 메모리 %d MB" % [list.size(),gone[0],(Time.get_ticks_msec()-began)*.001,OS.get_static_memory_usage()>>20])
	var look: HareLook = town.fresh_look
	while look and look.sky_map and not look.sky_map.image and Time.get_ticks_msec()-began<300000:
		await process_frame
	if roam:
		while look and look.maps_left>0:
			await process_frame
		roam.open()
		if not roam.settled:
			leave("모형을 내려놓을 디스크가 모자람")
			return
	var limit := float(option("--limit","25"))
	var shown := HareInteriors.on
	var kind := ""
	var hour := FAR
	var last := Vector2(FAR,FAR)
	var done := 0
	var idle := Time.get_ticks_msec()
	while not list.is_empty() or stay!="":
		if list.is_empty():
			list = orders(stay)
			if list.is_empty() and in_hand=="":
				if FileAccess.file_exists(stay.path_join("stop")) or Time.get_ticks_msec()-idle>1000.*float(option("--idle","600")):
					break
				await create_timer(.5).timeout
			continue
		var s: Dictionary = list.pop_front()
		idle = Time.get_ticks_msec()
		var room: int = OS.get_memory_info().available>>20
		if roam and room<int(option("--room","2048")):
			say("남은 램이 %d MB 라 여기서 끝냄. 남은 자리 %d곳은 다시 켜서 이어 찍음" % [room,list.size()+1])
			break
		var t := Time.get_ticks_msec()
		var note := FileAccess.open(folder.path_join(s.name+".try"),FileAccess.WRITE)
		note.store_string(Time.get_datetime_string_from_system())
		note.close()
		if not aim(s):
			say("%s 바닥을 찾지 못해 건너뜀" % s.name)
			continue
		if roam and s.at!=roam.at:
			var moved := roam.stand(s.at)
			say("자리 옮김: 모형 %d개 올리고 %d개 내림, %.1f초, 남은 램 %d MB" % [moved[0],moved[1],(Time.get_ticks_msec()-t)*.001,room])
			if look:
				look.stale = true
		# 이 자리를 그리는 동안 다음 자리의 모형을 뒤에서 읽는다.
		if roam and not list.is_empty() and list[0].at!=s.at:
			roam.ahead(list[0].at)
		still(false)
		if s.kind!=kind:
			kind = s.kind
			town.set_weather(kind)
			town.weather.settle()
			hour = FAR
		if s.hour!=hour:
			hour = s.hour
			town.sky.set_hour(hour,true)
		if look and look.spread.made:
			var part: HareTownLight = look.spread
			part.on = s.get("bounce","1")!="0"
			if s.has("mix"):
				var v: PackedFloat64Array = String(s.mix).split_floats(",")
				part.lift = v[0]
				part.bend = v[1]
				part.sun_gain = v[2]
				part.follow(town.sky.state)
			part.wear()
		town.sunlight.shadow_contact_shadows_allow = s.get("contact","1")!="0"
		HareInteriors.turn(s.rooms!="0" if s.has("rooms") else shown)
		if look:
			look.lamps.set_airy(s.get("lamp_air","1")!="0")
		HareLook.set_glass(s.get("glass","1")!="0")
		# 가까운 창에 세울 방의 그림을 다 읽을 때까지
		while HareInteriors.on and HarePaneRooms.stage and HarePaneRooms.stage.task>=0:
			await process_frame
		if look:
			look.finish.set_carve(float(s.get("carve","1")))
		root.disable_3d = false
		# 비침 상자가 새 자리에서 다시 찍히고 눈이 그 자리 밝기에 익을 때까지
		await frames(24 if s.at.distance_to(last)>.5 else 4)
		if look:
			look._process(8.)
		last = s.at
		if s.has("frames"):
			for i in int(s.frames):
				save("%s_f%03d" % [s.name,i])
				await frames(int(s.get("step","1")))
		else:
			still(true)
			await frames(2)
			save(s.name)
		DirAccess.remove_absolute(folder.path_join(s.name+".try"))
		done += 1
		idle = Time.get_ticks_msec()
		var took := (Time.get_ticks_msec()-t)*.001
		say("%s %.1f초, 그래픽 메모리 %d MB%s" % [s.name,took,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)>>20,"  늦음" if took>limit and done>1 else ""])
	DirAccess.remove_absolute(mark)
	leave("%d장 찍음, 모두 %.0f초" % [done,(Time.get_ticks_msec()-began)*.001])
