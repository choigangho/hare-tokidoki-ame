class_name HareResortDay extends RefCounted
## 금요일과 토요일 낮. 이 이야기에서 제일 행복한 하루다. 무서운 것은 옆에 놓여 있을 뿐이고, 주인공은 못 본 척한다.
var t: HareResortTale
var car: HareStoryCar
const DESK := Vector3(-11.7,0,-16.4)
const HALL := HareResort.KIDS

func _init(tale: HareResortTale) -> void:
	t = tale

func beats() -> Array:
	return [["도착",arrive],["체크인",check_in],["정원",garden],["수영장",swim],["저녁",dinner],["불꽃",sparklers],["잠든 방",asleep],
		["오락실",arcade],["전시실",exhibition],["숨바꼭질",hide_and_seek],["점심",lunch],["외출",leave]]

func park(at: Vector3,yaw: float) -> void:
	if not car:
		car = HareStoryCar.new()
		t.add_child(car)
		car.solid()
	car.position = at
	car.rotation_degrees.y = yaw

func family() -> Array:
	return [t.mate("mother"),t.mate("child"),t.mate("father"),t.mate("staff"),t.mate("keeper")]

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
	await t.after(.4)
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
	t.why = "가족 여행 첫날이다"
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

# --- 금요일 ---

const Y := HareResort.KIDS

## 그 대목 동안 배경에 있는 손님. 제 옷(guest_이름)이 있는 사람만 물에 세운다.
func bathers() -> void:
	t.bed("bed_pool",Vector3(1,Y+2.,16.),0.,8.)
	if HareTaleMate.dressed("swim_man"):
		laps(t.mate("swim_man"))
	if HareTaleMate.dressed("swim_woman") and HareTaleMate.dressed("swim_woman2"):
		t.chat(t.mate("swim_woman"),t.mate("swim_woman2"),Vector3(-8.2,HareResortGrounds.DEEP,14.2),70.,.9)
	if HareTaleMate.dressed("swim_man2"):
		t.mate("swim_man2").stand(Vector3(6.4,Y+.02,9.75),0.,"Sitting_Idle_Loop")

## 사진 뒤쪽에 줄지어 서는 손님들
func stare_from_water() -> Array[HareTaleMate]:
	var all: Array[HareTaleMate] = []
	var at := [Vector3(-2.7,HareResortGrounds.DEEP,15.9),Vector3(-4.9,HareResortGrounds.DEEP,14.6),Vector3(-1.1,HareResortGrounds.DEEP,14.6),Vector3(-3.6,HareResortGrounds.DEEP,16.9)]
	var who := ["swim_woman","swim_man","swim_woman2","swim_man2"]
	for i in 4:
		if HareTaleMate.dressed(who[i]):
			all.append(t.mate(who[i]).stand(at[i],30.,"Idle_Loop"))
	return all

func laps(one: HareTaleMate) -> void:
	one.stand(Vector3(9.5,Y-1.1,18.9),-90.,"Swim_Fwd_Loop")
	var mine := one.turn_no
	var start := t.clock
	while t.is_inside_tree() and one.turn_no==mine:
		var k := fposmod((t.clock-start)/32.,1.)
		var back := k>.5
		var x := lerpf(9.5,-6.,k*2.) if not back else lerpf(-6.,9.5,k*2.-1.)
		one.acting.path = [[0.,Vector3(x,Y-1.1,18.9),-90. if not back else 90.]]
		await t.get_tree().process_frame

func garden() -> void:
	t.clear()
	t.resort.hour(1.)
	var he := t.mate("boss")
	t.titles["boss"] = "할아버지"
	var at := HareResortGrounds.BULB
	kneel(he)
	var boy := t.mate("child").stand(at+Vector3(.95,0,.1),200.,"Crouch_Idle_Loop")
	boy.watch(func() -> Vector3: return at+Vector3(0,.2,-.7))
	var her := t.mate("mother").stand(Vector3(-15.6,Y,12.6),-60.,"Idle_Loop",true)
	her.watch(boy.eyes)
	bathers()
	t.play_from(Vector3(-12.4,Y+.05,9.9),90.)
	t.goal = "정원에서 하루를 데려온다"
	t.why = "저녁 먹기 전에 수영장에 가기로 했다"
	t.bright(.8)
	t.murmur(her,"여보, 하루가 벌써 친구를 사귀었어.")
	await t.reach(at+Vector3(1.6,0,.3),2.3)
	const SCENE := "res://story/scenes/bulb/Bulb.tscn"
	if ResourceLoader.exists(SCENE):
		t.film()
		await t.dark(.2)
		var show_: Node = load(SCENE).instantiate()
		t.aside(true)
		t.add_sibling(show_)
		await show_.finished
		show_.queue_free()
		t.aside(false)
		t.eye.make_current()
	else:
		await planting(he,boy)
	HareStoryBag.mark("garden_grandpa")
	# 아이가 먼저 뛰어간다. 이름표는 볼 사람만 본다.
	kneel(he)
	t.play_from(at+Vector3(1.7,.05,.8),20.)
	boy.go([Vector3(-18.3,Y,13.4),Vector3(-16.1,Y,10.4),Vector3(-12.6,Y,10.),Vector3(-9.,Y,10.6)],true)
	t.bright(.3)
	t.murmur(boy,"수영장까지 먼저 가는 사람이 이기는 거야!")
	t.goal = "수영장으로 간다"
	t.why = "하루가 먼저 뛰어갔다"
	var row := HareResortGrounds.TAGS
	var rows := []
	for i in 4:
		var n := i
		rows.append({"at":Vector3(-28.4+i*2.6+.95,Y+.8,12.5),"text":"이름표 보기","do":func() -> void: await t.say(HareResortTale.THINK,"%s, %d. %s"%[row[n][0],row[n][1],"심은 달하고 개수인가 보다." if n<3 else "이번 달이다. 구덩이 셋이 아직 비어 있다."])})
	var goal_at := Vector3(-12.,Y,10.4)
	while not t.leap and t.flat(t.body.global_position,goal_at)>1.6:
		t.beacon = goal_at+Vector3.UP
		t.touch(rows)
		await t.get_tree().process_frame
	t.leap = false
	await t.dark(.4)

func kneel(he: HareTaleMate) -> void:
	he.stand(HareResortGrounds.BULB+Vector3(0,0,-.3),180.,"Crouch_Idle_Loop",true)
	he.acting.bend = {"spine_01":[[0.,Vector3(16,0,0)]],"spine_02":[[0.,Vector3(12,0,0)]]}

## 구근을 심고 흙을 두 번 토닥인다.
func planting(he: HareTaleMate,boy: HareTaleMate) -> void:
	t.film()
	var at := HareResortGrounds.BULB
	var me := t.mate("father").stand(at+Vector3(1.9,0,1.),-120.)
	me.watch(he.eyes)
	he.watch(func() -> Vector3: return at+Vector3(0,.15,-.8))
	t.shot(at+Vector3(2.4,1.,-2.2),at+Vector3(.4,.55,.1),42.)
	await t.say(boy,"할아버지, 꽃을 왜 땅에 묻어요?")
	await t.say(he,"구근이란다. 겨울 동안 묻어 두면 봄에 올라오지.")
	boy.watch(he.eyes)
	await t.say(boy,"깜깜한데 안 무서워요?")
	await t.say(he,"깊이 묻을수록 따뜻하단다.")
	# 흙을 덮은 손이 두 번 토닥인다. 첫날 밤의 내 손과 똑같다.
	var soil := at+Vector3(.05,.2,-1.1)
	var tap := func(_n: float) -> Vector3:
		var s: float = t.clock-float(t.shot_now.from)-.7
		return soil+Vector3(0,.05+.13*(absf(cos(s*PI/.42)) if s>0. and s<.84 else 1.),0)
	he.acting.hold.r = [[-1.,1e9,.01,tap]]
	t.shot(soil+Vector3(1.,.55,-.75),soil+Vector3(0,.12,.12),36.)
	await t.after(.7)
	HareStoryBank.play(t,"pat",0.,soil)
	await t.after(1.5)
	t.shot(me.eyes()+Vector3(-1.5,-.1,-.8),me.eyes()-Vector3(0,.12,0),30.)
	await t.after(1.3)
	he.acting.hold.r = []
	he.watch(boy.eyes)
	t.shot(at+Vector3(2.4,1.,-2.2),at+Vector3(.4,.55,.1),42.)
	await t.say(he,"자, 사탕. 아빠 것도 하나.")
	await t.say(boy,"감사합니다!")
	boy.watch(func() -> Vector3: return at+Vector3(0,.2,-2.6))
	t.shot(at+Vector3(1.5,1.75,-1.),at+Vector3(-.1,.1,-2.7),52.)
	await t.say(boy,"아빠, 구멍이 세 개 남았어. 우리도 셋인데!")
	he.watch(me.eyes)
	await t.after(.4)

const BLOCK := Vector3(1.,Y+.35,20.75)

func swim() -> void:
	t.clear()
	t.resort.hour(1.)
	bathers()
	var boy := t.mate("child","diver")
	t.titles["diver"] = HareResortTale.BOY
	boy.stand(BLOCK,180.)
	swim_cap(boy)
	boy.watch(func() -> Vector3: return t.body.now.origin)
	var her := t.mate("mother").stand(Vector3(3.6,Y,21.3),210.,"Idle_Loop",true)
	her.watch(boy.eyes)
	t.play_from(Vector3(-3.4,HareResortGrounds.DEEP+.05,15.4),-120.)
	t.goal = "하루를 받아 준다"
	t.why = "뛰어들 테니 받아 달라고 한다"
	t.bright(.7)
	t.murmur(boy,"아빠! 나 뛴다! 받아!")
	var spot := Vector3(1.,HareResortGrounds.DEEP,18.6)
	for n in 2:
		if n==0:
			await t.reach(spot,1.5)
		await t.press(Vector3.INF,"두 팔을 벌린다")
		if n==1:
			# 이번에는 멀리서 달려온다.
			t.murmur(boy,"이번엔 진짜 멀리서!")
			boy.go([Vector3(1.,Y,21.5),Vector3(1.,Y,23.6)],true,180.)
			await t.after(1.7)
			boy.go([Vector3(1.,Y,21.5),BLOCK],true)
			await t.after(.75)
		await leap(boy,n)
		if n<1:
			await t.say(boy,"한 번 더!")
			boy.go([Vector3(2.,Y-1.,19.4),Vector3(2.4,Y,20.6),BLOCK],false,180.)
			boy.play("Swim_Fwd_Loop")
			await t.after(1.)
			boy.play("Jog_Fwd_Loop")
			while t.clock<boy.arrive and not t.leap:
				await t.get_tree().process_frame
			boy.play("Idle_Loop")
	t.film()
	var me := t.mate("father_swim" if HareTaleMate.dressed("father_swim") else "father","dad").stand(spot+Vector3(-.2,0,0),20.)
	t.titles["dad"] = HareResortTale.ME
	boy.stand(spot+Vector3(.2,.28,.16),20.)
	me.watch(her.eyes)
	boy.watch(her.eyes)
	t.shot(her.eyes()+Vector3(-.3,-.15,-.3),spot+Vector3(0,1.35,0),36.)
	await t.say(her,"둘 다 여기 봐!")
	t.shot(her.eyes()+Vector3(-.3,-.35,-.3),spot+Vector3(-.5,1.5,-.9),42.,3.,her.eyes()+Vector3(-.5,-.4,-.6))
	# 번쩍한 다음, 떠들던 손님들이 모두 이쪽을 보고 서 있다. 아무도 웃지 않는다.
	for one in stare_from_water():
		one.watch(her.eyes)
		one.turn_to(her.at())
	# 사진 한 장
	t.curtain.color = Color(1,1,1,.95)
	await t.after(.08)
	await t.bright(.7)
	t.curtain.color = Color(0,0,0,0)
	HareStoryAir.of(t).hush(.05)
	await t.after(1.9)
	HareStoryAir.of(t).back(1.)
	await t.say(boy,"아빠는 한 번도 안 놓쳤어.")
	await t.dark(.6)

## 머리를 따라다니는 하얀 수영모와 물안경
func swim_cap(one: HareTaleMate) -> void:
	var cap := Node3D.new()
	t.add_child(cap)
	t.things.append(cap)
	var dome := MeshInstance3D.new()
	var form := SphereMesh.new()
	form.radius = .5
	form.height = .5
	form.is_hemisphere = true
	form.radial_segments = 14
	form.rings = 8
	dome.mesh = form
	dome.scale = Vector3(.27,.34,.3)
	dome.position = Vector3(0,.128,.005)
	dome.material_override = HareResortKit.paint(Color(.95,.95,.93),0.)
	cap.add_child(dome)
	for side: float in [-1.,1.]:
		HareResortClaw.part(cap,Vector3(.05,.03,.02),Vector3(side*.034,.145,.112),Color(.1,.35,.75))
	HareResortClaw.part(cap,Vector3(.21,.016,.2),Vector3(0,.148,.01),Color(.1,.12,.16))
	while is_instance_valid(cap) and cap.is_inside_tree() and is_instance_valid(one.who):
		cap.visible = one.who.visible
		cap.global_transform = one.acting.frame("Head")
		await t.get_tree().process_frame

## 단에서 뛰어 아빠 품으로 떨어진다.
func leap(boy: HareTaleMate,n: int) -> void:
	var p := t.body.global_position
	var ahead := Vector3(-sin(t.body.look.x),0,-cos(t.body.look.x))
	var to := p+(ahead if ahead.z>.3 else Vector3(0,0,1))*.62+Vector3(0,.18,0)
	var from := boy.at()
	var long := .85+.12*n
	var start := t.clock
	t.body.busy = 1e6
	boy.play("Dance_Loop",1.4,.1)
	t.murmur(boy,["간다아!","꺄아!","아빠아!"][n])
	while t.clock-start<long and not t.leap:
		var k := (t.clock-start)/long
		boy.acting.path = [[0.,from.lerp(to,k)+Vector3(0,(1.1+.25*n)*4.*k*(1.-k),0),180.]]
		var see := boy.at()+Vector3(0,.7,0)-t.body.camera.global_position
		t.body.look.x = lerp_angle(t.body.look.x,atan2(-see.x,-see.z),.12)
		t.body.look.y = lerpf(t.body.look.y,clampf(atan2(see.y,Vector2(see.x,see.z).length()),-.5,.6),.12)
		await t.get_tree().process_frame
	boy.acting.path = [[0.,to,rad_to_deg(t.body.look.x)]]
	boy.play("Idle_Loop",1.,.1)
	HareStoryBank.play(t,"plunge",2.,to)
	HareStoryBank.play(t,"laugh",0.,to)
	t.body.kick_speed += Vector2(1.4,.4)
	splash(to)
	await t.after(1.1)
	t.body.busy = 0.

func splash(at: Vector3) -> void:
	var drops := []
	for i in 16:
		var a := i*2.4
		drops.append([t.thing(Vector3(at.x,HareResortGrounds.WATER,at.z),Vector3.ONE*(.02+.014*(i%3)),Color(.8,.95,1.),i*30.,.4),Vector3(cos(a)*(1.+.2*(i%4)),2.4+.5*(i%5),sin(a)*(1.+.2*(i%4)))])
	var start := t.clock
	while t.clock-start<.9:
		var s := t.clock-start
		for one: Array in drops:
			if is_instance_valid(one[0]):
				one[0].position = Vector3(at.x,HareResortGrounds.WATER,at.z)+one[1]*s-Vector3(0,4.9*s*s,0)
		await t.get_tree().process_frame
	for one: Array in drops:
		if is_instance_valid(one[0]):
			one[0].visible = false

const SEAT := Vector3(-7.4,Y,2.3)

func diners() -> void:
	t.mate("lady").stand(Vector3(-.72,Y,-3.9),0.,"Sitting_Talking_Loop").watch(t.mate("oldman").eyes)
	t.mate("oldman").stand(Vector3(-.72,Y,-2.35),180.,"Sitting_Idle_Loop").watch(t.mate("lady").eyes)
	t.mate("judge").stand(Vector3(3.6,Y,1.6),0.,"Sitting_Idle_Loop")
	t.mate("lady2").stand(Vector3(3.6,Y,3.2),180.,"Sitting_Talking_Loop").watch(t.mate("judge").eyes)
	t.roam(t.mate("staff"),[[Vector3(11.4,Y,1.6),90.,"Interact",4.],[Vector3(5.2,Y,-1.6),-30.,"Idle_Loop",3.],[Vector3(9.4,Y,4.6),0.,"Interact",4.]])

func dinner() -> void:
	t.clear()
	t.resort.hour(.42)
	diners()
	var voice := t.bed("bed_karaoke",HareResortRooms.STAGE+Vector3(0,1.,0),0.,7.)
	t.titles["drunk"] = "얼큰한 손님"
	var drunk := t.mate("drunk").stand(HareResortRooms.STAGE+Vector3(.75,0,0),90.,"Dance_Loop")
	mic(drunk)
	var her := t.mate("mother").stand(SEAT+Vector3(-.32,0,-.74),0.,"Sitting_Idle_Loop")
	var boy := t.mate("child").stand(SEAT+Vector3(.32,0,-.72),0.,"Sitting_Talking_Loop")
	boy.watch(drunk.eyes)
	her.watch(drunk.eyes)
	t.play_from(Vector3(6.4,Y+.05,-1.2),-75.)
	t.goal = "저녁을 담아 온다"
	t.why = "하루가 배고프다고 한다"
	t.bright(.8)
	t.murmur(drunk,"♪ 북쪽 항구에~ 눈이 오면~")
	var got := [0]
	var trays := []
	for i in 6:
		trays.append({"at":HareResortRooms.BUFFET+Vector3(-.2,.95,-2.4+i*.95),"text":["카레(단맛)","카레(중간 매운맛)","밥","카레(일식)","카레(양식)","밥"][i]+" 담기","do":func() -> void:
			got[0] = 1})
	while got[0]==0 and not t.leap:
		t.beacon = HareResortRooms.BUFFET+Vector3(0,1.3,0)
		t.touch(trays)
		await t.get_tree().process_frame
	t.leap = false
	t.guide.hint = ""
	t.offer = Callable()
	t.goal = "가족에게 가져간다"
	await t.reach(SEAT+Vector3(1.1,0,0),1.7)
	t.film()
	# 셋이 앉은 상
	var me := t.mate("father").stand(SEAT+Vector3(-.32,0,.76),180.,"Sitting_Idle_Loop")
	me.watch(boy.eyes)
	for p: Vector3 in [Vector3(-.32,.74,-.22),Vector3(.32,.74,-.22),Vector3(-.32,.74,.22)]:
		t.thing(SEAT+p,Vector3(.2,.02,.2),Color(.94,.93,.9))
		t.thing(SEAT+p+Vector3(.03,.02,0),Vector3(.1,.02,.13),Color(.5,.27,.07))
	t.shot(SEAT+Vector3(1.9,1.35,.6),SEAT+Vector3(-.2,.95,-.1),46.)
	await t.say(boy,"카레다!")
	# 얼큰한 손님이 마이크를 들고 내려온다.
	drunk.go([HareResortRooms.STAGE+Vector3(1.7,-.28,.2),SEAT+Vector3(-1.5,0,-.5)],false,70.)
	drunk.watch(her.eyes)
	await t.after(1.4)
	her.watch(drunk.eyes)
	t.shot(SEAT+Vector3(1.4,1.5,-1.7),SEAT+Vector3(-1.1,1.2,-.4),44.)
	await t.say(drunk,"자, 다음은 이쪽 사모님! 한 곡 하셔야지!")
	await t.say(her,"네? 저요? 아유, 저 노래 못 해요.")
	await t.say(boy,"엄마 노래해! 엄마!")
	await t.dark(.3)
	# 아내가 노래하고 나는 탬버린을 친다.
	drunk.stand(SEAT+Vector3(1.5,0,-.4),-80.,"Dance_Loop")
	drunk.watch(her.eyes)
	her.stand(HareResortRooms.STAGE+Vector3(.75,0,.1),90.,"Dance_Loop")
	her.play("Dance_Loop",.55)
	her.watch(func() -> Vector3: return t.body.now.origin)
	mic(her)
	boy.stand(SEAT+Vector3(-1.1,0,.9),-90.,"Dance_Loop")
	t.play_from(SEAT+Vector3(-.9,.05,-.2),90.)
	t.goal = "탬버린을 친다"
	t.why = "아내가 노래한다"
	t.bright(.4)
	var song := ["♪ 돌아오는 배에~ 불을 켜고~","♪ 당신 이름을~ 불러 보네~","♪ 라라라~ 뒤는 몰라요~"]
	var struck := [0]
	var beat := func() -> void:
		struck[0] += 1
		HareStoryBank.play(t,"tambourine")
		t.body.kick_speed += Vector2(.35,.15*(1. if struck[0]%2 else -1.))
		if struck[0]==4:
			t.murmur(boy,"아빠 박자 다 틀려!")
	var line := 0
	var from := t.clock
	t.offer = beat
	while struck[0]<7 and t.clock-from<14. and not t.leap:
		t.guide.hint = "E  탬버린"
		if t.clock-from>line*4.2 and line<3:
			t.murmur(her,song[line])
			line += 1
		await t.get_tree().process_frame
	t.leap = false
	t.guide.hint = ""
	t.offer = Callable()
	t.film()
	me.stand(SEAT+Vector3(-.9,0,-.2),-90.)
	me.watch(her.eyes)
	drunk.stand(SEAT+Vector3(-.75,0,.62),-105.)
	drunk.watch(her.eyes)
	t.shot(HareResortRooms.STAGE+Vector3(1.4,1.5,.9),SEAT+Vector3(-.8,1.4,.2),40.)
	voice.volume_db -= 8.
	await t.say(drunk,"하라다도 이 노래 좋아했는데.")
	me.watch(drunk.eyes)
	await t.say(me,"…우리 회사 하라다 씨요?")
	await t.say(drunk,"예. 여름에 가족이랑 여기 왔다 간다더니, 연락이 없네. 전화도 안 받고.")
	me.watch(func() -> Vector3: return HareResortRooms.STAGE+Vector3(2.,.9,-1.2))
	t.shot(me.eyes()+Vector3(-1.6,-.05,-.35),me.eyes()-Vector3(0,.12,0),28.)
	await t.after(1.8)
	await t.say(drunk,"사모님! 한 곡 더!")
	await t.after(.6)
	await t.dark(.7)

func mic(one: HareTaleMate) -> void:
	one.acting.hold.r = [[-1.,1e9,.01,func(_n: float) -> Vector3: return one.acting.spot("Head")+one.who.global_basis.orthonormalized()*Vector3(-.03,-.02,.17)]]
	var stick := Node3D.new()
	HareResortClaw.part(stick,Vector3(.03,.12,.03),Vector3(0,-.02,0),Color(.12,.12,.13))
	HareResortClaw.part(stick,Vector3(.05,.05,.05),Vector3(0,.06,0),Color(.6,.6,.62))
	t.carry_in_hand(one,stick)

# --- 밤바다 ---

## 막대 불꽃 하나. 켜 두면 끝에서 불똥이 튄다.
class Spark extends Node3D:
	var bits: Array[MeshInstance3D] = []
	var light := OmniLight3D.new()
	var on := false
	var voice: AudioStreamPlayer3D
	func _ready() -> void:
		HareResortClaw.part(self,Vector3(.005,.36,.005),Vector3(0,.1,0),Color(.85,.7,.6))
		light.omni_range = 4.2
		light.light_color = Color(1.,.72,.36)
		light.position.y = .3
		light.light_energy = 0.
		add_child(light)
		for i in 14:
			var bit := HareResortClaw.part(self,Vector3(.012,.012,.012),Vector3.ZERO,Color.WHITE)
			bit.material_override = HareResortKit.paint(Color(1.,.8,.45),4.)
			bit.visible = false
			bits.append(bit)
	func fire(yes: bool) -> void:
		on = yes
		for one in bits:
			one.visible = yes
		if yes and not voice:
			voice = HareStoryBank.loop(self,"sparkler",global_position,0.,1.5)
		elif not yes and voice:
			voice.queue_free()
			voice = null
	func _process(_dt: float) -> void:
		light.light_energy = (1.6+randf()*.9) if on else move_toward(light.light_energy,0.,.25)
		if on:
			for one in bits:
				one.position = Vector3(0,.29,0)+Vector3(randfn(0.,1.),randfn(0.,1.),randfn(0.,1.)).normalized()*randf()*.17

func give_spark(one: HareTaleMate) -> Spark:
	one.acting.hold.r = [[-1.,1e9,.01,func(_n: float) -> Vector3: return one.acting.spot("spine_03")+one.who.global_basis.orthonormalized()*Vector3(-.14,-.05,.36)]]
	var made := Spark.new()
	t.carry_in_hand(one,made)
	return made

func sparklers() -> void:
	t.clear()
	t.resort.hour(0.)
	var at := HareResortGrounds.SHORE
	t.bed("bed_sea",at+Vector3(0,0,8.),2.,12.)
	var her := t.mate("mother").stand(at+Vector3(.95,0,.35),205.)
	var boy := t.mate("child").stand(at+Vector3(.12,0,.7),180.)
	her.watch(boy.eyes)
	boy.watch(func() -> Vector3: return t.body.now.origin)
	var hers := give_spark(her)
	var his := give_spark(boy)
	# 멀리서 물가를 걷는 두 사람
	t.roam(t.mate("lady3"),[[Vector3(-14.,-16.4,58.),90.,"Idle_Loop",4.],[Vector3(-26.,-16.4,58.4),-90.,"Idle_Loop",6.]])
	t.roam(t.mate("young"),[[Vector3(-14.7,-16.35,57.2),90.,"Idle_Loop",4.],[Vector3(-26.7,-16.35,57.6),-90.,"Idle_Loop",6.]])
	var moon := t.resort.lamp(at+Vector3(-3.,5.,1.),22.,2.4,Color(.55,.68,1.))
	t.things.append(moon)
	t.play_from(at+Vector3(0,.05,-1.15),180.)
	var mine := Spark.new()
	t.body.camera.add_child(mine)
	t.things.append(mine)
	mine.position = Vector3(.24,-.34,-.62)
	mine.rotation = Vector3(-.35,0,-.2)
	t.goal = "막대 불꽃에 불을 붙인다"
	t.why = "먼저 꺼지는 사람이 소원을 말하기로 했다"
	t.bright(1.)
	t.murmur(boy,"먼저 꺼지는 사람이 소원 말하기!")
	await t.press(Vector3.INF,"불 붙이기")
	t.goal = "막대 불꽃을 들고 있는다"
	for one: Spark in [mine,his,hers]:
		one.fire(true)
		await t.after(.35)
	await t.after(2.4)
	his.fire(false)
	boy.watch(func() -> Vector3: return his.global_position)
	await t.say(boy,"아, 내 거 꺼졌다! 음… 나는, 셋이 또 오기.")
	boy.watch(her.eyes)
	await t.after(.6)
	hers.fire(false)
	await t.say(boy,"엄마는?")
	await t.say(her,"엄마는 하루가 당근 먹는 거.")
	await t.say(boy,"그런 거 말고!")
	boy.watch(func() -> Vector3: return t.body.now.origin)
	her.watch(func() -> Vector3: return t.body.now.origin)
	await t.after(1.2)
	mine.fire(false)
	# 불이 꺼지니 두 사람 뒤 물가에 직원 셋이 나란히 서서 이쪽을 보고 있다. 아무도 말하지 않는다.
	for i in 3:
		t.mate(["keeper","staff","staff"][i],"shore%d"%i).stand(at+Vector3(-3.6+i*.95,-.42,5.4+.2*i),165.,"Idle_Loop").watch(func() -> Vector3: return t.body.now.origin)
	await t.after(1.2)
	await t.say(boy,"아빠는?")
	t.goal = ""
	t.why = ""
	# 대답하지 못한다. 파도 소리만 난다.
	await t.after(2.6)
	await t.say(her,"아빠는 내일 말해 준대.")
	await t.after(1.)
	await t.dark(1.)

# --- 금요일 밤 ---

const UP := 7.8

## 셋이 누운 방. 아들이 가운데다.
func tucked() -> Array:
	var me := t.mate("father").lie(Vector3(30.65,UP+.62,-7.08),90.)
	var boy := t.mate("child").lie(Vector3(31.05,UP+.62,-6.42),90.)
	var her := t.mate("mother").lie(Vector3(30.65,UP+.62,-5.2),90.)
	# 손은 이불 속에 넣는다. 자리는 눕히기 전, 서 있는 몸을 기준으로 적는다.
	for one: Array in [[me,-7.08],[her,-5.2]]:
		for side: Array in [["r",.24],["l",-.24]]:
			var hand := Vector3(30.68,UP+.62+.84,one[1]+side[1])
			one[0].acting.hold[side[0]] = [[-1.,1e9,.01,func(_n: float) -> Vector3: return hand]]
	# 이불은 바닥에 깔린 데와 몸 위로 솟은 데가 다르다.
	for z: float in [-6.75,-5.05]:
		t.thing(Vector3(31.15,UP+.545,z),Vector3(1.4,.09,1.36),Color(.72,.6,.5))
	for one: Array in [[-7.08,1.5,.48,.62,30.65],[-6.42,.95,.36,.48,31.05],[-5.2,1.5,.48,.6,30.65]]:
		var cover := t.thing(Vector3(one[4]-.27+one[1]*.5,UP+.6,one[0]),Vector3.ONE,Color(.76,.64,.53))
		var form := CapsuleMesh.new()
		form.radius = .5
		form.height = 2.4
		form.radial_segments = 12
		form.rings = 3
		cover.mesh = form
		cover.basis = Basis(Vector3(0,one[1]/2.4,0),Vector3(one[2],0,0),Vector3(0,0,-one[3]))
	return [me,boy,her]

func asleep() -> void:
	t.clear()
	t.film()
	t.resort.hour(0.)
	var f := tucked()
	# 욕실 쪽 작은 등만 켜져 있다.
	t.shot(Vector3(29.,UP+1.5,-3.),Vector3(31.8,UP+.6,-6.4),50.,6.,Vector3(29.3,UP+1.35,-3.4))
	await t.bright(1.2)
	await t.after(2.6)
	HareStoryAir.of(t).hush(.05)
	await t.after(.9)
	HareStoryBank.play(t,"knock_bed",0.,Vector3(31.2,UP+.1,-6.7))
	t.shot(Vector3(30.6,UP+1.25,-7.7),Vector3(32.1,UP+.72,-6.8),44.)
	await t.after(2.4)
	await t.say(f[1],"…아빠. 밑에서 소리 났어.")
	await t.say(f[0],"배관이야. 물 내려가는 소리.")
	await t.say(f[1],"두 번 났는데.")
	await t.after(.8)
	f[0].hide()
	t.play_from(Vector3(29.75,UP+.05,-6.5),-90.)
	t.goal = "침대 밑을 본다"
	t.why = "하루가 무서워한다"
	await t.press(Vector3(30.5,UP+.15,-6.7),"침대 밑 보기",1.4)
	t.film()
	t.shot(Vector3(29.9,UP+.1,-6.7),Vector3(32.,UP+.1,-6.75),58.)
	await t.after(2.2)
	t.play_from(Vector3(29.75,UP+.05,-6.5),-90.)
	await t.say(f[1],"아빠, 나 물.")
	t.goal = "복도 자판기에서 물을 뽑아 온다"
	t.why = "하루가 목마르다고 한다"
	HareStoryAir.of(t).back(3.)
	var seen := false
	var got := [false]
	var rows := [{"at":HareResortRooms.VEND+Vector3(0,1.1,.6),"text":"물 뽑기","far":1.9,"do":func() -> void: got[0] = true}]
	while not got[0] and not t.leap:
		t.beacon = HareResortRooms.VEND+Vector3(0,1.3,.6)
		t.touch(rows)
		if not seen and t.body.global_position.x>36.4:
			seen = true
			t.murmur(HareResortTale.THINK,"산 쪽에 불이 하나 켜져 있다. 아무도 안 산다고 했는데.")
		await t.get_tree().process_frame
	t.leap = false
	t.guide.hint = ""
	t.offer = Callable()
	HareStoryBank.play(t,"trunk",-4.,HareResortRooms.VEND+Vector3(0,.3,.5))
	# 돌아서면 우리 방 문 앞에 둘이 있다.
	var a := t.mate("staff").stand(Vector3(28.95,UP,-11.25),10.,"Fixing_Kneeling")
	var b := t.mate("keeper").stand(Vector3(29.95,UP,-11.45),-20.)
	a.watch(func() -> Vector3: return Vector3(29.3,UP+.9,-10.5))
	b.watch(func() -> Vector3: return Vector3(29.3,UP+1.9,-10.5))
	var tape_ := t.thing(Vector3(29.35,UP+.95,-10.62),Vector3(1.,.022,.006),Color(1.,.82,.1),0.,.35)
	t.goal = "방으로 돌아간다"
	t.why = ""
	var talk := [[a,"폭, 구십."],[b,"구십. 관이 팔십이니까 빠지겠네."],[a,"아이 건요?"],[b,"아이 건 접으면 돼."]]
	var n := 0
	var next := t.clock+.6
	while not t.leap and t.body.global_position.x>33.6:
		t.beacon = Vector3(29.35,UP+1.2,-10.9)
		if t.body.global_position.x<43. and t.clock>next and n<talk.size():
			t.murmur(talk[n][0],talk[n][1])
			n += 1
			next = t.clock+2.5
		await t.get_tree().process_frame
	t.leap = false
	# 둘이 동시에 이쪽을 본다. 웃으며 인사하고 계단 쪽으로 간다.
	t.tell.hush()
	for one: HareTaleMate in [a,b]:
		one.play("Idle_Loop",1.,.5)
		one.turn_to(t.body.global_position)
		one.watch(func() -> Vector3: return t.body.now.origin)
	await t.after(1.5)
	tape_.visible = false
	await t.say(b,"문이 뻑뻑하다고 하셔서요. 편히 주무십시오.")
	a.watch()
	b.watch()
	a.go([Vector3(26.,UP,-11.3),Vector3(19.,UP,-11.3)])
	b.go([Vector3(27.,UP,-11.6),Vector3(19.,UP,-11.6)])
	t.murmur(HareResortTale.THINK,"그런 말 한 적 없는데.")
	await t.reach(Vector3(29.35,UP,-9.6),1.1)
	await t.dark(1.)

# --- 토요일 낮 ---

func arcade() -> void:
	t.clear()
	t.resort.hour(1.)
	var claw := t.resort.rooms.claw
	var face := HareResortRooms.CLAW
	var boy := t.mate("child").stand(face+Vector3(-.85,0,.42),80.,"Idle_Loop")
	boy.watch(func() -> Vector3: return face+Vector3(0,1.,0))
	t.roam(t.mate("mother"),[[Vector3(15.5,Y,-2.45),-90.,"Interact",7.],[Vector3(15.6,Y,-.2),-90.,"Interact",6.]])
	t.roam(t.mate("young"),[[Vector3(18.2,Y,3.7),90.,"Interact",30.]])
	t.play_from(Vector3(17.,Y+.05,-4.3),170.)
	t.goal = "하루에게 인형을 뽑아 준다"
	t.why = "토요일 아침. 저 여우가 갖고 싶다고 한다"
	t.bright(.8)
	t.murmur(boy,"아빠! 여우! 저 여우 뽑아 줘!")
	await t.press(face+Vector3(-.4,1.,0),"동전 넣기",1.7)
	t.film()
	t.mate("father").hide()
	t.shot(face+Vector3(-1.25,1.62,0),face+Vector3(0,1.22,0),40.)
	boy.stand(face+Vector3(-.62,0,.62),110.)
	var won := false
	t.goal = "집게를 여우 위로 옮긴다"
	var tries := 0
	while not won and not t.skipping:
		tries += 1
		won = await grab(claw,boy,tries)
	t.goal = ""
	claw.held = false
	claw.prize.visible = false
	HareStoryBag.put("doll","여우 인형","토요일 아침, 오락실에서 뽑아 준 인형. 하루가 안고 다닌다.","thing")
	fox_for(boy)
	boy.turn_to(face+Vector3(-1.5,0,0))
	boy.watch(func() -> Vector3: return face+Vector3(-1.5,1.4,0))
	boy.play("Dance_Loop",1.3)
	t.shot(face+Vector3(-1.7,1.15,.3),face+Vector3(-.62,.85,.62),42.)
	HareStoryBank.play(t,"laugh")
	await t.say(boy,"아빠 최고! 얘 이름은 콘이야. 어디든 데리고 다닐 거야.")
	await t.after(.5)
	await t.dark(.5)

## 아들이 안고 있는 여우
func fox_for(boy: HareTaleMate) -> void:
	var doll := Node3D.new()
	HareResortClaw.fox(doll)
	boy.acting.hold.r = [[-1.,1e9,.01,func(_n: float) -> Vector3: return boy.acting.spot("spine_03")+boy.who.global_basis.orthonormalized()*Vector3(-.03,-.08,.17)]]
	t.carry_in_hand(boy,doll)

## 집게를 옮겨 한 번 내린다. 셋째 판에는 살짝 비껴도 걸린다.
func grab(claw: HareResortClaw,boy: HareTaleMate,tries: int) -> bool:
	claw.spot = HareResortClaw.HOLE
	claw.open(1.)
	claw.aim(0.)
	t.guide.visible = true
	var from := t.clock
	var down := false
	while not down and not t.skipping:
		t.guide.hint = "WASD  집게 옮기기     E  내리기"
		var by := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		by += Vector2(Input.get_joy_axis(0,JOY_AXIS_LEFT_X),Input.get_joy_axis(0,JOY_AXIS_LEFT_Y))*(1. if absf(Input.get_joy_axis(0,JOY_AXIS_LEFT_X))+absf(Input.get_joy_axis(0,JOY_AXIS_LEFT_Y))>.3 else 0.)
		claw.slide(by.limit_length(1.)*t.get_process_delta_time()*.24)
		down = t.clock-from>.4 and (Input.is_physical_key_pressed(KEY_E) or Input.is_joy_button_pressed(0,JOY_BUTTON_X)) or t.clock-from>25.
		await t.get_tree().process_frame
	t.guide.hint = ""
	t.guide.visible = false
	var near := claw.close_to()
	var hit := near<.075 or tries>2 and near<.2 or tries>3
	if hit and near>.03:
		claw.spot = claw.prize_at
	await move(claw,0.,1.,1.)
	for k in 8:
		claw.open(1.-k/8.)
		await t.after(.03)
	claw.held = hit
	await t.after(.2)
	await move(claw,1.,0.,1.2)
	if not hit:
		await t.say(boy,["아깝다! 조금 더 옆!","아빠, 여우 머리 위에서!","한 번만 더!"][mini(tries-1,2)])
		return false
	t.murmur(boy,"잡았다! 잡았다!")
	var a := claw.spot
	var start := t.clock
	while t.clock-start<1.6 and not t.skipping:
		claw.spot = a.lerp(HareResortClaw.HOLE,(t.clock-start)/1.6)
		claw.aim(.04*sin(t.clock*9.))
		await t.get_tree().process_frame
	claw.held = false
	claw.open(1.)
	HareStoryBank.play(t,"cloth",4.)
	start = t.clock
	while t.clock-start<.4 and not t.skipping:
		claw.prize.position.y -= t.get_process_delta_time()*2.
		await t.get_tree().process_frame
	return true

func move(claw: HareResortClaw,from: float,to: float,seconds: float) -> void:
	var start := t.clock
	while t.clock-start<seconds and not t.skipping:
		claw.aim(lerpf(from,to,(t.clock-start)/seconds))
		await t.get_tree().process_frame
	claw.aim(to)

func exhibition() -> void:
	t.clear()
	t.resort.hour(1.)
	var rooms := t.resort.rooms
	var table_at := HareResortRooms.MODEL
	var boy := t.mate("child").stand(table_at+Vector3(-.5,0,1.45),180.)
	fox_for(boy)
	boy.watch(func() -> Vector3: return table_at+Vector3(-.3,.9,0))
	t.roam(t.mate("mother"),[[Vector3(-15.4,0,-6.6),180.,"Idle_Loop",8.],[Vector3(-18.,0,-6.9),180.,"Idle_Loop",8.]])
	t.play_from(Vector3(-12.6,.05,-5.2),90.)
	t.goal = "마을 모형의 단추를 눌러 본다"
	t.why = "하루가 불을 다 켜 달라고 한다"
	t.bright(.7)
	t.murmur(boy,"아빠, 이거 누르면 집에 불 들어온대!")
	var names := ["마을 어귀","우물","학교","윗골목","다랑이 밭","신사"]
	var lit := {}
	var rows := []
	for i in 6:
		var n := i
		rows.append({"at":rooms.buttons[i],"far":1.7,"wide":26.,"text":names[i],"when":func() -> bool: return not lit.has(n),"do":func() -> void:
			lit[n] = true
			HareStoryBank.play(t,"tile",-8.,rooms.buttons[n],1.6)
			if rooms.press_button(n):
				if lit.size()==2:
					t.murmur(boy,"여기 살던 사람들은 다 어디 갔어?")
			else:
				await t.say(boy,"신사는 왜 불이 안 켜져?")})
	while (lit.size()<3 or not lit.has(5)) and not t.leap:
		t.beacon = table_at+Vector3(1.05,1.2,1.) if lit.size()>=3 else table_at+Vector3(0,1.2,1.)
		t.touch(rows)
		await t.get_tree().process_frame
	t.leap = false
	t.goal = "벽에 적힌 이름을 읽는다"
	t.why = "산사태로 죽은 사람들이라고 한다"
	await t.press(Vector3(-19.7,1.5,-3.4),"이름 읽기",1.7)
	await t.tell.read_sheet("산사태 희생자","오카모토 다케시   61세\n오카모토 지에   58세\n사카이 요시오   73세\n…\n미나세 사요   36세\n미나세 치사   9세\n…\n\n카사네 마을, 스물여섯 집","paper")
	HareStoryBag.mark("minase_names")
	await t.say(HareResortTale.THINK,"미나세. …그 남자의 아내하고 딸이다.")
	await t.say(boy,"아빠? 손이 차.")
	await t.dark(.6)

func hide_and_seek() -> void:
	t.clear()
	t.resort.hour(1.)
	var f := family()
	for i in [2,3,4]:
		f[i].hide()
	f[0].stand(Vector3(6.8,HALL,-5.4),160.,"Idle_Loop",true)
	f[1].stand(Vector3(8.4,HALL,-6.6),-90.)
	fox_for(f[1])
	t.play_from(Vector3(11.4,HALL+.05,-6.5),90.)
	t.goal = "아들을 따라간다"
	t.why = "점심 먹기 전에 놀이방에 들르기로 했다"
	t.bright(.6)
	t.murmur(f[1],"아빠! 여기 놀이방 엄청 커!")
	await t.lead(f[1],[Vector3(3.7,HALL,-6.9),Vector3(3.5,HALL,-9.6)],["빨리!","아빠, 여기!"])
	t.goal = ""
	t.why = ""
	await t.say(f[1],"숨바꼭질하자. 아빠가 술래! 진짜 어려운 데 숨을 거야!")
	await t.dark(.5)
	await t.say(HareResortTale.ME,"하나, 둘, …열.",1.6)
	# 맨 밑 구석. 밤에 이 길로 다시 온다.
	var nook := t.ROOM+Vector3(-6.45,0,.95)
	f[1].stand(nook,170.,"Crouch_Idle_Loop")
	f[1].watch(func() -> Vector3: return t.ROOM+Vector3(-6.6,.45,-1.2))
	t.put(t.ROOM+Vector3(-4.2,.05,7.6),20.)
	t.goal = "맨 밑 구석에 숨은 아들을 찾는다"
	t.why = "웃음소리도 안 난다"
	t.bright(.4)
	var found := [false]
	hints(found,f[1],nook)
	await t.reach(nook,1.75,false,.8,HareBody.Pose.CROUCH)
	found[0] = true
	t.goal = ""
	t.why = ""
	# 부르면 바로 돌아보지 않는다. 통 안쪽을 보고 있다. 그 안에서 내다본 화면이다.
	t.film()
	var me := t.mate("father").stand(t.ROOM+Vector3(-5.35,0,1.5),-110.,"Crouch_Idle_Loop")
	me.watch(f[1].eyes)
	t.shot(t.ROOM+Vector3(-6.62,.52,-.75),t.ROOM+Vector3(-6.4,.62,.95),58.)
	await t.say(HareResortTale.ME,"하루, 찾았다.")
	await t.after(1.6)
	f[1].watch(me.eyes)
	await t.say(f[1],"아빠. 여기 통이 하나 더 있어.")
	await t.say(HareResortTale.ME,"거긴 들어가지 마. 깜깜하잖아.")
	await t.say(f[1],"안에서 바람이 나와.")
	await t.say(HareResortTale.HER,"둘 다 나와! 밥 먹자!")
	await t.dark(.5)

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

func lunch() -> void:
	t.clear()
	t.film()
	t.resort.hour(1.)
	diners()
	var me := t.mate("father").stand(SEAT+Vector3(-.32,0,.76),180.,"Sitting_Idle_Loop")
	var her := t.mate("mother").stand(SEAT+Vector3(-.32,0,-.74),0.,"Sitting_Idle_Loop")
	var boy := t.mate("child").stand(SEAT+Vector3(.32,0,-.72),0.,"Sitting_Idle_Loop")
	fox_for(boy)
	for p: Vector3 in [Vector3(-.32,.74,-.22),Vector3(.32,.74,-.22),Vector3(-.32,.74,.22)]:
		t.thing(SEAT+p,Vector3(.2,.02,.2),Color(.94,.93,.9))
		t.thing(SEAT+p+Vector3(.03,.02,0),Vector3(.1,.02,.13),Color(.5,.27,.07))
	me.watch(func() -> Vector3: return SEAT+Vector3(-.32,.8,.2))
	her.watch(boy.eyes)
	t.shot(SEAT+Vector3(2.1,1.3,.3),SEAT+Vector3(-.1,.95,-.1),44.)
	await t.bright(.6)
	await t.say(her,"또 카레네.")
	await t.after(.7)
	boy.watch(me.eyes)
	t.shot(me.eyes()+Vector3(.35,.05,.35),boy.eyes()-Vector3(0,.03,0),34.)
	await t.say(boy,"아빠, 아까 통 안에서 왜 나 불렀어?")
	me.watch(boy.eyes)
	t.shot(boy.eyes()+Vector3(.4,.12,-.3),me.eyes()-Vector3(0,.04,0),32.)
	HareStoryAir.of(t).hush(.1)
	await t.after(1.)
	await t.say(me,"…아빠는 밖에 있었는데.")
	t.shot(me.eyes()+Vector3(.35,.05,.35),boy.eyes()-Vector3(0,.03,0),30.)
	await t.say(boy,"안에서 불렀잖아. 하루야, 하고.")
	t.shot(SEAT+Vector3(2.1,1.3,.3),SEAT+Vector3(-.1,.95,-.1),40.)
	await t.after(1.4)
	await t.say(her,"둘이 또 짜고 장난치지.")
	HareStoryAir.of(t).back(2.)
	await t.after(.6)
	await t.dark(.5)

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
	await t.say(f[2],"산책로 좀 걷고 올게. 한 시간이면 돼.")
	await t.say(f[0],"하루가 놀이방에서 기다린대. 금방 와.")
	await t.say(f[2],"응. 금방 올게.")
	await t.dark(.35)
	f[2].hide()
	f[3].stand(Vector3(2.4,0,-19.4),215.,"Idle_Loop",true)
	t.play_from(Vector3(-1.6,.05,-7.),0.)
	t.goal = "차로 간다"
	t.why = "월요일이면 그 숲도 공사를 한다. 오늘 가 봐야 한다"
	t.beacon = Vector3(-3.4,1.2,-28.2)
	t.bright(.5)
	await t.reach(Vector3(0,0,-19.6),2.4,false)
	f[3].watch(func() -> Vector3: return t.body.now.origin)
	t.murmur(f[3],"다녀오십시오. 산은 일찍 어두워집니다.")
	await t.press(Vector3(-3.4,1.,-27.4),"차에 탄다",2.2)
	await t.dark(.8)
	return "leave"
