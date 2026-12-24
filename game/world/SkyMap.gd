class_name HareSkyMap extends Node
## 마을 곳곳에 하늘빛이 얼마나 드는지 적은 입체 지도. 지붕 밑, 처마 안쪽, 집 사이 틈은 어둡고 트인 길은 밝다.
## 하늘의 여러 방향에서 마을을 한 번씩 찍어 모은다. 켤 때 한 번만 만들고 그 뒤로는 그림 한 장을 읽는 값만 든다.
const CORNER := Vector3(-60,-4,-400)
const WIDTH := 512
const TILES := 8
const LAYERS := TILES*TILES
const DIRECTIONS := 24
const PIXELS := 2048
const SPAN := 760.
var image: Image
# 따로 만든 세계에 세운 본. 찍는 도중에 모습이 꺼져도 남기지 않고 치운다.
var twins: Array[RID] = []
var leaves: Array[RID] = []

## 다 모으면 입체 그림을, 그릴 수 없는 환경이면 null 을 돌려준다. airy 는 빛이 새는 잎이라 셋 중 한 방향에서만 막는다.
func take(town: Node,airy: Array[GeometryInstance3D]) -> ImageTexture3D:
	var middle := CORNER+Vector3(WIDTH,LAYERS,WIDTH)*.5
	var eye_view := SubViewport.new()
	eye_view.size = Vector2i(PIXELS,PIXELS)
	eye_view.use_hdr_2d = true
	eye_view.positional_shadow_atlas_size = 0
	eye_view.world_3d = World3D.new()
	eye_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(eye_view)
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = SPAN
	eye.near = 1.
	eye.far = 1100.
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color.BLACK
	plain.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	eye.environment = plain
	eye_view.add_child(eye)
	eye.current = true
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/SkyDepth.gdshader")
	paint.set_shader_parameter("middle",middle)
	stand(town,airy,eye_view.world_3d.scenario,paint)

	var sum_view := SubViewport.new()
	sum_view.size = Vector2i(WIDTH*TILES,WIDTH*TILES)
	sum_view.disable_3d = true
	sum_view.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	sum_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(sum_view)
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.size = sum_view.size
	sum_view.add_child(back)
	var gather := ShaderMaterial.new()
	gather.shader = preload("res://shaders/SkyGather.gdshader")
	gather.set_shader_parameter("depth",eye_view.get_texture())
	gather.set_shader_parameter("corner",CORNER)
	gather.set_shader_parameter("middle",middle)
	gather.set_shader_parameter("span",SPAN)
	gather.set_shader_parameter("share",1./DIRECTIONS)
	var sheet := ColorRect.new()
	sheet.size = sum_view.size
	sheet.material = gather
	sheet.visible = false
	sum_view.add_child(sheet)
	sum_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	back.visible = false
	sheet.visible = true
	for i in DIRECTIONS:
		# 머리 위와 지평선 가까이를 고루 훑는다.
		var high := lerpf(.16,.97,(i+.5)/DIRECTIONS)
		var turn := i*2.39996
		var toward := Vector3(cos(turn)*sqrt(1.-high*high),high,sin(turn)*sqrt(1.-high*high))
		eye.transform = Transform3D(Basis.looking_at(-toward),middle+toward*550.)
		paint.set_shader_parameter("toward",toward)
		gather.set_shader_parameter("toward",toward)
		gather.set_shader_parameter("right",eye.basis.x)
		gather.set_shader_parameter("up",eye.basis.y)
		for leaf in leaves:
			RenderingServer.instance_set_visible(leaf,i%3==0)
		eye_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		sum_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
	put_away()
	var mend_view := SubViewport.new()
	mend_view.size = sum_view.size
	mend_view.disable_3d = true
	mend_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(mend_view)
	var mend := ShaderMaterial.new()
	mend.shader = preload("res://shaders/SkyMend.gdshader")
	mend.set_shader_parameter("open_sky",sum_view.get_texture())
	var patch := ColorRect.new()
	patch.size = mend_view.size
	patch.material = mend
	mend_view.add_child(patch)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	image = mend_view.get_texture().get_image()
	for view: SubViewport in [eye_view,sum_view,mend_view]:
		view.queue_free()
	if not image:
		return null
	image.convert(Image.FORMAT_R8)
	var layers: Array[Image] = []
	for i in LAYERS:
		layers.append(image.get_region(Rect2i(i%TILES*WIDTH,i/TILES*WIDTH,WIDTH,WIDTH)))
	var out := ImageTexture3D.new()
	out.create(Image.FORMAT_R8,WIDTH,WIDTH,LAYERS,false,layers)
	return out

# 마을의 모양만 따로 만든 세계에 세운다. 유리와 그림자용 판은 빛을 막지 않는다.
func stand(town: Node,airy: Array[GeometryInstance3D],world: RID,paint: ShaderMaterial) -> void:
	var thin := {}
	for node in airy:
		thin[node] = true
	for node: GeometryInstance3D in town.find_children("*","GeometryInstance3D",true,false):
		if node.layers&HareCover.SCREEN or not node.is_visible_in_tree() or node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var shape: Resource = node.mesh if node is MeshInstance3D else node.multimesh if node is MultiMeshInstance3D else null
		if not shape:
			continue
		var wide := (node.global_transform*node.get_aabb()).size
		if wide.length()<1.2 or clear(node):
			continue
		var twin := RenderingServer.instance_create2(shape.get_rid(),world)
		RenderingServer.instance_set_transform(twin,node.global_transform)
		RenderingServer.instance_geometry_set_material_override(twin,paint.get_rid())
		RenderingServer.instance_geometry_set_cast_shadows_setting(twin,RenderingServer.SHADOW_CASTING_SETTING_OFF)
		(leaves if thin.has(node) else twins).append(twin)

func put_away() -> void:
	for twin in twins+leaves:
		RenderingServer.free_rid(twin)
	twins.clear()
	leaves.clear()

func _exit_tree() -> void:
	put_away()

func clear(node: GeometryInstance3D) -> bool:
	var paint := node.material_override
	if not paint and node is MeshInstance3D and node.mesh.get_surface_count():
		paint = node.get_active_material(0)
	if paint is ShaderMaterial and paint.shader:
		return paint.shader.code.contains("ALPHA =")
	return paint is BaseMaterial3D and paint.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED

## 0 은 하늘이 전혀 안 보이는 곳, 1 은 다 트인 곳
func open_at(p: Vector3) -> float:
	if not image:
		return 1.
	var q := Vector3i((p-CORNER).floor())
	if q.x<0 or q.z<0 or q.y<0 or q.x>=WIDTH or q.z>=WIDTH or q.y>=LAYERS:
		return 1.
	return image.get_pixel(q.y%TILES*WIDTH+q.x,q.y/TILES*WIDTH+q.z).r
