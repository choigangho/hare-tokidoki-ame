extends Node
class_name Pen10
## 펜 맛 화면(일본 애니 배경 느낌) 시험: T 로 켜고 끔, 명령줄 --pen 이면 켜고 시작. 지금 카메라 앞에 2×2 사각형을 붙임.

var on := false
var _quad: MeshInstance3D


func _ready() -> void:
	on = "--pen" in OS.get_cmdline_user_args()
	_quad = MeshInstance3D.new()
	var qm := QuadMesh.new(); qm.size = Vector2(2, 2); qm.flip_faces = true
	_quad.mesh = qm
	var sm := ShaderMaterial.new(); sm.shader = load("res://modules/story/shaders/pen.gdshader")
	_quad.material_override = sm
	_quad.extra_cull_margin = 16384.0
	_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(_d: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	if _quad.get_parent() != cam:
		if _quad.get_parent(): _quad.get_parent().remove_child(_quad)
		cam.add_child(_quad)
	_quad.visible = on


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k and k.pressed and not k.echo and k.physical_keycode == KEY_T:
		on = not on
		print("[asa] 펜 맛 ", "켬" if on else "끔")
