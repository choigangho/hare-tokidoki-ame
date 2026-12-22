class_name HareCat extends Node3D
## 동네 고양이 한 마리. 모형은 tools/animals/cat.py가 만들고 앞은 -Z다.
const Model := preload("res://world/animals/Model.gd")
const LAYERS := 16
const FUR_FAR := 7.
const COATS := {
	"고등어": {},
	"치즈": {"ground":"b98050","mark":"8a4a22","pale":"dccfb9","leather":"d58f80"},
	"삼색": {"striped":0.,"patched":1.,"patch_a":"b0632c","pale":"dbd2c4","leather":"d99a90","iris":"9c8f3c"},
	"검정": {"ground":"1d1b1c","mark":"0d0c0d","pale":"1b191a","whites":0.,"striped":.4,"leather":"2a2426","iris":"d1a12a","inner":"a8a52e"},
	"턱시도": {"ground":"232123","mark":"121112","pale":"dad5cb","striped":.4,"leather":"c98d86","iris":"8f963c"},
	"회색": {"ground":"77797e","mark":"3c3e45","pale":"cfcfcc","striped":.75,"leather":"7a5f62","iris":"8a9648"},
}
var body: Node3D
var player: AnimationPlayer
var skeleton: Skeleton3D
var skin: MeshInstance3D
var fur: Array[MeshInstance3D] = []
var paints: Array[ShaderMaterial] = []
var eyes: ShaderMaterial
var gaze: SkeletonModifier3D
var now := "idle"              # 지금 하는 동작
var goal := "idle"             # 가려는 동작
var awake := true
var tilt := 0.
# 서 있기에서 잠들기까지 한 줄로 이어진 자세. 이웃한 자세 사이에는 옮겨 가는 동작이 있다.
const LADDER := ["walk","idle","sit","loaf","sleep"]
const DOWN := ["idle","sit_down","lie_down","curl_up"]
const UP := ["","idle","stand_up","rise","wake"]

func dress(coat: String,seed := 0.) -> void:
	body = Model.fetch("cat")
	add_child(body)
	player = body.find_children("*","AnimationPlayer",true,false)[0]
	skeleton = body.find_children("*","Skeleton3D",true,false)[0]
	skin = skeleton.get_node("Skin")
	var look: Dictionary = COATS[coat]
	var hide := paint(preload("res://shaders/CatSkin.gdshader"),look,seed)
	skin.material_override = hide
	var under: MeshInstance3D = skeleton.get_node("Fur")
	for i in LAYERS:
		var shell := under if i==0 else under.duplicate() as MeshInstance3D
		var mat := paint(preload("res://shaders/CatFur.gdshader"),look,seed)
		mat.set_shader_parameter("layer",(i+1.)/LAYERS)
		shell.material_override = mat
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.visibility_range_end = FUR_FAR
		if i>0:
			skeleton.add_child(shell)
		fur.append(shell)
	eyes = ShaderMaterial.new()
	eyes.shader = preload("res://shaders/CatEye.gdshader")
	for key in ["iris","inner"]:
		if look.has(key):
			eyes.set_shader_parameter(key,Color(look[key]))
	skeleton.get_node("Eyes").material_override = eyes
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

func paint(shader: Shader,look: Dictionary,seed: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for key: String in look:
		if key not in ["iris","inner"]:
			mat.set_shader_parameter(key,Color(look[key]) if look[key] is String else look[key])
	mat.set_shader_parameter("seed",seed)
	paints.append(mat)
	return mat

func _process(delta: float) -> void:
	follow()
	if player==null:
		return
	advance()
	if now!="walk":
		lean(0.,delta)

## 살갗의 숨과 눈꺼풀을 털 막에도 옮긴다.
func follow() -> void:
	if skin==null:
		return
	for k in skin.get_blend_shape_count():
		var v := skin.get_blend_shape_value(k)
		for i in range(1,fur.size()):
			fur[i].set_blend_shape_value(k,v)
	var shut := skin.get_blend_shape_value(skin.find_blend_shape_by_name("blink"))
	paints[0].set_shader_parameter("blink",shut)
	eyes.set_shader_parameter("blink",shut)
