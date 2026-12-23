extends SceneTree
## 한 자리에서 보이는 벽과 바닥의 자리를 적는다. HareMarks 로 자국을 놓을 자리를 찾을 때 쓴다. --headless 로 돈다.
## --at x,z,눈높이,방위 --fov 90 --grid 24 --far 14
## 줄마다: 화면 가로·세로(0~1), 거리, 맞은 점, 벽이 바라보는 쪽, 물건 이름
func _initialize() -> void:
	call_deferred("run")

func option(flag: String,fallback: String) -> String:
	var args := OS.get_cmdline_user_args()
	var i := args.find(flag)
	return args[i+1] if i>=0 and i+1<args.size() else fallback

func run() -> void:
	var town: Node3D = load("res://world/Town.gd").new()
	root.add_child(town)
	var at := option("--at","345.7,-180.9,1.8,45").split_floats(",")
	var far := float(option("--far","14"))
	var eye := Vector3(at[0],town.walker.height_at(Vector2(at[0],at[1]))+at[2],at[1])
	print("[walls] 눈 ",eye)
	var body := StaticBody3D.new()
	body.collision_layer = 1<<19
	root.add_child(body)
	var names := {}
	var near := AABB(eye,Vector3.ZERO).grow(far)
	for node: MeshInstance3D in town.find_children("*","MeshInstance3D",true,false):
		if not node.mesh or not node.is_visible_in_tree() or not near.intersects(node.global_transform*node.get_aabb()):
			continue
		if node.layers&HareCover.SCREEN:
			continue
		var faces := node.mesh.get_faces()
		var kept := PackedVector3Array()
		for i in range(0,faces.size(),3):
			var tri := [node.global_transform*faces[i],node.global_transform*faces[i+1],node.global_transform*faces[i+2]]
			var box := AABB(tri[0],Vector3.ZERO).expand(tri[1]).expand(tri[2])
			if near.intersects(box.grow(.001)):
				kept.append_array(PackedVector3Array(tri))
		if kept.is_empty():
			continue
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(kept)
		var owner_id := body.create_shape_owner(body)
		body.shape_owner_add_shape(owner_id,shape)
		names[body.shape_owner_get_shape_index(owner_id,0)] = str(node.get_parent().name)+"/"+str(node.name)
	await physics_frame
	await physics_frame
	var grid := int(option("--grid","24"))
	var wide := tan(deg_to_rad(float(option("--fov","90")))*.5)
	var turn := Basis(Vector3.UP,-deg_to_rad(at[3]))
	var space := body.get_world_3d().direct_space_state
	for r in grid:
		for c in grid:
			var u := (c+.5)/grid
			var v := (r+.5)/grid
			var way := turn*Vector3((u*2.-1.)*wide,(1.-v*2.)*wide,-1.).normalized()
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,eye+way*far,1<<19))
			if hit:
				var n: Vector3 = hit.normal
				if n.dot(way)>0.:
					n = -n
				print("[walls] %.2f %.2f %.2fm (%.2f,%.2f,%.2f) (%.2f,%.2f,%.2f) %s" % [u,v,eye.distance_to(hit.position),hit.position.x,hit.position.y,hit.position.z,n.x,n.y,n.z,names.get(hit.shape,"?")])
	quit()
