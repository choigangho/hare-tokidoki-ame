class_name HouseKit
extends RefCounted
## Residential building catalogue (DESIGN_WALK §4): 13 types, each varied by seed (roof form × material ×
## wall × front boundary × clutter). `build()` places one lot whose street line runs along `dir` from `origin`;
## the lot lies to the RIGHT of travel (Kit.frame_along), width `w` along the street, depth `d` into the lot.
## Local frame inside every builder: x 0..w along the street, z 0..d into the lot (facade faces -z), y 0 = ground.

const TYPES := ["machiya", "noka", "kura", "nagaya", "showa", "bunka", "mortar", "prefab", "narrow3", "mansion", "shophouse", "vacant", "tera"]
## sensible lot sizes per type: [min w, max w, min d, max d]
const LOT := {
	"machiya": [5.0, 7.5, 12.0, 16.0], "noka": [20.0, 28.0, 18.0, 24.0], "kura": [6.0, 8.0, 8.0, 10.0],
	"nagaya": [16.0, 24.0, 8.0, 10.0], "showa": [8.0, 11.0, 10.0, 13.0], "bunka": [13.0, 17.0, 9.0, 11.0],
	"mortar": [9.0, 12.0, 11.0, 14.0], "prefab": [10.0, 13.0, 12.0, 15.0], "narrow3": [4.5, 6.0, 9.0, 11.0],
	"mansion": [15.0, 19.0, 13.0, 16.0], "shophouse": [6.0, 9.0, 10.0, 13.0], "vacant": [8.0, 14.0, 10.0, 14.0],
	"tera": [30.0, 36.0, 30.0, 36.0],
}
const OUT := Vector3(0, 0, -1)     # facade normal, toward the street

static var B: Kit.Batch
static var body: StaticBody3D
static var parent: Node3D
static var rng := RandomNumberGenerator.new()

## Registers a flat-colour material under a name so Kit's name-based helpers (roofs) can use it.
static func _m(key: String, c: Color, rough := 0.8, metal := 0.0) -> String:
	if not Mats._cache.has(key):
		Mats._cache[key] = Mats.solid_color(c, rough, metal)
	return key

static func _mats() -> void:
	_m("hk_tin_red", Color(0.55, 0.2, 0.16), 0.55, 0.35)
	_m("hk_tin_blue", Color(0.2, 0.32, 0.45), 0.55, 0.35)
	_m("hk_tin_green", Color(0.27, 0.38, 0.3), 0.6, 0.3)
	_m("hk_slate", Color(0.24, 0.25, 0.27), 0.7, 0.05)
	_m("hk_galva", Color(0.36, 0.37, 0.38), 0.4, 0.6)
	_m("hk_siding_beige", Color(0.82, 0.77, 0.66), 0.75)
	_m("hk_siding_grey", Color(0.66, 0.67, 0.66), 0.75)
	_m("hk_siding_brown", Color(0.55, 0.43, 0.33), 0.75)
	_m("hk_black", Color(0.11, 0.1, 0.1), 0.8)
	_m("hk_glass", Color(0.15, 0.18, 0.21), 0.12, 0.25)
	_m("hk_shoji", Color(0.86, 0.83, 0.74), 0.9)
	_m("hk_tin_wall", Color(0.48, 0.47, 0.42), 0.6, 0.35)
	_m("hk_tile_wall", Color(0.76, 0.72, 0.64), 0.6)
	_m("hk_hedge", Color(0.2, 0.32, 0.17), 0.95)
	_m("hk_weeds", Color(0.42, 0.47, 0.25), 0.95)
	_m("hk_ginkgo", Color(0.86, 0.68, 0.18), 0.9)
	_m("hk_stone", Color(0.58, 0.57, 0.54), 0.85)

## Builds one lot. Returns {type, door: world position of the front door, top: roof height}.
static func build(batch: Kit.Batch, b: StaticBody3D, p: Node3D, type: String, origin: Vector3, dir: Vector3, w: float, d: float, seed_val: int) -> Dictionary:
	B = batch; body = b; parent = p
	rng.seed = seed_val
	_mats()
	Kit.push_frame(Kit.frame_along(origin, dir))
	var r: Dictionary
	match type:
		"machiya": r = _machiya(w, d)
		"noka": r = _noka(w, d)
		"kura": r = _kura(w, d)
		"nagaya": r = _nagaya(w, d)
		"showa": r = _showa(w, d)
		"bunka": r = _bunka(w, d)
		"mortar": r = _mortar(w, d)
		"prefab": r = _prefab(w, d)
		"narrow3": r = _narrow3(w, d)
		"mansion": r = _mansion(w, d)
		"shophouse": r = _shophouse(w, d)
		"vacant": r = _vacant(w, d)
		"tera": r = _tera(w, d)
		_: r = _showa(w, d)
	var door: Vector3 = Kit.frame * (r.get("door", Vector3(w * 0.5, 0, 0)) as Vector3)
	Kit.pop_frame()
	return {"type": type, "door": door, "top": r.get("top", 6.0)}

# ------------------------------------------------------------------ primitives (local frame)

static func _vol(mat: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, collide := true) -> void:
	var c := Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
	var s := Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0))
	B.add_box(mat, c, s)
	if collide:
		Kit.add_box_collider(body, c, s)

## window, `c` = bottom centre on the wall surface, `n` = outward normal
static func _win(c: Vector3, n: Vector3, w: float, h: float, frame := "aluminium", glass := "hk_glass", bars := 1) -> void:
	var bas := Kit.facing_basis(n)
	var o := c + n * 0.03
	B.add_box(glass, o + Vector3(0, h * 0.5, 0) - n * 0.02, Vector3(w, h, 0.04), bas)
	var t := 0.055
	B.add_box(frame, o + Vector3(0, h - t * 0.5, 0), Vector3(w + t, t, 0.07), bas)
	B.add_box(frame, o + Vector3(0, t * 0.5, 0), Vector3(w + t, t, 0.07), bas)
	for k in bars + 1:
		var x := -w * 0.5 + w * float(k) / float(bars)
		B.add_box(frame, o + bas.x * x + Vector3(0, h * 0.5, 0), Vector3(t, h, 0.07), bas)
	B.add_box("concrete_old", c + n * 0.06 + Vector3(0, -0.03, 0), Vector3(w + 0.16, 0.05, 0.12), bas)

static func _door(c: Vector3, n: Vector3, w: float, h: float, mat := "wood_dark") -> void:
	var bas := Kit.facing_basis(n)
	B.add_box(mat, c + n * 0.03 + Vector3(0, h * 0.5, 0), Vector3(w, h, 0.06), bas)
	B.add_box("aluminium", c + n * 0.04 + Vector3(0, h + 0.03, 0), Vector3(w + 0.1, 0.06, 0.08), bas)
	B.add_box("metal_dark", c + n * 0.08 + bas.x * (w * 0.36) + Vector3(0, 0.95, 0), Vector3(0.04, 0.12, 0.05), bas)

## horizontal board/siding lines over a face (cheap relief)
static func _lines(mat: String, x0: float, x1: float, y0: float, y1: float, z: float, step: float) -> void:
	var y := y0 + step
	while y < y1 - 0.05:
		B.add_box(mat, Vector3((x0 + x1) * 0.5, y, z - 0.02), Vector3(absf(x1 - x0), 0.035, 0.04))
		y += step

## vertical lattice (格子) in front of a face
static func _lattice(x0: float, x1: float, y0: float, y1: float, z: float, mat := "wood_dark") -> void:
	var x := x0 + 0.05
	while x < x1:
		B.add_box(mat, Vector3(x, (y0 + y1) * 0.5, z - 0.05), Vector3(0.035, y1 - y0, 0.05))
		x += 0.1
	B.add_box(mat, Vector3((x0 + x1) * 0.5, y1, z - 0.05), Vector3(x1 - x0, 0.06, 0.08))

## front boundary along z = zf from x0 to x1 with a gate gap [g0, g1]
static func _boundary(kind: String, x0: float, x1: float, zf: float, g0: float, g1: float) -> void:
	for seg: Array in [[x0, g0], [g1, x1]]:
		var a: float = seg[0]; var b: float = seg[1]
		if b - a < 0.3: continue
		var c := (a + b) * 0.5
		match kind:
			"block":
				_vol("concrete_old", a, b, 0, 1.2, zf, zf + 0.15)
				B.add_box("concrete", Vector3(c, 1.23, zf + 0.075), Vector3(b - a, 0.06, 0.19))
			"hedge":
				_vol("hk_hedge", a, b, 0, 1.3, zf, zf + 0.6)
				_vol("concrete_old", a, b, 0, 0.3, zf - 0.05, zf + 0.65, false)
			"board":
				_vol("wood_weathered", a, b, 0, 1.7, zf, zf + 0.06)
				var x := a + 0.9
				while x < b:
					_vol("wood_dark", x - 0.05, x + 0.05, 0, 1.75, zf - 0.04, zf + 0.1, false)
					x += 1.8
			"stone":
				_vol("stone_wall", a, b, 0, 0.9, zf, zf + 0.45)
				_vol("hk_hedge", a, b, 0.9, 1.5, zf + 0.05, zf + 0.45)
			"fence":
				_vol("concrete_old", a, b, 0, 0.35, zf, zf + 0.15)
				Kit.railing(B, Vector3(a, 0.35, zf + 0.07), Vector3(b, 0.35, zf + 0.07), 0.8, "pipe")
				Kit.add_box_collider(body, Vector3(c, 0.6, zf + 0.07), Vector3(b - a, 1.2, 0.15))
	if kind in ["block", "stone", "board"]:
		for gx: float in [g0, g1]:
			_vol("concrete", gx - 0.15, gx + 0.15, 0, 1.45, zf - 0.02, zf + 0.28)

static func _boundary_kind() -> String:
	return ["block", "block", "hedge", "board", "stone", "fence", "none"][rng.randi() % 7]

static func _nameplate(c: Vector3) -> void:
	B.add_box("wood_light", c + Vector3(0, 1.45, -0.03), Vector3(0.12, 0.3, 0.03))

static func _propane(c: Vector3) -> void:
	for k in 2:
		var p := c + Vector3(k * 0.42, 0, 0)
		B.add_cylinder("plastic_white", p, p + Vector3(0, 1.15, 0), 0.18, 0.18, 10, true)
		B.add_cylinder("metal_dark", p + Vector3(0, 1.15, 0), p + Vector3(0, 1.28, 0), 0.07, 0.07, 6, true)

static func _antenna(c: Vector3) -> void:
	B.add_cylinder("aluminium", c, c + Vector3(0, 2.2, 0), 0.02, 0.02, 5, false)
	for k in 5:
		var y := 1.4 + k * 0.17
		B.add_box("aluminium", c + Vector3(0, y, 0), Vector3(0.9 - k * 0.12, 0.015, 0.015))

static func _clutter(x0: float, x1: float, z: float) -> void:
	## pots, bicycle, AC unit along a facade; enough variety that neighbours differ
	var n := rng.randi_range(1, 3)
	for k in n:
		var x := rng.randf_range(x0 + 0.4, x1 - 0.4)
		Kit.planter(B, Vector3(x, 0, z - 0.35), rng.randf_range(0.35, 0.7), 0.3, true, ["terracotta", "plastic_white", "concrete_old"][rng.randi() % 3])
	if rng.randf() < 0.45:
		Kit.bicycle(B, Vector3(rng.randf_range(x0 + 0.6, x1 - 0.6), 0, z - 0.6), PI * 0.5 + rng.randf_range(-0.2, 0.2), ["steel_painted_green", "metal_dark", "aluminium"][rng.randi() % 3])

static func _side_ac(x: float, z: float, nx: float) -> void:
	Kit.ac_unit(B, Vector3(x + nx * 0.3, 0, z), Vector3(nx, 0, 0))

# ------------------------------------------------------------------ 13 types

## 町家: narrow, deep, lattice front, low 2nd floor with 虫籠窓, tiled gable parallel to the street, 下屋 eave
static func _machiya(w: float, d: float) -> Dictionary:
	var h1 := 3.1; var h2 := 5.3
	var wall: String = "plaster_white" if rng.randf() < 0.6 else "plaster_cream"
	_vol("wood_dark", 0, w, 0, h1, 0, d)
	_vol(wall, 0, w, h1, h2, 0.6, d - 1.0)
	Kit.gable_roof(B, 0, 0.6, w, d - 1.0, h2, 26, 0.5, "tile_roof_grey", "x", wall)
	Kit.lean_to_roof(B, 0, 0, w, 0.9, h1 - 0.05, 18, 0.45, "tile_roof_grey", "-z", "wood_dark")
	_lattice(0.4, w - 1.6, 0.25, h1 - 0.5, 0.0)
	_door(Vector3(w - 0.9, 0, 0), OUT, 1.2, 2.1, "wood_weathered")
	# 虫籠窓: plaster band with slatted openings
	var x := 0.8
	while x < w - 0.8:
		B.add_box("hk_black", Vector3(x, h1 + 1.1, 0.58), Vector3(0.9, 0.55, 0.04))
		for k in 5:
			B.add_box(wall, Vector3(x - 0.36 + k * 0.18, h1 + 1.1, 0.55), Vector3(0.05, 0.55, 0.05))
		x += 1.6
	B.add_box("wood_dark", Vector3(w * 0.5, 0.12, -0.05), Vector3(w, 0.24, 0.12))   # 犬矢来 base rail
	if rng.randf() < 0.5:
		Kit.planter(B, Vector3(0.7, 0, -0.35), 0.5, 0.3)
	return {"door": Vector3(w - 0.9, 0, -0.3), "top": h2 + 2.0}

## 農家: big hipped 母屋 set back behind a yard, 納屋 with lean-to, small 蔵 at the back
static func _noka(w: float, d: float) -> Dictionary:
	var gz := 7.0
	_vol("gravel", 0, w, -0.02, 0.03, 0.5, d, false)
	var mw := minf(13.0, w - 8.0)
	var x0 := 1.5; var x1 := x0 + mw
	var z0 := gz; var z1 := minf(d - 1.5, z0 + 9.0)
	var wall: String = "wood_weathered"
	_vol(wall, x0, x1, 0, 3.2, z0, z1)
	_vol("hk_shoji", x0 + 1.0, x1 - 1.0, 0.45, 2.3, z0 - 0.06, z0 - 0.02, false)
	var x := x0 + 1.0
	while x < x1 - 1.0:
		B.add_box("wood_dark", Vector3(x, 1.4, z0 - 0.08), Vector3(0.06, 1.9, 0.06))
		x += 0.9
	B.add_box("wood_light", Vector3((x0 + x1) * 0.5, 0.5, z0 - 0.6), Vector3(mw - 1.0, 0.08, 1.0))   # 縁側
	var roof: String = "tile_roof_grey" if rng.randf() < 0.5 else ["hk_tin_red", "hk_tin_blue"][rng.randi() % 2]
	Kit.hip_roof(B, x0, z0, x1, z1, 3.2, 34, 1.1, roof)
	# 納屋
	var nx0 := x1 + 1.5; var nx1 := minf(w - 0.8, nx0 + 6.0)
	if nx1 - nx0 > 3.0:
		_vol("hk_tin_wall", nx0, nx1, 0, 3.6, z0 + 1.0, z0 + 7.0)
		Kit.gable_roof(B, nx0, z0 + 1.0, nx1, z0 + 7.0, 3.6, 22, 0.4, "hk_tin_green", "z", "hk_tin_wall")
		Kit.lean_to_roof(B, nx0, z0 - 1.5, nx1, z0 + 1.0, 2.4, 12, 0.2, "hk_tin_green", "-z", "hk_tin_wall")
		for px: float in [nx0 + 0.1, nx1 - 0.1]:
			B.add_cylinder("wood_weathered", Vector3(px, 0, z0 - 1.4), Vector3(px, 2.3, z0 - 1.4), 0.07, 0.07, 6, false)
	# 蔵 behind
	if d - z1 > 1.0 or w - x1 > 9.0:
		_kura_at(x1 + 1.0 if d - z1 <= 1.0 else x0 + 1.0, minf(d - 6.5, z1 + 0.8), 4.0, 5.5)
	_boundary("hedge", 0.3, w - 0.3, 0.3, w * 0.35, w * 0.35 + 4.0)
	_propane(Vector3(x0 - 0.9, 0, z0 + 2.0))
	return {"door": Vector3((x0 + x1) * 0.5, 0, z0 - 0.4), "top": 9.0}

## 蔵: white plaster over a black 腰壁, small shuttered windows, heavy tiled gable
static func _kura(w: float, d: float) -> Dictionary:
	var kw := minf(5.0, w - 1.0); var kd := minf(7.0, d - 1.5)
	_kura_at((w - kw) * 0.5, 1.0, kw, kd)
	return {"door": Vector3(w * 0.5, 0, 0.5), "top": 7.5}

static func _kura_at(x0: float, z0: float, kw: float, kd: float) -> void:
	var h := 5.6
	_vol("stone_wall", x0 - 0.1, x0 + kw + 0.1, 0, 0.5, z0 - 0.1, z0 + kd + 0.1)
	_vol("plaster_white", x0, x0 + kw, 0.5, h, z0, z0 + kd)
	_vol("hk_black", x0 - 0.04, x0 + kw + 0.04, 0.5, 1.9, z0 - 0.04, z0 + kd + 0.04, false)
	# 海鼠壁 grid on the black band
	var x := x0 + 0.3
	while x < x0 + kw:
		B.add_box("plaster_white", Vector3(x, 1.2, z0 - 0.07), Vector3(0.05, 1.4, 0.03))
		x += 0.45
	Kit.gable_roof(B, x0, z0, x0 + kw, z0 + kd, h, 30, 0.55, "tile_roof_grey", "z", "plaster_white")
	B.add_box("hk_black", Vector3(x0 + kw * 0.5, h - 0.25, z0 - 0.05), Vector3(kw + 0.1, 0.25, 0.08))
	for wx: float in [x0 + kw * 0.5]:
		B.add_box("hk_black", Vector3(wx, 3.6, z0 - 0.06), Vector3(0.9, 0.8, 0.12))
		B.add_box("plaster_white", Vector3(wx - 0.62, 3.6, z0 - 0.1), Vector3(0.36, 0.86, 0.14))  # open shutter leaf
	_door(Vector3(x0 + kw * 0.5, 0.5, z0), OUT, 1.1, 1.9, "hk_black")

## 長屋: 4–6 identical units under one long roof, doors repeated, pots in a line
static func _nagaya(w: float, d: float) -> Dictionary:
	var n := clampi(int(w / 4.0), 3, 6)
	var uw := (w - 1.0) / n
	var two := rng.randf() < 0.4
	var h := 5.4 if two else 2.9
	var wall: String = ["wood_weathered", "hk_tin_wall", "mortar_grey"][rng.randi() % 3]
	_vol(wall, 0.5, w - 0.5, 0, h, 1.2, d - 1.0)
	var roof: String = ["tile_roof_grey", "hk_tin_red", "sheet_metal_roof"][rng.randi() % 3]
	Kit.gable_roof(B, 0.5, 1.2, w - 0.5, d - 1.0, h, 22, 0.55, roof, "x", wall)
	for i in n:
		var cx := 0.5 + uw * (i + 0.5)
		_door(Vector3(cx - uw * 0.22, 0, 1.2), OUT, 0.85, 1.95, ["wood_dark", "aluminium", "wood_light"][rng.randi() % 3])
		_win(Vector3(cx + uw * 0.2, 1.0, 1.2), OUT, 1.1, 0.9, "aluminium", "hk_glass", 2)
		if two:
			_win(Vector3(cx, 3.6, 1.2), OUT, 1.6, 1.0, "aluminium", "hk_glass", 2)
		if i < n - 1:
			B.add_box("concrete_old", Vector3(0.5 + uw * (i + 1), h * 0.5, 1.12), Vector3(0.12, h, 0.12))
		Kit.planter(B, Vector3(cx + uw * 0.2, 0, 0.75), 0.5, 0.28)
		Kit.meter_box(B, Vector3(cx - uw * 0.42, 1.6, 1.18), OUT)
	_clutter(0.6, w - 0.6, 1.0)
	return {"door": Vector3(0.5 + uw * 0.28, 0, 0.9), "top": h + 2.0}

## 쇼와 목조 2층: board or tin walls, tiled gable, 1F 下屋, 物干し台 on the lean-to
static func _showa(w: float, d: float) -> Dictionary:
	var sb := rng.randf_range(1.5, 3.0)
	var x0 := 0.6; var x1 := w - 0.6
	var z0 := sb + 1.0; var z1 := minf(d - 1.0, z0 + 8.0)
	var wall: String = ["wood_weathered", "hk_tin_wall", "wood_dark"][rng.randi() % 3]
	_vol(wall, x0, x1, 0, 5.6, z0, z1)
	if wall != "hk_tin_wall":
		_lines("wood_dark", x0, x1, 0.2, 5.5, z0, 0.6)
	_vol(wall, x0, x1 - 2.0, 0, 2.7, z0 - 1.0, z0, true)
	Kit.lean_to_roof(B, x0, z0 - 1.0, x1 - 2.0, z0, 2.7, 16, 0.35, "tile_roof_grey", "-z", wall)
	var roof: String = "tile_roof_grey" if rng.randf() < 0.65 else "tile_roof_blue"
	Kit.gable_roof(B, x0, z0, x1, z1, 5.6, 25, 0.6, roof, "x", wall)
	_door(Vector3(x1 - 1.0, 0, z0), OUT, 1.4, 2.0, "aluminium")
	B.add_box("concrete", Vector3(x1 - 1.0, 0.08, z0 - 0.5), Vector3(1.6, 0.16, 1.0))
	_win(Vector3(x0 + 1.6, 0.9, z0 - 1.0), OUT, 2.2, 1.2, "aluminium", "hk_shoji", 2)
	_win(Vector3(x0 + 1.6, 3.4, z0), OUT, 2.4, 1.2, "aluminium", "hk_glass", 2)
	_win(Vector3(x1 - 1.4, 3.6, z0), OUT, 1.2, 0.9)
	# 物干し台
	if rng.randf() < 0.7:
		var py := 2.95; var pz0 := z0 - 0.95
		_vol("wood_weathered", x0 + 0.4, x0 + 3.0, py, py + 0.08, pz0, z0 - 0.05, false)
		for px: float in [x0 + 0.45, x0 + 2.95]:
			B.add_cylinder("wood_weathered", Vector3(px, py, pz0 + 0.05), Vector3(px, py + 1.9, pz0 + 0.05), 0.04, 0.04, 5, false)
		B.add_cylinder("aluminium", Vector3(x0 + 0.4, py + 1.75, pz0 + 0.05), Vector3(x0 + 3.0, py + 1.75, pz0 + 0.05), 0.02, 0.02, 5, true)
		for k in 3:
			B.add_box(["laundry_white", "laundry_blue"][k % 2], Vector3(x0 + 0.9 + k * 0.7, py + 1.4, pz0 + 0.05), Vector3(0.38, 0.6, 0.025))
	_antenna(Vector3(x0 + (x1 - x0) * 0.7, 5.6 + (z1 - z0) * 0.5 * tan(deg_to_rad(25)), (z0 + z1) * 0.5))
	_side_ac(x1, z0 + 2.0, 1.0)
	var bk := _boundary_kind()
	if bk != "none":
		_boundary(bk, 0.2, w - 0.2, 0.2, x1 - 2.0, x1)
	_nameplate(Vector3(x1 - 2.2, 0, 0.15))
	_clutter(x0, x1 - 2.5, z0 - 1.0)
	return {"door": Vector3(x1 - 1.0, 0, z0 - 0.6), "top": 8.5}

## 文化住宅: outside steel stair, open 2F gallery, doors in a row, mailbox rack
static func _bunka(w: float, d: float) -> Dictionary:
	var n := clampi(int((w - 3.0) / 3.0), 3, 5)
	var x0 := 2.4; var x1 := w - 0.5
	var uw := (x1 - x0) / n
	var z0 := 2.2; var z1 := minf(d - 0.8, z0 + 6.5)
	var wall: String = ["mortar_grey", "hk_tin_wall", "plaster_cream"][rng.randi() % 3]
	_vol(wall, x0, x1, 0, 5.4, z0, z1)
	var roof: String = ["hk_tin_blue", "hk_tin_red", "sheet_metal_roof"][rng.randi() % 3]
	Kit.gable_roof(B, x0, z0 - 1.2, x1, z1, 5.4, 18, 0.4, roof, "x", wall)
	# 2F gallery slab + rail + posts
	_vol("concrete_old", x0, x1, 2.55, 2.75, z0 - 1.2, z0)
	Kit.railing(B, Vector3(x0, 2.75, z0 - 1.15), Vector3(x1, 2.75, z0 - 1.15), 1.0, "balcony")
	Kit.add_box_collider(body, Vector3((x0 + x1) * 0.5, 3.3, z0 - 1.15), Vector3(x1 - x0, 1.1, 0.1))
	var px := x0 + 0.1
	while px <= x1:
		B.add_cylinder("steel_rust", Vector3(px, 0, z0 - 1.1), Vector3(px, 2.6, z0 - 1.1), 0.05, 0.05, 6, false)
		px += uw
	for i in n:
		var cx := x0 + uw * (i + 0.5)
		for fy: float in [0.0, 2.75]:
			_door(Vector3(cx - uw * 0.25, fy, z0), OUT, 0.8, 1.95, "hk_tin_blue" if fy > 0 else "aluminium")
			_win(Vector3(cx + uw * 0.18, fy + 1.0, z0), OUT, 0.8, 0.7, "aluminium", "hk_glass", 1)
			Kit.meter_box(B, Vector3(cx + uw * 0.42, fy + 1.6, z0), OUT)
	# outside stair at the west end, rising toward the street then along the gallery
	Kit.stairs(B, body, Vector3(1.3, 0, z1 - 0.4), Vector3(1.3, 2.75, z0 - 0.3), 0.9, "steel_rust")
	_vol("steel_rust", 0.8, x0, 2.6, 2.75, z0 - 1.2, z0 + 0.3)
	Kit.railing(B, Vector3(0.85, 0.1, z1 - 0.4), Vector3(0.85, 2.85, z0 - 0.3), 0.95, "pipe")
	# mailbox rack by the stair foot
	for k in n * 2:
		B.add_box("aluminium", Vector3(0.9 + (k % n) * 0.28, 1.1 + (k / n) * 0.3, z1 + 0.15), Vector3(0.25, 0.26, 0.3))
	Kit.bicycle(B, Vector3(x0 + 0.8, 0, 0.9), PI * 0.5, "metal_dark")
	Kit.bicycle(B, Vector3(x0 + 1.5, 0, 1.0), PI * 0.5 + 0.15, "steel_painted_green")
	_side_ac(x1, z1 - 1.5, 1.0)
	return {"door": Vector3(x0 + uw * 0.25, 0, z0 - 0.6), "top": 7.5}

## 모르타르 주택: grey mortar, aluminium sashes, 2F balcony, block wall with gate, hipped roof
static func _mortar(w: float, d: float) -> Dictionary:
	var x0 := 0.8; var x1 := w - 0.8
	var z0 := rng.randf_range(2.5, 3.5); var z1 := minf(d - 1.0, z0 + 8.0)
	var wall: String = "mortar_grey" if rng.randf() < 0.7 else "plaster_cream"
	_vol(wall, x0, x1, 0, 5.8, z0, z1)
	B.add_box("concrete_old", Vector3((x0 + x1) * 0.5, 2.95, z0 - 0.03), Vector3(x1 - x0, 0.12, 0.08))
	var roof: String = ["tile_roof_blue", "tile_roof_grey", "hk_tin_red"][rng.randi() % 3]
	Kit.hip_roof(B, x0, z0, x1, z1, 5.8, 27, 0.55, roof)
	_door(Vector3(x0 + 1.2, 0, z0), OUT, 1.0, 2.1, "aluminium")
	Kit.lean_to_roof(B, x0 + 0.4, z0 - 1.0, x0 + 2.0, z0, 2.5, 10, 0.1, "aluminium", "-z", wall)
	_win(Vector3(x1 - 2.0, 0.9, z0), OUT, 2.4, 1.3, "aluminium", "hk_glass", 2)
	_win(Vector3(x0 + 1.4, 3.6, z0), OUT, 0.9, 0.9)
	Kit.balcony(B, Vector3(x1 - 2.0, 3.05, z0), 3.0, 0.9, OUT, "balcony", rng.randf() < 0.6, rng.randi())
	_door(Vector3(x1 - 2.0, 3.05, z0), OUT, 1.8, 1.9, "hk_glass")
	_boundary("block", 0.2, w - 0.2, 0.2, x0 + 0.6, x0 + 1.9)
	_side_ac(x1, z0 + 2.5, 1.0)
	_propane(Vector3(x1 + 0.25, 0, z1 - 1.0))
	if rng.randf() < 0.5:
		_antenna(Vector3((x0 + x1) * 0.5, 7.5, (z0 + z1) * 0.5))
	_nameplate(Vector3(x0 + 0.4, 0, 0.15))
	return {"door": Vector3(x0 + 1.2, 0, z0 - 0.6), "top": 8.5}

## 조립식 주택: siding, slate gable, carport beside the house
static func _prefab(w: float, d: float) -> Dictionary:
	var cp := 3.2
	var x0 := cp + 0.6; var x1 := w - 0.6
	var z0 := 2.0; var z1 := minf(d - 1.0, z0 + 8.5)
	var wall: String = ["hk_siding_beige", "hk_siding_grey", "hk_siding_brown"][rng.randi() % 3]
	_vol(wall, x0, x1, 0, 5.7, z0, z1)
	_lines(wall, x0, x1, 0.3, 5.6, z0, 0.3)
	Kit.gable_roof(B, x0, z0, x1, z1, 5.7, 24, 0.45, "hk_slate", "z" if rng.randf() < 0.5 else "x", wall)
	_door(Vector3(x0 + 1.0, 0.3, z0), OUT, 0.95, 2.1, "hk_siding_brown")
	B.add_box("concrete", Vector3(x0 + 1.0, 0.15, z0 - 0.6), Vector3(1.6, 0.3, 1.2))
	_win(Vector3(x1 - 1.6, 0.9, z0), OUT, 1.8, 1.2, "aluminium", "hk_glass", 2)
	_win(Vector3(x0 + 1.0, 3.5, z0), OUT, 0.8, 1.0)
	_win(Vector3(x1 - 1.6, 3.5, z0), OUT, 1.6, 1.1)
	# carport: four posts + translucent roof
	for p: Vector2 in [Vector2(0.3, 0.6), Vector2(0.3, 5.8)]:
		B.add_cylinder("aluminium", Vector3(p.x, 0, p.y), Vector3(p.x, 2.4, p.y), 0.05, 0.05, 6, false)
	B.add_box("aluminium", Vector3(cp * 0.5 + 0.2, 2.45, 3.2), Vector3(cp + 0.2, 0.08, 5.6))
	B.add_box("glass_frosted", Vector3(cp * 0.5 + 0.2, 2.5, 3.2), Vector3(cp + 0.1, 0.03, 5.5))
	_vol("concrete", 0, cp + 0.6, -0.02, 0.04, 0, 6.5, false)
	if rng.randf() < 0.5:
		_vol("hk_tin_blue", 0.8, 2.6, 0, 1.4, 1.2, 4.8)     # a parked kei car stand-in
		_vol("hk_glass", 0.9, 2.5, 1.0, 1.35, 1.4, 2.4, false)
	_boundary("fence", cp + 0.6, w - 0.2, 0.2, x0 + 0.4, x0 + 1.6)
	_side_ac(x1, z0 + 2.0, 1.0)
	return {"door": Vector3(x0 + 1.0, 0, z0 - 0.8), "top": 8.5}

## 협소 3층: galvalume box, 片流れ roof, ground-floor garage
static func _narrow3(w: float, d: float) -> Dictionary:
	var x0 := 0.3; var x1 := w - 0.3
	var z0 := 0.6; var z1 := minf(d - 0.6, z0 + 9.0)
	var wall: String = "hk_galva" if rng.randf() < 0.6 else "hk_siding_grey"
	_vol(wall, x0, x1, 0, 8.6, z0, z1)
	Kit.lean_to_roof(B, x0, z0, x1, z1, 8.6, 9, 0.25, "hk_galva", "-z" if rng.randf() < 0.5 else "+z", wall)
	var gw := minf(2.8, x1 - x0 - 1.3)
	B.add_box("shutter_metal", Vector3(x0 + gw * 0.5 + 0.1, 1.1, z0 - 0.04), Vector3(gw, 2.2, 0.06))
	_door(Vector3(x1 - 0.6, 0.2, z0), OUT, 0.85, 2.0, "wood_dark")
	B.add_box("concrete", Vector3(x1 - 0.6, 0.1, z0 - 0.4), Vector3(1.0, 0.2, 0.8))
	_win(Vector3((x0 + x1) * 0.5, 3.6, z0), OUT, x1 - x0 - 1.2, 0.5, "metal_dark", "hk_glass", 1)
	_win(Vector3(x1 - 1.0, 6.0, z0), OUT, 0.6, 1.4, "metal_dark", "hk_glass", 1)
	B.add_box("wood_light", Vector3(x0 + 1.2, 6.0, z0 - 0.05), Vector3(1.6, 1.6, 0.06))   # wood-slat accent panel
	_side_ac(x0, z1 - 1.5, -1.0)
	return {"door": Vector3(x1 - 0.6, 0, z0 - 0.5), "top": 9.5}

## 소형 맨션: RC four storeys, balconies to the street, flat parapet roof, bicycle shed
static func _mansion(w: float, d: float) -> Dictionary:
	var x0 := 1.0; var x1 := w - 1.0
	var z0 := 3.0; var z1 := minf(d - 1.0, z0 + 10.0)
	var fh := 2.9; var nf := 4
	var wall: String = "hk_tile_wall" if rng.randf() < 0.5 else "plaster_cream"
	_vol(wall, x0, x1, 0, fh * nf + 0.2, z0, z1)
	Kit.flat_parapet_roof(B, x0, z0, x1, z1, fh * nf + 0.2, 0.9, wall)
	var nu := clampi(int((x1 - x0) / 4.2), 2, 4)
	var uw := (x1 - x0) / nu
	for f in nf:
		for i in nu:
			var cx := x0 + uw * (i + 0.5)
			if f == 0:
				_win(Vector3(cx, 0.9, z0), OUT, uw - 1.6, 1.3)
			else:
				Kit.balcony(B, Vector3(cx, f * fh + 0.15, z0), uw - 0.3, 1.1, OUT, "balcony", rng.randf() < 0.35, rng.randi())
				_door(Vector3(cx, f * fh + 0.15, z0), OUT, uw - 1.6, 2.0, "hk_glass")
				if rng.randf() < 0.6:
					Kit.ac_unit(B, Vector3(cx + uw * 0.36, f * fh + 0.2, z0 - 0.4), OUT)
	# entrance hall on the west end at ground level
	_vol("hk_glass", x0 - 0.05, x0 + 2.6, 0.0, 2.5, z0 - 0.06, z0 - 0.01, false)
	B.add_box("concrete", Vector3(x0 + 1.3, 2.7, z0 - 0.8), Vector3(3.0, 0.2, 1.6))
	var l := Label3D.new()
	l.text = ["メゾン朝霧", "コーポ松里", "ハイツ川端"][rng.randi() % 3]
	l.font = Kit._sign_font(); l.font_size = 64; l.pixel_size = 0.004
	l.modulate = Color(0.2, 0.18, 0.16); l.outline_size = 0
	l.transform = Kit.frame * Transform3D(Basis(Vector3.UP, PI), Vector3(x0 + 1.3, 3.1, z0 - 0.03))
	parent.add_child(l)
	# bicycle shed
	B.add_box("hk_tin_green", Vector3(w - 2.5, 2.1, 1.5), Vector3(4.0, 0.06, 2.0))
	for p: float in [w - 4.3, w - 0.7]:
		B.add_cylinder("steel_painted_green", Vector3(p, 0, 2.3), Vector3(p, 2.1, 2.3), 0.04, 0.04, 6, false)
	for k in 4:
		Kit.bicycle(B, Vector3(w - 4.0 + k * 0.85, 0, 1.4), PI * 0.5 + rng.randf_range(-0.1, 0.1), ["metal_dark", "aluminium", "steel_painted_green"][k % 3])
	_boundary("fence", 0.2, w - 5.0, 0.2, x0 + 0.4, x0 + 2.4)
	return {"door": Vector3(x0 + 1.3, 0, z0 - 0.6), "top": fh * nf + 1.2}

## 점포 겸 주택: shop below (open, shuttered, or long closed), flat above
static func _shophouse(w: float, d: float) -> Dictionary:
	var x0 := 0.2; var x1 := w - 0.2
	var z1 := d - 0.8
	var wall: String = ["mortar_grey", "plaster_cream", "hk_tin_wall", "hk_siding_beige"][rng.randi() % 4]
	var state: String = ["open", "shutter", "closed"][rng.randi() % 3]
	_vol(wall, x0, x1, 0, 6.0, 0.0, z1)
	_vol("interior_warm" if state == "open" else "interior_dark", x0 + 0.3, x1 - 0.3, 0.0, 2.6, -0.02, 0.4, false)
	if state == "open":
		_win(Vector3((x0 + x1) * 0.5, 0.05, 0.0), OUT, x1 - x0 - 0.8, 2.4, "aluminium", "glass_clear", 4)
	else:
		B.add_box("shutter_metal" if state == "shutter" else "steel_rust", Vector3((x0 + x1) * 0.5, 1.3, -0.06), Vector3(x1 - x0 - 0.6, 2.6, 0.05))
		_lines("metal_dark", x0 + 0.3, x1 - 0.3, 0.1, 2.6, -0.08, 0.12)
	# sign board (blank on closed shops: a lighter rectangle where the letters were)
	var sc: Color = [Color(0.78, 0.2, 0.15), Color(0.2, 0.35, 0.55), Color(0.92, 0.9, 0.84), Color(0.25, 0.45, 0.3)][rng.randi() % 4]
	B.add_box_mat("hk_sign_%d" % sc.to_rgba32(), Mats.solid_color(sc.darkened(0.35) if state == "closed" else sc, 0.7), Vector3((x0 + x1) * 0.5, 3.05, -0.12), Vector3(x1 - x0 - 0.2, 0.75, 0.14))
	if state != "closed":
		var l := Label3D.new()
		l.text = ["たばこ・雑貨", "クリーニング", "酒・米", "理容", "文具", "電器", "金物"][rng.randi() % 7]
		l.font = Kit._sign_font(); l.font_size = 72; l.pixel_size = 0.0055
		l.modulate = Color(0.97, 0.95, 0.9) if sc.get_luminance() < 0.5 else Color(0.15, 0.12, 0.1)
		l.outline_size = 0
		l.transform = Kit.frame * Transform3D(Basis(Vector3.UP, PI), Vector3((x0 + x1) * 0.5, 3.05, -0.2))
		parent.add_child(l)
	else:
		B.add_box("plaster_white", Vector3((x0 + x1) * 0.5, 3.05, -0.2), Vector3((x1 - x0) * 0.55, 0.35, 0.02))
	_win(Vector3((x0 + x1) * 0.5, 4.0, 0.0), OUT, minf(2.4, x1 - x0 - 1.0), 1.2, "aluminium", "hk_glass", 2)
	if rng.randf() < 0.5:
		Kit.lean_to_roof(B, x0, 0.0, x1, z1, 6.0, 8, 0.2, "hk_tin_blue", "+z", wall)
	else:
		Kit.flat_parapet_roof(B, x0, 0.0, x1, z1, 6.0, 0.6, wall)
	if state != "closed":
		Kit.awning(B, Vector3((x0 + x1) * 0.5, 2.65, 0.0), x1 - x0 - 0.4, 1.1, 0.4, OUT, [Color(0.2, 0.4, 0.3), Color(0.6, 0.18, 0.15), Color(0.85, 0.6, 0.2)][rng.randi() % 3])
	_side_ac(x1, z1 - 1.5, 1.0)
	return {"door": Vector3((x0 + x1) * 0.5, 0, -0.6), "top": 7.5}

## 빈집·공터: overgrown lot (leaning wall, for-sale board) or monthly parking
static func _vacant(w: float, d: float) -> Dictionary:
	if rng.randf() < 0.45:
		_vol("asphalt", 0, w, -0.02, 0.05, 0.0, d, false)
		var n := int(w / 2.5)
		for i in n + 1:
			B.add_box("road_line_white", Vector3(0.3 + i * 2.5, 0.06, d * 0.55), Vector3(0.1, 0.01, d * 0.7))
		for i in n:
			B.add_box("concrete", Vector3(0.3 + i * 2.5 + 1.25, 0.1, d - 1.2), Vector3(1.2, 0.12, 0.15))
		_sign_board(Vector3(0.6, 0, 0.4), "月極駐車場", "空きあり")
		Kit.railing(B, Vector3(1.6, 0, 0.2), Vector3(w - 0.3, 0, 0.2), 0.5, "pipe")
		return {"door": Vector3(w * 0.5, 0, 0.2), "top": 2.0}
	_vol("hk_weeds", 0, w, -0.02, 0.06, 0, d, false)
	for k in int(w * d / 6.0):
		var p := Vector3(rng.randf_range(0.3, w - 0.3), 0, rng.randf_range(0.5, d - 0.3))
		var h := rng.randf_range(0.3, 1.1)
		B.add_box("hk_weeds" if k % 3 else "hk_hedge", p + Vector3(0, h * 0.5, 0), Vector3(rng.randf_range(0.4, 1.0), h, rng.randf_range(0.4, 1.0)), Basis(Vector3.UP, rng.randf() * TAU))
	# leaning block wall remnant
	var lean := Basis(Vector3.RIGHT, deg_to_rad(rng.randf_range(4.0, 9.0)))
	B.add_box("concrete_old", Vector3(w * 0.5, 0.55, 0.2), Vector3(w - 1.0, 1.1, 0.15), lean)
	Kit.add_box_collider(body, Vector3(w * 0.5, 0.55, 0.2), Vector3(w - 1.0, 1.1, 0.15))
	_sign_board(Vector3(w - 1.2, 0, 0.5), "売地", "朝霧不動産")
	if rng.randf() < 0.5:   # leftover kitchen garden in one corner
		for k in 3:
			_vol("dirt", 1.0, 4.0, 0, 0.18, d - 3.0 + k * 0.9, d - 2.6 + k * 0.9, false)
	return {"door": Vector3(w * 0.5, 0, 0.0), "top": 1.5}

static func _sign_board(base: Vector3, big: String, small: String) -> void:
	for dx: float in [-0.45, 0.45]:
		B.add_cylinder("aluminium", base + Vector3(dx, 0, 0), base + Vector3(dx, 1.9, 0), 0.03, 0.03, 5, false)
	B.add_box("plastic_white", base + Vector3(0, 1.5, 0), Vector3(1.1, 0.8, 0.04))
	var t := [[big, 0.0045, 1.62], [small, 0.0026, 1.3]]
	for e: Array in t:
		var l := Label3D.new()
		l.text = e[0]
		l.font = Kit._sign_font(); l.font_size = 64; l.pixel_size = e[1]
		l.modulate = Color(0.7, 0.12, 0.1) if e[0] == big else Color(0.15, 0.15, 0.2)
		l.outline_size = 0
		l.transform = Kit.frame * Transform3D(Basis(Vector3.UP, PI), base + Vector3(0, e[2], -0.03))
		parent.add_child(l)

## 寺: 山門 on the street, 本堂 with a deep hipped roof, graves, a big ginkgo
static func _tera(w: float, d: float) -> Dictionary:
	var cx := w * 0.5
	_vol("gravel", 0, w, -0.02, 0.04, 0, d, false)
	# 築地塀 along the front with the gate in the middle
	for seg: Array in [[0.5, cx - 2.2], [cx + 2.2, w - 0.5]]:
		_vol("plaster_white", seg[0], seg[1], 0, 2.0, 0.3, 0.75)
		Kit.gable_roof(B, seg[0], 0.3, seg[1], 0.75, 2.0, 30, 0.25, "tile_roof_grey", "x", "plaster_white")
		var x: float = seg[0] + 0.3
		while x < seg[1] - 0.3:
			B.add_box("hk_black", Vector3(x, 1.4, 0.27), Vector3(1.0, 0.06, 0.04))
			x += 1.6
	# 山門
	for px: float in [cx - 1.8, cx + 1.8]:
		for pz: float in [0.2, 1.6]:
			B.add_cylinder("wood_dark", Vector3(px, 0, pz), Vector3(px, 3.6, pz), 0.16, 0.16, 8, true)
			Kit.add_box_collider(body, Vector3(px, 1.8, pz), Vector3(0.32, 3.6, 0.32))
	B.add_box("wood_dark", Vector3(cx, 3.7, 0.9), Vector3(4.2, 0.3, 1.8))
	Kit.gable_roof(B, cx - 2.2, 0.0, cx + 2.2, 1.8, 3.9, 32, 0.9, "tile_roof_grey", "x", "wood_dark")
	# path
	_vol("stone_wall", cx - 1.0, cx + 1.0, -0.01, 0.07, 1.8, d * 0.45, false)
	# 本堂
	var hz0 := d * 0.45; var hz1 := minf(d - 3.0, hz0 + 11.0)
	var hx0 := cx - 7.0; var hx1 := cx + 7.0
	_vol("stone_wall", hx0 - 0.6, hx1 + 0.6, 0, 0.8, hz0 - 0.6, hz1 + 0.6)
	_vol("wood_dark", hx0, hx1, 0.8, 5.0, hz0, hz1)
	_vol("hk_shoji", hx0 + 1.0, hx1 - 1.0, 1.0, 3.6, hz0 - 0.05, hz0 - 0.01, false)
	for k in 8:
		B.add_cylinder("wood_dark", Vector3(hx0 + 0.2 + k * 1.95, 0.8, hz0 - 1.4), Vector3(hx0 + 0.2 + k * 1.95, 4.6, hz0 - 1.4), 0.13, 0.13, 8, false)
	B.add_box("wood_light", Vector3(cx, 0.85, hz0 - 0.8), Vector3(hx1 - hx0, 0.1, 1.6))
	Kit.stairs(B, body, Vector3(cx, 0, hz0 - 2.8), Vector3(cx, 0.85, hz0 - 1.6), 3.0, "stone_wall")
	Kit.hip_roof(B, hx0 - 1.4, hz0 - 1.4, hx1, hz1, 5.0, 40, 1.6, "tile_roof_grey")
	# graves to the east, ginkgo to the west
	var gx := hx1 + 2.0
	if w - gx > 3.0:
		var z := 3.0
		while z < d - 1.5:
			var x := gx
			while x < w - 1.0:
				if rng.randf() < 0.8:
					_vol("hk_stone", x - 0.3, x + 0.3, 0, 0.25, z - 0.3, z + 0.3, false)
					_vol("hk_stone", x - 0.18, x + 0.18, 0.25, rng.randf_range(1.0, 1.35), z - 0.13, z + 0.13)
				x += 1.3
			z += 1.6
	var tx := maxf(2.5, hx0 - 3.5); var tz := d * 0.35
	B.add_cylinder("wood_dark", Vector3(tx, 0, tz), Vector3(tx, 7.0, tz), 0.55, 0.3, 10, false)
	Kit.add_box_collider(body, Vector3(tx, 2.0, tz), Vector3(1.0, 4.0, 1.0))
	for k in 6:
		var a := k * TAU / 6.0
		var c := Vector3(tx + cos(a) * 2.4, 7.5 + (k % 2) * 1.4, tz + sin(a) * 2.4)
		B.add_box("hk_ginkgo", c, Vector3(3.6, 3.0, 3.6), Basis(Vector3.UP, a))
	B.add_box("hk_ginkgo", Vector3(tx, 10.5, tz), Vector3(4.0, 3.4, 4.0), Basis(Vector3.UP, 0.4))
	B.add_box("hk_ginkgo", Vector3(tx, 0.03, tz), Vector3(6.0, 0.02, 6.0), Basis(Vector3.UP, 0.7))   # fallen leaves
	var l := Label3D.new()
	l.text = "浄光寺"
	l.font = Kit._sign_font(); l.font_size = 64; l.pixel_size = 0.005
	l.modulate = Color(0.12, 0.1, 0.08); l.outline_size = 0
	l.transform = Kit.frame * Transform3D(Basis(Vector3.UP, PI), Vector3(cx + 2.6, 1.3, 0.24))
	parent.add_child(l)
	B.add_box("wood_light", Vector3(cx + 2.6, 1.3, 0.27), Vector3(0.36, 1.2, 0.04))
	return {"door": Vector3(cx, 0, 0.0), "top": 12.0}
