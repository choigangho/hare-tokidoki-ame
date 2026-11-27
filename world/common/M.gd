class_name M
## Shared material cache for world builders (concrete, steel, glass, paint…).
## Materials are created once and shared, so meshes batch well.

static var _c := {}

static func _concrete(key: String, base: Color, streaks := 1.0, formwork := 0.6, rough := 0.9, grime := 1.0) -> ShaderMaterial:
	if _c.has(key): return _c[key]
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/common/concrete.gdshader")
	m.set_shader_parameter("base", base)
	m.set_shader_parameter("streaks", streaks)
	m.set_shader_parameter("formwork", formwork)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("grime", grime)
	_c[key] = m
	return m

static func _std(key: String, col: Color, rough := 0.6, metal := 0.0, emissive := Color.BLACK, emit_e := 0.0) -> StandardMaterial3D:
	if _c.has(key): return _c[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emissive
		m.emission_energy_multiplier = emit_e
	_c[key] = m
	return m

static func concrete() -> Material: return _concrete("concrete", Color(0.62, 0.61, 0.58))
static func concrete_dark() -> Material: return _concrete("concrete_dark", Color(0.5, 0.5, 0.48), 1.2)
static func concrete_new() -> Material: return _concrete("concrete_new", Color(0.7, 0.69, 0.66), 0.3, 0.3, 0.85, 0.4)
static func paving() -> Material: return _concrete("paving", Color(0.55, 0.54, 0.52), 0.0, 0.0, 0.85, 0.8)
static func asphalt() -> Material: return _concrete("asphalt", Color(0.22, 0.22, 0.23), 0.0, 0.0, 0.8, 0.6)
static func ballast() -> Material: return _concrete("ballast", Color(0.45, 0.42, 0.39), 0.0, 0.0, 1.0, 1.4)
static func steel() -> Material: return _std("steel", Color(0.55, 0.56, 0.58), 0.45, 0.8)
static func rail() -> Material: return _std("rail", Color(0.42, 0.38, 0.35), 0.35, 0.9)
static func rust() -> Material: return _std("rust", Color(0.36, 0.22, 0.14), 0.85, 0.3)
static func dark() -> Material: return _std("dark", Color(0.06, 0.06, 0.065), 0.8)
static func black() -> Material: return _std("black", Color(0.01, 0.01, 0.01), 1.0)
static func wood_sleeper() -> Material: return _std("sleeper", Color(0.48, 0.46, 0.43), 0.9)
static func wire() -> Material: return _std("wire", Color(0.12, 0.11, 0.1), 0.5, 0.6)
static func paint(c: Color, rough := 0.5) -> Material: return _std("paint_%s_%.2f" % [c.to_html(), rough], c, rough)
static func glass_dark() -> Material:
	if _c.has("glass_dark"): return _c["glass_dark"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.07, 0.08)
	m.roughness = 0.05
	m.metallic = 0.4
	m.metallic_specular = 0.9
	_c["glass_dark"] = m
	return m
static func lamp(c: Color, e := 3.0) -> Material: return _std("lamp_%s_%.1f" % [c.to_html(), e], c, 0.5, 0.0, c, e)
