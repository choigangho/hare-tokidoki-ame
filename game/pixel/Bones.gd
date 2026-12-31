extends RefCounted
# 본편 집의 뼈대. 이름으로 꺼내면 면만 단색으로 제자리에 선다. 새 집을 지을 때 밑그림으로 깔고 치수를 읽는 데 쓴다.
# 자료는 tools/pixel/bones.py 가 만든 art/bones/이름.bin(저장소에 없음). 실행할 때 --bones=B2397,B2391 을 붙이면 그 집만 뼈대로 보인다.
static func read(id: String) -> Dictionary:
	var raw := FileAccess.get_file_as_bytes("res://pixel/art/bones/%s.bin"%id)
	if raw.is_empty(): return {}
	raw = raw.slice(4).decompress(raw.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
	var at := 4+raw.decode_u32(0)
	var out: Dictionary = JSON.parse_string(raw.slice(4,at).get_string_from_utf8())
	var parts := {}
	for k: Array in out.parts:
		var v := raw.slice(at,at+int(k[1])*12).to_vector3_array()
		at += int(k[1])*12
		parts[k[0]] = [v,raw.slice(at,at+int(k[2])*4).to_int32_array()]
		at += int(k[2])*4
	out.parts = parts
	return out

# 단색으로 세운다
static func stand(parent: Node3D,id: String,tone := Color(.62,.62,.64)) -> Node3D:
	var node := Node3D.new()
	node.name = "bones_"+id
	parent.add_child(node)
	var parts: Dictionary = read(id).get("parts",{})
	for what: String in parts:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var v: PackedVector3Array = parts[what][0]
		var n: PackedInt32Array = parts[what][1]
		var base := tone.darkened(.45) if what=="glass" else tone
		for i in range(0,n.size(),3):      # 거리의 등과 해를 받지 않게 면마다 밝기를 정해 둔다
			var out := (v[n[i+1]]-v[n[i]]).cross(v[n[i+2]]-v[n[i]]).normalized()
			tool.set_color(base.darkened(.5-.5*absf(out.dot(Vector3(.25,.45,.86)))))
			for k in 3: tool.add_vertex(v[n[i+k]])
		var one := MeshInstance3D.new()
		one.mesh = tool.commit()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		one.material_override = mat
		node.add_child(one)
	return node
