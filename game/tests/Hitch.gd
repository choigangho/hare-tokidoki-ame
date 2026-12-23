extends SceneTree
## 첫 화면 뒤에 멈칫하는 프레임을 찾고 그때 무슨 일이 있었는지 적는다. 창이나 가상 화면이 필요하다.
## --frames 400, --slow 80(ms), 하나씩 꺼서 견줄 때 --no-cover, --no-probe, --no-look, --no-rooms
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
	for i in option("--frames",400):
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var took := (now-last)*.001
		last = now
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
	print("[hitch] %d ms 넘은 프레임 %d개, 가장 긴 것 %.0f ms" % [slow,many,worst])
	quit()
