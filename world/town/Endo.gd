class_name Endo
extends Node3D
## 県道 沿道 — the roadside frontage on the north side of the old prefectural road.
## Four stretches of shop row between the side lanes (farm stand, garage, diner, estate agent, a coffee shop
## by the arcade, a clinic, a pharmacy...), and a small filling station (朝霧石油) with a canopy, two pump
## islands, an office and a car-wash bay. The south side stays the block wall of the houses behind it.

const WY := TownPlan.WALK_Y
const BY := TownPlan.PAD_Y - 0.1
const ZF := 131.0      # frontage line (back of the north sidewalk)
const GX0 := 72.0      # filling station lot
const GX1 := 92.0
const GZ0 := 111.0

var B: Kit.Batch
var body: StaticBody3D
var rows: Array[ShopRow] = []
var _lit: Array[OmniLight3D] = []

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	B = Kit.Batch.new()
	body = Kit.make_body(self, "paving", "EndoBody")
	_rows()
	_station()
	B.commit(self, "Endo")
	_markers()
	Game.scene_changed.connect(_on_scene)
	print("endo built in %d ms" % (Time.get_ticks_msec() - t0))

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

# ------------------------------------------------------------------ shop rows (front line z 131, facing south)
func _rows() -> void:
	var w1 := ShopRow.new(B, body, self, ZF, 1.0, 9.0, 211)
	w1.build(-119.5, -62.5, [
		_e(8.0, "朝霧農産物直売所", "open", "machiya", Color("ece0c0"), Color("2e4a1e"), "直売", "plants", 1),
		_e(8.0, "小野", "house"),
		_e(12.0, "オートサービス 朝霧", "open", "modern", Color("e8e8e4"), Color("1e3a6e"), "", "", 1, {"facade": "concrete_old"}),
		_e(7.0, "食堂 まるや", "noren", "machiya", Color("2a2018"), Color("f2e6cc"), "定食", "red", 2),
		_e(6.0, "朝霧不動産", "office", "modern", Color("f0f2f4"), Color("1e4a7e"), "", "", 2, {"upper": "賃貸・売買"}),
		_e(8.0, "森田", "house"),
		_e(5.0, "クリーニング 白鳥", "glass", "modern", Color("e8f2fa"), Color("1a5a8a"), "", "", 2),
	])
	var w2 := ShopRow.new(B, body, self, ZF, 1.0, 7.0, 223)
	w2.build(-41.5, -19.2, [
		_e(6.0, "釣具 川辺", "glass", "machiya", Color("dfe8e0"), Color("1e4a3a"), "つり", "", 2),
		_e(8.0, "片山", "house"),
		_e(5.5, "花 はなみずき", "glass", "modern", Color("f6f0f2"), Color("8a2a4a"), "", "plants", 2),
	])
	var e1 := ShopRow.new(B, body, self, ZF, 1.0, 7.0, 227)
	e1.build(19.2, 39.5, [
		_e(7.0, "喫茶 ほとり", "glass", "machiya", Color("3a2a1e"), Color("f2e2c2"), "珈琲", "plants", 2),
		_e(6.0, "時計・メガネ 小松", "glass", "modern", Color("f2f0ea"), Color("2a2a3a"), "", "watch", 2),
		_e(7.0, "大塚", "house"),
	])
	var e2 := ShopRow.new(B, body, self, ZF, 1.0, 9.0, 229)
	e2.build(60.5, GX0 - 0.5, [_e(5.5, "タバコ", "glass", "machiya", Color("f2ead8"), Color("6a281c"), "たばこ", "vending", 1), _e(5.5, "村上", "house")])
	var e3 := ShopRow.new(B, body, self, ZF, 1.0, 9.0, 233)
	e3.build(GX1 + 0.5, 159.5, [
		_e(10.0, "朝霧内科クリニック", "office", "modern", Color("f4f8f8"), Color("2a7a6a"), "", "", 2, {"facade": "plaster_white"}),
		_e(7.0, "さくら薬局", "glass", "modern", Color("f8f2f4"), Color("a83a5a"), "", "drug", 2),
		_e(8.0, "原", "house"),
		_e(6.0, "整骨院 たかぎ", "glass", "modern", Color("eef4ea"), Color("2a5a2a"), "", "plants", 2),
		_e(8.0, "村田", "house"),
		_e(9.0, "", "lot"),
		_e(6.5, "ラーメン 北斗", "noren", "modern", Color("c82a1a"), Color("fff4e0"), "", "red", 2),
		_e(8.0, "桜井", "house"),
	])
	rows = [w1, w2, e1, e2, e3]

# ------------------------------------------------------------------ 朝霧石油 filling station
func _station() -> void:
	var conc := Mats.solid_color(Color(0.72, 0.71, 0.68), 0.85)
	_slab(conc, "gs_apron", GX0, GX1, GZ0, ZF, WY)
	var jm := Mats.solid_color(Color(0.55, 0.54, 0.52), 0.9)
	var x := GX0 + 4.0
	while x < GX1:
		B.add_box_mat("gs_joint", jm, Vector3(x, WY + 0.002, (GZ0 + ZF) * 0.5), Vector3(0.03, 0.004, ZF - GZ0))
		x += 4.0
	var oil := Mats.solid_color(Color(0.45, 0.44, 0.42), 0.95)
	for st: Vector3 in [Vector3(79.5, 0, 124.2), Vector3(84.0, 0, 120.0), Vector3(81.0, 0, 127.5)]:
		B.add_box_mat("oil_stain", oil, Vector3(st.x, WY + 0.003, st.z), Vector3(1.6, 0.004, 0.9))
	# low wall on the lot sides
	for sx: float in [GX0 + 0.1, GX1 - 0.1]:
		B.add_box("concrete_old", Vector3(sx, WY + 0.4, (GZ0 + ZF - 3.0) * 0.5), Vector3(0.18, 0.8, ZF - 3.0 - GZ0))
		Kit.add_box_collider(body, Vector3(sx, WY + 0.4, (GZ0 + ZF - 3.0) * 0.5), Vector3(0.2, 0.8, ZF - 3.0 - GZ0))
	# pump islands with the canopy columns on them
	var white := Mats.solid_color(Color(0.95, 0.95, 0.93), 0.5)
	var red := Mats.solid_color(Color(0.78, 0.16, 0.14), 0.5)
	var teal := Mats.solid_color(Color(0.12, 0.45, 0.5), 0.5)
	for iz: float in [121.0, 126.5]:
		B.add_box_mat("island", white, Vector3(82.0, WY + 0.1, iz), Vector3(11.0, 0.2, 1.1))
		B.add_box_mat("island_edge", Mats.solid_color(Color(0.95, 0.8, 0.15), 0.6), Vector3(82.0, WY + 0.1, iz), Vector3(11.2, 0.12, 1.2))
		Kit.add_box_collider(body, Vector3(82.0, WY + 0.6, iz), Vector3(11.0, 1.2, 1.1))
		for cx: float in [77.0, 87.0]:
			B.add_box_mat("gs_column", white, Vector3(cx, WY + 2.7, iz), Vector3(0.45, 5.0, 0.45))
			Kit.add_box_collider(body, Vector3(cx, WY + 2.7, iz), Vector3(0.45, 5.0, 0.45))
		for px: float in [80.0, 84.0]:
			var pp := Vector3(px, WY + 0.2, iz)
			B.add_box_mat("pump", white, pp + Vector3(0, 0.85, 0), Vector3(0.9, 1.7, 0.55))
			B.add_box_mat("pump_band", teal, pp + Vector3(0, 1.45, 0), Vector3(0.92, 0.3, 0.57))
			B.add_box_mat("pump_band", red, pp + Vector3(0, 0.15, 0), Vector3(0.92, 0.3, 0.57))
			for f: float in [-1.0, 1.0]:
				B.add_box_mat("pump_screen", Mats.emissive(Color(0.6, 0.85, 0.7), 0.6), pp + Vector3(0, 1.05, f * 0.28), Vector3(0.5, 0.25, 0.01))
				B.add_box("metal_dark", pp + Vector3(0.3, 0.7, f * 0.3), Vector3(0.1, 0.35, 0.08))
				B.add_cylinder("metal_dark", pp + Vector3(0.3, 0.9, f * 0.32), pp + Vector3(0.45, 0.1, f * 0.45), 0.02, 0.02, 6, false)
	# canopy
	var cy := WY + 5.2
	B.add_box_mat("canopy", white, Vector3(82.0, cy + 0.35, 123.75), Vector3(16.0, 0.7, 11.0))
	for f: Array in [[Vector3(82.0, cy + 0.35, 129.27), Vector3(16.0, 0.72, 0.04)], [Vector3(82.0, cy + 0.35, 118.23), Vector3(16.0, 0.72, 0.04)]]:
		B.add_box_mat("canopy_band", red, f[0] + Vector3(0, 0.2, 0), f[1] * Vector3(1, 0.25, 1))
		B.add_box_mat("canopy_band", teal, f[0] - Vector3(0, 0.2, 0), f[1] * Vector3(1, 0.25, 1))
	_label("朝霧石油", Vector3(78.0, cy + 0.35, 129.3), Vector3(0, 0, 1), 0.006, Color(0.12, 0.3, 0.4))
	_label("SERVICE STATION", Vector3(86.5, cy + 0.35, 129.3), Vector3(0, 0, 1), 0.0035, Color(0.12, 0.3, 0.4))
	var under := Mats.emissive(Color(0.96, 0.98, 1.0), 1.6)
	for lx: float in [76.0, 80.0, 84.0, 88.0]:
		for lz: float in [120.0, 123.75, 127.5]:
			B.add_box_mat("canopy_light", under, Vector3(lx, cy - 0.005, lz), Vector3(1.2, 0.02, 0.5))
	for lp: Vector3 in [Vector3(79.0, cy - 0.6, 121.5), Vector3(85.0, cy - 0.6, 121.5), Vector3(79.0, cy - 0.6, 126.0), Vector3(85.0, cy - 0.6, 126.0)]:
		_light(lp, 12.0, Color(0.95, 0.97, 1.0), 1.6)
	# office + car-wash bay at the back
	var ox0 := GX0 + 1.0
	var ox1 := 82.5
	var oz0 := GZ0 + 0.5
	var oz1 := 116.5
	B.add_box("plaster_white", Vector3((ox0 + ox1) * 0.5, WY + 1.6, (oz0 + oz1 - 0.3) * 0.5), Vector3(ox1 - ox0, 3.2, oz1 - oz0 - 0.3))
	Kit.add_box_collider(body, Vector3((ox0 + ox1) * 0.5, WY + 1.6, (oz0 + oz1) * 0.5), Vector3(ox1 - ox0, 3.2, oz1 - oz0))
	B.add_box("glass_clear", Vector3((ox0 + ox1) * 0.5 - 0.6, WY + 1.4, oz1 - 0.12), Vector3(ox1 - ox0 - 2.6, 2.2, 0.04))
	B.add_box("interior_warm", Vector3((ox0 + ox1) * 0.5 - 0.6, WY + 1.4, oz1 - 0.4), Vector3(ox1 - ox0 - 2.6, 2.2, 0.04))
	B.add_box("aluminium", Vector3(ox1 - 1.2, WY + 1.1, oz1 - 0.12), Vector3(1.0, 2.2, 0.05))
	B.add_box_mat("office_band", red, Vector3((ox0 + ox1) * 0.5, WY + 2.95, oz1 - 0.1), Vector3(ox1 - ox0, 0.45, 0.06))
	B.add_box("metal_dark", Vector3((ox0 + ox1) * 0.5, WY + 3.25, (oz0 + oz1) * 0.5), Vector3(ox1 - ox0 + 0.3, 0.12, oz1 - oz0 + 0.3))
	_label("事務所・タイヤ・オイル交換", Vector3((ox0 + ox1) * 0.5, WY + 2.95, oz1 - 0.06), Vector3(0, 0, 1), 0.0035, Color(1, 1, 1))
	var bx0 := 84.0
	var bx1 := GX1 - 0.8
	B.add_box("plaster_white", Vector3(bx0 + 0.1, WY + 1.8, (oz0 + oz1) * 0.5), Vector3(0.2, 3.6, oz1 - oz0))
	B.add_box("plaster_white", Vector3(bx1 - 0.1, WY + 1.8, (oz0 + oz1) * 0.5), Vector3(0.2, 3.6, oz1 - oz0))
	B.add_box("plaster_white", Vector3((bx0 + bx1) * 0.5, WY + 1.8, oz0 + 0.1), Vector3(bx1 - bx0, 3.6, 0.2))
	B.add_box("metal_dark", Vector3((bx0 + bx1) * 0.5, WY + 3.65, (oz0 + oz1) * 0.5), Vector3(bx1 - bx0 + 0.3, 0.12, oz1 - oz0 + 0.3))
	for bx: float in [bx0 + 0.1, bx1 - 0.1]:
		Kit.add_box_collider(body, Vector3(bx, WY + 1.8, (oz0 + oz1) * 0.5), Vector3(0.22, 3.6, oz1 - oz0))
	Kit.add_box_collider(body, Vector3((bx0 + bx1) * 0.5, WY + 1.8, oz0 + 0.1), Vector3(bx1 - bx0, 3.6, 0.22))
	# car-wash gantry inside the bay
	B.add_box_mat("wash", teal, Vector3((bx0 + bx1) * 0.5, WY + 1.4, oz0 + 1.6), Vector3(bx1 - bx0 - 0.8, 2.8, 0.5))
	B.add_cylinder_mat("brush", Mats.solid_color(Color(0.2, 0.45, 0.85), 0.9), Vector3(bx0 + 1.2, WY + 0.2, oz0 + 1.6), Vector3(bx0 + 1.2, WY + 2.4, oz0 + 1.6), 0.4, 0.4, 10, true)
	B.add_cylinder_mat("brush", Mats.solid_color(Color(0.2, 0.45, 0.85), 0.9), Vector3(bx1 - 1.2, WY + 0.2, oz0 + 1.6), Vector3(bx1 - 1.2, WY + 2.4, oz0 + 1.6), 0.4, 0.4, 10, true)
	_label("洗車", Vector3((bx0 + bx1) * 0.5, WY + 3.3, oz1 + 0.01), Vector3(0, 0, 1), 0.006, Color(0.12, 0.3, 0.4))
	# tyre stack, oil-can rack, air pump
	for k in 4:
		B.add_cylinder("metal_dark", Vector3(GX0 + 1.0, WY + 0.22 * k, 118.0), Vector3(GX0 + 1.0, WY + 0.22 * (k + 1) - 0.01, 118.0), 0.32, 0.32, 12, true)
	B.add_box("metal_dark", Vector3(GX0 + 1.0, WY + 0.6, 120.0), Vector3(0.5, 1.2, 1.2))
	for k in 6:
		B.add_box_mat("oil_can", [red, teal, white][k % 3], Vector3(GX0 + 1.1, WY + 0.7 + 0.35 * float(k / 3), 119.6 + 0.3 * (k % 3)), Vector3(0.18, 0.25, 0.22))
	B.add_box_mat("air_pump", red, Vector3(GX1 - 0.8, WY + 0.55, 121.0), Vector3(0.5, 1.1, 0.4))
	Kit.add_box_collider(body, Vector3(GX1 - 0.8, WY + 0.55, 121.0), Vector3(0.5, 1.1, 0.4))
	# price board on a tall pole by the road
	var sp := Vector3(GX1 - 1.0, WY, ZF - 0.8)
	B.add_box("metal_dark", sp + Vector3(0, 2.8, 0), Vector3(0.25, 5.6, 0.25))
	Kit.add_box_collider(body, sp + Vector3(0, 2.8, 0), Vector3(0.3, 5.6, 0.3))
	B.add_box_mat("price_board", white, sp + Vector3(0, 4.2, 0), Vector3(1.8, 2.4, 0.3))
	B.add_box_mat("price_head", teal, sp + Vector3(0, 5.6, 0), Vector3(1.8, 0.6, 0.32))
	for f: float in [-1.0, 1.0]:
		_label("朝霧石油", sp + Vector3(0, 5.6, f * 0.17), Vector3(0, 0, f), 0.004, Color(1, 1, 1))
		_label("レギュラー  168\nハイオク   179\n軽油     148\n灯油  18ℓ 2,100", sp + Vector3(0, 4.15, f * 0.16), Vector3(0, 0, f), 0.0028, Color(0.15, 0.15, 0.18))
	# a customer at the pump and a light truck by the office
	Car.spawn(self, body, "kei", Color(0.85, 0.82, 0.6), Vector3(81.5, WY, 123.75), 0.0)
	Car.spawn(self, body, "van", Color(0.9, 0.9, 0.88), Vector3(88.0, WY, 129.0), PI * 0.5)

func _markers() -> void:
	var defs := [
		["endo_west", Vector3(-90.0, WY, 133.0), PI * 0.5],
		["endo_east", Vector3(120.0, WY, 133.0), -PI * 0.5],
		["gas_station", Vector3(76.0, WY, 129.0), PI],
		["kissa_hotori", rows[2].spots.get("喫茶 ほとり", Vector3(22.0, WY, 131.8)), PI],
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
		["gs_office", "주유소 사무실", Vector3(78.0, WY + 1.3, 117.2), "both"],
		["gs_price", "가격판", Vector3(GX1 - 1.0, WY + 1.3, ZF + 0.3), "both"],
		["kissa_hotori", "喫茶 ほとり", rows[2].spots.get("喫茶 ほとり", Vector3(22.0, WY, 131.8)) + up, "both"],
		["chokubai", "농산물 직판장", rows[0].spots.get("朝霧農産物直売所", Vector3(-115.0, WY, 131.8)) + up, "both"],
		["fudosan", "朝霧不動産 게시물", rows[0].spots.get("朝霧不動産", Vector3(-85.0, WY, 131.8)) + up, "both"],
		["fishing_shop", "釣具 川辺", rows[1].spots.get("釣具 川辺", Vector3(-38.0, WY, 131.8)) + up, "both"],
	]
	for d: Array in ints:
		var it := Interactable.new()
		it.id = d[0]
		it.label = d[1]
		it.position = d[2]
		it.era = d[3]
		it.name = "I_" + d[0]
		add_child(it)
