class_name Structure12 extends Node3D
## 색이 같은 구조재는 한 번에 그린다.
var pieces: Dictionary = {}

func part_material(tint: String) -> Material:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.roughness = 0.78
	return mat

func finish_parts() -> void:
	for tint: String in pieces:
		var transforms: Array = pieces[tint]
		var mat := part_material(tint)
		var mesh := BoxMesh.new()
		mesh.material = mat
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = mesh
		batch.instance_count = transforms.size()
		for i in range(transforms.size()):
			batch.set_instance_transform(i,transforms[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		add_child(node)
	pieces.clear()

func piece(p: Vector3, extent: Vector3, tint: String, axes := Basis.IDENTITY) -> void:
	if not pieces.has(tint):
		pieces[tint] = []
	pieces[tint].append(Transform3D(axes*Basis.from_scale(extent),p))

func span(a: Vector3,b: Vector3,w: float,h: float,tint: String) -> void:
	piece((a+b)/2,Vector3(w,h,a.distance_to(b)+0.006),tint,Basis.looking_at(b-a))
