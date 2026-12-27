class_name HareBodySound extends Node3D
## 몸이 내는 소리. 녹음은 HareStoryBank 에 있고, 여기서는 무엇을 언제 얼마나 크게 낼지만 정한다.
## 크기 loud 는 0~1. 걷기가 .45, 온 힘으로 달리기가 .95 쯤이다.

# 바닥 → [주된 소리, 덧붙는 소리, 덧붙는 크기]
const FEET := {"concrete":["step_concrete"],"stone":["step_concrete"],"damp":["step_concrete"],"tile":["step_concrete","tile",.12],
		"dirt":["step_dirt"],"leaves":["step_leaves"],"moss":["step_soft","step_leaves",.25],"wood":["step_wood"],"mat":["step_mat"],
		"metal":["step_metal"],"plaster":["step_soft"],"vinyl":["step_soft"],"net":["step_soft"],"plastic":["step_soft","ball",.3],"water":["step_water"]}
const SOFT := ["dirt","leaves","moss","mat","net","vinyl","water"]
var body: HareBody
var voices: Array[AudioStreamPlayer] = []
var turn := 0
var scrape := AudioStreamPlayer.new()
var scrape_kind := ""
## 미끄러지는 빠르기 0~1. 기거나 걸을 때는 쓰지 않는다.
var scrape_goal := 0.
var tired := 0.
var breath_clock := 1.
var inward := true
var wade_clock := 0.
var pose := 0
var act := 0

func _ready() -> void:
	HareStoryBank.open_buses()
	body = get_parent() as HareBody
	for i in range(14):
		var voice := AudioStreamPlayer.new()
		voice.bus = &"StoryBody"
		add_child(voice)
		voices.append(voice)
	scrape.bus = &"StoryBody"
	scrape.volume_db = -80.
	add_child(scrape)
	if body and not HareStoryAir.of(self):
		var air := HareStoryAir.new()
		air.body = body
		add_child(air)

func clip(path: String) -> AudioStream:
	return HareStoryBank.clip(path)

func out(stream: AudioStream,db: float,pitch: float) -> void:
	if not stream:
		return
	turn = (turn+1)%voices.size()
	var voice := voices[turn]
	voice.stream = stream
	voice.volume_db = db
	voice.pitch_scale = pitch*randf_range(.96,1.04)
	voice.play()

## 창고의 이름으로 낸다.
func say(name_: String,loud: float,pitch := 1.) -> void:
	if loud>.005:
		out(HareStoryBank.pick(name_),HareStoryBank.gain(name_)+linear_to_db(clampf(loud,.005,1.2))*.8,pitch)

## 파일을 곧장 낸다. 옛 녹음은 다듬지 않은 것이라 조금 낮춘다.
func play(path: String,loud: float,pitch: float) -> void:
	out(clip(path),linear_to_db(clampf(loud,.001,1.))-8.,pitch)

func step(kind: String,loud: float) -> void:
	if body and body.depth>.25 and kind=="water":
		say("wade",loud,1.)
		return
	var row: Array = FEET.get(kind,FEET.concrete)
	say(row[0],loud,1.)
	if row.size()>1:
		say(row[1],loud*row[2],1.)

## 엎드려 한 번 당길 때. 옷이 먼저 들리고 바닥은 겨우 들린다.
func crawl(kind: String,tight: float) -> void:
	if body and body.depth>.08:
		say("wade",.2,1.05)
		return
	say("cloth",.34+.2*tight,.94)
	step(kind,.09)

## 어깨가 벽을 스칠 때
func brush(loud: float) -> void:
	say("cloth_soft",loud,1.)

## 몸통이 부딪히는 둔한 소리
func thud(kind: String,loud: float) -> void:
	say("fall",loud*.8,1.)
	match kind:
		"wood": say("wood_knock",loud*.5,.9)
		"metal": say("step_metal",loud*.6,.9)
		_: step(kind,loud*.4)

## 도구 소리. cut 날이 흙에 박힘, tear 흙이 뜯기거나 쏟아짐, tile 기와, board 판자. 그 밖에는 창고의 이름을 그대로 쓴다.
func play_made(name_: String,loud: float,pitch: float) -> void:
	match name_:
		"cut": say("dig_in",loud,1.)
		"tear": say("crumbs" if pitch>1.2 else "soil_fall" if pitch<.9 else "dig_lift",loud,1.)
		"board": say("wood_crack" if loud>=.75 else "creak",loud,1.)
		_: say(name_,loud,clampf(pitch,.85,1.2))

func splash(loud: float) -> void:
	say("plunge" if loud>.45 else "wade",loud,1.)

func tick(dt: float,effort: float) -> void:
	if body:
		if pose!=body.pose:
			pose = body.pose
			say("cloth",.5,.95)
		act = body.act
	rub(dt)
	breathe(dt,effort)

func rub(dt: float) -> void:
	var goal := clampf(scrape_goal,0.,1.)
	var ground := body.ground if body else "concrete"
	if act==HareBody.Act.HAUL:
		# 끄는 짐이 땅을 쓰는 소리. 짐이 움직일 때만 난다.
		goal = clampf(body.haul.load.speed()*.45,0.,.6) if is_instance_valid(body.haul.load) else 0.
	elif act not in [HareBody.Act.SLIDE,HareBody.Act.FALL]:
		goal = 0.
	if goal>.04 and body.depth>.08:
		wade_clock -= dt
		if wade_clock<=0.:
			wade_clock = randf_range(.4,.6)
			say("wade",goal,1.1)
		goal = 0.
	if goal>.04:
		var kind := "rub_leaves" if ground in SOFT else "rub_hard"
		if kind!=scrape_kind:
			scrape_kind = kind
			scrape.stream = HareStoryBank.bed(kind)
			scrape.play(randf()*scrape.stream.get_length())
	var db := HareStoryBank.gain(scrape_kind)+linear_to_db(goal) if goal>.04 else -70.
	scrape.volume_db = lerpf(scrape.volume_db,db,1.-exp(-(14. if goal>.04 else 7.)*dt))
	scrape.pitch_scale = .9+goal*.25
	if scrape.playing and scrape.volume_db< -62. and goal<=.04:
		scrape.stop()
		scrape_kind = ""

# 들숨과 날숨이 짝을 이룬다. 힘들수록 크고 빠르다. 아주 고요한 땅속에서는 쉬는 숨도 조금 들린다.
func breathe(dt: float,effort: float) -> void:
	if act==HareBody.Act.DIG:
		effort = maxf(effort,.5)
	elif act==HareBody.Act.HAUL:
		effort = maxf(effort,.35)
	tired = move_toward(tired,effort,dt*(.09 if effort>tired else .05))
	breath_clock -= dt
	if breath_clock>0.:
		return
	var air := HareStoryAir.of(self)
	var hollow := air!=null and air.here in ["deep","woods"] and air.shut>.8
	if tired<.22 and not hollow:
		breath_clock = .4
		inward = true
		return
	var hard := smoothstep(.15,1.,tired)
	say("breath_in" if inward else "breath_out",lerpf(.12,.85,hard),lerpf(.94,1.06,hard))
	breath_clock = lerpf(1.5,.52,hard) if inward else lerpf(2.7,.62,hard)
	inward = not inward
