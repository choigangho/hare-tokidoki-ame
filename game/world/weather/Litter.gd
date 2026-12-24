class_name HareLitter extends MeshInstance3D
## 바람에 날리는 잎과 바닥을 구르는 잎. 자리와 움직임은 셰이더가 정한다.
const FLYING := 260
const ROLLING := 160

func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var at := PackedVector3Array()
	var uv := PackedVector2Array()
	var pick := PackedVector2Array()
	var kind := PackedColorArray()
	for i in FLYING+ROLLING:
		var p := Vector3(rng.randf(),rng.randf(),rng.randf())
		var order := Vector2(rng.randf(),rng.randf())
		for c: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			at.append(p)
			uv.append(c)
			pick.append(order)
			kind.append(Color(0. if i<FLYING else 1.,0.,0.))
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = at
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_TEX_UV2] = pick
	data[Mesh.ARRAY_COLOR] = kind
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	shape.custom_aabb = AABB(Vector3(-2000,-500,-2000),Vector3(4000,1000,4000))
	mesh = shape
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/Litter.gdshader")
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	layers = HareCover.SCREEN

func set_cover(map: Texture2D,area: Vector4) -> void:
	material_override.set_shader_parameter("finish_cover",map)
	material_override.set_shader_parameter("finish_area",area)
