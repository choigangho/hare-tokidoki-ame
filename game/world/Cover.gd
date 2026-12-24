class_name HareCover extends SubViewport
## 비를 가리는 지붕의 높이 지도. 마을의 모양만 빌려 따로 만든 세계에 세우고 위에서 한 번 찍은 뒤 치운다.
## 마을의 재질을 쓰지 않으므로, 처음 켤 때 온 마을의 셰이더를 이 사진 때문에 한 번 더 준비하지 않는다.
const CORNER := Vector2(-60,-400)
const WIDTH := 512.
const PIXELS := 2048
# 화면 전체를 덮는 그늘 판(Alley.gd). 반사와 지붕 지도에는 찍지 않는다.
const SCREEN := 1<<17
# 바다. 보는 사람을 따라다니는 반사 상자 대신 하늘을 바로 비춘다.
const SEA := 1<<16
# 이보다 좁은 물건은 비를 막지 않는다(m).
const NARROW := .3
# 따로 만든 세계에 세운 본. 찍는 도중에 모습이 꺼져도 남기지 않고 치운다.
var twins: Array[RID] = []
# 높이 지도와 같은 자리의 지붕 재질(1 유리, 2 기와, 3 양철, 4 그 밖). 번호는 초록에 있다.
const SKINS_WIDE := 1024
var skins: Image

## 찍은 그림을 돌려준다. airy는 비가 새는 잎이라 뺀다. 그릴 수 없는 환경이면 null.
func take(town: Node,airy: Array[GeometryInstance3D]) -> ImageTexture:
	size = Vector2i(PIXELS,PIXELS)
	use_hdr_2d = true
	positional_shadow_atlas_size = 0
	world_3d = World3D.new()
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = WIDTH
	eye.near = 1.
	eye.far = 260.
	eye.rotation_degrees.x = -90.
	eye.position = Vector3(CORNER.x+WIDTH*.5,180.,CORNER.y+WIDTH*.5)
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color.BLACK
	plain.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	eye.environment = plain
	add_child(eye)
	eye.current = true
	var paints := {}
	for skin: int in [1,3,4,9]:
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://shaders/Cover.gdshader")
		paint.set_shader_parameter("skin",skin)
		paints[skin] = paint
	var leaves := {}
	for node in airy:
		leaves[node] = true
	for node: GeometryInstance3D in town.find_children("*","GeometryInstance3D",true,false):
		if leaves.has(node) or node.layers&SCREEN or not node.is_visible_in_tree():
			continue
		var shape: Resource = node.mesh if node is MeshInstance3D else node.multimesh if node is MultiMeshInstance3D else null
		if not shape:
			continue
		var wide := (node.global_transform*node.get_aabb()).size
		if minf(wide.x,wide.z)<NARROW:
			continue
		var twin := RenderingServer.instance_create2(shape.get_rid(),world_3d.scenario)
		RenderingServer.instance_set_transform(twin,node.global_transform)
		dress(twin,node,paints)
		RenderingServer.instance_geometry_set_cast_shadows_setting(twin,RenderingServer.SHADOW_CASTING_SETTING_OFF)
		twins.append(twin)
	render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	put_away()
	var image := get_texture().get_image()
	queue_free()
	if not image:
		return null
	skins = image.duplicate()
	skins.resize(SKINS_WIDE,SKINS_WIDE,Image.INTERPOLATE_NEAREST)
	skins.convert(Image.FORMAT_RGH)
	image.convert(Image.FORMAT_RH)
	return ImageTexture.create_from_image(image)

func dress(twin: RID,node: GeometryInstance3D,paints: Dictionary) -> void:
	# 그림자만 내는 판은 유리 지붕을 대신해 세운 것이다(Arcade.gd).
	var shadow := node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var shape: Mesh = node.mesh if node is MeshInstance3D else node.multimesh.mesh
	# 여러 번 놓은 물체는 면마다 다른 재질을 받지 못해 첫 면을 따른다.
	if shadow or node.material_override or node is MultiMeshInstance3D or not shape or shape.get_surface_count()<2:
		var mat: Material = node.material_override
		if not mat and shape and shape.get_surface_count():
			mat = node.get_active_material(0) if node is MeshInstance3D else shape.surface_get_material(0)
		RenderingServer.instance_geometry_set_material_override(twin,paints[1 if shadow else skin_of(mat)].get_rid())
		return
	for i in shape.get_surface_count():
		var mat: Material = node.get_active_material(i)
		RenderingServer.instance_set_surface_override_material(twin,i,paints[skin_of(mat)].get_rid())

## 재질이 비에 어떻게 울리는지. 공통 마감(Finish.gd)을 입힌 뒤에도 원래 셰이더의 글과 값이 남아 있다.
static func skin_of(mat: Material) -> int:
	if mat is ShaderMaterial and mat.shader:
		var code: String = mat.shader.code
		if code.contains("varying vec3 ridge_axis"):
			return 9
		if code.contains("uniform int surface_type"):
			return 3 if mat.get_shader_parameter("surface_type")==4 else 4
		if code.contains("uniform int kind;"):
			return 3 if mat.get_shader_parameter("kind") in [0,7] else 4
		return 1 if code.contains("ALPHA =") else 4
	if mat is BaseMaterial3D:
		return 1 if mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED else 3 if mat.metallic>.45 else 4
	return 4

func put_away() -> void:
	for twin in twins:
		RenderingServer.free_rid(twin)
	twins.clear()

func _exit_tree() -> void:
	put_away()
