class_name HareEndFlee extends HareDaily
## 끝 하나: 혼자 차를 타고 달아난다. 밤길과 터널, 빈집, 다시 월요일. 회사와 집은 일상 부분의 자리를 그대로 쓴다.
## 전화를 받거나 차를 돌리면 finished("back") 으로 리조트에 돌아간다.
##     godot --path game res://story/flow/Story.tscn -- --end flee
signal left(how: String)
const TOP := 13.5
const START := 604.
## 돌아가는 길이라 가는 길과 반대쪽 차로다.
const LANE := 1.5
## 전화가 오는 자리. 둘째 전화는 터널에 들어가면 끊긴다.
const RINGS := [[572.,512.],[462.,402.]]
const MAIL := 336.
const OUT := 146.
var road: HareStoryRoad
var ride: HareStoryCar
var driver: HareStoryActing
var eye := Camera3D.new()
var phone_light := OmniLight3D.new()
var phone_face: MeshInstance3D
var beam := SpotLight3D.new()
var driving := false
var s := START
var speed := 0.
var turning := 0.
var turn := Vector2.ZERO
var buzz: AudioStreamPlayer
var engine_: AudioStreamPlayer
var hurry := false

func run() -> void:
	var how := await drive()
	if how=="back":
		finished.emit("back")
		return
	await empty_home()
	await again_monday()
	goal = ""
	finished.emit()

func skip() -> void:
	if driving:
		hurry = true
	else:
		super()

# --- 밤길 ---

func set_road() -> void:
	road = HareStoryRoad.new()
	road.sky = false
	add_child(road)
	# 등은 세운 자리를 세계 좌표로 잡으니 다 지은 뒤에 내린다.
	road.position.y = -200.
	ride = HareStoryCar.new()
	add_child(ride)
	ride.furnish()
	ride.room.belt()
	ride.wreck()
	var me := HareStoryPerson.make("father")
	ride.add_child(me)
	me.visage.visible = false
	driver = HareStoryActing.new(me)
	driver.clips = [[-1.,"Driving_Loop",0.,.25,.1]]
	driver.path = [[0.,Vector3(.37,-.01,-.15),180.]]
	for one: Array in [["l",-1.],["r",1.]]:
		driver.hold[one[0]] = [[-1.,1e9,.01,func(_t: float) -> Vector3:
			var g := ride.room.grip_at(one[1]*1.25-bend_now())
			return g.origin+g.basis*Vector3(one[1]*.035,-.045,.075)]]
		driver.grip[one[0]] = [[0.,.85]]
	eye.near = .06
	eye.far = 260.
	eye.fov = 66.
	ride.add_child(eye)
	eye.position = Vector3(.37,1.14,-.08)
	beam.light_color = Color(1.,.93,.80)
	beam.light_energy = 13.
	beam.spot_range = 60.
	beam.spot_angle = 36.
	beam.spot_attenuation = .8
	beam.shadow_enabled = true
	ride.add_child(beam)
	beam.position = Vector3(.6,.68,-2.3)
	beam.look_at_from_position(ride.global_transform*Vector3(.6,.68,-2.3),ride.global_transform*Vector3(.5,-.6,-30.))
	# 옆자리에 던져 둔 휴대폰, 뒷자리에 아이 모자와 덤프트럭
	phone_face = sets.glow(Transform3D.IDENTITY,Vector2(.075,.14),Color(.62,.80,1.),0.)
	phone_face.reparent(ride,false)
	phone_face.transform = Transform3D(Basis(Vector3.UP,PI+.3)*Basis(Vector3.RIGHT,-PI*.38),Vector3(-.30,.60,-.22))
	phone_light.light_color = Color(.62,.80,1.)
	phone_light.omni_range = 1.6
	phone_light.light_energy = 0.
	ride.add_child(phone_light)
	phone_light.position = Vector3(-.28,.85,-.3)
	for row: Array in [[Vector3(-.3,.60,.75),Vector3(.2,.07,.2),Color(.85,.70,.12)],[Vector3(-.3,.59,.62),Vector3(.18,.02,.1),Color(.85,.70,.12)],[Vector3(.0,.60,.72),Vector3(.12,.1,.2),Color(.8,.2,.12)]]:
		var piece := MeshInstance3D.new()
		var form := BoxMesh.new()
		form.size = row[1]
		piece.mesh = form
		piece.material_override = HareResortKit.paint(row[2])
		ride.add_child(piece)
		piece.position = row[0]

func bend_now() -> float:
	return -HareStoryActing.curve(HareStoryRoad.BENDS,s)*22.+.02*sin(clock*1.9)

func seat() -> void:
	var here := road.place(s)
	here.origin = road.spot(s,LANE,.02+.005*sin(s*.9))
	here.basis = here.basis*Basis(Vector3.UP,PI+turning)
	ride.global_transform = road.global_transform*here

func _input(event: InputEvent) -> void:
	if driving and event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		turn.x = clampf(turn.x-event.relative.x*.0022,-2.5,2.5)
		turn.y = clampf(turn.y-event.relative.y*.0022,-.8,.5)

func _process(dt: float) -> void:
	super(dt)
	if not driving:
		return
	seat()
	road.tend(s,0.,60.)
	driver.pose(clock)
	var deep := s>HareStoryRoad.MOUTH.x-8. and s<HareStoryRoad.MOUTH.y
	ride.lights(6.,1.4 if speed<1. else .9,0.)
	ride.room.steer(bend_now()+turning*2.)
	ride.room.dials(speed*3.6,1.)
	eye.rotation = Vector3(turn.y,turn.x,.0015*sin(clock*9.)*speed/TOP)
	eye.position.y = 1.14+.002*sin(clock*13.)*speed/TOP
	engine_.volume_db = lerpf(-24.,-9.,speed/TOP)
	engine_.pitch_scale = lerpf(.7,1.,speed/TOP)
	air.ambient_light_energy = lerpf(air.ambient_light_energy,.10 if deep else .16,dt*2.)

func ring(on: bool) -> void:
	phone_light.light_energy = .0
	(phone_face.material_override as StandardMaterial3D).emission_energy_multiplier = 1.6 if on else .0
	if on and not buzz:
		buzz = AudioStreamPlayer.new()
		buzz.stream = tone()
		buzz.volume_db = -13.
		add_child(buzz)
		buzz.play()
	elif not on and buzz:
		buzz.queue_free()
		buzz = null

## 휴대폰 벨과 떠는 소리
static func tone() -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(rate*3*2)
	for i in rate*3:
		var t := i/float(rate)
		var on := t<1.6
		var v := 0.
		if on:
			v = sin(TAU*(880. if fposmod(t*12.,1.)<.5 else 1108.)*t)*.22+signf(sin(TAU*150.*t))*.05
		data.encode_s16(i*2,int(v*32000.))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = rate
	wave.data = data
	wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wave.loop_end = rate*3
	return wave

func hum() -> void:
	engine_ = AudioStreamPlayer.new()
	engine_.stream = AudioStreamOggVorbis.load_from_file(ProjectSettings.globalize_path("res://story/scenes/family/sound/ride.ogg"))
	engine_.volume_db = -20.
	add_child(engine_)
	engine_.finished.connect(engine_.play)
	engine_.play()

func drive() -> String:
	set_road()
	hum()
	hide_all()
	air.background_color = Color(.012,.014,.024)
	air.fog_enabled = true
	air.fog_light_color = Color(.02,.022,.03)
	air.fog_density = .012
	air.ambient_light_color = Color(.55,.66,1.)
	place_air.place("none")
	body.process_mode = Node.PROCESS_MODE_DISABLED
	body.visible = false
	guide.lines.visible = false
	driving = true
	seat()
	eye.make_current()
	await tell.light(.8)
	goal = "집으로 간다"
	why = "나까지 잡히면 다 끝이다"
	var heard := 0
	var told := false
	var mail := false
	var back_for := 0.
	var far := 0.
	while s>OUT:
		var dt := get_process_delta_time()
		if hurry:
			hurry = false
			s = maxf(OUT,s-150.)
		var go := Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP) or Input.get_joy_axis(0,JOY_AXIS_LEFT_Y)<-.3
		var stop := Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN) or Input.get_joy_axis(0,JOY_AXIS_LEFT_Y)>.3
		speed = move_toward(speed,TOP if go else 0.,dt*(4. if go else (9. if stop else 2.6)))
		s -= speed*dt
		far += speed*dt
		var open := s>HareStoryRoad.MOUTH.y+4.
		back_for = back_for+dt if stop and speed<.2 and open else 0.
		guide.hint = "W  달리기" if far<6. and not go else ("S 를 누르고 있으면 차를 돌린다" if speed<.4 and open and not go else "")
		if back_for>.9:
			return await turn_back()
		# 전화
		var on := false
		for row: Array in RINGS:
			on = on or (s<row[0] and s>row[1])
		if on!=(buzz!=null):
			ring(on)
			if on:
				heard += 1
				tell.say("아내.",1.6,"휴대폰")
			elif heard==2:
				tell.say("통화권 이탈.",1.8,"휴대폰")
		if on:
			phone_light.light_energy = .5+.25*sin(clock*24.)
			guide.hint = "E  전화 받기"
			if Input.is_physical_key_pressed(KEY_E) or Input.is_joy_button_pressed(0,JOY_BUTTON_X):
				return await pick_up()
		if s<HareStoryRoad.PARK.x+14. and not told:
			told = true
			tell.say("…거기다.",1.6)
		if s<MAIL and not mail:
			mail = true
			voice_mail()
		await get_tree().process_frame
	await tell.quiet()
	await tell.dark(1.)
	end_drive()
	return ""

func end_drive() -> void:
	ring(false)
	driving = false
	goal = ""
	why = ""
	guide.hint = ""
	guide.lines.visible = true
	engine_.queue_free()
	road.queue_free()
	ride.queue_free()
	body.process_mode = Node.PROCESS_MODE_INHERIT
	body.visible = true
	body.camera.make_current()
	air.background_color = Color(.02,.02,.025)
	air.fog_enabled = false

## 터널 안. 아까 못 받은 전화가 남긴 말이 저절로 나온다.
func voice_mail() -> void:
	(phone_face.material_override as StandardMaterial3D).emission_energy_multiplier = 1.
	phone_light.light_energy = .35
	tell.say("음성 메시지가 한 건 있습니다.",2.2,"휴대폰")
	tell.say("여보, 하루 목소리 들려. 바로 앞이야. 들어 봐.",3.2,"아내")
	await tell.quiet()
	for i in 2:
		if not driving:
			return
		HareStoryBank.play(self,"papa_tape",-2.)
		tell.say("아빠.",1.6,"아들")
		await wait(2.7)
	if driving:
		tell.say("들었지? 나 먼저 들어갈게. 빨리 와.",2.8,"아내")

func pick_up() -> String:
	ring(false)
	guide.hint = ""
	tell.say("여보, 어디야? 하루 목소리 들려. 바로 앞에서.",3.,"아내")
	tell.say("…지금 가.",1.6,"나")
	return await turn_back()

func turn_back() -> String:
	goal = ""
	why = ""
	guide.hint = ""
	speed = 0.
	var move := create_tween()
	move.tween_property(self,"turning",PI,2.6).set_trans(Tween.TRANS_SINE)
	await move.finished
	await tell.quiet()
	await tell.dark(.6)
	end_drive()
	return "back"

# --- 빈집 ---

func empty_home() -> void:
	place_air.place("room")
	enter(Vector3(46.2,0,5.),PI/2,.13,Color(.5,.6,.9))
	car.position = sets.spots.home_car
	sets.front_doors.home.rotation.y = -PI/2
	sets.son_door.rotation.y = 0.
	await wait(.8)
	await tell.light(1.)
	await wait(.6)
	sound("sfx/wood_open.ogg",sets.spots.home_door,-10.)
	tell.say("다녀왔어.",1.6,"나")
	await tell.quiet()
	await wait(1.8)
	note("shoes",Vector3(47.,.1,4.8),"보기","아내 운동화와 아이 신발이 그대로 있다. 여벌이다.")
	note("tv",Vector3(45.95,.9,8.4),"보기","꺼진 화면에 나 혼자 비친다.")
	paper("drawing",sets.spots.drawing,"그림 보기","아들의 그림","크레용으로 그린 세 식구.\n\n아빠만 테두리 밖에 있다.","note")
	await step("아이 방을 들여다본다",sets.spots.son_door,"문 열기",1.7,"집에 와 있을지도 모른다")
	sound("sfx/wood_open.ogg",sets.spots.son_door,-6.)
	ease_to(sets.son_door,"rotation:y",1.35,1.1)
	await wait(1.2)
	await step("침대로 간다",sets.spots.bed,"이불 만지기",1.8)
	HareStoryBank.play(self,"cloth_soft",0.,sets.spots.bed)
	tell.say("차갑다.",1.6)
	await tell.quiet()
	await wait(1.)
	# 서재 쪽에서 집 전화가 울리고, 받기 전에 저절로 녹음으로 넘어간다.
	var bell_ := HareStoryBank.loop(self,"alarm",sets.spots.pc,2.,5.)
	await reach("전화가 울린다",Vector3(41.2,0,3.2),1.5,"경찰일지도 모른다")
	bell_.queue_free()
	talking = true
	sound("sfx/switch.wav",sets.spots.pc,-6.)
	await gaze(sets.spots.pc,.9)
	tell.say("리조트입니다. 퇴실 처리해 드렸습니다. 세 분 모두요.",3.6,"자동 응답기")
	tell.say("짐은 저희가 잘 보관하겠습니다. 편히 쉬세요.",3.2,"자동 응답기")
	await tell.quiet()
	await wait(1.6)
	talking = false
	await tell.dark(1.2)

# --- 한 달 뒤 월요일. 내가 과장이다. ---

func again_monday() -> void:
	hide_all()
	extras.clear()
	place_air.place("office")
	enter(sets.spots.lift_in,-PI/2,.40)
	car.position = Vector3(0,-40,45)
	cast("부장","bucho",sets.spots.bucho,-90.,"Idle_Loop")
	cast("동료","clerk",sets.spots.clerk,180.,"Sitting_Idle_Loop",1.12)
	# 새로 온 사원은 한 달 전의 나와 똑같이 생겼다.
	cast("신입","husband",Vector3(5.1,0,5.5),0.,"Idle_Loop")
	people["신입"].person.visible = true
	var plate := sets.words("課長",Transform3D(Basis(Vector3.UP,PI/2)*Basis(Vector3.RIGHT,-.3),sets.spots.kacho_desk+Vector3(.32,-.02,.0)),.10,Color(.95,.93,.85))
	lift_doors(0,false)
	await wait(1.2)
	await tell.light(.8)
	when("월요일")
	ding(Vector3(-2.4,2.1,9.6))
	lift_doors(0,true)
	await reach("사무실로 간다",Vector3(1.65,0,8.),1.1,"오늘은 늦으면 안 된다")
	await talk("부장",[["부장","과장! 축하해!"],["부장","전 과장은 리조트로 갔어. 가족도 없는데 말이야."]])
	await applause()
	await step("내 자리에 앉는다",sets.spots.kacho_desk,"앉기",2.)
	sound("sfx/wood_open.ogg",sets.spots.kacho_desk,-14.)
	talking = true
	body.place(sets.spots.kacho+Vector3(.12,.03,0),-PI/2)
	body.stand_as_fits(HareBody.Pose.CROUCH)
	guide.lines.visible = false
	people["신입"].eye = 1.5
	await wait(1.2)
	turn_to("신입",sets.spots.kacho)
	await march("신입",[Vector3(3.5,0,5.35)],1.1)
	turn_to("신입",sets.spots.kacho,.3)
	talking = false
	await talk("신입",[["신입","과장님. 저… 계약이 됐습니다. 3년 치로요."],["신입","저는 아무 말도 안 했는데요."]])
	talking = true
	await wait(1.)
	talking = false
	await talk("신입",[["나","소매에 뭐 묻었네요."],["신입","…네? 아. 넘어져서요."],["나","흙은 소금으로 문지르면 져요."],["나","가족 있어요?"],["신입","아내하고, 딸이요. 일곱 살입니다."]])
	talking = true
	HareStoryBank.play(self,"cloth",0.,sets.spots.kacho_desk)
	await tell.read_sheet("휴가 신청서","이름:\n기간: 금요일 ~ 일요일\n가는 곳: 우리 회사 리조트\n함께 가는 사람: 아내, 딸(7살)\n신청: 본인이 아니라 과장이 대신 냄\n\n돌아온 날:\n","paper")
	talking = false
	await talk("신입",[["나","휴가 다녀와요. 가족하고."]])
	talking = true
	place_air.hush(.05)
	await wait(2.2)
	await tell.dark(.02)
	plate.queue_free()
	await wait(1.)
	talking = false
