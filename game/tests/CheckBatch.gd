extends SceneTree
## 마을을 돌아다니는 동안 스스로 움직이거나 숨는 물건이 묶음(Batch.gd)에 들어가지 않는지 확인한다.
## Godot --headless --fixed-fps 10 --path game --script res://tests/CheckBatch.gd
const Town := preload("res://world/Town.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var town := Town.new()
	root.add_child(town)
	if not town.has_node("Districts"):
		push_error("[batch] 전체 마을이 필요합니다")
		quit(1)
		return
	var batch := HareBatch.new()
	var watched: Array[GeometryInstance3D] = []
	var poses: Array[Transform3D] = []
	for node: GeometryInstance3D in town.find_children("*","GeometryInstance3D",true,false):
		if node.is_visible_in_tree() and not batch.moves(node,town):
			watched.append(node)
			poses.append(node.global_transform)
	var paths: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://generated/routes.json"))
	var stops: Array[Vector2] = []
	for key: String in paths:
		if paths[key] is Array and paths[key][0] is Array and paths[key][0].size()>=2:
			for i in range(0,paths[key].size(),30):
				stops.append(Vector2(paths[key][i][0],-paths[key][i][1]))
	var park: Variant = town.walker.market_park
	if park:
		park.sit(town.walker.eye)
	for stop in stops:
		var ground := town.walker.height_at(stop)
		if is_finite(ground):
			town.walker.foot_y = ground
			town.walker.eye = Vector3(stop.x,ground+town.walker.EYE,stop.y)
		for i in 24:
			await physics_frame
	var moved := {}
	for i in watched.size():
		var node := watched[i]
		if not is_instance_valid(node) or not node.is_visible_in_tree() or not node.global_transform.is_equal_approx(poses[i]):
			var owner_node: Node = node if is_instance_valid(node) else null
			while owner_node and not owner_node.get_script():
				owner_node = owner_node.get_parent()
			moved[(owner_node.get_script() as Script).resource_path if owner_node else "사라진 물건"] = true
	batch.free()
	for path: String in moved:
		push_error("[batch] 움직이는 물건이 묶음에 들어감: "+path)
	print("[batch] %d곳을 돌며 %d개를 확인, 움직인 파일 %d" % [stops.size(),watched.size(),moved.size()])
	quit(1 if moved else 0)
