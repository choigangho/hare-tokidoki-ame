extends Node3D
## 붓질 화풍 시험 골목. 실행: godot --path . -- --shot 이름 --cam x,y,z,방위,위아래,화각 --size 1080x1080

const EYE := Vector3(0.0, 2.5, 0.0)
var cam: Camera3D
var args: Dictionary = {}

func _ready() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	for i in range(0, a.size() - 1):
		if a[i].begins_with("--"): args[a[i].substr(2)] = a[i + 1]
	RenderingServer.global_shader_parameter_add("stroke_tex", RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, _tex("stroke", true))
	RenderingServer.global_shader_parameter_add("wind_time", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)
	_build(); _light()
	cam = Camera3D.new(); cam.near = 0.05; cam.far = 1500.0; add_child(cam); cam.make_current(); _place(str(args.get("cam", "0,2.5,0,0,0,90")))
	if args.has("brush"):
		var layer := CanvasLayer.new(); var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT)
		var m := ShaderMaterial.new(); m.shader = load("res://post.gdshader") as Shader; m.set_shader_parameter("radius", float(str(args.get("brush", "3")))); r.material = m
		layer.add_child(r); add_child(layer)
	if args.has("size"):
		var s: PackedStringArray = str(args["size"]).split("x"); get_window().size = Vector2i(int(s[0]), int(s[1]))
	if args.has("shot"): _shoot()
	elif args.has("walk"): _walk()

func _tex(n: String, mip: bool) -> ImageTexture:
	var im := Image.load_from_file(ProjectSettings.globalize_path("res://made/%s.png" % n))
	if mip: im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _build() -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://made/mesh.json"))
	for k: String in info:
		var n: int = int(info[k]); var f := FileAccess.open("res://made/%s.bin" % k, FileAccess.READ); var arr: Array = []; arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array(); arr[Mesh.ARRAY_NORMAL] = f.get_buffer(n * 12).to_vector3_array()
		arr[Mesh.ARRAY_COLOR] = f.get_buffer(n * 16).to_color_array(); arr[Mesh.ARRAY_TEX_UV] = f.get_buffer(n * 8).to_vector2_array(); arr[Mesh.ARRAY_TEX_UV2] = f.get_buffer(n * 8).to_vector2_array()
		if k in ["paint", "wire", "trim", "ink"]: arr[Mesh.ARRAY_TANGENT] = f.get_buffer(n * 16).to_float32_array()
		var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var m := ShaderMaterial.new(); m.shader = load("res://%s.gdshader" % ("paint" if k in ["wire", "trim", "cast"] else k)) as Shader
		if k == "leaf": m.set_shader_parameter("leaf_tex", _tex("leaf", true))
		if k in ["paint", "wire", "trim"]: m.set_shader_parameter("streak", _tex("streak", true))
		var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = m; add_child(mi)
		if k == "trim": mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if k == "ink": mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visible = not args.has("noink")
		if k == "cast": mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

func _light() -> void:
	var sun := DirectionalLight3D.new(); sun.look_at_from_position(Vector3.ZERO, Vector3(-0.37, -0.80, -0.47)); sun.light_color = Color(1.0, 0.935, 0.80); sun.light_energy = 1.0
	sun.shadow_enabled = true; sun.directional_shadow_max_distance = 45.0; sun.directional_shadow_split_1 = 0.12; sun.directional_shadow_split_2 = 0.28; sun.directional_shadow_split_3 = 0.55; sun.shadow_bias = 0.02; sun.shadow_normal_bias = 0.6; sun.shadow_blur = 0.45
	add_child(sun)
	var e := Environment.new(); var sm := ShaderMaterial.new(); sm.shader = load("res://sky.gdshader") as Shader; sm.set_shader_parameter("sky_tex", _tex("sky", false))
	var sky := Sky.new(); sky.sky_material = sm; e.background_mode = Environment.BG_SKY; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_DEPTH; e.fog_light_color = Color(0.78, 0.84, 0.78); e.fog_depth_begin = 6.0; e.fog_depth_end = 420.0; e.fog_depth_curve = 0.46; e.fog_density = 0.86; e.fog_sky_affect = 0.0
	e.glow_enabled = true; e.glow_intensity = 0.35; e.glow_bloom = 0.04; e.glow_hdr_threshold = 0.95; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)

func _place(s: String) -> void:
	var v: PackedFloat64Array = s.split_floats(","); cam.position = Vector3(v[0], v[1], v[2]); cam.rotation_degrees = Vector3(v[4], -v[3], 0.0); cam.fov = v[5]

func _shoot() -> void:
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(args["shot"])); print("[붓질] ", args["shot"]); OS.kill(OS.get_process_id())

## 찍는 카메라 길: 골목 아래에서 갈림길 앞까지 천천히 걸음. --walk 폴더 --count 장수 --from 첫장 --to 끝장 (시간은 장수로만 흘러 나눠 찍어도 이어짐)
func _walk() -> void:
	var n: int = int(str(args.get("count", "144"))); var a: int = int(str(args.get("from", "0"))); var b: int = int(str(args.get("to", str(n))))
	for i in range(a - 3, b):
		var t: float = clampf(float(i) / float(n - 1), 0.0, 1.0); var s: float = lerpf(t, smoothstep(0.0, 1.0, t), 0.6)
		var d: float = lerpf(-2.6, 3.3, s); var step: float = d / 0.68 * PI
		cam.position = Vector3(lerpf(0.42, 0.62, s) + sin(step * 0.5) * 0.012, 1.78 + absf(sin(step * 0.5)) * 0.022 - 0.06 * s, -d)
		cam.rotation_degrees = Vector3(lerpf(9.0, 5.0, s), lerpf(13.0, 4.0, smoothstep(0.1, 0.9, t)), 0.0); cam.fov = 62.0
		RenderingServer.global_shader_parameter_set("wind_time", float(i) / 24.0)
		await RenderingServer.frame_post_draw
		if i >= a: get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [str(args["walk"]), i], 0.95)
	print("[붓질] 다 찍음"); OS.kill(OS.get_process_id())


func _process(_dt: float) -> void:
	if not args.has("walk"): RenderingServer.global_shader_parameter_set("wind_time", Time.get_ticks_msec() * 0.001)
