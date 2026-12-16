extends Node3D
## 지하 검수 사진기: finish/Look10(근접 사진기)을 그대로 쓰고 카메라에 손전등 같은 빛(OmniLight)만 붙임.
##   VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path . --rendering-method forward_plus \
##     res://modules/story/secret/SecretLook10.tscn -- --notitle --sky=overcast --look="x,y,h,방향,숙임,이름;..." --look-out=/tmp/look
## h 가 20 넘으면 절대 높이(지하는 늘 절대 높이로). 빛 세기는 --lamp=에너지,거리(기본 2.2,18).

var look: Node3D
var lamp: OmniLight3D
var energy := 2.2
var reach := 18.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lamp="):
			var v := a.substr(7).split(",")
			energy = float(v[0])
			if v.size() > 1: reach = float(v[1])
	look = Node3D.new()
	look.set_script(load("res://modules/story/finish/Look10.gd"))
	add_child(look)


func _process(_dt: float) -> void:
	# 검수 사진은 비네트 끔(사용자: 밝게·비네트 없이)
	for n in get_tree().root.find_children("*", "CanvasItem", true, false):
		var m = (n as CanvasItem).material
		if m is ShaderMaterial and (m as ShaderMaterial).get_shader_parameter("vignette") != null:
			(m as ShaderMaterial).set_shader_parameter("vignette", 0.0)
	if lamp != null: return
	var cam = look.get("cam")
	if cam is Camera3D:
		lamp = OmniLight3D.new()
		lamp.light_energy = energy
		lamp.omni_range = reach
		lamp.omni_attenuation = 1.2
		lamp.shadow_enabled = true
		lamp.position = Vector3(0.25, 0.15, 0.0)
		(cam as Camera3D).add_child(lamp)
