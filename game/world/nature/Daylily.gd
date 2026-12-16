extends "res://world/buildings/Border.gd"
## 능선 아래 돌단 가장자리의 원추리. 잎과 꽃대가 뿌리에서 갈라져 같은 바람을 받는다.
const ROOTS := [
	Vector3(74.10,40.53,-105.30),Vector3(74.40,40.53,-105.23),Vector3(74.54,40.71,-105.65),
	Vector3(74.94,40.66,-105.48),Vector3(75.24,40.57,-105.39),Vector3(75.40,40.75,-105.85),
	Vector3(75.64,40.42,-105.10),Vector3(76.14,40.42,-105.16),Vector3(77.40,40.57,-105.62),
	Vector3(77.72,40.64,-105.75),Vector3(78.06,40.46,-105.42),Vector3(78.34,40.61,-105.69),
	Vector3(74.68,40.89,-106.32),Vector3(75.16,41.,-106.76),Vector3(75.41,41.08,-107.22),
	Vector3(75.19,41.06,-107.61),Vector3(75.60,41.15,-107.79)]

func blossom(at: Vector3,axis: Vector3) -> void:
	var throat := Color("ffca47")
	var tip := Color("ff8336")
	for i in 6:
		var out := axis.cross(Vector3.UP).normalized().rotated(axis,i*PI/3.)
		var edge := out.cross(axis)*(.019 if i%2 else .014)
		var mid := at+axis*.061+out*.041
		var end := at+axis*.044+out*.083
		for side: float in [-1.,1.]:
			var lip := mid+side*edge-axis*.009
			face(at,mid,lip,throat,tip)
			face(mid,lip,end,tip,tip.lightened(.18))

func tuft() -> ArrayMesh:
	rng.seed = 2280
	for i in 25:
		var ahead := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var width := ahead.cross(Vector3.UP)*rng.randf_range(.009,.021)
		var h := rng.randf_range(.28,.49)
		var reach := rng.randf_range(.13,.38)
		var tint := Color("597037").lerp(Color("a5ad48"),rng.randf())
		var prev := ahead*.017
		var old := width
		for j in range(1,6):
			var t := j*.2
			var p := ahead*(.017+reach*t*t)+Vector3.UP*h*t*(2.73-2.23*t)
			var w := width*(1.-.98*t*t*t)
			var shade := tint.darkened(.75*(1.-t))
			face(prev-old,prev+old,p+w,shade.darkened(.15),shade)
			face(prev-old,p+w,p-w,shade.darkened(.15),shade)
			prev = p
			old = w
	for i in 2:
		var out := Vector3.RIGHT.rotated(Vector3.UP,2.75*i)
		var top := out*.101+Vector3.UP*(.62+.18*i)
		for w: Vector3 in [Vector3.RIGHT*.006,Vector3.BACK*.006]:
			face(-w,w,top+w,Color("586328"),Color("93933b"))
			face(-w,top+w,top-w,Color("586328"),Color("93933b"))
		blossom(top,(out+Vector3.UP*.93).normalized())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var uv := PackedVector2Array()
	for i in vertices.size():
		colors[i] = colors[i].srgb_to_linear()
		uv.append(Vector2(.109*vertices[i].y*vertices[i].y,0))
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func bank(beds: Array, roots: Array = ROOTS) -> MultiMeshInstance3D:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = tuft()
	batch.instance_count = roots.size()
	for i in roots.size():
		var turn := Basis(Vector3.UP,rng.randf()*TAU)
		var scale_m := rng.randf_range(.64,1.02)
		var p: Vector3 = roots[i]
		if i%3!=1:
			beds.append(["fern" if i%3==0 else "sedge",p.x,p.y-.035,p.z,.56+.21*sin(i),float(i)])
		batch.set_instance_transform(i,Transform3D(turn.scaled(Vector3.ONE*scale_m),roots[i]-Vector3.UP*.06))
	var clump := MultiMeshInstance3D.new()
	clump.multimesh = batch
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Petals.gdshader")
	clump.material_override = mat
	clump.visibility_range_end = 39.
	clump.extra_cull_margin = .14
	return clump
