class_name HareRoundShrub
## 둥글게 깎은 정원수. 짙은 속 덩어리 위에 잔잎을 촘촘히 붙인다. 원점은 밑동.
static func build(parent: Node3D,spots: Array,seed: int,low := "24381b",high := "56753a",leaf_size := 1.) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3 in [Vector3(-.5,0,0),Vector3(0,.12,-.26),Vector3(0,.12,.26),Vector3(.5,0,0),Vector3(0,.12,.26),Vector3(0,.12,-.26)]:
		tool.set_normal(Vector3.UP)
		tool.add_vertex(p)
	var leaf := tool.commit()
	var places: Array[Transform3D] = []
	var tints: Array[Color] = []
	var core := StandardMaterial3D.new()
	core.albedo_color = Color(low).darkened(.35) if leaf_size<1.5 else Color(low).lerp(Color(high),.22)
	core.roughness = 1.
	# 이웃한 덩어리 속에 묻힌 잎은 심지 않는다.
	var balls := []
	for spot: Array in spots:
		for ball: Array in spot[1]:
			balls.append([spot[0]+Vector3(ball[2],ball[1],ball[3]),ball[0]])
	for spot: Array in spots:
		var foot: Vector3 = spot[0]
		# 공을 두세 개 쌓은 윤곽: 반지름, 높이
		for ball: Array in spot[1]:
			var r: float = ball[0]
			var heart := foot+Vector3(ball[2],ball[1],ball[3])
			var inside := MeshInstance3D.new()
			var orb := SphereMesh.new()
			orb.radius = r*.90
			orb.height = r*1.80
			orb.radial_segments = 14
			orb.rings = 8
			inside.mesh = orb
			inside.material_override = core
			inside.position = heart
			inside.visibility_range_end = 74.
			parent.add_child(inside)
			var beside := balls.filter(func(b: Array) -> bool: return b[0]!=heart and heart.distance_to(b[0])<r+b[1])
			for i in int(1500.*r*r/(.16*leaf_size)):
				var y := dice.randf_range(-1.,1.)
				var t := dice.randf()*TAU
				var out := Vector3(cos(t)*sqrt(1.-y*y),y,sin(t)*sqrt(1.-y*y))
				var at := heart+out*r*dice.randf_range(.88,1.04)*(1.+.05*sin(t*5.+y*7.))
				if at.y<foot.y or beside.any(func(b: Array) -> bool: return at.distance_to(b[0])<.84*b[1]):
					continue
				# 잎면이 대체로 바깥을 보게 눕혀야 햇빛을 고르게 받는다.
				var face := (out+Vector3(dice.randf_range(-1.,1.),dice.randf_range(-.5,1.),dice.randf_range(-1.,1.))*.62).normalized()
				var way := face.cross(Vector3(dice.randf_range(-1.,1.),dice.randf_range(-1.,1.),dice.randf_range(-1.,1.))).normalized()
				if way.length()<.5:
					continue
				var size := dice.randf_range(.035,.062)*leaf_size
				places.append(Transform3D(Basis(way,face,way.cross(face))*size,at))
				tints.append(Color(low).lerp(Color(high),clampf(.35+.4*y+dice.randf_range(-.3,.35),0.,1.)))
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = leaf
	batch.instance_count = places.size()
	for i in places.size():
		batch.set_instance_transform(i,places[i])
		batch.set_instance_color(i,tints[i])
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .95
	mat.metallic_specular = .12
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = mat
	parent.add_child(node)
