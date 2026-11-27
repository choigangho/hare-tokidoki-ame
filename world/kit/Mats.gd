class_name Mats
extends RefCounted
## Procedural PBR material library for the town, station, school and shrine.
## Generates seamless 512x512 albedo, height->normal, and roughness textures at runtime
## and caches all StandardMaterial3D instances statically.
## Note: uses `Mats.mat(name)` / `Mats.get_mat(name)` rather than `get()` because
## `Object.get(property)` / `GDScript.get()` is reserved in Godot 4.7.

const TEX_SIZE: int = 512
const NOISE_LO: int = 128
const NOISE_HI: int = 256

static var _cache: Dictionary = {}
static var _tex_cache: Dictionary = {}


static func mat(mat_name: String) -> Material:
	if _cache.has(mat_name):
		return _cache[mat_name] as Material
	var built: Material = _build(mat_name)
	_cache[mat_name] = built
	return built


static func get_mat(mat_name: String) -> Material:
	return mat(mat_name)


static func solid_color(col: Color, rough: float = 0.65, metal: float = 0.05) -> StandardMaterial3D:
	var key: String = "_solid_%s_%.2f_%.2f" % [col.to_html(false), rough, metal]
	if _cache.has(key):
		return _cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	_cache[key] = m
	return m


static func colored_fabric(col: Color) -> StandardMaterial3D:
	var key: String = "_fabric_%s" % col.to_html(false)
	if _cache.has(key):
		return _cache[key] as StandardMaterial3D
	var m: StandardMaterial3D = _make_cloth(key, col, col.darkened(0.18), col.lightened(0.08), col.to_rgba32() & 0x7fff, false)
	_cache[key] = m
	return m


static func emissive(col: Color, energy: float = 2.0) -> StandardMaterial3D:
	var key: String = "_emit_%s_%.2f" % [col.to_html(false), energy]
	if _cache.has(key):
		return _cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.25
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	_cache[key] = m
	return m


static func surface_of(mat_name: String) -> String:
	match mat_name:
		"wood_dark", "wood_light", "wood_weathered", "school_floor_wood":
			return "wood"
		"gravel":
			return "gravel"
		"grass", "moss", "dirt":
			return "grass"
		"tile_roof_grey", "tile_roof_blue", "brick_brown", "linoleum_grey":
			return "tile"
		"aluminium", "steel_painted_green", "steel_rust", "shutter_metal", "sheet_metal_roof", "metal_dark":
			return "metal"
		"asphalt", "asphalt_wet":
			return "asphalt"
		_:
			return "concrete"


static func _build(mat_name: String) -> Material:
	match mat_name:
		"plaster_white":
			return _make_stucco(mat_name, Color(0.89, 0.87, 0.82), Color(0.76, 0.73, 0.67), 0.84, 0.10, 1.4, 11, Vector3(0.42, 0.42, 0.42))
		"plaster_cream":
			return _make_stucco(mat_name, Color(0.86, 0.81, 0.71), Color(0.72, 0.66, 0.56), 0.86, 0.10, 1.6, 23, Vector3(0.42, 0.42, 0.42))
		"mortar_grey":
			return _make_stucco(mat_name, Color(0.62, 0.61, 0.58), Color(0.47, 0.46, 0.43), 0.89, 0.09, 3.0, 37, Vector3(0.45, 0.45, 0.45))
		"concrete":
			return _make_concrete(mat_name, Color(0.57, 0.58, 0.56), false, 41)
		"concrete_old":
			return _make_concrete(mat_name, Color(0.46, 0.47, 0.44), true, 53)
		"asphalt":
			return _make_asphalt(mat_name, false, 61)
		"asphalt_wet":
			return _make_asphalt(mat_name, true, 67)
		"curb":
			return _make_curb(mat_name, 73)
		"tile_roof_grey":
			return _make_kawara(mat_name, Color(0.28, 0.30, 0.33), Color(0.36, 0.38, 0.41), 0.56, 0.08, 83)
		"tile_roof_blue":
			return _make_kawara(mat_name, Color(0.15, 0.25, 0.37), Color(0.21, 0.33, 0.47), 0.30, 0.06, 89)
		"sheet_metal_roof":
			return _make_sheet_metal(mat_name, Color(0.34, 0.39, 0.42), 97)
		"wood_dark":
			return _make_wood(mat_name, Color(0.23, 0.17, 0.13), Color(0.16, 0.11, 0.08), 8, 0.78, 103, true)
		"wood_light":
			return _make_wood(mat_name, Color(0.71, 0.55, 0.37), Color(0.58, 0.43, 0.27), 8, 0.68, 109, true)
		"wood_weathered":
			return _make_wood(mat_name, Color(0.45, 0.41, 0.37), Color(0.33, 0.30, 0.26), 8, 0.88, 113, true)
		"school_floor_wood":
			return _make_wood(mat_name, Color(0.64, 0.47, 0.29), Color(0.50, 0.35, 0.20), 12, 0.38, 127, false)
		"aluminium":
			return _make_metal(mat_name, Color(0.72, 0.75, 0.78), 0.80, 0.30, 0.7, 131)
		"steel_painted_green":
			return _make_metal(mat_name, Color(0.23, 0.35, 0.29), 0.28, 0.44, 1.0, 137)
		"steel_rust":
			return _make_rust(mat_name, 149)
		"glass_clear":
			return _make_glass(mat_name, false, 151)
		"glass_frosted":
			return _make_glass(mat_name, true, 157)
		"shutter_metal":
			return _make_shutter(mat_name, 163)
		"brick_brown":
			return _make_brick(mat_name, 173)
		"stone_wall":
			return _make_stone_wall(mat_name, 179)
		"gravel":
			return _make_ground(mat_name, Color(0.51, 0.50, 0.47), Color(0.36, 0.35, 0.33), Color(0.65, 0.63, 0.59), 0.92, 4.8, 0.09, 191)
		"moss":
			return _make_ground(mat_name, Color(0.25, 0.36, 0.17), Color(0.15, 0.23, 0.10), Color(0.34, 0.46, 0.21), 0.94, 3.6, 0.05, 197)
		"grass":
			return _make_ground(mat_name, Color(0.30, 0.43, 0.21), Color(0.20, 0.30, 0.13), Color(0.45, 0.48, 0.25), 0.90, 3.2, 0.08, 211)
		"dirt":
			return _make_ground(mat_name, Color(0.41, 0.33, 0.25), Color(0.29, 0.23, 0.17), Color(0.51, 0.43, 0.33), 0.94, 3.8, 0.06, 223)
		"linoleum_grey":
			return _make_linoleum(mat_name, 229)
		"blackboard":
			return _make_blackboard(mat_name, 233)
		"cloth_noren_blue":
			return _make_cloth(mat_name, Color(0.12, 0.20, 0.33), Color(0.08, 0.14, 0.24), Color(0.18, 0.28, 0.42), 239, true)
		"cloth_noren_red":
			return _make_cloth(mat_name, Color(0.54, 0.16, 0.14), Color(0.40, 0.11, 0.10), Color(0.64, 0.23, 0.19), 241, true)
		"road_line_white":
			return _make_stucco(mat_name, Color(0.84, 0.83, 0.79), Color(0.52, 0.53, 0.54), 0.82, 0.12, 1.8, 251, Vector3(0.5, 0.5, 0.5))
		"metal_dark":
			return _make_metal(mat_name, Color(0.18, 0.19, 0.21), 0.55, 0.42, 0.8, 257)
		"plastic_white":
			return _make_stucco(mat_name, Color(0.82, 0.81, 0.77), Color(0.68, 0.67, 0.63), 0.48, 0.12, 0.8, 263, Vector3(0.6, 0.6, 0.6))
		"post_red":
			return _make_metal(mat_name, Color(0.72, 0.12, 0.10), 0.18, 0.34, 0.7, 269)
		"curtain_cream":
			return _make_cloth(mat_name, Color(0.86, 0.83, 0.75), Color(0.74, 0.70, 0.62), Color(0.92, 0.90, 0.84), 271, false)
		"interior_dark":
			return solid_color(Color(0.06, 0.07, 0.08), 0.95, 0.0)
		"interior_warm":
			return solid_color(Color(0.24, 0.19, 0.14), 0.92, 0.0)
		"leaf_green":
			return _make_ground(mat_name, Color(0.22, 0.38, 0.18), Color(0.13, 0.24, 0.10), Color(0.32, 0.50, 0.24), 0.82, 3.0, 0.07, 277)
		"terracotta":
			return _make_stucco(mat_name, Color(0.64, 0.36, 0.24), Color(0.48, 0.26, 0.17), 0.82, 0.10, 1.8, 281, Vector3(0.8, 0.8, 0.8))
		"laundry_white":
			return _make_cloth(mat_name, Color(0.90, 0.90, 0.88), Color(0.78, 0.79, 0.78), Color(0.96, 0.96, 0.94), 283, true)
		"laundry_blue":
			return _make_cloth(mat_name, Color(0.38, 0.54, 0.70), Color(0.29, 0.42, 0.56), Color(0.49, 0.64, 0.78), 293, true)
		_:
			push_warning("Mats: unknown material '%s', falling back to mortar_grey" % mat_name)
			return mat("mortar_grey")


# ------------------------------------------------------------------ texture primitives

static func _noise_l8(w: int, h: int, seed_val: int, freq: float, octaves: int = 4, ntype: FastNoiseLite.NoiseType = FastNoiseLite.TYPE_SIMPLEX_SMOOTH) -> Image:
	var fnl := FastNoiseLite.new()
	fnl.seed = seed_val
	fnl.frequency = freq
	fnl.noise_type = ntype
	fnl.fractal_type = FastNoiseLite.FRACTAL_FBM
	fnl.fractal_octaves = octaves
	return fnl.get_seamless_image(w, h, false, false, 0.15, true)


## Turns a grayscale L8 noise image into a tinted RGBA8 overlay ready for blend_rect.
static func _tint_overlay(noise_l8: Image, col: Color, alpha_scale: float, invert: bool = false, threshold: float = 0.0) -> Image:
	var w: int = noise_l8.get_width()
	var h: int = noise_l8.get_height()
	var src: PackedByteArray = noise_l8.get_data()
	var dst := PackedByteArray()
	dst.resize(w * h * 4)
	var r_byte: int = clampi(int(col.r * 255.0), 0, 255)
	var g_byte: int = clampi(int(col.g * 255.0), 0, 255)
	var b_byte: int = clampi(int(col.b * 255.0), 0, 255)
	var inv_range: float = 1.0 / maxf(1.0 - threshold, 0.001)
	var n: int = w * h
	for i: int in range(n):
		var v: float = float(src[i]) / 255.0
		if invert:
			v = 1.0 - v
		var a_f: float = clampf((v - threshold) * inv_range, 0.0, 1.0) * alpha_scale
		var o: int = i * 4
		dst[o] = r_byte
		dst[o + 1] = g_byte
		dst[o + 2] = b_byte
		dst[o + 3] = clampi(int(a_f * 255.0), 0, 255)
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, dst)


static func _blend_tiled(dst: Image, tile: Image) -> void:
	var tw: int = tile.get_width()
	var th: int = tile.get_height()
	var dw: int = dst.get_width()
	var dh: int = dst.get_height()
	var rect := Rect2i(0, 0, tw, th)
	var y: int = 0
	while y < dh:
		var x: int = 0
		while x < dw:
			dst.blend_rect(tile, rect, Vector2i(x, y))
			x += tw
		y += th


static func _blend_scaled(dst: Image, src: Image) -> void:
	var sized: Image = src.duplicate() as Image
	if sized.get_width() != dst.get_width() or sized.get_height() != dst.get_height():
		sized.resize(dst.get_width(), dst.get_height(), Image.INTERPOLATE_BILINEAR)
	dst.blend_rect(sized, Rect2i(0, 0, dst.get_width(), dst.get_height()), Vector2i.ZERO)


static func _fill_grad_y(img: Image, x0: int, y0: int, w: int, h: int, c_top: Color, c_bot: Color) -> void:
	var steps: int = mini(h, 12)
	if steps <= 1:
		img.fill_rect(Rect2i(x0, y0, w, h), c_top)
		return
	for i: int in range(steps):
		var sy0: int = y0 + int(floor(float(i) * float(h) / float(steps)))
		var sy1: int = y0 + int(floor(float(i + 1) * float(h) / float(steps)))
		if sy1 <= sy0:
			continue
		var t: float = float(i) / float(steps - 1)
		img.fill_rect(Rect2i(x0, sy0, w, sy1 - sy0), c_top.lerp(c_bot, t))


static func _fill_grad_x(img: Image, x0: int, y0: int, w: int, h: int, c_left: Color, c_right: Color) -> void:
	var steps: int = mini(w, 12)
	if steps <= 1:
		img.fill_rect(Rect2i(x0, y0, w, h), c_left)
		return
	for i: int in range(steps):
		var sx0: int = x0 + int(floor(float(i) * float(w) / float(steps)))
		var sx1: int = x0 + int(floor(float(i + 1) * float(w) / float(steps)))
		if sx1 <= sx0:
			continue
		var t: float = float(i) / float(steps - 1)
		img.fill_rect(Rect2i(sx0, y0, sx1 - sx0, h), c_left.lerp(c_right, t))


static func _finalize_pbr(
	key: String,
	albedo: Image,
	height: Image,
	rough: Image,
	bump_scale: float,
	normal_scale: float,
	metallic: float,
	uv_scale: Vector3,
	triplanar: bool = true
) -> StandardMaterial3D:
	albedo.generate_mipmaps()
	var alb_tex: ImageTexture = ImageTexture.create_from_image(albedo)

	var norm_img: Image = height.duplicate() as Image
	norm_img.bump_map_to_normal_map(bump_scale)
	norm_img.generate_mipmaps(true)
	var norm_tex: ImageTexture = ImageTexture.create_from_image(norm_img)

	rough.generate_mipmaps()
	var rough_tex: ImageTexture = ImageTexture.create_from_image(rough)

	_tex_cache[key + "_a"] = alb_tex
	_tex_cache[key + "_n"] = norm_tex
	_tex_cache[key + "_r"] = rough_tex

	var m := StandardMaterial3D.new()
	m.albedo_texture = alb_tex
	m.normal_enabled = true
	m.normal_texture = norm_tex
	m.normal_scale = normal_scale
	m.roughness = 1.0
	m.roughness_texture = rough_tex
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.metallic = metallic
	if triplanar:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_triplanar_sharpness = 4.0
		m.uv1_scale = uv_scale
	return m


static func _blank(col: Color) -> Image:
	var img: Image = Image.create_empty(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	img.fill(col)
	return img


static func _gray(v: float) -> Color:
	var c: float = clampf(v, 0.0, 1.0)
	return Color(c, c, c, 1.0)


# ------------------------------------------------------------------ material generators

static func _make_stucco(
	key: String,
	base_col: Color,
	stain_col: Color,
	base_rough: float,
	rough_var: float,
	bump_scale: float,
	seed_val: int,
	uv_scale: Vector3
) -> StandardMaterial3D:
	var alb: Image = _blank(base_col)
	var hgt: Image = _blank(_gray(0.5))
	var rgh: Image = _blank(_gray(base_rough))

	var n_lo: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val, 0.035, 4)
	var n_hi: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 100, 0.16, 3)
	var n_streak: Image = _noise_l8(64, NOISE_LO, seed_val + 200, 0.06, 3)

	_blend_scaled(alb, _tint_overlay(n_lo, stain_col, 0.32, false, 0.25))
	_blend_scaled(alb, _tint_overlay(n_streak, stain_col.darkened(0.18), 0.16, false, 0.52))
	_blend_tiled(alb, _tint_overlay(n_hi, base_col.lightened(0.08), 0.18, false, 0.45))
	_blend_tiled(alb, _tint_overlay(n_hi, stain_col.darkened(0.10), 0.16, true, 0.48))

	_blend_scaled(hgt, _tint_overlay(n_lo, Color(0.85, 0.85, 0.85), 0.25, false, 0.15))
	_blend_tiled(hgt, _tint_overlay(n_hi, Color(0.95, 0.95, 0.95), 0.35, false, 0.2))
	_blend_tiled(hgt, _tint_overlay(n_hi, Color(0.08, 0.08, 0.08), 0.30, true, 0.2))

	_blend_scaled(rgh, _tint_overlay(n_lo, _gray(base_rough + rough_var), 0.55, false, 0.2))
	_blend_tiled(rgh, _tint_overlay(n_hi, _gray(base_rough - rough_var), 0.35, true, 0.3))

	return _finalize_pbr(key, alb, hgt, rgh, bump_scale, 0.75, 0.0, uv_scale)


static func _make_concrete(key: String, base_col: Color, aged: bool, seed_val: int) -> StandardMaterial3D:
	var alb: Image = _blank(base_col)
	var hgt: Image = _blank(_gray(0.55))
	var rgh: Image = _blank(_gray(0.88 if aged else 0.82))

	# Formwork panel seams (2x2 grid) + tie-rod holes
	var seam_col: Color = base_col.darkened(0.26)
	for pos_i: int in [0, 256]:
		alb.fill_rect(Rect2i(0, pos_i, TEX_SIZE, 3), seam_col)
		alb.fill_rect(Rect2i(pos_i, 0, 3, TEX_SIZE), seam_col)
		hgt.fill_rect(Rect2i(0, pos_i, TEX_SIZE, 3), _gray(0.22))
		hgt.fill_rect(Rect2i(pos_i, 0, 3, TEX_SIZE), _gray(0.22))
	for py: int in [64, 192, 320, 448]:
		for px: int in [64, 192, 320, 448]:
			alb.fill_rect(Rect2i(px - 3, py - 3, 6, 6), base_col.darkened(0.35))
			hgt.fill_rect(Rect2i(px - 3, py - 3, 6, 6), _gray(0.15))

	var n_lo: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val, 0.032, 4)
	var n_hi: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 77, 0.18, 3)
	var n_rain: Image = _noise_l8(64, NOISE_LO, seed_val + 144, 0.055, 3)

	_blend_scaled(alb, _tint_overlay(n_lo, base_col.darkened(0.24), 0.40 if aged else 0.26, false, 0.25))
	_blend_scaled(alb, _tint_overlay(n_rain, base_col.darkened(0.38), 0.34 if aged else 0.14, false, 0.45))
	if aged:
		var n_moss: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 311, 0.05, 3)
		_blend_scaled(alb, _tint_overlay(n_moss, Color(0.24, 0.30, 0.18), 0.28, false, 0.62))
	_blend_tiled(alb, _tint_overlay(n_hi, base_col.lightened(0.10), 0.20, false, 0.50))
	_blend_tiled(alb, _tint_overlay(n_hi, base_col.darkened(0.20), 0.22, true, 0.50))

	_blend_scaled(hgt, _tint_overlay(n_lo, _gray(0.75), 0.22, false, 0.2))
	_blend_tiled(hgt, _tint_overlay(n_hi, _gray(0.15), 0.35 if aged else 0.22, true, 0.35))
	_blend_scaled(rgh, _tint_overlay(n_lo, _gray(0.96), 0.45, false, 0.3))
	_blend_tiled(rgh, _tint_overlay(n_hi, _gray(0.72), 0.30, false, 0.4))

	return _finalize_pbr(key, alb, hgt, rgh, 2.8 if aged else 2.0, 0.85, 0.0, Vector3(0.40, 0.40, 0.40))


static func _make_asphalt(key: String, wet: bool, seed_val: int) -> StandardMaterial3D:
	var base: Color = Color(0.14, 0.16, 0.18) if wet else Color(0.25, 0.26, 0.28)
	var alb: Image = _blank(base)
	var hgt: Image = _blank(_gray(0.5))
	var rgh: Image = _blank(_gray(0.68 if wet else 0.86))

	var n_lo: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val, 0.028, 4)
	var n_grit: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 33, 0.32, 2, FastNoiseLite.TYPE_CELLULAR)
	var n_speck: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 88, 0.45, 2)

	_blend_scaled(alb, _tint_overlay(n_lo, base.darkened(0.32), 0.38, false, 0.25))
	_blend_tiled(alb, _tint_overlay(n_speck, base.lightened(0.26), 0.34, false, 0.58))
	_blend_tiled(alb, _tint_overlay(n_grit, base.darkened(0.30), 0.28, true, 0.45))

	_blend_tiled(hgt, _tint_overlay(n_grit, _gray(0.88), 0.45, false, 0.2))
	_blend_tiled(hgt, _tint_overlay(n_speck, _gray(0.12), 0.35, true, 0.3))

	if wet:
		var n_pud: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 199, 0.025, 3)
		_blend_scaled(rgh, _tint_overlay(n_pud, _gray(0.06), 0.92, false, 0.46))
		_blend_scaled(alb, _tint_overlay(n_pud, Color(0.08, 0.09, 0.11), 0.42, false, 0.48))
		_blend_scaled(hgt, _tint_overlay(n_pud, _gray(0.50), 0.70, false, 0.50))
	else:
		_blend_scaled(rgh, _tint_overlay(n_lo, _gray(0.74), 0.40, false, 0.3))
		_blend_tiled(rgh, _tint_overlay(n_speck, _gray(0.95), 0.35, true, 0.4))

	var m: StandardMaterial3D = _finalize_pbr(key, alb, hgt, rgh, 2.2 if wet else 3.2, 0.70 if wet else 0.90, 0.05 if wet else 0.0, Vector3(0.34, 0.34, 0.34))
	if wet:
		m.metallic_specular = 0.85
	return m


static func _make_curb(key: String, seed_val: int) -> StandardMaterial3D:
	var base := Color(0.65, 0.65, 0.62)
	var alb: Image = _blank(base)
	var hgt: Image = _blank(_gray(0.60))
	var rgh: Image = _blank(_gray(0.84))

	# Precast block joints every 128 px (4 blocks per tile ~ 0.6m each)
	for i: int in range(4):
		var x: int = i * 128
		alb.fill_rect(Rect2i(x, 0, 5, TEX_SIZE), base.darkened(0.38))
		_fill_grad_x(hgt, x, 0, 7, TEX_SIZE, _gray(0.12), _gray(0.60))
		_fill_grad_x(hgt, (x + 123) % TEX_SIZE, 0, 5, TEX_SIZE, _gray(0.60), _gray(0.18))
	# Grime along lower edge
	_fill_grad_y(alb, 0, 340, TEX_SIZE, 172, base, base.darkened(0.22))

	var n_lo: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val, 0.04, 4)
	var n_hi: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 45, 0.22, 3)
	_blend_scaled(alb, _tint_overlay(n_lo, base.darkened(0.22), 0.30, false, 0.3))
	_blend_tiled(alb, _tint_overlay(n_hi, base.lightened(0.12), 0.18, false, 0.5))
	_blend_tiled(hgt, _tint_overlay(n_hi, _gray(0.35), 0.25, true, 0.3))
	_blend_scaled(rgh, _tint_overlay(n_lo, _gray(0.95), 0.40, false, 0.35))

	return _finalize_pbr(key, alb, hgt, rgh, 2.6, 0.85, 0.0, Vector3(0.42, 0.42, 0.42))


static func _make_kawara(key: String, dark_col: Color, light_col: Color, base_rough: float, metal: float, seed_val: int) -> StandardMaterial3D:
	var alb: Image = _blank(dark_col)
	var hgt: Image = _blank(_gray(0.45))
	var rgh: Image = _blank(_gray(base_rough))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	# 6 horizontal tile courses (~0.30m each -> 1.8m tile), 8 curved kawara flutes across
	var rows: int = 6
	var cols: int = 8
	var row_h: int = TEX_SIZE / rows
	var col_w: int = TEX_SIZE / cols
	for r: int in range(rows):
		var y0: int = r * row_h
		var rh: int = (TEX_SIZE - y0) if r == rows - 1 else row_h
		for c: int in range(cols):
			var x0: int = c * col_w
			var cw: int = (TEX_SIZE - x0) if c == cols - 1 else col_w
			var tint: float = rng.randf_range(-0.06, 0.06)
			var t_hi: Color = light_col.lightened(maxf(tint, 0.0)).darkened(maxf(-tint, 0.0))
			var t_lo: Color = dark_col.lightened(maxf(tint, 0.0)).darkened(maxf(-tint, 0.0))
			# S-wave profile across width: valley on left, ridge crest on right
			var mid: int = cw / 2
			_fill_grad_x(alb, x0, y0, mid, rh, t_lo.darkened(0.18), t_hi)
			_fill_grad_x(alb, x0 + mid, y0, cw - mid, rh, t_hi, t_lo.darkened(0.24))
			_fill_grad_x(hgt, x0, y0, mid, rh, _gray(0.22), _gray(0.88))
			_fill_grad_x(hgt, x0 + mid, y0, cw - mid, rh, _gray(0.88), _gray(0.20))
			# Course overlap lip shadow at bottom of each course
			alb.fill_rect(Rect2i(x0, y0 + rh - 8, cw, 8), t_lo.darkened(0.45))
			alb.fill_rect(Rect2i(x0, y0, cw, 4), t_hi.lightened(0.08))
			hgt.fill_rect(Rect2i(x0, y0 + rh - 7, cw, 7), _gray(0.08))
			rgh.fill_rect(Rect2i(x0, y0 + rh - 8, cw, 8), _gray(minf(base_rough + 0.25, 0.96)))

	var n_lo: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 17, 0.04, 3)
	_blend_scaled(alb, _tint_overlay(n_lo, dark_col.darkened(0.32), 0.26, false, 0.4))
	_blend_scaled(rgh, _tint_overlay(n_lo, _gray(base_rough + 0.16), 0.45, false, 0.35))

	# 1.8m per repeat -> 0.3m per kawara course
	return _finalize_pbr(key, alb, hgt, rgh, 4.2, 1.0, metal, Vector3(0.556, 0.556, 0.556))


static func _make_sheet_metal(key: String, base_col: Color, seed_val: int) -> StandardMaterial3D:
	var alb: Image = _blank(base_col)
	var hgt: Image = _blank(_gray(0.40))
	var rgh: Image = _blank(_gray(0.52))

	# 8 standing-seam ribs (~0.33m spacing -> 2.64m tile)
	var ribs: int = 8
	var rib_w: int = TEX_SIZE / ribs
	for i: int in range(ribs):
		var x: int = i * rib_w
		_fill_grad_x(alb, x, 0, 12, TEX_SIZE, base_col.darkened(0.25), base_col.lightened(0.14))
		alb.fill_rect(Rect2i(x + 12, 0, 6, TEX_SIZE), base_col.darkened(0.32))
		_fill_grad_x(hgt, x, 0, 8, TEX_SIZE, _gray(0.40), _gray(0.92))
		_fill_grad_x(hgt, x + 8, 0, 8, TEX_SIZE, _gray(0.92), _gray(0.35))

	var n_lo: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val, 0.04, 4)
	var n_rust: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 66, 0.07, 3)
	_blend_scaled(alb, _tint_overlay(n_lo, base_col.darkened(0.22), 0.28, false, 0.3))
	_blend_scaled(alb, _tint_overlay(n_rust, Color(0.44, 0.24, 0.14), 0.35, false, 0.68))
	_blend_scaled(rgh, _tint_overlay(n_rust, _gray(0.88), 0.55, false, 0.62))

	return _finalize_pbr(key, alb, hgt, rgh, 3.2, 0.9, 0.35, Vector3(0.38, 0.38, 0.38))


static func _make_wood(
	key: String,
	base_col: Color,
	grain_col: Color,
	planks: int,
	base_rough: float,
	seed_val: int,
	vertical: bool
) -> StandardMaterial3D:
	var alb: Image = _blank(base_col)
	var hgt: Image = _blank(_gray(0.58))
	var rgh: Image = _blank(_gray(base_rough))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var pw: int = TEX_SIZE / planks
	for i: int in range(planks):
		var p0: int = i * pw
		var sz: int = (TEX_SIZE - p0) if i == planks - 1 else pw
		var delta: float = rng.randf_range(-0.08, 0.08)
		var pcol: Color = base_col.lightened(maxf(delta, 0.0)).darkened(maxf(-delta, 0.0))
		if vertical:
			alb.fill_rect(Rect2i(p0, 0, sz, TEX_SIZE), pcol)
			alb.fill_rect(Rect2i(p0, 0, 3, TEX_SIZE), grain_col.darkened(0.45))
			_fill_grad_x(hgt, p0, 0, 5, TEX_SIZE, _gray(0.10), _gray(0.60))
			_fill_grad_x(hgt, p0 + sz - 4, 0, 4, TEX_SIZE, _gray(0.60), _gray(0.20))
		else:
			alb.fill_rect(Rect2i(0, p0, TEX_SIZE, sz), pcol)
			alb.fill_rect(Rect2i(0, p0, TEX_SIZE, 3), grain_col.darkened(0.45))
			_fill_grad_y(hgt, 0, p0, TEX_SIZE, 5, _gray(0.10), _gray(0.60))
			_fill_grad_y(hgt, 0, p0 + sz - 4, TEX_SIZE, 4, _gray(0.60), _gray(0.20))
			# Staggered butt joint for floorboards
			var bx: int = rng.randi_range(40, TEX_SIZE - 40)
			alb.fill_rect(Rect2i(bx, p0, 2, sz), grain_col.darkened(0.40))
			hgt.fill_rect(Rect2i(bx, p0, 2, sz), _gray(0.18))

	# Stretched anisotropic wood grain
	var gw: int = 128 if vertical else 32
	var gh: int = 32 if vertical else 128
	var n_grain: Image = _noise_l8(gw, gh, seed_val + 19, 0.14, 4)
	var n_lo: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 55, 0.035, 3)

	_blend_scaled(alb, _tint_overlay(n_grain, grain_col, 0.45, false, 0.25))
	_blend_scaled(alb, _tint_overlay(n_grain, base_col.lightened(0.14), 0.22, true, 0.45))
	_blend_scaled(alb, _tint_overlay(n_lo, grain_col.darkened(0.20), 0.22, false, 0.35))

	_blend_scaled(hgt, _tint_overlay(n_grain, _gray(0.25), 0.30, false, 0.3))
	_blend_scaled(rgh, _tint_overlay(n_grain, _gray(minf(base_rough + 0.16, 0.96)), 0.45, false, 0.35))
	_blend_scaled(rgh, _tint_overlay(n_lo, _gray(maxf(base_rough - 0.10, 0.15)), 0.30, true, 0.4))

	var sc: Vector3 = Vector3(0.65, 0.65, 0.65) if vertical else Vector3(0.55, 0.55, 0.55)
	return _finalize_pbr(key, alb, hgt, rgh, 2.4, 0.85, 0.0, sc)


static func _make_metal(key: String, base_col: Color, metallic: float, base_rough: float, bump_scale: float, seed_val: int) -> StandardMaterial3D:
	var alb: Image = _blank(base_col)
	var hgt: Image = _blank(_gray(0.50))
	var rgh: Image = _blank(_gray(base_rough))

	var n_brush: Image = _noise_l8(32, NOISE_LO, seed_val, 0.18, 3)
	var n_lo: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 41, 0.04, 3)
	_blend_scaled(alb, _tint_overlay(n_brush, base_col.lightened(0.10), 0.18, false, 0.35))
	_blend_scaled(alb, _tint_overlay(n_lo, base_col.darkened(0.18), 0.20, false, 0.40))
	_blend_scaled(hgt, _tint_overlay(n_brush, _gray(0.65), 0.25, false, 0.2))
	_blend_scaled(rgh, _tint_overlay(n_lo, _gray(minf(base_rough + 0.16, 0.90)), 0.45, false, 0.35))

	return _finalize_pbr(key, alb, hgt, rgh, bump_scale, 0.55, metallic, Vector3(0.7, 0.7, 0.7))


static func _make_rust(key: String, seed_val: int) -> StandardMaterial3D:
	var base := Color(0.43, 0.23, 0.14)
	var alb: Image = _blank(base)
	var hgt: Image = _blank(_gray(0.50))
	var rgh: Image = _blank(_gray(0.86))

	var n_lo: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val, 0.04, 4)
	var n_hi: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 37, 0.18, 3)
	_blend_scaled(alb, _tint_overlay(n_lo, Color(0.24, 0.21, 0.20), 0.52, false, 0.48))
	_blend_scaled(alb, _tint_overlay(n_lo, Color(0.58, 0.30, 0.14), 0.45, true, 0.45))
	_blend_tiled(alb, _tint_overlay(n_hi, Color(0.18, 0.10, 0.06), 0.35, false, 0.4))
	_blend_tiled(hgt, _tint_overlay(n_hi, _gray(0.15), 0.50, false, 0.25))
	_blend_scaled(hgt, _tint_overlay(n_lo, _gray(0.85), 0.35, true, 0.3))
	_blend_scaled(rgh, _tint_overlay(n_lo, _gray(0.55), 0.45, false, 0.55))

	return _finalize_pbr(key, alb, hgt, rgh, 3.6, 0.95, 0.20, Vector3(0.8, 0.8, 0.8))


static func _make_glass(key: String, frosted: bool, seed_val: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if frosted:
		m.albedo_color = Color(0.76, 0.81, 0.82, 0.84)
		m.roughness = 0.52
		m.metallic = 0.08
		var hgt: Image = _blank(_gray(0.5))
		var n_peb: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val, 0.24, 3, FastNoiseLite.TYPE_CELLULAR)
		_blend_tiled(hgt, _tint_overlay(n_peb, _gray(0.85), 0.65, false, 0.1))
		hgt.bump_map_to_normal_map(2.2)
		hgt.generate_mipmaps(true)
		var nt: ImageTexture = ImageTexture.create_from_image(hgt)
		_tex_cache[key + "_n"] = nt
		m.normal_enabled = true
		m.normal_texture = nt
		m.normal_scale = 0.7
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3(1.2, 1.2, 1.2)
	else:
		m.albedo_color = Color(0.09, 0.13, 0.17, 0.64)
		m.roughness = 0.06
		m.metallic = 0.24
		m.metallic_specular = 0.95
	return m


static func _make_shutter(key: String, seed_val: int) -> StandardMaterial3D:
	var base := Color(0.56, 0.58, 0.60)
	var alb: Image = _blank(base)
	var hgt: Image = _blank(_gray(0.50))
	var rgh: Image = _blank(_gray(0.54))

	# 16 horizontal interlocking slats per tile (~0.08m each -> 1.28m tile)
	var slats: int = 16
	var sh: int = TEX_SIZE / slats
	for i: int in range(slats):
		var y0: int = i * sh
		var h: int = (TEX_SIZE - y0) if i == slats - 1 else sh
		_fill_grad_y(alb, 0, y0, TEX_SIZE, h - 4, base.lightened(0.08), base.darkened(0.14))
		alb.fill_rect(Rect2i(0, y0 + h - 4, TEX_SIZE, 4), base.darkened(0.42))
		_fill_grad_y(hgt, 0, y0, TEX_SIZE, h / 2, _gray(0.35), _gray(0.85))
		_fill_grad_y(hgt, 0, y0 + h / 2, TEX_SIZE, h - h / 2 - 3, _gray(0.85), _gray(0.30))
		hgt.fill_rect(Rect2i(0, y0 + h - 3, TEX_SIZE, 3), _gray(0.06))

	var n_streak: Image = _noise_l8(64, NOISE_LO, seed_val, 0.07, 3)
	_blend_scaled(alb, _tint_overlay(n_streak, base.darkened(0.30), 0.28, false, 0.45))
	_blend_scaled(rgh, _tint_overlay(n_streak, _gray(0.76), 0.40, false, 0.40))

	return _finalize_pbr(key, alb, hgt, rgh, 3.6, 0.95, 0.32, Vector3(0.78, 0.78, 0.78))


static func _make_brick(key: String, seed_val: int) -> StandardMaterial3D:
	var mortar := Color(0.58, 0.56, 0.53)
	var alb: Image = _blank(mortar)
	var hgt: Image = _blank(_gray(0.18))
	var rgh: Image = _blank(_gray(0.92))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	# 8 bricks across (8 * 0.23m = 1.84m), 24 courses tall (24 * 0.075m = 1.80m)
	var cols: int = 8
	var rows: int = 24
	var bw: float = float(TEX_SIZE) / float(cols)
	var bh: float = float(TEX_SIZE) / float(rows)
	var base_brick := Color(0.49, 0.28, 0.21)

	for r: int in range(rows):
		var y0: int = int(round(float(r) * bh))
		var y1: int = int(round(float(r + 1) * bh))
		var h: int = maxi(y1 - y0 - 3, 2)
		var shift: int = int(bw * 0.5) if (r % 2 == 1) else 0
		for c: int in range(cols + 1):
			var x0: int = int(round(float(c) * bw)) - shift
			var w: int = maxi(int(round(bw)) - 4, 4)
			var delta_v: float = rng.randf_range(-0.10, 0.09)
			var delta_r: float = rng.randf_range(-0.04, 0.04)
			var bcol := Color(
				clampf(base_brick.r + delta_v + delta_r, 0.1, 0.9),
				clampf(base_brick.g + delta_v * 0.75, 0.1, 0.9),
				clampf(base_brick.b + delta_v * 0.65, 0.1, 0.9)
			)
			# Draw wrapped horizontally for seamlessness
			for wrap_off: int in [0, TEX_SIZE]:
				var rx: int = x0 + wrap_off
				if rx + w <= 0 or rx >= TEX_SIZE:
					continue
				var cx0: int = clampi(rx, 0, TEX_SIZE)
				var cx1: int = clampi(rx + w, 0, TEX_SIZE)
				var cw: int = cx1 - cx0
				if cw <= 0:
					continue
				alb.fill_rect(Rect2i(cx0, y0 + 1, cw, h), bcol)
				# Beveled height
				hgt.fill_rect(Rect2i(cx0, y0 + 1, cw, h), _gray(0.62))
				if cw > 4 and h > 4:
					hgt.fill_rect(Rect2i(cx0 + 2, y0 + 3, cw - 4, h - 4), _gray(0.84))
				rgh.fill_rect(Rect2i(cx0, y0 + 1, cw, h), _gray(rng.randf_range(0.74, 0.86)))

	var n_lo: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 11, 0.04, 3)
	var n_hi: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 29, 0.22, 3)
	_blend_scaled(alb, _tint_overlay(n_lo, Color(0.18, 0.13, 0.11), 0.25, false, 0.35))
	_blend_tiled(alb, _tint_overlay(n_hi, Color(0.25, 0.16, 0.12), 0.18, true, 0.40))
	_blend_tiled(hgt, _tint_overlay(n_hi, _gray(0.45), 0.22, true, 0.35))

	# Exact real-world brick size: 0.23m x 0.075m
	return _finalize_pbr(key, alb, hgt, rgh, 3.2, 0.95, 0.0, Vector3(1.0 / 1.84, 1.0 / 1.80, 1.0 / 1.84))


static func _make_stone_wall(key: String, seed_val: int) -> StandardMaterial3D:
	var mortar := Color(0.26, 0.27, 0.24)
	var alb: Image = _blank(mortar)
	var hgt: Image = _blank(_gray(0.12))
	var rgh: Image = _blank(_gray(0.95))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	# 5 irregular stone courses (retaining wall / ishigaki)
	var rows: int = 5
	var rh: int = TEX_SIZE / rows
	var base_stone := Color(0.49, 0.48, 0.45)
	for r: int in range(rows):
		var y0: int = r * rh
		var h: int = ((TEX_SIZE - y0) if r == rows - 1 else rh) - 7
		var cols: int = 4 if (r % 2 == 0) else 5
		var cw_base: int = TEX_SIZE / cols
		var offset: int = (cw_base / 2) if (r % 2 == 1) else 0
		for c: int in range(cols + 1):
			var x0: int = c * cw_base - offset
			var w: int = cw_base - 8
			var dv: float = rng.randf_range(-0.11, 0.10)
			var warm: float = rng.randf_range(-0.03, 0.04)
			var scol := Color(
				clampf(base_stone.r + dv + warm, 0.15, 0.85),
				clampf(base_stone.g + dv + warm * 0.5, 0.15, 0.85),
				clampf(base_stone.b + dv - warm * 0.4, 0.15, 0.85)
			)
			for wrap_off: int in [0, TEX_SIZE]:
				var rx: int = x0 + wrap_off
				if rx + w <= 0 or rx >= TEX_SIZE:
					continue
				var cx0: int = clampi(rx, 0, TEX_SIZE)
				var cx1: int = clampi(rx + w, 0, TEX_SIZE)
				var cw: int = cx1 - cx0
				if cw <= 8:
					continue
				alb.fill_rect(Rect2i(cx0, y0 + 3, cw, h), scol)
				hgt.fill_rect(Rect2i(cx0, y0 + 3, cw, h), _gray(0.55))
				hgt.fill_rect(Rect2i(cx0 + 5, y0 + 8, cw - 10, maxi(h - 10, 2)), _gray(0.86))
				rgh.fill_rect(Rect2i(cx0, y0 + 3, cw, h), _gray(rng.randf_range(0.80, 0.92)))

	var n_lo: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 13, 0.04, 4)
	var n_hi: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 47, 0.16, 3)
	var n_moss: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 91, 0.055, 3)
	_blend_scaled(alb, _tint_overlay(n_lo, Color(0.20, 0.20, 0.19), 0.28, false, 0.3))
	_blend_scaled(alb, _tint_overlay(n_moss, Color(0.22, 0.33, 0.15), 0.34, false, 0.62))
	_blend_tiled(hgt, _tint_overlay(n_hi, _gray(0.30), 0.30, true, 0.3))

	return _finalize_pbr(key, alb, hgt, rgh, 4.5, 1.05, 0.0, Vector3(0.52, 0.56, 0.52))


static func _make_ground(
	key: String,
	mid_col: Color,
	dark_col: Color,
	light_col: Color,
	base_rough: float,
	bump_scale: float,
	cell_freq: float,
	seed_val: int
) -> StandardMaterial3D:
	var alb: Image = _blank(mid_col)
	var hgt: Image = _blank(_gray(0.5))
	var rgh: Image = _blank(_gray(base_rough))

	var n_lo: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val, 0.032, 4)
	var n_cell: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 51, cell_freq, 3, FastNoiseLite.TYPE_CELLULAR)
	var n_hi: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 109, 0.28, 2)

	_blend_scaled(alb, _tint_overlay(n_lo, dark_col, 0.45, false, 0.28))
	_blend_scaled(alb, _tint_overlay(n_lo, light_col, 0.30, true, 0.45))
	_blend_tiled(alb, _tint_overlay(n_cell, light_col, 0.35, false, 0.45))
	_blend_tiled(alb, _tint_overlay(n_hi, dark_col, 0.30, true, 0.45))

	_blend_tiled(hgt, _tint_overlay(n_cell, _gray(0.92), 0.55, false, 0.15))
	_blend_tiled(hgt, _tint_overlay(n_hi, _gray(0.10), 0.35, true, 0.30))
	_blend_scaled(rgh, _tint_overlay(n_lo, _gray(minf(base_rough + 0.08, 0.99)), 0.45, false, 0.3))
	_blend_tiled(rgh, _tint_overlay(n_cell, _gray(maxf(base_rough - 0.10, 0.5)), 0.30, false, 0.4))

	return _finalize_pbr(key, alb, hgt, rgh, bump_scale, 0.95, 0.0, Vector3(0.55, 0.55, 0.55))


static func _make_linoleum(key: String, seed_val: int) -> StandardMaterial3D:
	var base := Color(0.59, 0.60, 0.59)
	var alb: Image = _blank(base)
	var hgt: Image = _blank(_gray(0.56))
	var rgh: Image = _blank(_gray(0.44))

	# 4x4 floor tile grid (0.45m tiles -> 1.8m repeat)
	var step: int = TEX_SIZE / 4
	for i: int in range(4):
		var p: int = i * step
		alb.fill_rect(Rect2i(0, p, TEX_SIZE, 2), base.darkened(0.22))
		alb.fill_rect(Rect2i(p, 0, 2, TEX_SIZE), base.darkened(0.22))
		hgt.fill_rect(Rect2i(0, p, TEX_SIZE, 2), _gray(0.28))
		hgt.fill_rect(Rect2i(p, 0, 2, TEX_SIZE), _gray(0.28))

	var n_lo: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val, 0.04, 3)
	var n_sp: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 61, 0.36, 2)
	_blend_scaled(alb, _tint_overlay(n_lo, base.darkened(0.12), 0.22, false, 0.35))
	_blend_tiled(alb, _tint_overlay(n_sp, base.lightened(0.16), 0.22, false, 0.62))
	_blend_tiled(alb, _tint_overlay(n_sp, base.darkened(0.18), 0.18, true, 0.62))
	_blend_scaled(rgh, _tint_overlay(n_lo, _gray(0.56), 0.40, false, 0.35))

	return _finalize_pbr(key, alb, hgt, rgh, 1.2, 0.6, 0.0, Vector3(0.556, 0.556, 0.556))


static func _make_blackboard(key: String, seed_val: int) -> StandardMaterial3D:
	var base := Color(0.10, 0.20, 0.15)
	var alb: Image = _blank(base)
	var hgt: Image = _blank(_gray(0.5))
	var rgh: Image = _blank(_gray(0.80))

	var n_chalk: Image = _noise_l8(NOISE_LO, 64, seed_val, 0.05, 3)
	var n_fine: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val + 44, 0.28, 2)
	_blend_scaled(alb, _tint_overlay(n_chalk, Color(0.75, 0.78, 0.76), 0.14, false, 0.52))
	_blend_tiled(hgt, _tint_overlay(n_fine, _gray(0.62), 0.20, false, 0.3))
	_blend_scaled(rgh, _tint_overlay(n_chalk, _gray(0.92), 0.45, false, 0.45))

	return _finalize_pbr(key, alb, hgt, rgh, 0.6, 0.4, 0.0, Vector3(0.5, 0.5, 0.5))


static func _make_cloth(
	key: String,
	base_col: Color,
	dark_col: Color,
	light_col: Color,
	seed_val: int,
	double_sided: bool
) -> StandardMaterial3D:
	var alb: Image = _blank(base_col)
	var hgt: Image = _blank(_gray(0.50))
	var rgh: Image = _blank(_gray(0.90))

	# Fine woven linen cross-hatch
	for i: int in range(0, TEX_SIZE, 8):
		alb.fill_rect(Rect2i(0, i, TEX_SIZE, 2), dark_col.lerp(base_col, 0.55))
		alb.fill_rect(Rect2i(i, 0, 2, TEX_SIZE), dark_col.lerp(base_col, 0.60))
		hgt.fill_rect(Rect2i(0, i, TEX_SIZE, 2), _gray(0.35))
		hgt.fill_rect(Rect2i(i, 0, 2, TEX_SIZE), _gray(0.65))

	var n_lo: Image = _noise_l8(NOISE_LO, NOISE_LO, seed_val, 0.035, 3)
	_blend_scaled(alb, _tint_overlay(n_lo, light_col, 0.22, false, 0.4))
	_blend_scaled(alb, _tint_overlay(n_lo, dark_col, 0.24, true, 0.4))
	_blend_scaled(rgh, _tint_overlay(n_lo, _gray(0.96), 0.35, false, 0.3))

	var m: StandardMaterial3D = _finalize_pbr(key, alb, hgt, rgh, 1.5, 0.65, 0.0, Vector3(1.2, 1.2, 1.2))
	if double_sided:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
