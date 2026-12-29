extends RefCounted
## tools/pixel/clay.py 가 빚은 덩어리를 읽어 세운다.
static func mesh(title: String) -> ArrayMesh:
	var file := FileAccess.open("res://pixel/art/%s.clay"%title,FileAccess.READ)
	if not file:
		return null
	var n := file.get_32()
	var m := file.get_32()
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = file.get_buffer(n*12).to_vector3_array()
	all[Mesh.ARRAY_NORMAL] = file.get_buffer(n*12).to_vector3_array()
	all[Mesh.ARRAY_COLOR] = file.get_buffer(n*16).to_color_array()
	all[Mesh.ARRAY_INDEX] = file.get_buffer(m*4).to_int32_array()
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,all)
	return out

## paint 는 재료마다 볼록한 데, 보통, 움푹한 데의 색 셋씩
static func stand(town: Control,title: String,where: Transform3D,paint: Array,more := {}) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh(title)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/clay.gdshader")
	var list := PackedColorArray()
	for k in 18: list.append(Color(paint[k%paint.size()]))
	mat.set_shader_parameter("paint",list)
	mat.set_shader_parameter("fine",float(town.fine))
	for k: String in more: mat.set_shader_parameter(k,more[k])
	node.material_override = mat
	node.transform = where
	town.stage.add_child(node)
	town.skins["clay_"+title] = mat
	return node
