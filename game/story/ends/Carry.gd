class_name HareEndCarry extends HareResortTale
## 끝 하나: 파낸 시체를 잔치가 한창인 로비 한가운데로 끌고 들어간다. 기자의 생중계에 그대로 나가 아무도 덮지 못한다.
## 끌기와 기척은 직접 하고, 가운데에 닿은 뒤부터는 장면이다.
##     godot --path game res://story/flow/Story.tscn -- --end carry
const REAR := Vector3(0,0,-27.3)
const MIDDLE := Vector3(0,0,-13.4)
var cast_: HareResortLost
var load_ := HareBundle.new()
var hauling := false
var smeared := Vector3.INF
var smears := 0
var noticed := 0
var red := OmniLight3D.new()
var siren := false
var music: AudioStreamPlayer3D

func run() -> void:
	cast_ = HareResortLost.new(self)
	add_child(load_)
	add_child(red)
	red.light_color = Color(1.,.08,.05)
	red.omni_range = 16.
	red.visible = false
	red.position = Vector3(6.,2.2,-29.)
	await arrive()
	await drag_in()
	await seen()
	await found()
	await taken()
	over = true
	finished.emit("")

func _process(dt: float) -> void:
	super(dt)
	red.visible = siren
	red.light_energy = 5.*maxf(0.,sin(clock*7.))

func _physics_process(_dt: float) -> void:
	if not hauling:
		return
	var at := load_.middle()
	if not smeared.is_finite():
		smeared = at
	elif Vector2(at.x-smeared.x,at.z-smeared.z).length()>.55 and smears<46:
		# 대리석 위로 산 흙과 검은 물이 길게 남는다.
		var stain := HareStoryStain.drag(Vector3(smeared.x,.012,smeared.z)+(smeared-at)*Vector3(.6,0,.6),Vector3(at.x,.012+smears*.0002,at.z)-(smeared-at)*Vector3(.6,0,.6),.42,1.+smears*.37)
		add_child(stain)
		stain.fresh = .15
		smears += 1
		smeared = at

# --- 현관 앞. 트렁크를 연다 ---

func arrive() -> void:
	clear()
	resort.hour(.42)
	cast_.guests()
	cast_.desk_people()
	mate("mother").stand(Vector3(-10.6,0,-15.2),100.)
	mate("boss").stand(Vector3(-2.6,0,-10.4),200.,"Idle_Talking_Loop")
	mate("judge2").stand(Vector3(-1.5,0,-10.9),-80.)
	cast_.park(Vector3(0,0,-29.6),0.)
	cast_.car.wreck()
	var lie := Transform3D(Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP),Vector3(0,.16,-25.3))
	var boot := cast_.car.global_transform*Transform3D(Basis(Vector3.BACK,Vector3.RIGHT,Vector3.UP),Vector3(-.62,.55,1.6))
	load_.build(boot)
	load_.still(true)
	load_.fold(boot,1.5,1.7)
	load_.arms(boot,1.15,.9,.5)
	load_.visible = false
	play_from(Vector3(1.4,.05,-25.7),20.)
	await bright(.6)
	mate("judge").watch()
	goal = "트렁크를 연다"
	why = "이걸 보면 아무도 못 덮는다"
	await press(Vector3(0,.95,-27.3),"트렁크 열기",1.9)
	HareStoryBank.play(self,"trunk",0.,REAR+Vector3.UP)
	load_.visible = true
	var lid := create_tween()
	lid.tween_method(cast_.car.open_trunk,0.,1.,.7).set_trans(Tween.TRANS_SINE)
	await lid.finished
	await press(Vector3(0,.8,-27.6),"끌어내리기",2.)
	HareStoryBank.play(self,"slump",0.,REAR)
	var from := {}
	for label: String in load_.parts:
		from[label] = load_.parts[label].transform
	load_.fold(lie,.12,.1)
	load_.arms(lie,-1.2,.3)
	var to := {}
	for label: String in load_.parts:
		to[label] = load_.parts[label].transform
	body.busy = 1.
	var move := create_tween()
	move.tween_method(func(k: float) -> void:
		for label: String in load_.parts:
			var one: RigidBody3D = load_.parts[label]
			one.transform = (from[label] as Transform3D).interpolate_with(to[label],smoothstep(0.,1.,k))
			one.position.y += sin(k*PI)*.4,0.,1.,.9)
	await move.finished
	body.busy = 0.
	load_.still(false)
	HareStoryBank.play(self,"fall",0.,Vector3(0,.2,-26.))

# --- 로비로 끌고 들어간다 ---

func ankles() -> Vector3:
	var two := load_.grips()
	return (two[0]+two[1])*.5

func drag_in() -> void:
	goal = "로비 한가운데로 끌고 간다"
	why = "이걸 보면 아무도 못 덮는다"
	beacon = MIDDLE+Vector3(0,1.,.9)
	hauling = true
	while load_.middle().z<MIDDLE.z-2.3 and not leap:
		if body.act==HareBody.Act.HAUL:
			guide.hint = "WASD  끌기    E  놓기"
			offer = Callable()
		elif body.global_position.distance_to(ankles())<1.5:
			guide.hint = "E  발목 잡고 끌기"
			offer = func() -> void: body.haul.begin(load_)
		else:
			guide.hint = ""
			offer = Callable()
		notice(load_.middle().z)
		await get_tree().process_frame
	leap = false
	hauling = false
	guide.hint = ""
	offer = Callable()
	if body.act==HareBody.Act.HAUL:
		body.haul.drop()

## 로비가 차례로 알아차린다. 가까운 사람부터 말이 끊기고, 노래가 끊긴다.
func notice(z: float) -> void:
	if noticed==0 and z>-24.6:
		noticed = 1
		mate("keeper").go([Vector3(-3.2,0,-19.2)],false,40.)
		murmur(mate("keeper"),"손님, 짐은 저희가 들어 드리겠습니다.")
	elif noticed==1 and z>-22.4:
		noticed = 2
		mate("keeper").watch(ankles)
		murmur(mate("keeper"),"…손님.")
	elif noticed==2 and z>-20.4:
		noticed = 3
		HareStoryAir.of(self).hush(.05)
		for one in things:
			if one is AudioStreamPlayer3D:
				(one as AudioStreamPlayer3D).stop()
		HareStoryBank.play(self,"tile_break",2.,Vector3(5.,.2,-13.))
		for name_: String in ["judge","lady","oldman","lady2","judge2","lady3","young","staff","mother","boss","reporter"]:
			var one := mate(name_)
			one.rest = "Idle_Loop"
			one.stand(one.at(),one.yaw(),"Idle_Loop",name_!="mother")
			one.turn_to(load_.middle())
			one.watch(load_.middle)
	elif noticed==3 and z>-18.6:
		noticed = 4
		murmur(mate("lady"),"저거… 사람 아니에요?")
	elif noticed==4 and z>-17.:
		noticed = 5
		var man := mate("reporter")
		man.go([Vector3(2.7,0,-15.2)],false,-120.)
		man.rest = "Interact"
		murmur(man,"찍어. 끊지 말고 계속 찍어.")

# --- 가운데. 여기부터는 보기만 한다 ---

## 어깨에 멘 방송용 카메라. 빨간 불이 켜져 있다.
func hold_camera(man: HareTaleMate) -> void:
	var at := func(by: Vector3) -> Vector3: return man.at()+Basis(Vector3.UP,deg_to_rad(man.yaw()))*by
	man.acting.hold = {"r":[[-1.,1e9,.01,func(_t: float) -> Vector3: return at.call(Vector3(-.17,1.42,.22))]],"l":[[-1.,1e9,.01,func(_t: float) -> Vector3: return at.call(Vector3(.0,1.36,.30))]]}
	var yaw_ := man.yaw()
	thing(at.call(Vector3(-.17,1.55,.10)),Vector3(.13,.17,.42),Color(.07,.07,.08),yaw_)
	thing(at.call(Vector3(-.17,1.56,.36)),Vector3(.10,.10,.12),Color(.12,.12,.13),yaw_)
	thing(at.call(Vector3(-.17,1.65,.28)),Vector3(.02,.02,.02),Color(1.,.05,.03),yaw_,4.)

func seen() -> void:
	await dark(.25)
	film()
	HareStoryAir.of(self).hush(.05)
	var spot := Vector3(0,.16,-13.2)
	var lie := Transform3D(Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP),spot)
	load_.still(true)
	load_.fold(lie,.12,.1)
	load_.arms(lie,-1.,.4)
	var me := mate("father").stand(Vector3(.9,0,-14.),-75.,"Idle_Loop")
	me.acting.bend = {"spine_01":[[0.,Vector3(14,0,0)]],"Head":[[0.,Vector3(16,0,0)]]}
	var her := mate("mother").stand(Vector3(-3.4,0,-15.),60.)
	var he := mate("boss").stand(Vector3(-1.6,0,-10.2),165.)
	var judge := mate("judge").stand(Vector3(-.7,0,-9.8),175.)
	var man := mate("reporter").stand(Vector3(2.9,0,-15.3),-65.,"Interact")
	hold_camera(man)
	mate("lady").stand(Vector3(3.6,0,-12.6),-110.)
	mate("oldman").stand(Vector3(-3.7,0,-12.3),110.)
	mate("lady2").stand(Vector3(4.7,0,-10.),-120.)
	mate("judge2").stand(Vector3(1.4,0,-9.7),190.)
	mate("lady3").stand(Vector3(3.1,0,-10.6),-140.)
	mate("young").stand(Vector3(4.6,0,-14.4),-90.)
	mate("staff").stand(Vector3(-5.,0,-16.2),60.)
	mate("keeper").stand(Vector3(-2.4,0,-17.6),20.)
	for name_: String in ["mother","boss","judge","reporter","lady","oldman","lady2","judge2","lady3","young","staff","keeper"]:
		mate(name_).watch(func() -> Vector3: return spot+Vector3(0,.2,-.8))
	shot(Vector3(2.8,3.5,-18.6),Vector3(-.4,.2,-13.),58.,7.,Vector3(2.2,3.6,-17.8))
	await bright(.3)
	await after(3.4)
	her.watch(me.eyes)
	shot(Vector3(.1,1.35,-14.8),her.eyes()+Vector3(0,-.12,0),34.)
	await say(her,"…여보. 이 사람 누구야?")
	me.watch(her.eyes)
	me.acting.bend = {}
	shot(Vector3(-.9,1.3,-13.6),me.eyes()+Vector3(0,-.1,0),34.,6.,Vector3(-.6,1.34,-13.7))
	await after(1.2)
	await say(me,"내가 차로 쳤어. 술 마시고.")
	await after(.5)
	await say(me,"그리고 묻었어. 저 산에.")
	# 카메라가 그쪽을 보고 있다.
	shot(Vector3(1.2,1.5,-12.8),man.eyes()+Vector3(0,-.15,0),40.)
	await say(man,"…이거 지금 생중계입니다.")
	he.watch(judge.eyes)
	shot(Vector3(-2.7,1.5,-12.3),he.eyes()+Vector3(.15,-.12,0),36.)
	await say(he,"여러분, 작은 사고입니다. 저희가 치우겠습니다.")
	judge.go([Vector3(.9,0,-8.7)],false,190.)
	await after(1.4)
	await say(judge,"…치우지 마세요. 아무것도.")
	# 사장이 시체 옆까지 와서 선다.
	he.stand(Vector3(-2.2,0,-13.),115.)
	me.turn_to(he.at())
	me.watch(he.eyes)
	he.watch(me.eyes)
	over_shoulder(me,he,-1.)
	await say(me,"우리 애 어디 있습니까.")
	over_shoulder(he,me)
	await after(1.1)
	# 사장은 손목시계부터 본다.
	he.acting.bend = {"Head":[[clock,Vector3.ZERO],[clock+.6,Vector3(24,-10,0)]]}
	await after(1.5)
	he.acting.bend = {}
	await say(he,"…아직 시간이 안 됐는데.")
	await dark(.05)

# --- 관에서 아이가 나온다 ---

func found() -> void:
	siren = true
	red.position = Vector3(5.,2.4,-26.5)
	for name_: String in ["lady","oldman","lady2","judge2","lady3","young","judge","keeper","boss"]:
		mate(name_).hide()
	resort.playroom.shine(true)
	resort.playroom.close_up(false)
	resort.playroom.visible = true
	# 놀이방은 몸이 그 층에 있을 때만 그려진다.
	body.global_position = ROOM+Vector3(0,.1,5.)
	# 통 미끄럼틀 끝에서 경찰이 쪼그리고 기다린다.
	var mouth := ROOM+Vector3(-4.,-.3,9.6)
	var out := ROOM+Vector3(-4.,.45,10.7)
	var cop := mate("officer").stand(ROOM+Vector3(-5.1,0,11.75),130.,"Crouch_Idle_Loop")
	cop.watch(func() -> Vector3: return out)
	var boy := mate("child").stand(mouth-Vector3(0,3.,0),0.,"Sitting_Idle_Loop")
	shot(ROOM+Vector3(-2.5,.95,12.9),ROOM+Vector3(-4.2,.55,11.),52.)
	await after(.4)
	await bright(.4)
	HareStoryBank.play(self,"pipe_papa",-2.,out)
	await say(cop,"얘야. 이제 나와도 돼.")
	await after(1.4)
	HareStoryBank.play(self,"ball",0.,out)
	var from := clock
	while clock-from<.8 and not skipping:
		var k := (clock-from)/.8
		boy.acting.path = [[0.,mouth+Vector3(0,.12*k*k,1.75*(1.-pow(1.-k,2.))),0.]]
		await get_tree().process_frame
	boy.acting.path = [[0.,mouth+Vector3(0,.12,1.75),0.]]
	boy.watch(cop.eyes)
	await after(.7)
	await say(boy,"저 찾은 거예요? 그럼 제가 진 거예요?")
	await after(.8)
	await dark(.4)

# --- 차에 실려 간다 ---

func taken() -> void:
	resort.hour(0.)
	body.global_position = Vector3(0,.1,-40.)
	cast_.car.position.y = -30.
	load_.visible = false
	var ride := HareStoryCar.new()
	add_child(ride)
	ride.position = Vector3(1.6,0,-28.4)
	ride.rotation_degrees.y = 90.
	red.position = Vector3(1.6,2.1,-28.4)
	red.omni_range = 11.
	var me := mate("father").stand(Vector3(.4,0,-26.6),30.)
	var cop := mate("officer").stand(Vector3(1.15,0,-26.5),-10.)
	mate("partner").stand(Vector3(-.4,0,-26.9),30.)
	me.acting.hold = {"l":[[-1.,1e9,.01,func(_t: float) -> Vector3: return me.acting.spot("pelvis")+me.who.global_basis.orthonormalized()*Vector3(.05,.06,.24)]],
		"r":[[-1.,1e9,.01,func(_t: float) -> Vector3: return me.acting.spot("pelvis")+me.who.global_basis.orthonormalized()*Vector3(-.05,.06,.24)]]}
	var her := mate("mother").stand(Vector3(-1.1,0,-22.9),160.)
	var boy := mate("child").stand(Vector3(-.4,0,-22.8),165.)
	boy.watch(me.eyes)
	her.watch(me.eyes)
	me.watch(boy.eyes)
	cop.watch(me.eyes)
	shot(Vector3(-3.2,1.5,-29.2),Vector3(.1,1.1,-25.4),46.)
	await bright(.5)
	await after(1.2)
	await say(boy,"아빠, 어디 가?")
	me.watch(boy.eyes)
	shot(Vector3(-.2,1.15,-24.6),me.eyes()+Vector3(0,-.12,0),34.)
	await after(1.)
	await say(me,"…회사.")
	shot(me.eyes()+Vector3(.15,.05,.5),boy.eyes()+Vector3(-.25,.1,0),30.)
	await say(boy,"또?")
	await after(1.2)
	# 아이의 소매에도 붉은 흙이 묻어 있다. 엄마가 말없이 턴다.
	her.turn_to(boy.at())
	her.watch(boy.eyes)
	her.play("Fixing_Kneeling")
	HareStoryBank.play(self,"cloth_soft",2.,boy.at())
	await after(2.6)
	await say(boy,"엄마, 저 아저씨는 왜 안 일어나?")
	await after(1.6)
	await dark(.05)
	siren = false
	await after(1.4)
