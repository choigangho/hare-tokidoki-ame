class_name HareCat extends Node3D
## 동네 고양이 한 마리. 모형은 tools/animals/cat.py가 만들고 앞은 -Z다.
const Model := preload("res://world/animals/Model.gd")
const LAYERS := 16
const FUR_FAR := 7.
const FUR_MID := 3.6
const FUR_NEAR := 1.7
## 다섯 종류. 체형·귀·털·꼬리·눈매는 모형(tools/animals/cat.py의 BREEDS)에, 빛깔은 여기에 있다.
const BREEDS := {
	"고등어": {"model":"tabby","iris":"8aa148","inner":"5f7f3c"},          # 올리브빛 연두
	"삼색": {"model":"calico","striped":0.,"patched":1.,"patch_a":"bd7440","patch_b":"433b3b","share":.47,"pale":"d9d0c2","leather":"d99a90","iris":"6ba79a","inner":"4f8a86"},   # 맑은 청록
	"치즈": {"model":"ginger","ground":"b98050","mark":"9a5a30","pale":"d6c8b0","leather":"d58f80","iris":"d99a2e","inner":"b98a34"},   # 꿀 같은 호박색
	"회색": {"model":"grey","ground":"74787f","mark":"5d6067","pale":"8b8f96","striped":.30,"whites":0.,"leather":"5f5458","iris":"b4602c","inner":"94502a"},   # 짙은 구리색
	"검정": {"model":"black","ground":"242022","mark":"151214","pale":"2a2527","whites":0.,"striped":.4,"leather":"2a2426","iris":"e2cf3a","inner":"b9c23e"},   # 밝은 레몬색
}
## 성격. 표정과 몸가짐은 모형에, 사람을 대하는 태도는 여기에 있다.
## see 알아채는 거리, turn 고개를 돌리는 정도, quick 돌리는 빠르기, look 바라보는 시간과 딴청 부리는 시간(초),
## wide 가까울 때 동공, soft 눈인사(천천히 깜박임) 사이 시간, tempo 동작 빠르기, rest 한 자세로 지내는 시간 배율,
## near 이만큼 다가오면 바꾸는 자세와 거리
const TEMPERS := {
	# 붙임성 좋은 토박이: 끝까지 바라보고 눈인사를 자주 하며, 다가가면 일어나 꼬리를 세운다
	"고등어": {"see":5.,"turn":1.,"quick":1.4,"look":[9.,2.],"wide":.76,"soft":5.,"tempo":1.,"rest":1.,"near":["idle",2.]},
	# 새침데기: 힐끗 보고 고개를 돌린 채 곁눈으로 살핀다
	"삼색": {"see":4.2,"turn":.75,"quick":2.2,"look":[1.8,6.5],"wide":.46,"soft":0.,"tempo":1.,"rest":.9,"near":["sit",1.6]},
	# 느긋한 대장: 고개는 거의 두고 눈만 굴리며 길게 눈을 감았다 뜬다. 다가가도 그대로다
	"치즈": {"see":3.4,"turn":.35,"quick":.5,"look":[6.,8.],"wide":.62,"soft":7.,"tempo":.78,"rest":2.,"near":[]},
	# 겁 많은 순둥이: 멀리서부터 동그란 눈으로 지켜보고 몸을 낮춘다. 한참 곁에 있으면 마음을 놓는다
	"회색": {"see":6.,"turn":.8,"quick":2.6,"look":[7.,1.2],"wide":.96,"soft":0.,"tempo":1.,"rest":1.4,"near":["loaf",2.6],"shy":9.},
	# 호기심쟁이: 가장 멀리서 알아보고 고개를 이쪽저쪽 갸웃하며, 다가가면 일어나 살핀다
	"검정": {"see":7.5,"turn":1.,"quick":3.2,"look":[8.,1.6],"wide":.66,"soft":0.,"tempo":1.1,"rest":.6,"near":["idle",2.4],"tip":.17},
}
var temper := {}
var clock := 0.                # 바라보기와 딴청을 번갈아 세는 시계
var company := 0.              # 사람이 곁에 머문 시간
var pupil := .8
var squint := 0.
var wink := 3.                 # 다음 눈인사까지 남은 시간
var body: Node3D
var player: AnimationPlayer
var skeleton: Skeleton3D
var skin: MeshInstance3D
var fur: Array[MeshInstance3D] = []
var paints: Array[ShaderMaterial] = []
var eyes: ShaderMaterial
var eyes_mesh: MeshInstance3D
var gaze: SkeletonModifier3D
var now := "idle"              # 지금 하는 동작
var goal := "idle"             # 가려는 동작
var awake := true
var breed := ""
var shape := {}                # 모형이 정한 눈매와 털 길이
var pace := .4                 # 발이 미끄러지지 않는 빠르기(m/s)
var tilt := 0.
# 서 있기에서 잠들기까지 한 줄로 이어진 자세. 이웃한 자세 사이에는 옮겨 가는 동작이 있다.
const LADDER := ["walk","idle","sit","loaf","sleep"]
const DOWN := ["idle","sit_down","lie_down","curl_up"]
const UP := ["","idle","stand_up","rise","wake"]

func dress(kind: String,seed := 0.) -> void:
	breed = kind
	temper = TEMPERS[kind]
	var look: Dictionary = BREEDS[breed].duplicate()
	body = Model.fetch("cat_"+look.model)
	shape = body.get_meta("look")
	pace = shape.pace
	pupil = shape.pupil
	look.erase("model")
	add_child(body)
	player = body.find_children("*","AnimationPlayer",true,false)[0]
	player.deterministic = true     # 동작에 없는 뼈는 앞 동작의 값이 남지 않고 처음 자세로 돌아간다
	skeleton = body.find_children("*","Skeleton3D",true,false)[0]
	skin = skeleton.get_node("Skin")
	var hide := paint(preload("res://shaders/CatSkin.gdshader"),look,seed)
	skin.material_override = hide
	var under: MeshInstance3D = skeleton.get_node("Fur")
	for i in LAYERS:
		var shell := under if i==0 else under.duplicate() as MeshInstance3D
		var mat := paint(preload("res://shaders/CatFur.gdshader"),look,seed)
		mat.set_shader_parameter("layer",(i+1.)/LAYERS)
		shell.material_override = mat
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# 조금 떨어지면 털 막을 하나씩 걸러 그린다
		shell.visibility_range_end = FUR_NEAR if i%2==0 else (FUR_FAR if i%4==3 else FUR_MID)
		if i>0:
			skeleton.add_child(shell)
		fur.append(shell)
	eyes = ShaderMaterial.new()
	eyes.shader = preload("res://shaders/CatEye.gdshader")
	fit_eyes(eyes)
	if breed=="검정":
		eyes.set_shader_parameter("liner",Color("0b090a"))
	for key in ["iris","inner"]:
		if look.has(key):
			eyes.set_shader_parameter(key,Color(look[key]))
	eyes_mesh = skeleton.get_node("Eyes")
	eyes_mesh.material_override = eyes
	var hair := StandardMaterial3D.new()
	hair.albedo_color = Color("e9e4da")
	hair.cull_mode = BaseMaterial3D.CULL_DISABLED
	hair.roughness = .5
	var whiskers: MeshInstance3D = skeleton.get_node("Whiskers")
	whiskers.material_override = hair
	whiskers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	whiskers.visibility_range_end = FUR_FAR
	for clip in ["idle","walk","sit","groom","loaf","sleep"]:
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	for part: MeshInstance3D in skeleton.find_children("*","MeshInstance3D",true,false):
		part.extra_cull_margin = .35
	skin.visibility_range_end = 90.
	# 그림자는 성긴 몸이 대신 드리운다. 겉모습은 같고 그림자 그리는 삼각형만 줄어든다
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shade: MeshInstance3D = skeleton.get_node("Shade")
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shade.visibility_range_end = 60.
	gaze = preload("res://world/animals/Gaze.gd").new()
	skeleton.add_child(gaze)
	player.speed_scale = temper.tempo

func stay(clip: String) -> void:
	now = clip
	goal = clip
	player.play(clip)
	player.advance(0.)              # 멀리서 멈춰 있을 때도 처음 자세(서기)로 보이지 않게 한다

func head_for(clip: String) -> void:
	goal = clip

## 자세 사다리를 한 칸씩 옮겨 간다. 도는 동작은 바로 떠나고 옮겨 가는 동작은 끝까지 마친다.
func advance() -> void:
	if now==goal:
		return
	if player.current_animation!="" and player.get_animation(player.current_animation).loop_mode==Animation.LOOP_NONE and player.is_playing():
		return
	var aim := "sit" if goal=="groom" else goal
	if now=="groom":
		if player.current_animation_position>player.current_animation_length-.3:
			now = "sit"
			player.play("sit",.4)
		return
	var from := LADDER.find(now)
	var to := LADDER.find(aim)
	if from==to:
		now = goal
		player.play(goal,.35)
		return
	var step := signi(to-from)
	var bridge: String = DOWN[from] if step>0 else UP[from]
	now = LADDER[from+step]
	if bridge==now or now=="walk":
		player.play(now,.28)
	else:
		player.play(bridge,.30)
		player.queue(now)

func watch(point: Vector3,close: bool,delta: float) -> void:
	gaze.target = point
	var calm := close and now in ["idle","sit","loaf"]
	clock = clock+delta if calm else 0.
	company = company+delta if calm else maxf(0.,company-delta)
	var turn: Array = temper.look
	var facing: bool = calm and fmod(clock,turn[0]+turn[1])<turn[0]
	gaze.amount = move_toward(gaze.amount,float(temper.turn) if facing else 0.,delta*float(temper.quick))
	# 고개를 돌린 뒤에도 눈동자는 사람을 따라간다
	gaze.eyes = move_toward(gaze.eyes,1. if calm else 0.,delta*4.)
	var tip := 0.
	if facing and temper.has("tip"):
		tip = float(temper.tip)*(1. if fmod(clock,5.2)<2.6 else -1.)
	gaze.tip = lerpf(gaze.tip,tip,1.-exp(-5.*delta))
	# 낯을 가리는 고양이는 한참 곁에 있으면 동공이 가라앉고 눈인사를 시작한다
	var eased: bool = temper.has("shy") and company>float(temper.get("shy",0.))
	var want: float = temper.wide if calm and not eased else (.62 if eased else float(shape.pupil))
	pupil = lerpf(pupil,want,1.-exp(-3.*delta))
	var often: float = 6. if eased else float(temper.soft)
	if calm and often>0. and squint<=0.:
		wink -= delta
		if wink<0.:
			wink = often
			squint = 1.
	squint = maxf(0.,squint-delta/1.9)

func lean(angle: float,delta: float) -> void:
	tilt = lerpf(tilt,clampf(angle,-.6,.6),1.-exp(-7.*delta))
	body.rotation.x = tilt

func set_awake(on: bool) -> void:
	if on!=awake:
		awake = on
		player.active = on
		set_process(on)

func fit_eyes(mat: ShaderMaterial) -> void:
	var at: Array = shape.eye
	mat.set_shader_parameter("eye_at",Vector3(at[0],at[1],at[2]))
	mat.set_shader_parameter("eye_half",shape.half)
	mat.set_shader_parameter("eye_tilt",shape.tilt)
	mat.set_shader_parameter("eye_open",shape.open)
	mat.set_shader_parameter("eye_heavy",shape.heavy)
	mat.set_shader_parameter("eye_slant",shape.slant)
	mat.set_shader_parameter("smile",shape.smile)

func paint(shader: Shader,look: Dictionary,seed: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for key: String in look:
		if key not in ["iris","inner"]:
			mat.set_shader_parameter(key,Color(look[key]) if look[key] is String else look[key])
	mat.set_shader_parameter("seed",seed)
	mat.set_shader_parameter("longest",shape.fur)
	fit_eyes(mat)
	paints.append(mat)
	return mat

func _process(delta: float) -> void:
	follow()
	if player==null:
		return
	advance()
	if now!="walk":
		lean(0.,delta)

## 살갗의 숨을 털 막에, 눈꺼풀을 눈 그림에 옮긴다.
func follow() -> void:
	if skin==null:
		return
	for k in skin.get_blend_shape_count():
		var v := skin.get_blend_shape_value(k)
		for i in range(1,fur.size()):
			fur[i].set_blend_shape_value(k,v)
	var shut := eyes_mesh.get_blend_shape_value(0)
	# 눈인사: 반쯤 감았다가 잠깐 다 감고 천천히 뜬다
	eyes.set_shader_parameter("blink",maxf(shut,smoothstep(0.,.45,squint)*smoothstep(1.,.65,squint)))
	eyes.set_shader_parameter("pupil",pupil)
	if gaze:
		eyes.set_shader_parameter("look",gaze.glance)
