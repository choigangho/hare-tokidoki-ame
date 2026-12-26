extends SceneTree
## Godot --headless --path game --script res://tests/CheckStairActors.gd
const StairPath := preload("res://world/roads/StairPath.gd")
const Route := preload("res://world/actors/StairRoute.gd")
const Motion := preload("res://world/actors/StairMotion.gd")

# Alley.make_lane과 같은 지도와 경계로 계단을 만들고 코와 챌판을 제외한 윗면을 읽는다.
static func alley_steps() -> Array[PackedVector3Array]:
	var town: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/map/world_v11.json"))
	var walls: Array[PackedVector2Array] = []
	for house: Dictionary in town.houses:
		if house.id in ["B2385", "B2386", "B2388", "B2390", "B2392"]:
			var outline := PackedVector2Array()
			for pt: Array in house.poly:
				outline.append(Vector2(pt[0], pt[1]))
			outline.resize(outline.size() - 1)
			walls.append(outline)
	var result: Array[PackedVector3Array] = []
	for lane: Dictionary in town.lanes:
		if lane.id != "LN144":
			continue
		var stair: Dictionary = lane.segs.back()
		var count := int(stair.steps)
		var last: int = lane.pts.size() - 1
		var start := roundi(float(stair.t[0]) / float(lane.len) * last)
		var samples := PackedVector2Array()
		for j in count + 1:
			var f := float(j) * (last - start) / count
			var idx := start + floori(f)
			var a: Array = lane.pts[idx]
			var b: Array = lane.pts[mini(idx + 1, last)]
			samples.append(Vector2(a[0], a[1]).lerp(Vector2(b[0], b[1]), f - floorf(f)))
		var path := StairPath.new()
		var approach: Array = lane.pts[start - 1]
		path.solve(samples, Vector2(approach[0], approach[1]), stair.w, walls)
		for j in count:
			var y := float(stair.z[0]) + (j + 1) * float(stair.rise)
			var corners := PackedVector3Array()
			for p: Vector2 in [path.inner[j], path.outer[j], path.inner[j + 1], path.outer[j + 1]]:
				corners.append(Vector3(p.x, y, -p.y))
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			StairPath.step_faces(st, corners[0], corners[1], corners[2], corners[3], stair.rise, j == count - 1)
			var vertices: PackedVector3Array = st.commit_to_arrays()[Mesh.ARRAY_VERTEX]
			var top := PackedVector3Array()
			for v in vertices:
				if is_equal_approx(v.y, y) and not top.has(v):
					top.append(v)
			if top.size() != 4:
				return []
			result.append(PackedVector3Array([top[0], top[1], top[3], top[2]]))
		break
	return result

# 17단부터 펼쳐지는 부채꼴 중 왼쪽 윗길로 이어지는 면을 따른다.
static func north_steps() -> Array[PackedVector3Array]:
	var path := "res://world/districts/east/NorthSteps.json"
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var result: Array[PackedVector3Array] = []
	for step: Dictionary in plan.steps:
		if step.level != result.size() + 1:
			continue # 22단 오른쪽은 체육관 쪽 비탈로 갈라진다.
		var y: float = plan.low + plan.rise * step.level
		var top := PackedVector3Array()
		for p: Array in [step.front[0], step.front[1], step.back[1], step.back[0]]:
			top.append(Vector3(p[0], y, -p[1]))
		result.append(top)
	return result

static func on_tread(point: Vector3, treads: Array[PackedVector3Array]) -> bool:
	for tread in treads:
		if absf(tread[0].y - point.y) > .001:
			continue
		var polygon := PackedVector2Array()
		for p in tread:
			polygon.append(Vector2(p.x, p.z))
		if Geometry2D.is_point_in_polygon(Vector2(point.x, point.z), polygon):
			return true
	return false

static func simulate(actor: Node3D, treads: Array[PackedVector3Array], quadruped: bool) -> String:
	var route := Route.plan(treads)
	if treads.size() < 2 or route.size() < treads.size():
		return "경로 누락"
	for point in route:
		if not on_tread(point, treads):
			return "경로 이탈 " + str(point)
	if not on_tread(route[0], [treads[0]]) or not on_tread(route[-1], [treads[-1]]):
		return "디딤판 순서 불일치"
	var previous := PackedVector3Array()
	var fixed: Array = []
	var samples := (route.size() - 1) * 12
	var count := 4 if quadruped else 2
	for frame in samples + 1:
		var state := Motion.apply(actor, route, float(frame) / samples, quadruped, treads)
		if not state.has_all(["feet", "planted", "position", "direction"]):
			return "동작 정보 누락"
		var feet: PackedVector3Array = state.feet
		var planted: Array = state.planted
		var direction: Vector3 = state.direction
		if not actor.global_position.is_finite() or not actor.global_position.is_equal_approx(state.position):
			return "배우 위치 불일치"
		if not direction.is_normalized() or absf(direction.y) > .001:
			return "진행 방향 오류"
		if feet.size() != count or planted.size() != count or not planted.has(true):
			return "지지 발 누락"
		for j in count:
			if not feet[j].is_finite() or (planted[j] and not on_tread(feet[j], treads)):
				return "발 이탈 %d/%d %s" % [frame, j, feet[j]]
			if frame > 0 and planted[j] and fixed[j] and feet[j].distance_to(previous[j]) > .001:
				return "지지 발 미끄러짐 %d/%d" % [frame, j]
		previous = feet
		fixed = planted
		if frame == 0 or frame == samples:
			if not actor.global_position.is_equal_approx(route[0 if frame == 0 else -1]):
				return "시작 또는 끝 위치 불일치"
	return ""

# 월드 이동만으로 통과하지 않도록 뼈대 내부 좌표에서 네 발의 변화를 각각 검사한다.
static func check_legs(actor: Node3D, route: PackedVector3Array, treads: Array[PackedVector3Array]) -> bool:
	var rigs := actor.find_children("*", "Skeleton3D", true, false)
	if rigs.is_empty():
		return false
	var rig := rigs[0] as Skeleton3D
	var start := {}
	var moved := {}
	var previous: Array[Quaternion] = []
	previous.resize(rig.get_bone_count())
	var head := rig.find_bone("head")
	var tail := rig.find_bone("tail8")
	if head < 0 or tail < 0:
		return false
	var peak := 0.0
	for j in 601:
		Motion.apply(actor, route, j / 600.0, true, treads)
		for index in rig.get_bone_count():
			var rotation := rig.get_bone_pose_rotation(index)
			if not rotation.is_finite():
				return false
			if index == head or index == tail:
				if j == 0:
					start[index] = rotation
				elif rotation.angle_to(start[index]) > .01:
					moved[index] = true
			if j > 0:
				var angle := previous[index].angle_to(rotation)
				peak = maxf(peak, angle)
				if angle > PI * .5:
					push_error("[town] 고양이 %s %d/600 급회전 %.1f도" % [rig.get_bone_name(index), j, rad_to_deg(angle)])
					return false
			previous[index] = rotation
		for tip: String in ["handL", "handR", "footL", "footR"]:
			var bone := rig.find_bone(tip)
			if bone < 0:
				return false
			var ankle := rig.get_bone_global_pose(bone)
			if not ankle.is_finite():
				return false
			if j == 0:
				start[tip] = ankle.origin
			elif ankle.origin.distance_to(start[tip]) > .001:
				moved[tip] = true
	print("[town] 삼색고양이 %d점 %s 601시점 최대 회전 %.1f도" % [route.size(), "상행" if route[-1].y > route[0].y else "하행", rad_to_deg(peak)])
	return moved.size() == 6

func _initialize() -> void:
	check.call_deferred()

func check() -> void:
	var curved := north_steps()
	if curved.size() != 24:
		push_error("[town] 북쪽 계단 24단 누락")
		quit(1)
		return
	var actual := alley_steps()
	if actual.size() != 10:
		push_error("[town] LN144 디딤판 생성 실패")
		quit(1)
		return
	# 북쪽 계단 규격을 회전·이동해서 축 정렬과 원점에 의존하지 않는지 확인한다.
	var north: Array[PackedVector3Array] = []
	var pose := Transform3D(Basis(Vector3.UP, .71), Vector3(-8, 1, 14))
	for i in 24:
		var a := Vector3(-.65, .158 * i, -.35 * i)
		var b := a + Vector3.RIGHT * 1.3
		north.append(pose * PackedVector3Array([a, b, b + Vector3.FORWARD * .35, a + Vector3.FORWARD * .35]))
	var landing: Array[PackedVector3Array] = []
	var z := 0.0
	for y: float in [0.0, .12, .31, .46, .69]:
		var a := Vector3(-.65, y, z)
		var b := a + Vector3.RIGHT * 1.3
		var run := Vector3.FORWARD * (3.0 if landing.size() == 2 else .35)
		landing.append(PackedVector3Array([a, b, b + run, a + run]))
		z += run.z
	for steps: Array[PackedVector3Array] in [actual, north, landing, curved]:
		for reverse in 2:
			if reverse:
				steps.reverse()
			if steps.size() == landing.size():
				var points := Route.plan(steps)
				for j in range(1, points.size()):
					if points[j].distance_to(points[j - 1]) > .501:
						push_error("[town] 긴 참 보폭 초과")
						quit(1)
						return
			for kind: String in ["주민", "고양이"]:
				var actor := Node3D.new()
				root.add_child(actor)
				var error := simulate(actor, steps, kind == "고양이")
				actor.free()
				if error != "":
					push_error("[town] %d단 %s 역순 %d %s" % [steps.size(), kind, reverse, error])
					quit(1)
					return
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file("res://assets/animals/cat_calico.glb", state) != OK:
		push_error("[town] 삼색고양이 모델 읽기 실패")
		quit(1)
		return
	var cat := doc.generate_scene(state) as Node3D
	root.add_child(cat)
	var valid := Route.plan(landing).size() > landing.size()
	for steps: Array[PackedVector3Array] in [actual, north, landing, curved]:
		var route := Route.plan(steps)
		valid = check_legs(cat, route, steps) and valid
		route.reverse()
		steps.reverse()
		valid = check_legs(cat, route, steps) and valid
	cat.free()
	if not valid:
		push_error("[town] 긴 참 경로 또는 삼색고양이 다리 움직임 오류")
		quit(1)
		return
	var edge := north[1].duplicate()
	for j in edge.size():
		edge[j].y = north[0][0].y + .30
	if Route.plan([north[0], edge]).is_empty():
		push_error("[town] 허용 단차 30cm 거부")
		quit(1)
		return
	for j in edge.size():
		edge[j].y += .001
	var flat := PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.RIGHT * 2])
	for invalid: Array in [[north[0], edge], [edge, north[0]], [flat]]:
		if not Route.plan(invalid).is_empty():
			push_error("[town] 30cm 초과 또는 면적 없는 단 허용")
			quit(1)
			return
	print("[town] LN144 10단·북쪽 실제·합성 24단·불규칙 단차와 3m 참 주민·고양이 상하행 및 삼색고양이 네 발·머리·꼬리 통과")
	quit(0)
