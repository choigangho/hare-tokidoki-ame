class_name HareErrand extends Node3D
## 금요일 저녁, 과장 집 심부름. 욕조를 보고, 돌아온 과장이 칼질하는 동안 빠져나오고, 아래에서 베란다를 올려다본다.
## Daily.gd 가 d 를 넣고 run() 을 부른다.
const X := 80.
var d: HareDaily
var busy := false
var cats: Array[Node3D] = []
var carrier: Node3D
var kitten: Node3D
var uncovered := 0
var freed := false
## 칼질: "chop" 이면 움직여도 되고 "hush" 면 듣고 있다.
var ear := ""
var beat := 0.
var left := 0.
var slip := 0.
var caught := false
var ringing := false
var skipping := false

func run() -> void:
	var s := d.sets.spots
	busy = false
	await d.tell.dark(.6)
	d.hide_all()
	dress_tub()
	d.enter(s.gallery,PI/2,.21,Color(.80,.84,1.))
	d.place_air.place("woods")
	d.car.position = s.his_lot
	d.car.open_trunk(0.)
	d.his.position = Vector3(12.2,-40,45)
	d.sets.front_door.rotation.y = 0.
	await d.wait(1.)
	await d.tell.light(.9)
	d.when("금요일")
	# 걸어가는 동안 부장이 전화로 시킨다. 왜 혼자 이 집에 들어가는지 여기서 안다.
	d.tell.say("과장이 출장 가면서 계약서를 집에 두고 갔대. 자네 집이 제일 가깝잖아.",0.,"부장")
	d.tell.say("열쇠는 우편함에 있어. 금방 들고 나오면 돼.",0.,"부장")
	await d.step("과장 집에서 서류를 가져온다",s.mailbox,"우편함 뒤지기",1.7,"부장 심부름이다. 과장은 출장 중이고 열쇠는 우편함에 있다")
	d.sound("sfx/metal_open.ogg",s.mailbox,-8.)
	await d.wait(.4)
	await d.step("문을 연다",s.outer_door,"열쇠로 열기",1.7)
	d.sound("sfx/metal_open.ogg",s.outer_door,-4.)
	d.ease_to(d.sets.front_door,"rotation:y",-1.5,.9)
	await d.reach("들어간다",Vector3(X+3.5,0,9.),.9)
	d.ease_to(d.sets.front_door,"rotation:y",0.,.7)
	d.sound("sfx/metal_close.ogg",s.front,-4.)
	d.place_air.place("room")
	d.air.ambient_light_color = Color(1.,.9,.78)
	browse()
	await d.reach("거실에서 서류 봉투를 찾는다",Vector3(X+3.4,0,3.9),1.2)
	d.goal = "거실에서 서류 봉투를 찾는다"
	d.beacon = Vector3(X+2.7,1.,2.1)
	d.want = {"at":Vector3(0,-50,0),"hint":"","far":0.}
	look_round()
	await d.stepped
	d.want = {}
	ring()
	await d.step("전화를 받는다",s.phone,"받기")
	ringing = false
	await d.talk("",[["과장","저예요. 서류 못 찾으셨죠?"],["나","네, 거실에는 없는데요."],["과장","세면대 옆 선반이요. 이 닦으면서 봤거든요."],
		["과장","욕실은 안 쓰셔도 돼요."],["나","네?"],["과장","물이 안 나와서요. 그럼."]])
	await d.step("세면장 선반에서 서류를 챙긴다",s.papers,"서류 챙기기")
	HareStoryBank.play(self,"cloth",0.,s.papers)
	await d.wait(.5)
	await d.tell.read_sheet("서류 밑에 깔린 공책","11월\n3일  미캉   → 5일  쌀 20kg\n9일  구로   → 11일  밥솥\n14일  소라 → 16일  상품권\n17일  개. 큼 → 22일까지 다섯 번\n\n작은 것은 이틀. 큰 것은 닷새.\n갈수록 짧다.","note")
	await d.wait(.4)
	d.sound("animals/meow_0.ogg",s.bath_door+Vector3(0,-.6,.6),2.)
	await d.wait(1.)
	await d.step("욕실에서 소리가 난다",s.bath_door,"문 열기")
	d.sound("sfx/slide_open.wav",s.bath_door)
	d.ease_to(d.sets.bath_door,"rotation:y",-1.75,.9)
	await d.wait(.9)
	await d.step("불을 켠다",s.switch,"불 켜기")
	d.sound("sfx/switch.wav",s.switch)
	await flicker()
	d.sound("animals/meow_1.ogg",carrier.global_position)
	d.extras["carrier"] = [carrier.global_position+Vector3.UP*.15,"이동장 열어 주기",func() -> void:
		d.extras.erase("carrier")
		run_away()]
	for i in 3:
		await d.step("욕조 덮개를 걷는다" if i==0 else "마저 걷는다",s.tub+Vector3(.25-.3*i,0,0),"걷기",1.6)
		if i==2:
			d.place_air.hush(.05)
		await unroll(i)
	HareStoryBank.play(self,"ice",0.,s.tub)
	# 아무 말도, 할 일도 없이 둔다.
	await d.wait(3.4)
	d.tell.say("목줄에 이름표가 있다. 미캉.")
	await d.tell.quiet()
	await d.wait(.8)
	d.extras.erase("carrier") if freed else null
	d.sound("sfx/metal_open.ogg",s.front,3.)
	await d.wait(.5)
	d.tell.say("현관에서 열쇠 소리가 난다.")
	await d.step("숨는다",s.switch+Vector3(0,0,.12),"불 끄기",2.2,"출장 갔다는 사람이 돌아왔다")
	await hide_and_watch()
	await sneak()
	await flee()
	await below()

func browse() -> void:
	var s := d.sets.spots
	d.extras.clear()
	d.extras["calendar"] = [s.calendar,"달력 보기",func() -> void:
		d.seen["calendar"] = true
		d.tell.hush()
		d.tell.say("점을 찍은 날이 있다. 그 이틀 뒤마다 별이 있다.")
		if not HareStoryBag.has("kacho_key"):
			d.tell.say("달력 뒤에 작은 열쇠가 걸려 있다.")
			HareStoryBag.put("kacho_key","작은 열쇠","과장 집 달력 뒤에 걸려 있던 열쇠.","thing")]
	d.note("flyers",s.flyers,"전단지 보기","고양이와 개를 찾는 전단지. 여섯 장을 줄 맞춰 붙여 놨다. 미캉, 구로, 소라…")
	d.note("prizes",s.prizes,"상자 보기","전부 경품이다. 밥솥, 쌀, 여행 가방. 운이 좋은 사람이네.")
	d.note("feed",s.feed,"포대 보기","사료가 세 포대. 밥그릇은 안 보인다.")
	d.extras["fridge"] = [s.fridge,"냉장고 열기",func() -> void:
		d.seen["fridge"] = true
		d.sound("sfx/fridge_open.wav",s.fridge,-4.)
		d.tell.hush()
		d.tell.say("얼음뿐이다. 위 칸도 아래 칸도 얼음.")]
	d.note("window",s.window,"내다보기","화분이 여섯 개. 고양이 키만큼 큰 화분이다. 다 잘 자란다.")
	d.extras["bedroom"] = [s.bedroom,"문 열기",func() -> void:
		if not HareStoryBag.has("kacho_key"):
			d.tell.hush()
			d.tell.say("잠겨 있다.")
			return
		d.extras.erase("bedroom")
		d.sound("sfx/wood_open.ogg",s.bedroom,-2.)
		d.ease_to(d.sets.bed_door,"rotation:y",-PI/2-1.45,1.)
		d.note("collars",s.collars,"벽 보기","목줄이다. 서른여섯 개. 이름표가 다 달려 있다.")
		d.paper("ledger",s.ledger,"공책 보기","과장의 공책, 첫 권","4년 전 봄\n사장님을 따라 산에 갔다. 하시는 것을 보았다.\n그 주에 과장이 됐다.\n\n나는 작은 것만 한다. 겁이 나서.\n사람은 사장님만 하신다.\n\n(맨 뒷장, 새 글씨)\n16일. 옆자리 그 사람. 소매의 흙.\n사람이다.","note","ledger")]

func look_round() -> void:
	var since := d.clock
	while not d.want.is_empty():
		var n := 0
		for key: String in ["calendar","flyers","prizes","feed","fridge","window","collars","ledger"]:
			n += int(d.seen.has(key))
		if d.clock-since>22. and d.tell.speaking<=0. or n>=3 and d.tell.speaking<=0. and d.tell.queue.is_empty():
			d.stepped.emit()
			return
		await get_tree().process_frame

func ring() -> void:
	ringing = true
	while ringing:
		for i in 2:
			var bell := AudioStreamPlayer3D.new()
			bell.stream = HareStoryTell.chime()
			bell.volume_db = 2.
			bell.pitch_scale = 1.6
			add_child(bell)
			bell.global_position = d.sets.spots.phone
			bell.finished.connect(bell.queue_free)
			bell.play()
			await d.wait(.35)
		await d.wait(1.1)

func flicker() -> void:
	create_tween().tween_property(d.air,"ambient_light_energy",.09,2.)
	for k: float in [.2,0.,.1,0.,.35]:
		d.sets.bath_light.light_energy = k
		await d.wait(.09)
	d.sets.bath_light.light_energy = .42

# --- 과장이 돌아온다 ---

func hide_and_watch() -> void:
	var s := d.sets.spots
	d.extras.clear()
	d.talking = true
	d.sound("sfx/switch.wav",s.switch,-8.)
	d.sets.bath_light.light_energy = 0.
	d.ease_to(d.sets.bath_door,"rotation:y",-.9,.5)
	d.create_tween().tween_property(d.body,"global_position",Vector3(X+2.34,.02,7.76),.8).set_trans(Tween.TRANS_SINE)
	d.gaze(Vector3(X+2.52,1.42,6.2),.9)
	d.cast("과장","kacho",Vector3(X+3.5,0,9.6),180.,"Idle_Loop")
	knife()
	if freed:
		d.sound("animals/meow_1.ogg",Vector3(X+3.5,.3,9.4),2.)
		animate("walk")
		cat_run([Vector3(X+3.5,0,10.8)],false)
		await d.wait(.7)
		kitten.visible = false
		d.tell.say("어이쿠. …너 어떻게 나왔니.",0.,"과장")
		await d.tell.quiet()
	d.sound("sfx/metal_close.ogg",s.front,0.)
	await d.wait(.6)
	await d.march("과장",[Vector3(X+3.5,0,6.2)],.95)
	d.turn_to("과장",Vector3(X+2.,0,7.6),.8)
	await d.wait(1.1)
	d.place_air.hush(.05)
	await d.march("과장",[Vector3(X+2.46,0,6.2)],.7)
	d.turn_to("과장",Vector3(X+2.34,0,7.76),.7)
	await d.wait(1.7)
	d.tell.say("나비야.",1.6,"과장")
	d.people["과장"].grin = true
	await d.wait(3.6)
	d.tell.say("…없네.",1.4,"과장")
	await d.tell.quiet()
	d.people["과장"].grin = false
	d.place_air.back(2.)
	var away: Array = [Vector3(X+3.5,0,6.1),Vector3(X+3.5,0,3.65),Vector3(X+1.35,0,3.6),COOK]
	if skipping:
		away = [COOK]
	await d.march("과장",away,1.5)
	d.people["과장"].acting.path = [[0.,COOK,-90.]]
	d.ease_to(d.sets.bath_door,"rotation:y",-1.75,1.2)
	await d.wait(.8)
	d.talking = false

const COOK := Vector3(X+1.02,0,1.8)

func knife() -> void:
	var person: HareStoryPerson = d.people["과장"].person
	person.bleed(["hand_r","cuff_r"])
	if person.has_meta("knife"):
		return
	person.set_meta("knife",true)
	var hand := BoneAttachment3D.new()
	hand.bone_name = "hand_r"
	person.skeleton.add_child(hand)
	for part: Array in [[Vector3(.02,.13,.028),Vector3(0,.09,.03),Color(.12,.09,.07)],[Vector3(.006,.19,.045),Vector3(0,.09,.15),Color(.78,.80,.82)]]:
		var piece := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(part[0].x,part[0].z,part[0].y)
		piece.mesh = box
		var steel := StandardMaterial3D.new()
		steel.albedo_color = part[2]
		steel.roughness = .3
		piece.material_override = steel
		piece.position = part[1]
		hand.add_child(piece)

## 칼질 소리가 날 때만 움직인다. 멎었을 때 움직이면 붙잡힌다.
func sneak() -> void:
	var s := d.sets.spots
	busy = true
	while true:
		caught = false
		skipping = false
		ear = "chop"
		left = 4.2
		beat = 0.
		slip = 0.
		await d.reach("현관으로 나간다",Vector3(X+3.5,0,9.45),.8,"칼질 소리가 나는 동안에만 움직인다")
		for row: Array in [["사슬을 벗긴다","벗기기"],["자물쇠를 돌린다","돌리기"]]:
			if caught:
				break
			await d.step(row[0],s.front,row[1],1.7,"칼질 소리가 날 때")
			if not caught and ear=="hush" and not skipping:
				caught = true
			if not caught:
				d.sound("sfx/metal_open.ogg",s.front,-12.)
				await d.wait(.5)
		if not caught or skipping:
			break
		await seized(Vector3(X+2.34,.02,7.7),.1)
		d.sets.bath_door.rotation.y = -1.75
		d.people["과장"].at = COOK
		d.people["과장"].acting.path = [[0.,COOK,-90.]]
		await d.tell.light(.6)
		d.talking = false
	ear = ""

## 어깨를 붙잡히고 그 앞에서 다시 한다. 글은 띄우지 않는다.
func seized(back: Vector3,yaw: float) -> void:
	d.talking = true
	ear = ""
	var who: Dictionary = d.people["과장"]
	var ahead := Vector3(-sin(d.body.look.x),0,-cos(d.body.look.x))
	who.at = d.body.global_position-ahead*.75
	who.acting.path = [[0.,who.at,rad_to_deg(atan2(ahead.x,ahead.z))]]
	who.acting.clips = [[0.,"Idle_Loop",0.,1.,0.]]
	d.place_air.hush(.02)
	await d.wait(.35)
	HareStoryBank.play(self,"breath_in",8.)
	await d.gaze(who.at+Vector3.UP*1.55,.22)
	await d.wait(.7)
	await d.tell.dark(.06)
	await d.wait(.9)
	d.body.place(back,yaw)
	d.place_air.back(.5)

func jump() -> void:
	skipping = true
	d.stepped.emit()

func _physics_process(dt: float) -> void:
	if ear=="" or d.talking:
		return
	var one: Dictionary = d.people["과장"]
	left -= dt
	beat -= dt
	var speed := Vector2(d.body.velocity.x,d.body.velocity.z).length()
	if ear=="chop":
		if beat<=0.:
			# 멎기 직전에는 느려진다.
			beat = .36 if left>1.2 else .62
			HareStoryBank.play(self,"knife",2.,COOK+Vector3(-.4,1.,0))
			one.chop = 1.
		if left<=0.:
			ear = "hush"
			left = randf_range(1.5,2.3)
			slip = 0.
			d.turn_to("과장",Vector3(X+3.5,0,4.6),.5)
	else:
		# 멈춘 뒤 잠깐은 봐준다.
		if speed>.3:
			slip += dt
		if slip>.55:
			caught = true
			d.stepped.emit()
			return
		if left<=0.:
			ear = "chop"
			left = randf_range(3.,4.6)
			beat = .3
			d.turn_to("과장",COOK+Vector3(-1,0,0),.4)

# --- 뛰쳐나간다 ---

func flee() -> void:
	var s := d.sets.spots
	busy = false
	d.sound("sfx/metal_open.ogg",s.front,2.)
	d.ease_to(d.sets.front_door,"rotation:y",-1.55,.5)
	d.place_air.place("woods")
	d.tell.say("벌써 가시게요?",0.,"과장")
	while true:
		caught = false
		chase()
		await d.reach("차까지 뛴다",s.his_lot+Vector3(1.6,0,0),1.5,"Shift")
		if not caught:
			break
		await seized(Vector3(X+3.6,-.05,11.1),-PI/2)
		await d.tell.light(.4)
		d.talking = false
	chasing = false

var chasing := false

## 복도 끝까지 따라온다. 걷다가 뛴다. 계단 앞에서 멈춰 내려다본다.
func chase() -> void:
	var one: Dictionary = d.people["과장"]
	var way := [Vector3(X+3.5,0,4.4),Vector3(X+3.5,0,10.0),Vector3(X+3.7,-.08,11.1),Vector3(X+8.9,-.08,11.35)]
	var at: Vector3 = way[0]
	var k := 1
	var since := d.clock
	chasing = true
	one.acting.clips = [[0.,"Walk_Loop",0.,1.5,0.]]
	var ran := false
	while chasing and k<way.size():
		await get_tree().process_frame
		var dt := get_process_delta_time()
		var pace := 2.2 if d.clock-since<2.6 else 3.7
		if pace>3. and not ran:
			ran = true
			one.acting.clips = [[0.,"Jog_Fwd_Loop",0.,1.1,0.]]
			HareStoryBank.play(self,"run_behind",2.,at)
		var by: Vector3 = way[k]-at
		if by.length()<pace*dt:
			at = way[k]
			k += 1
		else:
			at += by.normalized()*pace*dt
		one.at = at
		one.acting.path = [[0.,at,rad_to_deg(atan2(by.x,by.z))]]
		if d.body.global_position.distance_to(at)<.95:
			caught = true
			chasing = false
			d.stepped.emit()
			return
	if not chasing:
		return
	chasing = false
	one.acting.clips = [[0.,"Idle_Loop",0.,1.,0.]]
	one.acting.path = [[0.,at,180.]]
	d.tell.say("월요일에 봬요!",0.,"과장")

# --- 아래에서 올려다본다 ---

func below() -> void:
	var s := d.sets.spots
	var at: Vector3 = s.his_lot
	await d.step("경찰에 전화한다",at+Vector3(.8,.95,-.1),"전화 걸기",2.2)
	d.talking = true
	d.hide_all()
	await d.wait(1.4)
	d.talking = false
	await d.talk("",[["전화","네, 경찰입니다. 사건입니까, 사고입니까?"]])
	d.talking = true
	await d.gaze(at+Vector3(0,.7,-1.9),1.2)
	await d.wait(1.6)
	d.talking = false
	await d.talk("",[["전화","여보세요? 지금 타고 계신 차 번호부터 말씀해 주시겠어요?"]])
	d.talking = true
	await d.wait(1.8)
	d.talking = false
	await d.talk("",[["나","…잘못 걸었습니다."]])
	d.talking = true
	await d.wait(.9)
	# 베란다에 불이 켜진다.
	d.sound("sfx/switch.wav",s.window,8.)
	d.sets.lamps.veranda.light_energy = 1.2
	d.cast("과장","kacho",Vector3(X+5.1,-.02,-.42),180.,"Fixing_Kneeling",1.)
	var him: Dictionary = d.people["과장"]
	him.acting.clips = [[d.clock+him.offset-.1,"Fixing_Kneeling",.6,.55,0.]]
	await d.gaze(s.planters+Vector3(0,.2,.3),1.0)
	d.body.process_mode = Node.PROCESS_MODE_DISABLED
	d.create_tween().tween_property(d.body.camera,"fov",30.,2.2).set_trans(Tween.TRANS_SINE)
	await d.wait(3.4)
	HareStoryBank.play(self,"pat",12.,s.planters)
	await d.wait(2.2)
	d.cast("과장","kacho",Vector3(X+5.1,-.02,-.42),180.,"Idle_Loop")
	d.people["과장"].grin = true
	await d.wait(3.2)
	await d.tell.dark(.5)
	d.body.camera.fov = 72.
	d.body.process_mode = Node.PROCESS_MODE_INHERIT
	d.people["과장"].grin = false
	d.sets.lamps.veranda.light_energy = 0.
	d.people["과장"].person.bleed([])
	d.talking = false

# --- 욕조 ---

## 욕조 안: 얼음물에 잠긴 고양이와 개. 동물 모형의 자는 자세를 쓴다.
func dress_tub() -> void:
	if not cats.is_empty():
		return
	var ice := MeshInstance3D.new()
	var top := PlaneMesh.new()
	top.size = Vector2(1.5,.69)
	ice.mesh = top
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(.26,.05,.045,.86)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness = .15
	ice.material_override = water
	add_child(ice)
	ice.position = Vector3(HareDaily.FLAT+2.1,.36,8.625)
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i in 26:
		var cube := MeshInstance3D.new()
		var block := BoxMesh.new()
		block.size = Vector3(.05,.04,.05)*dice.randf_range(.8,1.5)
		cube.mesh = block
		var clear := StandardMaterial3D.new()
		clear.albedo_color = Color(.80,.88,.90)
		clear.roughness = .1
		cube.material_override = clear
		add_child(cube)
		cube.position = Vector3(HareDaily.FLAT+dice.randf_range(1.42,2.78),.365,dice.randf_range(8.33,8.92))
		cube.rotation = Vector3(dice.randf(),dice.randf()*3.,dice.randf())
	for row: Array in [["cat_ginger",1.62,8.52,.4,1.],["cat_black",1.98,8.74,2.4,1.],["cat_grey",2.02,8.46,-1.,1.],["cat_tabby",2.62,8.76,3.6,1.],["cat_black",2.42,8.52,.9,1.75]]:
		var one := HareStoryPerson.open("res://assets/animals/"+row[0]+".glb") as Node3D
		add_child(one)
		one.position = Vector3(HareDaily.FLAT+row[1],.30 if row[4]<1.5 else .22,row[2])
		one.scale = Vector3.ONE*row[4]
		one.rotation = Vector3(0,row[3],0)
		var mover := one.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
		mover.play("sleep")
		mover.advance(.1)
		mover.pause()
		# 모로 뉘어 물에 반쯤 잠기게 한다. 젖은 털은 어둡다.
		one.rotate_object_local(Vector3.BACK,.55)
		coat(one,row[0],1.)
		cats.append(one)
	# 가장자리와 바닥에 흐른 피. 배수구 쪽으로 끌린 자국이 마르고 있다.
	for row: Array in [[HareStoryStain.pool(.55,2.),Vector3(X+2.35,.014,7.95),0.],[HareStoryStain.drops(1.1,4.),Vector3(X+1.9,.015,7.7),0.],[HareStoryStain.drops(.6,7.),Vector3(X+1.95,.563,8.24),0.],
			[HareStoryStain.drag(Vector3(X+2.3,.016,8.0),Vector3(X+1.7,.016,7.35),.3,3.),Vector3.INF,0.]]:
		var spill: HareStoryStain = row[0]
		add_child(spill)
		if (row[1] as Vector3).is_finite():
			spill.position = row[1]
		spill.fresh = .5
	# 첫 고양이의 목줄과 이름표
	var tag := MeshInstance3D.new()
	var plate := BoxMesh.new()
	plate.size = Vector3(.05,.05,.008)
	tag.mesh = plate
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(.85,.12,.10)
	tag.material_override = red
	add_child(tag)
	tag.position = Vector3(HareDaily.FLAT+1.72,.42,8.45)
	tag.rotation = Vector3(-1.1,.3,0)
	# 이동장과 산 고양이
	carrier = Node3D.new()
	add_child(carrier)
	carrier.position = Vector3(HareDaily.FLAT+2.68,0,7.55)
	for bar: Array in [[Vector3(0,.02,0),Vector3(.42,.04,.34)],[Vector3(0,.36,0),Vector3(.42,.03,.34)],[Vector3(.2,.19,0),Vector3(.02,.34,.34)],[Vector3(0,.19,.16),Vector3(.42,.34,.02)],[Vector3(0,.19,-.16),Vector3(.42,.34,.02)]]:
		var side := MeshInstance3D.new()
		var form := BoxMesh.new()
		form.size = bar[1]
		side.mesh = form
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(.55,.60,.70)
		side.material_override = paint
		side.position = bar[0]
		carrier.add_child(side)
	for i in 5:
		var rail := MeshInstance3D.new()
		var form := BoxMesh.new()
		form.size = Vector3(.01,.32,.012)
		rail.mesh = form
		rail.position = Vector3(-.2,.19,-.13+i*.065)
		rail.name = "Bar%d"%i
		carrier.add_child(rail)
	kitten = HareStoryPerson.open("res://assets/animals/cat_calico.glb") as Node3D
	add_child(kitten)
	kitten.position = carrier.position+Vector3(.02,.04,0)
	kitten.rotation.y = -PI/2
	kitten.scale = Vector3.ONE*.72
	coat(kitten,"cat_calico",0.)
	animate("sit")

## 낮은 해상도라 털 가닥은 감추고 살갗에 털색만 칠한다. [바탕, 줄무늬]
const FUR := {"cat_ginger":["c98a4a","9c5c26"],"cat_black":["2a2624","1c1a19"],"cat_grey":["8b8c8c","6a6b6e"],"cat_tabby":["8d7a62","453729"],"cat_calico":["ece4d6","c07a3c"]}

static func coat(one: Node3D,kind: String,wet: float) -> void:
	var hide := StandardMaterial3D.new()
	hide.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	hide.albedo_color = Color(0,0,0,0)
	var fur := ShaderMaterial.new()
	fur.shader = preload("res://story/daily/coat.gdshader")
	fur.set_shader_parameter("base",Color(FUR[kind][0]))
	fur.set_shader_parameter("stripe",Color(FUR[kind][1]))
	fur.set_shader_parameter("wet",wet)
	var eye := StandardMaterial3D.new()
	eye.albedo_color = Color(.05,.06,.03)
	eye.roughness = .1
	for skin: MeshInstance3D in one.find_children("*","MeshInstance3D",true,false):
		for k in skin.mesh.get_surface_count():
			skin.set_surface_override_material(k,{"Skin":fur,"Eyes":eye}.get(skin.mesh.surface_get_material(k).resource_name,hide))

func animate(clip: String) -> void:
	var mover := kitten.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	mover.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	mover.play(clip,.15,2.4 if clip=="walk" else 1.)

## 문을 열어 주면 고양이가 발밑을 지나 복도로 달아난다. 눈이 따라간다.
func run_away() -> void:
	freed = true
	HareStoryBag.mark("freed_cat")
	for i in 5:
		carrier.get_node("Bar%d"%i).visible = false
	d.sound("sfx/metal_open.ogg",carrier.global_position,-6.)
	d.sound("animals/meow_0.ogg",carrier.global_position,0.)
	animate("walk")
	await cat_run([Vector3(X+2.15,0,7.5),Vector3(X+2.15,0,6.2),Vector3(X+3.4,0,6.1),Vector3(X+3.5,0,9.5)],true)
	animate("sit")
	kitten.rotation.y = 0.

func cat_run(way: Array,watch: bool) -> void:
	var go := create_tween()
	var from := kitten.position
	for to: Vector3 in way:
		var by := to-from
		go.tween_callback(func() -> void: kitten.rotation.y = atan2(by.x,by.z))
		go.tween_property(kitten,"position",to,by.length()/3.6)
		from = to
	if watch:
		d.talking = true
		var turn := d.create_tween()
		turn.tween_method(func(_k: float) -> void:
			var by := kitten.global_position+Vector3.UP*.3-d.body.now.origin
			d.body.look.x = lerp_angle(d.body.look.x,atan2(-by.x,-by.z),.2)
			d.body.look.y = lerpf(d.body.look.y,atan2(by.y,Vector2(by.x,by.z).length()),.2),0.,1.,1.1)
		await turn.finished
		d.talking = false
	await go.finished

## 덮개를 세 번에 나눠 말아 걷는다.
func unroll(part: int) -> void:
	d.talking = true
	d.sound("sfx/lid_open.ogg",d.sets.spots.tub,-4.)
	d.sets.roll.visible = true
	var last := [3,7,10][part] as int
	for i in range([0,3,7][part],last):
		var one := d.sets.lids[9-i]
		one.visible = false
		d.sets.roll.position.x = one.position.x-.08
		d.sets.roll.scale = Vector3(1.+i*.13,1.,1.+i*.13)
		await d.wait(.085)
	uncovered = last
	if part==2:
		# 다 말리면 욕조 끝에 얹힌다.
		d.sets.roll.position = Vector3(HareDaily.FLAT+1.33,.66,8.62)
	d.talking = false

func cover() -> void:
	d.talking = true
	d.sound("sfx/lid_close.ogg",d.sets.spots.tub,-4.)
	for one in d.sets.lids:
		one.visible = true
		await d.wait(.05)
	d.sets.roll.visible = false
	d.talking = false
