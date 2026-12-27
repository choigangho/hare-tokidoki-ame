extends Node
## 일상 부분을 키와 마우스만으로 스스로 걷는 도구. 할 일(want)을 보고 길목(SPOTS)을 따라가 겨누고 누른다.
## 실행: godot --headless --path game --fixed-fps 60 res://story/flow/Story.tscn -- --walk --from daily --until family
## --snap 폴더 를 주면 장면이 바뀔 때마다 한 장씩 남긴다(xvfb 로 켤 때).
const SPOTS := [Vector3(1.65,0,8.0),Vector3(1.65,0,9.6),Vector3(-1.,0,9.6),Vector3(-2.4,0,9.6),Vector3(3.45,0,9.6),Vector3(6,0,9.6),Vector3(8.65,0,9.6),Vector3(11,0,9.6),
	Vector3(1.8,0,6.6),Vector3(5.,0,6.6),Vector3(9.,0,6.4),Vector3(9.,0,4.2),Vector3(10.2,0,5.8),Vector3(7.4,0,6.),
	Vector3(3.45,0,11.2),Vector3(4.2,0,11.4),Vector3(4.25,0,12.6),Vector3(3.5,0,13.),Vector3(8.65,0,11.),Vector3(8.65,0,13.),Vector3(8.75,0,15.9),
	Vector3(-2.4,0,39.6),Vector3(-1.,0,39.6),Vector3(5.4,0,39.9),Vector3(7.4,0,39.9),Vector3(7.4,0,39.4),
	Vector3(41.,0,3.6),Vector3(41.8,0,2.1),Vector3(40.95,0,5.),Vector3(43.5,0,5.),Vector3(46.6,0,5.),Vector3(48.3,0,5.),Vector3(48.4,0,7.9),Vector3(50.6,0,7.9),Vector3(51.95,0,7.9),Vector3(51.95,0,5.),
	Vector3(44.65,0,5.),Vector3(44.65,0,3.7),Vector3(44.75,0,2.7),Vector3(45.2,0,1.9),
	Vector3(87.4,-.08,11.1),Vector3(84.4,-.08,11.1),Vector3(83.5,-.08,11.),Vector3(83.5,0,9.5),Vector3(83.5,0,7.4),Vector3(83.5,0,6.1),Vector3(82.2,0,6.1),Vector3(82.1,0,6.8),Vector3(82.1,0,7.7),
	Vector3(83.5,0,4.4),Vector3(83.6,0,3.7),Vector3(83.9,0,1.3),Vector3(81.8,0,3.7),Vector3(81.5,0,1.1),Vector3(89.,-.08,11.4),Vector3(89.,-2.9,5.4),Vector3(89.,-2.9,-4.),Vector3(88.1,-2.9,-10.6)]
var yard: HareDaily
var down := {}
var rest := 0.
var idle := 0.
var said := ""
var folder := ""
var shot := 0
var since := 0.
var every := 3.
var stuck := 0.
var best := INF
var clock := 0.
var spent := {}
## 문서와 물건까지 만져 보며 간다.
var curious := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -100
	yard.body.led = true
	var words := OS.get_cmdline_user_args()
	curious = "--curious" in words
	if "--snap" in words:
		folder = words[words.find("--snap")+1]
	if "--every" in words:
		every = float(words[words.find("--every")+1])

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
	rest = .5

func _exit_tree() -> void:
	for code: Key in down.keys():
		key(code,false)

## 찍을 때 한 장만 그린다. 그 사이에는 3D 를 꺼 두어야 그래픽카드 없는 곳에서 빠르다.
func _process(dt: float) -> void:
	if folder=="":
		return
	RenderingServer.render_loop_enabled = false
	get_viewport().disable_3d = true
	since += dt
	if since>every:
		since = 0.
		get_viewport().disable_3d = false
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(folder.path_join("%03d.jpg"%shot))
		shot += 1

func _physics_process(dt: float) -> void:
	clock += dt
	rest -= dt
	idle += dt
	var tell := yard.tell
	if yard.goal!=said:
		said = yard.goal
		stuck = 0.
		best = INF
		if said!="":
			idle = 0.
			print("[walk] %5.0f초 %s"%[clock,said])
	if idle>150.:
		print("[walk] 막힘 '%s' (%.2f, %.2f, %.2f) 안내 '%s' 말 %s 문서 %s 묻기 %s 자막 '%s'"%[yard.goal,yard.body.global_position.x,yard.body.global_position.y,yard.body.global_position.z,yard.guide.hint,yard.talking,tell.sheet_back.visible,tell.asking,tell.talk.text])
		get_tree().quit(1)
	if rest>0.:
		return
	if tell.sheet_back.visible:
		key(KEY_W,false)
		if Engine.get_process_frames()-tell.sheet_since<20:
			return
		tap(KEY_E)
		return
	# 혼자 달아나는 끝의 밤길. 전화를 받지 않고 밟기만 한다.
	if yard.get("driving")==true:
		key(KEY_W,true)
		idle = 0.
		return
	if tell.asking:
		tap(KEY_1)
		return
	if is_instance_valid(yard.search):
		look_up()
		return
	if yard.talking or yard.body.busy>0. or yard.want.is_empty():
		key(KEY_W,false)
		key(KEY_SHIFT,false)
		return
	if yard.errand.ear=="hush":
		key(KEY_W,false)
		return
	go(yard.want)

func look_up() -> void:
	rest = 1.5
	match yard.search.state:
		"home": tap(KEY_1)
		"results": tap([KEY_2,KEY_3,KEY_5][mini(yard.search.read.size(),2)])
		"page","blog": tap(KEY_1)
	rest = 1.5

func go(want: Dictionary) -> void:
	var here := yard.body.global_position
	var at: Vector3 = want.at
	if at.y<-40.:
		at = Vector3(83.7,1.,1.4)
	var near: float = want.get("near",0.)
	var gap := Vector2(at.x-here.x,at.z-here.z).length()
	if near==0. and gap<float(want.far)-.25 and (gap<.9 or yard.guide.hint.ends_with(want.hint) or clear(here,Vector3(at.x,here.y,at.z).lerp(here,.3))):
		key(KEY_W,false)
		if aim(at) and yard.guide.hint.ends_with(want.hint) and want.hint!="":
			tap(KEY_E)
		return
	thin = .24 if stuck<3. else (.12 if stuck<8. else .02)
	var next := way(here,at,near if near>0. else float(want.far)-.4)
	thin = .24
	var by := Vector2(next.x-here.x,next.z-here.z)
	stuck += get_physics_process_delta_time()
	if absf(turn_to(atan2(-by.x,-by.y)))<.5:
		key(KEY_W,true)
	else:
		key(KEY_W,false)
	key(KEY_SHIFT,yard.why=="Shift")
	if fposmod(stuck,12.)>11.98:
		print("[walk]   오래 걸림 (%.2f, %.2f, %.2f) → (%.2f, %.2f)"%[here.x,here.y,here.z,next.x,next.z])

func turn_to(yaw: float) -> float:
	var turn := wrapf(yaw-yard.body.look.x,-PI,PI)
	move(Vector2(clampf(-turn*28.,-16.,16.),clampf(yard.body.look.y*10.,-6.,6.)))
	return turn

func aim(at: Vector3) -> bool:
	var by := at-yard.body.now.origin
	var turn := Vector2(wrapf(atan2(-by.x,-by.z)-yard.body.look.x,-PI,PI),atan2(by.y,Vector2(by.x,by.z).length())-yard.body.look.y)
	move((-turn*50.).limit_length(16.))
	return turn.length()<.06

func move(by: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = by
	Input.parse_input_event(event)
	Input.flush_buffered_events()

## 몸 너비의 반. 길이 안 나오면 좁혀 다시 찾는다.
var thin := .24

func clear(a: Vector3,b: Vector3) -> bool:
	if absf(a.y-b.y)>.5:
		return Vector2(a.x-89.,b.x-89.).length()<1.2 and a.z>4. and b.z>4.
	var side := (b-a).normalized().cross(Vector3.UP)*thin
	for k: float in [-1.,1.]:
		for h: float in [.35,.7,1.2]:
			if not yard.body.ray(a+side*k+Vector3.UP*h,b+side*k+Vector3.UP*h).is_empty():
				return false
	return true

## 길목을 이어 가장 짧은 길의 다음 자리
func way(from: Vector3,to: Vector3,near: float) -> Vector3:
	var flat := Vector3(to.x,from.y if near<1.6 and absf(to.y-from.y)<2. else to.y,to.z)
	if clear(from,flat) or Vector2(from.x-to.x,from.z-to.z).length()<near:
		return flat
	var spots: Array[Vector3] = []
	for one: Vector3 in SPOTS:
		if absf(one.x-from.x)<25. and absf(one.z-from.z)<26.:
			spots.append(one)
	var cost := {}
	var after := {}
	var open: Array[int] = []
	for i in spots.size():
		var last := Vector2(spots[i].x-to.x,spots[i].z-to.z).length()
		if last<near or last<2.2 and clear(spots[i],Vector3(to.x,spots[i].y,to.z).lerp(spots[i],.35)):
			cost[i] = last
			after[i] = -1
			open.append(i)
	while not open.is_empty():
		open.sort_custom(func(a: int,b: int) -> bool: return cost[a]<cost[b])
		var i: int = open.pop_front()
		if clear(from,spots[i]) and from.distance_to(spots[i])<14.:
			if Vector2(from.x-spots[i].x,from.z-spots[i].z).length()>.3:
				return spots[i]
			return spots[after[i]] if after[i]>=0 else flat
		for k in spots.size():
			var far := spots[i].distance_to(spots[k])
			if far<14. and far>.01 and cost[i]+far<float(cost.get(k,INF)) and clear(spots[k],spots[i]):
				cost[k] = cost[i]+far
				after[k] = i
				if not k in open:
					open.append(k)
	return flat
