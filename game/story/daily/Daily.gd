class_name HareDaily extends Node3D
## 일상 부분. 회사 일이 이상하게 잘 풀림 → 주차장의 트렁크 → 밤에 검색과 벨 소리 → 과장 집(Errand.gd) → 휴가.
##     godot --path game res://story/daily/Daily.tscn [-- --part evening]
signal finished
signal stepped
const PARTS := ["monday","evening","night","home","holiday"]
const FLAT := 80.
var goal := ""
var why := ""
var beacon := Vector3.INF
var checkpoint := ""
var body: HareBody
var guide := HareStoryPrompt.new()
var tell: HareStoryTell
var sets := HareDailySets.new()
var air := Environment.new()
var search: HareDailySearch
var reading := false
## 지금 해야 하는 일 하나와, 언제든 해 볼 수 있는 일들 {이름: [자리, 글, 할 일]}
var want := {}
var extras := {}
var offer := Callable()
var people := {}
var clock := 0.
var talking := false
var seen := {}
var cans := 0
var errand: HareErrand
var sheet: Array[MeshInstance3D] = []
var car: HareStoryCar
var his: HareStoryCar
var day: Label

var built := false
var place_air: HareStoryAir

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
	place_air = HareStoryAir.of(self)
	errand = HareErrand.new()
	errand.d = self
	add_child(errand)
	car = HareStoryCar.new()
	add_child(car)
	car.wreck()
	car.solid()
	his = HareStoryCar.new()
	add_child(his)
	his.solid()
	# 쓰지 않는 때에는 땅 밑에 둔다.
	car.position = Vector3(0,-40,45)
	his.position = Vector3(12.2,-40,45)
	day = tell.label(30,HORIZONTAL_ALIGNMENT_LEFT)
	day.add_theme_font_override("font",HareFonts.of(HareFonts.MINCHO))
	day.position = Vector2(60,520)
	day.modulate.a = 0.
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
## walk 를 주면 전화하는 동안 걸으며 둘러볼 수 있다.
func talk(who: String,rows: Array,walk := false) -> void:
	talking = not walk
	var near := extras
	if walk:
		extras = {}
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
	if walk:
		extras = near
	goal = kept if want.is_empty() else goal

var facing := ""

func step(text: String,at: Vector3,hint: String,far := 1.75,because := "") -> void:
	goal = text
	why = because
	beacon = at
	want = {"at":at,"hint":hint,"far":far}
	await stepped
	want = {}
	goal = ""
	why = ""
	beacon = Vector3.INF

## 그 자리에 닿으면 끝나는 일
func reach(text: String,at: Vector3,near := 1.,because := "") -> void:
	goal = text
	why = because
	beacon = at+Vector3.UP
	want = {"at":at,"hint":"","near":near}
	await stepped
	want = {}
	goal = ""
	why = ""
	beacon = Vector3.INF

func skip() -> void:
	if search:
		search.jump()
	elif errand.busy:
		errand.jump()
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
		if one.person.visible and body.global_position.distance_to(one.at)<20.:
			one.acting.pose(clock+one.offset)
			var beat := fposmod(clock+one.offset,3.9)
			var mouth := .2 if one.get("grin",false) else 0.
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
	people[name_] = {"person":person,"acting":acting,"at":at,"eye":eye,"offset":people.size()*1.7,"grin":false,"moving":false}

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
	place_air.place("office")
	if boss:
		cast("부장","bucho",sets.spots.bucho,-90.,"Idle_Loop")
	if chief:
		cast("과장","kacho",sets.spots.kacho,90.,"Sitting_Idle_Loop",1.15)
	cast("동료","clerk",sets.spots.clerk,180.,"Sitting_Idle_Loop",1.12)

func enter(at: Vector3,yaw: float,ambient: float,tint := Color(.85,.92,1.)) -> void:
	body.velocity = Vector3.ZERO
	air.ambient_light_energy = ambient
	air.ambient_light_color = tint
	body.place(at+Vector3.UP*.03,yaw)
	extras.clear()

## 까만 화면에 글을 띄우지 않고, 그림 위에 때만 적었다 지운다.
func when(text: String) -> void:
	day.visible = true
	day.text = text
	var move := create_tween()
	move.tween_property(day,"modulate:a",1.,.6)
	move.tween_interval(2.4)
	move.tween_property(day,"modulate:a",0.,.9)

func note(key: String,at: Vector3,hint: String,text: String) -> void:
	extras[key] = [at,hint,func() -> void:
		seen[key] = true
		tell.hush()
		tell.say(text)]

## 펴서 읽는 것. id 를 주면 주머니에 넣는다.
func paper(key: String,at: Vector3,hint: String,title: String,text: String,look := "paper",id := "") -> void:
	extras[key] = [at,hint,func() -> void:
		seen[key] = true
		tell.hush()
		if id!="":
			extras.erase(key)
			HareStoryBank.play(self,"cloth",0.,at)
			await tell.found(id,title,text,look)
		else:
			await tell.read_sheet(title,text,look)]

func ease_to(node: Node3D,what: String,to: Variant,seconds: float) -> void:
	create_tween().tween_property(node,what,to,seconds).set_trans(Tween.TRANS_SINE)

## 승강기 문. which 0 위층, 1 지하
func lift_doors(which: int,open: bool) -> void:
	sound("sfx/slide_open.wav" if open else "sfx/slide_close.wav",Vector3(-1.5,1.2,9.6+which*sets.DOWN),-8.)
	for k in 2:
		var door := sets.lifts[which*2+k]
		var side := -1. if k==0 else 1.
		create_tween().tween_property(door,"position:z",9.6+which*sets.DOWN+side*(.74 if open else .25),1.1).set_trans(Tween.TRANS_SINE)

func ding(at: Vector3) -> void:
	var bell := AudioStreamPlayer3D.new()
	bell.stream = HareStoryTell.chime()
	bell.volume_db = -8.
	bell.unit_size = 4.
	add_child(bell)
	bell.global_position = at
	bell.finished.connect(bell.queue_free)
	bell.play()

## 사람을 줄 따라 걷게 한다. 끝날 때까지 기다린다. rows 는 자리들
func march(name_: String,rows: Array,speed := 1.25,clip := "Walk_Loop",after := "Idle_Loop") -> void:
	var one: Dictionary = people[name_]
	var now_: float = clock+one.offset
	var way := [[now_,one.at,one.acting.path[-1][2]]]
	var at: Vector3 = one.at
	var t := now_
	for to: Vector3 in rows:
		var by := to-at
		var yaw := rad_to_deg(atan2(by.x,by.z))
		way.append([t+.22,at,yaw])
		t += maxf(.3,by.length()/speed)
		way.append([t,to,yaw])
		at = to
	one.acting.path = way
	one.acting.clips = [[0.,one.acting.clips[-1][1],0.,1.,0.],[now_,clip,0.,maxf(.7,speed/(1.35 if clip=="Walk_Loop" else 3.6)),.2],[t-.1,after,0.,1.,.25]]
	one.moving = true
	while clock+one.offset<t:
		one.at = one.acting.place(clock+one.offset).origin
		await get_tree().process_frame
	one.at = at
	one.moving = false
	one.acting.path = [[0.,at,way[-1][2]]]
	one.acting.clips = [[0.,after,0.,1.,0.]]

## 그 사람이 이쪽을 보게 돌려 세운다.
func turn_to(name_: String,to: Vector3,seconds := .6) -> void:
	var one: Dictionary = people[name_]
	var by: Vector3 = to-one.at
	var from: float = deg_to_rad(one.acting.path[-1][2])
	var end := from+wrapf(atan2(by.x,by.z)-from,-PI,PI)
	create_tween().tween_method(func(a: float) -> void: one.acting.path = [[0.,one.at,rad_to_deg(a)]],from,end,seconds).set_trans(Tween.TRANS_SINE)

## 눈길을 그쪽으로 천천히 돌린다.
func gaze(at: Vector3,seconds := .8) -> void:
	var by := at-body.now.origin
	var to := body.look.x+wrapf(atan2(-by.x,-by.z)-body.look.x,-PI,PI)
	var move := create_tween().set_parallel()
	move.tween_property(body,"look",Vector2(to,atan2(by.y,Vector2(by.x,by.z).length())),seconds).set_trans(Tween.TRANS_SINE)
	await move.finished

# --- 월요일: 이상하게 잘 풀리는 회사 ---

func monday() -> void:
	await tell.dark(.01)
	enter(sets.spots.lift_in,-PI/2,.40)
	office_people(true,false)
	office_extras()
	await wait(.8)
	await tell.light(.8)
	when("월요일")
	await wait(1.)
	ding(Vector3(-2.4,2.1,9.6))
	lift_doors(0,true)
	await reach("사무실로 간다",Vector3(1.65,0,8.0),1.1,"이번 달에 계약이 없으면 내 책상도 없어진다")
	await talk("부장",[["부장","자네! 이리 와 봐!"]])
	await step("부장에게 간다",sets.spots.bucho+Vector3(-.2,1.4,0),"말 걸기",2.3)
	await talk("부장",[["부장","금요일에 술 마신 거래처 있잖아. 아침에 전화 왔어."],["나","…네."],["부장","계약하겠대. 3년 치로."],["나","네?"]])
	var pick: int = await tell.ask("부장: 대체 뭐라고 한 거야?",["열심히 하겠다고요","기억이 안 납니다"])
	await talk("부장",[["부장",["그런 말로 되는 거였어? 나는 20년을 했는데.","그래. 진짜 고수는 기억을 못 하지."][pick]]])
	await applause()
	await talk("부장",[["부장","이거 세 부만 복사해 와. 되면 말이지."]])
	copy_warning()
	await step("계약서 세 부를 복사한다",sets.spots.copier,"복사하기")
	warned = true
	await copy_three()
	await talk("",[["동료","손에 뭐 묻었어요. 빨간 거."]])
	await wash_hands()

## 다들 일어나 손뼉을 치는데 소리가 하나도 안 들린다.
func applause() -> void:
	talking = true
	place_air.hush(.1)
	cast("동료","clerk",sets.spots.clerk+Vector3(.75,0,.35),60.,"Idle_Loop")
	turn_to("동료",body.global_position,.01)
	for name_: String in ["부장","동료"]:
		var one: Dictionary = people[name_]
		var from: float = clock+one.offset
		for k in 2:
			var side := -1. if k==0 else 1.
			one.acting.hold["lr"[k]] = [[from,from+4.6,.5,func(t: float) -> Vector3:
				var turn := Basis(Vector3.UP,deg_to_rad(one.acting.path[-1][2]))
				return one.at+turn*Vector3(-side*(.025+.11*absf(sin(t*7.))),1.12+.02*side,.30)]]
	await wait(2.4)
	await gaze(people["동료"].at+Vector3.UP*1.4,1.1)
	await wait(1.4)
	for name_: String in ["부장","동료"]:
		people[name_].acting.hold = {"l":[],"r":[]}
	place_air.back(1.2)
	talking = false
	cast("동료","clerk",sets.spots.clerk,180.,"Sitting_Idle_Loop",1.12)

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
		await wait(.5)
		sound("sfx/slide_close.wav",sets.spots.copier,-4.)
		var one := sets.glow(Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(10.95,.70+i*.006,6.6)),Vector2(.28,.4),Color(.95,.95,.92),.7)
		sheet.append(one)
		create_tween().tween_property(one,"position:x",10.76,.35)
	await wait(.4)
	for one in sheet:
		one.queue_free()
	sheet.clear()
	talking = false
	await talk("",[["동료","…어? 그거 때문에 본사에 열두 번 전화했거든요, 제가."]])

# 손톱 밑의 피를 씻는다. 안쪽 칸에 사람이 있었다.
func wash_hands() -> void:
	sets.cubicle.rotation.y = -PI/2
	extras.erase("vending")
	await step("화장실에서 손을 씻는다",sets.spots.sink,"물 틀기",1.5,"세 번 씻었는데 손톱 밑에 아직 남아 있다")
	talking = true
	place_air.place("room")
	sets.tap.visible = true
	sets.sink_water.visible = true
	sound("sfx/tap_turn.wav",sets.spots.sink,-6.)
	var stream := HareStoryBank.loop(self,"basin",sets.spots.sink,6.)
	await gaze(Vector3(4.92,.83,12.6),.7)
	await wait(1.8)
	# 붉은 물이 안 빠지는데 부장이 들어온다.
	cast("부장","bucho",Vector3(3.45,0,10.9),0.,"Idle_Loop")
	HareStoryBank.play(self,"step_concrete",-2.,Vector3(3.4,0,11.))
	tell.say("♪ 흐흥, 3년, 3년 치라네.",0.,"부장")
	# 손 씻는 사람을 뚫고 지나가지 않게 등 뒤로 돌아 빈 세면대에 선다.
	var me := body.now.origin
	var lane := 3.35 if me.x>3.85 else 4.4
	var basin := 13.5 if me.z<12.95 else 12.4
	await march("부장",[Vector3(4.15,0,11.3),Vector3(4.15,0,11.95),Vector3(lane,0,12.45),Vector3(lane,0,basin-.1),Vector3(4.3,0,basin)],1.4)
	turn_to("부장",Vector3(6.,0,basin))
	(sets.sink_water.material_override as StandardMaterial3D).emission_energy_multiplier = .4
	await tell.quiet()
	talking = false
	await talk("부장",[["부장","자네도 손 씻나?"],["부장","…거 색이 왜 그래?"]])
	var pick: int = await tell.ask("세면대에 붉은 물이 고여 있다.",["빨간 펜이 터져서요","고기를 좀 만졌습니다"])
	await talk("부장",[["부장",["아, 빨간 펜. 나도 결재하고 나면 손이 꼭 그래.","월요일 아침부터? 역시 되는 사람은 다르네."][pick]]])
	talking = true
	HareStoryBank.play(self,"pat",-2.,body.now.origin)
	await march("부장",[Vector3(lane,0,basin-.1),Vector3(lane,0,12.45),Vector3(4.15,0,11.95),Vector3(4.15,0,11.3),Vector3(3.45,0,10.7)],1.4)
	people["부장"].person.visible = false
	# 빈 벽 말고, 빠져나가는 붉은 물을 내려다본다.
	await gaze(Vector3(4.92,.83,12.6),.7)
	var fade := create_tween()
	fade.tween_property(sets.sink_water.material_override,"emission",Color(.55,.66,.68),2.2)
	await wait(2.)
	stream.queue_free()
	HareStoryBank.play(self,"basin_drain",4.,sets.spots.sink)
	sets.tap.visible = false
	sets.sink_water.visible = false
	sound("sfx/tap_turn.wav",sets.spots.sink,-8.)
	await wait(1.6)
	# 물을 내리지 않았다. 처음부터 거기 서 있었다.
	cast("과장","kacho",sets.spots.stall,90.,"Idle_Loop")
	sound("sfx/switch.wav",Vector3(2.8,1.,13.6),-6.)
	await wait(.7)
	HareStoryBank.play(self,"creak",4.,Vector3(2.8,1.4,13.6))
	ease_to(sets.cubicle,"rotation:y",-PI/2+1.5,1.6)
	await wait(.5)
	await gaze(sets.spots.stall+Vector3(0,1.55,0),.7)
	await march("과장",[Vector3(3.55,0,13.75)],.8)
	turn_to("과장",body.global_position)
	talking = false
	await talk("과장",[["과장","소매에 흙 묻었어요."],["나","…아. 분갈이를 해서요."],["과장","화분이 꽤 컸나 봐요."]])
	await wait(1.)
	await talk("과장",[["과장","일이 잘 풀리시죠, 요즘."],["과장","그럴 때가 제일 좋아요."]])
	talking = true
	march("과장",[Vector3(4.35,0,11.4),Vector3(3.45,0,10.7)],1.1)
	await wait(2.6)
	people["과장"].person.visible = false
	talking = false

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
		can.material_override = HareResortKit.paint([Color(.45,.25,.12),Color(.75,.15,.12),Color(.2,.45,.3)][cans%3])
		add_child(can)
		can.position = Vector3(.8,.4,5.7)
		var end: Vector3 = sets.spots.cans+Vector3(.12+.13*(cans%5)+randf()*.05,.034,-.35+.17*(cans/5%4)+randf()*.06)
		var roll := create_tween().set_parallel()
		roll.tween_property(can,"position",end,.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		roll.tween_property(can,"rotation",Vector3(PI/2,randf()*TAU,0),.4)
		cans += 1
		await wait(.4)
	if cans==3:
		tell.say("하나만 눌렀는데.")
		tell.say("그 자판기, 원래 돈만 먹는 애거든요?",0.,"동료")
	elif cans==8:
		tell.say("그만 눌러요. 무서워요.",0.,"동료")
	elif cans==14:
		tell.say("자판기가 비었다.")
		extras.erase("vending")

func office_extras() -> void:
	note("clerk",sets.spots.clerk+Vector3(0,1.15,0),"말 걸기","바빠 보인다. 화면에는 카드놀이가 떠 있다.")
	note("goal_paper",Vector3(7.2,1.9,8.4),"읽기","이달의 목표: 열심히 하기. 지난달에도 같았다.")
	extras["vending"] = [sets.spots.vending,"100엔 넣기",func() -> void: vend(3 if cans==0 else 1)]
	extras["harada"] = [sets.spots.harada,"서랍 열기",func() -> void:
		sound("sfx/slide_open.wav",sets.spots.harada,-6.)
		if HareStoryBag.has("vouchers"):
			tell.say("이제 비었다.")
			return
		tell.say("하라다 씨 자리요. 8월에 가족이랑 쉬러 갔다가 고향으로 아주 내려갔대요.",0.,"동료")
		await tell.quiet()
		await tell.found("vouchers","하라다의 서랍","회사 리조트 숙박권 세 장. 쓰지 않은 돌아오는 차표가 끼워져 있다.\n\n경위서 (쓰다 만 것)\n「회삿돈에 손을 댄 것은 사실입니다. 과장님은 다 이해한다고, 가족과 며칠 쉬다 오면 없던 일로 해 주겠다고 하셨습니다.」")]
	paper("paper",sets.spots.paper,"옛 사보 보기","사보 「모리베」 31년 전 봄호","표지: 산비탈 마을의 배수로 공사를 마친 모리베 토건의 젊은 사장. 삽을 짚고 웃고 있다.\n\n「작은 가게였습니다. 그해 봄부터 이상할 만큼 일이 잘 풀리더군요.」")
	paper("board",sets.spots.board,"게시판 보기","알림","2호점 심의: 11월 30일(월)\n모두 한마음으로 기다립시다.\n\n사내 기록: 무사고 31년")

# --- 저녁: 지하 주차장 ---

func evening() -> void:
	await tell.dark(.6)
	enter(sets.spots.my_seat+Vector3(.7,0,.3),-1.2,.22,Color(.75,.82,1.))
	office_people(false,false)
	people["동료"].person.visible = false
	office_extras()
	extras.erase("clerk")
	car.position = sets.spots.my_car
	his.position = sets.spots.his_car
	car.open_trunk(0.)
	dirt_boot()
	lift_doors(0,true)
	await wait(.8)
	await tell.light(.8)
	when("그날 저녁")
	await step("집에 간다",sets.spots.lift,"내려가는 단추 누르기",1.6)
	ding(Vector3(-2.4,2.1,9.6))
	await reach("승강기에 탄다",Vector3(-2.4,0,9.6),.55)
	talking = true
	lift_doors(0,false)
	place_air.place("room")
	await wait(1.6)
	# 위층과 지하의 승강기는 똑같이 생겨서, 닫힌 동안 몸만 옮긴다.
	body.global_position.z += sets.DOWN
	body.hips.z += sets.DOWN
	body.feet.z += sets.DOWN
	body.was_at.z += sets.DOWN
	body.seen.z += sets.DOWN
	gaze(Vector3(0,1.5,9.6+sets.DOWN),1.2)
	cast("동료","clerk",Vector3(8.9,0,sets.DOWN+9.6),-90.,"Idle_Loop")
	cast("과장","kacho",sets.spots.his_car+Vector3(.37,-.01,-.15),180.,"Driving_Loop",1.1)
	people["과장"].person.visible = false
	await wait(2.2)
	ding(Vector3(-2.4,2.1,9.6+sets.DOWN))
	lift_doors(1,true)
	await wait(.9)
	talking = false
	await reach("차로 간다",Vector3(7.4,0,sets.DOWN+9.9),1.9)
	await talk("동료",[["동료","마침 잘됐다. 역까지만 태워 주시면 안 돼요?"],["동료","짐은 뒤에 실을게요."]])
	talking = true
	march("동료",[Vector3(7.55,0,sets.DOWN+9.15)],1.5)
	await wait(1.1)
	talking = false
	tell.say("거기 말고, 뒷자리에…",1.6,"나")
	await wait(.7)
	sound("sfx/metal_open.ogg",sets.spots.my_car+Vector3(0,.9,2.),-4.)
	create_tween().tween_method(car.open_trunk,0.,1.,.8).set_trans(Tween.TRANS_SINE)
	boot_lamp.visible = true
	turn_to("동료",sets.spots.my_car+Vector3(0,0,1.6))
	await step("트렁크로 간다",sets.spots.my_car+Vector3(0,.75,1.75),"들여다보기",2.2)
	talking = true
	await gaze(sets.spots.my_car+Vector3(-.1,.45,1.5),.6)
	await wait(1.6)
	talking = false
	await talk("",[["동료","…이거 뭐예요?"]])
	var pick: int = await tell.ask("바닥 천이 검붉게 굳어 있다. 머리카락이 엉겨 있다.",["사슴을 쳤어","김치가 샜어"])
	await talk("동료",[["동료",["사슴이 단추도 달아요?","김치에 단추가 들어가요?"][pick]]])
	await tell.found("button","단추","낡은 비옷의 단추. 실이 뜯긴 채 달려 있다.","thing")
	await wait(.6)
	await talk("동료",[["동료","저… 그냥 지하철 탈게요. 가까워요."]])
	talking = true
	march("동료",[Vector3(5.2,0,sets.DOWN+9.9),Vector3(-1.2,0,sets.DOWN+9.6)],2.1)
	await wait(3.2)
	talking = false
	await step("트렁크를 닫는다",sets.spots.my_car+Vector3(0,1.3,1.75),"닫기",2.2)
	sound("sfx/metal_close.ogg",sets.spots.my_car+Vector3(0,.9,2.),0.)
	create_tween().tween_method(car.open_trunk,1.,0.,.28)
	boot_lamp.visible = false
	people["동료"].person.visible = false
	talking = true
	await wait(1.5)
	# 불이 먼 쪽부터 하나씩 꺼진다. 건너편 차 안에 사람이 앉아 있다.
	for i in 3:
		sound("sfx/switch.wav",Vector3(3.+i*5.6,2.3,sets.DOWN+10.4),-4.)
		sets.garage_lamps[i].visible = i==2
		sets.garage_tubes[i].visible = false
		await wait(.75)
	people["과장"].person.visible = true
	his.lights(1.,1.,0.)
	sets.garage_lamps[2].visible = false
	var beam := SpotLight3D.new()
	beam.light_color = Color(1.,.94,.8)
	beam.light_energy = 5.
	beam.spot_range = 14.
	beam.spot_angle = 38.
	beam.shadow_enabled = false
	add_child(beam)
	beam.global_position = sets.spots.his_car+Vector3(0,.7,-2.3)
	beam.rotation_degrees = Vector3(3,-3,0)
	sound("sfx/metal_close.ogg",sets.spots.his_car,-10.)
	await gaze(sets.spots.his_car+Vector3(.37,1.15,-.3),.5)
	await wait(2.6)
	tell.say("트렁크는 물로 닦으면 안 져요.",0.,"과장")
	tell.say("소금이요.",0.,"과장")
	await tell.quiet()
	await wait(.8)
	await tell.dark(.5)
	beam.queue_free()
	his.lights(0.,0.,0.)
	for i in 3:
		sets.garage_lamps[i].visible = true
		sets.garage_tubes[i].visible = true
	talking = false

var stained := false
var boot_lamp := OmniLight3D.new()

func dirt_boot() -> void:
	if stained:
		return
	stained = true
	car.add_child(boot_lamp)
	boot_lamp.position = Vector3(0,.86,1.2)
	boot_lamp.omni_range = 1.5
	boot_lamp.light_energy = .9
	boot_lamp.light_color = Color(1.,.86,.62)
	boot_lamp.visible = false
	for row: Array in [[.62,-.12,1.45,3.],[.34,.28,1.75,5.]]:
		var spot := HareStoryStain.pool(row[0],row[3])
		car.add_child(spot)
		spot.position = Vector3(row[1],.425,row[2])
		spot.fresh = .55

# --- 그날 밤: 검색, 벨 소리 ---

func night() -> void:
	await tell.dark(.6)
	hide_all()
	place_air.place("room")
	enter(sets.spots.study_in,.35,.15,Color(.5,.6,.9))
	car.position = sets.spots.home_car
	car.open_trunk(0.)
	his.position = Vector3(12.2,-40,45)
	sets.front_doors.home.rotation.y = -PI/2
	note("books",Vector3(42.9,1.2,2.1),"보기","육아책 사이에 『좋은 아빠가 되는 법』이 있다. 비닐도 안 뜯었다.")
	note("toy",Vector3(40.6,.15,1.8),"보기","아이가 두고 간 덤프트럭. 짐칸에 진짜 흙이 들어 있다.")
	note("son",sets.spots.son_door,"들여다보기","자고 있다. 이불을 걷어찼다.")
	paper("drawing",sets.spots.drawing,"그림 보기","아들의 그림","크레용으로 그린 세 식구.\n\n아빠 손만 새까맣다. 종이가 찢어질 만큼 여러 번 덧칠했다.","note")
	await wait(1.)
	await tell.light(.8)
	when("그날 밤")
	tell.say("그 집에 있던 회람판. 카사네 마을.")
	await step("컴퓨터를 켠다",sets.spots.pc,"앉기",1.75,"그 집이 뭔지 알아야 잠이 올 것 같다")
	sound("sfx/switch.wav",sets.spots.pc)
	search = HareDailySearch.new()
	add_child(search)
	reading = true
	body.process_mode = Node.PROCESS_MODE_DISABLED
	tell.hush()
	day.visible = false
	await search.closed
	reading = false
	# 글을 읽는 가운데 집 안 어딘가에서 모르는 벨이 울린다.
	goal = ""
	why = ""
	bell()
	await wait(2.6)
	search.queue_free()
	search = null
	body.process_mode = Node.PROCESS_MODE_INHERIT
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	tell.say("…내 것이 아니다.")
	extras.erase("toy")
	var at: Vector3 = sets.spots.home_car
	await reach("벨이 울리는 데를 찾는다",Vector3(46.6,0,5.),.9,"아내와 아이가 깨면 안 된다")
	await step("밖에서 난다",sets.spots.home_door,"문 열기",1.6)
	sound("sfx/wood_open.ogg",sets.spots.home_door,-4.)
	ease_to(sets.front_doors.home,"rotation:y",-PI/2-1.5,.9)
	place_air.place("woods")
	await step("차 안이다",at+Vector3(.75,.9,-.1),"차 문 열기",1.9)
	sound("sfx/metal_open.ogg",at,-6.)
	ringing = false
	await wait(.7)
	talking = true
	tell.say("아빠, 일어나. 나 데리러 와야지.",0.,"휴대폰")
	await tell.quiet()
	await wait(1.)
	talking = false
	await tell.found("phone","운전석 밑의 휴대폰","화면에 금이 갔다. 흙이 끼어 있다.\n\n바탕 그림: 수염 난 남자와 아홉 살쯤 된 여자아이.\n\n알람 「치사 데리러 가기」\n날마다 울림. 소리: 녹음 1","thing")
	await step("끈다",at+Vector3(.75,.9,-.1),"전원 끄기",1.9)
	sound("sfx/switch.wav",at,-10.)
	# 돌아서면 아이가 맨발로 서 있다.
	var there := Vector3(51.6,0,8.1)
	await wait(1.4)
	talking = true
	place_air.hush(.05)
	# 등 뒤에서 차고의 불이 저절로 켜진다. 사람이 지나가야 켜지는 불이다.
	cast("아이","child",there,180.,"Idle_Loop",1.05)
	turn_to("아이",body.global_position,.01)
	sound("sfx/switch.wav",there+Vector3.UP*2.,0.)
	sets.lamps.carport.light_energy = .95
	await wait(1.7)
	await gaze(there+Vector3.UP*1.02,.35)
	await wait(.7)
	place_air.back(2.)
	tell.say("아빠.",1.2,"아이")
	await tell.quiet()
	await wait(.6)
	talking = false
	await talk("아이",[["아이","쟤 누구야? 왜 아빠한테 아빠래?"]])
	var pick: int = await tell.ask("뭐라고 할까",["텔레비전 소리야","회사 전화야"])
	await talk("아이",[["아이",["텔레비전에 나오는 애가 아빠를 알아?","회사에 애도 있어?"][pick]],["나","들어가자. 춥다."],["아이","걔는 안 추워?"]])
	talking = true
	await wait(1.8)
	talking = false
	await tell.dark(.6)
	sets.lamps.carport.light_energy = 0.

var ringing := false

func bell() -> void:
	ringing = true
	var one := HareStoryBank.loop(self,"alarm",sets.spots.home_car+Vector3(0,.5,0),8.,6.)
	while ringing and is_inside_tree():
		await get_tree().process_frame
	one.queue_free()

# --- 금요일: 과장 집 ---

func home() -> void:
	await errand.run()

# --- 화요일: 휴가 ---

func holiday() -> void:
	await tell.dark(.6)
	enter(sets.spots.lift_in,-PI/2,.40)
	office_people(true,false)
	# 이날은 부장이 문가까지 나와 기다린다.
	cast("부장","bucho",Vector3(3.7,0,7.3),-90.,"Idle_Loop")
	office_extras()
	extras.erase("board")
	lift_doors(0,false)
	await wait(.8)
	await tell.light(.8)
	when("화요일")
	ding(Vector3(-2.4,2.1,9.6))
	lift_doors(0,true)
	await reach("사무실로 간다",Vector3(1.65,0,7.9),1.1,"과장과 마주치지 않게")
	await talk("부장",[["부장","자네, 휴가 가."],["나","네?"],["부장","금요일부터. 가족하고 우리 리조트에서 푹 쉬다 와. 위에서 자네 이름을 콕 집었어."],
		["나","저는 괜찮…"],["부장","신청서만 써 와. 자료실 맨 안쪽 서류함에 있어."]])
	for i in 3:
		sets.archive_lamps[i].visible = true
	await step("자료실에서 휴가 신청서를 찾는다",sets.spots.forms,"서류함 열기",1.7)
	sound("sfx/slide_open.wav",sets.spots.forms,-4.)
	await wait(.5)
	await tell.read_sheet("휴가 신청서","이름: 하라다\n기간: 8월 21일(금) ~ 23일(일)\n가는 곳: 우리 회사 리조트\n함께 가는 사람: 아내, 딸(7살)\n신청: 본인이 아니라 과장이 대신 냄\n\n돌아온 날:\n(비어 있다)")
	# 불이 안쪽부터 꺼진다. 문가에 사람이 서 있다.
	talking = true
	place_air.hush(.1)
	for i in [2,1,0]:
		sound("sfx/switch.wav",Vector3(8.7,2.3,11.9+i*1.9),-2.)
		sets.archive_lamps[i].visible = false
		(sets.archive_tubes[i].material_override as StandardMaterial3D).emission_energy_multiplier = .04
		await wait(.5)
	air.ambient_light_energy = .05
	await wait(1.6)
	talking = false
	cast("과장","kacho",Vector3(8.95,0,14.9),0.,"Idle_Loop")
	turn_to("과장",body.global_position,.01)
	await reach("밖으로 나간다",Vector3(8.75,0,15.5),.95)
	talking = true
	for i in 3:
		sets.archive_lamps[i].visible = true
		(sets.archive_tubes[i].material_override as StandardMaterial3D).emission_energy_multiplier = 1.3
	air.ambient_light_energy = .34
	sound("sfx/switch.wav",Vector3(8.7,2.3,14.),0.)
	turn_to("과장",body.global_position,.01)
	await gaze(people["과장"].at+Vector3.UP*1.58,.16)
	await wait(1.6)
	talking = false
	await talk("과장",[["과장","여기 불은 시간이 되면 꺼져요. 움직이면 다시 켜지고."],["나","…언제부터 계셨어요?"],["과장","가만히 있었으니까요."]])
	await talk("과장",[["과장","저 텔레비전 당첨됐어요. 일요일에."],["과장","금요일에 화분 보셨죠."]])
	await wait(1.2)
	await talk("과장",[["과장","가족분들이 좋아하실 거예요. 하라다 씨네도 좋아했어요."]])
	talking = true
	march("과장",[Vector3(8.9,0,11.6),Vector3(8.65,0,10.2)],1.3)
	await wait(3.4)
	people["과장"].person.visible = false
	place_air.back(2.)
	talking = false
	await reach("복도로 나간다",Vector3(8.65,0,10.0),.8)
	wife_call()
	await step("전화가 온다",sets.spots.board,"게시판 보며 받기",1.7)
	await talk("",[["아내","총무부에서 전화 왔어! 리조트라며? 애가 벌써 수영복 입었어. 11월인데."],["나","그거 안 가기로 할까 하는데."],["아내","벌써 자랑하러 나갔어, 당신 아들."]],true)
	await tell.read_sheet("알림","고갯마루 도로 넓히기\n11월 30일(월)부터 터널 앞 갓길과 그 위쪽 숲의 나무를 베고 땅을 깎습니다.\n\n공사 전까지 숲길은 막습니다.\n리조트 손님은 산책로로 드나들 수 있습니다.\n\n모리베 건설")
	talking = true
	place_air.hush(.2)
	await wait(2.)
	talking = false
	await talk("",[["나","…아니야. 가자."],["아내","진짜? 근데 길은 알아? 산 넘어간대."],["나","아는 길이야."]],true)
	await wait(1.2)
	await tell.dark(1.)

func wife_call() -> void:
	for i in 3:
		ding(body.now.origin+Vector3(0,-.4,0))
		await wait(.9)
