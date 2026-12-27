class_name HareTrek extends Node3D
## 혼자 헤매는 장면의 바탕. 몸과 불빛, 안내, 만질 것, 토막(stage)마다의 할 일과 건너뛰기를 맡는다.
## 이 장면들은 finished 를 한 번 내고 끝난다. goal 과 beacon 은 흐름(story/flow)이 읽어 화면에 띄운다.
signal finished
## 주인공 몸만 있는 그림 층. 손에 든 불빛이 코앞의 팔을 태우지 않게 따로 둔다.
const FIGURE := 4
var goal := ""
## 할 일 밑에 작게 뜨는 까닭
var why := ""
var beacon := Vector3.INF
var checkpoint := ""
var body: HareBody
var guide := HareStoryPrompt.new()
var form := HareRough.new()
var tell: HareStoryTell
var torch: SpotLight3D
var halo: OmniLight3D
var air := Environment.new()
var speaker: AudioStreamPlayer
## 토막마다 {name, goal, at, yaw, beacon, ready}. ready 는 그 토막까지 건너뛰었을 때 앞의 일을 다 된 것으로 돌려놓는다.
var stages: Array[Dictionary] = []
var stage := -1
## 만질 것 {at, text, what, reach, when}
var things: Array[Dictionary] = []
## 들어서면 한 번 일어나는 일 {space, what}
var zones: Array[Dictionary] = []
var offer := Callable()
var said := {}
var over := false
var built := false
## 어두우면 손전등이 저절로 켜진다. 장면이 dim() 으로 어두운 데를 알려 준다.
var lit := true
var clock := 0.
var dice := RandomNumberGenerator.new()
var made_sounds := {}

func _ready() -> void:
	dice.seed = 11
	tell = HareStoryTell.of(self)
	var world := WorldEnvironment.new()
	world.environment = air
	air.background_mode = Environment.BG_COLOR
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	air.fog_enabled = true
	add_child(world)
	speaker = AudioStreamPlayer.new()
	add_child(speaker)
	build_ahead()
	body = HareBody.new()
	body.outfit = HareStoryPerson.make("father")
	add_child(body)
	for shown: MeshInstance3D in body.figure.find_children("*","MeshInstance3D",true,false):
		shown.layers = FIGURE
	body.use = use
	body.shovel.loose = false
	guide.body = body
	add_child(guide)
	light_up()
	prepare()
	var from := 0
	for i in range(stages.size()):
		if stages[i].name==checkpoint:
			from = i
	jump(from)
	var words := OS.get_cmdline_user_args()
	for word in words:
		if word.begins_with("--from="):
			jump(int(word.trim_prefix("--from=")))
	for tool: Array in [["--play","res://tests/BodyPlay.gd"],["--check","res://tests/CheckBody.gd"]]:
		if tool[0] in words:
			var helper: Node = load(tool[1]).new()
			helper.set("yard",self)
			add_child(helper)

## 앞 장면을 하는 동안 뒤에서 미리 짓는다(STORY.md 의 「기다림 없이 넘기기」).
func build_ahead() -> void:
	if built:
		return
	built = true
	dice.seed = 11
	add_child(form)
	build()
	form.pour()

## 지금 선 데가 어두운가
func dim() -> bool:
	return true

## 장면마다 짓는 것. form 에 쌓고, 따로 움직일 것은 바로 붙인다.
func build() -> void:
	pass

## 몸이 선 다음에 할 일. stages, things, zones 를 채운다.
func prepare() -> void:
	pass

func light_up() -> void:
	torch = SpotLight3D.new()
	torch.light_color = Color(1.,.95,.84)
	torch.light_energy = 3.6
	torch.spot_range = 13.
	torch.spot_angle = 40.
	torch.spot_attenuation = .8
	torch.spot_angle_attenuation = 1.6
	torch.shadow_enabled = true
	torch.shadow_bias = .06
	torch.light_cull_mask = ~FIGURE
	torch.shadow_caster_mask = ~FIGURE
	add_child(torch)
	halo = OmniLight3D.new()
	halo.light_color = Color(1.,.9,.76)
	halo.light_energy = .5
	halo.omni_range = 3.6
	halo.light_specular = 0.
	add_child(halo)

func _process(dt: float) -> void:
	var eye := body.camera.global_transform
	torch.global_position = eye*Vector3(.12,-.2,-.05)
	torch.quaternion = torch.quaternion.slerp(eye.basis.get_rotation_quaternion(),1.-exp(-12.*dt))
	halo.global_position = eye*Vector3(0,-.1,-.5)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_L:
		torch.visible = not torch.visible
		halo.visible = torch.visible

# --- 토막과 건너뛰기 ---

func reach(name_of: String) -> void:
	for i in range(stage+1,stages.size()):
		if stages[i].name==name_of:
			begin(i)
			return

func begin(i: int) -> void:
	stage = i
	goal = stages[i].goal
	why = stages[i].get("why","")
	beacon = stages[i].get("beacon",Vector3.INF)
	checkpoint = stages[i].name

## i 번째 토막의 처음으로 몸을 옮긴다. 그 앞에서 했어야 할 일은 다 된 것으로 한다.
func jump(i: int) -> void:
	for k in range(maxi(0,stage),i+1):
		if stages[k].has("ready"):
			stages[k].ready.call()
	begin(i)
	rest()
	body.busy = 0.
	body.stand_as_fits(HareBody.Pose.STAND)
	body.enter(HareBody.Act.WALK)
	body.place(stages[i].at,stages[i].yaw)
	body.stand_as_fits(HareBody.Pose.STAND)

func skip() -> void:
	if over:
		return
	if stage+1>=stages.size():
		finish()
	else:
		jump(stage+1)

func finish() -> void:
	if over:
		return
	over = true
	goal = ""
	why = ""
	beacon = Vector3.INF
	finished.emit()

# --- 말과 소리 ---

func say(text: String,seconds := 0.,who := "") -> void:
	var long := seconds if seconds>0. else 1.4+text.length()*.09
	tell.say(text,long,who)

## 같은 혼잣말은 한 번만
func think(text: String) -> void:
	if not said.has(text):
		said[text] = true
		say(text)

func clip(name_of: String,loud := .6,pitch := 1.) -> void:
	body.sound.play("res://assets/audio/sfx/"+name_of,loud,pitch)

## 삑삑거리는 짧은 전자음. [높이, 길이] 를 차례로 낸다. 높이 0 은 쉼이다.
func chirp(notes: Array,loud := -14.) -> void:
	var key := str(notes)
	if not made_sounds.has(key):
		var rate := 22050
		var bytes := PackedByteArray()
		for note: Array in notes:
			var count := int(rate*float(note[1]))
			for i in range(count):
				var t := i/float(rate)
				var edge := minf(1.,minf(i,count-i)/90.)
				var value := signf(sin(TAU*float(note[0])*t))*.35*edge if note[0]>0. else 0.
				bytes.append_array([0,0])
				bytes.encode_s16(bytes.size()-2,int(value*32000))
		var sound := AudioStreamWAV.new()
		sound.format = AudioStreamWAV.FORMAT_16_BITS
		sound.mix_rate = rate
		sound.data = bytes
		made_sounds[key] = sound
	speaker.stream = made_sounds[key]
	speaker.volume_db = loud
	speaker.play()

## 바탕 소리를 끊고 잇는다. 건너뛰는 사이에는 바탕 소리가 없을 수 있다.
func hush_air(seconds := .08) -> void:
	var around := HareStoryAir.of(self) if is_inside_tree() else null
	if around:
		around.hush(seconds)

func open_air(seconds := 2.) -> void:
	var around := HareStoryAir.of(self) if is_inside_tree() else null
	if around:
		around.back(seconds)

# --- 만지기 ---

func thing(at: Vector3,text: String,what: Callable,near := 1.6,when := Callable()) -> Dictionary:
	var made := {"at":at,"text":text,"what":what,"reach":near,"when":when,"done":false}
	things.append(made)
	return made

## 보고 한마디 하는 것. 다시 봐도 된다.
func look_at_it(at: Vector3,text: String,words: String,after := Callable(),near := 1.6) -> void:
	thing(at,text,func() -> void:
		say(words)
		if after.is_valid():
			after.call(),near)

func zone(low: Vector3,high: Vector3,what: Callable) -> void:
	zones.append({"space":AABB(low,high-low),"what":what,"done":false})

func use() -> bool:
	if not offer.is_valid():
		return false
	var what := offer
	offer = Callable()
	what.call()
	return true

func _physics_process(dt: float) -> void:
	clock += dt
	guide.hint = ""
	offer = Callable()
	var here := body.global_position
	for one in zones:
		if not one.done and (one.space as AABB).has_point(here+Vector3.UP*.2):
			one.done = true
			one.what.call()
	if body.global_position.y<-30.:
		jump(stage)
	# 미끄러져 지나온 표시는 되돌아가라는 말이 된다.
	if body.act==HareBody.Act.SLIDE:
		beacon = Vector3.INF
	if not over and body.act==HareBody.Act.WALK and body.busy<=0.:
		choose()
	if dim()!=lit:
		lit = not lit
		torch.visible = lit
		halo.visible = lit
		body.sound.step("metal",.1)
	step(dt)

func step(_dt: float) -> void:
	pass

func choose() -> void:
	var eye := body.now.origin
	var rows := []
	for one in things:
		if not one.done and not (one.when.is_valid() and not one.when.call()):
			rows.append({"at":one.at,"far":one.reach+.3,"wide":38.,"slack":one.get("slack",.6),"one":one})
	var best := HareStoryReach.pick(body,rows)
	if best:
		guide.hint = "E  "+best.one.text
		offer = best.one.what

## 두 손으로 무엇을 하는 동안. each(0~1) 를 매 순간 부르고, 끝나면 done 을 부른다.
func work(seconds: float,each: Callable,done := Callable(),stoop := 0.) -> void:
	body.busy = seconds+.1
	body.velocity = Vector3.ZERO
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(t: float) -> void:
		body.bend = stoop*sin(minf(1.,minf(t,1.-t)*5.)*PI*.5)
		each.call(t),0.,1.,seconds)
	tween.tween_callback(func() -> void:
		rest()
		if done.is_valid():
			done.call())

func rest() -> void:
	body.bend = 0.
	body.figure.grasp = []
	body.figure.boot = Vector3.INF

## 두 손을 번갈아 앞으로 뻗어 긁어내는 손놀림
func scrape(at: Vector3,t: float,wide := .16) -> void:
	var side := Vector3(cos(body.look.x),0,-sin(body.look.x))
	var back := (body.global_position-at)*Vector3(1,0,1)
	back = back.normalized()
	var a := sin(t*TAU*2.)
	body.figure.grasp = [at-side*wide+back*(.12+a*.12)+Vector3.UP*(.05+maxf(0.,-a)*.1),at+side*wide+back*(.12-a*.12)+Vector3.UP*(.05+maxf(0.,a)*.1)]

## 오른발로 한 번 찬다. strike 는 발이 닿는 순간
func boot(at: Vector3,strike: Callable,done := Callable()) -> void:
	var hit := [false]
	var from := body.global_position+Vector3.UP*.45-body.now.basis.z*Vector3(1,0,1)*.25
	work(.75,func(t: float) -> void:
		var k := smoothstep(.12,.34,t)*(1.-smoothstep(.5,.9,t))
		body.figure.boot = from.lerp(at,k)
		if t>.32 and not hit[0]:
			hit[0] = true
			body.sense.hit(Vector3(0,.1,.5),Vector3(-.4,0,.1),.35)
			strike.call(),done)

# --- 놓을 것 ---

func lamp(at: Vector3,far: float,power: float,tint := Color(1.,.78,.5),shadow := false) -> OmniLight3D:
	var made := OmniLight3D.new()
	made.position = at
	made.omni_range = far
	made.light_energy = power
	made.light_color = tint
	made.light_specular = 0.
	made.shadow_enabled = shadow
	add_child(made)
	return made

## 따로 움직일 물건 하나. fill 에서 제 원점 기준으로 쌓는다.
func piece(at: Vector3,fill: Callable,yaw := 0.) -> HareRough:
	var made := HareRough.new()
	made.transform = Transform3D(Basis(Vector3.UP,yaw),at)
	add_child(made)
	fill.call(made)
	made.pour()
	return made

## 판에 쓴 글씨. at 의 +Z 가 읽는 쪽이다.
func words(text: String,at: Transform3D,tall: float,ink := Color(.12,.13,.14)) -> Label3D:
	var made := Label3D.new()
	made.font = HareFonts.of(HareFonts.GOTHIC)
	made.text = text
	made.font_size = 64
	made.outline_size = 0
	made.pixel_size = tall/64.
	made.modulate = ink
	made.double_sided = false
	made.transform = at
	add_child(made)
	return made

## 흙더미 하나
func hump(into: HareForm,at: Vector3,r: float,tall: float,kind: String,solid := true) -> void:
	var p := func(a: int,t: int) -> Vector3:
		var turn := (a%9)*TAU/9.
		var far: float = [r,r*.66,0.][t]*(1.+.16*sin(a%9*2.3+at.x*3.))
		return at+Vector3(cos(turn)*far,[-.05,tall*.68,tall][t],sin(turn)*far)
	for k in range(9):
		for t in range(2):
			into.quad(kind,p.call(k,t),p.call(k+1,t),p.call(k+1,t+1),p.call(k,t+1),solid)

func hush(one: Node3D,on: bool) -> void:
	one.visible = not on
	for hull: CollisionShape3D in one.find_children("*","CollisionShape3D",true,false):
		hull.set_deferred("disabled",on)

func water(low: Vector3,high: Vector3) -> MeshInstance3D:
	var pool := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(high.x-low.x,high.z-low.z)
	pool.mesh = sheet
	pool.position = Vector3((low.x+high.x)*.5,high.y,(low.z+high.z)*.5)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(.10,.14,.12,.8)
	skin.albedo_texture = HareRough.print_of("lump",.4)
	skin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	skin.uv1_scale = Vector3(3,3,1)
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.roughness = .12
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	pool.material_override = skin
	pool.set_meta("pool",AABB(low,high-low))
	pool.add_to_group("body_water")
	add_child(pool)
	return pool

# --- 검사 도구가 묻는 것 ---

func starts() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for one in stages:
		out.append(one.at)
	return out

func room() -> AABB:
	return AABB(Vector3(-80,-28,-80),Vector3(160,60,160))

func mark(what: String) -> Vector3:
	for one in things:
		if (one.text as String).contains(what):
			return one.at
	var best := Vector3.INF
	for one in things:
		if one.done or one.when.is_valid() and not one.when.call():
			continue
		if not best.is_finite() or (one.at as Vector3).distance_to(body.global_position)<best.distance_to(body.global_position):
			best = one.at
	return best if best.is_finite() else body.now.origin-body.now.basis.z

# --- 화면에 얹는 것 ---

## 화면을 덮거나 걷는다. deep 1 이면 새까맣다.
func veil(deep: float,seconds: float) -> void:
	var tween := create_tween()
	tween.tween_property(guide.veil,"color:a",deep,maxf(seconds,.01))
	await tween.finished

## 휴대폰 화면. 줄마다 [글자 크기, 글]. 도로 받은 것을 queue_free 하면 사라진다.
func phone(rows: Array) -> Control:
	var case := Panel.new()
	var look := StyleBoxFlat.new()
	look.bg_color = Color(.09,.11,.13,.96)
	look.border_color = Color(.5,.56,.6)
	look.set_border_width_all(3)
	look.set_content_margin_all(14)
	case.add_theme_stylebox_override("panel",look)
	case.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	case.offset_left = -330
	case.offset_right = -40
	case.offset_top = -210
	case.offset_bottom = -30
	guide.add_child(case)
	var list := VBoxContainer.new()
	list.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,16)
	list.add_theme_constant_override("separation",8)
	case.add_child(list)
	for row: Array in rows:
		var line := Label.new()
		line.add_theme_font_override("font",HareFonts.of(HareFonts.GOTHIC))
		line.add_theme_font_size_override("font_size",row[0])
		line.text = row[1]
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(line)
	return case
