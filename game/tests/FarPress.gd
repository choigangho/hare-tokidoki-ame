extends SceneTree
## tools/far/bake.py 가 추린 삼각형과 그림을 게임이 읽는 모형(generated/far/*.res)으로 묶는다.
## Godot --headless --path game --script res://tests/FarPress.gd -- 재료폴더
func _initialize() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(HareFar.FOLDER)
	for name in DirAccess.get_directories_at(folder):
		if FileAccess.file_exists(folder.path_join(name)+"/model.bin"):
			pack(folder.path_join(name)+"/",HareFar.FOLDER+name+".res")
	quit()

static func picture(path: String,half: bool) -> ImageTexture:
	var image := Image.load_from_file(path)
	if half:
		image.resize(image.get_width()/2,image.get_height()/2,Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	image.compress(Image.COMPRESS_S3TC,Image.COMPRESS_SOURCE_SRGB)
	return ImageTexture.create_from_image(image)

static func pack(from: String,to: String) -> void:
	var raw := FileAccess.get_file_as_bytes(from+"model.bin").to_float32_array()
	var count := raw.size()/8
	var points := PackedVector3Array()
	var ways := PackedVector3Array()
	var spots := PackedVector2Array()
	points.resize(count)
	ways.resize(count)
	spots.resize(count)
	for i in count:
		var k := i*8
		points[i] = Vector3(raw[k],raw[k+1],raw[k+2])
		ways[i] = Vector3(raw[k+3],raw[k+4],raw[k+5])
		spots[i] = Vector2(raw[k+6],raw[k+7])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = ways
	arrays[Mesh.ARRAY_TEX_UV] = spots
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays)
	tool.index()
	tool.optimize_indices_for_cache()
	# 자리와 그림 좌표를 16비트로 적는다. 40m 네모에서 1mm 보다 촘촘해 티가 나지 않는다.
	var mesh := tool.commit(null,Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	var paint := ShaderMaterial.new()
	paint.shader = HareFar.PAINT
	paint.set_shader_parameter("look",picture(from+"day.png",false))
	paint.set_shader_parameter("glow",picture(from+"glow.png",true))
	mesh.surface_set_material(0,paint)
	ResourceSaver.save(mesh,to,ResourceSaver.FLAG_COMPRESS)
	var bytes := 0
	var layer := RenderingServer.mesh_get_surface(mesh.get_rid(),0)
	for key: String in ["vertex_data","attribute_data","index_data"]:
		bytes += layer.get(key,PackedByteArray()).size()
	for key: String in ["look","glow"]:
		bytes += (paint.get_shader_parameter(key) as Texture2D).get_image().get_data_size()
	print("[far] %s 정점 %d, 삼각형 %d, %.1f MB" % [to.get_file(),mesh.surface_get_array_len(0),mesh.surface_get_array_index_len(0)/3,bytes/1048576.])
