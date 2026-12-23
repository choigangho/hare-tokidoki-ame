class_name HareCover extends SubViewport
## 비를 가리는 지붕의 높이 지도. 마을을 위에서 한 번 찍어 만들고 바로 치운다.
const CORNER := Vector2(-60,-400)
const WIDTH := 512.
const PIXELS := 2048
# 나뭇잎은 비를 막지 않으므로 찍는 동안만 이 층으로 옮긴다.
const AIRY := 1<<18
const ONLY_HERE := 1<<16
# 화면 전체를 덮는 그늘 판(Alley.gd). 반사와 지붕 지도에는 찍지 않는다.
const SCREEN := 1<<17

## 찍은 그림을 돌려준다. 그릴 수 없는 환경이면 null.
func take(airy: Array[GeometryInstance3D],clear: Array[GeometryInstance3D]) -> ImageTexture:
	size = Vector2i(PIXELS,PIXELS)
	use_hdr_2d = true
	positional_shadow_atlas_size = 0
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = WIDTH
	eye.near = 1.
	eye.far = 260.
	eye.rotation_degrees.x = -90.
	eye.position = Vector3(CORNER.x+WIDTH*.5,180.,CORNER.y+WIDTH*.5)
	eye.cull_mask = 0xFFFFF&~(AIRY|SCREEN)
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	eye.environment = plain
	add_child(eye)
	var sheet := MeshInstance3D.new()
	sheet.mesh = QuadMesh.new()
	(sheet.mesh as QuadMesh).size = Vector2(2,2)
	sheet.layers = ONLY_HERE
	sheet.extra_cull_margin = 1000.
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Cover.gdshader")
	mat.render_priority = 127
	sheet.material_override = mat
	eye.add_child(sheet)
	sheet.position.z = -5.
	eye.current = true
	# 유리 지붕은 깊이를 남기지 않으므로 이 사진에만 보이는 불투명한 짝을 잠깐 세운다.
	var solid := StandardMaterial3D.new()
	solid.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	solid.cull_mode = BaseMaterial3D.CULL_DISABLED
	for node in clear:
		var twin: GeometryInstance3D
		if node is MeshInstance3D:
			twin = MeshInstance3D.new()
			twin.mesh = node.mesh
		else:
			twin = MultiMeshInstance3D.new()
			twin.multimesh = node.multimesh
		twin.material_override = solid
		twin.layers = ONLY_HERE
		twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(twin)
		twin.global_transform = node.global_transform
	var layers := PackedInt32Array()
	for node in airy:
		layers.append(node.layers)
		node.layers = AIRY
	# 멀면 숨기는 물체도 높은 카메라에 찍히도록 넓은 것만 잠깐 거리 제한을 푼다.
	var ranges := {}
	for node: GeometryInstance3D in get_tree().root.find_children("*","GeometryInstance3D",true,false):
		if node.visibility_range_end>0. and node.visibility_range_end<300.:
			var wide := (node.global_transform*node.get_aabb()).size
			if minf(wide.x,wide.z)>.8:
				ranges[node] = node.visibility_range_end
				node.visibility_range_end = 0.
	render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	for i in airy.size():
		if is_instance_valid(airy[i]):
			airy[i].layers = layers[i]
	for node: GeometryInstance3D in ranges:
		if is_instance_valid(node):
			node.visibility_range_end = ranges[node]
	var image := get_texture().get_image()
	queue_free()
	if not image:
		return null
	image.convert(Image.FORMAT_RH)
	return ImageTexture.create_from_image(image)
