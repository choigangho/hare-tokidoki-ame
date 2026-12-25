extends SceneTree
## 먼 모형을 내려놓고 불러오는 것(world/Stream.gd)과 느려지면 그리는 크기를 줄이는 것(world/Steady.gd)을 검사한다. 마을은 켜지 않는다.
## 지킬 것: 그리는 거리 안의 모형은 늘 올라와 있고, 되돌아온 모형과 재질은 처음과 똑같다.
var bad := 0
var world := Node3D.new()
var eye := Camera3D.new()
var paints: Dictionary = {}
var shapes: Dictionary = {}

func _initialize() -> void:
	call_deferred("run")

func expect(right: bool,text: String) -> void:
	if not right:
		bad += 1
		push_error("[stream] "+text)

# 넷에 하나는 디스크에 적지 않는 작은 모형
func ball(rough: float) -> ArrayMesh:
	var sphere := SphereMesh.new()
	var small := int(rough*100.)%4==0
	sphere.radial_segments = 6 if small else 40
	sphere.rings = 3 if small else 24
	var mesh := ArrayMesh.new()
	for i in 2:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,sphere.get_mesh_arrays())
		var paint := StandardMaterial3D.new()
		paint.roughness = rough
		mesh.surface_set_material(i,paint)
	return mesh

func shape_of(node: GeometryInstance3D) -> ArrayMesh:
	if node is MeshInstance3D:
		return node.mesh
	return node.multimesh.mesh if node.multimesh and node.multimesh.instance_count else null

func print_of(node: GeometryInstance3D) -> Array:
	var mesh := shape_of(node)
	var out := [mesh.get_aabb(),mesh.get_surface_count()]
	for i in mesh.get_surface_count():
		out.append([mesh.surface_get_format(i),mesh.surface_get_arrays(i),mesh.surface_get_material(i),
			node.get_surface_override_material(i) if node is MeshInstance3D else [node.multimesh.buffer,node.multimesh.visible_instance_count]])
	return out

func compare(nodes: Array,stage: String) -> void:
	for node: GeometryInstance3D in nodes:
		var away := eye.global_position.distance_to(node.global_transform*shapes[node][0].get_center())
		if away<node.visibility_range_end:
			expect(shape_of(node)!=null,"%s: 보일 거리(%.0f m)인데 모형이 없다" % [stage,away])

# 몇 초 동안 한 장에 이만큼 걸렸을 때 몇 번 바뀌는지
func feed(steady: HareSteady,ms: float,seconds: float) -> int:
	var turns := 0
	for i in int(seconds*30.):
		turns += int(steady.weigh(ms,1./30.))
	return turns

func check_steady() -> void:
	var steady := HareSteady.new()
	expect(feed(steady,22.,10.)==0,"가벼운데 크기를 바꿨다")
	steady.weigh(300.,1./30.)
	expect(feed(steady,22.,2.)==0,"한 장 튄 것에 크기를 바꿨다")
	expect(feed(steady,40.,1.5)==1 and steady.step==1,"느린데 줄이지 않았다")
	expect(feed(steady,31.,20.)==0,"올리면 다시 느려질 자리에서 크기가 오르내린다")
	expect(feed(steady,15.,6.)==1 and steady.step==0,"한가해졌는데 되돌리지 않았다")
	feed(steady,60.,10.)
	expect(steady.step==HareSteady.STEPS.size()-1,"끝 단계를 넘거나 못 미친다")
	steady.free()

func run() -> void:
	check_steady()
	root.add_child(world)
	world.add_child(eye)
	var nodes: Array = []
	for i in 60:
		var node: GeometryInstance3D
		if i%3==0:
			var group := MultiMesh.new()
			group.transform_format = MultiMesh.TRANSFORM_3D
			group.mesh = ball(i*.01)
			group.use_colors = i%2==0
			group.instance_count = 1+i%4*7
			for k in group.instance_count:
				group.set_instance_transform(k,Transform3D(Basis.IDENTITY,Vector3(0,0,k*.3)))
				if group.use_colors:
					group.set_instance_color(k,Color(k*.04,.5,1.))
			group.visible_instance_count = 5 if i%4==1 else -1
			node = MultiMeshInstance3D.new()
			node.multimesh = group
		else:
			node = MeshInstance3D.new()
			node.mesh = ball(i*.01)
			if i%3==1:
				node.set_surface_override_material(1,StandardMaterial3D.new())
		node.position = Vector3(i*8.,0,3)
		node.visibility_range_end = 25.
		world.add_child(node)
		shapes[node] = print_of(node)
		nodes.append(node)
	# 끝 거리가 없는 것은 늘 보이므로 건드리지 않는다.
	var hill := MeshInstance3D.new()
	hill.mesh = ball(1.)
	hill.position = Vector3(400,0,0)
	world.add_child(hill)
	await process_frame
	var stream := HareStream.new()
	world.add_child(stream)
	stream.fold(world,eye)
	expect(stream.pieces.size()==nodes.size(),"맡은 모형이 %d개 (기대 %d개)" % [stream.pieces.size(),nodes.size()])
	stream.open()
	if not stream.settled:
		await stream.opened
	compare(nodes,"켠 뒤")
	var up := stream.pieces.filter(func(piece: HareStream.Piece) -> bool: return piece.state==0).size()
	expect(up<nodes.size()/3,"켠 뒤 %d개나 올라와 있다" % up)
	expect(hill.mesh!=null,"늘 보이는 것을 내려놓았다")
	# 1초에 5 m 로 걷는다.
	for i in 1200:
		eye.position.x += 5./60.
		await process_frame
		compare(nodes,"걷는 동안")
		if bad>5:
			break
		OS.delay_msec(4)
	expect(stream.late==0,"보일 거리에 든 뒤에야 불러온 모형 %d개" % stream.late)
	expect(stream.loads>5,"걸었는데 불러온 모형이 없다")
	eye.position.x = 440.
	await process_frame
	await process_frame
	compare(nodes,"건너뛴 뒤")
	stream.leave()
	for node: GeometryInstance3D in nodes:
		if shape_of(node)==null:
			expect(false,"그만둔 뒤 모형이 없다")
			continue
		expect(print_of(node)==shapes[node],"되돌아온 모형이 처음과 다르다")
	await process_frame
	expect(DirAccess.get_files_at(HareStream.FOLDER).is_empty(),"쓰고 난 파일이 남았다")
	print("[stream] 검사 ","실패 %d" % bad if bad else "통과",", 불러온 수 ",stream.loads if is_instance_valid(stream) else "-")
	quit(1 if bad else 0)
