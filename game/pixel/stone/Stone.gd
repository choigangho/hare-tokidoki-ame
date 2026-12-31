extends RefCounted
# 돌담 한 토막(tools/pixel/stone.py 가 빚은 것)을 세운다. 앞은 +z, 가운데 밑이 원점이다.
static func shape(path: String) -> ArrayMesh:
	var f := FileAccess.get_file_as_bytes(path)
	var n := f.decode_s32(0)
	var m := f.decode_s32(4)
	var at := 8
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = f.slice(at,at+n*12).to_vector3_array(); at += n*12
	a[Mesh.ARRAY_NORMAL] = f.slice(at,at+n*12).to_vector3_array(); at += n*12
	a[Mesh.ARRAY_TEX_UV] = f.slice(at,at+n*8).to_vector2_array(); at += n*8
	a[Mesh.ARRAY_CUSTOM0] = f.slice(at,at+n*16).to_float32_array(); at += n*16
	a[Mesh.ARRAY_INDEX] = f.slice(at,at+m*4).to_int32_array()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return mesh

static func paint(title: String) -> Image:
	var im := Image.load_from_file(ProjectSettings.globalize_path("res://pixel/art/%s.png"%title))
	im.generate_mipmaps()
	return im

static func stand(title: String,parent: Node3D) -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = shape("res://pixel/art/%s.mesh"%title)
	body.material_override = coat(title)
	root.add_child(body)
	if FileAccess.file_exists("res://pixel/art/%s.green"%title):
		var g := MeshInstance3D.new()
		g.name = "Green"
		g.mesh = shape("res://pixel/art/%s.green"%title)
		var leaf := ShaderMaterial.new()
		leaf.shader = load("res://pixel/stone/green.gdshader")
		var atlas := paint("st_green")
		leaf.set_shader_parameter("art",ImageTexture.create_from_image(atlas))
		leaf.set_shader_parameter("dots",Vector2(atlas.get_size()))
		g.material_override = leaf
		g.extra_cull_margin = 1.
		root.add_child(g)
	parent.add_child(root)
	return root

static func coat(title: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/stone/wall.gdshader")
	var im := paint(title)
	mat.set_shader_parameter("art",ImageTexture.create_from_image(im))
	var way := ImageTexture.create_from_image(paint(title+".norm"))
	mat.set_shader_parameter("norm",way)
	mat.set_shader_parameter("norm_soft",way)
	mat.set_shader_parameter("dots",Vector2(im.get_size()))
	return mat

# 그림을 깐 반듯한 판(담 앞의 길, 담 위의 흙). at 은 그림의 왼쪽 위
static func sheet(title: String,at: Vector3,right: Vector3,down: Vector3,size_in: Vector2,tint := Color.WHITE) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mat := coat(title)
	mat.set_shader_parameter("tint",tint)
	var whole: Vector2 = (mat.get_shader_parameter("dots") as Vector2)/96.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
		tool.set_normal(right.cross(-down).normalized())
		tool.set_uv(q*size_in/whole)
		tool.add_vertex(at+right*size_in.x*q.x+down*size_in.y*q.y)
	node.mesh = tool.commit()
	node.material_override = mat
	return node
