extends RefCounted
## 월드 좌표의 디딤판 중심을 따라 이동한다. 진행률을 거꾸로 샘플해도 같은 자세다.
## 하행은 경로를 뒤집어 전달한다. 앞은 -Z, 발은 왼쪽·오른쪽 순이다.

const StairCat := preload("StairCat.gd")


static func _heading(route: PackedVector3Array, step: int) -> Vector3:
	var delta := route[mini(step + 1, route.size() - 1)] - route[maxi(step - 1, 0)]
	delta.y = 0.0
	return delta.normalized() if delta.length_squared() > 0.000001 else Vector3.FORWARD


static func _point(route: PackedVector3Array, t: float) -> Vector3:
	var idx := clampi(floori(t), 0, route.size() - 1)
	return route[idx].lerp(route[mini(idx + 1, route.size() - 1)], clampf(t - idx, 0.0, 1.0))


static func _contact(route: PackedVector3Array, t: float, foot: int, cat: bool, treads: Array) -> Vector3:
	var last := route.size() - 1
	var center := _point(route, t)
	var idx := clampi(roundi(t), 0, last)
	var forward := _heading(route, idx)
	var width := 0.08
	if cat:
		# 앞 손목과 뒤 발목은 몸 중심에서 각각 9.4cm 앞, 18.8cm 뒤다.
		width = 0.05 if foot < 2 else 0.055
		var offset := 0.094 if foot < 2 else -0.188
		var run := _point(route, floorf(t) + 1.0) - _point(route, floorf(t))
		run.y = 0.0
		var depth := maxf(0.30, run.length())
		if t > 0.0 and t < last:
			idx = clampi(roundi(t + (0.20 if foot < 2 else -0.20)), 0, last)
		forward = _heading(route, idx)
		var reach := (center - route[idx]).dot(forward) + offset
		var limit := minf(0.179, depth * 0.375)
		center = route[idx] + forward * clampf(reach, -limit, limit)
	var target := center + Vector3.UP.cross(forward) * (width if foot % 2 == 0 else -width)
	if cat and not treads.is_empty():
		return _inside_tread(route[idx], target, treads)
	return target


# 짧은 디딤판을 벗어나는 목표만 가장 가까운 변에서 중심 쪽으로 1cm 옮긴다.
# 긴 참에는 경로점이 여러 개이므로 인덱스 대신 높이와 중심점으로 면을 찾는다.
static func _inside_tread(center: Vector3, target: Vector3, treads: Array) -> Vector3:
	for face: PackedVector3Array in treads:
		if face.size() < 3 or absf(face[0].y - center.y) > 0.001:
			continue
		var polygon := PackedVector2Array()
		for vertex in face:
			polygon.append(Vector2(vertex.x, vertex.z))
		if not Geometry2D.is_point_in_polygon(Vector2(center.x, center.z), polygon):
			continue
		if Geometry2D.is_point_in_polygon(Vector2(target.x, target.z), polygon):
			return target
		var edge := face[0]
		for i in face.size():
			var point := Geometry3D.get_closest_point_to_segment(target, face[i-1], face[i])
			if point.distance_squared_to(target) < edge.distance_squared_to(target):
				edge = point
		var inside := edge.move_toward(center, 0.01)
		return inside if Geometry2D.is_point_in_polygon(Vector2(inside.x, inside.z), polygon) else center
	return target


static func apply(actor: Node3D, route: PackedVector3Array, progress: float, quadruped: bool, treads: Array = []) -> Dictionary:
	if not is_instance_valid(actor) or route.is_empty():
		return {}
	var last := route.size() - 1
	var p := clampf(progress, 0.0, 1.0)
	var clock := p * (6 * last if quadruped else last + 1)
	var travel := p * last if quadruped else clampf(clock - 0.5, 0.0, last)
	var step := mini(floori(travel), maxi(0, last - 1))
	var next := mini(step + 1, last)
	var frac := travel - step
	var forward := _heading(route, step).lerp(_heading(route, next), frac).normalized()
	if forward.is_zero_approx():
		forward = _heading(route, step)
	var pos := route[step].lerp(route[next], frac)
	pos.y = lerpf(route[step].y, route[next].y, smoothstep(0.0, 1.0, frac))
	var feet := PackedVector3Array()
	var planted: Array[bool] = []
	# 사람은 반대발을 한 단에 고정하고 두 단을 넘는다. 끝에서는 두 발을 모은다.
	# 고양이는 한 단을 여섯 박자로 나누어 앞발과 뒷발을 번갈아 옮긴다.

	var beat := floori(clock)
	for foot in range(4 if quadruped else 2):
		var phase := foot
		if quadruped:
			phase = 1 if foot < 2 else 0
		var active := beat % 2 == phase
		var rate := 6.0 if quadruped else 1.0
		var start := clampf((beat - int(active)) / rate, 0.0, last)
		var finish := clampf((beat + int(active)) / rate, 0.0, last)
		var u := clock - beat
		if not quadruped:
			u = clampf((u - 0.08) / 0.84, 0.0, 1.0)
		var a := _contact(route, start, foot, quadruped, treads)
		var b := _contact(route, finish, foot, quadruped, treads)
		var target := a.lerp(b, smoothstep(0.0, 1.0, u))
		var fixed := start == finish or u <= 0.0 or u >= 1.0
		if not fixed and quadruped:
			target.y += 0.024 * sin(PI * u)
		elif not fixed:
			var top := maxf(a.y, b.y) + 0.076
			target.y = lerpf(a.y, top, smoothstep(0.0, 0.43, u))
			target.y = lerpf(target.y, b.y, smoothstep(0.57, 1.0, u))
		feet.append(target)
		planted.append(fixed)
	actor.global_position = pos
	actor.look_at(pos + forward, Vector3.UP)
	var rigs := actor.find_children("*", "Skeleton3D", true, false)
	if not rigs.is_empty():
		var rig := rigs[0] as Skeleton3D
		_adjust_body(rig, feet, quadruped)
		_pose_legs(rig, feet, quadruped, forward)
		if quadruped:
			StairCat.pose(rig, travel, last, forward)
		elif last > 0:
			_resident(rig, route, clock, travel, forward)
	return {"position": pos, "direction": forward, "feet": feet, "planted": planted}


static func _ankle(rig: Skeleton3D, i: int, cat: bool) -> int:
	var side := "L" if i % 2 == 0 else "R"
	var tip := "hand" if cat and i < 2 else "foot"
	return rig.find_bone(tip + (side if cat else "." + side))


# 지지발이 닿을 수 있는 골반 높이의 상한을 찾는다. 고양이는 앞뒤 단차만큼 등을 기울인다.
static func _adjust_body(rig: Skeleton3D, feet: PackedVector3Array, cat: bool) -> void:
	var pelvis := rig.find_bone("pelvis")
	if pelvis < 0:
		return
	var body := rig.get_bone_global_rest(pelvis)
	if cat:
		var rise := (feet[0].y + feet[1].y - feet[2].y - feet[3].y) * 0.5
		var tilt := Basis(Vector3.RIGHT, clampf(atan2(rise, 0.30), -0.5, 0.5))
		var pivot := Vector3.UP * 0.20
		body.origin = pivot + tilt * (body.origin - pivot)
		body.origin.z += 0.005 * clampf(rise / 0.10, -1.0, 1.0)
		body.basis = tilt * body.basis
	rig.set_bone_global_pose(pelvis, body)
	var drop := -0.05 if cat else 0.0
	for i in feet.size():
		var tip := _ankle(rig, i, cat)
		if tip < 0:
			continue
		var mid := rig.get_bone_parent(tip)
		if mid < 0:
			continue
		var base := rig.get_bone_parent(mid)
		if base < 0:
			continue
		var length := rig.get_bone_rest(tip).origin.length() + rig.get_bone_rest(mid).origin.length()
		var d := rig.to_local(feet[i]) + Vector3.UP * rig.get_bone_global_rest(tip).origin.y - rig.get_bone_global_pose(base).origin
		var cap := sqrt(maxf(0.0, length * length - d.x * d.x - d.z * d.z))
		drop = maxf(drop, -d.y - cap + 0.001)
		if cat:
			drop = maxf(drop, -d.y - 0.14)
	body.origin.y -= minf(drop, 0.095 if cat else 0.185)
	rig.set_bone_global_pose(pelvis, body)


# 발목까지 두 관절로 닿는 범위 안에서만 구부린다. 모르는 뼈대는 목표만 전달한다.
static func _pose_legs(rig: Skeleton3D, feet: PackedVector3Array, cat: bool, forward: Vector3) -> void:
	var inverse := rig.global_basis.inverse()
	for i in feet.size():
		var front := cat and i < 2
		var ankle := _ankle(rig, i, cat)
		if ankle < 0:
			continue
		var knee := rig.get_bone_parent(ankle)
		if knee < 0:
			continue
		var hip := rig.get_bone_parent(knee)
		if hip < 0:
			continue
		var upper := rig.get_bone_global_rest(hip)
		var lower := rig.get_bone_global_rest(knee)
		var end := rig.get_bone_global_rest(ankle)
		var a := lower.origin - upper.origin
		var b := end.origin - lower.origin
		var origin := rig.get_bone_global_pose(hip).origin
		var delta := rig.to_local(feet[i]) + Vector3.UP * end.origin.y - origin
		var axis := delta.normalized()
		var pole := inverse * (-forward if front else forward)
		var bend := pole.slide(axis).normalized()
		if cat:
			bend = pole.cross(Vector3.UP).cross(axis).normalized()
		var reach := clampf(delta.length(), absf(a.length() - b.length()) + 0.0001, a.length() + b.length() - 0.0001)
		var along := (a.length_squared() - b.length_squared() + reach * reach) / (2.0 * reach)
		var joint := axis * along + bend * sqrt(maxf(0.0, a.length_squared() - along * along))
		var shin := axis * reach - joint
		if axis.is_zero_approx() or bend.is_zero_approx():
			continue
		var up_basis := Basis(Quaternion(a.normalized(), joint.normalized())) * upper.basis
		var low_basis := Basis(Quaternion(b.normalized(), shin.normalized())) * lower.basis
		rig.set_bone_global_pose(hip, Transform3D(up_basis, origin))
		rig.set_bone_global_pose(knee, Transform3D(low_basis, origin + joint))
		rig.set_bone_global_pose(ankle, Transform3D(end.basis, origin + axis * reach))


# 관절 위치는 부모에서 이어받되 회전은 매번 기본 자세를 기준으로 계산한다.
static func _turn(rig: Skeleton3D, joint: String, pitch: float, yaw: float, roll: float = 0.0) -> void:
	var bone := rig.find_bone(joint)
	if bone < 0:
		return
	var pose := rig.get_bone_global_pose(bone)
	pose.basis = Basis.from_euler(Vector3(pitch, yaw, roll)) * rig.get_bone_global_rest(bone).basis
	rig.set_bone_global_pose(bone, pose)


# 주민 리그의 정면은 +Z다. 왼발을 내딛을 때 왼쪽 어깨를 뒤로 보내고 손목은 조금 늦춘다.
static func _resident(rig: Skeleton3D, route: PackedVector3Array, clock: float, travel: float, forward: Vector3) -> void:
	var amount := smoothstep(0.0, 0.9, minf(clock, route.size() - clock))
	var swing := -cos(PI * clock) * amount
	var follow := -cos(PI * (clock - 0.09)) * amount
	var path := _point(route, travel + 1.0) - _point(route, travel - 1.0)
	var grade := clampf(path.y / maxf(0.01, Vector2(path.x, path.z).length()), -0.5, 0.5)
	var lean := (0.066 + 0.24 * grade + 0.017 * sin(TAU * clock)) * amount
	var gaze := (0.23 - 0.31 * grade) * amount
	var look := _point(route, travel + 1.35) - _point(route, travel)
	look.y = 0.0
	var yaw := clampf(forward.signed_angle_to(look, Vector3.UP), -0.32, 0.32) * amount
	_turn(rig, "spine", lean * 0.75, 0.045 * swing)
	_turn(rig, "chest", lean, 0.11 * swing, 0.021 * swing)
	_turn(rig, "neck", lerpf(lean, gaze, 0.5), yaw * 0.6)
	_turn(rig, "head", gaze, yaw)
	for side in [".L", ".R"]:
		var sign_x := 1.0 if side == ".L" else -1.0
		var arm := 0.31 * sign_x * swing + 0.06 * amount
		var forearm := 0.36 * sign_x * follow - 0.22 * amount
		_turn(rig, "upper_arm" + side, arm, 0.08 * swing)
		_turn(rig, "forearm" + side, forearm, 0.05 * follow)
		_turn(rig, "hand" + side, forearm * 0.85, 0.05 * follow)
