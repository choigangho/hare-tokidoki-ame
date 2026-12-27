class_name HareDaily extends Node3D
## 일상 부분. 회사 일이 이상하게 잘 풀림 → 밤에 검색 → 과장 집의 욕조 → 휴가.
##     godot --path game res://story/daily/Daily.tscn [-- --part bath]
signal finished
signal stepped
const PARTS := ["monday","night","friday","home","holiday"]
const FLAT := 80.
var goal := ""
var beacon := Vector3.INF
var checkpoint := ""
var body: HareBody
var guide := HareStoryPrompt.new()
var tell: HareStoryTell
var sets := HareDailySets.new()
var air := Environment.new()
var search: HareDailySearch
## 지금 해야 하는 일 하나와, 언제든 해 볼 수 있는 일들 {이름: [자리, 글, 할 일]}
var want := {}
var extras := {}
var offer := Callable()
var people := {}
var clock := 0.
var talking := false
var seen := {}
var cans := 0
var hum := AudioStreamPlayer.new()
var dread := AudioStreamPlayer.new()
var cats: Array[Node3D] = []
var carrier: Node3D
var kitten: Node3D
var uncovered := 0
var freed := false
var sheet: Array[MeshInstance3D] = []

var built := false

## 나무에 붙기 전에 다른 스레드에서 지어 둔다.
func build_ahead() -> void:
	if not built:
		built = true
		sets.build()

func _ready() -> void:
	tell = HareStoryTell.of(self)
	var world := WorldEnvironment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(.02,.02,.025)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(.85,.92,1.)
	air.ambient_light_energy = .42
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = air
	add_child(world)
	build_ahead()
	add_child(sets)
	body = HareBody.new()
	body.outfit = HareStoryPerson.make("husband")
	add_child(body)
	body.use = use
	body.shovel.loose = false
	body.stoops = false
	body.climbs = false
	guide.body = body
	add_child(guide)
	guide.lines.text = "WASD 걷기 · 마우스 둘러보기 · E 하기 · Esc 메뉴"
	dread.stream = drone(48.,.5)
	dread.volume_db = -60.
	hum.stream = drone(100.,.08)
	hum.volume_db = -34.
	for one: AudioStreamPlayer in [dread,hum]:
		add_child(one)
		one.play()
	var words := OS.get_cmdline_user_args()
	if "--part" in words and checkpoint=="":
		checkpoint = words[words.find("--part")+1]
	if "--play" in words and get_tree().current_scene==self:
		var pilot: Node = load("res://tests/BodyPlay.gd").new()
		pilot.set("yard",self)
		add_child(pilot)
	run.call_deferred()

func run() -> void:
	for i in range(maxi(0,PARTS.find(checkpoint)),PARTS.size()):
		checkpoint = PARTS[i]
		await call(PARTS[i])
	goal = ""
	finished.emit()

# --- 도구 ---

static func drone(low: float,rough: float) -> AudioStreamWAV:
	# 1초짜리가 이음매 없이 되풀이되도록 높이를 정수로 둔다.
	var data := PackedByteArray()
	data.resize(44100)
	for i in 22050:
		var t := i/22050.
		var v := sin(TAU*low*t)*.5+sin(TAU*(low+1.)*t)*.3+sin(TAU*low*3.*t)*rough*.3+sin(TAU*(low*2.+3.)*t)*rough*.2
		data.encode_s16(i*2,int(clampf(v,-1.,1.)*20000.))
	var made := AudioStreamWAV.new()
	made.format = AudioStreamWAV.FORMAT_16_BITS
	made.mix_rate = 22050
	made.data = data
	made.loop_mode = AudioStreamWAV.LOOP_FORWARD
	made.loop_end = 22050
	return made

func sound(name_: String,at := Vector3.INF,db := 0.) -> void:
	var path := ProjectSettings.globalize_path("res://assets/audio/"+name_)
	var stream: AudioStream = AudioStreamOggVorbis.load_from_file(path) if name_.ends_with("ogg") else AudioStreamWAV.load_from_file(path)
	var voice: Node = AudioStreamPlayer3D.new() if at.is_finite() else AudioStreamPlayer.new()
	voice.set("stream",stream)
	voice.set("volume_db",db)
	add_child(voice)
	if at.is_finite():
		(voice as AudioStreamPlayer3D).global_position = at
		voice.set("unit_size",4.)
	voice.connect("finished",voice.queue_free)
	voice.call("play")

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds,false).timeout

## 말이 오가는 동안에는 걷지 못하고, 말하는 사람 쪽으로 고개가 간다.
func talk(who: String,rows: Array) -> void:
	talking = true
	var kept := goal
	goal = ""
	for row: Array in rows:
		tell.say(row[1],0. if row.size()<3 else row[2],row[0])
	if people.has(who):
		body.peer_at = Vector3.ZERO
		facing = who
	await tell.quiet()
	facing = ""
	talking = false
	goal = kept if want.is_empty() else goal

var facing := ""

func step(text: String,at: Vector3,hint: String,far := 1.75) -> void:
	goal = text
	beacon = at
	want = {"at":at,"hint":hint,"far":far}
	await stepped
	want = {}
	goal = ""
	beacon = Vector3.INF

## 그 자리에 닿으면 끝나는 일
func reach(text: String,at: Vector3,near := 1.) -> void:
	goal = text
	beacon = at+Vector3.UP
	want = {"at":at,"hint":"","near":near}
	await stepped
	want = {}
	goal = ""
	beacon = Vector3.INF

func skip() -> void:
	if search:
		search.jump()
	elif not want.is_empty() and not talking:
		sound("sfx/switch.wav",Vector3.INF,-12.)
		stepped.emit()

func use() -> bool:
	if not offer.is_valid() or talking:
		return false
	offer.call()
	return true

func mark(_what: String) -> Vector3:
	return want.at if not want.is_empty() else body.now.origin-body.now.basis.z

func _physics_process(_dt: float) -> void:
	guide.hint = ""
	offer = Callable()
	if talking or search:
		return
	var rows := []
	if not want.is_empty():
		if want.has("near"):
			if Vector2(body.global_position.x-want.at.x,body.global_position.z-want.at.z).length()<want.near:
				stepped.emit()
				return
		else:
			rows.append({"at":want.at,"far":want.far,"hint":want.hint,"act":func() -> void: stepped.emit(),"first":.3,"slack":.6})
	for key: String in extras:
		rows.append({"at":extras[key][0],"hint":extras[key][1],"act":extras[key][2],"slack":.6})
	var row := HareStoryReach.pick(body,rows)
	if not row.is_empty():
		guide.hint = "E  "+row.hint
		offer = row.act

func _process(dt: float) -> void:
	clock += dt
	if tidy_clock>0. and not talking:
		# 덮지 않고 나가거나 너무 머뭇거리면 과장이 먼저 들어온다.
		tidy_clock -= dt
		if body.global_position.x>FLAT+3. :
			tidy_clock = -1.
		if tidy_clock<=0. and want.get("hint","")=="덮기":
			tidy_clock = -1.
			stepped.emit()
	if talking:
		body.keys = Vector2.ZERO
		body.busy = maxf(body.busy,.1)
		if facing!="" and people.has(facing):
			var head: Vector3 = people[facing].at+Vector3.UP*people[facing].eye
			var by: Vector3 = head-body.now.origin
			var goal_ := Vector2(atan2(-by.x,-by.z),atan2(by.y,Vector2(by.x,by.z).length()))
			body.look.x = lerp_angle(body.look.x,goal_.x,1.-exp(-4.*dt))
			body.look.y = lerpf(body.look.y,goal_.y,1.-exp(-4.*dt))
	for name_: String in people:
		var one: Dictionary = people[name_]
		if one.person.visible and body.global_position.distance_to(one.at)<14.:
			one.acting.pose(clock+one.offset)
			var beat := fposmod(clock+one.offset,3.9)
			var mouth := 0.
			if tell.speaking>0. and tell.talk.visible_ratio<1. and tell.talk.get_parsed_text().strip_edges().begins_with(name_):
				mouth = absf(sin(clock*13.))*.3
			one.person.face(mouth,clampf(1.-absf(beat-3.7)/.09,0.,1.))

## 사람 하나를 세우거나 앉힌다. 빚은 몸이 아직 없으면 주인공 몸에 다른 색을 입힌다.
func cast(name_: String,model: String,at: Vector3,yaw: float,clip: String,eye := 1.55) -> void:
	if people.has(name_):
		var old: Dictionary = people[name_]
		old.person.visible = true
		old.at = at
		old.eye = eye
		old.acting.path = [[0.,at,yaw]]
		old.acting.clips = [[0.,clip,0.,1.,0.]]
		return
	var ready := HareStoryPerson.LOOKS.has(model) and FileAccess.file_exists(HareStoryPerson.FOLDER+model+".glb")
	var person := HareStoryPerson.make(model if ready else "husband")
	if not ready:
		var tint: Color = {"bucho":Color("4a3a2c"),"kacho":Color("5b5f63"),"clerk":Color("8fa9bd")}.get(model,Color("444444"))
		for part: String in ["jacket","trousers"]:
			person.materials[part].set_shader_parameter("tone",tint if part=="jacket" else tint.darkened(.35))
	add_child(person)
	var acting := HareStoryActing.new(person)
	acting.path = [[0.,at,yaw]]
	acting.clips = [[0.,clip,0.,1.,0.]]
	acting.look = [[0.,1e9,.01,func(_t: float) -> Vector3:
		var there := body.now.origin
		var by: Vector3 = there-people[name_].at
		var ahead := Basis(Vector3.UP,deg_to_rad(acting.path[0][2]))*Vector3(0,0,1)
		# 앞쪽 가까이 온 사람만 쳐다본다.
		return there if by.length()<3.4 and by.normalized().dot(ahead)>.15 else people[name_].at+ahead*3.+Vector3.UP*1.1]]
	people[name_] = {"person":person,"acting":acting,"at":at,"eye":eye,"offset":people.size()*1.7}

## 앉은 채로 의자를 돌려 이쪽을 본다.
func swivel(name_: String) -> void:
	var one: Dictionary = people[name_]
	var by: Vector3 = body.global_position-one.at
	var from: float = deg_to_rad(one.acting.path[0][2])
	var to := from+wrapf(atan2(by.x,by.z)-from,-PI,PI)
	var move := create_tween()
	move.tween_method(func(a: float) -> void: one.acting.path[0][2] = rad_to_deg(a),from,to,.9).set_trans(Tween.TRANS_SINE)
	sound("sfx/wood_open.ogg",one.at+Vector3.UP*.4,-14.)

func hide_all() -> void:
	for one: Dictionary in people.values():
		one.person.visible = false

func office_people(boss: bool,chief: bool) -> void:
	hide_all()
	if boss:
		cast("부장","bucho",sets.spots.bucho,-90.,"Idle_Loop")
	if chief:
		cast("과장","kacho",sets.spots.kacho,90.,"Sitting_Idle_Loop",1.15)
	cast("동료","clerk",sets.spots.clerk,180.,"Sitting_Idle_Loop",1.12)

func enter(at: Vector3,yaw: float,ambient: float,tint := Color(.85,.92,1.)) -> void:
	air.ambient_light_energy = ambient
	air.ambient_light_color = tint
	body.place(at+Vector3.UP*.03,yaw)
	extras.clear()

# --- 월요일: 이상하게 잘 풀리는 회사 ---

func monday() -> void:
	await tell.dark(.01,"월요일")
	enter(sets.spots.office_door,-1.04,.42)
	office_people(true,true)
	office_extras()
	await wait(1.6)
	await tell.light(.8)
	await talk("부장",[["부장","자네! 이리 좀 와 봐!"]])
	await step("부장에게 가기",sets.spots.bucho+Vector3(-.2,1.4,0),"말 걸기",2.3)
	await talk("부장",[["부장","지난번에 같이 술 마신 거래처 있잖아."],["나","…네."],["부장","아침에 전화 왔어. 계약하겠대."],["나","네?"],
		["부장","3년 치로. 값도 그쪽에서 먼저 올려 부르고."]])
	var pick: int = await tell.ask("부장: 술자리에서 대체 뭐라고 한 거야?",["열심히 하겠다고요","기억이 안 납니다"])
	await talk("부장",[["부장",["그런 말로 되는 거였어? 나는 20년을 했는데.","그래. 진짜 고수는 기억을 못 하지."][pick]],["부장","이거 세 부만 복사해 와."]])
	copy_warning()
	await step("계약서 세 부 복사하기",sets.spots.copier,"복사하기")
	warned = true
	await copy_three()
	await step("부장에게 계약서 주기",sets.spots.bucho+Vector3(-.2,1.4,0),"건네기",2.3)
	await talk("부장",[["부장","빠르네. 저기 가서 커피라도 뽑아 먹어."]])
	await step("자판기에서 커피 뽑기",sets.spots.vending,"100엔 넣기")
	await vend(3)
	await talk("",[["나","…하나만 눌렀는데."],["동료","그 자판기, 원래 돈만 먹는 애거든요?"]])
	extras["vending"] = [sets.spots.vending,"또 눌러 보기",func() -> void: vend(1)]
	await step("과장에게 커피 하나 주기",sets.spots.kacho+Vector3(.1,1.15,0),"커피 주기",2.4)
	swivel("과장")
	await talk("과장",[["과장","아, 고마워요."],["과장","요즘 일이 잘 풀리죠?"],["나","네. 이상하게요."],["과장","이상할 건 없죠."]])
	# 말장난 하나를 위해 사무실 소리를 끊는다.
	hum.stream_paused = true
	await wait(.9)
	await talk("과장",[["과장","근데 뭐 묻었어요."]])
	await wait(1.7)
	await talk("과장",[["나","…네?",2.],["과장","소매에요. 흙."]])
	hum.stream_paused = false
	await talk("과장",[["나","아. 화분을 좀, 분갈이를 하느라."],["과장","그거 얕게 묻으면 안 돼요. 다 드러나요."]])
	await wait(.6)

var warned := false

func copy_warning() -> void:
	while not warned and not want.is_empty() or want.is_empty():
		if warned:
			return
		if body.global_position.distance_to(Vector3(sets.spots.copier.x,0,sets.spots.copier.z))<3.2:
			warned = true
			tell.say("아, 그거 고장이에요. 3년 됐어요.",0.,"동료")
			return
		await get_tree().process_frame

func copy_three() -> void:
	talking = true
	var mat := sets.copier_light.material_override as StandardMaterial3D
	mat.emission = Color(.2,.95,.35)
	sound("sfx/slide_open.wav",sets.spots.copier)
	for i in 3:
		await wait(.55)
		sound("sfx/slide_close.wav",sets.spots.copier,-4.)
		var paper := sets.glow(Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(10.95,.70+i*.006,6.6)),Vector2(.28,.4),Color(.95,.95,.92),.7)
		sheet.append(paper)
		var slide := create_tween()
		slide.tween_property(paper,"position:x",10.76,.35)
	await wait(.5)
	for one in sheet:
		one.queue_free()
	sheet.clear()
	talking = false
	await talk("",[["동료","…어?"],["동료","그거 때문에 본사에 열두 번 전화했거든요, 제가."]])

func vend(count: int) -> void:
	for i in count:
		sound("sfx/metal_open.ogg",sets.spots.vending,-2.)
		await wait(.35)
		var can := MeshInstance3D.new()
		var tin := CylinderMesh.new()
		tin.top_radius = .033
		tin.bottom_radius = .033
		tin.height = .11
		tin.radial_segments = 8
		can.mesh = tin
		can.material_override = sets.skin("glaze").duplicate()
		(can.material_override as StandardMaterial3D).albedo_color = [Color(.45,.25,.12),Color(.75,.15,.12),Color(.2,.45,.3)][cans%3]
		add_child(can)
		can.position = Vector3(.8,.4,5.7)
		var end: Vector3 = sets.spots.cans+Vector3(.12+.13*(cans%5)+randf()*.05,.034,-.35+.17*(cans/5%4)+randf()*.06)
		var roll := create_tween().set_parallel()
		roll.tween_property(can,"position",end,.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		roll.tween_property(can,"rotation",Vector3(PI/2,randf()*TAU,0),.4)
		cans += 1
		await wait(.4)
	if cans==8:
		tell.say("그만 눌러요. 무서워요.",0.,"동료")
	elif cans==14:
		tell.say("이제 자판기가 비었다.")
		extras.erase("vending")

func note(key: String,at: Vector3,hint: String,text: String) -> void:
	extras[key] = [at,hint,func() -> void:
		seen[key] = true
		tell.hush()
		tell.say(text)]

func office_extras() -> void:
	note("clerk",sets.spots.clerk+Vector3(0,1.15,0),"말 걸기","바빠 보인다. 화면에는 카드놀이가 떠 있다.")
	note("goal_paper",Vector3(7.2,1.9,8.4),"읽기","이달의 목표: 열심히 하기. 지난달에도 같았다.")

# --- 그날 밤: 검색 ---

func night() -> void:
	await tell.dark(.7,"그날 밤")
	hide_all()
	enter(sets.spots.study_in,.35,.13,Color(.5,.6,.9))
	hum.volume_db = -42.
	note("books",Vector3(42.9,1.2,2.1),"보기","육아책 사이에 『좋은 아빠가 되는 법』이 있다. 비닐도 안 뜯었다.")
	note("toy",Vector3(40.6,.15,1.8),"보기","아이가 두고 간 덤프트럭. 짐칸에 진짜 흙이 들어 있다.")
	await wait(1.4)
	await tell.light(.8)
	tell.say("그 집이 자꾸 생각난다.")
	await step("컴퓨터 켜기",sets.spots.pc,"앉기")
	sound("sfx/switch.wav",sets.spots.pc)
	search = HareDailySearch.new()
	add_child(search)
	body.process_mode = Node.PROCESS_MODE_DISABLED
	goal = "땅속의 집에 대해 찾아보기"
	await search.closed
	search.queue_free()
	search = null
	goal = ""
	body.process_mode = Node.PROCESS_MODE_INHERIT
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	talking = true
	await wait(1.2)
	tell.say("14일이면…",2.2)
	await tell.quiet()
	await wait(1.)
	await talk("",[["나","미친 사람이네."]])
	await wait(.8)
	sound("sfx/wood_open.ogg",Vector3(41.,1.,4.2))
	talking = true
	await wait(.5)
	# 뒤에서 아이가 부른다. 고개가 문 쪽으로 간다.
	var turn := create_tween()
	turn.tween_method(func(k: float) -> void: body.look.x = k,body.look.x,PI*.92,1.1).set_trans(Tween.TRANS_SINE)
	tell.say("아빠, 뭐 봐?",0.,"아이")
	await tell.quiet()
	talking = false
	var pick: int = await tell.ask("뭐라고 할까",["낚시 도구","일하는 거야"])
	await talk("",[["나",["낚시 도구 봐.","일하는 거야."][pick]],["아이",["아빠 낚시 안 하잖아.","회사 좋아졌다며. 근데 왜 안 웃어?"][pick]],
		["아이","삽 살 거면 내 것도 사 줘. 바다 가서 쓰게."]])
	talking = true
	await wait(1.6)
	talking = false
	hum.volume_db = -34.

# --- 금요일: 심부름 ---

func friday() -> void:
	await tell.dark(.7,"금요일")
	enter(sets.spots.my_seat+Vector3(.7,0,.3),-.9,.42)
	office_people(true,false)
	office_extras()
	await wait(1.6)
	await tell.light(.8)
	await step("부장에게 가기",sets.spots.bucho+Vector3(-.2,1.4,0),"말 걸기",2.3)
	await talk("부장",[["부장","과장이 출장 갔는데 서류를 집에 두고 갔대."],["부장","자네가 좀 갔다 와. 열쇠는 우편함에 있다고."],
		["나","제가요?"],["부장","자네를 콕 집던데? 둘이 친했어?"]])
	await step("회사 나가기",sets.spots.door_out,"나가기")
	sound("sfx/wood_open.ogg")

# --- 과장 집 ---

func home() -> void:
	await tell.dark(.7,"과장 집")
	hide_all()
	dress_tub()
	enter(sets.spots.entry,0.,.20,Color(1.,.9,.78))
	var s := sets.spots
	note("calendar",s.calendar,"달력 보기","점을 찍은 날이 있다. 그 이틀 뒤마다 별이 있다.")
	note("flyers",s.flyers,"전단지 보기","고양이와 개를 찾는 전단지. 여섯 장을 줄 맞춰 붙여 놨다. 미캉, 구로, 소라…")
	note("prizes",s.prizes,"상자 보기","전부 경품이다. 밥솥, 쌀, 여행 가방. 운이 좋은 사람이네.")
	note("feed",s.feed,"포대 보기","사료가 세 포대. 밥그릇은 안 보인다.")
	note("fridge",s.fridge,"냉장고 열기","얼음뿐이다. 위 칸도 아래 칸도 얼음.")
	note("bedroom",s.bedroom,"문 열기","잠겨 있다.")
	await wait(1.5)
	sound("sfx/metal_close.ogg",s.front)
	await tell.light(.9)
	goal = "거실에서 서류 봉투 찾기"
	beacon = Vector3(FLAT+3.5,1.2,3.4)
	want = {"at":Vector3(0,-50,0),"hint":"","far":0.}
	look_round()
	await stepped
	want = {}
	ring()
	await step("전화 받기",s.phone,"받기")
	ringing = false
	await talk("",[["과장","저예요. 서류 못 찾으셨죠?"],["나","네, 거실에는 없는데요."],["과장","세면대 옆 선반이요. 이 닦으면서 봤거든요."],
		["과장","욕실은 안 쓰셔도 돼요."],["나","네?"],["과장","물이 안 나와서요. 그럼."]])
	await step("세면장 선반에서 서류 챙기기",s.papers,"서류 챙기기")
	sound("sfx/bag_pick.ogg",s.papers)
	await wait(.7)
	sound("animals/meow_0.ogg",s.bath_door+Vector3(0,-.6,.6),2.)
	await wait(1.1)
	await step("소리 나는 쪽 보기",s.bath_door,"문 열기")
	sound("sfx/slide_open.wav",s.bath_door)
	create_tween().tween_property(sets.bath_door,"rotation:y",-1.75,.9).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(dread,"volume_db",-22.,6.)
	await wait(.9)
	await step("불 켜기",s.switch,"불 켜기")
	sound("sfx/switch.wav",s.switch)
	await flicker()
	sound("animals/meow_1.ogg",carrier.global_position)
	extras["carrier"] = [carrier.global_position+Vector3.UP*.15,"들여다보기",func() -> void: tell.say("이동장에 고양이가 있다. 물그릇이 비었다.")]
	for i in 3:
		await step("욕조 덮개 걷기" if i==0 else "마저 걷기",s.tub+Vector3(.25-.3*i,0,0),"걷기",1.6)
		await unroll(i)
	# 아무 말도, 할 일도 없이 둔다.
	create_tween().tween_property(dread,"volume_db",-9.,2.5)
	await wait(4.5)
	tell.say("목줄에 이름표가 있다.")
	tell.say("미캉. 전단지에서 본 이름이다." if seen.has("flyers") else "미캉.")
	await tell.quiet()
	await wait(1.2)
	sound("animals/meow_1.ogg",carrier.global_position)
	await step("이동장 보기",carrier.global_position+Vector3.UP*.15,"손대기",1.6)
	extras.erase("carrier")
	var pick: int = await tell.ask("고양이가 쳐다본다.",["열어 준다","그냥 둔다"])
	if pick==0:
		freed = true
		run_away()
		await wait(1.4)
	sound("sfx/metal_open.ogg",s.front,3.)
	await wait(.6)
	tell.say("현관에서 열쇠 소리가 난다.")
	tidy_clock = 14.
	await step("덮개 덮어 놓기",s.tub+Vector3(-.2,0,0),"덮기",1.6)
	var tidy := tidy_clock>0.
	tidy_clock = -1.
	if tidy:
		await cover()
	cast("과장","kacho",Vector3(FLAT+3.5,0,8.15),180.,"Idle_Loop")
	await reach("세면장에서 나가기",Vector3(FLAT+3.45,0,6.1),.62)
	dread.volume_db = -60.
	await wait(.3)
	await talk("과장",[["과장","비행기가 안 떠서요."],["과장","서류는 찾으셨어요?"],["나","네. 여기."]]
		+([["과장","욕실은 안 쓰셨죠?"],["나","네."],["과장","잘하셨어요."]] if tidy else [["과장","욕실에 불이 켜져 있네요."],["나","손을 좀 씻으려고요."],["과장","물 안 나온다니까요."]]))
	if freed:
		await wait(.8)
		await talk("과장",[["과장","나가다가 뭐 지나가는 거 못 보셨어요?"],["나","못 봤습니다."],["과장","그럼 됐어요. 또 구하면 되니까."]])
	await wait(1.)
	await talk("과장",[["과장","작은 건 얼마 안 가요. 이틀이면 끝나."],["나","…뭐가요?"],["과장","월요일에 봬요."]])

var ringing := false
var tidy_clock := -1.

func look_round() -> void:
	# 셋을 살펴보거나 30초가 지나면 전화가 온다.
	var since := clock
	while not want.is_empty():
		if seen.has("done") or clock-since>32. and tell.speaking<=0. or count_seen()>=3 and tell.speaking<=0. and tell.queue.is_empty():
			stepped.emit()
			return
		await get_tree().process_frame

func count_seen() -> int:
	var n := 0
	for key: String in ["calendar","flyers","prizes","feed","fridge"]:
		n += int(seen.has(key))
	return n

func ring() -> void:
	ringing = true
	while ringing:
		for i in 2:
			var bell := AudioStreamPlayer3D.new()
			bell.stream = HareStoryTell.chime()
			bell.volume_db = 2.
			bell.pitch_scale = 1.6
			add_child(bell)
			bell.global_position = sets.spots.phone
			bell.finished.connect(bell.queue_free)
			bell.play()
			await wait(.35)
		await wait(1.1)

func flicker() -> void:
	create_tween().tween_property(air,"ambient_light_energy",.09,2.)
	for k: float in [.2,0.,.1,0.,.35]:
		sets.bath_light.light_energy = k
		await wait(.09)
	sets.bath_light.light_energy = .42

## 욕조 안: 얼음물에 잠긴 고양이와 개. 동물 모형의 자는 자세를 쓴다.
func dress_tub() -> void:
	if not cats.is_empty():
		return
	var ice := MeshInstance3D.new()
	var top := PlaneMesh.new()
	top.size = Vector2(1.5,.69)
	ice.mesh = top
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(.30,.36,.36,.80)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness = .15
	ice.material_override = water
	add_child(ice)
	ice.position = Vector3(FLAT+2.1,.36,8.625)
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
		cube.position = Vector3(FLAT+dice.randf_range(1.42,2.78),.365,dice.randf_range(8.33,8.92))
		cube.rotation = Vector3(dice.randf(),dice.randf()*3.,dice.randf())
	for row: Array in [["cat_ginger",1.62,8.52,.4,1.],["cat_black",1.98,8.74,2.4,1.],["cat_grey",2.02,8.46,-1.,1.],["cat_tabby",2.62,8.76,3.6,1.],["cat_black",2.42,8.52,.9,1.75]]:
		var one := HareStoryPerson.open("res://assets/animals/"+row[0]+".glb") as Node3D
		add_child(one)
		one.position = Vector3(FLAT+row[1],.30 if row[4]<1.5 else .22,row[2])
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
	# 첫 고양이의 목줄과 이름표
	var tag := MeshInstance3D.new()
	var plate := BoxMesh.new()
	plate.size = Vector3(.05,.05,.008)
	tag.mesh = plate
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(.85,.12,.10)
	tag.material_override = red
	add_child(tag)
	tag.position = Vector3(FLAT+1.72,.42,8.45)
	tag.rotation = Vector3(-1.1,.3,0)
	# 이동장과 산 고양이
	carrier = Node3D.new()
	add_child(carrier)
	carrier.position = Vector3(FLAT+2.68,0,7.55)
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

func run_away() -> void:
	for i in 5:
		carrier.get_node("Bar%d"%i).visible = false
	sound("sfx/metal_open.ogg",carrier.global_position,-6.)
	animate("walk")
	var way := [Vector3(FLAT+2.15,0,7.5),Vector3(FLAT+2.15,0,6.2),Vector3(FLAT+3.4,0,6.1),Vector3(FLAT+3.5,0,9.9)]
	var go := create_tween()
	var from := kitten.position
	for to: Vector3 in way:
		var by := to-from
		go.tween_callback(func() -> void: kitten.rotation.y = atan2(by.x,by.z))
		go.tween_property(kitten,"position",to,by.length()/3.4)
		from = to
	go.tween_callback(func() -> void: kitten.visible = false)

## 덮개를 세 번에 나눠 말아 걷는다.
func unroll(part: int) -> void:
	talking = true
	sound("sfx/lid_open.ogg",sets.spots.tub,-4.)
	sets.roll.visible = true
	var last := [3,7,10][part] as int
	for i in range([0,3,7][part],last):
		var one := sets.lids[9-i]
		one.visible = false
		sets.roll.position.x = one.position.x-.08
		sets.roll.scale = Vector3(1.+i*.13,1.,1.+i*.13)
		await wait(.085)
	uncovered = last
	if part==2:
		# 다 말리면 욕조 끝에 얹힌다.
		sets.roll.position = Vector3(FLAT+1.33,.66,8.62)
	talking = false

func cover() -> void:
	talking = true
	sound("sfx/lid_close.ogg",sets.spots.tub,-4.)
	for one in sets.lids:
		one.visible = true
		await wait(.05)
	sets.roll.visible = false
	talking = false

# --- 다음 월요일: 휴가 ---

func holiday() -> void:
	await tell.dark(.8,"월요일")
	enter(sets.spots.office_door,-1.04,.42)
	office_people(true,true)
	office_extras()
	await wait(1.6)
	await tell.light(.8)
	await step("부장에게 가기",sets.spots.bucho+Vector3(-.2,1.4,0),"말 걸기",2.3)
	await talk("부장",[["부장","자네, 휴가 가."],["나","네?"],["부장","가족하고 푹 쉬다 와. 우리 회사 리조트 있잖아. 바닷가에."],["나","제가 왜…"],
		["부장","위에서 그러래. 이름까지 딱 집어서. 복사기 고친 게 컸나?"]])
	await talk("",[["동료","좋겠다. 저는 9년째 신청만 하는데."]])
	extras["kacho"] = [sets.spots.kacho+Vector3(.1,1.15,0),"말 걸기",func() -> void:
		extras.erase("kacho")
		swivel("과장")
		talk("과장",[["과장","잘 다녀오세요."],["과장","산 쪽은 볼 거 없어요."]])]
	await step("아내에게 전화하기",sets.spots.my_desk,"전화하기")
	await talk("",[["아내","진짜? 회사가 웬일이래."],["아내","애가 벌써 수영복 입었어. 11월인데."],["나","주소 보낼게."],
		["아내","잠깐만. 산을 넘어가네? 터널 하나 지나서."]])
	hum.stream_paused = true
	await wait(1.8)
	await talk("",[["나","…어. 아는 길이야."]])
	await wait(1.)
	await tell.dark(1.2)

