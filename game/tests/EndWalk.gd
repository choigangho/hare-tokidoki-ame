extends Node
## 리조트에서 벌어지는 끝(story/ends)을 키와 마우스로 스스로 걷는다. 목적지 표시로 곧장 걸어가 누른다.
## 실행: … res://story/flow/Story.tscn -- --walk --end carry [--snap 폴더 --every 초]
var yard: HareResortTale
var down := {}
var rest := 0.
var said := ""
var folder := ""
var shot := 0
var since := 0.
var every := 3.
var idle := 0.
var last_shot := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -100
	yard.body.led = true
	var words := OS.get_cmdline_user_args()
	if "--snap" in words:
		folder = words[words.find("--snap")+1]
	if "--every" in words:
		every = float(words[words.find("--every")+1])

func _exit_tree() -> void:
	for code: Key in down.keys():
		key(code,false)

func key(code: Key,on: bool) -> void:
	if bool(down.get(code,false))==on:
		return
	down[code] = on
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = on
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	key(code,true)
	key.call_deferred(code,false)
	rest = .7

## 카메라가 바뀔 때와 every 초마다 한 장만 그린다.
func _process(dt: float) -> void:
	if folder=="":
		return
	RenderingServer.render_loop_enabled = false
	get_viewport().disable_3d = true
	since += dt
	if yard.filming and yard.shot_now!=last_shot:
		last_shot = yard.shot_now
		since = every-.7
	if since>every:
		since = 0.
		get_viewport().disable_3d = false
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(folder.path_join("%03d.jpg"%shot))
		shot += 1

func _physics_process(dt: float) -> void:
	rest -= dt
	idle += dt
	if folder!="" and fposmod(yard.clock,10.)<dt:
		print("[walk]   때 %.0f · 실제 %.0f초"%[yard.clock,Time.get_ticks_msec()/1000.])
	if yard.goal!=said:
		said = yard.goal
		idle = 0.
		if said!="":
			print("[walk] %5.0f초 %s"%[yard.clock,said])
	if idle>90.:
		print("[walk] 막힘 '%s' %s 안내 '%s'"%[yard.goal,yard.body.global_position,yard.guide.hint])
		get_tree().quit(1)
	if rest>0.:
		return
	if yard.tell.sheet_back.visible:
		if Engine.get_process_frames()-yard.tell.sheet_since>20:
			tap(KEY_E)
		return
	if yard.tell.asking:
		tap(KEY_1)
		return
	if yard.filming or yard.goal=="":
		key(KEY_W,false)
		return
	var here := yard.body.global_position
	var hauling := yard.body.act==HareBody.Act.HAUL
	if not hauling and yard.guide.hint.begins_with("E"):
		key(KEY_W,false)
		tap(KEY_E)
		return
	var to: Vector3 = yard.beacon if yard.beacon.is_finite() else here
	if yard.has_method("ankles") and yard.get("hauling")==true and not hauling:
		to = yard.call("ankles")
	var by := to-yard.body.now.origin
	var turn := Vector2(wrapf(atan2(-by.x,-by.z)-yard.body.look.x,-PI,PI),(atan2(by.y,Vector2(by.x,by.z).length())-yard.body.look.y))
	var event := InputEventMouseMotion.new()
	event.relative = (-turn*40.).limit_length(14.)
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	key(KEY_W,absf(turn.x)<.5 and Vector2(by.x,by.z).length()>.9)
