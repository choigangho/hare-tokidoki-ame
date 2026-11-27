class_name Uradori
extends Node3D
## 裏通り + のれん横丁 — the east back lane and the drinking alley.
## The lane runs north-south from the 駅前通り lane mouth (z 22) to the 県道 sidewalk (z 131), with a dog-leg at
## z 58..62 (x 46..50.5 north of it, x 47.5..52 south). Houses, a liquor shop, a sheet-metal shop, a small block of
## flats line it. のれん横丁 continues やなぎ小路 east from the arcade service lane (through a gap in its wall) to
## the lane at z 53.5..56.5: tiny bars both sides, a lantern string overhead, gate signs at each end.
## A small roadside shrine (祠) stands where the lane meets the 県道.

const WY := TownPlan.WALK_Y
const BY := TownPlan.PAD_Y - 0.1
const AZ0 := 22.0
const JOG0 := 58.0
const JOG1 := 62.0
const AZ1 := 131.0
const AW0 := 46.0      # lane A (north) x span
const AW1 := 50.5
const BW0 := 47.5      # lane B (south) x span
const BW1 := 52.0
const NZ0 := 53.5      # のれん横丁 z span
const NZ1 := 56.5
const NX0 := 18.66
const NX1 := 38.0      # bars stop here; the lane's west row starts
const CZ0 := 88.0      # 路地 (dead-end side lane) z span, running west from lane B
const CZ1 := 90.5
const CX0 := 21.5

var B: Kit.Batch
var body: StaticBody3D
var rows: Array[ShopRow] = []
var _lit: Array[OmniLight3D] = []

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	B = Kit.Batch.new()
	body = Kit.make_body(self, "paving", "UradoriBody")
	_ground()
	_lane_rows()
	_alley()
	_cul_de_sac()
	_street_things()
	_yards()
	_hokora(Vector3(43.0, WY, 129.3))
	B.commit(self, "Uradori")
	_markers()
	Game.scene_changed.connect(_on_scene)
	print("uradori built in %d ms" % (Time.get_ticks_msec() - t0))

func _e(w: float, name: String, kind: String, style := "modern", bg := Color(0.92, 0.9, 0.84), fg := Color(0.15, 0.12, 0.1), vert := "", extra := "", floors := 2, more := {}) -> Dictionary:
	var d := {"w": w, "name": name, "kind": kind, "style": style, "bg": bg, "fg": fg, "vert": vert, "extra": extra, "floors": floors}
	d.merge(more, true)
	return d

# ------------------------------------------------------------------ ground
func _slab(mat: Material, key: String, x0: float, x1: float, z0: float, z1: float, top: float) -> void:
	var mn := Vector3(x0, BY, z0)
	var mx := Vector3(x1, top, z1)
	B.add_box_mat(key, mat, (mn + mx) * 0.5, mx - mn)
	Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)

func _ground() -> void:
	var asph := M.asphalt()
	_slab(asph, "lane", AW0, AW1, AZ0, JOG1, WY)
	_slab(asph, "lane", AW1, BW1, JOG0, JOG1, WY)
	_slab(asph, "lane", BW0, BW1, JOG1, AZ1, WY)
	# side gutters (concrete U-channel with grates) along both edges
	var gm := Mats.solid_color(Color(0.62, 0.61, 0.58), 0.85)
	var grate := Mats.solid_color(Color(0.18, 0.18, 0.19), 0.5, 0.6)
	for g: Array in [[AW0 + 0.2, AZ0, JOG1], [AW1 - 0.2, AZ0, JOG0], [BW0 + 0.2, JOG1, AZ1], [BW1 - 0.2, JOG0, AZ1]]:
		var gx: float = g[0]
		var z0: float = g[1]
		var z1: float = g[2]
		B.add_box_mat("gutter", gm, Vector3(gx, WY + 0.004, (z0 + z1) * 0.5), Vector3(0.36, 0.008, z1 - z0))
		var z := z0 + 1.5
		while z < z1 - 0.6:
			B.add_box_mat("grate", grate, Vector3(gx, WY + 0.009, z), Vector3(0.3, 0.004, 0.6))
			z += 4.0
	# "止まれ" where the lane meets the 県道, white edge line
	_flat_label("止まれ", Vector3((BW0 + BW1) * 0.5, WY + 0.012, AZ1 - 2.2), 0.0, 0.009)
	B.add_box_mat("paint_w", Mats.solid_color(Color(0.92, 0.92, 0.88), 0.75), Vector3((BW0 + BW1) * 0.5, WY + 0.006, AZ1 - 1.0), Vector3(BW1 - BW0 - 0.8, 0.008, 0.3))
	# alley paving: dark stone setts
	var stone := Mats.solid_color(Color(0.36, 0.35, 0.34), 0.9)
	_slab(stone, "alley_stone", NX0, AW0, NZ0, NZ1, WY)
	var x := NX0 + 0.6
	var jm := Mats.solid_color(Color(0.27, 0.26, 0.25), 0.95)
	while x < AW0:
		B.add_box_mat("sett_joint", jm, Vector3(x, WY + 0.003, (NZ0 + NZ1) * 0.5), Vector3(0.03, 0.006, NZ1 - NZ0))
		x += 0.6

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

# ------------------------------------------------------------------ buildings along the lane
func _lane_rows() -> void:
	# west side faces east (oz +1), east side faces west (oz -1); "x" arguments are z here
	var wa := ShopRow.new(B, body, self, AW0, 1.0, 8.0, 61, true)
	wa.build(AZ0, NZ0, [
		_e(9.0, "コーポ朝霧", "office", "modern", Color("e8e4d8"), Color("3a3a40"), "", "", 3, {"upper": "入居者募集中", "facade": "plaster_white"}),
		_e(7.0, "中島", "house"),
		_e(7.0, "酒 いなば", "open", "machiya", Color("2a2218"), Color("efe4c8"), "酒", "vending"),
		_e(8.5, "浅井", "house"),
	])
	wa.build(NZ1, JOG1, [_e(5.5, "", "shutter", "machiya", Color("a49a8a"), Color("4a4036"), "", "")])
	var wb := ShopRow.new(B, body, self, BW0, 1.0, 8.0, 67, true)
	wb.build(JOG1, CZ0, [
		_e(8.0, "原田", "house"),
		_e(10.0, "鈴木板金", "open", "modern", Color("d8d4c8"), Color("2a2a30"), "", "", 2, {"facade": "concrete_old"}),
		_e(8.0, "今井", "house"),
	])
	wb.build(CZ1, 127.5, [
		_e(6.0, "たばこ・雑貨 ふくや", "glass", "machiya", Color("e8dec8"), Color("32261c"), "たばこ", "vending"),
		_e(9.0, "月極駐車場", "lot"),
		_e(8.0, "清水", "house"),
		_e(8.0, "宮本", "house"),
		_e(8.5, "", "vacant"),
	])
	var ea := ShopRow.new(B, body, self, AW1, -1.0, 8.0, 71, true)
	ea.build(AZ0 + 0.5, JOG0, [
		_e(8.0, "西村", "house"),
		_e(6.0, "美容室 アン", "glass", "modern", Color("f6e8ee"), Color("70304e"), "", "plants"),
		_e(8.0, "北川", "house"),
		_e(5.5, "", "shutter", "modern", Color("bcb8ae"), Color("5a5650"), "", "lease"),
		_e(8.0, "野口", "house"),
	])
	var eb := ShopRow.new(B, body, self, BW1, -1.0, 8.0, 73, true)
	eb.build(JOG1, AZ1, [
		_e(7.0, "居酒屋 ひさご", "izakaya", "machiya", Color("2e241c"), Color("f2e6cc"), "酒処", "red"),
		_e(8.0, "小林", "house"),
		_e(8.0, "松井", "house"),
		_e(6.0, "米 みのり", "glass", "machiya", Color("f0e8d0"), Color("3a2a18"), "お米", "plants"),
		_e(8.0, "平野", "house"),
		_e(11.0, "朝霧町内会 集会所", "office", "modern", Color("f2f0e6"), Color("2a3a5a"), "", "", 1, {"facade": "plaster_cream"}),
		_e(8.0, "竹内", "house"),
		_e(8.0, "上田", "house"),
	])
	rows = [wa, wb, ea, eb]

# ------------------------------------------------------------------ のれん横丁
func _alley() -> void:
	var dark := Color("2a2018")
	var cream := Color("f0e4c8")
	var n := ShopRow.new(B, body, self, NZ0, 1.0, 6.5, 83)      # north side, faces south into the alley
	n.build(NX0 + 0.3, NX1, [
		_e(4.0, "スナック 灯", "glass", "modern", Color("3a2448"), Color("f0d8f0"), "", "", 2),
		_e(4.5, "やきとり 鳥平", "izakaya", "machiya", dark, cream, "焼鳥", "red", 1),
		_e(3.5, "", "shutter", "machiya", Color("8a8070"), Color("4a4036"), "", "", 1),
		_e(4.0, "おでん 千代", "izakaya", "machiya", Color("f2ead8"), Color("6a281c"), "おでん", "blue", 1),
		_e(3.6, "バー 月光", "glass", "modern", Color("101820"), Color("c8d8f0"), "", "", 2),
	])
	var s := ShopRow.new(B, body, self, NZ1, -1.0, 6.5, 89)     # south side, faces north
	s.build(NX0 + 0.3, NX1, [
		_e(4.0, "小料理 みさと", "noren", "machiya", dark, cream, "", "cream", 1),
		_e(3.8, "スナック 雅", "glass", "modern", Color("4a1830"), Color("ffd8e8"), "", "", 2),
		_e(4.5, "串かつ だるま", "izakaya", "modern", Color("d8a020"), Color("2a1808"), "串かつ", "red", 1),
		_e(3.5, "", "shutter", "modern", Color("a0a098"), Color("4a4036"), "", "closing", 1),
		_e(3.6, "居酒屋 ふる里", "izakaya", "machiya", dark, cream, "酒", "red", 1),
	])
	rows.append(n)
	rows.append(s)
	# gate signs at both ends of the alley
	for g: Array in [[NX0 + 0.4, Vector3(-1, 0, 0)], [NX1 + 0.3, Vector3(1, 0, 0)]]:
		var gx: float = g[0]
		for gz: float in [NZ0 + 0.15, NZ1 - 0.15]:
			B.add_box("wood_dark", Vector3(gx, WY + 1.7, gz), Vector3(0.14, 3.4, 0.14))
			Kit.add_box_collider(body, Vector3(gx, WY + 1.7, gz), Vector3(0.16, 3.4, 0.16))
		B.add_box("wood_dark", Vector3(gx, WY + 3.45, (NZ0 + NZ1) * 0.5), Vector3(0.18, 0.18, NZ1 - NZ0 + 0.4))
		Kit.shop_sign(self, Vector3(gx + g[1].x * 0.12, WY + 3.0, (NZ0 + NZ1) * 0.5), g[1], "のれん横丁", 2.2, 0.5, Color(0.18, 0.12, 0.08), Color(0.98, 0.85, 0.5))
	# lantern string zig-zagging over the alley
	var lm := Mats.emissive(Color(1.0, 0.55, 0.25), 1.5)
	var x := NX0 + 1.2
	var k := 0
	var prev := Vector3.ZERO
	while x < NX1:
		var p := Vector3(x, WY + 3.35, NZ0 + 0.25 if k % 2 == 0 else NZ1 - 0.25)
		if k > 0:
			Kit.wire_to_batch(B, prev, p, 0.25, 0.008, 8)
		var mid := Vector3(x - 1.0, WY + 3.2, (NZ0 + NZ1) * 0.5)
		B.add_cylinder_mat("string_lantern", lm, mid - Vector3(0, 0.18, 0), mid + Vector3(0, 0.12, 0), 0.12, 0.12, 10, true)
		if k % 2 == 1:
			_light(mid - Vector3(0, 0.4, 0), 6.0, Color(1.0, 0.62, 0.35))
		prev = p
		x += 2.0
		k += 1
	# crates, beer cases, a bicycle, a cat-sized bowl and potted plants at the doors
	for c: Array in [[21.0, NZ0 + 0.35], [27.5, NZ1 - 0.4], [33.0, NZ0 + 0.35]]:
		B.add_box_mat("beer_case", Mats.solid_color(Color(0.75, 0.6, 0.15), 0.5), Vector3(c[0], WY + 0.15, c[1]), Vector3(0.45, 0.3, 0.35))
		B.add_box_mat("beer_case", Mats.solid_color(Color(0.75, 0.6, 0.15), 0.5), Vector3(c[0], WY + 0.45, c[1]), Vector3(0.45, 0.3, 0.35))
	Kit.bicycle(B, Vector3(36.0, WY, NZ1 - 0.5), 0.0, "metal_dark")
	B.add_cylinder_mat("cat_bowl", Mats.solid_color(Color(0.8, 0.3, 0.25), 0.4), Vector3(24.8, WY, NZ1 - 0.3), Vector3(24.8, WY + 0.05, NZ1 - 0.3), 0.08, 0.1, 10, true)
	for px: float in [22.4, 30.2, 35.0]:
		Kit.planter(B, Vector3(px, WY, NZ0 + 0.3), 0.4, 0.3)

# ------------------------------------------------------------------ poles, mirror, lamps
func _street_things() -> void:
	var prev: Array[Vector3] = []
	var poles := [Vector3(AW1 - 0.35, WY, 30.0), Vector3(AW1 - 0.35, WY, 52.0), Vector3(BW1 - 0.35, WY, 75.0), Vector3(BW1 - 0.35, WY, 100.0), Vector3(BW1 - 0.35, WY, 124.0)]
	for i in poles.size():
		var p: Vector3 = poles[i]
		Kit.utility_pole(B, p, 8.5, i == 2, 0.0, body)
		var an := Kit.pole_wire_anchors(p, 8.5, 0.0)
		if not prev.is_empty():
			for j in an.size():
				Kit.wire_to_batch(B, prev[j], an[j], 0.5 if j < 5 else 0.75, 0.014 if j < 5 else 0.02, 12)
		prev = an
		# small pole lamp over the lane
		var lp := p + Vector3(-0.9, 4.6, 0)
		B.add_cylinder("metal_dark", p + Vector3(-0.15, 4.75, 0), lp + Vector3(0, 0.15, 0), 0.025, 0.025, 6, true)
		B.add_box("metal_dark", lp + Vector3(0, 0.08, 0), Vector3(0.5, 0.08, 0.2))
		B.add_box_mat("pole_lamp", Mats.emissive(Color(0.95, 0.97, 1.0), 1.2), lp, Vector3(0.44, 0.03, 0.15))
		_light(lp - Vector3(0, 0.3, 0), 10.0, Color(0.92, 0.96, 1.0))
	# curve mirror at the dog-leg
	var mp := Vector3(AW0 + 0.3, WY, JOG1 + 0.4)
	B.add_cylinder_mat("mirror_pole", Mats.solid_color(Color(0.95, 0.45, 0.1), 0.45), mp, mp + Vector3(0, 2.8, 0), 0.04, 0.04, 8, true)
	Kit.add_box_collider(body, mp + Vector3(0, 1.4, 0), Vector3(0.12, 2.8, 0.12))
	var mc := mp + Vector3(0.25, 3.0, -0.1)
	var mb := Basis(Vector3.UP, deg_to_rad(-35.0)) * Basis(Vector3.RIGHT, PI * 0.5)
	B.add_cylinder_mat("mirror_rim", Mats.solid_color(Color(0.95, 0.45, 0.1), 0.45), mc, mc + mb * Vector3(0, 0.06, 0), 0.42, 0.42, 20, true)
	B.add_cylinder_mat("mirror_glass", Mats.solid_color(Color(0.75, 0.8, 0.85), 0.05, 0.95), mc + mb * Vector3(0, 0.061, 0), mc + mb * Vector3(0, 0.065, 0), 0.38, 0.38, 20, true)
	# a cat-proof potted plant row and a couple of bicycles along the lane
	for bz: float in [40.0, 41.0, 88.0]:
		Kit.bicycle(B, Vector3(AW0 + 0.6 if bz < 60.0 else BW0 + 0.6, WY, bz), PI * 0.5, "aluminium")

func _light(p: Vector3, rng: float, col: Color) -> void:
	var ol := OmniLight3D.new()
	ol.position = p
	ol.omni_range = rng
	ol.light_color = col
	ol.light_energy = 0.0
	ol.visible = false
	add_child(ol)
	_lit.append(ol)

func _on_scene(st: Dictionary) -> void:
	var h: float = st.get("hour", 15.0)
	var dark: bool = h < 6.5 or h > 17.0
	for l in _lit:
		l.visible = dark
		l.light_energy = 1.3 if dark else 0.0

# ------------------------------------------------------------------ 路地: a dead-end side lane with houses
func _cul_de_sac() -> void:
	_slab(M.asphalt(), "lane", CX0, BW0 + 0.01, CZ0, CZ1, WY - 0.004)
	var n := ShopRow.new(B, body, self, CZ0, 1.0, 9.0, 97)
	n.build(CX0 + 0.5, BW0 - 8.0, [_e(8.0, "森", "house"), _e(9.0, "杉山", "house")])
	var s := ShopRow.new(B, body, self, CZ1, -1.0, 9.0, 101)
	s.build(CX0 + 0.5, BW0 - 8.0, [_e(8.5, "岡本", "house"), _e(8.5, "藤田", "house")])
	rows.append(n)
	rows.append(s)
	# end wall with a little stone jizō niche and a 行き止まり plate
	B.add_box("concrete_old", Vector3(CX0 + 0.1, WY + 0.8, (CZ0 + CZ1) * 0.5), Vector3(0.2, 1.6, CZ1 - CZ0))
	Kit.add_box_collider(body, Vector3(CX0 + 0.1, WY + 0.8, (CZ0 + CZ1) * 0.5), Vector3(0.2, 1.6, CZ1 - CZ0))
	B.add_box_mat("plate", Mats.solid_color(Color(0.95, 0.95, 0.92), 0.6), Vector3(CX0 + 0.22, WY + 1.2, (CZ0 + CZ1) * 0.5), Vector3(0.02, 0.22, 0.7))
	_label("この先 行き止まり", Vector3(CX0 + 0.235, WY + 1.2, (CZ0 + CZ1) * 0.5), Vector3(1, 0, 0), 0.0016, Color(0.7, 0.12, 0.1))
	Kit.planter(B, Vector3(CX0 + 0.6, WY, CZ0 + 0.4), 0.5, 0.35)
	Kit.planter(B, Vector3(CX0 + 0.6, WY, CZ1 - 0.4), 0.5, 0.35)

# ------------------------------------------------------------------ back yards: trees in the interior of the block
func _yards() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var spots: Array[Vector3] = []
	# empty interior: between the arcade service lane (x 18.7) and the lane rows' backs (x ~38..39.5)
	for zone: Array in [[19.5, 36.5, 23.0, 46.0], [19.5, 37.5, 64.0, 78.0], [19.5, 37.5, 101.0, 123.0]]:
		var n: int = int((zone[1] - zone[0]) * (zone[3] - zone[2]) / 45.0)
		for i in n:
			spots.append(Vector3(rng.randf_range(zone[0], zone[1]), TownPlan.PAD_Y, rng.randf_range(zone[2], zone[3])))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Forest._mesh("broad")
	mm.instance_count = spots.size()
	for i in spots.size():
		var sc := rng.randf_range(0.35, 0.6)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.9, 1.2), sc)), spots[i]))
		mm.set_instance_custom_data(i, Color(rng.randf_range(0.3, 0.8), rng.randf(), rng.randf_range(0.6, 1.0), rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.name = "Yards"
	add_child(mi)
	# a few garden sheds and a kitchen garden plot
	var soil := Mats.solid_color(Color(0.32, 0.24, 0.17), 0.95)
	for g: Array in [[26.0, 70.0], [30.0, 110.0]]:
		B.add_box_mat("soil", soil, Vector3(g[0], TownPlan.PAD_Y + 0.02, g[1]), Vector3(5.0, 0.06, 3.0))
		for r in 4:
			B.add_box("leaf_green", Vector3(g[0] - 1.8 + r * 1.2, TownPlan.PAD_Y + 0.15, g[1]), Vector3(0.35, 0.22, 2.6))
	for sh: Array in [[22.0, 30.0], [33.0, 75.0], [23.0, 118.0]]:
		B.add_box("shutter_metal", Vector3(sh[0], TownPlan.PAD_Y + 1.0, sh[1]), Vector3(1.8, 2.0, 1.4))
		B.add_box("metal_dark", Vector3(sh[0], TownPlan.PAD_Y + 2.05, sh[1]), Vector3(2.0, 0.1, 1.6))
		Kit.add_box_collider(body, Vector3(sh[0], TownPlan.PAD_Y + 1.0, sh[1]), Vector3(1.8, 2.0, 1.4))

func _hokora(p: Vector3) -> void:
	# a tiny roadside shrine on a stone base, with a red bib on the jizō inside, offering cup and flowers
	B.add_box("stone_wall", p + Vector3(0, 0.25, 0), Vector3(1.3, 0.5, 1.1))
	Kit.add_box_collider(body, p + Vector3(0, 0.7, 0), Vector3(1.3, 1.4, 1.1))
	B.add_box("wood_weathered", p + Vector3(0, 0.95, -0.05), Vector3(1.0, 0.9, 0.8))
	B.add_box("interior_dark", p + Vector3(0.505, 0.95, -0.05), Vector3(0.02, 0.7, 0.6))
	Kit.gable_roof(B, p.x - 0.65, p.z - 0.55, p.x + 0.65, p.z + 0.45, p.y + 1.4, 30.0, 0.15, "tile_roof_grey", "x", "wood_weathered")
	var j := p + Vector3(0.62, 0.5, -0.05)
	B.add_cylinder("concrete_old", j, j + Vector3(0, 0.45, 0), 0.12, 0.1, 10, true)
	B.add_cylinder("concrete_old", j + Vector3(0, 0.45, 0), j + Vector3(0, 0.6, 0), 0.09, 0.07, 10, true)
	B.add_cylinder_mat("bib", Mats.solid_color(Color(0.8, 0.15, 0.12), 0.8), j + Vector3(0, 0.28, 0), j + Vector3(0, 0.44, 0), 0.135, 0.105, 10, false)
	B.add_cylinder("plastic_white", p + Vector3(0.62, 0.5, 0.3), p + Vector3(0.62, 0.58, 0.3), 0.04, 0.04, 8, true)
	B.add_cylinder("leaf_green", p + Vector3(0.62, 0.5, -0.4), p + Vector3(0.62, 0.8, -0.4), 0.08, 0.12, 8, true)
	B.add_cylinder_mat("flowers", Mats.solid_color(Color(0.9, 0.75, 0.25), 0.7), p + Vector3(0.62, 0.8, -0.4), p + Vector3(0.62, 0.86, -0.4), 0.12, 0.08, 8, true)

func _markers() -> void:
	var defs := [
		["uradori_north", Vector3(48.2, WY, 26.0), PI],
		["uradori_jog", Vector3(49.5, WY, 60.0), PI],
		["noren_alley", Vector3(30.0, WY, 55.0), -PI * 0.5],
		["uradori_south", Vector3(49.8, WY, 127.0), PI],
		["roji_end", Vector3(CX0 + 1.5, WY, (CZ0 + CZ1) * 0.5), -PI * 0.5],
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
		["curve_mirror", "커브 미러", Vector3(AW0 + 0.8, WY + 1.4, JOG1 + 0.4), "both"],
		["hokora", "길가의 작은 사당", Vector3(44.2, WY + 1.0, 129.3), "both"],
		["noren_gate", "のれん横丁 간판", Vector3(NX1 + 1.0, WY + 1.5, 55.0), "both"],
		["oden_chiyo", "おでん 千代", rows[4].spots.get("おでん 千代", Vector3(28, WY, 54)) + up, "both"],
		["sakaya_inaba", "酒 いなば", rows[0].spots.get("酒 いなば", Vector3(46.8, WY, 40)) + up, "both"],
		["community_hall", "집회소 게시판", rows[3].spots.get("朝霧町内会 集会所", Vector3(51.2, WY, 100)) + up, "both"],
	]
	for d: Array in ints:
		var it := Interactable.new()
		it.id = d[0]
		it.label = d[1]
		it.position = d[2]
		it.era = d[3]
		it.name = "I_" + d[0]
		add_child(it)
