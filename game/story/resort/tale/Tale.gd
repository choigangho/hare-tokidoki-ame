class_name HareResortTale extends Node3D
## 리조트에서 벌어지는 이야기의 틀. part 를 정하고 띄우면 대목(beat)을 차례로 하고 끝에서 finished 를 알린다.
##   day   도착부터 주인공이 혼자 차로 나가는 데까지. finished("leave")
##   lost  산에서 돌아와 가족을 찾아 나서는 데까지. finished("tube") 통로로, finished("basement") 직원 층 철문으로, finished("flee") 차로
## 통로로 나갈 때는 carry 에 몸의 상태를 담는다. 지하에서 도로 올라오면 공통 틀이 back(carry) 를 부른다.
## 대목은 Day.gd 와 Lost.gd 에 있고, 여기 있는 say, shot, press 같은 짧은 함수만 불러서 적는다.
## 혼자 켜기: godot --path game res://story/resort/tale/Tale.tscn -- --part lost --from 놀이방
signal finished(how: String)
const KIDS := HareResort.KIDS
const ROOM := Vector3(0,HareResort.KIDS,-21)
const HER := "아내"
const BOY := "아들"
## 아들 이름. 아내가 부른다.
const SON := "하루"
const ME := "나"
## 소리 내지 않는 혼잣말
const THINK := ""
## 이만큼 막혀 있으면 공통 틀이 건너뛰기를 권한다(초)
var patience := 120.
var part := "day"
var checkpoint := ""
## 할 일 한 줄과 목적지 표시. HareStoryTell 이 읽는다.
var goal := ""
## 그 일을 하는 까닭 한 줄. 할 일이 바뀌면 함께 바꾼다.
var why := ""
## 미리 불러 둘 다음 장면
var coming := ""
var carry := {}
var beacon := Vector3.INF
var resort := HareResort.new()
var body: HareBody
var guide := HareStoryPrompt.new()
var tell: HareStoryTell
var how_to_skip := Label.new()
var eye := Camera3D.new()
var bars: Array[ColorRect] = []
var curtain := ColorRect.new()
var mates := {}
var clock := 0.
## 조작 없는 장면을 트는 중인가, 그것을 건너뛰는 중인가
var filming := false
var skipping := false
var enter_for := 0.
var film_for := 0.
## 막힌 대목을 넘어가라는 부탁
var leap := false
var offer := Callable()
var touching := false
var shot_now := {}
var over := false
var things: Array[Node3D] = []
var cups: Array = []
## 그 대목에서만 달리 부르는 이름. 정원의 사장은 할아버지다.
var titles := {}

func _ready() -> void:
	var orders := OS.get_cmdline_user_args()
	if "--part" in orders:
		part = orders[orders.find("--part")+1]
	if "--from" in orders:
		checkpoint = orders[orders.find("--from")+1]
	resort.told = true
	add_child(resort)
	body = HareBody.new()
	body.outfit = HareStoryPerson.make("father")
	add_child(body)
	body.place(Vector3(0,.05,-26),PI)
	body.use = func() -> bool:
		if offer.is_valid():
			offer.call()
			return true
		return false
	resort.body = body
	resort.playroom.meet(body)
	guide.body = body
	add_child(guide)
	tell = HareStoryTell.of(self)
	eye.near = .05
	eye.far = 400.
	add_child(eye)
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if i==0 else Control.PRESET_BOTTOM_WIDE)
		layer.add_child(bar)
		bars.append(bar)
	curtain.color = Color.BLACK
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(curtain)
	how_to_skip.text = "마우스 왼쪽 다음 대사 · Enter 길게 장면 건너뛰기"
	how_to_skip.add_theme_font_override("font",HareFonts.of(HareFonts.GOTHIC))
	how_to_skip.add_theme_font_size_override("font_size",15)
	how_to_skip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	how_to_skip.offset_left = -420
	how_to_skip.offset_top = -34
	how_to_skip.offset_right = -20
	how_to_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	layer.add_child(how_to_skip)
	if "--play" in orders:
		var pilot: Node = load("res://tests/BodyPlay.gd").new()
		pilot.set("yard",self)
		add_child(pilot)
	if "--tour" in orders and get_tree().current_scene==self:
		var pilot: Node = load("res://story/resort/tale/Pilot.gd").new()
		pilot.set("yard",self)
		add_child(pilot)
	run()

## 걸어 보는 도구가 겨눌 자리. aim:x;y;z
func mark(what: String) -> Vector3:
	var p := what.trim_prefix("@").split_floats(";")
	return Vector3(p[0],p[1],p[2]) if p.size()>2 else Vector3.ZERO

func run() -> void:
	var book: RefCounted = (HareResortDay if part=="day" else HareResortLost).new(self)
	var beats: Array = book.beats()
	var from := 0
	for i in beats.size():
		if beats[i][0]==checkpoint:
			from = i
	var how := ""
	for i in range(from,beats.size()):
		checkpoint = beats[i][0]
		leap = false
		var said: Variant = await beats[i][1].call()
		if not is_inside_tree():
			return
		if said is String and said!="":
			how = said
			break
		# 한 대목만 해 보는 검사
		if "--one" in OS.get_cmdline_user_args():
			break
	over = true
	finished.emit(how)

## 지하에서 관을 도로 기어 올라왔다. 하던 데서 이어 간다.
func back(with: Dictionary) -> void:
	carry = {}
	coming = ""
	over = false
	checkpoint = "통로"
	body.process_mode = Node.PROCESS_MODE_INHERIT
	body.camera.make_current()
	resort.playroom.pipe.put(body,with)
	run()

func _process(dt: float) -> void:
	clock += dt
	for one: HareTaleMate in mates.values():
		one.step(clock)
	for pair: Array in cups:
		pair[0].global_position = pair[1].acting.spot("hand_r")+Vector3.UP*.05
	film_for = film_for+dt if filming else 0.
	how_to_skip.modulate.a = clampf(minf(film_for*2.,6.-film_for),0.,.75)
	if filming:
		enter_for = enter_for+dt if Input.is_physical_key_pressed(KEY_ENTER) or Input.is_joy_button_pressed(0,JOY_BUTTON_A) else 0.
		if enter_for>.7:
			skipping = true
		frame()
	var tall := get_viewport().get_visible_rect().size.y*.09
	for i in 2:
		var high := move_toward(bars[i].size.y,tall if filming else 0.,dt*400.)
		bars[i].size.y = high
		bars[i].position.y = 0. if i==0 else get_viewport().get_visible_rect().size.y-high

## HareStoryTell 이 오래 막힌 사람을 위해 부른다.
func skip() -> void:
	if filming:
		skipping = true
	else:
		leap = true

# --- 인물 ---

func mate(name_: String,tag := "") -> HareTaleMate:
	var key := tag if tag!="" else name_
	if not mates.has(key):
		mates[key] = HareTaleMate.new(self,key if HareStoryPerson.LOOKS.has(key) else name_)
		mates[key].now = clock
	return mates[key]

func clear() -> void:
	for one: HareTaleMate in mates.values():
		one.hide()
		# 앞 장면에서 붙들어 둔 손을 놓는다. 안 놓으면 다음 장면에서 팔이 그 자리로 뻗는다.
		one.acting.hold = {"l":[],"r":[]}
	for one in things:
		one.queue_free()
	things.clear()
	titles.clear()
	cups.clear()
	resort.playroom.shine(true)
	resort.playroom.close_up(false)
	tell.hush()
	guide.hint = ""
	offer = Callable()
	touching = false
	goal = ""
	why = ""
	beacon = Vector3.INF

## 하던 일을 되풀이한다. stops 의 한 줄: [자리, 각도, 거기서 하는 동작, 머무는 초, (할 말)]
func roam(one: HareTaleMate,stops: Array,run_ := false) -> void:
	one.stand(stops[0][0],stops[0][1],stops[0][2])
	var mine := one.turn_no
	var n := 0
	while is_inside_tree() and one.turn_no==mine:
		var stop: Array = stops[n%stops.size()]
		if n>0:
			one.rest = stop[2]
			one.go([stop[0]] if stop[0] is Vector3 else stop[0],run_,stop[1])
		var until := maxf(one.arrive,clock)+float(stop[3])
		if stop.size()>4 and not filming:
			murmur(one,stop[4])
		while clock<until and one.turn_no==mine:
			await get_tree().process_frame
			if not is_inside_tree():
				return
		n += 1

## 둘이 마주 서서 이야기한다.
func chat(a: HareTaleMate,b: HareTaleMate,at: Vector3,yaw: float,gap := .85) -> void:
	var way := Vector3(sin(deg_to_rad(yaw)),0,cos(deg_to_rad(yaw)))
	a.stand(at-way*gap*.5,yaw,"Idle_Talking_Loop",true).watch(b.eyes)
	b.stand(at+way*gap*.5,yaw+180.,"Idle_Loop",true).watch(a.eyes)

## 잔에 든 것. 손을 따라다닌다.
func glass_for(one: HareTaleMate) -> void:
	one.acting.hold.r = [[-1.,1e9,.01,func(_t: float) -> Vector3: return one.acting.spot("spine_03")+one.who.global_basis.orthonormalized()*Vector3(-.17,-.06,.27)]]
	var cup := thing(Vector3.ZERO,Vector3(.045,.1,.045),Color(.85,.62,.2),0.,.25)
	cups.append([cup,one])

# --- 때 ---

func after(seconds: float) -> void:
	var until := clock+seconds
	while clock<until and not (filming and skipping):
		await get_tree().process_frame

func say(who: Variant,text: String,seconds := 0.) -> void:
	if filming and skipping:
		return
	var long := seconds if seconds>0. else maxf(1.7,.9+text.length()*.085)
	var name_ := ""
	if who is HareTaleMate:
		who.talking = clock+long-.3
		name_ = mates.find_key(who)
		name_ = titles.get(name_,{"mother":HER,"child":BOY,"judge":"손님","staff":"직원","keeper":"지배인","officer":"경찰","partner":"경찰","father":ME,"boss":"사장"}.get(name_,"손님"))
	elif who is String:
		name_ = who
	# 장면에서는 앞 대사가 남아 있으면 치우고 화면과 맞춘다. 마우스를 누르면 다음 대사로 넘어간다.
	if filming:
		tell.hush()
	tell.say(text,long,name_)
	await get_tree().process_frame
	while (tell.speaking>0. or not tell.queue.is_empty()) and not (filming and skipping):
		await get_tree().process_frame
	if filming and skipping:
		tell.hush()
	await after(.15)

## 길을 막지 않고 흘려 듣는 말. 기다리지 않는다.
func murmur(who: Variant,text: String) -> void:
	say(who,text)

func ask(text: String,picks: Array) -> int:
	if filming and skipping:
		skipping = false
	body.busy = 1e6
	var pick: int = await tell.ask(text,picks)
	body.busy = 0.
	return pick

func dark(seconds := .5) -> void:
	await fade(1.,seconds)

func bright(seconds := .7) -> void:
	await fade(0.,seconds)

func fade(to: float,seconds: float) -> void:
	var from := curtain.color.a
	var start := clock
	while clock-start<seconds:
		curtain.color.a = lerpf(from,to,(clock-start)/seconds)
		await get_tree().process_frame
	curtain.color.a = to

func card(text: String,seconds := 2.) -> void:
	await dark(.4)
	if not (filming and skipping):
		await tell.card(text,seconds)

# --- 조작 없는 장면 ---

func film() -> void:
	filming = true
	skipping = false
	enter_for = 0.
	goal = ""
	why = ""
	beacon = Vector3.INF
	guide.hint = ""
	guide.visible = false
	offer = Callable()
	body.process_mode = Node.PROCESS_MODE_DISABLED
	body.visible = false
	eye.make_current()

## 장면을 끝내고 주인공을 그 자리에 세운다.
func play_from(at: Vector3,yaw: float,pose := HareBody.Pose.STAND) -> void:
	filming = false
	skipping = false
	leap = false
	guide.visible = true
	body.process_mode = Node.PROCESS_MODE_INHERIT
	body.visible = true
	body.busy = 0.
	put(at,yaw,pose)
	body.camera.make_current()

func put(at: Vector3,yaw: float,pose := HareBody.Pose.STAND) -> void:
	body.act = HareBody.Act.WALK
	body.place(at,deg_to_rad(yaw))
	body.set_pose(pose)
	if pose==HareBody.Pose.LIE:
		body.lay_out(Vector3(sin(body.look.x),0,cos(body.look.x)))

## 카메라 자리. 다음 shot 까지 그대로이고, to_eye 를 주면 seconds 동안 천천히 옮겨 간다.
func shot(at: Vector3,look: Variant,fov := 45.,seconds := 0.,to_eye := Vector3.INF) -> void:
	shot_now = {"at":at,"look":look,"fov":fov,"from":clock,"long":seconds,"to":to_eye}
	frame()

func frame() -> void:
	if shot_now.is_empty():
		return
	var at: Vector3 = shot_now.at
	if shot_now.to!=Vector3.INF:
		at = at.lerp(shot_now.to,smoothstep(0.,1.,(clock-shot_now.from)/maxf(.1,shot_now.long)))
	var look: Vector3 = shot_now.look.call() if shot_now.look is Callable else shot_now.look
	var drift := Vector3.ZERO if shot_now.has("still") else Vector3(sin(clock*1.3),sin(clock*1.07+2.),0)*.004
	eye.look_at_from_position(at+drift,look)
	eye.fov = shot_now.fov

## 두 사람이 마주 볼 때, 듣는 쪽 어깨 너머에서 말하는 쪽을 본다.
func over_shoulder(speaker: HareTaleMate,listener: HareTaleMate,side := 1.,fov := 38.) -> void:
	var a := speaker.eyes()
	var b := listener.eyes()
	var way := (a-b)*Vector3(1,0,1)
	way = way.normalized()
	shot(b-way*.75+way.cross(Vector3.UP)*side*.48+Vector3.UP*.12,a-Vector3.UP*.08,fov)

## 다른 스레드가 만든 장면을 트는 동안 이쪽을 숨기고 멈춘다.
func aside(on: bool) -> void:
	visible = not on
	# 어둡게 덮어 둔 막까지 치워야 끼워 넣은 장면이 보인다.
	(curtain.get_parent() as CanvasLayer).visible = not on
	resort.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	for one in resort.find_children("*","WorldEnvironment",false,false):
		one.environment = null if on else resort.air
	for one: Light3D in find_children("*","Light3D",true,false):
		if on:
			one.set_meta("was",one.visible)
			one.visible = false
		else:
			one.visible = one.get_meta("was",true)

# --- 놀이 ---

func flat(a: Vector3,b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

## 그 자리에 닿을 때까지 기다린다. 건너뛰면 그 자리로 옮긴다.
func reach(at: Vector3,r := 1.4,seen := true,high := 1.6,pose := HareBody.Pose.STAND) -> void:
	if seen:
		beacon = at
	while not leap and (flat(body.global_position,at)>r or absf(body.global_position.y-at.y)>high):
		await get_tree().process_frame
	if leap:
		leap = false
		if flat(body.global_position,at)>r or absf(body.global_position.y-at.y)>high:
			await dark(.3)
			put(at+Vector3.UP*.05,rad_to_deg(body.look.x),pose)
			await bright(.3)
	beacon = Vector3.INF

## 가까이 가서 E 를 누를 때까지 기다린다. 자리가 INF 면 어디서든 누를 수 있다. 벽 너머의 것은 뜨지 않는다.
func press(at: Vector3,text: String,r := 1.5,seen := true) -> void:
	if seen and at.is_finite():
		beacon = at
	var done := [false]
	while not done[0] and not leap:
		var near := not at.is_finite() or not HareStoryReach.pick(body,[{"at":at,"far":r+.4,"wide":50.,"slack":.6}]).is_empty()
		guide.hint = "E  "+text if near else ""
		offer = (func() -> void: done[0] = true) if near else Callable()
		await get_tree().process_frame
	leap = false
	guide.hint = ""
	offer = Callable()
	beacon = Vector3.INF

## 만질 수 있는 것 여럿. 줄: {"at","text","do": 누르면 부를 것(await 해도 된다),"far","when": 지금 되는가}. 하던 일이 끝날 때까지 되풀이해서 부른다.
func touch(rows: Array) -> void:
	if touching:
		return
	var open := rows.filter(func(row: Dictionary) -> bool: return not row.has("when") or row.when.call())
	var one := HareStoryReach.pick(body,open)
	guide.hint = "E  "+str(one.text) if not one.is_empty() else ""
	offer = Callable() if one.is_empty() else (func() -> void: use_it(one))

func use_it(one: Dictionary) -> void:
	touching = true
	guide.hint = ""
	offer = Callable()
	await one.do.call()
	touching = false

## 아이가 앞서 가며 기다려 준다. 멀어지면 멈춰서 돌아본다.
func lead(one: HareTaleMate,points: Array,calls: Array) -> void:
	var said := 0
	var quiet := 0.
	for p: Vector3 in points:
		one.go([p],true)
		while clock<one.arrive and not leap:
			await get_tree().process_frame
		one.turn_to(body.global_position)
		while not leap and (flat(body.global_position,p)>4.2 or absf(body.global_position.y-p.y)>2.5):
			beacon = p+Vector3.UP
			quiet += get_process_delta_time()
			if quiet>5. and not calls.is_empty():
				quiet = 0.
				murmur(one,calls[said%calls.size()])
				said += 1
			await get_tree().process_frame
	if leap:
		leap = false
		await dark(.3)
		one.stand(points[-1])
		put(points[-1]+Vector3(.9,.05,.0),0.)
		await bright(.3)
	beacon = Vector3.INF

# --- 물건 ---

## 그 대목 동안 깔아 두는 소리
func bed(name_: String,at: Vector3,db := 0.,unit := 6.) -> AudioStreamPlayer3D:
	var voice := HareStoryBank.loop(self,name_,at,db,unit)
	things.append(voice)
	return voice

## 손에 들린 물건. 손을 따라다닌다.
func carry_in_hand(one: HareTaleMate,what: Node3D) -> void:
	add_child(what)
	things.append(what)
	cups.append([what,one])

## 거친 상자 하나. 떨어진 양말, 휴대폰 같은 작은 것에 쓴다.
func thing(at: Vector3,size: Vector3,tint: Color,yaw := 0.,shine := 0.) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	var form := BoxMesh.new()
	form.size = size
	made.mesh = form
	var paint := StandardMaterial3D.new()
	paint.albedo_color = tint
	paint.roughness = .8
	if shine>0.:
		paint.emission_enabled = true
		paint.emission = tint
		paint.emission_energy_multiplier = shine
	made.material_override = paint
	made.position = at
	made.rotation_degrees.y = yaw
	add_child(made)
	things.append(made)
	return made

func ball(at: Vector3,tint: Color) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	var form := SphereMesh.new()
	form.radius = .04
	form.height = .08
	form.radial_segments = 12
	form.rings = 6
	made.mesh = form
	var paint := StandardMaterial3D.new()
	paint.albedo_color = tint
	paint.emission_enabled = true
	paint.emission = tint
	paint.emission_energy_multiplier = .35
	made.material_override = paint
	made.position = at
	add_child(made)
	things.append(made)
	return made

## 휴대폰 벨. 두 음이 번갈아 떨린다.
func ring() -> AudioStreamPlayer:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(rate*2*2)
	for i in rate*2:
		var t := i/float(rate)
		var on := t<1. and fposmod(t,.5)<.4
		var v := sin(TAU*(880. if fposmod(t*14.,1.)<.5 else 1100.)*t)*.3 if on else 0.
		data.encode_s16(i*2,int(v*32000.))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = rate
	wave.data = data
	wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wave.loop_end = rate*2
	var voice := AudioStreamPlayer.new()
	voice.stream = wave
	voice.volume_db = -16.
	add_child(voice)
	voice.play()
	return voice

## 현관 위에 건 환영 글
func words_over_door() -> void:
	var made := Label3D.new()
	made.font = HareFonts.of(HareFonts.MINCHO)
	made.text = "歓迎　優秀社員　ご家族様"
	made.font_size = 64
	made.pixel_size = .006
	made.modulate = Color(.96,.9,.7)
	made.outline_modulate = Color(.35,.05,.05)
	made.outline_size = 24
	made.position = Vector3(0,2.85,-24.12)
	made.rotation_degrees.y = 180.
	add_child(made)
	things.append(made)
