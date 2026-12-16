class_name HareStructure extends Node3D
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

func finish_tubes(tubes: Dictionary,segments:=12) -> void:
	for tint: String in tubes:
		var pipe := CylinderMesh.new()
		pipe.radial_segments = segments
		pipe.rings = 1
		pipe.top_radius = 1.
		pipe.bottom_radius = 1.
		pipe.height = 1.
		pipe.material = part_material(tint)
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = pipe
		batch.instance_count = tubes[tint].size()
		for i in range(batch.instance_count):
			batch.set_instance_transform(i,tubes[tint][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		add_child(node)

func tube(tubes: Dictionary,at: Vector3,r: float,h: float,tint: String,roll:=0.,pitch:=0.) -> void:
	if not tubes.has(tint):
		tubes[tint] = []
	var axes := Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,pitch)
	tubes[tint].append(Transform3D(axes*Basis.from_scale(Vector3(r,h,r)),at))
