extends RefCounted
## 계단을 오르내릴 때 발의 역운동학과 독립적인 목과 꼬리만 조절한다.

static func pose(rig: Skeleton3D, travel: float, last: int, forward: Vector3) -> void:
	var pelvis := rig.find_bone("pelvis")
	if pelvis < 0 or rig.find_bone("nape") < 0 or rig.find_bone("tail8") < 0:
		return
	var facing := (rig.global_basis.inverse() * forward).normalized()
	var body := rig.get_bone_global_pose(pelvis).basis * rig.get_bone_global_rest(pelvis).basis.inverse()
	var slope := asin(clampf((body * facing).y, -1.0, 1.0))
	var active := smoothstep(0.0, 0.55, minf(travel, last - travel))
	# 몸통의 기울기를 일부 상쇄하고 앞발이 닿기 전 다음 단을 내려다본다.
	var beat := TAU * travel
	var pitch := -0.58 * slope - active * (0.13 + 0.045 * sin(beat + 0.7))
	var glance := 0.045 * active * sin(beat * 0.5)
	_turn(rig, "neck", pitch * 0.32, glance * 0.3)
	_turn(rig, "nape", pitch * 0.28, glance * 0.3)
	_turn(rig, "head", pitch * 0.40, glance * 0.4)
	# 짧은 꼬리를 들고 끝으로 갈수록 위상차를 둬 몸의 좌우 이동을 보상한다.
	for i in 8:
		var lift := -0.11 * active - 0.10 * slope
		var sway := -0.084 * active * sin(beat * 0.5 - i * 0.23)
		_turn(rig, "tail%d" % (i + 1), lift, sway)


static func _turn(rig: Skeleton3D, bone_name: String, pitch: float, yaw: float) -> void:
	var bone := rig.find_bone(bone_name)
	if bone < 0:
		return
	var rest := rig.get_bone_rest(bone).basis.get_rotation_quaternion()
	rig.set_bone_pose_rotation(bone, rest * Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, pitch))
