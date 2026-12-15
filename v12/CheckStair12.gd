extends SceneTree
## 실행: Godot --headless --path v12 --script res://CheckStair12.gd
## 실제 생성한 집의 벽·창턱·처마와 계단 전체 폭(옆벽 포함)을 대조한다.
const Alley := preload("res://Alley.gd")
const UpperGarden := preload("res://UpperGarden12.gd")
const StairPath := preload("res://StairPath12.gd")
var failed := false
var min_width := INF
var min_tread := INF
var overlaps := 0

func _initialize() -> void:
	call_deferred("check")

func require(ok: bool, description: String) -> void:
	if not ok:
		push_error("[town10] " + description)
		failed = true

func footprint(box: AABB,pose: Transform3D) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(8):
		var p := pose*box.get_endpoint(i)
		points.append(Vector2(p.x,-p.z))
	var hull := Geometry2D.convex_hull(points)
	hull.resize(hull.size()-1)
	return hull

func check() -> void:
	var scene := Alley.new()
	root.add_child(scene)
	var path := scene.stair_path
	var count := path.center.size()-1
	require(count == 10 and scene.rail.size() == count+1,"단수와 난간 꼭짓점 수")
	if failed:
		quit(1)
		return
	# 단면 사이에 뒤집힌 삼각형이 있으면 아래 포장이 위로 튀어나온다.
	for i in range(scene.stair_start):
		var a := scene.lane_edge(i,-1.)
		var b := scene.lane_edge(i,1.)
		var c := scene.lane_edge(i+1,1.)
		var d := scene.lane_edge(i+1,-1.)
		require((b-a).cross(c-a).y>.01 and (c-a).cross(d-a).y>.01,"진입로 포장 접힘 %d" % i)
	var sections: Array[PackedVector2Array] = []
	for j in range(count+1):
		var across := path.inner[j].direction_to(path.outer[j])
		sections.append(PackedVector2Array([path.inner[j]-across*StairPath.CURB_HALF, path.outer[j]+across*StairPath.CURB_HALF]))
		var step := scene.line[scene.stair_start+j]
		var anchor := scene.at_height(path.outer[j],step.y+0.87)
		require(anchor.distance_to(scene.rail[j]) < 0.001, "난간 이탈 %d" % j)
		min_width = minf(min_width,path.inner[j].distance_to(path.outer[j])-2*StairPath.CURB_HALF)
	var treads: Array[PackedVector2Array] = []
	for i in range(count):
		var face := PackedVector2Array([sections[i][0],sections[i][1],sections[i+1][1],sections[i+1][0]])
		require(Geometry2D.triangulate_polygon(face).size() == 6,"꼬인 디딤판 %d" % (i+1))
		for prev: PackedVector2Array in treads:
			require(Geometry2D.intersect_polygons(face,prev).is_empty(),"단끼리 겹침 %d" % (i+1))
		treads.append(face)
		var inside := path.inner[i].move_toward(path.outer[i],0.25)
		var ahead := path.inner[i+1].move_toward(path.outer[i+1],0.25)
		min_tread = minf(min_tread,inside.distance_to(ahead))
	require(min_tread >= 0.24 and min_width >= 1.5, "걷는 폭 또는 디딤 깊이가 부족함")
	var platform := PackedVector2Array()
	for point: Vector3 in scene.landing:
		platform.append(Vector2(point.x,-point.z))
	treads.append(platform)
	var obstacles := get_nodes_in_group("house_geometry")+get_nodes_in_group("garden_stone")
	require(obstacles.size() > 0, "검사할 집과 석축이 없음")
	var boxes: Array[AABB] = []
	var poses: Array[Transform3D] = []
	for part: MeshInstance3D in obstacles:
		boxes.append(part.get_aabb())
		poses.append(part.global_transform)
	# 합쳐 그리는 돌도 각 부재의 방향과 실제 치수로 검사한다.
	var garden := get_first_node_in_group("upper_masonry") as UpperGarden
	require(garden!=null and not garden.placements.is_empty(),"윗집 석축 누락")
	if garden==null:
		quit(1)
		return
	var checked := 0
	for child in garden.get_children():
		if not child is MultiMeshInstance3D:
			continue
		var group := child as MultiMeshInstance3D
		for k in range(group.multimesh.instance_count):
			var pose := garden.placements[checked]
			if DisplayServer.get_name()!="headless":
				require(pose.is_equal_approx(group.multimesh.get_instance_transform(k)),"윗집 배치와 화면 좌표 불일치")
			boxes.append(group.multimesh.mesh.get_aabb())
			poses.append(group.global_transform*pose)
			checked += 1
	require(checked==garden.placements.size(),"윗집 검사 개수 불일치")
	print("[town12] 윗집 옹벽과 화단 부재 %d개 검사" % checked)
	for k in range(boxes.size()):
		var bounds := poses[k]*boxes[k]
		if bounds.position.y > scene.line[-1].y+2.05:
			continue
		var hull := footprint(boxes[k],poses[k])
		for i in range(treads.size()):
			var top := scene.line[scene.stair_start+i].y
			if bounds.position.y > top+2.05 or bounds.end.y < 4.12:
				continue
			if not Geometry2D.intersect_polygons(treads[i],hull).is_empty():
				overlaps += 1
				push_error("[town10] %d단과 구조물 겹침 %s" % [i+1,poses[k].origin])
	print("[town10] %d단 및 층계참, 구조물과 겹침 %d, 최소 유효 폭 %.3f m, 안쪽 25cm 선 최소 디딤 %.3f m" % [count,overlaps,min_width,min_tread])
	quit(1 if failed or overlaps else 0)
