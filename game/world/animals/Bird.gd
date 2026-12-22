class_name HareBird extends Node3D
## 작은 새 한 마리. 모형은 tools/animals/bird.py가 만들고 앞은 -Z다. 접은 날개와 편 날개를 번갈아 보인다.
const Model := preload("res://world/animals/Model.gd")
const FAR := 60.
const LAYERS := 8
const SKIN_FAR := 7.
const DOWN_FAR := 4.5
const SHEEN := {"pigeon":"2f6d4e"}
var body: Node3D
var player: AnimationPlayer
var frame: Skeleton3D
var kind := ""
var size := 1.
var aloft := false
var awake := true

func dress(which: String) -> void:
	kind = which
	body = Model.fetch("bird_"+kind)
	var look: Dictionary = body.get_meta("look")
	size = look.size
	scale = Vector3.ONE*size
	add_child(body)
	player = body.find_children("*","AnimationPlayer",true,false)[0]
	player.deterministic = true
	frame = body.find_children("*","Skeleton3D",true,false)[0]
	for part: String in ["Skin","Down","Folded","Wings","Tail"]:
		(frame.get_node(part) as MeshInstance3D).material_override = plume(kind,part in ["Wings","Tail"],size)
	# 솜털 막. 가까이에서만 그린다
	var base: MeshInstance3D = frame.get_node("Down")
	for i in LAYERS:
		var shell := base.duplicate() as MeshInstance3D
		shell.name = "Fluff%d"%i
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/BirdDown.gdshader")
		mat.set_shader_parameter("layer",(i+1.)/LAYERS)
		mat.set_shader_parameter("longest",float(look.down))
		mat.set_shader_parameter("fine",clampf(.62+.38*size,.7,1.2))
		if SHEEN.has(kind):
			mat.set_shader_parameter("sheen",Color(SHEEN[kind]))
		shell.material_override = mat
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		frame.add_child(shell)
	var bare := StandardMaterial3D.new()
	bare.vertex_color_use_as_albedo = true
	bare.cull_mode = BaseMaterial3D.CULL_DISABLED
	bare.roughness = .55
	(frame.get_node("Legs") as MeshInstance3D).material_override = bare
	var wet := StandardMaterial3D.new()
	wet.vertex_color_use_as_albedo = true
	wet.roughness = .08
	(frame.get_node("Eyes") as MeshInstance3D).material_override = wet
	for node: MeshInstance3D in frame.find_children("*","MeshInstance3D",true,false):
		node.extra_cull_margin = .3
		node.visibility_range_end = FAR*maxf(size,.6)
		if node.name=="Skin":
			node.visibility_range_end = SKIN_FAR*clampf(size,.6,1.)
		elif node.name=="Down":
			node.visibility_range_begin = SKIN_FAR*clampf(size,.6,1.)
		elif node.name.begins_with("Fluff"):
			node.visibility_range_end = DOWN_FAR
		if node.name in ["Eyes","Legs"]:
			node.visibility_range_end = 22.
		# 접은 날개의 그림자는 몸통 그림자에 묻힌다
		if node.name in ["Eyes","Legs","Folded"]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for clip in player.get_animation_list():
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	play("idle")

static func plume(kind: String,quill: bool,size: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Bird.gdshader")
	mat.set_shader_parameter("quill",quill)
	mat.set_shader_parameter("fine",clampf(.62+.38*size,.7,1.2))
	if SHEEN.has(kind):
		mat.set_shader_parameter("sheen",Color(SHEEN[kind]))
	return mat

func play(clip: String,fade := .12) -> void:
	if player.assigned_animation==clip and player.is_playing():
		return
	aloft = clip in ["fly","glide"]
	(frame.get_node("Wings") as MeshInstance3D).visible = aloft
	(frame.get_node("Folded") as MeshInstance3D).visible = not aloft
	player.play(clip,fade)

func set_awake(on: bool) -> void:
	if on!=awake:
		awake = on
		player.active = on
