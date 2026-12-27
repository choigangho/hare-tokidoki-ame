class_name HareResortLost extends RefCounted
## 토요일 저녁. 산에서 돌아오니 로비는 잔치로 붐비고 아이가 없다. 직원과 경찰은 찾는 시늉만 하고, 기다리던 방에서 아내마저 혼자 통으로 들어간다.
## 마지막 대목(통로)은 정해 주지 않는다. 관으로 기어가든, 직원 층의 철문을 열든, 차를 타든 그대로 다음 장면이 된다.
var t: HareResortTale
var car: HareStoryCar
var party: HareResortParty
const HALL := HareResort.KIDS
const DESK := Vector3(-11.7,0,-16.4)
const CAR := Vector3(.4,0,-28.)
const DOOR := Vector3(29.35,8.8,-10.35)

func _init(tale: HareResortTale) -> void:
	t = tale

func beats() -> Array:
	return [["돌아옴",come_back],["실랑이",quarrel],["사장",boss],["CCTV",tape],["경찰",police],["경찰 놀이",at_play],["방",wait_room],["통로",night]]

func park(at: Vector3,yaw: float) -> void:
	if not car:
		car = HareStoryCar.new()
		t.add_child(car)
		car.solid()
	car.position = at
	car.rotation_degrees.y = yaw

func desk_people() -> Array:
	var a := t.mate("staff").stand(Vector3(-13.5,0,-16.4),90.)
	var b := t.mate("keeper").stand(Vector3(-13.5,0,-18.2),80.)
	var c := t.mate("mother").stand(Vector3(-11.6,0,-15.4),-110.)
	return [a,b,c]

## 2호점 심의위원과 기자를 부른 개관 2주년 잔치
func guests() -> void:
	if not party:
		party = HareResortParty.new()
		t.add_child(party)
	party.visible = true
	t.bed("bed_feast",Vector3(0,2.5,-12.),0.,9.)
	var m := func(name_: String) -> HareTaleMate: return t.mate(name_)
	t.chat(m.call("judge"),m.call("lady"),Vector3(4.5,0,-14.2),100.)
	t.glass_for(m.call("judge"))
	t.chat(m.call("oldman"),m.call("lady2"),Vector3(-4.5,0,-11.6),-20.)
	t.glass_for(m.call("oldman"))
	t.chat(m.call("judge2"),m.call("lady3"),Vector3(5.6,0,-8.3),160.)
	t.glass_for(m.call("lady3"))
	# 기자는 돌아다니며 찍고, 젊은 사원은 음식상과 손님 사이를 오간다.
	t.roam(m.call("reporter"),[[Vector3(-.9,0,-17.2),0.,"Interact",5.],[Vector3(2.4,0,-15.4),60.,"Interact",4.],[Vector3(2.9,0,-9.6),20.,"Idle_Loop",5.]])
	t.roam(m.call("young"),[[Vector3(9.4,0,-16.3),180.,"Interact",4.],[Vector3(6.4,0,-14.9),-60.,"Idle_Talking_Loop",5.],[Vector3(7.4,0,-10.4),-110.,"Idle_Talking_Loop",4.]])

func no_party() -> void:
	if party:
		party.visible = false

func come_back() -> void:
	t.clear()
	t.film()
	t.resort.hour(.42)
	guests()
	park(Vector3(-22,0,-28.),-90.)
	t.shot(Vector3(5.5,1.1,-30.5),Vector3(-6,1.,-27.5),50.)
	t.bright(.4)
	var start := t.clock
	while t.clock-start<1.5 and not t.skipping:
		var k := (t.clock-start)/1.5
		car.position.x = lerpf(-22.,.4,1.-(1.-k)*(1.-k))
		car.rotation_degrees.y = -90.+smoothstep(.55,1.,k)*32.
		await t.get_tree().process_frame
	park(CAR,-58.)
	await t.after(.5)
	desk_people()
	# 아내는 가만히 있지 않는다. 손님들 사이를 헤집고 다니며 아이를 부른다.
	var her := t.mate("mother")
	t.roam(her,[[Vector3(-7.6,0,-9.4),40.,"Idle_Loop",.5,"하루야!"],[Vector3(-2.,0,-10.6),110.,"Idle_Loop",.5,"하루야! 어디 있어!"],[Vector3(2.6,0,-12.6),200.,"Idle_Loop",.4,"저기요, 여섯 살 남자애 못 보셨어요?"],[Vector3(-3.4,0,-15.4),-60.,"Idle_Loop",.5,"하루야!"]],true)
	t.play_from(Vector3(1.2,.05,-26.4),180.)
	t.goal = "아내에게 간다"
	t.why = "아들이 없어졌다"
	var seen := false
	while not t.leap and t.flat(t.body.global_position,her.at())>2.1:
		t.beacon = her.at()+Vector3.UP*1.2
		if not seen and t.body.global_position.z>-21.:
			seen = true
			t.murmur("손님","어머, 아이를 잃어버렸나 봐.")
		await t.get_tree().process_frame
	t.leap = false

func quarrel() -> void:
	t.clear()
	t.film()
	t.resort.hour(.42)
	park(CAR,-58.)
	guests()
	var p := desk_people()
	var me := t.mate("father").stand(Vector3(-10.6,0,-16.3),-70.)
	var her: HareTaleMate = p[2]
	me.watch(her.eyes)
	her.watch(me.eyes)
	her.turn_to(me.at())
	t.bright(.2)
	t.over_shoulder(her,me)
	await t.say(her,"하루가 없어졌어! 놀이방에 들어갔는데 안 나와.")
	t.over_shoulder(me,her,-1.)
	await t.say(me,"언제부터?")
	t.over_shoulder(her,me)
	await t.say(her,"네 시쯤. 물 뽑으러 갔다 온 사이에.")
	her.watch(p[0].eyes)
	me.watch(p[0].eyes)
	me.turn_to(p[0].at())
	t.shot(Vector3(-10.4,1.55,-17.5),Vector3(-13.5,1.35,-16.6),44.)
	await t.say(p[0],"손님, 조금만 조용히 부탁드립니다. 오늘은 기자분들도 오셔서요.")
	await t.say(her,"애가 없어졌다고요!")
	await t.say(p[0],"네. 그래서 저희가 전부 찾아봤습니다.")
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
	await t.say(p[0],"담당자가 퇴근했습니다.")
	t.over_shoulder(me,p[0],-1.)
	var pick := await t.ask("",["경찰을 부르겠습니다","당장 보여 달라고!"])
	await t.say(me,"그럼 경찰을 부르겠습니다." if pick==0 else "애가 없어졌다고! 당장 보여 달라고!")
	t.over_shoulder(p[0],me)
	p[0].watch(p[1].eyes)
	# 온 로비가 이쪽을 돌아본다.
	for one in ["judge","lady","oldman","lady2","reporter"]:
		t.mate(one).turn_to(me.at()).watch(me.eyes)
	t.shot(me.eyes()+Vector3(-.5,.15,-.7),Vector3(1.,1.2,-13.),50.)
	await t.after(1.6)
	t.over_shoulder(p[0],me)
	await t.say(p[0],"손님들께서 놀라십니다.")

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
	# 눈이 내 소매로 내려간다. 흙이 조금 묻어 있다.
	he.watch(func() -> Vector3: return me.acting.spot("hand_r"))
	t.shot(he.eyes()+Vector3(-.2,.02,.75),he.eyes()-Vector3(0,.05,0),30.)
	await t.after(1.2)
	t.over_shoulder(he,me)
	await t.say(he,"소매에 흙이 묻으셨네요. 산에 다녀오셨나 봐요.")
	await t.after(.8)

# --- 감시 카메라. 누르면 그대로 보여 준다. ---

const CAM := Vector3(12.3,HareResort.KIDS+2.72,-5.75)
## [화면의 분(16시부터), 흐르는 데 걸리는 초]. 아이가 들어가는 데만 제 속도에 가깝고 나머지는 빨리 돌린다.
const REEL := [[5.6,0.],[6.2,1.6],[7.7,6.4],[20.,3.2],[31.,2.2],[40.,1.8],[51.4,2.],[53.,4.4],[56.,1.2]]

func tape() -> void:
	t.clear()
	t.resort.hour(.42)
	park(CAR,-58.)
	guests()
	var p := desk_people()
	p[0].stand(Vector3(-18.2,0,-9.2),-120.)
	p[1].hide()
	t.roam(p[2],[[Vector3(-15.6,0,-11.8),-90.,"Idle_Loop",3.],[Vector3(-15.6,0,-9.8),-120.,"Idle_Loop",3.]])
	t.play_from(Vector3(-16.9,.05,-12.9),180.)
	t.goal = "CCTV 화면을 본다"
	t.why = "아들이 놀이방에서 나왔는지 봐야 한다"
	t.bright(.5)
	# 산에 다녀온 것을 들켰다. 크게 떠들 수 없는 까닭이다.
	if HareStoryBag.did("garden_grandpa"):
		t.murmur(HareResortTale.THINK,"정원에서 하루한테 사탕을 준 할아버지다. 사장이었어.")
	t.murmur(HareResortTale.THINK,"내 소매를 봤다. 더 떠들면 산에서 뭘 했냐고 묻겠지.")
	await t.press(Vector3(-19.6,1.2,-11.),"화면 보기",1.7)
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
	await t.bright(.2)
	var said := 0
	for i in range(1,REEL.size()):
		var from := t.clock
		while t.clock-from<REEL[i][1] and not t.skipping:
			var minute := lerpf(REEL[i-1][0],REEL[i][0],(t.clock-from)/REEL[i][1])
			paint.set_shader_parameter("rush",.9 if i>2 and i!=7 else .05)
			stamp.text = "CAM 2   16:%02d:%02d" % [int(minute),int(fposmod(minute,1.)*60.)]
			play_tape(minute)
			if said==0 and minute>6.95:
				said = 1
				t.murmur(HareResortTale.THINK,"하루다. …누가 부른 것처럼 들어가네.")
			await t.get_tree().process_frame
	await t.say(HareResortTale.THINK,"끝까지 안 나온다. 아직 저 안에 있어.")
	await t.dark(.2)
	layer.queue_free()
	t.resort.hour(.42)
	guests()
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
	t.over_shoulder(p[2],p[0])
	await t.say(p[2],"경찰 불러요. 지금 당장.")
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
	if m>6.2 and m<7.7:
		if m<6.75:
			tape_pose(boy,Vector3(lerpf(11.4,5.4,(m-6.2)/.55),HALL,-6.6),-90.,"Walk_Loop",m)
		elif m<7.15:
			# 소리 나는 쪽으로 고개를 돌린 채 서 있다.
			tape_pose(boy,Vector3(5.4,HALL,-6.6),lerpf(-90.,-170.,smoothstep(6.85,7.05,m)),"Idle_Loop",m)
		else:
			tape_pose(boy,Vector3(lerpf(5.4,3.6,clampf((m-7.15)/.2,0.,1.)),HALL,lerpf(-6.6,-10.5,(m-7.15)/.55)),190.,"Jog_Fwd_Loop",m)
	# 아내는 자판기 앞에 있다가 돌아와 기다리고, 부르다가, 뛰어다니며 찾는다.
	if m<9.:
		tape_pose(her,Vector3(-11.,HALL,-6.4),-90.,"Interact",m)
	elif m<11.:
		tape_pose(her,Vector3(lerpf(-11.,4.9,(m-9.)/2.),HALL,-6.4),90.,"Walk_Loop",m)
	elif m<20.:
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

# --- 경찰 ---

func police() -> void:
	t.clear()
	t.film()
	t.resort.hour(.2)
	park(CAR,-58.)
	guests()
	# 기다린 시간은 바깥이 저문 것과 유리에 도는 경광등으로 보인다.
	await t.dark(.4)
	var beacon_ := t.resort.lamp(Vector3(-2.6,1.6,-24.6),11.,0.,Color(1.,.08,.05))
	t.things.append(beacon_)
	spin(beacon_)
	t.shot(Vector3(-3.6,1.5,-13.4),Vector3(-.4,1.35,-22.),44.,3.,Vector3(-3.2,1.5,-14.4))
	await t.bright(.4)
	await t.after(2.4)
	var a := t.mate("staff").stand(Vector3(-13.5,0,-16.4),90.)
	var me := t.mate("father").stand(Vector3(-4.6,0,-16.),40.)
	var one := t.mate("officer").stand(Vector3(-.5,0,-22.2),0.)
	var two := t.mate("partner").stand(Vector3(.6,0,-22.8),0.)
	# 아내는 기둥 뒤쪽, 안내대 앞에서 직원에게 따지다가 이쪽 말을 듣는다.
	var her := t.mate("mother").stand(Vector3(-9.8,0,-14.2),-120.,"Idle_Talking_Loop")
	a.watch(her.eyes)
	me.watch(one.eyes)
	one.watch(me.eyes)
	two.watch(me.eyes)
	t.shot(Vector3(-6.2,1.5,-14.8),Vector3(-1.4,1.4,-20.),46.)
	one.go([Vector3(-.6,0,-19.),Vector3(-3.6,0,-16.8)],false,-55.)
	two.go([Vector3(.5,0,-19.2),Vector3(-2.7,0,-15.9)],false,-85.)
	await t.after(3.6)
	me.turn_to(one.at())
	t.over_shoulder(one,me)
	await t.say(one,"많이 놀라셨죠. 저희가 왔으니까 이제 괜찮습니다.")
	t.over_shoulder(me,one,-1.)
	await t.say(me,"놀이방 맨 안쪽에 통이 하나 더 있어요. 오늘 아침에 애가 찾은 겁니다. 거기로 들어갔을 거예요.")
	t.over_shoulder(one,me)
	await t.say(one,"통이 어디로 이어지는지도 아십니까?")
	t.over_shoulder(me,one,-1.)
	await t.say(me,"땅속 배수관이요. 산에 있는—")
	t.over_shoulder(one,me)
	await t.say(one,"산이요?")
	t.over_shoulder(me,one,-1.,30.)
	await t.after(1.1)
	await t.say(me,"…산은 아니에요.")
	t.over_shoulder(two,me)
	await t.say(two,"(적으며) 산은, 아니고.")
	# 아내가 다 들었다.
	her.play("Idle_Loop")
	her.turn_to(me.at()).watch(me.eyes)
	t.shot(her.eyes()+Vector3(1.5,.02,-.25),her.eyes()-Vector3(0,.06,0),32.)
	await t.after(1.5)
	t.over_shoulder(one,me)
	await t.say(one,"접수했습니다. 저희가 놀이방부터 찾아보겠습니다.")
	await t.say(one,"그런데 이 통 이야기, 부인께서도 아십니까?")
	t.over_shoulder(me,one,-1.)
	await t.say(me,"…아뇨. 아직요.")
	await t.dark(.5)

func spin(light: OmniLight3D) -> void:
	while is_instance_valid(light) and light.is_inside_tree():
		light.light_energy = 7.*pow(maxf(0.,sin(t.clock*5.2)),2.)
		await t.get_tree().process_frame

func at_play() -> void:
	t.clear()
	t.resort.hour(0.)
	park(CAR,-58.)
	guests()
	var one := t.mate("officer").stand(t.ROOM+Vector3(5.,-.05,2.2),30.,"Crouch_Idle_Loop")
	var two := t.mate("partner").stand(t.ROOM+Vector3(2.4,0,5.4),140.,"Dance_Loop")
	t.play_from(Vector3(10.8,.05,-12.),-90.)
	t.goal = "놀이방으로 내려간다"
	t.why = "경찰이 제대로 찾고 있는지 봐야 한다"
	t.bright(.6)
	var calls := [["경찰","어디 있니~?"],["경찰","하하하! 거기 말고, 거기!"],["경찰","못 찾겠다, 꾀꼬리!"]]
	var start := t.clock
	var n := 0
	t.beacon = Vector3(3.6,HALL+1.2,-8.)
	while not t.leap and (t.flat(t.body.global_position,Vector3(3.6,0,-9.4))>1.5 or t.body.global_position.y>HALL+1.):
		if t.body.global_position.y>HALL+2.:
			start = t.clock
		elif t.clock-start>.6+n*3.2 and n<9:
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
	await t.say(me,"말씀드렸잖아요. 맨 안쪽 구석이라고.")
	t.over_shoulder(one,me)
	await t.say(one,"거기는 좁아서요. 저희는 허리가 안 좋습니다.")
	t.over_shoulder(me,one,-1.)
	await t.say(me,"그럼 제가 들어갈게요.")
	t.over_shoulder(one,me)
	await t.say(one,"안 됩니다. 현장이라서요. 방에서 기다려 주십시오. 찾으면 바로 전화드리겠습니다.")
	await t.dark(.6)

# --- 방 ---

func wait_room() -> void:
	t.clear()
	no_party()
	t.film()
	t.resort.hour(0.)
	park(CAR,-58.)
	var y := 7.8
	var clock_ := bed_clock("22:10")
	var her := t.mate("mother").stand(Vector3(30.95,y,-5.25),-60.,"Sitting_Idle_Loop")
	var me := t.mate("father").stand(Vector3(29.35,y,-4.5),115.)
	her.watch(func() -> Vector3: return Vector3(30.6,y+.6,-6.4))
	me.watch(her.eyes)
	# 아이 잠옷을 개고 있다.
	t.thing(Vector3(30.75,y+.62,-5.5),Vector3(.34,.05,.26),Color(.35,.55,.8),20.)
	t.shot(Vector3(29.15,y+1.35,-2.6),Vector3(30.9,y+.8,-5.6),50.)
	await t.bright(.6)
	await t.after(1.)
	await t.say(her,"당신, 여기 처음 오는 거 아니지.")
	t.shot(me.eyes()+Vector3(.5,-.05,-.85),me.eyes()-Vector3(0,.04,0),34.)
	her.watch(me.eyes)
	me.watch(func() -> Vector3: return her.acting.spot("Head"))
	await t.say(me,"…지금 그게 중요해?")
	# 앉아 있어 눈이 낮다.
	var face := her.acting.spot("Head")+Vector3(0,.07,0)
	t.shot(face+Vector3(-.85,.05,.35),face-Vector3(0,.05,0),34.)
	await t.say(her,"사슴 쳤다는 것도 이 근처고. 차에 모르는 신발도 있고.")
	await t.say(her,"아까 그 통 얘기. 경찰한테는 하면서 왜 나한테는 안 했어?")
	t.shot(me.eyes()+Vector3(.5,-.05,-.85),me.eyes()-Vector3(0,.04,0),34.)
	await t.after(1.2)
	await t.say(me,"…찾으면 전화 준댔어. 좀 기다려 보자.")
	t.shot(Vector3(29.15,y+1.35,-2.6),Vector3(30.9,y+.8,-5.6),50.)
	await t.after(1.6)
	await t.dark(.8)
	# 깜빡 잠든 사이
	her.hide()
	me.hide()
	clock_.text = "22:38"
	t.play_from(Vector3(29.75,y+.05,-3.4),-150.)
	t.body.look.y = -.35
	await t.bright(1.2)
	t.murmur(HareResortTale.THINK,"…잠들었나.")
	await t.after(1.4)
	var bell := t.ring()
	t.goal = "전화를 받는다"
	t.why = "아내가 방에 없다"
	await t.press(Vector3.INF,"전화 받기")
	bell.queue_free()
	t.goal = ""
	t.why = ""
	t.body.busy = 1e6
	await t.say(HareResortTale.HER,"(울리는 목소리로) 나 지금 그 통 안이야.")
	await t.say(HareResortTale.ME,"뭐? 나와. 내가 갈게.")
	await t.say(HareResortTale.HER,"하루 사탕 껍질이 있어. 안쪽으로 계속 떨어져 있어.")
	await t.say(HareResortTale.ME,"더 들어가지 마. 거기 그냥 통이 아니야!")
	await t.say(HareResortTale.HER,"…것 봐. 당신은 알고 있었잖아.")
	await t.say("","(끊겼다)",1.4)
	t.body.busy = 0.

func bed_clock(text: String) -> Label3D:
	var made := Label3D.new()
	made.font = HareFonts.of(HareFonts.GOTHIC)
	made.font_size = 64
	made.pixel_size = .0016
	made.modulate = Color(1.,.3,.15)
	made.shaded = false
	made.position = Vector3(28.985,8.6,-5.6)
	made.rotation_degrees.y = 90.
	made.text = text
	t.add_child(made)
	t.things.append(made)
	t.thing(Vector3(28.86,8.6,-5.6),Vector3(.22,.16,.36),Color(.06,.06,.07))
	return made

# --- 밤. 어디로 갈지는 몸이 정한다. ---

## 되돌아온 뒤에도 이어지도록 여기 둔다.
var called := 0
var call_at := 0.

func night() -> String:
	var again := not t.carry.is_empty() or called>0
	t.clear()
	no_party()
	t.resort.hour(0.)
	t.resort.playroom.shine(false)
	t.resort.playroom.close_up(true)
	var grab := HareResortGrab.new(t)
	park(CAR,-58.)
	bed_clock("22:41")
	var y := 7.8
	if not HareStoryBag.has("car_key"):
		keys_on_table(Vector3(30.05,y+.42,-3.35))
	if not again:
		if t.filming or t.curtain.color.a>.5 or t.flat(t.body.global_position,Vector3(29.75,0,-3.4))>6.:
			t.play_from(Vector3(29.75,y+.05,-3.4),-150.)
		t.bright(.4)
	t.goal = "놀이방의 통으로 들어간다"
	t.why = "아내가 혼자 하루를 찾으러 들어갔다"
	var out := [""]
	var a := t.mate("staff")
	var b := t.mate("keeper")
	a.stand(Vector3(-8.2,HareResort.STAFF,-2.6),70.,"Idle_Talking_Loop")
	b.stand(Vector3(-7.,HareResort.STAFF,-2.2),-110.)
	a.watch(b.eyes)
	b.watch(a.eyes)
	recorder()
	watchers()
	var wrappers := [Vector3(2.9,.03,7.4),Vector3(-6.3,.03,1.5),Vector3(-6.7,.03,.7),Vector3(-6.55,.06,-.7)]
	for i in 4:
		t.thing(t.ROOM+wrappers[i],Vector3(.035,.008,.03),Color(.9,.25,.2),i*50.,.3)
	var rows := [
		{"at":Vector3(30.05,y+.45,-3.35),"text":"차 열쇠 챙기기","when":func() -> bool: return not HareStoryBag.has("car_key"),"do":take_key},
		{"at":CAR+Vector3(-.6,1.,-.4),"far":2.6,"wide":60.,"slack":1.6,"text":"차에 탄다","when":func() -> bool: return HareStoryBag.has("car_key"),"do":func() -> void: out[0] = "flee"},
		{"at":Vector3(-12.8,HareResort.STAFF+1.1,-19.8),"text":"철문 열기","do":func() -> void: out[0] = "basement"},
		{"at":Vector3(-4.25,HareResort.STAFF+.8,-7.75),"text":"녹음기 누르기","do":press_recorder},
		{"at":Vector3(4.4,HareResort.STAFF+1.5,-7.86),"text":"도면 보기","do":func() -> void: await t.tell.read_sheet("벽에 붙은 도면","카사네 마을 배수관 정비도\n\n산 위 취수구  →  배수관(안지름 80)  →  바다 쪽 수문\n\n놀이방 뒤 벽: 관을 뚫어 마지막 통에 연결할 것.\n마감은 놀이 기구와 같은 색으로. 손님이 물으면 '공사 중'이라고 답할 것.\n\n모리베 토건","paper")},
	]
	rows.append({"at":Vector3(9.85,HareResort.STAFF+1.25,-2.9),"text":"가방 꼬리표 보기","do":func() -> void: await t.tell.read_sheet("가방 꼬리표","하라다   세 분\n8월 14일 입실\n퇴실\n\n\n(맨 앞의 새 가방)\n11월 27일 입실   세 분\n퇴실","note")})
	rows.append({"at":Vector3(-9.,HareResort.STAFF+1.3,-3.4),"text":"제복 소매 보기","do":func() -> void: await t.say(HareResortTale.THINK,"소매마다 흙이 묻어 있다. 내 것하고 똑같다.")})
	var pipe := t.resort.playroom.pipe
	var heard := false
	while out[0]=="" and not t.leap:
		var p := t.body.global_position
		grab.step(t.get_process_delta_time())
		if not t.touching and grab.state!=1:
			t.touch(rows)
		# 깜깜한 놀이방. 세 번이 숨 쉬는 데까지 똑같다.
		if called<3 and absf(p.y-HALL)<3. and p.z<-8.3 and p.x<9.:
			if t.clock>call_at:
				call_at = t.clock+4.2
				called += 1
				t.murmur(HareResortTale.BOY,"아빠.")
				HareStoryBank.play(t,"papa_tape",0.,t.ROOM+Vector3(-6.6,.6,.6))
		elif called==3 and t.clock>call_at-1.6:
			called = 4
			t.murmur(HareResortTale.THINK,"…세 번 다 똑같다. 숨 쉬는 데까지.")
		if pipe.inside(t.body.middle()):
			t.coming = "below"
			t.beacon = Vector3.INF
			if pipe.along(t.body.middle())>pipe.middle():
				t.carry = pipe.hold(t.body)
				return "tube"
		elif absf(p.y-HALL)<3. and p.z<-8.:
			t.beacon = way_in(p-t.ROOM) if grab.state!=1 else Vector3.INF
		else:
			t.beacon = Vector3(3.6,HALL+1.2,-8.) if p.y<2. else Vector3.INF
		# 엿듣는 말. 조식 이야기다.
		if not heard and absf(p.y-HareResort.STAFF)<1.5 and p.x<-1.5:
			heard = true
			t.murmur(a,"내일 조식, 두 명 빼래.")
			t.murmur(b,"둘? 셋 아니고?")
			t.murmur(a,"아빠는 아직 방에 있대.")
		await t.get_tree().process_frame
	if t.leap:
		t.leap = false
		return "tube"
	t.goal = ""
	t.why = ""
	await t.dark(.5)
	return out[0]

## 다음에 지날 구멍
func way_in(p: Vector3) -> Vector3:
	var pit := HarePlayroom.PIT
	if p.x<-3.65:
		return t.ROOM+Vector3(-6.6,.5,.4)
	if p.x<pit.position.x and p.z<2.6:
		return t.ROOM+Vector3(-2.4,.6,.72)
	if p.z<pit.end.y+.1 and p.x>pit.position.x:
		return t.ROOM+Vector3(pit.position.x,.7,1.92)
	return t.ROOM+Vector3(3.3,1.,5.) if p.z>5.6 else t.ROOM+Vector3(3.3,.9,3.)

## 낮에 밥을 먹던 식당. 불 꺼진 상마다 직원이 서 있다. 말도 하지 않고, 내가 지나가면 고개만 따라온다.
func watchers() -> void:
	var y := HareResort.KIDS
	var ghosts: Array[HareTaleMate] = []
	for i in 5:
		var at: Vector3 = [Vector3(9.3,y,-1.9),Vector3(5.2,y,-2.1),Vector3(6.4,y,.6),Vector3(1.6,y,-.6),Vector3(11.6,y,1.8)][i]
		ghosts.append(t.mate(["staff","keeper","staff","young","staff"][i],"watch%d"%i).stand(at,[90.,60.,120.,80.,100.][i],"Idle_Loop",true))
	var song := t.bed("bed_karaoke",HareResortRooms.STAGE+Vector3(0,1.,0),-13.,5.)
	var mine := ghosts[0].turn_no
	var turned := false
	while t.is_inside_tree() and ghosts[0].turn_no==mine:
		var p := t.body.global_position
		if not turned and absf(p.y-y)<1.5 and p.x<11.2 and p.z>-8.2:
			turned = true
			if is_instance_valid(song):
				song.stop()
			for one in ghosts:
				one.watch(func() -> Vector3: return t.body.now.origin)
		await t.get_tree().process_frame

func keys_on_table(at: Vector3) -> void:
	var ring := t.thing(at,Vector3(.05,.012,.03),Color(.1,.1,.11),30.)
	ring.name = "car_key"
	t.thing(at+Vector3(.05,0,.02),Vector3(.06,.006,.012),Color(.75,.75,.78),12.).name = "car_key_2"

func take_key() -> void:
	HareStoryBag.put("car_key","차 열쇠","우리 차 열쇠. 탁자 위에 있었다.","thing")
	for one in t.things:
		if is_instance_valid(one) and one.name.begins_with("car_key"):
			one.visible = false
	await t.get_tree().process_frame

# 직원 복도의 녹음기. 테이프마다 이름이 적혀 있다.
func recorder() -> void:
	var at := Vector3(-4.25,HareResort.STAFF,-7.72)
	t.thing(at+Vector3(0,.36,0),Vector3(.7,.72,.36),Color(.42,.4,.36))
	t.thing(at+Vector3(0,.79,0),Vector3(.32,.12,.2),Color(.12,.12,.13))
	t.thing(at+Vector3(-.07,.855,.02),Vector3(.12,.012,.08),Color(.75,.7,.6))
	t.thing(at+Vector3(.1,.86,.06),Vector3(.03,.02,.02),Color(.8,.15,.12),0.,.6)
	for i in 3:
		t.thing(at+Vector3(.24,.735+i*.017,.02),Vector3(.11,.015,.07),[Color(.8,.78,.7),Color(.7,.72,.74),Color(.82,.74,.6)][i],i*7.)
	t.thing(Vector3(4.4,HareResort.STAFF+1.5,-7.885),Vector3(.9,.62,.01),Color(.78,.84,.88))

func press_recorder() -> void:
	HareStoryBank.play(t,"papa_tape",0.,Vector3(-4.25,HareResort.STAFF+.8,-7.7))
	await t.say(HareResortTale.BOY,"아빠.")
	await t.say(HareResortTale.THINK,"놀이방에서 들은 그 목소리다.")
	await t.tell.read_sheet("녹음테이프 셋","하라다, 여, 7세\n\n\n(다른 하나에는 이름 없이 날짜만)\n8월\n\n\n(맨 위의 새것)\n하루, 남, 6세","note")
