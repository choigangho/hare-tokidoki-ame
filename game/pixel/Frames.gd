extends RefCounted
# 본편에서 오려 온 집의 뼈대(tools/pixel/frames.py → art/frames/이름.bin). 모형과 벽·지붕 색은 본편 것이고 겉은 아직 꾸미지 않았다.
# 겉을 새로 지은 집은 frames.py 의 PLOTS 에서 그 자리를 빼고 homes/ 에 둔다. --no-frames 면 세우지 않는다.
const LIST := ["north","southwest","yard"]
const BLOCK := 24.      # 안 보이는 데는 그리지 않게 이 너비마다 따로 묶는다

static func build(town: Control) -> void:
	if "--no-frames" in OS.get_cmdline_user_args(): return
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/frame.gdshader")
	mat.set_shader_parameter("reach",260.)
	town.extra.append(mat)
	for title: String in LIST:
		var raw := FileAccess.get_file_as_bytes("res://pixel/art/frames/%s.bin"%title)
		if raw.is_empty(): continue
		var n := raw.decode_u32(0)
		raw = raw.slice(8).decompress(raw.decode_u32(4),FileAccess.COMPRESSION_DEFLATE)
		var v := raw.slice(0,n*36).to_vector3_array()
		var tones := raw.slice(n*36)
		var bins := {}
		for i in n:
			var a := v[i*3]
			var b := v[i*3+1]
			var c := v[i*3+2]
			var key := floori((a.x+b.x+c.x)/3./BLOCK)
			if key not in bins: bins[key] = [PackedVector3Array(),PackedVector3Array(),PackedColorArray()]
			var tone := Color8(tones[i*4],tones[i*4+1],tones[i*4+2])
			var way := (c-a).cross(b-a).normalized()
			for p: Vector3 in [a,b,c]:
				bins[key][0].append(p)
				bins[key][1].append(way)
				bins[key][2].append(tone)
		for key: int in bins:
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = bins[key][0]
			arrays[Mesh.ARRAY_NORMAL] = bins[key][1]
			arrays[Mesh.ARRAY_COLOR] = bins[key][2]
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			var node := MeshInstance3D.new()
			node.name = "frame_%s_%d"%[title,key]
			node.mesh = mesh
			node.material_override = mat
			town.street.add_child(node)

# 걷는 자리표에서 뼈대의 벽이 지나는 칸을 막는다
static func wall(land: PackedByteArray) -> void:
	var raw := FileAccess.get_file_as_bytes("res://pixel/art/frames/walls.bin")
	if raw.is_empty() or "--no-frames" in OS.get_cmdline_user_args(): return
	for i: int in raw.slice(8).decompress(raw.decode_u32(4),FileAccess.COMPRESSION_DEFLATE).to_int32_array(): land.encode_s16(i*2,-32768)
