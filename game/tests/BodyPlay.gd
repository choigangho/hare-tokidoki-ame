extends Node
## 사람처럼 키와 마우스만 넣어 몸을 움직여 보는 도구. 몸의 위치나 상태는 건드리지 않는다.
## 실행: Godot --path game --fixed-fps 60 res://world/trial/BodyYard.tscn -- --play 폴더 [--film 기록파일]
## 폴더의 cmd.txt 를 읽고 done.txt 에 답한다. 한 줄 예: "W:1.5 +Shift W:2 -Shift mouse:400,-50:0.4 Space snap"
const NAMES := {"Shift":KEY_SHIFT,"Space":KEY_SPACE,"Esc":KEY_ESCAPE}
const STATES := ["걷기","공중","미끄러짐","넘어짐","일어남","매달림","넘어가기","틈","내려서기","삽질","끌기"]
var yard: Node
var folder := ""
var film := false
var queue: Array[String] = []
var left := 0
var held_now := ""
var seek := ""
var job := ""
var rest := 0
var tapping := ""
var look_for := ""
var drag := Vector2.ZERO
## at:초 로 적어 둔, 저절로 찍을 시각
var moments := PackedFloat64Array()
var shots := 0
var every := 0
var frame := 0
var log_text := PackedStringArray()
var busy := false
var last_act := -1
var pad: Label
var holding := {}
var across: Camera3D
var across_far := 0.
# to:x,z 로 갈 자리와 누를 키, 남은 시간
var goal := Vector2.INF
var goal_key := ""
var goal_near := .35
var goal_time := 0
var halted := 0
var beside := 0
## go:x,z 로 걸어가는 중인 자리와 남은 시간, 이만큼 가까우면 다 온 것
var target := Vector2.INF
var patience := 0.
var close_by := .16
var best := INF

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -100
	(yard.get("body") as HareBody).led = true
	var words := OS.get_cmdline_user_args()
	folder = words[words.find("--play")+1]
	if "--film" in words:
		film = true
		var text := FileAccess.get_file_as_string(words[words.find("--film")+1])
		for word in text.split(" ",false):
			queue.append(word.strip_edges())
		busy = true
		show_keys()
	else:
		get_tree().paused = true
		drawing(false)

func key(label: String,down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = NAMES.get(label,OS.find_keycode_from_string(label))
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	if down:
		holding[label] = true
	else:
		holding.erase(label)

# 영상에는 지금 누른 키를 함께 보여 준다.
func show_keys() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	pad = Label.new()
	pad.add_theme_font_override("font",HareFonts.of(HareFonts.GOTHIC))
	pad.add_theme_font_size_override("font_size",22)
	pad.add_theme_color_override("font_shadow_color",Color(0,0,0,.8))
	pad.position = Vector2(24,18)
	layer.add_child(pad)

func mouse(by: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = by
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func say(line: String) -> void:
	log_text.append(line)

func report() -> String:
	var b: HareBody = yard.body
	return "%s 자세%d (%.2f, %.2f, %.2f) 속도 %.2f 바닥 %s 물 %.2f 시선 %.0f°/%.0f° 눈 %.2f"%[STATES[b.act],b.pose,b.global_position.x,b.global_position.y,b.global_position.z,
			b.velocity.length(),b.ground,b.depth,rad_to_deg(b.look.x),rad_to_deg(b.look.y),b.now.origin.y-b.global_position.y]

func _physics_process(_dt: float) -> void:
	if not busy:
		return
	frame += 1
	if not moments.is_empty() and frame/60.>=moments[0]:
		moments.remove_at(0)
		snap()
	var b: HareBody = yard.body
	if b.act!=last_act:
		last_act = b.act
		say("  %.2fs → %s"%[frame/60.,report()])
	if goal.is_finite():
		steer()
		return
	if target!=Vector2.INF:
		walk_on()
		return
	if left>0:
		left -= 1
		if job!="":
			labour(b)
			return
		if look_for!="":
			var by: Vector3 = yard.call("mark",look_for)-b.now.origin
			var turn := Vector2(wrapf(atan2(-by.x,-by.z)-b.look.x,-PI,PI),atan2(by.y,Vector2(by.x,by.z).length())-b.look.y)
			mouse((-turn*60.).limit_length(16.))
			if left==0:
				look_for = ""
			return
		if seek!="" and (left==0 or yard.guide.hint.contains(seek)):
			say("  %.2fs 안내 %s %s"%[frame/60.,seek,"나옴" if yard.guide.hint.contains(seek) else "안 나옴"])
			seek = ""
			left = 0
			return
		if drag!=Vector2.ZERO:
			mouse(drag)
		if left==0:
			if held_now!="":
				for one in held_now.split("+"):
					key(one,false)
				held_now = ""
			drag = Vector2.ZERO
		return
	while not queue.is_empty() and left==0 and not goal.is_finite() and target==Vector2.INF:
		run(queue.pop_front())
	if queue.is_empty() and left==0 and not goal.is_finite() and target==Vector2.INF:
		if film:
			get_tree().quit()
			return
		busy = false
		say("끝: "+report())
		finish.call_deferred()

func labour(b: HareBody) -> void:
	var hint: String = yard.guide.hint
	if tapping!="":
		key(tapping,false)
		tapping = ""
	if hint.contains(job) or left==0:
		say("  %.2fs 할 일 %s %s: %s"%[frame/60.,job,"나옴" if hint.contains(job) else "안 나옴",report()])
		job = ""
		left = 0
		return
	if b.act!=HareBody.Act.WALK or b.busy>0.:
		rest = 14
		return
	var by: Vector3 = yard.call("mark","할 일")-b.now.origin
	var turn := Vector2(wrapf(atan2(-by.x,-by.z)-b.look.x,-PI,PI),atan2(by.y,Vector2(by.x,by.z).length())-b.look.y)
	if turn.length()>.02:
		mouse((-turn*40.).limit_length(13.))
	rest -= 1
	if rest<=0 and turn.length()<.12 and hint!="" and not b.shovel.eager:
		tapping = hint.substr(0,1)
		key(tapping,true)
		rest = 24

# 사람이 하듯 가려는 쪽으로 마우스를 천천히 돌리며 앞(W)이나 뒤(S)로 걷는다.
func steer() -> void:
	var b: HareBody = yard.body
	var by := goal-Vector2(b.global_position.x,b.global_position.z)
	goal_time -= 1
	if by.length()<goal_near or goal_time<=0:
		for one: String in [goal_key,"A","D"]:
			if holding.has(one):
				key(one,false)
		beside = 0
		say("  %.2fs %s: %s"%[frame/60.,"닿음" if goal_time>0 else "못 닿음",report()])
		goal = Vector2.INF
		return
	var turn := wrapf(atan2(-by.x,-by.y)+(PI if goal_key=="S" else 0.)-b.look.x,-PI,PI)
	mouse(Vector2(clampf(-turn*28.,-14.,14.),0))
	if absf(turn)<.5 and not holding.has(goal_key):
		key(goal_key,true)
	# 나무 같은 것에 가로막혀 서면 사람처럼 옆으로 비켜 간다.
	if goal_key=="W" and holding.has("W"):
		var side := "A" if (goal_time/240)%2 else "D"
		if beside>0:
			beside -= 1
			if beside==0:
				key("A",false)
				key("D",false)
		elif Vector2(b.velocity.x,b.velocity.z).length()<.15:
			halted += 1
			if halted>40:
				halted = 0
				beside = 45
				key(side,true)
		else:
			halted = 0

func run(word: String) -> void:
	var parts := word.split(":")
	var head := parts[0]
	if head=="snap":
		snap()
	elif head=="at":
		# at:초,초,… 다른 일을 하는 가운데서도 그 시각이 되면 찍는다. 영상에서 본 흠을 다시 볼 때 쓴다.
		moments = parts[1].split_floats(",")
	elif head=="quit":
		get_tree().quit()
	elif head=="draw":
		# 영상에서 가는 길은 그리지 않고 빨리 지나간다. draw:0 끄기, draw:1 켜기.
		drawing(parts[1]=="1")
		print("[draw] %s %d"%[parts[1],Engine.get_process_frames()])
	elif head=="sharp":
		# 그래픽카드 없는 곳에서 영상을 빨리 찍을 때만 쓴다. 같은 모습에 가장자리만 거칠다.
		get_viewport().scaling_3d_scale = float(parts[1])
		RenderingServer.directional_shadow_atlas_set_size(1024 if float(parts[1])<1. else 4096,true)
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		get_viewport().positional_shadow_atlas_size = 1024
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
		RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
	elif head=="side":
		# 옆에서 벽을 잘라 보고 몸의 자세를 살핀다. side:0 이면 끈다.
		look_across(float(parts[1]))
	elif head=="every":
		every = int(float(parts[1])*60.)
	elif head=="to":
		# to:x,z[:키[:초[:가까이]]] 그 자리까지 간다. 키가 S 면 등지고 뒷걸음으로 간다.
		# to:이름 이나 to:@x,z(장면이 정한 기준에서) 도 된다.
		var at := parts[1].trim_prefix("@")
		var spot := at.split(",")
		if at!=parts[1] or spot.size()<2:
			var found: Vector3 = yard.call("mark",parts[1])
			goal = Vector2(found.x,found.z)
		else:
			goal = Vector2(float(spot[0]),float(spot[1]))
		goal_key = parts[2] if parts.size()>2 else "W"
		goal_time = int((float(parts[3]) if parts.size()>3 else 20.)*60.)
		goal_near = float(parts[4]) if parts.size()>4 else .35
	elif head=="go":
		# 마우스로 그쪽을 보며 W 를 누르고 간다. go:x,z 또는 go:x,z,가까운 거리. 2초 동안 가까워지지 않으면 막힌 것으로 적는다.
		var spot := parts[1].split(",")
		target = Vector2(float(spot[0]),float(spot[1]))
		close_by = float(spot[2]) if spot.size()>2 else .16
		best = INF
		patience = 2.
	elif head=="wait":
		left = int(float(parts[1])*60.)
	elif head=="work":
		# work:글자[:초] 사람이 하듯 안내를 따라 한다. E 가 나오면 누르고, F 가 나오면 할 일(mark)을 겨누고 누른다. 글자가 나오면 끝.
		job = parts[1]
		left = int((float(parts[2]) if parts.size()>2 else 60.)*60.)
		rest = 20
	elif head=="aim":
		# aim:이름[:초] 장면이 mark(이름) 으로 알려 주는 것을 마우스로 겨눈다.
		look_for = parts[1]
		left = int((float(parts[2]) if parts.size()>2 else 1.2)*60.)
	elif head=="till":
		# till:글자[:초] 화면 안내에 그 글자가 나올 때까지 누르던 키를 그대로 두고 기다린다.
		seek = parts[1]
		left = int((float(parts[2]) if parts.size()>2 else 10.)*60.)
	elif head=="mouse":
		var by := parts[1].split(",")
		left = maxi(1,int(float(parts[2])*60.)) if parts.size()>2 else 12
		drag = Vector2(float(by[0]),float(by[1]))/left
	elif head.begins_with("+"):
		key(head.substr(1),true)
	elif head.begins_with("-"):
		key(head.substr(1),false)
	else:
		for one in head.split("+"):
			key(one,true)
		held_now = head
		left = maxi(2,int(float(parts[1])*60.)) if parts.size()>1 else 4

func walk_on() -> void:
	var b: HareBody = yard.body
	var gap := target-Vector2(b.global_position.x,b.global_position.z)
	var turn := wrapf(atan2(-gap.x,-gap.y)-b.look.x,-PI,PI)
	if gap.length()<best-.03:
		best = gap.length()
		patience = 2.
	patience -= 1./60.
	if gap.length()<close_by or patience<=0.:
		if patience<=0.:
			say("  막힘: (%.2f, %.2f) 까지 %.2f · %s"%[target.x,target.y,gap.length(),report()])
		if holding.has("W"):
			key("W",false)
		target = Vector2.INF
		return
	mouse(Vector2(-clampf(turn*.1,-.045,.045)/.0022,0.))
	if (absf(turn)<.5)!=holding.has("W"):
		key("W",not holding.has("W"))

func look_across(far: float) -> void:
	yard.body.figure.show_outside(far>0.)
	if far<=0.:
		yard.body.camera.make_current()
		return
	if not across:
		across = Camera3D.new()
		across.fov = 42.
		add_child(across)
	across.near = far-.45
	across_far = far
	across.make_current()

func _process(_dt: float) -> void:
	if across and across.current:
		var b: HareBody = yard.body
		var out := Vector3(cos(b.facing),0,-sin(b.facing))
		across.look_at_from_position(b.seen+Vector3.UP*.45+out*across_far,b.seen+Vector3.UP*.45)
	if film:
		pad.text = "누른 키  "+" ".join(holding.keys())
		return
	if busy:
		if every>0 and frame%every==0:
			snap()
		return
	var path := folder.path_join("cmd.txt")
	if not FileAccess.file_exists(path):
		OS.delay_msec(30)
		return
	var text := FileAccess.get_file_as_string(path)
	DirAccess.remove_absolute(path)
	if text.strip_edges()=="quit":
		get_tree().quit()
		return
	for word in text.split(" ",false):
		queue.append(word.strip_edges())
	var journal := FileAccess.open(folder.path_join("journal.txt"),FileAccess.READ_WRITE if FileAccess.file_exists(folder.path_join("journal.txt")) else FileAccess.WRITE)
	journal.seek_end()
	journal.store_string(text.strip_edges()+" ")
	journal.close()
	log_text.clear()
	shots = 0
	frame = 0
	busy = true
	get_tree().paused = false

# 그리기 고리를 꺼도 화면이 그려지는 일이 있어 3D 를 함께 끈다. 나무가 많은 장면에서는 이것이 거의 모든 시간이다.
func drawing(on: bool) -> void:
	RenderingServer.render_loop_enabled = on
	get_viewport().disable_3d = not on

func snap() -> void:
	# 화면 없이(--headless) 걷기만 볼 때는 자리만 적는다.
	if DisplayServer.get_name()=="headless":
		say("  %.2fs %s [%s]"%[frame/60.,report(),yard.get("guide").hint if yard.get("guide") else ""])
		return
	var off := get_viewport().disable_3d
	get_viewport().disable_3d = false
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg(folder.path_join("s%02d.jpg"%shots),.85)
	get_viewport().disable_3d = off
	say("  %.2fs 사진 %d: %s"%[frame/60.,shots,report()])
	shots += 1

func finish() -> void:
	snap()
	every = 0
	get_tree().paused = true
	var out := FileAccess.open(folder.path_join("done.txt"),FileAccess.WRITE)
	out.store_string("\n".join(log_text)+"\n")
	out.close()
