class_name Arcade
extends Node3D
## あさぎり通り商店街 — covered shopping arcade running south from the station plaza (x 0, z 24..120).
## Two rows of narrow two/three-storey shops (fronts at x ±FX, 11 m deep) under an arched translucent roof;
## ~30% shuttered; side alleys at z 55 (east) and z 95 (west) to service lanes behind each row.
## The east lot z 110..124 is left for the 柳瀬写真館 corner (built separately).

const WY := TownPlan.WALK_Y
const BY := TownPlan.PAD_Y - 0.1
const FX := 4.6            # shop front plane |x|
const D := 11.0            # shop depth
const BACK := FX + D       # 15.6: rear wall |x|
const LANE := 18.5         # service lane outer edge |x|
const Z0 := 24.0
const Z1 := 124.0
const COL_X := 3.9
const COL_H := 7.4         # column top above floor
const RISE := 1.5
const BAY := 6.0

## kinds: glass / open / noren / shutter.  style: modern (flat roof) / machiya (tiled gable)
## [z0, z1, name, kind, style, bg, fg, vert, extra]
const WEST := [
	[24.0, 30.0, "喫茶 しずく", "noren", "machiya", Color("3a281d"), Color("f2e2c4"), "珈琲", "red"],
	[30.0, 36.0, "文具 さくらや", "glass", "modern", Color("f6e4e8"), Color("6a2638"), "", "gacha"],
	[36.0, 40.5, "", "shutter", "modern", Color("b8b4aa"), Color("5a5650"), "", "lease"],
	[40.5, 49.0, "青果 八百春", "open", "machiya", Color("f2e8cc"), Color("285224"), "八百春", "veg"],
	[49.0, 55.0, "理容 ミナト", "glass", "modern", Color("eef4fa"), Color("1e3e66"), "", "barber"],
	[55.0, 61.0, "", "shutter", "machiya", Color("a89c88"), Color("4a4036"), "", ""],
	[61.0, 69.0, "青木書店", "glass", "machiya", Color("e8e0cc"), Color("222838"), "青木書店", "books"],
	[69.0, 74.0, "和菓子 つる屋", "noren", "machiya", Color("f0e6d2"), Color("4c261e"), "つる屋", "red"],
	[74.0, 81.0, "朝霧薬局", "glass", "modern", Color("eef6ee"), Color("1f6438"), "くすり", ""],
	[81.0, 86.0, "", "shutter", "modern", Color("c4c0b8"), Color("5a5650"), "", "closing"],
	[86.0, 93.5, "そば処 霧見", "noren", "machiya", Color("2e241c"), Color("f0e4cc"), "手打そば", "cream"],
	[96.5, 103.0, "酒 丸十", "noren", "machiya", Color("2b221a"), Color("efe5ce"), "地酒丸十", "blue"],
	[103.0, 108.0, "", "shutter", "machiya", Color("9c968a"), Color("4a4036"), "", "lease"],
	[108.0, 114.0, "クリーニング白鳥", "glass", "modern", Color("e4f0f6"), Color("1f4e78"), "", ""],
	[114.0, 120.0, "デンキの高橋", "glass", "modern", Color("26568c"), Color("ffffff"), "", ""],
]
const EAST := [
	[24.0, 32.0, "ベーカリーあさぎり", "glass", "modern", Color("f6ebd4"), Color("6c381c"), "", "bread"],
	[32.0, 37.0, "", "shutter", "modern", Color("b0aca4"), Color("5a5650"), "", ""],
	[37.0, 43.0, "花屋 はなみずき", "open", "modern", Color("edf4e6"), Color("325a2c"), "花屋", "flowers"],
	[43.0, 50.0, "鮮魚 みなみ", "open", "machiya", Color("224468"), Color("f4f0e4"), "鮮魚", "fish"],
	[50.0, 53.5, "たばこ 川端", "glass", "machiya", Color("e8dec8"), Color("32261c"), "たばこ", "tobacco"],
	[56.5, 62.0, "豆腐処 山田", "noren", "machiya", Color("f4eee0"), Color("28362a"), "", "cream"],
	[62.0, 67.0, "", "shutter", "modern", Color("bcb8ae"), Color("5a5650"), "", "lease"],
	[67.0, 75.0, "食堂 かわべ", "noren", "modern", Color("f6e6cc"), Color("7c281c"), "大衆食堂", "red"],
	[75.0, 80.0, "洋品店 すみれ", "glass", "modern", Color("f2e4ee"), Color("542a48"), "", "clothes"],
	[80.0, 87.0, "金物 ナカムラ", "open", "machiya", Color("d8d0be"), Color("282420"), "", "hardware"],
	[87.0, 92.0, "", "shutter", "machiya", Color("a49a8a"), Color("4a4036"), "", "closing"],
	[92.0, 98.0, "呉服 まつだ", "glass", "machiya", Color("2b3248"), Color("efe5d0"), "呉服", "clothes"],
	[98.0, 104.0, "朝霧茶舗", "noren", "machiya", Color("2e4430"), Color("ece4cc"), "銘茶", "green"],
	[104.0, 110.0, "印刷・印章 田中", "glass", "modern", Color("dfd6c2"), Color("26201c"), "", ""],
]
const FACADE_MODERN := ["plaster_cream", "mortar_grey", "plaster_white", "brick_brown", "concrete_old"]
const FACADE_MACHIYA := ["wood_dark", "plaster_white", "wood_weathered", "plaster_cream"]

var B: Kit.Batch
var R: Kit.Batch           # roof glazing (no shadows)
var body: StaticBody3D
var rng := RandomNumberGenerator.new()
var _lit: Array[OmniLight3D] = []
var _probe_ref: ReflectionProbe

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	rng.seed = 4242
	B = Kit.Batch.new()
	R = Kit.Batch.new()
	body = Kit.make_body(self, "paving", "ArcadeBody")
	_ground()
	var i := 0
	for s: Array in WEST:
		_shop(-1.0, s, i); i += 1
	for s: Array in EAST:
		_shop(1.0, s, i); i += 1
	_alleys()
	_canopy()
	_gates()
	_furniture()
	B.commit(self, "Arcade")
	R.commit(self, "ArcadeRoof", false)
	_probe()
	_markers()
	Game.scene_changed.connect(_on_scene)
	_on_scene(Game.state)
	print("arcade built in %d ms" % (Time.get_ticks_msec() - t0))

func _probe() -> void:
	# under the milky roof the fill light is diffuse and neutral, not open blue sky
	var rp := ReflectionProbe.new()
	rp.position = Vector3(0, WY + (COL_H + RISE) * 0.5, (20.0 + Z1) * 0.5)
	rp.size = Vector3(FX * 2.0 + 0.4, COL_H + RISE + 1.0, Z1 - 20.0 + 1.0)
	rp.blend_distance = 1.0
	rp.interior = true
	rp.box_projection = true
	rp.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	rp.ambient_color = Color(0.9, 0.88, 0.82)
	rp.ambient_color_energy = 0.6
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(rp)
	_probe_ref = rp

func _on_scene(s: Dictionary) -> void:
	var h: float = s.get("hour", 15.0)
	var dark: bool = h < 7.0 or h > 16.5 or s.get("weather", "clear") != "clear"
	for l in _lit:
		l.light_energy = 1.1 if dark else 0.35
	if _probe_ref:
		var day := clampf((minf(h - 6.0, 18.5 - h)) / 2.0, 0.15, 1.0)
		_probe_ref.ambient_color_energy = 0.6 * day

# ------------------------------------------------------------------ helpers
## world box from street-relative coords: side s (-1 west, +1 east), z range, y range (above WY), depth range (d=0 at front, + into the shop)
func _sb(s: float, z0: float, z1: float, y0: float, y1: float, d0: float, d1: float) -> Array:
	var xa := s * (FX + d0)
	var xb := s * (FX + d1)
	return [Vector3(minf(xa, xb), WY + y0, z0), Vector3(maxf(xa, xb), WY + y1, z1)]

func _box(mat: String, bb: Array, collide := false) -> void:
	B.add_box(mat, (bb[0] + bb[1]) * 0.5, bb[1] - bb[0])
	if collide:
		Kit.add_box_collider(body, (bb[0] + bb[1]) * 0.5, bb[1] - bb[0])

func _boxc(c: Color, bb: Array, rough := 0.6, metal := 0.0, collide := false) -> void:
	B.add_box_mat("c_" + c.to_html(false) + "_%.1f%.1f" % [rough, metal], Mats.solid_color(c, rough, metal), (bb[0] + bb[1]) * 0.5, bb[1] - bb[0])
	if collide:
		Kit.add_box_collider(body, (bb[0] + bb[1]) * 0.5, bb[1] - bb[0])

func _glow(c: Color, bb: Array, e := 1.2) -> void:
	B.add_box_mat("g_" + c.to_html(false) + "_%.1f" % e, Mats.emissive(c, e), (bb[0] + bb[1]) * 0.5, bb[1] - bb[0])

func _p(s: float, z: float, y: float, d: float) -> Vector3:
	return Vector3(s * (FX + d), WY + y, z)

func _label(text: String, pos: Vector3, facing: Vector3, size: float, col: Color, fs := 64) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Kit._sign_font()
	l.font_size = fs
	l.pixel_size = size
	l.modulate = col
	l.outline_size = 0
	l.double_sided = false
	l.position = pos
	l.basis = Kit.facing_basis(facing)
	add_child(l)
	return l

# ------------------------------------------------------------------ ground
func _ground() -> void:
	var pave := M.paving()
	# main slab (street + shop footprints + service lanes), and the two lane stubs reaching the plaza sidewalk
	for r: Array in [[-LANE, LANE, Z0, Z1], [-LANE, -10.0, 14.0, Z0], [10.0, LANE, 14.0, Z0]]:
		var mn := Vector3(r[0], BY, r[2])
		var mx := Vector3(r[1], WY, r[3])
		B.add_box_mat("paving", pave, (mn + mx) * 0.5, mx - mn)
		Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)
	# arcade street tiles: warm bands every 3 m with a grey centre band and drain lines at the shop fronts
	var cA := Mats.solid_color(Color(0.62, 0.5, 0.42), 0.8, 0.0)
	var cB := Mats.solid_color(Color(0.74, 0.7, 0.62), 0.8, 0.0)
	var k := 0
	var z := 20.0
	while z < Z1 - 0.1:
		var z1 := minf(z + 3.0, Z1)
		B.add_box_mat("tile_a" if k % 2 == 0 else "tile_b", cA if k % 2 == 0 else cB, Vector3(0, WY + 0.003, (z + z1) * 0.5), Vector3(FX * 2.0, 0.006, z1 - z - 0.04))
		k += 1
		z = z1
	B.add_box_mat("tile_c", Mats.solid_color(Color(0.5, 0.5, 0.5), 0.8, 0.0), Vector3(0, WY + 0.005, (20.0 + Z1) * 0.5), Vector3(1.2, 0.006, Z1 - 20.0))
	B.add_box_mat("tactile", Mats.solid_color(Color(0.85, 0.7, 0.15), 0.55, 0.0), Vector3(0, WY + 0.008, (20.0 + Z1) * 0.5), Vector3(0.3, 0.012, Z1 - 20.0))
	for sx: float in [-1.0, 1.0]:
		B.add_box("metal_dark", Vector3(sx * (FX - 0.25), WY + 0.004, (20.0 + Z1) * 0.5), Vector3(0.22, 0.008, Z1 - 20.0))
		# block wall along the outer edge of the service lane
		# (gaps where the side alleys continue out into the back lanes)
		var wx := sx * (LANE + 0.08)
		var gap: Array = [53.5, 56.5] if sx > 0 else [93.5, 96.5]
		for seg: Array in [[14.0, gap[0]], [gap[1], Z1]]:
			var zc: float = (seg[0] + seg[1]) * 0.5
			var zl: float = seg[1] - seg[0]
			B.add_box("concrete_old", Vector3(wx, WY + 0.7, zc), Vector3(0.16, 1.4, zl))
			Kit.add_box_collider(body, Vector3(wx, WY + 0.7, zc), Vector3(0.16, 1.4, zl))

# ------------------------------------------------------------------ shops
func _shop(s: float, d: Array, idx: int) -> void:
	var z0: float = d[0]
	var z1: float = d[1]
	var shop_name: String = d[2]
	var kind: String = d[3]
	var style: String = d[4]
	var bg: Color = d[5]
	var fg: Color = d[6]
	var vert: String = d[7]
	var extra: String = d[8]
	var w := z1 - z0
	var zc := (z0 + z1) * 0.5
	var out := Vector3(-s, 0, 0)          # facing the street
	var machiya := style == "machiya"
	var H: float = (rng.randf_range(5.9, 6.6) if machiya else [7.0, 7.6, 9.6][idx % 3])
	var fac: String = (FACADE_MACHIYA[idx % FACADE_MACHIYA.size()] if machiya else FACADE_MODERN[idx % FACADE_MODERN.size()])
	var room := 3.2                         # visible shop room depth
	var GF := 2.95                          # ground-floor height
	# building mass: upper floors + the back of the ground floor, with collision over the whole footprint
	_box(fac, _sb(s, z0, z1, GF, H, 0.25, D))
	_box(fac, _sb(s, z0, z1, 0.0, GF, room + 0.1, D))
	var fp := _sb(s, z0, z1, 0, H, 0.15, D)
	Kit.add_box_collider(body, (fp[0] + fp[1]) * 0.5, fp[1] - fp[0])
	# party walls (thin, slightly proud of the facade so neighbours read as separate buildings)
	for zz: float in [z0 + 0.06, z1 - 0.06]:
		_box(fac, _sb(s, zz - 0.06, zz + 0.06, 0.0, H + 0.05, -0.08, room + 0.1))
	# roof
	var xa := s * (FX + 0.25)
	var xb := s * BACK
	if machiya:
		Kit.gable_roof(B, minf(xa, xb), z0, maxf(xa, xb), z1, WY + H, 24.0, 0.3, "tile_roof_grey" if idx % 3 else "tile_roof_blue", "z", fac)
	else:
		Kit.flat_parapet_roof(B, minf(xa, xb), z0, maxf(xa, xb), z1, WY + H, 0.7, fac)
	# upper-floor windows
	var nwin := maxi(1, int(w / 2.6))
	var floors := 1 if H < 8.0 else 2
	for f in floors:
		for k in nwin:
			var wz := z0 + w * (k + 0.5) / nwin
			var style_w: String = ["curtain", "blind", "house", "frosted"][(idx + k + f) % 4] if not machiya else "wood"
			Kit.sash_window(B, _p(s, wz, GF + 0.9 + f * 2.8, 0.25 - 0.005), minf(1.7, w / nwin - 0.6), 1.25, out, style_w, true)
	if machiya:
		# lattice under the eaves + a little pent roof over the shopfront
		for k in int(w / 0.12):
			var lz := z0 + 0.2 + k * 0.12
			if lz > z1 - 0.2: break
			_box("wood_dark", _sb(s, lz - 0.02, lz + 0.02, GF + 0.55, GF + 0.85, 0.18, 0.24))
		B.add_box("tile_roof_grey", _p(s, zc, GF + 0.18, -0.25), Vector3(0.9, 0.08, w - 0.1), Basis(Vector3.BACK, s * 0.32))
	# sign band
	if kind != "shutter" or shop_name != "":
		Kit.shop_sign(self, _p(s, zc, GF - 0.12, -0.05), out, shop_name, minf(w - 0.6, 6.0), 0.58, bg, fg)
	else:
		_boxc(bg, _sb(s, z0 + 0.3, z1 - 0.3, GF - 0.42, GF + 0.18, 0.1, 0.22), 0.8)
	if vert != "":
		var vs := Kit.shop_sign(self, _p(s, z1 - 0.5, GF + 1.6, -0.55), Vector3(0, 0, -1), vert, 0.48, 0.5 + 0.42 * vert.length(), bg, fg, true)
		vs.name = "VSign"
	match kind:
		"shutter": _front_shutter(s, z0, z1, GF, extra, bg)
		"glass": _front_glass(s, z0, z1, GF, idx)
		"noren": _front_noren(s, z0, z1, GF, extra)
		"open": _front_open(s, z0, z1, GF)
	if kind != "shutter":
		_interior(s, z0, z1, GF, room, idx, extra)
	_extras(s, z0, z1, extra)

func _front_shutter(s: float, z0: float, z1: float, gf: float, extra: String, bg: Color) -> void:
	_box("shutter_metal", _sb(s, z0 + 0.12, z1 - 0.12, 0.0, gf - 0.45, 0.16, 0.2))
	_box("metal_dark", _sb(s, z0 + 0.12, z1 - 0.12, gf - 0.45, gf - 0.15, -0.05, 0.25))
	_box("metal_dark", _sb(s, z0 + 0.12, z1 - 0.12, 0.0, 0.06, 0.1, 0.2))
	var zc := (z0 + z1) * 0.5
	if extra == "lease":
		_boxc(Color(0.97, 0.97, 0.94), _sb(s, zc - 0.32, zc + 0.32, 1.15, 1.95, 0.145, 0.16))
		_label("貸店舗\nテナント募集\n朝霧不動産", _p(s, zc, 1.6, 0.14), Vector3(-s, 0, 0), 0.0016, Color(0.75, 0.12, 0.1))
	elif extra == "closing":
		_boxc(Color(0.95, 0.94, 0.9), _sb(s, zc - 0.28, zc + 0.28, 1.2, 1.85, 0.145, 0.16))
		_label("閉店の\nお知らせ\n長い間\nありがとう\nございました", _p(s, zc, 1.55, 0.14), Vector3(-s, 0, 0), 0.0012, Color(0.15, 0.15, 0.18))

func _front_glass(s: float, z0: float, z1: float, gf: float, idx: int) -> void:
	var top := gf - 0.45
	var w := z1 - z0
	# frame: sill, head, mullions; door in the middle third
	_box("aluminium", _sb(s, z0 + 0.12, z1 - 0.12, 0.0, 0.35, 0.12, 0.25))
	_box("aluminium", _sb(s, z0 + 0.12, z1 - 0.12, top - 0.06, top, 0.12, 0.25))
	var n := maxi(2, int(w / 1.5))
	for k in n + 1:
		var mz := lerpf(z0 + 0.15, z1 - 0.15, float(k) / n)
		_box("aluminium", _sb(s, mz - 0.03, mz + 0.03, 0.35, top, 0.14, 0.24))
	_box("glass_clear", _sb(s, z0 + 0.15, z1 - 0.15, 0.35, top, 0.18, 0.2))
	var dz := (z0 + z1) * 0.5
	_box("aluminium", _sb(s, dz - 0.04, dz + 0.04, 0.0, top, 0.12, 0.26))
	_boxc(Color(0.97, 0.95, 0.85), _sb(s, dz + 0.15, dz + 0.45, 1.2, 1.4, 0.115, 0.12), 0.5)
	_label("営業中", _p(s, dz + 0.3, 1.3, 0.11), Vector3(-s, 0, 0), 0.0009, Color(0.7, 0.15, 0.1))
	# awning on some modern fronts
	if idx % 3 == 1:
		Kit.awning(B, _p(s, (z0 + z1) * 0.5, gf - 0.5, 0.15), w - 0.5, 0.9, 0.35, Vector3(-s, 0, 0), [Color(0.7, 0.2, 0.18), Color(0.2, 0.35, 0.55), Color(0.3, 0.45, 0.3)][idx % 3])

func _front_noren(s: float, z0: float, z1: float, gf: float, cloth: String) -> void:
	var zc := (z0 + z1) * 0.5
	var dw := minf(2.2, z1 - z0 - 1.6)
	# wooden lattice (koshi) either side of an open doorway
	for side: float in [-1.0, 1.0]:
		var a := zc + side * dw * 0.5
		var b := z0 + 0.15 if side < 0 else z1 - 0.15
		var lo := minf(a, b); var hi := maxf(a, b)
		_box("wood_dark", _sb(s, lo, hi, 0.0, 0.4, 0.12, 0.25))
		var zz := lo + 0.05
		while zz < hi - 0.03:
			_box("wood_dark", _sb(s, zz, zz + 0.035, 0.4, gf - 0.45, 0.16, 0.2))
			zz += 0.11
		_box("glass_frosted", _sb(s, lo, hi, 0.4, gf - 0.45, 0.22, 0.23))
	_box("wood_dark", _sb(s, z0 + 0.12, z1 - 0.12, gf - 0.5, gf - 0.38, 0.1, 0.26))
	var mat: String = {"red": "cloth_noren_red", "blue": "cloth_noren_blue"}.get(cloth, "cloth_noren_blue")
	Kit.noren(B, _p(s, zc, gf - 0.55, 0.0), dw, 1.0, Vector3(-s, 0, 0), mat, 3)

func _front_open(s: float, z0: float, z1: float, gf: float) -> void:
	# rolled-up shutter box and the stepped display stand that spills into the arcade
	_box("metal_dark", _sb(s, z0 + 0.12, z1 - 0.12, gf - 0.45, gf - 0.15, -0.05, 0.25))
	var zc := (z0 + z1) * 0.5
	var stand := _sb(s, z0 + 0.5, z1 - 0.5, 0.0, 0.55, -0.95, 0.2)
	_box("wood_weathered", stand, true)
	_box("wood_weathered", _sb(s, z0 + 0.5, z1 - 0.5, 0.55, 0.85, -0.45, 0.2))

func _interior(s: float, z0: float, z1: float, gf: float, room: float, idx: int, extra: String) -> void:
	var ceil_y := gf - 0.45
	_box("interior_warm", _sb(s, z0 + 0.12, z1 - 0.12, 0.0, ceil_y, room, room + 0.1))
	_box("interior_warm", _sb(s, z0 + 0.1, z1 - 0.1, ceil_y, ceil_y + 0.05, 0.2, room + 0.1))
	_glow(Color(1.0, 0.95, 0.85), _sb(s, z0 + 0.6, z1 - 0.6, ceil_y - 0.03, ceil_y, 1.0, room - 0.6), 1.6)
	var palette: Array = {
		"veg": [Color(0.72, 0.32, 0.18), Color(0.8, 0.62, 0.25), Color(0.38, 0.5, 0.22), Color(0.5, 0.3, 0.35), Color(0.62, 0.55, 0.35)],
		"fish": [Color(0.75, 0.78, 0.82), Color(0.9, 0.5, 0.45), Color(0.4, 0.45, 0.5), Color(0.95, 0.95, 0.95)],
		"flowers": [Color(0.8, 0.35, 0.45), Color(0.85, 0.78, 0.35), Color(0.9, 0.88, 0.85), Color(0.5, 0.38, 0.65), Color(0.3, 0.45, 0.25)],
		"books": [Color(0.55, 0.2, 0.15), Color(0.2, 0.3, 0.5), Color(0.85, 0.8, 0.65), Color(0.25, 0.4, 0.3)],
		"bread": [Color(0.8, 0.55, 0.28), Color(0.7, 0.45, 0.22), Color(0.9, 0.75, 0.5), Color(0.6, 0.38, 0.2)],
		"clothes": [Color(0.3, 0.3, 0.45), Color(0.75, 0.6, 0.65), Color(0.85, 0.85, 0.82), Color(0.5, 0.35, 0.3)],
		"hardware": [Color(0.4, 0.42, 0.45), Color(0.62, 0.52, 0.25), Color(0.3, 0.4, 0.5), Color(0.5, 0.25, 0.2), Color(0.55, 0.5, 0.45)],
	}.get(extra, [Color(0.85, 0.82, 0.75), Color(0.6, 0.55, 0.5), Color(0.4, 0.5, 0.55), Color(0.75, 0.4, 0.3)])
	# shelving on the back wall and one side; a counter at the back corner
	for lvl in 4:
		var y := 0.35 + lvl * 0.45
		_boxc(Color(0.55, 0.42, 0.3), _sb(s, z0 + 0.3, z1 - 0.3, y, y + 0.03, room - 0.45, room), 0.7)
		var zz := z0 + 0.35
		while zz < z1 - 0.5:
			var bw := rng.randf_range(0.14, 0.4)
			var bh := rng.randf_range(0.15, 0.36)
			var c: Color = palette[rng.randi() % palette.size()]
			_boxc(c, _sb(s, zz, zz + bw, y + 0.03, y + 0.03 + bh, room - 0.4, room - 0.08), 0.7)
			zz += bw + 0.04
	var cz := z1 - 1.3 if idx % 2 else z0 + 0.4
	_boxc(Color(0.45, 0.33, 0.24), _sb(s, cz, cz + 0.9, 0.0, 0.95, 1.6, 2.4), 0.6)
	# a table of goods in the middle of the room for the open/glass shops
	if extra in ["veg", "fish", "flowers", "hardware", "bread"]:
		var tz0 := z0 + 0.8; var tz1 := z1 - 0.8
		_boxc(Color(0.5, 0.38, 0.26), _sb(s, tz0, tz1, 0.0, 0.75, 0.6, 1.3), 0.7)
		var zz := tz0 + 0.1
		while zz < tz1 - 0.3:
			var c: Color = palette[rng.randi() % palette.size()]
			_boxc(c, _sb(s, zz, zz + 0.28, 0.75, 0.9, 0.7, 1.2), 0.75)
			zz += 0.32
	# goods on the outside display stand (open fronts)
	if extra in ["veg", "fish", "flowers", "hardware"]:
		for row: Array in [[-0.9, -0.5, 0.55], [-0.4, 0.15, 0.85]]:
			var zz := z0 + 0.6
			while zz < z1 - 0.8:
				var c: Color = palette[rng.randi() % palette.size()]
				_boxc(Color(0.72, 0.6, 0.42), _sb(s, zz, zz + 0.5, row[2], row[2] + 0.1, row[0], row[1]), 0.85)
				_boxc(c, _sb(s, zz + 0.05, zz + 0.45, row[2] + 0.1, row[2] + 0.2, row[0] + 0.05, row[1] - 0.05), 0.75)
				zz += 0.56
		# price cards
		for k in int((z1 - z0) / 1.2):
			var pz := z0 + 0.8 + k * 1.2
			if pz > z1 - 0.6: break
			_boxc(Color(0.98, 0.96, 0.85), _sb(s, pz, pz + 0.18, 0.95, 1.08, -0.42, -0.4))

func _extras(s: float, z0: float, z1: float, extra: String) -> void:
	var zc := (z0 + z1) * 0.5
	match extra:
		"barber":
			var p := _p(s, z1 - 0.35, 0.0, -0.25)
			B.add_cylinder("metal_dark", p + Vector3(0, 0.85, 0), p + Vector3(0, 0.95, 0), 0.11, 0.11, 10, true)
			B.add_cylinder_mat("barber", Mats.emissive(Color(0.9, 0.25, 0.25), 0.8), p + Vector3(0, 0.95, 0), p + Vector3(0, 1.75, 0), 0.08, 0.08, 10, false)
			B.add_cylinder("metal_dark", p + Vector3(0, 1.75, 0), p + Vector3(0, 1.85, 0), 0.11, 0.11, 10, true)
		"gacha":
			for k in 3:
				var gp := _p(s, z0 + 0.6 + k * 0.55, 0.0, -0.45)
				var c: Color = [Color(0.85, 0.2, 0.2), Color(0.2, 0.45, 0.8), Color(0.95, 0.75, 0.15)][k]
				_boxc(c, [gp + Vector3(-0.22, 0, -0.22), gp + Vector3(0.22, 0.75, 0.22)], 0.4)
				B.add_box("glass_clear", gp + Vector3(0, 1.0, 0), Vector3(0.4, 0.5, 0.4))
				_boxc(c, [gp + Vector3(-0.22, 1.25, -0.22), gp + Vector3(0.22, 1.32, 0.22)], 0.4)
			Kit.add_box_collider(body, _p(s, z0 + 1.15, 0.66, -0.45), Vector3(0.5, 1.32, 1.6))
		"tobacco":
			_boxc(Color(0.85, 0.2, 0.15), _sb(s, z0 + 0.2, z0 + 1.6, 2.2, 2.45, -0.02, 0.12), 0.5)
			_label("たばこ", _p(s, z0 + 0.9, 2.33, -0.03), Vector3(-s, 0, 0), 0.0025, Color(1, 1, 1))
		"bread", "books", "clothes":
			Kit.planter(B, _p(s, z0 + 0.6, 0.0, -0.4), 0.5, 0.4)

# ------------------------------------------------------------------ alleys + service lanes
func _alleys() -> void:
	var dark := Mats.solid_color(Color(0.46, 0.45, 0.43), 0.9, 0.0)
	for a: Array in [[1.0, 53.5, 56.5], [-1.0, 93.5, 96.5]]:
		var s: float = a[0]
		var z0: float = a[1]
		var z1: float = a[2]
		var zc := (z0 + z1) * 0.5
		var x0 := s * FX
		var x1 := s * LANE
		B.add_box_mat("alley", dark, Vector3((x0 + x1) * 0.5, WY + 0.004, zc), Vector3(absf(x1 - x0), 0.008, z1 - z0))
		# alley mouth: a small arched sign
		Kit.shop_sign(self, Vector3(s * (FX + 0.1), WY + 3.6, zc), Vector3(-s, 0, 0), "やなぎ小路" if s > 0 else "ほたる横丁", 2.4, 0.45, Color(0.25, 0.2, 0.16), Color(0.95, 0.88, 0.7))
		# walls of the flanking buildings get AC units, meters, pipes, crates, a bicycle, plants
		for k in 3:
			var ax := s * (FX + 2.0 + k * 3.2)
			Kit.ac_unit(B, Vector3(ax, WY, z0 + 0.22), Vector3(0, 0, 1))
			Kit.meter_box(B, Vector3(ax + s * 1.2, WY + 1.5, z1 - 0.02), Vector3(0, 0, -1))
		Kit.bicycle(B, Vector3(s * (FX + 7.5), WY, z1 - 0.55), PI * 0.5)
		for k in 4:
			var px := s * (FX + 1.2 + k * 0.5)
			B.add_cylinder("terracotta", Vector3(px, WY, z1 - 0.3), Vector3(px, WY + 0.25, z1 - 0.3), 0.14, 0.17, 8, true)
			B.add_cylinder("leaf_green", Vector3(px, WY + 0.25, z1 - 0.3), Vector3(px, WY + 0.5, z1 - 0.3), 0.18, 0.1, 8, true)
		_boxc(Color(0.25, 0.4, 0.6), [Vector3(minf(s * (FX + 10.5), s * (FX + 11.1)), WY, z0 + 0.1), Vector3(maxf(s * (FX + 10.5), s * (FX + 11.1)), WY + 0.45, z0 + 0.6)], 0.5, 0.0, true)
		# lantern over the alley
		var lp := Vector3(s * (FX + 5.0), WY + 3.3, zc)
		B.add_box("metal_dark", Vector3(lp.x, lp.y + 0.4, zc), Vector3(0.04, 0.8, z1 - z0))
		B.add_cylinder_mat("alley_lantern", Mats.emissive(Color(1.0, 0.85, 0.6), 1.4), lp + Vector3(0, -0.35, 0), lp + Vector3(0, 0.15, 0), 0.16, 0.16, 10, true)
	# vending machines where the alleys meet the service lanes
	Kit.vending_machine(self, Vector3(BACK + 1.45, WY, 58.2), Vector3(-1, 0, 0))
	Kit.vending_machine(self, Vector3(-BACK - 1.45, WY, 91.8), Vector3(1, 0, 0))
	# service lanes: drain channel, bins, back doors
	for sx: float in [-1.0, 1.0]:
		B.add_box("metal_dark", Vector3(sx * (LANE - 0.3), WY + 0.004, (14.0 + Z1) * 0.5), Vector3(0.25, 0.008, Z1 - 14.0))
		var z := 30.0
		while z < 110.0:
			_boxc(Color(0.3, 0.5, 0.35) if int(z) % 2 else Color(0.25, 0.35, 0.55), [Vector3(minf(sx * (BACK + 0.1), sx * (BACK + 0.7)), WY, z), Vector3(maxf(sx * (BACK + 0.1), sx * (BACK + 0.7)), WY + 0.9, z + 0.6)], 0.5, 0.0, true)
			B.add_box("wood_dark", Vector3(sx * (BACK + 0.02), WY + 1.0, z + 2.5), Vector3(0.06, 2.0, 0.9))
			z += 17.0

# ------------------------------------------------------------------ roof
func _arc_pt(t: float, z: float) -> Vector3:
	# t in [0,1] across the street (west -> east); circular arch from the column tops
	var hw := FX - 0.02
	var x := lerpf(-hw, hw, t)
	var rr := (hw * hw + RISE * RISE) / (2.0 * RISE)
	var y := WY + COL_H + RISE - (rr - sqrt(maxf(rr * rr - x * x, 0.0)))
	return Vector3(x, y, z)

func _canopy() -> void:
	var steel := Mats.solid_color(Color(0.78, 0.8, 0.8), 0.45, 0.4)
	var glaze := StandardMaterial3D.new()
	glaze.albedo_color = Color(0.93, 0.95, 0.92, 0.42)
	glaze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glaze.cull_mode = BaseMaterial3D.CULL_DISABLED
	glaze.roughness = 0.35
	var segs := 10
	var z := 20.0
	var lamp_mat := Mats.emissive(Color(1.0, 0.93, 0.8), 1.8)
	var bay := 0
	while z <= 124.01:
		# columns + arch rib
		for sx: float in [-1.0, 1.0]:
			var c := Vector3(sx * COL_X, WY, z)
			B.add_box_mat("arc_steel", steel, c + Vector3(0, COL_H * 0.5, 0), Vector3(0.2, COL_H, 0.2))
			B.add_box_mat("arc_steel", steel, c + Vector3(0, 0.06, 0), Vector3(0.36, 0.12, 0.36))
			Kit.add_box_collider(body, c + Vector3(0, COL_H * 0.5, 0), Vector3(0.22, COL_H, 0.22))
			# bracket out to the arch springing
			B.add_box_mat("arc_steel", steel, Vector3(sx * (COL_X + FX) * 0.5, WY + COL_H - 0.05, z), Vector3(FX - COL_X, 0.12, 0.12))
		for i in segs:
			var a := _arc_pt(float(i) / segs, z)
			var b := _arc_pt(float(i + 1) / segs, z)
			var d := b - a
			B.add_box_mat("arc_steel", steel, (a + b) * 0.5 - Vector3(0, 0.1, 0), Vector3(d.length() + 0.02, 0.2, 0.1), Basis(Vector3.BACK, atan2(d.y, d.x)))
		# tie beam and lamps hanging from it
		B.add_box_mat("arc_steel", steel, Vector3(0, WY + COL_H - 0.05, z), Vector3(COL_X * 2.0, 0.08, 0.08))
		if z < 123.0:
			var lz := z + BAY * 0.5
			for lx: float in [-2.0, 2.0]:
				B.add_cylinder("metal_dark", Vector3(lx, WY + COL_H + 0.6, lz), Vector3(lx, WY + 6.05, lz), 0.01, 0.01, 4, false)
				B.add_cylinder("metal_dark", Vector3(lx, WY + 6.05, lz), Vector3(lx, WY + 5.85, lz), 0.05, 0.3, 12, true)
				B.add_cylinder_mat("arc_lamp", lamp_mat, Vector3(lx, WY + 5.86, lz), Vector3(lx, WY + 5.84, lz), 0.26, 0.26, 12, true)
			# hanging banners on alternating bays
			if bay % 2 == 0:
				var txt: String = ["秋の\n大売出し", "あさぎり\n通り", "朝霧\n秋まつり"][(bay / 2) % 3]
				var bc: Color = [Color(0.75, 0.15, 0.12), Color(0.15, 0.3, 0.5), Color(0.85, 0.55, 0.15)][(bay / 2) % 3]
				for sx: float in [-1.0, 1.0]:
					var bp := Vector3(sx * 2.9, WY + 4.9, lz)
					B.add_box("metal_dark", bp + Vector3(0, 0.82, 0), Vector3(0.03, 0.03, 0.75))
					_boxc(bc, [bp + Vector3(-0.01, -0.8, -0.34), bp + Vector3(0.01, 0.8, 0.34)], 0.8)
					for f: float in [-1.0, 1.0]:
						var l := _label(txt, bp + Vector3(f * 0.015, 0.0, 0), Vector3(f, 0, 0), 0.0035, Color(1, 0.97, 0.9))
						l.rotation.y = PI * 0.5 * f
			if bay % 3 == 1:
				var ol := OmniLight3D.new()
				ol.position = Vector3(0, WY + 5.6, lz)
				ol.omni_range = 11.0
				ol.light_color = Color(1.0, 0.9, 0.75)
				ol.light_energy = 0.4
				add_child(ol)
				_lit.append(ol)
		z += BAY
		bay += 1
	# purlins and glazing between ribs
	for i in segs + 1:
		var t := float(i) / segs
		var a := _arc_pt(t, 20.0)
		if i % 2 == 0:
			B.add_box_mat("arc_steel", steel, Vector3(a.x, a.y - 0.05, (20.0 + 124.0) * 0.5), Vector3(0.07, 0.07, 104.0))
	for i in segs:
		var a0 := _arc_pt(float(i) / segs, 20.0)
		var a1 := _arc_pt(float(i + 1) / segs, 20.0)
		var b0 := _arc_pt(float(i) / segs, 124.0)
		var b1 := _arc_pt(float(i + 1) / segs, 124.0)
		R.add_quad_mat("glaze", glaze, a0, a1, b1, b0, Vector3.UP)
	# side panels closing the gap between the arch springing and lower facades
	for sx: float in [-1.0, 1.0]:
		R.add_quad_mat("glaze", glaze, Vector3(sx * FX, WY + COL_H - 0.6, 20.0), Vector3(sx * FX, WY + COL_H, 20.0), Vector3(sx * FX, WY + COL_H, 124.0), Vector3(sx * FX, WY + COL_H - 0.6, 124.0), Vector3(-sx, 0, 0))

func _gates() -> void:
	for g: Array in [[20.0, -1.0], [124.0, 1.0]]:
		var z: float = g[0]
		var f: float = g[1]       # outward facing (−z at the north gate)
		var mn := Vector3(-FX, WY + 5.6, z - 0.3)
		var mx := Vector3(FX, WY + 6.9, z + 0.3)
		_boxc(Color(0.42, 0.16, 0.12), [mn, mx], 0.5, 0.2)
		for side: float in [-1.0, 1.0]:
			var face := z + side * 0.31
			_glow(Color(0.98, 0.94, 0.84), [Vector3(-FX + 0.5, WY + 5.75, face - 0.005), Vector3(FX - 0.5, WY + 6.75, face + 0.005)], 0.9)
			_label("あさぎり通り", Vector3(0, WY + 6.32, face + side * 0.01), Vector3(0, 0, side), 0.0085, Color(0.42, 0.14, 0.1), 96)
			_label("ASAGIRI-DORI  商店街", Vector3(0, WY + 5.88, face + side * 0.01), Vector3(0, 0, side), 0.0028, Color(0.3, 0.2, 0.15), 64)

func _furniture() -> void:
	# rest area mid-arcade: back-to-back benches, planters, notice board
	for z: float in [66.0, 70.5]:
		for f: float in [-1.0, 1.0]:
			var p := Vector3(2.2 + f * 0.45, WY, z)
			var b := Basis(Vector3.UP, PI * 0.5 * f)
			for k in 3:
				B.add_box_mat("bench_wood", Mats.solid_color(Color(0.5, 0.34, 0.2), 0.6), p + b * Vector3(0, 0.44, -0.12 + k * 0.13), Vector3(1.6, 0.04, 0.1), b)
			for sx: float in [-0.65, 0.65]:
				B.add_box("metal_dark", p + b * Vector3(sx, 0.22, 0), Vector3(0.05, 0.44, 0.4), b)
		Kit.add_box_collider(body, Vector3(2.2, WY + 0.25, z), Vector3(1.2, 0.5, 1.6))
	for z: float in [63.8, 72.7]:
		Kit.planter(B, Vector3(2.2, WY, z), 1.2, 0.8)
		Kit.add_box_collider(body, Vector3(2.2, WY + 0.3, z), Vector3(1.2, 0.6, 0.8))
	# bicycles parked by the columns
	for p: Array in [[-3.4, 34.0, 0.1], [-3.4, 35.0, -0.1], [3.4, 78.0, 0.05], [3.4, 101.0, -0.08]]:
		Kit.bicycle(B, Vector3(p[0], WY, p[1]), p[2])
	# vending machine pair in front of the shuttered shop at z 62..67 east
	Kit.vending_machine(self, Vector3(FX - 0.45, WY, 63.4), Vector3(-1, 0, 0))
	Kit.vending_machine(self, Vector3(FX - 0.45, WY, 64.65), Vector3(-1, 0, 0))
	# event board on a column
	var bp := Vector3(-COL_X + 0.12, WY, 72.0)
	_boxc(Color(0.36, 0.25, 0.15), [bp + Vector3(0, 1.0, -0.6), bp + Vector3(0.06, 2.1, 0.6)])
	_boxc(Color(0.98, 0.94, 0.85), [bp + Vector3(0.06, 1.1, -0.5), bp + Vector3(0.065, 2.0, 0.5)])
	var l := _label("あさぎり通り 商店会\n秋の大売出し\n10/18(土)〜10/26(日)\nスタンプラリー開催中", bp + Vector3(0.07, 1.55, 0), Vector3(1, 0, 0), 0.0019, Color(0.35, 0.12, 0.1))
	l.name = "EventPoster"

func _markers() -> void:
	var defs := [
		["arcade_north", Vector3(0, WY, 26.0), PI],
		["arcade_mid", Vector3(0.0, WY, 60.0), PI],
		["arcade_south", Vector3(0, WY, 117.0), PI],
		["alley_east", Vector3(10.0, WY, 55.0), -PI * 0.5],
		["alley_west", Vector3(-10.0, WY, 95.0), PI * 0.5],
	]
	for d: Array in defs:
		var a := Anchor.new()
		a.anchor_name = d[0]
		a.position = d[1]
		a.rotation.y = d[2]
		a.name = "A_" + d[0]
		add_child(a)
	var ints := [
		["bakery_window", "빵집 진열창", Vector3(FX - 0.2, WY + 1.3, 28.0)],
		["bookshop", "서점", Vector3(-FX + 0.2, WY + 1.3, 65.0)],
		["wagashi", "화과자 가게", Vector3(-FX + 0.2, WY + 1.3, 71.5)],
		["gachapon", "캡슐 뽑기", Vector3(-FX + 0.45, WY + 1.0, 31.2)],
		["event_poster", "상점가 포스터", Vector3(-COL_X + 0.2, WY + 1.55, 72.0)],
		["shutter_notice", "폐점 안내문", Vector3(-FX + 0.2, WY + 1.55, 83.5)],
		["alley_vending", "자판기", Vector3(BACK + 1.0, WY + 1.0, 58.2)],
	]
	for d: Array in ints:
		var it := Interactable.new()
		it.id = d[0]
		it.label = d[1]
		it.position = d[2]
		it.name = "I_" + d[0]
		add_child(it)
