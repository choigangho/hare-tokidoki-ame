class_name HarePhoneLight extends SpotLight3D
## 손에 든 휴대폰 불빛. 어두운 데 들어서면 저절로 켜진다. 고개보다 조금 늦게 따라온다.
## 제 몸이 놓이는 그리기 층
const OWN := 1<<10
var body: HareBody
var on := false
## 지금 자리가 어두운가. 놀이방이 알려 준다.
var dim := Callable()

func _ready() -> void:
	top_level = true
	light_color = Color(.88,.94,1.)
	spot_range = 9.
	spot_angle = 50.
	spot_attenuation = .7
	spot_angle_attenuation = 1.9
	shadow_enabled = true
	light_energy = 0.
	# 코앞의 제 팔이 불빛을 통째로 가리지 않게 한다. 천장 등에서는 팔에도 그림자가 진다.
	for skin: MeshInstance3D in body.figure.skins+body.figure.head_skins:
		skin.layers = OWN
	shadow_caster_mask = 0xFFFFFFFF & ~OWN

func _process(dt: float) -> void:
	on = dim.is_valid() and dim.call()
	light_energy = move_toward(light_energy,3. if on else 0.,dt*12.)
	visible = light_energy>0.
	var eye := body.camera.global_transform
	global_position = eye*Vector3(.09,-.1,-.02)
	quaternion = quaternion.slerp(eye.basis.get_rotation_quaternion(),1.-exp(-11.*dt))
