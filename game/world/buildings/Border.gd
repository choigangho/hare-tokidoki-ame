class_name HareBorder extends RefCounted
## 작은 잎은 뿌리부터 잎 끝까지 색이 밝아지며 휜다. 꽃은 둥근 꽃차례 위에 작은 꽃잎을 모은다.
var vertices := PackedVector3Array()
var colors := PackedColorArray()
var normals := PackedVector3Array()
var rng := RandomNumberGenerator.new()

func face(a: Vector3,b: Vector3,c: Vector3,base: Color,tip: Color) -> void:
	var n := (c-a).cross(b-a).normalized()
	if n.y<0:
		n = -n
	n = (n+Vector3.UP*0.6).normalized()
	vertices.append_array(PackedVector3Array([a,b,c]))
	colors.append_array(PackedColorArray([base,tip,tip]))
	normals.append_array(PackedVector3Array([n,n,n]))

func leaf(root: Vector3,fwd: Vector3,h: float,reach: float,width: float,tint: Color) -> void:
	var crosswise := fwd.cross(Vector3.UP)*width
	var valley := root+fwd*reach*0.46+Vector3.UP*h*0.83
	var end := root+fwd*reach+Vector3.UP*h*rng.randf_range(0.42,1.10)
	var deep := tint.darkened(0.66)
	for sign_side: float in [-1,1]:
		var lip := valley+crosswise*sign_side+Vector3.UP*width*0.38
		face(root,lip,valley,deep,tint.darkened(0.23))
		face(valley,lip,end,tint.darkened(0.27),tint)

func flower(at: Vector3,tint: Color) -> void:
	var stem := Vector3(0.008,0,0.006)
	face(-stem,stem,at,Color("47592b"),Color("718245"))
	face(-stem,at,at-stem*1.4,Color("47592b"),Color("718245"))
	for i in range(34):
		var y := (i+0.5)/34.0
		var angle := i*2.39996
		var normal := Vector3(cos(angle)*sqrt(1-y*y),y,sin(angle)*sqrt(1-y*y))
		var center := at+normal*0.098
		var axis := normal.cross(Vector3.UP).normalized()
		var shade := tint.darkened(0.32*(1.0-y))
		for petal in range(4):
			var arm := axis.rotated(normal,petal*PI*0.5+angle)*0.026
			var edge := normal.cross(arm)*0.46
			var tip := center+arm+normal*0.008
			var mid := center+arm*.55+normal*.002
			face(center,mid+edge,mid-edge,shade.darkened(.4),shade.darkened(.12))
			face(mid-edge,mid+edge,tip+edge*.5,shade.darkened(.12),shade)
			face(mid-edge,tip+edge*.5,tip-edge*.5,shade.darkened(.12),shade)

func pot() -> void:
	# 화분 받침, 물이 고인 듯 짙은 하단, 테두리와 흙
	var profile := [Vector2(0.13,-0.025),Vector2(0.135,0.053),Vector2(0.136,0.08),
		Vector2(0.179,0.261),Vector2(0.192,0.266),Vector2(0.192,0.302),
		Vector2(0.171,0.302),Vector2(0.169,0.274),Vector2(0,0.274)]
	var palette := ["503c33","916049","b87350","7d503d","c38661","daa57a","85593e","473b2b"]
	for i in range(18):
		var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/18)
		var b := Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/18)
		for j in range(profile.size()-1):
			var p: Vector2 = profile[j]
			var q: Vector2 = profile[j+1]
			var tint := Color(palette[j])
			var low_a := a*p.x+Vector3.UP*p.y
			var low_b := b*p.x+Vector3.UP*p.y
			var high_a := a*q.x+Vector3.UP*q.y
			var high_b := b*q.x+Vector3.UP*q.y
			face(low_a,low_b,high_b,tint.darkened(0.14),tint)
			if q.x>0:
				face(low_a,high_b,high_a,tint.darkened(0.14),tint)

func build(bloom: bool, potted := true) -> ArrayMesh:
	rng.seed = 729 if bloom else 416
	for i in range(52 if bloom else 31):
		var axis := Vector3.RIGHT.rotated(Vector3.UP,i*2.39996)
		var depth := rng.randf()
		var root := axis*depth*0.056
		if bloom:
			leaf(root,axis,0.46-depth*0.19,0.12+depth*0.23,0.069,Color("73934e").lerp(Color("345c3c"),depth))
		else:
			leaf(root,axis,rng.randf_range(0.15,0.39)-depth*0.08,0.05+depth*0.21,rng.randf_range(0.009,0.026),Color("788c3f").lerp(Color("31582f"),rng.randf()))
	if bloom:
		flower(Vector3(0.13,0.43,0.07),Color("b8bedf"))
		flower(Vector3(-0.11,0.50,0.05),Color("91a4d1"))
		flower(Vector3(0.02,0.38,-0.14),Color("d9d5df"))
		if potted:
			for i in range(vertices.size()):
				vertices[i] += Vector3.UP*0.26
			pot()
	return mesh_from_faces(.305 if potted and bloom else .012,.024 if bloom else .038,.46 if bloom else .28)

func mesh_from_faces(base := 0., amplitude := 0., reach := 1., weights := PackedVector2Array()) -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	for i in range(colors.size()):
		colors[i] = colors[i].srgb_to_linear()
	data[Mesh.ARRAY_COLOR] = colors
	if amplitude>0.:
		weights.resize(vertices.size())
		for i in range(vertices.size()):
			var bend := smoothstep(base,base+reach,vertices[i].y)
			weights[i] = Vector2(amplitude*bend,0)
	if not weights.is_empty():
		assert(weights.size()==vertices.size())
		data[Mesh.ARRAY_TEX_UV] = weights
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	if not weights.is_empty():
		var petals := ShaderMaterial.new()
		petals.shader = preload("res://shaders/Petals.gdshader")
		result.surface_set_material(0,petals)
		return result
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.91
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	result.surface_set_material(0,mat)
	return result
