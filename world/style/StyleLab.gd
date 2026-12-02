extends Node3D
## 화풍 비교 견본: 같은 모양(assets/style/vignette.glb)에 A 선+면 / B 손그림 / C 사실풍 재질·빛을 입힌다.
##   godot --path . --windowed --resolution 1600x900 res://world/style/StyleLab.tscn -- --style=A --out=/abs/dir
## --out 이 있으면 샷을 모두 찍고 끝낸다. 없으면 1~4 키로 샷, F1/F2/F3 로 화풍 전환.

const SHOTS := [
	{"name": "1_다리건너", "pos": Vector3(-3.7, 1.55, -8.8), "at": Vector3(5.2, 3.1, 3.0), "fov": 50.0},
	{"name": "2_다리위", "pos": Vector3(0.2, 1.55, -0.5), "at": Vector3(5.6, 3.6, 4.6), "fov": 55.0},
	{"name": "3_가운데단", "pos": Vector3(4.6, 4.85, 7.0), "at": Vector3(0.0, 1.0, -4.0), "fov": 55.0},
	{"name": "4_현관", "pos": Vector3(4.7, 4.85, 8.4), "at": Vector3(8.0, 4.7, 3.4), "fov": 52.0},
]
const CC0 := "res://assets/textures/cc0/"

# 기본 색(A·B 공통 바탕). 꼭짓점 색이 돌·판마다 곱해진다.
const BASE := {
	"road": Color(0.36, 0.37, 0.40), "paint": Color(0.92, 0.92, 0.88), "dirt": Color(0.62, 0.54, 0.42),
	"grass": Color(0.47, 0.55, 0.30), "hill": Color(0.40, 0.48, 0.30), "stone": Color(0.66, 0.63, 0.57),
	"stone_cut": Color(0.75, 0.73, 0.69), "mortar": Color(0.33, 0.31, 0.28), "concrete": Color(0.68, 0.67, 0.64),
	"concrete_pole": Color(0.74, 0.73, 0.70), "plaster": Color(0.93, 0.91, 0.86), "plaster_grey": Color(0.70, 0.69, 0.65),
	"wood": Color(0.44, 0.32, 0.22), "wood_dark": Color(0.20, 0.15, 0.12), "roof_tile": Color(0.34, 0.36, 0.40),
	"tin": Color(0.58, 0.27, 0.19), "metal_dark": Color(0.17, 0.25, 0.22), "metal_light": Color(0.80, 0.81, 0.80),
	"metal_gutter": Color(0.46, 0.48, 0.46), "glass": Color(0.20, 0.25, 0.29), "interior": Color(0.07, 0.06, 0.05),
	"water": Color(0.24, 0.38, 0.40), "bark": Color(0.30, 0.24, 0.19), "leaf": Color(0.46, 0.56, 0.30),
	"leaf_autumn": Color(0.92, 0.66, 0.36), "fruit": Color(0.95, 0.45, 0.10), "grass_blade": Color(0.47, 0.56, 0.26),
	"leaf_fallen": Color(0.78, 0.60, 0.38), "pebble": Color(0.62, 0.60, 0.56), "pipe": Color(0.12, 0.12, 0.12),
	"porcelain": Color(0.90, 0.90, 0.88), "pot": Color(0.64, 0.37, 0.25), "cloth": Color(0.92, 0.92, 0.90),
	"stripe": Color(0.92, 0.76, 0.16), "lamp": Color(0.95, 0.95, 0.90), "wire": Color(0.07, 0.07, 0.07),
	"card_leaf": Color(0.46, 0.56, 0.30), "card_leaf_autumn": Color(0.92, 0.66, 0.36), "cloud": Color(0.97, 0.97, 0.98),
}
# 꼭짓점 색을 얼마나 쓸지(잎은 색 자체가 꼭짓점에 있음)
const VAR := {"cloud": 0.0, "card_leaf": 1.0, "card_leaf_autumn": 1.0, "leaf": 1.0, "leaf_autumn": 1.0, "leaf_fallen": 1.0, "cloth": 1.0, "grass_blade": 0.8, "hill": 0.0, "water": 0.0}

# 화풍마다 감출 것: A는 잎 카드 없이 덩어리만, C는 구름 덩어리 대신 하늘만
const HIDE := {"A": ["card_leaf", "card_leaf_autumn"], "B": [], "C": ["cloud"]}

var style := "A"
var out_dir := ""
var shot := 0
var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment
var post: MeshInstance3D
var scene_root: Node3D
var brush: Texture2D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--style="): style = a.substr(8)
		elif a.begins_with("--out="): out_dir = a.substr(6)
	brush = load("res://assets/style/brush.png")
	scene_root = load("res://assets/style/vignette.glb").instantiate()
	add_child(scene_root)
	cam = Camera3D.new()
	cam.far = 800.0
	cam.near = 0.05
	add_child(cam)
	cam.current = true
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)
	# 늦가을 오후 3시 반: 서남서, 고도 22도
	var az := deg_to_rad(232.0)
	var el := deg_to_rad(22.0)
	var to_sun := Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el))
	sun.look_at_from_position(Vector3.ZERO, -to_sun, Vector3.UP)
	env = Environment.new()
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	RenderingServer.directional_shadow_atlas_set_size(8192, true)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	apply_style(style)
	_place(0)
	if out_dir != "":
		_shots.call_deferred()


func _place(i: int) -> void:
	shot = i
	var s: Dictionary = SHOTS[i]
	cam.position = s.pos
	cam.look_at(s.at, Vector3.UP)
	cam.fov = s.fov


func _shots() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	for f in 40: await get_tree().process_frame
	for i in SHOTS.size():
		_place(i)
		for f in (90 if style == "C" else 20): await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/%s_%s.png" % [out_dir, style, SHOTS[i].name])
	print("STYLELAB done ", style)
	get_tree().quit()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed:
		var k: int = e.keycode
		if k >= KEY_1 and k <= KEY_4: _place(k - KEY_1)
		elif k == KEY_F1: apply_style("A")
		elif k == KEY_F2: apply_style("B")
		elif k == KEY_F3: apply_style("C")


# ------------------------------------------------------------------ 공통
func _meshes() -> Array:
	return scene_root.find_children("*", "MeshInstance3D", true, false)


func _kind(mi: MeshInstance3D, s: int) -> String:
	var m := mi.mesh.surface_get_material(s)
	if m != null and m.resource_name != "": return m.resource_name
	return String(mi.name)


func apply_style(st: String) -> void:
	style = st
	if post != null:
		post.queue_free()
		post = null
	env.adjustment_enabled = false
	env.sdfgi_enabled = false
	env.ssil_enabled = false
	env.ssr_enabled = false
	env.volumetric_fog_enabled = false
	env.glow_enabled = false
	match st:
		"A": _style_a()
		"B": _style_b()
		"C": _style_c()
	for mi: MeshInstance3D in _meshes():
		for s in mi.mesh.get_surface_count():
			var k := _kind(mi, s)
			mi.set_surface_override_material(s, _mat(st, k))
		var k0 := _kind(mi, 0)
		mi.visible = not (k0 in HIDE.get(st, []))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if k0 in ["water", "hill", "leaf_fallen", "paint", "cloud"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _sky(top: Color, hor: Color, energy := 1.0, sun_disk := true) -> void:
	var sky := Sky.new()
	var m := ProceduralSkyMaterial.new()
	m.sky_top_color = top
	m.sky_horizon_color = hor
	m.ground_horizon_color = hor
	m.ground_bottom_color = hor.darkened(0.3)
	m.sky_curve = 0.12
	m.sky_energy_multiplier = energy
	m.ground_energy_multiplier = energy
	if not sun_disk: m.sun_angle_max = 0.0
	sky.sky_material = m
	env.sky = sky
	env.background_mode = Environment.BG_SKY


func _post(code: String, params := {}) -> void:
	post = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	post.mesh = q
	post.extra_cull_margin = 16384.0
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	m.render_priority = 100
	for k in params: m.set_shader_parameter(k, params[k])
	post.material_override = m
	cam.add_child(post)


func _mat(st: String, k: String) -> Material:
	match st:
		"A": return _mat_a(k)
		"B": return _mat_b(k)
		_: return _mat_c(k)


# ------------------------------------------------------------------ A 선+면
const TOON := """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 base : source_color;
uniform float var_amt = 0.6;
uniform vec3 hi : source_color = vec3(1.0);
uniform float band2 = 0.0;
uniform float emit = 0.0;
void fragment() {
	ALBEDO = base * mix(vec3(1.0), COLOR.rgb, var_amt);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = ALBEDO * emit;
}
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float sh = smoothstep(0.45, 0.55, ATTENUATION);
	float l = smoothstep(0.0, 0.05, ndl) * sh;
	float l2 = smoothstep(0.55, 0.6, ndl) * sh * band2;   // 빛 정면 쪽 한 칸 더 밝게
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (l + 0.18 * l2) * hi;
}
"""

const WATER_A := """
shader_type spatial;
render_mode cull_disabled, specular_disabled, unshaded;
uniform vec3 deep : source_color = vec3(0.22, 0.36, 0.39);
uniform vec3 lite : source_color = vec3(0.62, 0.78, 0.80);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	// 흐름 방향(z)으로 길게 늘인 밝은 줄무늬
	vec2 p = vec2(wp.x * 7.0, wp.z * 0.9);
	vec2 i = floor(p);
	float s = step(0.86, h(i)) * step(0.25, fract(p.y)) * step(fract(p.y), 0.85);
	float edge = smoothstep(0.85, 1.15, abs(wp.x));
	ALBEDO = mix(deep, lite, max(s * 0.75, edge * 0.35));
}
"""

const OUTLINE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D DEPTH_T : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D NRM : hint_normal_roughness_texture, filter_nearest, repeat_disable;
uniform vec3 line_color : source_color = vec3(0.13, 0.11, 0.14);
uniform float width = 1.3;
uniform float depth_thr = 0.05;
uniform float normal_thr = 0.35;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
float inv_d(vec2 uv, mat4 ip) {
	float d = texture(DEPTH_T, uv).r;
	vec4 v = ip * vec4(uv * 2.0 - 1.0, d, 1.0);
	return v.w / -v.z;   // 1/깊이: 평면에선 화면 위에서 곧게 변함
}
vec3 nr(vec2 uv) { return texture(NRM, uv).xyz * 2.0 - 1.0; }
void fragment() {
	vec2 px = width / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	float c = inv_d(uv, INV_PROJECTION_MATRIX);
	float l = inv_d(uv - vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float r = inv_d(uv + vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float u = inv_d(uv - vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float d = inv_d(uv + vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float lap = (abs(l + r - 2.0 * c) + abs(u + d - 2.0 * c)) / max(c, 1e-5);
	float e_d = smoothstep(depth_thr, depth_thr * 2.0, lap);
	vec3 n = nr(uv);
	float nd = max(max(1.0 - dot(n, nr(uv + vec2(px.x, 0.0))), 1.0 - dot(n, nr(uv - vec2(px.x, 0.0)))),
				   max(1.0 - dot(n, nr(uv + vec2(0.0, px.y))), 1.0 - dot(n, nr(uv - vec2(0.0, px.y)))));
	float e_n = smoothstep(normal_thr, normal_thr + 0.25, nd);
	float dist = 1.0 / max(c, 1e-5);
	float fade = 1.0 - 0.75 * smoothstep(25.0, 140.0, dist);
	float e = max(e_d, e_n * (1.0 - smoothstep(30.0, 70.0, dist)));
	if (dist > 600.0) e = 0.0;
	ALBEDO = line_color;
	ALPHA = clamp(e * fade, 0.0, 1.0);
}
"""


func _style_a() -> void:
	_sky(Color(0.30, 0.52, 0.86), Color(0.78, 0.87, 0.96), 1.0, false)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.60, 0.66, 0.92)
	env.ambient_light_energy = 0.62
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.2
	env.ssao_light_affect = 0.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.80, 0.87, 0.96)
	env.fog_density = 0.0035
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.0
	sun.light_color = Color(1.0, 0.92, 0.80)
	sun.light_energy = 0.62
	sun.shadow_blur = 0.3
	sun.light_angular_distance = 0.0
	_post(OUTLINE)


func _mat_a(k: String) -> Material:
	var sh := Shader.new()
	if k == "water":
		sh.code = WATER_A
		var mw := ShaderMaterial.new()
		mw.shader = sh
		return mw
	sh.code = TOON
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("base", BASE.get(k, Color(0.7, 0.7, 0.7)))
	m.set_shader_parameter("var_amt", VAR.get(k, 0.6))
	m.set_shader_parameter("band2", 1.0 if k in ["plaster", "stone", "stone_cut", "wood", "leaf", "leaf_autumn"] else 0.0)
	if k == "glass":
		m.set_shader_parameter("emit", 0.25)
	return m


# ------------------------------------------------------------------ B 손그림
const PAINT := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D brush : filter_linear_mipmap, repeat_enable;
uniform vec3 base : source_color;
uniform vec3 base2 : source_color;
uniform float var_amt = 0.6;
uniform float scale = 0.5;
uniform vec4 chan = vec4(0.4, 0.6, 0.0, 0.15);
uniform float strength = 1.0;
uniform float spec = 0.0;
uniform float hue = 0.6;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
vec4 tri(vec3 p, vec3 n, float s) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	return texture(brush, p.zy * s) * w.x + texture(brush, p.xz * s) * w.y + texture(brush, p.xy * s) * w.z;
}
void fragment() {
	vec4 t = tri(wp, wn, scale);
	float big = texture(brush, wp.xz * 0.025 + wp.y * 0.01).r;
	float m = dot(t - 0.5, chan) * 2.0;
	vec3 c = mix(base, base2, smoothstep(0.32, 0.68, big));
	c *= mix(vec3(1.0), COLOR.rgb, var_amt);
	c *= 1.0 + m * strength;
	float hs = (t.g - 0.5) * 2.0 * hue;
	c += vec3(0.05, 0.0, -0.05) * hs;
	ALBEDO = clamp(c, 0.0, 1.0);
	ROUGHNESS = 1.0;
	SPECULAR = spec;
}
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float sh = smoothstep(0.15, 0.85, ATTENUATION);
	float l = smoothstep(-0.05, 0.4, ndl) * sh;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * l;
}
"""

const KUWAHARA := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D SCREEN : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D brush : filter_linear_mipmap, repeat_enable;
uniform int radius = 4;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	// 붓결처럼 칸을 살짝 흔듦
	vec2 jit = (texture(brush, uv * VIEWPORT_SIZE / 700.0).gb - 0.5) * px * 3.0;
	vec3 m[4];
	vec3 s[4];
	for (int q = 0; q < 4; q++) { m[q] = vec3(0.0); s[q] = vec3(0.0); }
	float n = float((radius + 1) * (radius + 1));
	for (int j = -radius; j <= radius; j++) {
		for (int i = -radius; i <= radius; i++) {
			vec3 c = texture(SCREEN, uv + jit + vec2(float(i), float(j)) * px).rgb;
			c = c / (1.0 + c);
			vec3 c2 = c * c;
			if (i <= 0 && j <= 0) { m[0] += c; s[0] += c2; }
			if (i >= 0 && j <= 0) { m[1] += c; s[1] += c2; }
			if (i <= 0 && j >= 0) { m[2] += c; s[2] += c2; }
			if (i >= 0 && j >= 0) { m[3] += c; s[3] += c2; }
		}
	}
	float best = 1e9;
	vec3 col = vec3(0.0);
	for (int q = 0; q < 4; q++) {
		vec3 mu = m[q] / n;
		vec3 v = abs(s[q] / n - mu * mu);
		float sv = v.r + v.g + v.b;
		if (sv < best) { best = sv; col = mu; }
	}
	col = col / max(1.0 - col, vec3(0.02));
	float g = texture(brush, uv * VIEWPORT_SIZE / 512.0).a;
	col *= 0.95 + 0.1 * g;
	vec2 vv = uv - 0.5;
	col *= 1.0 - 0.25 * dot(vv, vv);
	ALBEDO = col;
}
"""


func _style_b() -> void:
	_sky(Color(0.38, 0.56, 0.84), Color(0.93, 0.89, 0.82), 1.0, false)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.56, 0.60, 0.86)
	env.ambient_light_energy = 0.6
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.ssao_enabled = true
	env.ssao_radius = 1.0
	env.ssao_intensity = 1.6
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.88, 0.87, 0.88)
	env.fog_density = 0.0035
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.05
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	sun.light_color = Color(1.0, 0.88, 0.72)
	sun.light_energy = 0.66
	sun.shadow_blur = 2.5
	sun.light_angular_distance = 0.0
	_post(KUWAHARA, {"brush": brush, "radius": 5})


const PAINT_SET := {
	# kind: [base2 차이, 비늘 크기 scale, chan(R큰얼룩 G붓 B가로붓 A결), 세기]
	"stone": [Color(0.58, 0.60, 0.62), 0.35, Vector4(0.6, 0.25, 0.25, 0.0), 0.45],
	"stone_cut": [Color(0.72, 0.70, 0.64), 0.3, Vector4(0.6, 0.2, 0.25, 0.0), 0.35],
	"pebble": [Color(0.55, 0.55, 0.56), 0.6, Vector4(0.6, 0.3, 0.0, 0.0), 0.4],
	"plaster": [Color(0.96, 0.92, 0.84), 0.5, Vector4(0.5, 0.4, 0.0, 0.1), 0.25],
	"plaster_grey": [Color(0.66, 0.68, 0.70), 0.5, Vector4(0.5, 0.5, 0.0, 0.1), 0.5],
	"wood": [Color(0.38, 0.28, 0.21), 1.4, Vector4(0.2, 0.2, 0.8, 0.1), 0.6],
	"wood_dark": [Color(0.24, 0.17, 0.13), 1.4, Vector4(0.2, 0.2, 0.7, 0.1), 0.6],
	"roof_tile": [Color(0.30, 0.34, 0.42), 0.8, Vector4(0.5, 0.5, 0.2, 0.1), 0.6],
	"road": [Color(0.40, 0.40, 0.45), 0.25, Vector4(0.6, 0.2, 0.3, 0.0), 0.3],
	"dirt": [Color(0.70, 0.56, 0.40), 0.35, Vector4(0.5, 0.4, 0.0, 0.0), 0.5],
	"grass": [Color(0.55, 0.58, 0.30), 0.4, Vector4(0.5, 0.7, 0.0, 0.1), 0.9],
	"hill": [Color(0.48, 0.50, 0.32), 0.08, Vector4(0.6, 0.6, 0.0, 0.0), 0.8],
	"leaf": [Color(0.52, 0.60, 0.30), 0.9, Vector4(0.4, 0.8, 0.0, 0.0), 1.0],
	"leaf_autumn": [Color(0.96, 0.58, 0.30), 0.9, Vector4(0.4, 0.8, 0.0, 0.0), 1.0],
	"tin": [Color(0.50, 0.30, 0.22), 1.0, Vector4(0.5, 0.4, 0.3, 0.1), 0.7],
	"concrete": [Color(0.64, 0.64, 0.62), 0.35, Vector4(0.6, 0.3, 0.0, 0.0), 0.35],
	"mortar": [Color(0.30, 0.30, 0.28), 1.0, Vector4(0.5, 0.5, 0.0, 0.1), 0.6],
}

const WATER_B := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D brush : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.20, 0.34, 0.38);
uniform vec3 sky : source_color = vec3(0.70, 0.80, 0.86);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec4 t = texture(brush, vec2(wp.z * 0.12, wp.x * 0.35));
	float st = smoothstep(0.55, 0.8, t.b);
	float edge = smoothstep(0.7, 1.15, abs(wp.x));
	vec3 c = mix(deep, sky, st * 0.6 + edge * 0.2);
	c *= 0.9 + 0.2 * t.r;
	ALBEDO = c;
	ROUGHNESS = 0.4;
	SPECULAR = 0.6;
}
"""


func _mat_b(k: String) -> Material:
	var sh := Shader.new()
	var m := ShaderMaterial.new()
	if k == "water":
		sh.code = WATER_B
		m.shader = sh
		m.set_shader_parameter("brush", brush)
		return m
	sh.code = PAINT
	m.shader = sh
	var b: Color = BASE.get(k, Color(0.7, 0.7, 0.7))
	var p: Array = PAINT_SET.get(k, [b.lightened(0.04), 0.8, Vector4(0.4, 0.5, 0.0, 0.1), 0.5])
	m.set_shader_parameter("brush", brush)
	m.set_shader_parameter("base", b)
	m.set_shader_parameter("base2", p[0])
	m.set_shader_parameter("scale", p[1])
	m.set_shader_parameter("chan", p[2])
	m.set_shader_parameter("strength", p[3])
	m.set_shader_parameter("var_amt", VAR.get(k, 0.5))
	if k == "glass": m.set_shader_parameter("spec", 0.8)
	return m


# ------------------------------------------------------------------ C 사실풍
func _style_c() -> void:
	_sky(Color(0.28, 0.48, 0.80), Color(0.72, 0.80, 0.88), 1.0, true)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.ssao_enabled = true
	env.ssao_radius = 1.0
	env.ssao_intensity = 2.0
	env.ssil_enabled = true
	env.ssr_enabled = true
	env.ssr_max_steps = 96
	env.sdfgi_enabled = true
	env.sdfgi_use_occlusion = true
	env.sdfgi_energy = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.70, 0.78, 0.88)
	env.fog_density = 0.0035
	env.fog_sky_affect = 0.1
	env.fog_aerial_perspective = 0.5
	sun.light_color = Color(1.0, 0.90, 0.78)
	sun.light_energy = 2.6
	sun.shadow_blur = 1.0
	sun.light_angular_distance = 0.6


# [폴더, 색 곱, 한 장이 덮는 길이(m), 거칠기 곱, 법선 세기]
const PBR := {
	"stone": ["Concrete034", Color(0.80, 0.74, 0.64), 0.9, 1.0, 1.4],
	"stone_cut": ["Concrete034", Color(0.92, 0.90, 0.85), 1.2, 1.0, 0.8],
	"pebble": ["Concrete034", Color(0.75, 0.72, 0.66), 0.4, 1.0, 1.0],
	"mortar": ["Concrete048", Color(0.45, 0.42, 0.38), 1.0, 1.0, 1.0],
	"concrete": ["Concrete048", Color(0.95, 0.95, 0.95), 2.0, 1.0, 1.0],
	"concrete_pole": ["Concrete048", Color(1.0, 1.0, 1.0), 1.5, 1.0, 0.6],
	"road": ["Concrete034", Color(0.42, 0.43, 0.46), 1.4, 1.0, 1.5],
	"dirt": ["Ground037", Color(0.90, 0.74, 0.62), 2.0, 1.0, 1.0],
	"grass": ["Ground037", Color(1.0, 1.0, 1.0), 2.5, 1.0, 1.0],
	"hill": ["Ground037", Color(0.85, 0.9, 0.8), 12.0, 1.0, 0.5],
	"plaster": ["Plaster001", Color(1.0, 0.99, 0.96), 1.5, 1.0, 1.0],
	"plaster_grey": ["Plaster001", Color(0.74, 0.73, 0.70), 1.5, 1.0, 1.2],
	"wood": ["Wood098", Color(0.62, 0.50, 0.42), 1.2, 1.0, 1.0],
	"wood_dark": ["Wood098", Color(0.34, 0.27, 0.23), 1.0, 1.0, 1.0],
	"bark": ["Wood098", Color(0.42, 0.36, 0.32), 0.5, 1.0, 1.5],
	"roof_tile": ["RoofingTiles013A", Color(1.15, 1.18, 1.25), 3.0, 0.9, 0.0],
	"tin": ["CorrugatedSteel005", Color(0.95, 0.55, 0.45), 1.5, 1.0, 0.6],
	"metal_dark": ["Metal064", Color(0.35, 0.50, 0.45), 1.0, 1.0, 0.6],
	"metal_gutter": ["Metal064", Color(0.7, 0.72, 0.7), 1.0, 1.0, 0.3],
}


func _tex(set_name: String, suffix: String) -> Texture2D:
	var p := "%s%s/%s_1K-JPG_%s.jpg" % [CC0, set_name, set_name, suffix]
	return load(p) if ResourceLoader.exists(p) else null


func _mat_c(k: String) -> Material:
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	if PBR.has(k):
		var p: Array = PBR[k]
		m.albedo_texture = _tex(p[0], "Color")
		m.albedo_color = p[1]
		var rt := _tex(p[0], "Roughness")
		if rt != null:
			m.roughness_texture = rt
			m.roughness = p[3]
		if p[4] > 0.0:
			var nt := _tex(p[0], "NormalGL")
			if nt != null:
				m.normal_enabled = true
				m.normal_texture = nt
				m.normal_scale = p[4]
		var ao := _tex(p[0], "AmbientOcclusion")
		if ao != null:
			m.ao_enabled = true
			m.ao_texture = ao
		var mt := _tex(p[0], "Metalness")
		if mt != null and k in ["metal_dark", "metal_gutter"]:
			m.metallic_texture = mt
			m.metallic = 1.0
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_triplanar_sharpness = 4.0
		m.uv1_scale = Vector3.ONE / float(p[2])
		if k == "stone":   # 석축 돌 사이 습기
			m.roughness = 0.95
		return m
	var b: Color = BASE.get(k, Color(0.7, 0.7, 0.7))
	m.albedo_color = b
	m.roughness = 0.8
	match k:
		"card_leaf", "card_leaf_autumn":
			m.roughness = 0.65
			m.backlight_enabled = true
			m.backlight = Color(0.45, 0.4, 0.15)
			m.albedo_color = b * Color(0.9, 0.9, 0.85)
		"leaf", "leaf_autumn", "grass_blade":
			m.albedo_color = b * Color(0.85, 0.85, 0.85)
			m.roughness = 0.7
			m.backlight_enabled = true
			m.backlight = Color(0.35, 0.3, 0.1)
			var n := NoiseTexture2D.new()
			var fn := FastNoiseLite.new()
			fn.noise_type = FastNoiseLite.TYPE_CELLULAR
			fn.frequency = 0.08
			n.noise = fn
			n.seamless = true
			n.as_normal_map = true
			n.bump_strength = 6.0
			m.normal_enabled = true
			m.normal_texture = n
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3.ONE * 2.5
			if k != "grass_blade":
				m.albedo_color = b * Color(0.45, 0.45, 0.4)
				m.grow = true
				m.grow_amount = -0.05
				var a := NoiseTexture2D.new()
				var fa := FastNoiseLite.new()
				fa.noise_type = FastNoiseLite.TYPE_CELLULAR
				fa.frequency = 0.08
				fa.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
				a.noise = fa
				a.seamless = true
				var gr := Gradient.new()
				gr.set_color(0, Color(1, 1, 1, 1))
				gr.set_color(1, Color(1, 1, 1, 0))
				a.color_ramp = gr
				m.albedo_texture = a
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				m.alpha_scissor_threshold = 0.35
		"water":
			m.vertex_color_use_as_albedo = false
			m.albedo_color = Color(0.10, 0.16, 0.15, 0.8)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.04
			m.metallic_specular = 0.6
			var wn := NoiseTexture2D.new()
			var fw := FastNoiseLite.new()
			fw.frequency = 0.05
			wn.noise = fw
			wn.seamless = true
			wn.as_normal_map = true
			wn.bump_strength = 3.0
			m.normal_enabled = true
			m.normal_texture = wn
			m.normal_scale = 0.4
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3(0.25, 0.25, 0.08)
		"glass":
			m.albedo_color = Color(0.05, 0.06, 0.07)
			m.roughness = 0.03
			m.metallic_specular = 0.8
		"metal_light":
			m.metallic = 0.85
			m.roughness = 0.38
			m.albedo_color = Color(0.78, 0.80, 0.80)
		"fruit":
			m.roughness = 0.35
		"leaf_fallen":
			m.roughness = 0.9
		"paint":
			m.roughness = 0.6
		"lamp":
			m.emission_enabled = true
			m.emission = Color(1, 1, 0.95)
			m.emission_energy_multiplier = 0.3
	return m
