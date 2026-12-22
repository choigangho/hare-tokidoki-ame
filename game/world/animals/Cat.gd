class_name HareCat extends Node3D
## 동네 고양이 한 마리. 모형은 tools/animals/cat.py가 만들고 앞은 -Z다.
const Model := preload("res://world/animals/Model.gd")
const LAYERS := 16
const FUR_FAR := 7.
const FUR_NEAR := 3.2
## 다섯 종류. 체형·귀·털·꼬리·눈매는 모형(tools/animals/cat.py의 BREEDS)에, 빛깔은 여기에 있다.
const BREEDS := {
	"고등어": {"model":"tabby"},
	"삼색": {"model":"calico","striped":0.,"patched":1.,"patch_a":"bd7440","patch_b":"433b3b","share":.47,"pale":"d9d0c2","leather":"d99a90","iris":"8a9a55","inner":"6a8a62"},
	"치즈": {"model":"ginger","ground":"b98050","mark":"9a5a30","pale":"d6c8b0","leather":"d58f80","iris":"a8712c","inner":"8c7a34"},
	"회색": {"model":"grey","ground":"74787f","mark":"5d6067","pale":"8b8f96","striped":.30,"whites":0.,"leather":"5f5458","iris":"b06f28","inner":"a07a30"},
	"검정": {"model":"black","ground":"242022","mark":"151214","pale":"2a2527","whites":0.,"striped":.4,"leather":"2a2426","iris":"b8942f","inner":"8f9638"},
}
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
	var look: Dictionary = BREEDS[breed].duplicate()
	body = Model.fetch("cat_"+look.model)
	shape = body.get_meta("look")
	pace = shape.pace
	look.erase("model")
	add_child(body)
	player = body.find_children("*","AnimationPlayer",true,false)[0]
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
		shell.visibility_range_end = FUR_FAR if i%2==1 else FUR_NEAR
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
	gaze = preload("res://world/animals/Gaze.gd").new()
	skeleton.add_child(gaze)

func stay(clip: String) -> void:
	now = clip
	goal = clip
	player.play(clip)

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
	var calm := now in ["idle","sit","loaf"] and close
	gaze.amount = move_toward(gaze.amount,1. if calm else 0.,delta*1.4)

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
	eyes.set_shader_parameter("blink",shut)
