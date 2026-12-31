extends RefCounted
# 본편에서 오려 온 집(tools/pixel/frames.py → art/frames/이름.bin). 모형과 벽·지붕 색은 본편 것이고, 결과 창불과 그늘은 도트로 새로 입힌다(frame.gdshader).
# 간판과 등, 살림은 아직 없다. 통째로 새로 지은 집은 frames.py 의 PLOTS 에서 그 자리를 빼고 homes/ 에 둔다. --no-frames 면 세우지 않는다.
const LIST := ["north","southwest"]
const BLOCK := 24.      # 안 보이는 데는 그리지 않게 이 너비마다 따로 묶는다
# frames.py 의 KINDS 차례: [결 그림, 한 장의 너비와 높이 m, 결의 세기]
const SKINS := [["",Vector2.ONE,0.],["sl_white",Vector2(4,3),1.],["hu_conc",Vector2(2,2),.8],["sl_wood",Vector2(3.94,3),.95],["sl_tilel",Vector2(2,2),1.],["sl_brick",Vector2(2,1),.9],["fr_awn",Vector2(2.4,1.25),.6],["hu_tin",Vector2(2,2),.9],["glass",Vector2.ONE,0.]]

static func skin(town: Control,k: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/frame.gdshader")
	mat.set_shader_parameter("reach",260.)
	var one: Array = SKINS[k]
	if one[0]=="glass":
		mat.set_shader_parameter("glass",true)
		for p: Array in [["room","of_room"],["shelf","fr_shelf"]]: mat.set_shader_parameter(p[0],ImageTexture.create_from_image(town.picture(p[1])))
	elif one[0]!="":
		var art: Image = town.picture(one[0])
		var sum := 0.
		var many := 0
		for y in range(0,art.get_height(),7):
			for x in range(0,art.get_width(),7):
				var c := art.get_pixel(x,y).srgb_to_linear()
				sum += c.r*.3+c.g*.55+c.b*.15
				many += 1
		mat.set_shader_parameter("art",ImageTexture.create_from_image(art))
		mat.set_shader_parameter("mean",sum/many)
		mat.set_shader_parameter("size",one[1])
		mat.set_shader_parameter("deep",one[2])
	town.extra.append(mat)
	return mat

static func build(town: Control) -> void:
	if "--no-frames" in OS.get_cmdline_user_args(): return
	var coats := range(SKINS.size()).map(func(k: int) -> ShaderMaterial: return skin(town,k))
	for title: String in LIST:
		var raw := FileAccess.get_file_as_bytes("res://pixel/art/frames/%s.bin"%title)
		if raw.is_empty(): continue
		var head := 4+SKINS.size()*4
		var body := raw.slice(head).decompress(raw.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
		var from := 0
		for k in SKINS.size():
			var n := raw.decode_u32(4+k*4)*3
			if n==0: continue
			var v := body.slice(from,from+n*12).to_vector3_array()
			var way := body.slice(from+n*12,from+n*24).to_vector3_array()
			var uv := body.slice(from+n*24,from+n*32).to_vector2_array()
			var more := body.slice(from+n*32,from+n*40).to_vector2_array()
			var tone := body.slice(from+n*40,from+n*56).to_color_array()
			from += n*56
			var bins := {}
			for i in range(0,n,3):
				var key := floori(v[i].x/BLOCK)
				if key not in bins: bins[key] = PackedInt32Array()
				bins[key].append_array([i,i+1,i+2])
			for key: int in bins:
				var arrays := []
				arrays.resize(Mesh.ARRAY_MAX)
				var ids: PackedInt32Array = bins[key]
				var a := PackedVector3Array()
				var b := PackedVector3Array()
				var c := PackedVector2Array()
				var d := PackedVector2Array()
				var e := PackedColorArray()
				for i in ids:
					a.append(v[i])
					b.append(way[i])
					c.append(uv[i])
					d.append(more[i])
					e.append(tone[i])
				arrays[Mesh.ARRAY_VERTEX] = a
				arrays[Mesh.ARRAY_NORMAL] = b
				arrays[Mesh.ARRAY_TEX_UV] = c
				arrays[Mesh.ARRAY_TEX_UV2] = d
				arrays[Mesh.ARRAY_COLOR] = e
				var mesh := ArrayMesh.new()
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
				var node := MeshInstance3D.new()
				node.name = "frame_%s_%d_%d"%[title,k,key]
				node.mesh = mesh
				node.material_override = coats[k]
				town.street.add_child(node)

# 걷는 자리표에서 벽이 지나는 칸을 막는다
static func wall(land: PackedByteArray) -> void:
	var raw := FileAccess.get_file_as_bytes("res://pixel/art/frames/walls.bin")
	if raw.is_empty() or "--no-frames" in OS.get_cmdline_user_args(): return
	for i: int in raw.slice(8).decompress(raw.decode_u32(4),FileAccess.COMPRESSION_DEFLATE).to_int32_array(): land.encode_s16(i*2,-32768)
