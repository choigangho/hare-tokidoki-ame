class_name HareAir extends Node3D
## 비, 옅은 안개, 창 불빛. 사용자가 그림을 보고 고르기 전이라 기본은 꺼져 있다.
## --mood 로 모두 켜고, --mood rain,haze 처럼 골라 켠다. 보기만 바꾸므로 걷는 길에는 영향이 없다.
const NAMES := ["rain","haze","lamps"]
# 날씨(맑음, 흐림, 비, 갠 뒤, 저녁)마다 안개의 짙기와 빛깔
const HAZE := [[0.,"c6d6e2"],[.10,"b9c6cf"],[.30,"a3b3c0"],[.17,"cfdbe0"],[.11,"e9b48c"]]
# 비 오는 낮에도 가게와 집은 불을 켠다.
const LAMP := [0.,0.,.6,0.,1.]
static var wanted := asked()
var town: Node3D
var finish: HareFinish
var rain := sheet(3600,1100,"res://shaders/Rainfall.gdshader")
# 켜고 끌 때 다시 쓰도록 지금 날씨를 기억한다.
var weather := 0
var windows: Array[ShaderMaterial] = []

static func asked() -> PackedStringArray:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--mood")
	if i<0:
		return []
	return args[i+1].split(",") if i+1<args.size() and not args[i+1].begins_with("--") else PackedStringArray(NAMES)

func build(target: Node3D,coat: HareFinish) -> void:
	town = target
	finish = coat
	for mat in finish.coated:
		if mat.shader and mat.shader.code.contains("vec3 drapes("):
			windows.append(mat)

func set_cover(map: Texture2D,area: Vector4) -> void:
	rain.material_override.set_shader_parameter("finish_cover",map)
	rain.material_override.set_shader_parameter("finish_area",area)

func set_weather(index: int) -> void:
	weather = index
	for part: String in NAMES:
		show_part(part,part in wanted)

## 하나씩 켜고 끈다. 성능을 잴 때(tests/Cost.gd)도 쓴다.
func show_part(part: String,on: bool) -> void:
	var env: Environment = town.camera.environment
	match part:
		"rain":
			rain.visible = on and weather==2
			for mat in finish.coated:
				mat.set_shader_parameter("finish_drip",1. if rain.visible else 0.)
		"haze":
			if town.contact_material:
				town.contact_material.set_shader_parameter("haze",HAZE[weather][0] if on else 0.)
				town.contact_material.set_shader_parameter("haze_tint",Color(HAZE[weather][1]))
				town.contact_material.set_shader_parameter("beams",on and weather in [0,3,4])
		"lamps":
			var dusk := on and weather==4
			for mat in windows:
				mat.set_shader_parameter("lamp",LAMP[weather] if on else 0.)
			env.glow_enabled = dusk
			if dusk:
				env.glow_intensity = .55
				env.glow_strength = 1.
				env.glow_bloom = 0.
				env.glow_hdr_threshold = 1.
				env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN

func leave() -> void:
	for part: String in NAMES:
		show_part(part,false)
	queue_free()

# 네모를 한 메시에 모은다. 자리는 셰이더가 보는 사람 둘레로 옮긴다.
func sheet(first: int,second: int,shader: String) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var at := PackedVector3Array()
	var uv := PackedVector2Array()
	var kind := PackedVector2Array()
	for i in first+second:
		var p := Vector3(rng.randf(),rng.randf(),rng.randf())
		for c: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			at.append(p)
			uv.append(c)
			kind.append(Vector2(0. if i<first else 1.,0.))
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = at
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_TEX_UV2] = kind
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	shape.custom_aabb = AABB(Vector3(-2000,-500,-2000),Vector3(4000,1000,4000))
	var node := MeshInstance3D.new()
	node.mesh = shape
	var paint := ShaderMaterial.new()
	paint.shader = load(shader)
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.visible = false
	# 반사 상자와 지붕 지도에는 찍히지 않는다.
	node.layers = HareCover.SCREEN
	add_child(node)
	return node
