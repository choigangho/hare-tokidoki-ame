class_name Minami
extends Node3D
## 南通り — the open-air continuation of あさぎり通り south of the 県道, and the first residential blocks.
## A 6 m street (x -3..3) runs from the 県道 crossing (z 149) to a T-junction at z 215..219, with older
## shops on both sides (greengrocer, fishmonger, stationer, bookshop, bakery, wagashi, kimono...), poles and
## lamps with 商店会 flags. Lane C crosses at z 178..182, lane E closes the loop at z 215..219, and two
## north-south lanes (x ±58..62) come down from gaps in the 県道 wall. Houses face every lane; back yards fill
## the block interiors.

const WY := TownPlan.WALK_Y
const BY := TownPlan.PAD_Y - 0.1
const PY := TownPlan.PAD_Y
const SX := 3.0        # street half width
const Z0 := 149.0
const ZC0 := 178.0     # lane C
const ZC1 := 182.0
const ZE0 := 215.0     # lane E
const ZE1 := 219.0
const LX0 := 58.0      # side lanes |x| span
const LX1 := 62.0

var B: Kit.Batch
var body: StaticBody3D
var rows := {}
var _lit: Array[OmniLight3D] = []

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	B = Kit.Batch.new()
	body = Kit.make_body(self, "paving", "MinamiBody")
	_ground()
	_street_rows()
	_lane_rows()
	_street_things()
	_yards()
	B.commit(self, "Minami")
	_markers()
	Game.scene_changed.connect(_on_scene)
	print("minami built in %d ms" % (Time.get_ticks_msec() - t0))

func _e(w: float, name: String, kind: String, style := "modern", bg := Color(0.92, 0.9, 0.84), fg := Color(0.15, 0.12, 0.1), vert := "", extra := "", floors := 2, more := {}) -> Dictionary:
	var d := {"w": w, "name": name, "kind": kind, "style": style, "bg": bg, "fg": fg, "vert": vert, "extra": extra, "floors": floors}
	d.merge(more, true)
	return d

func _slab(mat: Material, key: String, x0: float, x1: float, z0: float, z1: float, top: float) -> void:
	var mn := Vector3(x0, BY, z0)
	var mx := Vector3(x1, top, z1)
	B.add_box_mat(key, mat, (mn + mx) * 0.5, mx - mn)
	Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)

func _label(text: String, p: Vector3, facing: Vector3, size: float, col: Color, fs := 64) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Kit._sign_font()
	l.font_size = fs
	l.pixel_size = size
	l.modulate = col
	l.outline_size = 0
	l.double_sided = false
	l.position = p
	l.basis = Kit.facing_basis(facing)
	add_child(l)
	return l

func _flat_label(text: String, p: Vector3, yaw: float, size: float, col := Color(0.92, 0.92, 0.88)) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = Kit._sign_font()
	l.font_size = 96
	l.pixel_size = size
	l.modulate = col
	l.outline_size = 0
	l.position = p
	l.rotation = Vector3(-PI * 0.5, yaw, 0)
	l.rotation_order = EULER_ORDER_YXZ
	l.double_sided = false
	add_child(l)

func _light(p: Vector3, rng: float, col: Color, energy := 1.2) -> void:
	var ol := OmniLight3D.new()
	ol.position = p
	ol.omni_range = rng
	ol.light_color = col
	ol.light_energy = 0.0
	ol.visible = false
	ol.set_meta("e", energy)
	add_child(ol)
	_lit.append(ol)

func _on_scene(st: Dictionary) -> void:
	var h: float = st.get("hour", 15.0)
	var dark: bool = h < 6.5 or h > 17.0
	for l in _lit:
		l.visible = dark
		l.light_energy = float(l.get_meta("e")) if dark else 0.0

# ------------------------------------------------------------------ ground
func _ground() -> void:
	var asph := M.asphalt()
	_slab(asph, "street", -SX, SX, Z0, ZE1, WY)
	for sx: float in [-1.0, 1.0]:
		var a := sx * SX
		var b := sx * LX1
		_slab(asph, "lane", minf(a, b), maxf(a, b), ZC0, ZC1, WY)
		_slab(asph, "lane", minf(a, b), maxf(a, b), ZE0, ZE1, WY)
		for zz: Array in [[Z0, ZC0], [ZC1, ZE0]]:
			_slab(asph, "lane", minf(sx * LX0, sx * LX1), maxf(sx * LX0, sx * LX1), zz[0], zz[1], WY)
	# green pedestrian strips along the street, white edge lines
	var green := Mats.solid_color(Color(0.33, 0.56, 0.36), 0.8)
	var white := Mats.solid_color(Color(0.92, 0.92, 0.88), 0.75)
	for sx: float in [-1.0, 1.0]:
		for zz: Array in [[Z0 + 0.5, ZC0 - 0.2], [ZC1 + 0.2, ZE0 - 0.2]]:
			var zc: float = (zz[0] + zz[1]) * 0.5
			var zl: float = zz[1] - zz[0]
			B.add_box_mat("paint_green", green, Vector3(sx * (SX - 0.45), WY + 0.005, zc), Vector3(0.8, 0.008, zl))
			B.add_box_mat("paint_w", white, Vector3(sx * (SX - 0.9), WY + 0.006, zc), Vector3(0.12, 0.008, zl))
	_flat_label("通学路", Vector3(0, WY + 0.012, 165.0), PI, 0.008)
	_flat_label("止まれ", Vector3(0, WY + 0.012, Z0 + 2.0), PI, 0.009)
	B.add_box_mat("paint_w", white, Vector3(0, WY + 0.006, Z0 + 0.9), Vector3(2 * SX - 1.0, 0.008, 0.3))
	# grates along the lanes
	var grate := Mats.solid_color(Color(0.18, 0.18, 0.19), 0.5, 0.6)
	var x := -LX1 + 2.0
	while x < LX1:
		if absf(x) > SX + 0.5:
			B.add_box_mat("grate", grate, Vector3(x, WY + 0.009, ZC0 + 0.25), Vector3(0.6, 0.004, 0.3))
			B.add_box_mat("grate", grate, Vector3(x, WY + 0.009, ZE1 - 0.25), Vector3(0.6, 0.004, 0.3))
		x += 6.0

# ------------------------------------------------------------------ the shop street
func _street_rows() -> void:
	var cream := Color(0.92, 0.9, 0.84)
	# west side faces east (oz +1), east side faces west (oz -1); arguments are z
	var w1 := ShopRow.new(B, body, self, -SX, 1.0, 10.0, 301, true)
	w1.build(Z0 + 0.3, ZC0, [
		_e(6.0, "文房具 ひかり", "glass", "modern", Color("f4f2e8"), Color("2a4a8a"), "文具", "toys", 2),
		_e(6.5, "八百屋 八百文", "open", "machiya", Color("e8dcc0"), Color("2e4a1e"), "青果", "plants", 2),
		_e(5.0, "", "shutter", "machiya", cream, cream, "", "", 2),
		_e(5.5, "和菓子 松月", "noren", "machiya", Color("f2ead8"), Color("3a2a50"), "和菓子", "blue", 2),
		_e(5.5, "肉の丸福", "glass", "modern", Color("f6efe8"), Color("8a1a1a"), "コロッケ", "", 2),
	])
	var e1 := ShopRow.new(B, body, self, SX, -1.0, 10.0, 307, true)
	e1.build(Z0 + 0.3, ZC0, [
		_e(7.0, "書店 朝霧堂", "glass", "machiya", Color("e8e0cc"), Color("2a2018"), "本", "books", 2),
		_e(6.0, "鮮魚 魚吉", "open", "machiya", Color("e0ecf0"), Color("1a3a5a"), "鮮魚", "", 2),
		_e(5.5, "パン工房 こむぎ", "glass", "modern", Color("f8f0dc"), Color("7a4a1a"), "", "plants", 2),
		_e(4.5, "", "shutter", "modern", cream, cream, "", "closing", 2),
		_e(5.5, "金物 田村", "open", "machiya", Color("dcd8cc"), Color("2a2a30"), "金物", "", 2),
	])
	var w2 := ShopRow.new(B, body, self, -SX, 1.0, 10.0, 311, true)
	w2.build(ZC1, ZE0, [
		_e(7.0, "呉服 きぬや", "glass", "machiya", Color("2a2230"), Color("efe2d0"), "呉服", "", 2),
		_e(6.0, "でんき 小島", "glass", "modern", Color("eef2f6"), Color("1a3a7a"), "", "", 2),
		_e(5.0, "", "shutter", "modern", cream, cream, "", "lease", 2),
		_e(8.0, "大野", "house"),
		_e(7.0, "中村", "house"),
	])
	var e2 := ShopRow.new(B, body, self, SX, -1.0, 10.0, 313, true)
	e2.build(ZC1, ZE0, [
		_e(5.5, "茶舗 みどり園", "noren", "machiya", Color("2a3a20"), Color("eef0d8"), "お茶", "blue", 2),
		_e(6.5, "そば 一休", "noren", "machiya", Color("2a2018"), Color("f2e6cc"), "手打", "red", 2),
		_e(5.0, "手芸 いと屋", "glass", "modern", Color("f6eef2"), Color("7a3a5a"), "", "plants", 2),
		_e(7.0, "", "lot"),
		_e(8.0, "久保", "house"),
	])
	rows["w1"] = w1
	rows["e1"] = e1
	rows["w2"] = w2
	rows["e2"] = e2

# ------------------------------------------------------------------ houses along the lanes
func _lane_rows() -> void:
	var sd := 400
	for sx: float in [-1.0, 1.0]:
		var xa := SX + 10.5      # street rows' depth
		var x0 := minf(sx * xa, sx * (LX0 - 0.3))
		var x1 := maxf(sx * xa, sx * (LX0 - 0.3))
		# behind the 県道 wall: houses facing north onto their gardens and the wall
		var r := ShopRow.new(B, body, self, Z0 + 0.2, -1.0, 9.0, sd + 1)
		r.build(x0, x1, [])
		# lane C, north side (faces south) and south side (faces north)
		r = ShopRow.new(B, body, self, ZC0, 1.0, 9.0, sd + 2)
		r.build(x0, x1, [_e(9.0, "", "lot")] if sx > 0 else [])
		r = ShopRow.new(B, body, self, ZC1, -1.0, 9.0, sd + 3)
		r.build(x0, x1, [])
		# lane E, north side
		r = ShopRow.new(B, body, self, ZE0, 1.0, 9.0, sd + 4)
		r.build(x0, x1, [_e(8.0, "", "vacant")] if sx < 0 else [])
		# outer side of the N-S lane: houses facing the lane
		r = ShopRow.new(B, body, self, sx * LX1, -sx, 9.0, sd + 5, true)
		r.build(Z0 + 0.3, ZC0, [])
		r.build(ZC1, ZE1, [])
		sd += 10
	# south side of lane E: one long row facing north, across the street end
	var s := ShopRow.new(B, body, self, ZE1, -1.0, 9.0, 451)
	s.build(-LX1, -SX - 0.5, [_e(8.0, "今村", "house"), _e(10.0, "朝霧南町 公民館", "office", "modern", Color("f2f0e6"), Color("2a3a5a"), "", "", 1, {"facade": "plaster_cream"})])
	s.build(SX + 0.5, LX1, [_e(7.0, "たばこ 塩", "glass", "machiya", Color("f2ead8"), Color("6a281c"), "たばこ", "vending", 1)])
	# street end: a stone retaining wall and steps up the slope behind (to the hill road, later)
	var st := Mats.solid_color(Color(0.6, 0.58, 0.54), 0.9)
	B.add_box_mat("retaining", st, Vector3(0, WY + 0.9, ZE1 + 0.3), Vector3(2 * SX + 1.0, 1.8, 0.6))
	Kit.add_box_collider(body, Vector3(0, WY + 0.9, ZE1 + 0.3), Vector3(2 * SX + 1.0, 1.8, 0.6))
	_label("南町 一丁目", Vector3(0, WY + 1.3, ZE1 - 0.01), Vector3(0, 0, -1), 0.004, Color(0.25, 0.25, 0.28))

# ------------------------------------------------------------------ poles, lamps, flags
func _street_things() -> void:
	var prev: Array[Vector3] = []
	var zs := [152.0, 166.0, 186.0, 200.0, 213.0]
	for i in zs.size():
		var p := Vector3(SX - 0.25, WY, zs[i])
		Kit.utility_pole(B, p, 8.5, i == 2, 0.0, body)
		var an := Kit.pole_wire_anchors(p, 8.5, 0.0)
		if not prev.is_empty():
			for j in an.size():
				Kit.wire_to_batch(B, prev[j], an[j], 0.5 if j < 5 else 0.75, 0.014 if j < 5 else 0.02, 12)
		prev = an
	# lamps with 商店会 flags on the west edge
	var red := Mats.solid_color(Color(0.78, 0.18, 0.16), 0.8)
	var blue := Mats.solid_color(Color(0.2, 0.35, 0.65), 0.8)
	var k := 0
	for lz: float in [158.0, 172.0, 190.0, 206.0]:
		var p := Vector3(-SX + 0.25, WY, lz)
		B.add_cylinder("metal_dark", p, p + Vector3(0, 4.6, 0), 0.06, 0.05, 8, true)
		Kit.add_box_collider(body, p + Vector3(0, 2.3, 0), Vector3(0.14, 4.6, 0.14))
		for f: float in [-1.0, 1.0]:
			var lp := p + Vector3(0.35, 4.4, f * 0.35)
			B.add_cylinder_mat("suzuran", Mats.emissive(Color(1.0, 0.92, 0.75), 1.4), lp - Vector3(0, 0.2, 0), lp + Vector3(0, 0.05, 0), 0.12, 0.08, 10, true)
		B.add_box("metal_dark", p + Vector3(0.2, 4.6, 0), Vector3(0.4, 0.05, 0.8))
		_light(p + Vector3(0.6, 3.9, 0), 11.0, Color(1.0, 0.88, 0.7), 1.3)
		var fl := p + Vector3(0.32, 2.9, 0)
		B.add_box("metal_dark", fl + Vector3(0, 0.75, 0), Vector3(0.6, 0.03, 0.03))
		B.add_box_mat("flag", red if k % 2 == 0 else blue, fl + Vector3(0.3, 0.0, 0), Vector3(0.5, 1.5, 0.02))
		_label("南通り\n商店会", fl + Vector3(0.3, 0.0, 0.015), Vector3(0, 0, 1), 0.0028, Color(1, 1, 1))
		k += 1
	# curve mirror at the C crossing, bicycles and a bench in front of the bakery
	var mp := Vector3(SX - 0.3, WY, ZC1 + 0.4)
	var orange := Mats.solid_color(Color(0.95, 0.45, 0.1), 0.45)
	B.add_cylinder_mat("mirror_pole", orange, mp, mp + Vector3(0, 2.8, 0), 0.04, 0.04, 8, true)
	Kit.add_box_collider(body, mp + Vector3(0, 1.4, 0), Vector3(0.12, 2.8, 0.12))
	for f: float in [-1.0, 1.0]:
		var mc := mp + Vector3(-0.1, 3.0, f * 0.3)
		var mb := Basis(Vector3.UP, deg_to_rad(-90.0 + f * 40.0)) * Basis(Vector3.RIGHT, PI * 0.5)
		B.add_cylinder_mat("mirror_rim", orange, mc, mc + mb * Vector3(0, 0.06, 0), 0.36, 0.36, 18, true)
		B.add_cylinder_mat("mirror_glass", Mats.solid_color(Color(0.75, 0.8, 0.85), 0.05, 0.95), mc + mb * Vector3(0, 0.061, 0), mc + mb * Vector3(0, 0.065, 0), 0.32, 0.32, 18, true)
	for bz: float in [160.5, 161.3, 196.0]:
		Kit.bicycle(B, Vector3(-SX + 0.55, WY, bz), PI * 0.5, "aluminium")
	var bp := Vector3(SX - 0.45, WY, 170.0)
	B.add_box("wood_weathered", bp + Vector3(0, 0.42, 0), Vector3(0.4, 0.05, 1.4))
	for dz: float in [-0.55, 0.55]:
		B.add_box("metal_dark", bp + Vector3(0, 0.2, dz), Vector3(0.4, 0.4, 0.05))
	Kit.add_box_collider(body, bp + Vector3(0, 0.25, 0), Vector3(0.4, 0.5, 1.4))
	# poles along lane C and E (wires along x)
	for lz: float in [ZC0 + 0.3, ZE1 - 0.3]:
		var pv: Array[Vector3] = []
		for px: float in [-48.0, -26.0, 26.0, 48.0]:
			var p := Vector3(px, WY, lz)
			Kit.utility_pole(B, p, 8.0, false, PI * 0.5, body)
			var an := Kit.pole_wire_anchors(p, 8.0, PI * 0.5)
			if not pv.is_empty() and ((px > 0.0) == (pv[0].x > 0.0)):
				for j in an.size():
					Kit.wire_to_batch(B, pv[j], an[j], 0.5, 0.014, 12)
			pv = an

# ------------------------------------------------------------------ back yards
func _yards() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6161
	var spots: Array[Vector3] = []
	for sx: float in [-1.0, 1.0]:
		for zone: Array in [[14.5, 56.5, 159.0, 168.5], [14.5, 56.5, 192.0, 205.5]]:
			var n: int = int((zone[1] - zone[0]) * (zone[3] - zone[2]) / 55.0)
			for i in n:
				spots.append(Vector3(sx * rng.randf_range(zone[0], zone[1]), PY, rng.randf_range(zone[2], zone[3])))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Forest._mesh("broad")
	mm.instance_count = spots.size()
	for i in spots.size():
		var sc := rng.randf_range(0.32, 0.55)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.9, 1.2), sc)), spots[i]))
		mm.set_instance_custom_data(i, Color(rng.randf_range(0.3, 0.8), rng.randf(), rng.randf_range(0.6, 1.0), rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.name = "Yards"
	add_child(mi)

func _markers() -> void:
	var defs := [
		["minami_north", Vector3(0.0, WY, 151.5), PI],
		["minami_cross", Vector3(0.0, WY, 180.0), PI],
		["minami_end", Vector3(0.0, WY, 216.5), 0.0],
		["lane_c_east", Vector3(40.0, WY, 180.0), -PI * 0.5],
		["lane_c_west", Vector3(-40.0, WY, 180.0), PI * 0.5],
	]
	for d: Array in defs:
		var a := Anchor.new()
		a.anchor_name = d[0]
		a.position = d[1]
		a.rotation.y = d[2]
		a.name = "A_" + d[0]
		add_child(a)
	var up := Vector3(0, 1.3, 0)
	var ints := [
		["bookstore", "書店 朝霧堂", rows.e1.spots.get("書店 朝霧堂", Vector3(2.2, WY, 152)) + up],
		["bakery", "パン工房 こむぎ", rows.e1.spots.get("パン工房 こむぎ", Vector3(2.2, WY, 165)) + up],
		["stationery", "文房具 ひかり", rows.w1.spots.get("文房具 ひかり", Vector3(-2.2, WY, 152)) + up],
		["wagashi", "和菓子 松月", rows.w1.spots.get("和菓子 松月", Vector3(-2.2, WY, 168)) + up],
		["soba", "そば 一休", rows.e2.spots.get("そば 一休", Vector3(2.2, WY, 190)) + up],
	]
	for d: Array in ints:
		var it := Interactable.new()
		it.id = d[0]
		it.label = d[1]
		it.position = d[2]
		it.era = "both"
		it.name = "I_" + d[0]
		add_child(it)
