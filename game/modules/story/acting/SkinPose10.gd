class_name SkinPose10
extends SkeletonModifier3D
## 동작 애니(acts.res)가 아직 없는 동작을 진짜 몸에 옮김: 도형 인형(Figure10)의 팔·다리·몸 방향을 휴머노이드 뼈가 따라감.
## → 48개 동작이 VRM 몸에서도 바로 보임(손 모양·팔꿈치는 어림). 진짜 애니가 생기면 그 동작만 이쪽이 빠짐(Skin10 이 무게 0).
## 뼈 이름 = Godot 휴머노이드 프로필(SkeletonProfileHumanoid, VRM 플러그인이 맞춰 줌). 축 약속에 기대지 않고
## "뼈 → 자식 뼈" 방향을 도형 팔·다리 방향에 맞추는 방식이라 모델이 바뀌어도 그대로 됨.

var fig: Figure10
var w_arm_l := 0.0
var w_arm_r := 0.0
var w_legs := 0.0
var w_body := 0.0


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or fig == null or not is_instance_valid(fig):
		return
	var to_sk := sk.global_transform.basis.inverse()
	var up_b := fig.body.global_basis.y.normalized()
	var fwd := -fig.global_basis.z.normalized()
	if w_body > 0.001:
		var hi := sk.find_bone("Hips")
		if hi >= 0:                                                   # 앉기·숙이기 높이(도형 Body 위치)
			var d := to_sk * (fig.global_basis * fig.body.position)
			sk.set_bone_pose_position(hi, sk.get_bone_pose_position(hi) + d * w_body)
		_aim(sk, "Spine", "Neck", to_sk * up_b, w_body)
	if w_legs > 0.001:
		for s in [["Left", fig.leg_l], ["Right", fig.leg_r]]:
			var dir: Vector3 = -(s[1] as Node3D).global_basis.y
			_aim(sk, s[0] + "UpperLeg", s[0] + "LowerLeg", to_sk * dir, w_legs)
			# 허벅지가 앞으로 들리면(앉기) 무릎을 굽혀 정강이는 아래로
			var lift := rad_to_deg(acos(clampf(dir.normalized().dot(-up_b), -1.0, 1.0)))
			_aim(sk, s[0] + "LowerLeg", s[0] + "Foot", to_sk * -up_b, w_legs * clampf((lift - 40.0) / 30.0, 0.0, 1.0))
	for s in [["Left", fig.arm_l, w_arm_l], ["Right", fig.arm_r, w_arm_r]]:
		var wa: float = s[2]
		if wa <= 0.001:
			continue
		var dir: Vector3 = -(s[1] as Node3D).global_basis.y
		_aim(sk, s[0] + "UpperArm", s[0] + "LowerArm", to_sk * dir, wa)
		# 팔을 앞으로 들면(카메라·노트·문) 팔꿈치를 굽혀 손이 가슴~얼굴 앞으로. 머리 위(손 흔들기)는 펴진 채.
		var lift := rad_to_deg(acos(clampf(dir.normalized().dot(-up_b), -1.0, 1.0)))
		var bend := clampf((lift - 35.0) / 25.0, 0.0, 1.0) * clampf((130.0 - lift) / 20.0, 0.0, 1.0)
		var ci := sk.find_bone("UpperChest")
		if ci < 0: ci = sk.find_bone("Chest")
		var li := sk.find_bone(s[0] + "LowerArm")
		if bend > 0.0 and ci >= 0 and li >= 0:
			var chest := sk.global_transform * sk.get_bone_global_pose(ci).origin
			var elbow := sk.global_transform * sk.get_bone_global_pose(li).origin
			var face_k := clampf((lift - 70.0) / 35.0, 0.0, 1.0)         # 많이 들수록 얼굴 높이(카메라)
			var target := chest + fwd * 0.28 + up_b * lerpf(0.0, 0.3, face_k)
			_aim(sk, s[0] + "LowerArm", s[0] + "Hand", to_sk * (target - elbow), wa * bend)


## 뼈 b 를 돌려 b → 자식 c 방향이 want(스켈레톤 공간)를 보게. wt 만큼만.
func _aim(sk: Skeleton3D, b: String, c: String, want: Vector3, wt: float) -> void:
	if wt <= 0.001 or want.length_squared() < 1e-6:
		return
	var bi := sk.find_bone(b)
	var ci := sk.find_bone(c)
	if bi < 0 or ci < 0:
		return
	var g := sk.get_bone_global_pose(bi)
	var cur := sk.get_bone_global_pose(ci).origin - g.origin
	if cur.length_squared() < 1e-8:
		return
	var a := cur.normalized()
	var t := want.normalized()
	if a.dot(t) > 0.99995:
		return
	var q := Quaternion.IDENTITY.slerp(Quaternion(a, t), clampf(wt, 0.0, 1.0))
	var pi := sk.get_bone_parent(bi)
	var pg := sk.get_bone_global_pose(pi) if pi >= 0 else Transform3D()
	var local := pg.basis.orthonormalized().inverse() * (Basis(q) * g.basis.orthonormalized())
	sk.set_bone_pose_rotation(bi, local.get_rotation_quaternion())
