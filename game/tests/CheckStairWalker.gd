extends SceneTree
## Godot --headless --path game --script res://tests/CheckStairWalker.gd
const Stairs := preload("res://tests/CheckStairActors.gd")
const Alley := preload("res://world/Alley.gd")
const Walker := preload("res://world/actors/StairWalker.gd")
var arrivals := 0
var contacts := 0


func _initialize() -> void:
	check.call_deferred()


func check() -> void:
	var alley := Alley.new()
	root.add_child(alley)
	var flight := alley.get_node("BendSteps") as MeshInstance3D
	# 실제 윗면과 챌판으로 검사 전용 충돌체를 만든다. 본편에는 추가하지 않는다.
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = flight.mesh.create_trimesh_shape()
	floor_body.add_child(shape)
	flight.add_child(floor_body)
	var actor := Node3D.new()
	root.add_child(actor)
	var walker := Walker.new()
	actor.add_child(walker)
	walker.arrived.connect(func() -> void: arrivals += 1)
	await physics_frame
	await physics_frame
	if not restart_ok(walker, flight):
		push_error("[town] LN144 잘못된 입력 또는 중단 후 재시작 처리 실패")
		quit(1)
		return
	var north := Stairs.north_steps()
	var original := north.duplicate(true)
	for cat in [false, true]:
		for down in [false, true]:
			var reason := traverse(walker, flight, floor_body, down, cat)
			if not reason.is_empty():
				push_error("[town] LN144 하행 %s 네발 %s %s" % [down, cat, reason])
				quit(1)
				return
			if not traverse_north(walker, north, down, cat) or north != original:
				push_error("[town] 북쪽 24단 하행 %s 네발 %s 경로·도착·입력 순서 확인 실패" % [down, cat])
				quit(1)
				return
	print("[town] LN144 10단·북쪽 24단 왕복 도착 %d회, LN144 충돌면 접지 %d회 확인" % [arrivals, contacts])
	quit()


func restart_ok(walker: Walker, flight: MeshInstance3D) -> bool:
	if walker.start(null, 1.0) or walker.start(flight, 0.0) or walker.start(flight, NAN):
		return false
	if not walker.start(flight, 2.0):
		return false
	walker._physics_process(0.5)
	var start := walker.route[0]
	var end := walker.route[-1]
	# 같은 계단을 수직으로 늘려 허용 단차를 넘기고 기존 경로 보존을 확인한다.
	var steep := MeshInstance3D.new()
	steep.mesh = flight.mesh
	steep.scale.y = 2.0
	root.add_child(steep)
	var accepted := walker.start(steep, 1.0)
	steep.free()
	if accepted or walker.progress != 0.25 or walker.route[0] != start or not walker.is_physics_processing():
		return false
	walker.stop()
	walker.resume()
	if walker.is_physics_processing() or not walker.route.is_empty() or arrivals != 0:
		return false
	if not walker.start(flight, 2.0, true) or walker.progress != 0.0 or walker.route[0] != end:
		return false
	walker.stop()
	return true


func traverse(walker: Walker, flight: MeshInstance3D, floor_body: StaticBody3D, down: bool, cat: bool) -> String:
	var before := arrivals
	if not walker.start(flight, 4.0, down, cat) or walker.route.size() != 10:
		return "경로 생성 실패"
	if (walker.route[0].y > walker.route[-1].y) != down:
		return "방향 불일치"
	var space := flight.get_world_3d().direct_space_state
	var actor := walker.get_parent() as Node3D
	for i in 241:
		if i == 120:
			var here := actor.global_transform
			walker.pause()
			walker._physics_process(1.0)
			if actor.global_transform != here or not is_equal_approx(walker.progress, 0.5):
				return "멈춤 위치 불일치"
			walker.resume()
		var points: PackedVector3Array = walker.pose.feet
		for j in points.size():
			if not walker.pose.planted[j]:
				continue
			var point := points[j]
			var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP*.05, point - Vector3.UP*.05)
			var hit := space.intersect_ray(ray)
			if hit.get("collider") != floor_body or point.distance_to(hit.position) > .001:
				return "지지발과 실제 단 높이 불일치 %d/%d" % [i, j]
			contacts += 1
		walker._physics_process(1.0 / 60.0)
	walker.resume()
	walker._physics_process(1.0)
	if arrivals != before+1 or walker.is_physics_processing() or not actor.global_position.is_equal_approx(walker.route[-1]):
		return "도착 처리 실패"
	return ""


func traverse_north(walker: Walker, north: Array[PackedVector3Array], down: bool, cat: bool) -> bool:
	var before := arrivals
	if north.size() != 24 or not walker.start_treads(north, 8.0, down, cat):
		return false
	var actor := walker.get_parent() as Node3D
	if not Stairs.on_tread(actor.global_position, [north[-1 if down else 0]]):
		return false
	for i in 480:
		walker._physics_process(1.0 / 60.0)
		var feet: PackedVector3Array = walker.pose.feet
		for j in feet.size():
			if walker.pose.planted[j] and not Stairs.on_tread(feet[j], north):
				return false
	return arrivals == before+1 and Stairs.on_tread(actor.global_position, [north[0 if down else -1]])
