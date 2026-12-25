extends SceneTree
## 첫 화면 뒤에 멈칫하는 프레임을 찾고 그때 무슨 일이 있었는지 적는다. 창이나 가상 화면이 필요하다.
## --frames 400, --slow 80(ms), 하나씩 꺼서 견줄 때 --no-cover, --no-probe, --no-look, --no-rooms
## --walk HARBOR_VIEW 를 주면 routes.json 의 그 길을 초속 --pace 4.5 m 로 걸으며 잰다. --stream 과 함께 쓰면 불러온 모형 수도 적는다.
const Town := preload("res://world/Town.gd")
const COUNTS := {
	"셰이더 메시":RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
	"셰이더 면":RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
	"셰이더 그리기":RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
	"셰이더 다듬기":RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION,
}

func _initialize() -> void:
	call_deferred("run")

func option(flag: String,fallback: int) -> int:
	var args := OS.get_cmdline_user_args()
	var i := args.find(flag)
	return int(args[i+1]) if i>=0 and i+1<args.size() else fallback

func word(flag: String,fallback: String) -> String:
	var args := OS.get_cmdline_user_args()
	var i := args.find(flag)
	return args[i+1] if i>=0 and i+1<args.size() else fallback

# 길을 걸은 시간(초)만큼 따라간 자리에 눈을 둔다. 다 걸었으면 false
func walk(town: Town,line: PackedVector2Array,seconds: float) -> bool:
	var left := seconds*float(word("--pace","4.5"))
	for i in range(1,line.size()):
		var span := line[i-1].distance_to(line[i])
		if left<=span:
			var at := line[i-1].lerp(line[i],left/span)
			var y := town.walker.height_at(at)
			if is_finite(y):
				town.camera.position = Vector3(at.x,y+1.6,at.y)
				var way := line[i-1].direction_to(line[i])
				# 고개는 천천히 돌린다.
				var turn := atan2(-way.x,-way.y)
				town.camera.rotation = Vector3(0,lerp_angle(town.camera.rotation.y,turn,.08),0)
			return true
		left -= span
	return false

func tally() -> Dictionary:
	var out := {}
	for key: String in COUNTS:
		out[key] = RenderingServer.get_rendering_info(COUNTS[key])
	out["그래픽 메모리 MB"] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576
	out["물체"] = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	return out

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var town := Town.new()
	root.add_child(town)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("[hitch] 마을 준비 ",Time.get_ticks_msec()," ms")
	var look: HareLook = town.fresh_look
	if look and "--no-look" in args:
		town.toggle_look()
		look = null
	if look and "--no-probe" in args:
		look.set_process(false)
	if look and "--no-cover" in args:
		for child in look.get_children():
			if child is HareCover:
				child.queue_free()
	if town.rooms and "--no-rooms" in args:
		town.rooms.process_mode = Node.PROCESS_MODE_DISABLED
	var before := tally()
	var last := Time.get_ticks_usec()
	var slow := option("--slow",80)
	var worst := 0.
	var many := 0
	var covered := false
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	var line := PackedVector2Array()
	var route := word("--walk","")
	if route!="":
		for p: Array in JSON.parse_string(FileAccess.get_file_as_string("res://generated/routes.json"))[route]:
			line.append(Vector2(p[0],-float(p[1])))
		town.preview = true
		town.set_physics_process(false)
		walk(town,line,0.)
		# 지도와 셰이더 준비가 끝난 뒤부터 센다.
		while look and look.maps_left>0 or town.stream and not town.stream.settled:
			await RenderingServer.frame_post_draw
		for i in 120:
			await RenderingServer.frame_post_draw
		last = Time.get_ticks_usec()
		before = tally()
	var start := last
	var drawn := 0
	for i in (1000000 if route!="" else option("--frames",400)):
		if route!="" and not walk(town,line,(Time.get_ticks_usec()-start)*1e-6):
			break
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var took := (now-last)*.001
		last = now
		drawn += 1
		var after := tally()
		var notes: Array[String] = []
		for key: String in after:
			if after[key]!=before[key]:
				notes.append("%s %+d" % [key,after[key]-before[key]])
		before = after
		if look:
			if look.waited>=0:
				notes.append("반사 찍기 %d" % look.waited)
			var still := look.get_children().any(func(n: Node) -> bool: return n is HareCover)
			if still==covered:
				covered = not still
				notes.append("지붕 지도 받음" if covered else "지붕 지도 찍는 중")
		if i==0:
			print("[hitch] 첫 화면 ",now/1000," ms")
		elif took>slow:
			many += 1
			worst = maxf(worst,took)
			print("[hitch] %d번째 %.0f ms (게임 %.0f, 물리 %.0f, 그리기 준비 %.0f, 그래픽 %.0f) %s" % [i,took,
				Performance.get_monitor(Performance.TIME_PROCESS)*1000.,Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.,
				RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())+RenderingServer.get_frame_setup_time_cpu(),
				RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()),", ".join(notes)])
	if route!="":
		print("[hitch] %s 를 걸음: %d장, 평균 %.1f ms" % [route,drawn,(last-start)*.001/maxi(1,drawn)])
	if town.stream:
		print("[hitch] 불러온 모형 %d개, 그 가운데 이미 보일 거리에 든 것 %d개, 지금 올라온 모형 %d/%d MB" % [town.stream.loads,town.stream.late,town.stream.held>>20,town.stream.total>>20])
	print("[hitch] %d ms 넘은 프레임 %d개, 가장 긴 것 %.0f ms" % [slow,many,worst])
	quit()
