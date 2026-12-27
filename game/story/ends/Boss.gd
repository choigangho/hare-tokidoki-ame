class_name HareEndBoss extends HareResortTale
## 끝 하나: 사장을 제 옛집 마당에 묻는다. 셋을 묻으려고 파 둔 구덩이다. 아들은 신사의 상자에서 자고 있고, 아침에는 다들 나를 사장님이라고 부른다.
## 마당과 골목, 신사는 리조트에서 먼 데에 따로 세운다(몸은 y -40 아래로 떨어지면 되돌려 놓인다).
##     godot --path game res://story/flow/Story.tscn -- --end boss
const DEEP := Vector3(300,-30,0)
const HOLE := Vector3(0,0,.4)
const SEAT := Vector3(-7.4,HareResort.KIDS,2.3)
const SHRINE := Vector3(0,0,-24)
var under := Node3D.new()
var form := HareRough.new()
var shrine := HareShrine.new()
var old := HareBundle.new()
var mound := MeshInstance3D.new()
var lid := StaticBody3D.new()
var torch := SpotLight3D.new()
var lumps := FastNoiseLite.new()
var hauling := false
var fill := 0.:
	set(value):
		fill = value
		heap()

func run() -> void:
	build_under()
	await strike()
	await bury()
	await answer()
	await walk_out()
	await wake()
	await morning()
	over = true
	finished.emit("")

func _process(dt: float) -> void:
	super(dt)
	if torch.visible:
		var eye_ := get_viewport().get_camera_3d().global_transform
		torch.global_position = eye_*Vector3(.12,-.2,-.05)
		torch.quaternion = torch.quaternion.slerp(eye_.basis.get_rotation_quaternion(),1.-exp(-12.*dt))

func at(p: Vector3) -> Vector3:
	return DEEP+p

# --- 짓기 ---

func build_under() -> void:
	under.position = DEEP
	add_child(under)
	under.add_child(form)
	var burrow := HareBurrow.new(form)
	var ground := HareBurrow.flat(0.)
	burrow.dig(Vector2(-4.4,-4.),Vector2(4.4,4.),ground,3.8,["soil","clay","soil"],.5)
	burrow.dig(Vector2(-1.2,-.4),Vector2(1.2,1.2),ground,3.8,["","clay","soil"],0.)
	burrow.dig(Vector2(-.8,-14.4),Vector2(.8,-4.),ground,2.5,["soil","clay","soil"],.35)
	burrow.pass_through(Vector2(-.4,-14.8),Vector2(.4,-14.4))
	burrow.build()
	hole()
	house()
	form.pour()
	for p: Vector3 in [Vector3(0,2.1,-6.2),Vector3(0,2.1,-10.8)]:
		lamp(p,5.,1.1,Color(1.,.72,.42))
	lamp(Vector3(1.4,1.7,3.7),7.5,2.2,Color(1.,.70,.38))
	shrine.back = true
	shrine.position = SHRINE
	under.add_child(shrine)
	shrine.clear_way()
	mound.material_override = HareRough.coat(HareRough.LOOKS.soil)
	under.add_child(mound)
	mound.position = HOLE
	lumps.frequency = .9
	# 다 메우면 밟고 설 수 있다.
	var hull := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = Vector3(2.5,1.2,1.7)
	hull.shape = block
	hull.position.y = -.56
	hull.disabled = true
	lid.add_child(hull)
	lid.position = HOLE
	lid.set_meta("surface","dirt")
	under.add_child(lid)
	torch.light_color = Color(1.,.95,.84)
	torch.light_energy = 3.2
	torch.spot_range = 13.
	torch.spot_angle = 40.
	torch.spot_attenuation = .8
	torch.shadow_enabled = true
	# 코앞의 제 몸은 손전등에 타지 않게 따로 둔다.
	for shown: MeshInstance3D in body.figure.find_children("*","MeshInstance3D",true,false):
		shown.layers = HareTrek.FIGURE
	torch.light_cull_mask = ~HareTrek.FIGURE
	torch.shadow_caster_mask = ~HareTrek.FIGURE
	add_child(torch)

func lamp(p: Vector3,far: float,power: float,tint: Color) -> void:
	var made := OmniLight3D.new()
	made.position = p
	made.omni_range = far
	made.light_energy = power
	made.light_color = tint
	made.light_specular = 0.
	under.add_child(made)

func hole() -> void:
	var outer := [Vector3(-1.2,0,-.4),Vector3(1.2,0,-.4),Vector3(1.2,0,1.2),Vector3(-1.2,0,1.2)]
	var inner := [Vector3(-1.05,0,-.25),Vector3(1.05,0,-.25),Vector3(1.05,0,1.05),Vector3(-1.05,0,1.05)]
	var down := Vector3.DOWN*.95
	for i in 4:
		var k := (i+1)%4
		form.quad("soil",outer[i],outer[k],inner[k],inner[i])
		form.quad("clay",inner[i],inner[k],inner[k]+down,inner[i]+down)
	form.quad("soil",inner[0]+down,inner[1]+down,inner[2]+down,inner[3]+down)

## 사장의 옛집 앞면. 문이 열려 있고 안에 밥상이 보인다. 기둥에 키를 잰 금이 있다.
func house() -> void:
	var z := 3.5
	form.box("stone",Vector3(-3.6,0,z-.35),Vector3(3.6,.22,z))
	form.box("dark",Vector3(-3.6,.0,z),Vector3(3.6,.35,4.4))
	for x: float in [-3.5,-1.1,.9,3.3]:
		form.box("dark",Vector3(x,.35,z),Vector3(x+.16,2.7,z+.16))
	form.box("dark",Vector3(-3.6,2.35,z),Vector3(3.6,2.55,z+.16))
	form.box("wall",Vector3(-3.5,.35,z+.05),Vector3(-1.1,2.35,z+.12))
	for x: float in [1.06,2.2]:
		form.box("paper",Vector3(x,.38,z+.05),Vector3(x+1.08,2.33,z+.1))
	form.slab("tile",Transform3D(Basis(Vector3.RIGHT,.38),Vector3(0,2.75,z-.25)),Vector3(7.6,.1,1.6))
	for i in 5:
		form.box("white",Vector3(-1.115,.95+i*.09,z+.03),Vector3(-1.10,.965+i*.09,z+.13),false)
	# 파낸 흙과 꽂힌 삽, 작업등
	for one: Array in [[Vector3(-2.3,0,.6),.9],[Vector3(-2.6,0,-.7),.7],[Vector3(2.2,0,1.2),.8]]:
		hump(one[0],one[1])
	form.stick("wood",Vector3(1.9,.35,.9),Vector3(2.05,1.45,.95),.02,.02,false)
	for i in 3:
		form.box("wood",Vector3(-.8+i*.55,0,-1.02),Vector3(-.74+i*.55,.5,-.97),false)

func hump(p: Vector3,r: float) -> void:
	for k in 8:
		for ring in 2:
			var q := func(a: int,t: int) -> Vector3:
				var turn := (a%8)*TAU/8.
				var far: float = [r,r*.62,0.][t]
				return p+Vector3(cos(turn)*far*(1.+.15*sin(a%8*2.3)),[-.02,r*.45,r*.7][t],sin(turn)*far)
			form.quad("soil",q.call(k,ring),q.call(k+1,ring),q.call(k+1,ring+1),q.call(k,ring+1))

func heap() -> void:
	mound.visible = fill>.01
	if not mound.visible:
		return
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	made.set_smooth_group(-1)
	var p := func(i: int,k: int) -> Vector3:
		var x := (i/10.-.5)*(2.1+.25*fill)
		var z := (k/7.-.5)*(1.3+.25*fill)
		var hill := sin(i/10.*PI)*sin(k/7.*PI)
		return Vector3(x,-.95+.97*fill+hill*(.1+.2*fill)+lumps.get_noise_2d(x*3.,z*3.)*.12*hill,z)
	for i in 10:
		for k in 7:
			var a: Vector3 = p.call(i,k)
			var b: Vector3 = p.call(i+1,k)
			var c: Vector3 = p.call(i+1,k+1)
			var d: Vector3 = p.call(i,k+1)
			for one: Vector3 in [a,b,c,a,c,d]:
				made.add_vertex(one)
	made.generate_normals()
	mound.mesh = made.commit()

func gloom() -> void:
	resort.hour(0.)
	resort.air.background_mode = Environment.BG_COLOR
	resort.air.background_color = Color.BLACK
	resort.air.ambient_light_color = Color(.55,.58,.66)
	resort.air.ambient_light_energy = .16

# --- 내리친다. 보이지 않는다 ---

func strike() -> void:
	curtain.color.a = 1.
	clear()
	gloom()
	resort.body = null
	resort.playroom.visible = false
	body.process_mode = Node.PROCESS_MODE_DISABLED
	HareStoryAir.of(self).hush(.05)
	tell.light(.01)
	await after(.4)
	HareStoryBank.play(self,"fall",5.)
	await after(1.3)
	HareStoryBank.play(self,"fall",2.)
	await after(1.6)
	tell.say("처음엔…",1.6,"사장")
	await tell.quiet()
	await after(.6)
	HareStoryBank.play(self,"roll_body",0.)
	await after(1.8)

# --- 마당 ---

func bury() -> void:
	var lie := Transform3D(Basis(Vector3.LEFT,Vector3.BACK,Vector3.UP),at(Vector3(-.1,.16,1.65)))
	old.whose = "boss"
	add_child(old)
	old.build(lie)
	old.still(true)
	old.fold(lie,.3,.4)
	old.arms(lie,.6,.5)
	var her := mate("mother").stand(at(Vector3(2.7,0,-.9)),-60.)
	her.watch(func() -> Vector3: return old.middle())
	play_from(at(Vector3(1.6,.05,-1.3)),30.)
	body.look = Vector2(atan2(1.7,-2.6),-.45)
	old.still(false)
	HareStoryAir.of(self).place("deep")
	await bright(.9)
	await after(1.2)
	await say(her,"…죽었어?")
	await say(ME,"응.")
	await after(.5)
	her.watch(func() -> Vector3: return at(HOLE))
	murmur(her,"여보. 여기 구덩이가 벌써 파여 있어.")
	goal = "사장을 구덩이로 끌고 간다"
	why = "사람들이 오기 전에"
	hauling = true
	var told := false
	while not leap and not (old.middle().y<DEEP.y-.25):
		beacon = ankles() if body.act!=HareBody.Act.HAUL else at(HOLE)+Vector3.UP*.4
		if body.act==HareBody.Act.HAUL:
			guide.hint = "WASD  끌기    E  놓기"
			offer = Callable()
			if not told:
				told = true
				murmur(her,"셋이 누우면 딱 맞겠다.")
			if Vector2(old.middle().x-DEEP.x,old.middle().z).distance_to(Vector2(HOLE.x,HOLE.z))<1.25 or body.global_position.y<DEEP.y-.3:
				break
		elif body.global_position.distance_to(ankles())<1.6:
			guide.hint = "E  발목 잡고 끌기"
			offer = func() -> void: body.haul.begin(old)
		else:
			guide.hint = ""
			offer = Callable()
		await get_tree().process_frame
	leap = false
	hauling = false
	if body.act==HareBody.Act.HAUL:
		body.haul.drop()
	guide.hint = ""
	offer = Callable()
	goal = ""
	# 굴려 넣는다.
	body.busy = 1.6
	old.still(true)
	var from := {}
	for label: String in old.parts:
		from[label] = old.parts[label].transform
	var down := Transform3D(Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP)*Basis(Vector3.BACK,PI/2),at(HOLE+Vector3(.85,-.78,0)))
	old.fold(down,.2,.3)
	old.arms(down,.9,.6)
	var to := {}
	for label: String in old.parts:
		to[label] = old.parts[label].transform
	if body.global_position.y<DEEP.y-.2 or Vector2(body.global_position.x-DEEP.x,body.global_position.z-HOLE.z).length()<1.:
		body.global_position = at(Vector3(0,.05,-1.1))
	var move := create_tween()
	move.tween_method(func(k: float) -> void:
		for label: String in old.parts:
			var one: RigidBody3D = old.parts[label]
			one.transform = (from[label] as Transform3D).interpolate_with(to[label],k*k)
			one.position.y += sin(k*PI)*.25,0.,1.,.8)
	await move.finished
	HareStoryBank.play(self,"slump",3.,at(HOLE))
	await after(.8)
	var words := [[.36,"덮기"],[.7,"덮기"],[1.,"마저 덮기"]]
	for i in 3:
		goal = "흙을 덮는다"
		why = "사람들이 오기 전에"
		await press(at(HOLE+Vector3(0,.1,-.5)),words[i][1],2.6)
		body.busy = 1.5
		HareStoryBank.play(self,"dig_in",0.,at(HOLE))
		await after(.45)
		HareStoryBank.play(self,"soil_fall",3.,at(HOLE))
		create_tween().tween_property(self,"fill",words[i][0],.8)
		await after(1.)
		if i==0:
			# 흙 속에서 손가락이 한 번 오므라든다.
			HareStoryAir.of(self).hush(.05)
			var hand: RigidBody3D = old.parts["fore_l"]
			var was := hand.transform
			var twitch := create_tween()
			twitch.tween_property(hand,"rotation:x",hand.rotation.x+.35,.18)
			twitch.tween_property(hand,"rotation:x",was.basis.get_euler().x,.5)
			await after(1.2)
			await say(her,"…방금 움직였어.")
			await say(ME,"흙이 내려앉은 거야.")
			HareStoryAir.of(self).back(2.)
	(lid.get_child(0) as CollisionShape3D).set_deferred("disabled",false)
	old.visible = false
	HareStoryBank.play(self,"pat",2.,at(HOLE))
	goal = ""
	why = ""
	await after(1.4)

func ankles() -> Vector3:
	var two := old.grips()
	return (two[0]+two[1])*.5

# --- 무전기 ---

func answer() -> void:
	var box := at(Vector3(1.55,.06,-.55))
	thing(box,Vector3(.07,.05,.17),Color(.08,.08,.09),25.)
	thing(box+Vector3(.02,.035,.05),Vector3(.015,.015,.015),Color(1.,.15,.05),0.,5.)
	HareStoryAir.of(self).hush(.1)
	HareStoryBank.play(self,"crumbs",0.,box)
	var her := mate("mother")
	her.watch(func() -> Vector3: return box)
	await say("무전기","사장님. 두 시 십사 분입니다.")
	await after(1.2)
	await say("무전기","…사장님? 저희가 갈까요?")
	goal = "무전기에 대답한다"
	why = "대답이 없으면 찾으러 온다"
	await press(box,"무전기 들기",1.9)
	goal = ""
	why = ""
	things[-1].visible = false
	things[-2].visible = false
	var pick := await ask("무전기에 뭐라고 할까",["오늘은 끝났어. 다들 퇴근해.","(사장처럼 헛기침만 한다)"])
	if pick==0:
		await say(ME,"오늘은 끝났어. 다들 퇴근해.")
	else:
		await say(ME,"흠. 흠.")
	await after(2.4)
	await say("무전기","…네. 사장님. 수고하셨습니다.")
	await after(.6)
	her.watch(func() -> Vector3: return body.now.origin)
	await say(her,"당신 목소리였는데.")
	HareStoryAir.of(self).back(2.)

# --- 골목. 퇴근하는 사람들이 벽에 붙어 허리를 굽힌다 ---

func walk_out() -> void:
	var her := mate("mother")
	var row := [["keeper",Vector3(.62,0,-7.2)],["staff",Vector3(.62,0,-9.1)],["officer",Vector3(.62,0,-10.7)]]
	for one: Array in row:
		var man := mate(one[0]).stand(at(one[1]),-90.)
		man.acting.bend = {"spine_01":[[0.,Vector3(38,0,0)]],"spine_03":[[0.,Vector3(16,0,0)]],"Head":[[0.,Vector3(14,0,0)]]}
	goal = "하루를 찾으러 신사로 간다"
	why = "다들 물러갔다"
	beacon = at(Vector3(0,1.,-14.))
	var said := 0
	follow(her)
	while not leap and body.global_position.z>SHRINE.z+7.2:
		var z := body.global_position.z
		if z<-13.2:
			beacon = at(SHRINE+Vector3(0,.7,6.))
		if said==0 and z<-5.6:
			said = 1
			murmur("지배인","수고하셨습니다.")
		elif said==1 and z<-8.:
			said = 2
			murmur("직원","수고하셨습니다.")
		elif said==2 and z<-9.8:
			said = 3
			murmur("경찰","내일 뵙겠습니다. 사장님.")
		await get_tree().process_frame
	if leap:
		leap = false
		put(at(SHRINE+Vector3(0,.05,6.4)),0.)
	for one: Array in row:
		mate(one[0]).acting.bend = {}
		mate(one[0]).hide()
	goal = ""
	why = ""

var following := false

func follow(her: HareTaleMate) -> void:
	following = true
	while following and is_inside_tree():
		var gap := body.global_position-her.at()
		if gap.length()>2.2 and clock>her.arrive:
			var to := body.global_position-gap.normalized()*1.3
			her.go([Vector3(to.x,DEEP.y,to.z)])
		await get_tree().process_frame

func wake() -> void:
	# 비석 앞에 긴 상자가 놓여 있다. 뚜껑이 덮여 있다.
	var box := SHRINE+Vector3(1.9,0,-1.9)
	var wood := Color(.34,.24,.15)
	for side: Array in [[Vector3(0,.22,-.3),Vector3(1.4,.44,.04)],[Vector3(0,.22,.3),Vector3(1.4,.44,.04)],[Vector3(-.68,.22,0),Vector3(.04,.44,.6)],[Vector3(.68,.22,0),Vector3(.04,.44,.6)],[Vector3(0,.03,0),Vector3(1.4,.04,.6)]]:
		thing(at(box+side[0]),side[1],wood)
	var lid_ := thing(at(box+Vector3(0,.46,0)),Vector3(1.46,.04,.68),wood*1.15)
	var boy := mate("child").lie(at(box+Vector3(-.58,.13,0)),90.,0.)
	boy.who.visible = false
	goal = "상자를 연다"
	why = "숨소리가 난다"
	var breath := HareStoryBank.play(self,"breath_near",-2.,at(box+Vector3.UP*.3))
	await press(at(box+Vector3(0,.5,0)),"뚜껑 열기",2.)
	goal = ""
	why = ""
	following = false
	boy.who.visible = true
	HareStoryBank.play(self,"creak",3.,at(box))
	body.busy = 1.
	var open := create_tween().set_parallel()
	open.tween_property(lid_,"position",lid_.position+Vector3(0,-.2,-.62),.9).set_trans(Tween.TRANS_SINE)
	open.tween_property(lid_,"rotation:x",-1.2,.9).set_trans(Tween.TRANS_SINE)
	await open.finished
	await after(.5)
	# 상자 안을 위에서 들여다본다.
	film()
	torch.light_energy = 1.5
	boy.watch(func() -> Vector3: return at(box+Vector3(-.2,1.6,.5)))
	shot(at(box+Vector3(-.15,1.5,.75)),at(box+Vector3(.25,.2,0)),44.,9.,at(box+Vector3(-.05,1.25,.6)))
	await after(1.4)
	await say(BOY,"…아빠?")
	await say(BOY,"나 안 졌지?")
	await after(.6)
	await say(ME,"응. 네가 이겼어.")
	await after(.4)
	await say(BOY,"할아버지는? 할아버지가 술래였는데.")
	await after(1.4)
	await dark(1.)

# --- 아침 ---

func morning() -> void:
	clear()
	film()
	torch.visible = false
	under.visible = false
	resort.air.background_mode = Environment.BG_SKY
	resort.hour(1.)
	body.global_position = SEAT+Vector3(6.,.1,0)
	HareStoryAir.of(self).place("lobby")
	var me := mate("father").stand(SEAT+Vector3(-.32,0,.76),180.,"Sitting_Idle_Loop")
	var her := mate("mother").stand(SEAT+Vector3(-.32,0,-.74),0.,"Sitting_Idle_Loop")
	var boy := mate("child").stand(SEAT+Vector3(.32,0,-.72),0.,"Sitting_Talking_Loop")
	for p: Vector3 in [Vector3(-.32,.74,-.22),Vector3(.32,.74,-.22),Vector3(-.32,.74,.22)]:
		thing(SEAT+p,Vector3(.2,.02,.2),Color(.94,.93,.9))
		thing(SEAT+p+Vector3(.03,.02,0),Vector3(.1,.02,.13),Color(.5,.27,.07))
	var man := mate("keeper").stand(SEAT+Vector3(1.25,0,.7),-100.)
	man.watch(me.eyes)
	me.watch(func() -> Vector3: return SEAT+Vector3(-.32,.8,.2))
	her.watch(func() -> Vector3: return SEAT+Vector3(-.32,.8,-.2))
	boy.watch(me.eyes)
	var face_ := SEAT+Vector3(-.32,1.14,.62)
	bulb(SEAT+Vector3(.6,2.1,.2),6.,1.1)
	bulb(Vector3(-4.6,HareResort.KIDS+2.5,1.3),5.5,1.6)
	shot(SEAT+Vector3(2.3,1.35,-.5),SEAT+Vector3(-.2,.95,.1),46.)
	await bright(1.)
	await after(1.)
	await say(boy,"아침도 카레다!")
	await after(.6)
	shot(SEAT+Vector3(-1.7,1.3,-.4),SEAT+Vector3(.7,1.15,.6),42.)
	await say(man,"커피 더 드릴까요, 사장님.")
	# 숟가락 소리가 멎는다. 식당에 있던 직원이 모두 이쪽으로 허리를 굽히고 있다.
	HareStoryAir.of(self).hush(.05)
	her.watch(me.eyes)
	me.watch(man.eyes)
	var stand := [Vector3(-4.7,HareResort.KIDS,-.1),Vector3(-3.9,HareResort.KIDS,1.2),Vector3(-4.3,HareResort.KIDS,2.7)]
	for i in 3:
		var one := mate(["staff","young","officer"][i]).stand(stand[i],-80.-i*8.)
		one.acting.bend = {"spine_01":[[0.,Vector3(38,0,0)]],"spine_03":[[0.,Vector3(16,0,0)]],"Head":[[0.,Vector3(14,0,0)]]}
	shot(me.eyes()+Vector3(-.5,.12,.35),Vector3(-4.2,HareResort.KIDS+.9,1.2),52.)
	await after(2.6)
	shot(SEAT+Vector3(1.4,1.15,-.9),face_,32.)
	await say(boy,"아빠가 사장님이야?")
	await after(1.4)
	await say(man,"다음 달 예약입니다. 한번 봐 주시지요.")
	film_paper()
	await after(3.6)
	shot(SEAT+Vector3(1.4,1.15,-.9),face_,30.,5.,SEAT+Vector3(1.0,1.15,-.6))
	me.watch(func() -> Vector3: return SEAT+Vector3(-.2,.8,.3))
	await after(2.2)
	await say(me,"…몇 식구래요?")
	await after(1.)
	await dark(.03)
	await after(1.6)

func bulb(p: Vector3,far: float,power: float) -> void:
	var made := OmniLight3D.new()
	made.position = p
	made.omni_range = far
	made.light_energy = power
	made.light_color = Color(1.,.94,.84)
	add_child(made)

## 달력. 한 달 뒤 날짜에 별이 그려져 있다.
func film_paper() -> void:
	var base := SEAT+Vector3(-.3,.79,.36)
	thing(base,Vector3(.36,.006,.28),Color(.95,.94,.9))
	var show_ := func(text: String,p: Vector3,tall: float,ink: Color) -> void:
		var made := Label3D.new()
		made.font = HareFonts.of(HareFonts.MINCHO)
		made.text = text
		made.font_size = 48
		made.pixel_size = tall/48.
		made.modulate = ink
		made.outline_size = 0
		made.rotation = Vector3(-PI/2,0,0)
		made.position = base+p
		add_child(made)
		things.append(made)
	show_.call("12月",Vector3(-.11,.006,-.10),.035,Color(.1,.1,.1))
	for i in 31:
		var p := Vector3(-.13+.043*((i+1)%7),.006,-.055+.032*((i+1)/7))
		show_.call(str(i+1),p,.02,Color(.12,.12,.12))
		if i==27:
			show_.call("★",p+Vector3(-.0,.001,-.0),.04,Color(.8,.1,.08))
	shot(base+Vector3(0,.42,.20),base,40.)
