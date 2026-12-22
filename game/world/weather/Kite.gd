class_name HareKite extends Node3D
## 전망대 아래쪽의 상승 기류를 타는 솔개 세 마리. 모형과 날갯짓은 tools/animals/kite.py가 만든다.
const ROUTES := [
	[Vector3(136,74,-143),Vector2(23,16),.447,2.55],
	[Vector3(396,49,-207),Vector2(25,20),-.376,1.03],
	[Vector3(297,57,-254),Vector2(23,21),.402,1.87]]
const Model := preload("res://world/animals/Model.gd")
var seconds := 0.
var birds: Array[Node3D] = []
var players: Array[AnimationPlayer] = []

func _ready() -> void:
	for i in ROUTES.size():
		var bird := Model.fetch("kite")
		add_child(bird)
		var frame: Skeleton3D = bird.find_children("*","Skeleton3D",true,false)[0]
		for part: String in ["Skin","Feathers"]:
			var plume := ShaderMaterial.new()
			plume.shader = preload("res://shaders/Plumage.gdshader")
			plume.set_shader_parameter("quill",part=="Feathers")
			(frame.get_node(part) as MeshInstance3D).material_override = plume
		Model.eyes(frame,Color("1c0f08"))
		for node: MeshInstance3D in frame.find_children("*","MeshInstance3D",true,false):
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.extra_cull_margin = .3
			node.visibility_range_end = 185.
		var player: AnimationPlayer = bird.find_children("*","AnimationPlayer",true,false)[0]
		for clip in ["glide","flap"]:
			player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		player.play("glide")
		player.seek(2.3*i)
		birds.append(bird)
		players.append(player)
	sample_time(0.)

static func path(i: int,t: float) -> Vector3:
	var route: Array = ROUTES[i]
	var center: Vector3 = route[0]
	var radii: Vector2 = route[1]
	var a: float = t*route[2]+route[3]+.23*sin(.267*t+i)
	# 큰 원을 그리며 고도를 얻었다가 서서히 내려온다. 기류 중심도 천천히 흐른다.
	return center+Vector3(radii.x*cos(a)+3.2*sin(.104*t+i),2.1*sin(.192*t+i)+.84*cos(a),-radii.y*sin(a)+2.6*sin(.083*t-i))

func sample_time(t: float) -> void:
	for i in birds.size():
		var bird := birds[i]
		var center := path(i,t)
		var before := path(i,t-.12)
		var after := path(i,t+.12)
		var velocity := after-before
		var lift := Vector3.UP*9.81+(before-center+after-center)/(.12*.12)
		bird.transform = Transform3D(Basis.looking_at(velocity,lift),center)
		var clip := "flap" if beating(i,t) else "glide"
		if players[i].current_animation!=clip:
			players[i].play(clip,.32)

## 짧게 세 번 젓고 오래 활공한다.
static func beating(i: int,t: float) -> bool:
	return fposmod(t+3.71*i,12.67+i*1.24)<1.38

func _process(delta: float) -> void:
	seconds += delta
	sample_time(seconds)
