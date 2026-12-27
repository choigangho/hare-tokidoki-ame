class_name HareResortLost extends RefCounted
## 산에서 돌아온 뒤. 아이가 없어졌고, 직원은 찾는 척만 하고, 놀이방 안쪽에서 통로를 찾은 사이 아내도 사라진다.
var t: HareResortTale
var car: HareStoryCar
const HALL := HareResort.KIDS
const DESK := Vector3(-11.7,0,-16.4)
## 놀이방에 떨어진 것: 자리, 그때의 할 일, 다가갔을 때 하는 말. 낮에 숨바꼭질하던 길을 그대로 되짚는다.
const CRUMBS := [
	[Vector3(-6.3,1.23,5.2),"아들이 처음 숨었던 자리를 본다  (C 웅크리기 · Z 엎드리기)","아들 양말이다. 한 짝."],
	[Vector3(-4.2,2.43,3.2),"두 번째로 숨었던 자리로 올라간다","공이 여기까지 올라와 있다."],
	[Vector3(-.8,2.43,.72),"두 번째로 숨었던 자리를 본다","나머지 한 짝."],
	[Vector3(-6.5,2.43,.8),"‘맨 밑에 구석 있잖아. 저 안에 길 또 있어.’","로비에 있던 사탕 껍질. 세 개나 먹었네."],
	[Vector3(-3.,.03,1.8),"맨 밑으로 내려간다","또 공. 볼풀은 저 반대쪽인데."],
]

func _init(tale: HareResortTale) -> void:
	t = tale

func beats() -> Array:
	return [["돌아옴",come_back],["실랑이",quarrel],["사장",boss],["CCTV",tape],["놀이방",search],["통로",tunnel],["아내",she_too],["경찰",police],["방",wait_room],["경찰 놀이",at_play],["지하",basement]]

func park(at: Vector3,yaw: float) -> void:
	if not car:
		car = HareStoryCar.new()
		t.add_child(car)
		car.solid()
	car.position = at
	car.rotation_degrees.y = yaw

func desk_people() -> Array:
	var a := t.mate("staff").stand(Vector3(-13.5,0,-16.4),90.)
	var b := t.mate("staff","keeper").stand(Vector3(-13.5,0,-18.2),80.)
	var c := t.mate("mother").stand(Vector3(-11.6,0,-15.4),-110.)
	return [a,b,c]

func come_back() -> void:
	t.clear()
	t.film()
	t.resort.hour(.42)
	park(Vector3(-22,0,-28.),-90.)
	t.shot(Vector3(5.5,1.1,-30.5),Vector3(-6,1.,-27.5),50.)
	t.bright(.4)
	var start := t.clock
	while t.clock-start<1.5 and not t.skipping:
		var k := (t.clock-start)/1.5
		car.position.x = lerpf(-22.,.4,1.-(1.-k)*(1.-k))
		car.rotation_degrees.y = -90.+smoothstep(.55,1.,k)*32.
		await t.get_tree().process_frame
	park(Vector3(.4,0,-28.),-58.)
	await t.after(.5)
	desk_people()
	t.play_from(Vector3(1.2,.05,-26.4),180.)
	t.goal = "아내에게 간다"
	t.murmur(HareResortTale.HER,"여보! 여기!")
	await t.reach(DESK,3.4)

func quarrel() -> void:
	t.clear()
	t.film()
	t.resort.hour(.42)
	park(Vector3(.4,0,-28.),-58.)
	var p := desk_people()
	var me := t.mate("father").stand(Vector3(-10.6,0,-16.3),-70.)
	var her: HareTaleMate = p[2]
	me.watch(her.eyes)
	her.watch(me.eyes)
	her.turn_to(me.at())
	t.bright(.2)
	t.over_shoulder(her,me)
	await t.say(her,"애가 없어졌어. 놀이방에 들어갔는데 안 나와.")
	t.over_shoulder(me,her,-1.)
	await t.say(me,"언제부터?")
	t.over_shoulder(her,me)
	await t.say(her,"물 뽑으러 잠깐, 진짜 잠깐 갔다 왔는데…")
	her.watch(p[0].eyes)
	me.watch(p[0].eyes)
	me.turn_to(p[0].at())
	t.shot(Vector3(-10.4,1.55,-17.5),Vector3(-13.5,1.35,-16.6),44.)
	await t.say(p[0],"걱정하지 마십시오. 저희가 전부 찾아봤습니다.")
	await t.say(me,"어디를요?")
	await t.say(p[0],"전부요.")
	# 찾는 시늉 세 가지
	p[1].stand(Vector3(2.35,0,-19.75),180.,"Idle_Loop")
	p[1].acting.bend = {"spine_01":[[0.,Vector3(48,0,0)]],"neck_01":[[0.,Vector3(24,0,0)]]}
	t.shot(Vector3(4.4,1.25,-18.2),Vector3(2.35,.75,-20.1),44.)
	await t.after(.7)
	await t.say(p[1],"우산꽂이에는 안 계십니다.")
	p[1].acting.bend = {}
	p[1].stand(Vector3(-4.4,.0,-8.6),0.,"Fixing_Kneeling")
	t.shot(Vector3(-2.6,.9,-8.9),Vector3(-4.4,.6,-8.),46.)
	await t.after(.5)
	await t.say(p[1],"방석 밑에도 없습니다.")
	p[0].stand(Vector3(-13.4,0,-14.75),-90.,"Interact")
	t.shot(Vector3(-11.9,1.7,-13.7),Vector3(-13.7,1.5,-14.9),44.)
	await t.after(.6)
	await t.say(p[0],"열쇠함에도 없고요.")
	p[0].stand(Vector3(-13.5,0,-16.4),90.)
	p[1].stand(Vector3(-13.5,0,-18.2),80.)
	p[0].watch(me.eyes)
	t.over_shoulder(me,p[0],-1.)
	await t.say(me,"CCTV를 보여 주세요.")
	t.over_shoulder(p[0],me)
	await t.say(p[0],"규정상 어렵습니다.")
	t.over_shoulder(me,p[0],-1.)
	var pick := await t.ask("",["경찰을 부르겠습니다","당장 보여 달라고!"])
	await t.say(me,"그럼 경찰을 부르겠습니다." if pick==0 else "애가 없어졌다고! 당장 보여 달라고!")
	t.over_shoulder(p[0],me)
	p[0].watch(p[1].eyes)
	await t.say(p[0],"손님, 다른 손님들께서 놀라십니다.")
	await t.say(me,"다른 손님이 어디 있어요!")

func boss() -> void:
	t.clear()
	t.film()
	t.resort.hour(.42)
	const SCENE := "res://story/scenes/boss/Boss.tscn"
	if ResourceLoader.exists(SCENE):
		await t.dark(.2)
		var show_: Node = load(SCENE).instantiate()
		t.aside(true)
		t.add_sibling(show_)
		await show_.finished
		show_.queue_free()
		t.aside(false)
		t.eye.make_current()
		return
	var p := desk_people()
	var me := t.mate("father").stand(Vector3(-10.6,0,-16.3),-70.)
	var he := t.mate("boss").stand(Vector3(-6.4,0,-17.4),-80.)
	he.go([Vector3(-9.2,0,-17.2)],false,-60.)
	me.turn_to(Vector3(-8.6,0,-17.3))
	me.watch(he.eyes)
	he.watch(me.eyes)
	p[2].watch(he.eyes)
	t.shot(Vector3(-11.4,1.5,-15.),Vector3(-8.6,1.35,-17.4),44.)
	t.bright(.2)
	await t.after(1.6)
	await t.say(he,"보여 드리세요.")
	await t.say(p[0],"네, 사장님.")
	me.turn_to(he.at())
	t.over_shoulder(he,me)
	await t.say(he,"아이는 금방 나올 겁니다. 다들 그러니까요.")
	t.shot(Vector3(-9.4,.5,-15.6),Vector3(-10.6,.05,-16.3),40.)
	await t.after(1.1)
	t.over_shoulder(he,me)
	await t.say(he,"구두에 흙이. 산 쪽으로 갔다 오셨나 봐요.")
	await t.after(.8)

# --- 감시 카메라. A·D 로 돌려 본다. ---

const CAM := Vector3(12.3,HareResort.KIDS+2.72,-5.75)

func tape() -> void:
	t.clear()
	t.resort.hour(.42)
	var p := desk_people()
	p[0].stand(Vector3(-18.2,0,-9.2),-120.)
	p[1].hide()
	p[2].stand(Vector3(-16.6,0,-9.6),-90.)
	t.play_from(Vector3(-16.9,.05,-12.9),180.)
	t.goal = "CCTV 화면을 본다"
	t.bright(.5)
	await t.press(Vector3(-18.7,1.2,-11.),"화면 보기",1.7)
	t.film()
	await t.dark(.2)
	t.resort.playroom.visible = true
	t.resort.hour(1.)
	t.shot(CAM,Vector3(1.6,HALL+.4,-6.9),62.)
	t.shot_now.still = true
	var layer := CanvasLayer.new()
	layer.layer = 0
	t.add_child(layer)
	var sheet := ColorRect.new()
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://story/resort/tale/tape.gdshader")
	sheet.material = paint
	layer.add_child(sheet)
	var stamp := Label.new()
	stamp.add_theme_font_override("font",HareFonts.of(HareFonts.GOTHIC))
	stamp.add_theme_font_size_override("font_size",26)
	stamp.position = Vector2(40,76)
	layer.add_child(stamp)
	t.guide.visible = true
	t.guide.lines.visible = false
	await t.bright(.2)
	var minute := 0.
	var found := false
	var end := false
	var held := false
	t.goal = "아들이 놀이방에 들어간 때를 찾는다"
	t.leap = false
	while not end:
		var way := float(Input.is_physical_key_pressed(KEY_D) or Input.is_joy_button_pressed(0,JOY_BUTTON_DPAD_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_joy_button_pressed(0,JOY_BUTTON_DPAD_LEFT))
		var dt := t.get_process_delta_time()
		# 사람이 지나가는 때에는 천천히 돌아간다.
		var slow := 1. if minute>6.2 and minute<8. or minute>51.6 and minute<53. else 5.
		minute = clampf(minute+way*dt*slow,0.,70.)
		paint.set_shader_parameter("rush",absf(way)*slow*.2+.02)
		stamp.text = "CAM 2   14:%02d:%02d" % [int(minute),int(fposmod(minute,1.)*60.)] if minute<60. else "CAM 2   15:%02d:%02d" % [int(minute)-60,int(fposmod(minute,1.)*60.)]
		play_tape(minute)
		t.guide.hint = "A  되감기   D  빨리 감기   E  여기다" if not found else "A  되감기   D  빨리 감기"
		var down := Input.is_physical_key_pressed(KEY_E) or Input.is_joy_button_pressed(0,JOY_BUTTON_X)
		var over := t.leap or t.skipping
		t.leap = false
		t.skipping = false
		if over and found:
			minute = 70.
		elif over:
			minute = 7.1
		if (down and not held or over) and not found:
			if minute>6.5 and minute<8.3:
				found = true
				t.murmur(HareResortTale.THINK,"14시 7분. 들어갔다. 그럼 언제 나왔지?")
				t.goal = "아들이 나온 때를 찾는다"
			else:
				t.murmur(HareResortTale.THINK,"여기는 아니다.")
		held = down
		if found and minute>=69.9:
			end = true
		await t.get_tree().process_frame
	t.goal = ""
	t.guide.hint = ""
	t.guide.visible = false
	await t.say(HareResortTale.THINK,"끝까지 안 나왔어.")
	await t.dark(.2)
	layer.queue_free()
	t.resort.hour(.42)
	p = desk_people()
	p[0].stand(Vector3(-18.2,0,-9.4),-160.)
	p[1].hide()
	p[2].stand(Vector3(-16.9,0,-9.8),-120.)
	var me := t.mate("father").stand(Vector3(-18.1,0,-11.2),-30.)
	p[0].watch(me.eyes)
	me.watch(p[0].eyes)
	p[2].watch(p[0].eyes)
	t.over_shoulder(p[0],me)
	await t.bright(.2)
	await t.say(p[0],"그럼 안에 계시겠네요.")
	t.over_shoulder(me,p[0],-1.)
	await t.say(me,"찾아보셨다면서요.")
	t.over_shoulder(p[0],me)
	await t.say(p[0],"밖에서 불러 봤습니다.")
	await t.dark(.4)

func tape_pose(one: HareTaleMate,at: Vector3,yaw: float,clip: String,minute: float) -> void:
	one.who.visible = true
	one.acting.look = []
	one.acting.path = [[0.,at,yaw]]
	one.acting.clips = [[0.,clip,minute*60.,0.,0.]]

func play_tape(m: float) -> void:
	var boy := t.mate("child")
	var her := t.mate("mother")
	var he := t.mate("staff")
	boy.hide()
	he.hide()
	if m>6.6 and m<7.6:
		var k := (m-6.6)
		if k<.7:
			tape_pose(boy,Vector3(lerpf(11.4,3.6,k/.7),HALL,-6.8),-90.,"Jog_Fwd_Loop",m)
		else:
			tape_pose(boy,Vector3(3.6,HALL,lerpf(-6.8,-10.,(k-.7)/.3)),180.,"Jog_Fwd_Loop",m)
	if m<6.8:
		her.hide()
	elif m<7.7:
		tape_pose(her,Vector3(lerpf(11.6,4.9,(m-6.8)/.9),HALL,-6.2),-90.,"Walk_Loop",m)
	elif m<20.:
		tape_pose(her,Vector3(4.9,HALL,-6.8),180.,"Idle_Loop",m)
	elif m<20.7:
		tape_pose(her,Vector3(lerpf(4.9,-11.,(m-20.)/.7),HALL,-6.4),-90.,"Walk_Loop",m)
	elif m<22.:
		tape_pose(her,Vector3(-11.,HALL,-6.4),-90.,"Interact",m)
	elif m<22.7:
		tape_pose(her,Vector3(lerpf(-11.,4.9,(m-22.)/.7),HALL,-6.4),90.,"Walk_Loop",m)
	elif m<31.:
		tape_pose(her,Vector3(4.9,HALL,-6.8),180.,"Idle_Loop",m)
	elif m<40.:
		tape_pose(her,Vector3(3.6+sin(m*3.)*2.,HALL,-6.9),90. if cos(m*3.)>0. else -90.,"Jog_Fwd_Loop",m)
	else:
		her.hide()
	# 직원이 카메라 바로 밑에 와서 올려다보고 인사한다.
	if m>51.7 and m<52.9:
		tape_pose(he,Vector3(9.9,HALL,-6.4),75.,"Idle_Loop",m)
		he.acting.look = [[0.,INF,.01,func(_t: float) -> Vector3: return CAM]]
		if m>52.2 and m<52.6:
			he.acting.bend = {"spine_01":[[0.,Vector3(42,0,0)]]}
		else:
			he.acting.bend = {}

# --- 놀이방 뒤지기 ---

func drop_crumbs() -> void:
	for i in CRUMBS.size():
		var at: Vector3 = t.ROOM+CRUMBS[i][0]
		if i in [1,4]:
			t.ball(at+Vector3.UP*.02,Color(.95,.75,.1))
		elif i==3:
			for k in 3:
				t.thing(at+Vector3(k*.07-.07,0,(k%2)*.05),Vector3(.035,.008,.03),Color(.9,.25,.2),k*50.,.3)
		else:
			t.thing(at,Vector3(.06,.03,.15),Color(.92,.92,.95),35.,.35)

func search() -> void:
	t.clear()
	t.resort.hour(.42)
	t.mate("mother").stand(Vector3(5.6,HALL,-6.),190.,"Idle_Loop",true)
	t.mate("staff").stand(Vector3(6.8,HALL,-5.7),200.,"Idle_Loop",true)
	t.play_from(Vector3(4.6,HALL+.05,-6.8),20.)
	drop_crumbs()
	await t.bright(.5)
	await t.say("직원","어린이 전용입니다만.")
	t.resort.playroom.shine(false)
	await t.say("직원","그리고 여섯 시까지입니다.")
	await t.say(HareResortTale.ME,"불 켜 주세요.")
	await t.say("직원","규정상 어렵습니다.")
	light_on()
	for i in CRUMBS.size():
		t.goal = CRUMBS[i][1]
		await crumb(i)
	t.goal = "아이가 말한 구석을 찾는다"
	await t.reach(t.ROOM+Vector3(-6.6,0,1.9),.9,true,.7,HareBody.Pose.LIE)
	await t.say(HareResortTale.THINK,"통이 하나 더 있다. 이거였구나.",2.2)

# 첫 자리는 바로, 다음부터는 25초 헤매면 알려 준다.
func crumb(i: int) -> void:
	var at: Vector3 = t.ROOM+CRUMBS[i][0]
	var start := t.clock
	while not t.leap:
		var p := t.body.global_position
		if t.flat(p,at)<.95 and absf(p.y-at.y)<.7:
			break
		if t.clock-start>(12. if i==0 else 25.):
			t.beacon = at+Vector3.UP*.15
		await t.get_tree().process_frame
	t.beacon = Vector3.INF
	if t.leap:
		t.leap = false
		await t.dark(.3)
		t.put(at+Vector3.UP*.05,0.,HareBody.Pose.LIE)
		await t.bright(.3)
	t.murmur(HareResortTale.THINK,CRUMBS[i][2])

func light_on() -> void:
	for one: HarePhoneLight in t.resort.playroom.find_children("*","SpotLight3D",false,false).filter(func(n: Node) -> bool: return n is HarePhoneLight):
		one.on = true

func tunnel() -> void:
	t.clear()
	t.resort.hour(.42)
	if t.curtain.color.a>.5:
		t.play_from(t.ROOM+Vector3(-6.6,.05,1.4),0.,HareBody.Pose.LIE)
		t.bright(.4)
	t.resort.playroom.shine(false)
	t.goal = "통을 따라 들어간다  (Z 엎드리기 · L 휴대폰 불빛)"
	var ring_at: Vector3 = t.ROOM+HarePlayroom.DEEP_WAY[7]
	var lit := false
	while not t.leap and t.body.global_position.z>ring_at.z:
		if not lit and t.body.global_position.z<t.ROOM.z-1.2:
			lit = true
			light_on()
		await t.get_tree().process_frame
	t.leap = false
	await t.say(HareResortTale.THINK,"플라스틱이 아니다. 콘크리트야.")
	t.goal = "전화를 받는다"
	var bell := t.ring()
	await t.press(Vector3.INF,"전화 받기")
	bell.queue_free()
	t.goal = ""
	t.body.busy = 1e6
	await t.say(HareResortTale.HER,"여보, 어디야? 이 사람들이 자꾸 방에 가 있으래.")
	await t.say("직원","손님, 이쪽입니다.",1.6)
	await t.say(HareResortTale.HER,"아니, 안 간다고요. 남편 올 때까지…")
	await t.say(HareResortTale.HER,"왜 잡아요? 놔요. 놔! 여보!",2.4)
	await t.say("","(끊김)",1.4)
	t.body.busy = 0.
	await t.say(HareResortTale.ME,"여보?",1.4)
	t.goal = "로비로 돌아간다"
	await t.after(2.2)
	await t.dark(.6)

func she_too() -> void:
	t.clear()
	t.resort.hour(0.)
	var a := t.mate("staff").stand(Vector3(-13.5,0,-16.4),90.)
	var b := t.mate("staff","keeper").stand(Vector3(-13.5,0,-17.5),80.)
	var spot := Vector3(-8.4,.03,-13.4)
	t.thing(spot,Vector3(.075,.012,.15),Color(.75,.85,1.),25.,1.4)
	t.thing(spot+Vector3(.5,.03,.45),Vector3(.09,.06,.24),Color(.25,.17,.13),70.)
	t.play_from(Vector3(12.6,.05,-12.),90.)
	t.goal = "아내를 찾는다"
	t.bright(.6)
	t.murmur(HareResortTale.ME,"여보!")
	await t.press(spot,"줍기",1.4)
	t.film()
	var me := t.mate("father").stand(Vector3(-9.6,0,-15.),-120.)
	me.watch(a.eyes)
	a.watch(me.eyes)
	b.watch(a.eyes)
	t.shot(spot+Vector3(.9,.7,.7),spot+Vector3(.15,0,.1),40.)
	await t.say(HareResortTale.THINK,"아내 휴대폰. 신발도 한 짝.")
	me.go([Vector3(-11.4,0,-16.3)],true,-90.)
	t.shot(Vector3(-10.2,1.6,-14.6),Vector3(-13.,1.4,-16.8),46.)
	await t.after(1.)
	await t.say(me,"제 아내 어디 있습니까?")
	t.over_shoulder(a,me)
	await t.say(a,"어떤 분이요?")
	t.over_shoulder(me,a,-1.)
	await t.say(me,"방금까지 여기 있었잖아요! 전화로 다 들었어요!")
	t.shot(Vector3(-11.7,1.6,-16.9),Vector3(-13.5,1.5,-17.),40.,5.,Vector3(-12.2,1.58,-16.9))
	a.watch(b.eyes)
	await t.after(.9)
	b.watch(me.eyes)
	a.watch(me.eyes)
	await t.say(b,"아, 네. (웃음을 참으며) 찾아볼게요.",2.8)
	await t.say(a,"찾아볼게요.",1.7)
	t.over_shoulder(me,a,-1.)
	await t.say(me,"…경찰 부르겠습니다.")
	await t.dark(.5)

func police() -> void:
	t.clear()
	t.film()
	t.resort.hour(0.)
	await t.card("이십 분 뒤",1.6)
	var a := t.mate("staff").stand(Vector3(-13.5,0,-16.4),90.)
	var me := t.mate("father").stand(Vector3(-4.6,0,-16.),40.)
	var one := t.mate("officer").stand(Vector3(-.5,0,-22.2),0.)
	var two := t.mate("officer","partner").stand(Vector3(.6,0,-22.8),0.)
	a.watch(one.eyes)
	me.watch(one.eyes)
	one.watch(me.eyes)
	two.watch(me.eyes)
	t.shot(Vector3(-6.2,1.5,-14.8),Vector3(-1.4,1.4,-20.),46.)
	one.go([Vector3(-.6,0,-19.),Vector3(-3.6,0,-16.8)],false,-55.)
	two.go([Vector3(.5,0,-19.2),Vector3(-2.7,0,-15.9)],false,-85.)
	await t.bright(.5)
	await t.after(3.6)
	me.turn_to(one.at())
	t.over_shoulder(one,me)
	await t.say(one,"많이 놀라셨죠. 이제 괜찮습니다. 저희가 왔으니까요.")
	await t.say(one,"보신 걸 처음부터, 천천히 말씀해 주세요.")
	t.over_shoulder(me,one,-1.)
	var pick := await t.ask("",["놀이방 안에 통로가 있습니다","산에서 돌아와 보니"])
	if pick==0:
		await t.say(me,"놀이방 제일 안쪽에 통이 하나 더 있습니다. 들어가면 콘크리트로 바뀌어요.")
		t.over_shoulder(one,me)
		await t.say(one,"콘크리트. 네. 그건 언제 보셨습니까?")
		t.over_shoulder(me,one,-1.)
		await t.say(me,"산에서 전화를 받고 바로 돌아와서…")
	else:
		await t.say(me,"산에서 전화를 받고 돌아와 보니…")
	t.shot(me.eyes()+Vector3(.75,.02,-.35),me.eyes()-Vector3(0,.05,0),34.)
	t.over_shoulder(one,me)
	await t.say(one,"산이요?")
	t.over_shoulder(me,one,-1.,30.)
	await t.after(1.1)
	await t.say(me,"…산은 아니에요.")
	if pick==1:
		await t.say(me,"놀이방이요. 놀이방 안쪽에 통로가 있습니다.")
	t.over_shoulder(two,me)
	await t.say(two,"(적으며) 산은, 아니고.")
	t.over_shoulder(one,me)
	await t.say(one,"접수했습니다. 꼭 찾아 드리겠습니다.")
	await t.say(one,"방에서 기다려 주십시오. 저희가 놀이방부터 보겠습니다.")
	t.over_shoulder(me,one,-1.)
	await t.say(me,"감사합니다. 정말 감사합니다.")
	await t.dark(.6)

func wait_room() -> void:
	t.clear()
	t.resort.hour(0.)
	var y := 7.8
	t.play_from(Vector3(30.2,y+.05,-4.6),200.)
	var clock_ := Label3D.new()
	clock_.font = HareFonts.of(HareFonts.GOTHIC)
	clock_.font_size = 64
	clock_.pixel_size = .0016
	clock_.modulate = Color(1.,.3,.15)
	clock_.shaded = false
	clock_.position = Vector3(28.985,y+.8,-5.6)
	clock_.rotation_degrees.y = 90.
	t.add_child(clock_)
	t.things.append(clock_)
	t.thing(Vector3(28.86,y+.8,-5.6),Vector3(.22,.16,.36),Color(.06,.06,.07))
	var bed := Vector3(30.6,y,-5.)
	var hours := ["22:10","23:40","01:15"]
	var words := ["찾았으면 전화가 왔을 텐데.","옆 침대에 아이 잠옷이 그대로 있다.","…세 시간이다. 못 기다리겠다."]
	t.thing(Vector3(31.4,y+.52,-6.7),Vector3(.5,.03,.4),Color(.35,.55,.8),12.)
	for i in 3:
		clock_.text = hours[i]
		t.goal = "연락을 기다린다"
		t.bright(.6)
		await t.press(bed,"기다린다",2.2,i==0)
		t.body.busy = 1e6
		await t.say(HareResortTale.THINK,words[i])
		if i<2:
			await t.dark(.7)
		t.body.busy = 0.
	t.goal = "놀이방으로 가 본다"
	await t.press(Vector3(29.35,y+1.,-10.2),"나간다",1.3)
	await t.dark(.5)

func at_play() -> String:
	t.clear()
	t.resort.hour(0.)
	var one := t.mate("officer").stand(t.ROOM+Vector3(5.,-.05,2.2),30.,"Crouch_Idle_Loop")
	var two := t.mate("officer","partner").stand(t.ROOM+Vector3(2.4,0,5.4),140.,"Dance_Loop")
	t.play_from(Vector3(9.4,HALL+.05,-6.5),90.)
	t.goal = "놀이방으로 간다"
	t.bright(.6)
	var calls := [["경찰","어디 있니~?"],["경찰","하하하! 거기 말고, 거기!"],["경찰","못 찾겠다, 꾀꼬리!"]]
	var start := t.clock
	var n := 0
	t.beacon = Vector3(3.6,HALL+1.2,-8.)
	while not t.leap and t.flat(t.body.global_position,Vector3(3.6,0,-9.4))>1.5:
		if t.clock-start>1.+n*3.2 and n<9:
			t.murmur(calls[n%3][0],calls[n%3][1])
			n += 1
		await t.get_tree().process_frame
	t.leap = false
	t.film()
	var me := t.mate("father").stand(t.ROOM+Vector3(.4,0,11.6),-150.)
	t.shot(t.ROOM+Vector3(1.2,1.7,12.4),t.ROOM+Vector3(3.6,.9,4.),58.)
	await t.say(two,"이쪽엔 없는데요~! 하하하!")
	t.shot(me.eyes()+Vector3(-.7,0,-.9),me.eyes(),36.)
	await t.say(me,"뭐 하시는 겁니까?")
	two.play("Idle_Loop",1.,.1)
	two.turn_to(me.at())
	two.watch(me.eyes)
	t.shot(t.ROOM+Vector3(1.2,1.7,12.4),t.ROOM+Vector3(2.8,1.,5.),40.)
	await t.after(1.3)
	# 통 미끄럼틀에서 쑥 내려온다
	var mouth := t.ROOM+Vector3(-4.,-.36,9.2)
	one.stand(mouth,0.,"Sitting_Idle_Loop")
	t.shot(t.ROOM+Vector3(-2.4,.9,13.),t.ROOM+Vector3(-4.,.45,10.4),46.)
	await t.after(.35)
	var from := t.clock
	while t.clock-from<.8 and not t.skipping:
		var k := (t.clock-from)/.8
		one.acting.path = [[0.,mouth+Vector3(0,.42*k*k,1.75*(1.-pow(1.-k,2.))),0.]]
		await t.get_tree().process_frame
	one.acting.path = [[0.,mouth+Vector3(0,.42,1.75),0.]]
	one.watch(me.eyes)
	me.watch(one.eyes)
	me.turn_to(one.at())
	await t.after(.8)
	t.shot(t.ROOM+Vector3(-2.7,.85,12.75),t.ROOM+Vector3(-4.,.75,11.),50.)
	await t.after(.5)
	await t.say(one,"지금 찾고 있는데, 잘 안 보이네요.")
	one.stand(mouth+Vector3(0,.42,2.75),70.)
	one.watch(me.eyes)
	t.over_shoulder(me,one,-1.)
	await t.say(me,"말씀드렸잖아요. 제일 안쪽까지 들어가면 통로가 나온다고.")
	t.over_shoulder(one,me)
	await t.say(one,"저희는 허리가 안 좋아서요.")
	t.over_shoulder(me,one,-1.)
	var pick := await t.ask("",["직접 들어가 본다","아니요"])
	if pick==1:
		return ""
	await t.say(me,"비키세요. 제가 들어갑니다.")
	await t.dark(.5)
	t.clear()
	for who: HareTaleMate in t.mates.values():
		who.hide()
	t.play_from(t.ROOM+Vector3(-6.6,.05,1.),0.,HareBody.Pose.LIE)
	light_on()
	t.goal = "통로 끝까지 들어간다"
	t.bright(.5)
	var told := false
	while not t.leap and t.flat(t.body.global_position,t.ROOM+HarePlayroom.END)>1.1:
		if not told and t.body.global_position.z<t.ROOM.z-4.:
			told = true
			t.murmur("경찰","(멀리서) 조심히 다녀오세요~!")
		await t.get_tree().process_frame
	t.leap = false
	await t.dark(.6)
	return "tube"

# 아니요를 고르면 직원 층을 뒤진다.
func basement() -> String:
	t.clear()
	t.film()
	t.resort.hour(0.)
	var me := t.mate("father").stand(t.ROOM+Vector3(-2.6,0,11.4),-100.)
	var one := t.mate("officer").stand(t.ROOM+Vector3(-4.,0,11.9),70.)
	t.over_shoulder(me,one,-1.)
	t.bright(.2)
	await t.say(me,"…아니요. 됐습니다. 다른 데를 찾아보죠.")
	t.over_shoulder(one,me)
	await t.say(one,"지하 2층은 직원 전용입니다. 혹시 가실까 봐요.")
	await t.dark(.4)
	t.play_from(Vector3(12.6,HALL+.05,-6.5),-90.)
	var a := t.mate("staff").stand(Vector3(-8.2,HareResort.STAFF,-2.6),70.,"Idle_Talking_Loop")
	var b := t.mate("staff","keeper").stand(Vector3(-7.,HareResort.STAFF,-2.2),-110.)
	a.watch(b.eyes)
	b.watch(a.eyes)
	t.goal = "직원 전용 층으로 내려간다"
	t.bright(.5)
	await t.reach(Vector3(15.,HareResort.STAFF,-6.7),1.8)
	t.goal = "직원 층을 살핀다"
	await t.reach(Vector3(-5.6,HareResort.STAFF,-6.8),1.3)
	t.murmur(a,"내일 조식, 두 명 빼래.")
	t.murmur(b,"둘? 셋 아니고?")
	t.murmur(a,"아직은 둘.")
	t.goal = "복도 끝의 철문을 연다"
	await t.press(Vector3(-12.8,HareResort.STAFF+1.,-19.3),"철문 열기",1.5)
	await t.dark(.7)
	return "basement"
