class_name HareResortDay extends RefCounted
## 낮. 가족과 도착해 묵고, 아이와 숨바꼭질하고, 주인공 혼자 차로 나간다.
var t: HareResortTale
var car: HareStoryCar
const DESK := Vector3(-11.7,0,-16.4)
const HALL := HareResort.KIDS

func _init(tale: HareResortTale) -> void:
	t = tale

func beats() -> Array:
	return [["도착",arrive],["체크인",check_in],["호캉스",holiday],["숨바꼭질",hide_and_seek],["외출",leave]]

func park(at: Vector3,yaw: float) -> void:
	if not car:
		car = HareStoryCar.new()
		t.add_child(car)
		car.solid()
	car.position = at
	car.rotation_degrees.y = yaw

func family() -> Array:
	return [t.mate("mother"),t.mate("child"),t.mate("father"),t.mate("staff"),t.mate("staff","keeper")]

func arrive() -> void:
	t.clear()
	t.resort.hour(1.)
	var f := family()
	t.film()
	t.words_over_door()
	var a := Vector3(-34,0,-28.2)
	var b := Vector3(-3.4,0,-28.2)
	park(a,-90.)
	f[3].stand(Vector3(-1.7,0,-24.6),180.)
	f[4].stand(Vector3(1.7,0,-24.6),180.)
	t.shot(Vector3(9,2.2,-32.5),Vector3(-4,2.4,-24.),52.,9.,Vector3(6.5,1.8,-32.))
	var start := t.clock
	t.bright(1.2)
	while t.clock-start<5. and not t.skipping:
		var k := (t.clock-start)/5.
		car.position = a.lerp(b,1.-pow(1.-k,2.2))
		await t.get_tree().process_frame
	car.position = b
	await t.after(.6)
	await t.dark(.25)
	f[0].stand(Vector3(-.5,0,-26.9),20.)
	f[1].stand(Vector3(.45,0,-26.4),0.)
	f[2].stand(Vector3(-1.5,0,-27.3),25.)
	f[0].watch(func() -> Vector3: return Vector3(4,5,0))
	t.shot(Vector3(1.3,1.35,-24.7),Vector3(-.5,1.15,-26.9),52.,8.,Vector3(.9,1.35,-24.5))
	await t.bright(.25)
	await t.say(f[1],"바다다! 엄마, 바다!")
	await t.say(f[0],"여길 정말 회사에서 보내 준 거야? 셋 다 공짜로?")
	f[2].watch(f[0].eyes)
	await t.say(f[2],"요즘 일이 좀 잘 풀려서.")
	f[0].watch(f[2].eyes)
	await t.say(f[0],"그러게. 갑자기 너무 잘 풀리더라, 당신.")
	t.shot(Vector3(-.6,1.6,-27.6),Vector3(1.4,1.45,-24.4),42.)
	f[4].watch(f[2].eyes)
	f[4].acting.bend = {"spine_01":[[t.clock,Vector3.ZERO],[t.clock+.6,Vector3(38,0,0)],[t.clock+1.6,Vector3(38,0,0)],[t.clock+2.2,Vector3.ZERO]]}
	await t.say(f[4],"어서 오십시오. 짐은 저희가 묻어…",2.6)
	await t.after(.5)
	await t.say(f[4],"맡아 드리겠습니다.")
	f[1].watch(f[2].eyes)
	await t.say(f[1],"아빠, 저 아저씨 방금 묻어 준대.")
	await t.dark(.4)

func check_in() -> void:
	t.clear()
	t.resort.hour(1.)
	park(Vector3(-3.4,0,-28.2),-90.)
	t.words_over_door()
	var f := family()
	f[2].hide()
	f[3].stand(Vector3(-13.5,0,-16.4),90.)
	f[4].stand(Vector3(3.2,0,-19.2),200.,"Idle_Loop",true)
	f[0].stand(Vector3(-1.2,0,-20.6),0.)
	f[1].stand(Vector3(.6,0,-19.6),0.)
	t.play_from(Vector3(.1,.05,-22.6),180.)
	t.goal = "안내대에서 체크인한다"
	t.bright(.8)
	f[0].go([Vector3(-3.4,0,-17.6),Vector3(-9.8,0,-14.6)],false,-90.)
	f[1].go([Vector3(2.4,0,-13.),Vector3(2.6,0,-10.4),Vector3(-2.6,0,-9.8),Vector3(-2.8,0,-14.),Vector3(2.4,0,-14.4),Vector3(3.,0,-8.9),Vector3(3.2,0,-3.2)],true,0.)
	t.murmur(f[1],"우와아아!")
	await t.press(DESK+Vector3.UP,"체크인하기",1.6)
	t.film()
	f[2].stand(DESK+Vector3(-.1,0,0),-90.)
	f[2].watch(f[3].eyes)
	f[3].watch(f[2].eyes)
	t.over_shoulder(f[3],f[2])
	await t.say(f[3],"성함 확인했습니다. 사원 우대가 들어가서, 숙박료는 0엔입니다.")
	t.over_shoulder(f[2],f[3],-1.)
	await t.say(f[2],"0엔이요?")
	t.over_shoulder(f[3],f[2])
	await t.say(f[3],"좋은 일이 있으신 분께는 늘 그렇게 해 드립니다.")
	await t.say(f[3],"저녁은 일식과 양식이 있습니다. 어느 쪽으로 하시겠습니까?")
	var pick := await t.ask("저녁은",["일식","양식"])
	await t.say(f[3],"일식이시군요. 카레라이스입니다." if pick==0 else "양식이시군요. 카레라이스입니다.")
	t.over_shoulder(f[2],f[3],-1.)
	await t.say(f[2],"…다른 쪽은요?")
	t.over_shoulder(f[3],f[2])
	await t.say(f[3],"카레라이스입니다.")

func holiday() -> void:
	t.clear()
	t.film()
	t.resort.hour(1.)
	var f := family()
	f[3].hide()
	f[4].hide()
	await t.card("그날 오후",1.6)
	# 묵는 방: 아이가 침대에서 뛴다
	var y := 7.8
	f[1].stand(Vector3(31.4,y+.5,-6.7),-90.,"Idle_Loop")
	f[0].stand(Vector3(31.2,y,-3.1),0.)
	f[2].stand(Vector3(29.6,y,-4.6),60.)
	f[1].play("Dance_Loop",1.6)
	f[2].watch(f[1].eyes)
	t.shot(Vector3(28.75,y+1.55,-7.4),Vector3(31.4,y+1.,-5.2),62.)
	var hop := t.clock
	t.bright(.5)
	t.murmur(f[1],"아빠! 이 침대 안 꺼져!")
	while t.clock-hop<3.2 and not t.skipping:
		f[1].acting.path = [[0.,Vector3(31.4,y+.5+absf(sin((t.clock-hop)*5.2))*.32,-6.7),-70.]]
		await t.get_tree().process_frame
	f[1].acting.path = [[0.,Vector3(31.4,y+.5,-6.7),-70.]]
	await t.say(f[2],"그거 원래 안 꺼지는 거야.")
	await t.dark(.3)
	# 수영장
	var wet := HareResort.KIDS
	f[1].stand(Vector3(1.6,wet-1.05,14.4),180.,"Swim_Idle_Loop")
	f[0].stand(Vector3(.3,wet,11.45),0.,"Sitting_Idle_Loop")
	f[2].stand(Vector3(-1.1,wet,11.1),10.)
	t.thing(Vector3(.3,wet+.2,11.35),Vector3(.7,.4,.5),Color(.85,.82,.75))
	f[0].watch(f[2].eyes)
	f[2].watch(f[0].eyes)
	t.shot(Vector3(3.4,wet+1.3,14.8),Vector3(-.3,wet+.8,11.2),50.)
	await t.bright(.3)
	await t.say(f[0],"당신도 좀 들어가지.")
	await t.say(f[2],"수영복을 안 챙겼어.")
	await t.say(f[0],"수영장에 구두 신고 온 사람은 당신밖에 없어.")
	t.shot(Vector3(-2.2,wet+1.5,9.6),Vector3(1.,wet+.3,15.),50.)
	await t.say(f[1],"아빠! 바닥이 말랑말랑해!")
	await t.say(f[2],"…타일인데.")

func hide_and_seek() -> void:
	t.clear()
	t.film()
	t.resort.hour(1.)
	await t.card("이튿날",1.6)
	var f := family()
	f[2].hide()
	f[3].hide()
	f[4].hide()
	f[0].stand(Vector3(6.8,HALL,-5.4),160.,"Idle_Loop",true)
	f[1].stand(Vector3(8.4,HALL,-6.6),-90.)
	t.play_from(Vector3(11.4,HALL+.05,-6.5),90.)
	t.goal = "아들을 따라간다"
	t.bright(.6)
	t.murmur(f[1],"아빠! 여기 놀이방 엄청 커!")
	await t.lead(f[1],[Vector3(3.7,HALL,-6.9),Vector3(3.5,HALL,-9.6)],["빨리!","아빠, 여기!"])
	t.goal = ""
	await t.say(f[1],"숨바꼭질하자. 아빠가 술래. 열까지 세!")
	await t.dark(.5)
	for one in ["하나.","둘.","…여섯.","열."]:
		await t.say(HareResortTale.ME,one,.9)
	# 한 층 위 왼쪽 끝 칸
	var nook := t.ROOM+Vector3(-6.5,1.2,4.3)
	f[1].stand(nook,60.,"Crouch_Idle_Loop")
	t.goal = "놀이방에서 아들을 찾는다  (C 웅크리기)"
	t.bright(.5)
	var found := [false]
	hints(found,f[1],nook)
	await t.reach(nook,1.7,false,.8,HareBody.Pose.CROUCH)
	found[0] = true
	t.goal = ""
	f[1].play("Idle_Loop")
	f[1].watch(func() -> Vector3: return t.body.now.origin)
	await t.say(f[1],"어떻게 찾았어!")
	await t.say(HareResortTale.ME,"엉덩이가 다 보였어.")
	await t.say(f[1],"한 판 더! 이번엔 진짜 어려운 데!")
	await t.dark(.4)
	await t.say(HareResortTale.ME,"하나, 둘, 열.",1.6)
	# 두 층 위. 뚫린 바닥으로 올라가 통을 하나 지나야 한다. 밤에 혼자 다시 지날 길이다.
	nook = t.ROOM+Vector3(-1.05,2.4,.72)
	f[1].stand(nook,80.,"Crouch_Idle_Loop")
	t.ball(t.ROOM+Vector3(-4.2,2.45,3.2),Color(.95,.75,.1))
	t.goal = "더 위에 숨은 아들을 찾는다  (Space 오르기 · Z 엎드리기)"
	t.bright(.4)
	found = [false]
	hints(found,f[1],nook)
	await t.reach(nook,1.5,false,.8,HareBody.Pose.LIE)
	found[0] = true
	t.goal = ""
	f[1].watch(func() -> Vector3: return t.body.now.origin)
	await t.say(f[1],"아빠가 여기까지 들어왔어!")
	await t.say(HareResortTale.ME,"아빠 지금 끼었어.")
	await t.say(f[1],"맨 밑에 구석 있잖아. 저 안에 길 또 있어.")
	await t.say(HareResortTale.ME,"그래, 그래. 밥 먹으러 가자.")
	await t.say(HareResortTale.HER,"둘 다 나와! 아빠 허리 나가!")

# 오래 못 찾으면 키득거리고, 더 지나면 자리를 알려 준다.
func hints(found: Array,boy: HareTaleMate,nook: Vector3) -> void:
	var start := t.clock
	var told := 0
	while not found[0] and t.is_inside_tree():
		if t.clock-start>14.+told*12.:
			told += 1
			t.murmur(boy,["(키득키득)","(숨 참는 소리)","여기 없는데!","여기 진짜 없는데!"][mini(told-1,3)])
			if told>=3:
				t.beacon = nook+Vector3.UP*.6
		await t.get_tree().process_frame

func leave() -> String:
	t.clear()
	t.film()
	t.resort.hour(1.)
	t.dark(.01)
	park(Vector3(-3.4,0,-28.2),-90.)
	t.words_over_door()
	var f := family()
	f[4].hide()
	f[0].stand(Vector3(-4.1,.12,-7.35),0.,"Sitting_Idle_Loop")
	f[2].stand(Vector3(-3.1,0,-5.2),200.)
	f[1].hide()
	f[0].watch(f[2].eyes)
	f[2].watch(f[0].eyes)
	t.shot(Vector3(-1.4,1.35,-4.),Vector3(-3.9,1.05,-6.9),44.)
	await t.bright(.5)
	await t.say(f[0],"당신, 여기 오는 길을 어떻게 알았어? 내비도 안 켜고.")
	t.shot(Vector3(-5.2,1.15,-7.9),Vector3(-3.1,1.5,-5.2),40.)
	await t.say(f[2],"…전에 회사 일로 한 번.")
	t.shot(Vector3(-1.4,1.35,-4.),Vector3(-3.9,1.05,-6.9),44.)
	await t.say(f[0],"그래? 처음 온다며.")
	t.shot(Vector3(-5.2,1.15,-7.9),Vector3(-3.1,1.5,-5.2),36.)
	await t.say(f[2],"잠깐 나갔다 올게. 두고 온 게 있어서.")
	await t.say(f[0],"휴가야, 여보.")
	await t.say(f[2],"알아.")
	await t.dark(.35)
	f[2].hide()
	f[3].stand(Vector3(2.4,0,-19.4),215.,"Idle_Loop",true)
	t.play_from(Vector3(-1.6,.05,-7.),0.)
	t.goal = "차로 간다"
	t.beacon = Vector3(-3.4,1.2,-28.2)
	t.bright(.5)
	await t.reach(Vector3(0,0,-19.6),2.4,false)
	f[3].watch(func() -> Vector3: return t.body.now.origin)
	t.murmur(f[3],"다녀오십시오. 저녁은 카레입니다.")
	await t.press(Vector3(-3.4,1.,-28.2),"차에 탄다",2.9)
	await t.dark(.8)
	return "leave"
