extends SceneTree
## 마을을 켜는 동안 램이 어느 단계에서 얼마나 느는지 적는다. 창이나 가상 화면이 필요하다.
## Godot --path game --script res://tests/Ram.gd -- [--near 45] [--frames 60] [--floor 2048] [--shaders]
## 남은 램이 --floor(MB)보다 적어지면 스스로 멈춘다. --near 는 둘레 몇 m 만 남길지, --shaders 는 마을 없이 셰이더만 재는 것.
## 단계마다 [ram] 한 줄: 남은 램, 게임이 차지한 램, 엔진이 센 몫, 그래픽 메모리(정점, 그림), 번역한 셰이더 수
const Shots := preload("res://tests/Shots.gd")
var low := 2048
var on := true
var tell: FileAccess
var last := "시작"
var began := Time.get_ticks_msec()

func _initialize() -> void:
	call_deferred("run")

func option(flag: String,fallback: String) -> String:
	var args := OS.get_cmdline_user_args()
	var i := args.find(flag)
	return args[i+1] if i>=0 and i+1<args.size() else fallback

# 남은 램(MB). 윈도우에서 엔진이 알려 주는 available 은 디스크에 잡아 둔 몫까지 더한 값이라 멈출 때를 놓친다.
# 그래서 옆에 띄운 셸이 0.5초마다 적어 주는 실제 남은 램을 읽는다. 게임이 꺼지면 셸도 스스로 끝난다.
static var told := 0
static func spare() -> int:
	return told if OS.get_name()=="Windows" else int(OS.get_memory_info().available)>>20

static func teller() -> FileAccess:
	if OS.get_name()!="Windows":
		return null
	var line := "while(Get-Process -Id %d -ErrorAction SilentlyContinue){[Console]::WriteLine([int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory/1KB)); Start-Sleep -Milliseconds 500}" % OS.get_process_id()
	var pipe := OS.execute_with_pipe("powershell",["-NoProfile","-Command",line])
	return pipe.get("stdio")

# 게임 하나가 차지한 램(MB). 윈도우는 약속한 메모리까지 둘을 적는다.
static func mine() -> String:
	if OS.get_name()=="Windows":
		var out := []
		OS.execute("powershell",["-NoProfile","-Command","$p=Get-Process -Id %d; '{0}/{1}' -f [int]($p.WorkingSet64/1MB),[int]($p.PrivateMemorySize64/1MB)" % OS.get_process_id()],out)
		return "".join(out).strip_edges()
	var status := FileAccess.open("/proc/self/status",FileAccess.READ)
	if status:
		for line in status.get_buffer(4096).get_string_from_ascii().split("\n"):
			if line.begins_with("VmRSS:"):
				return str(line.get_slice(":",1).strip_edges().to_int()>>10)
	return "?"

func note(stage: String,whole := true) -> void:
	last = stage
	var graphics := [RenderingServer.RENDERING_INFO_VIDEO_MEM_USED,RenderingServer.RENDERING_INFO_BUFFER_MEM_USED,RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED].map(
		func(kind: int) -> int: return RenderingServer.get_rendering_info(kind)>>20)
	var pipes := 0
	for kind: int in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		pipes += RenderingServer.get_rendering_info(kind)
	print("[ram] %6.1f초 %s: 남은 램 %d, 게임 %s, 엔진 %d, 그래픽 %d (정점 %d, 그림 %d), 셰이더 %d" % [(Time.get_ticks_msec()-began)*.001,stage,spare(),mine() if whole else "-",
		OS.get_static_memory_usage()>>20,graphics[0],graphics[1],graphics[2],pipes])

func watch() -> void:
	var tick := 0
	while on:
		if tell:
			var line := tell.get_line()
			if not line.strip_edges().is_valid_int():
				print("[ram] 남은 램을 읽지 못해 멈춤")
				OS.kill(OS.get_process_id())
			told = line.to_int()
		else:
			OS.delay_msec(500)
		var left := spare()
		if left<low:
			print("[ram] 남은 램 %d MB 라 멈춤. 마지막 단계: %s, 게임 %s MB" % [left,last,mine()])
			OS.kill(OS.get_process_id())
		tick += 1
		if tick%10==0:
			print("[ram] %6.1f초  남은 램 %d, 게임 %s" % [(Time.get_ticks_msec()-began)*.001,left,mine()])

func run() -> void:
	low = int(option("--floor","2048"))
	tell = teller()
	if tell:
		told = tell.get_line().to_int()
	note("엔진만")
	var guard := Thread.new()
	guard.start(watch)
	if "--shaders" in OS.get_cmdline_user_args():
		await only_shaders()
	else:
		await whole_town()
	on = false
	OS.kill(OS.get_process_id())

func whole_town() -> void:
	var town: Node3D = load("res://world/Town.gd").new()
	note("스크립트와 셰이더 읽음")
	var near := float(option("--near","0"))
	if near>0.:
		Shots.thin_town(town,[Vector2(296.6,-264.2)],near,.5)
	town.child_entered_tree.connect(func(n: Node) -> void:
		if n.name in ["Rooms","HighStreet","Avenue","StreetGoods","Voices"] or n is HareLook:
			note("%s 앞까지" % ["마감" if n is HareLook else str(n.name)]))
	root.add_child(town)
	note("마을 세움")
	town.set_physics_process(false)
	for i in int(option("--frames","60")):
		await RenderingServer.frame_post_draw
		if i in [0,1,4,14,29] or i%60==59:
			note("%d번째 화면" % (i+1))

func only_shaders() -> void:
	root.add_child(Camera3D.new())
	var finish := HareFinish.new()
	var paints: Array[Material] = []
	for file in DirAccess.get_files_at("res://shaders/"):
		if file.get_extension()=="gdshader" and (load("res://shaders/"+file) as Shader).code.contains("shader_type spatial"):
			var paint := ShaderMaterial.new()
			paint.shader = load("res://shaders/"+file)
			paints.append(paint)
	OS.delay_msec(4000)
	note("셰이더 %d개 읽음" % paints.size())
	for paint in paints:
		finish.coat(paint)
	OS.delay_msec(4000)
	note("마감 입힘")
	var box := BoxMesh.new()
	for i in paints.size():
		var node := MeshInstance3D.new()
		node.mesh = box
		node.material_override = paints[i]
		node.position = Vector3(i%15-7,floori(i/15.)-6,-12)
		root.add_child(node)
	for i in 60:
		await RenderingServer.frame_post_draw
		if i in [0,1,4,59]:
			note("%d번째 화면" % (i+1))
