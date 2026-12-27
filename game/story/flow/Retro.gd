class_name HareStoryRetro extends CanvasLayer
## 새 게임의 모든 장면에 걸리는 레트로 화면. 낮은 해상도로 그려 네모 점으로 키우고 색을 줄인다. 무거운 효과는 끈다.
##     HareStoryRetro.of(self)      HareStoryTell.of() 와 HareStoryFilm 이 저절로 부른다.
## 화면의 세로 줄 수. 창 크기를 정수로 나눈 것 가운데 가장 가까운 것을 쓴다.
static var lines := 300
var paint := ShaderMaterial.new()

static func of(root: Node) -> HareStoryRetro:
	var found := root.get_tree().get_first_node_in_group("story_retro") as HareStoryRetro
	if not found:
		found = HareStoryRetro.new()
		found.add_to_group("story_retro")
		root.add_child(found)
	return found

func _ready() -> void:
	# 3D 바로 위, 글자 밑
	layer = -10
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("story_retro")
	paint.shader = preload("res://story/flow/retro.gdshader")
	var sheet := ColorRect.new()
	sheet.material = paint
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	get_tree().node_added.connect(plain)
	for one in get_tree().root.find_children("*","",true,false):
		plain(one)
	get_viewport().size_changed.connect(fit)
	fit()

func _exit_tree() -> void:
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = 1.

func fit() -> void:
	var view := get_viewport()
	var size := Vector2(view.size)
	var part := 1./maxf(1.,roundf(size.y/lines))
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_NEAREST
	view.scaling_3d_scale = part
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	view.positional_shadow_atlas_size = 1024
	RenderingServer.directional_shadow_atlas_set_size(2048,true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
	paint.set_shader_parameter("dots",(size*part).floor())

## 낮은 해상도에서는 보이지도 않으면서 무거운 것들
func plain(one: Node) -> void:
	if one is WorldEnvironment:
		lighten.call_deferred(one)
	elif one is Camera3D:
		(func() -> void:
			if is_instance_valid(one) and one.attributes is CameraAttributesPractical:
				one.attributes = null).call_deferred()

func lighten(one: WorldEnvironment) -> void:
	if not is_instance_valid(one) or not one.environment:
		return
	var e := one.environment
	e.ssao_enabled = false
	e.ssil_enabled = false
	e.ssr_enabled = false
	e.sdfgi_enabled = false
	if e.volumetric_fog_enabled:
		e.volumetric_fog_enabled = false
		if not e.fog_enabled:
			e.fog_enabled = true
			e.fog_density = e.volumetric_fog_density*.5
			e.fog_light_color = e.volumetric_fog_albedo*e.ambient_light_color
			e.fog_light_energy = e.ambient_light_energy
			e.fog_sky_affect = 0.
