class_name Ekimae
extends Node3D
## 駅前通り — the open-air street that runs east-west through the station rotary (road z 0..8).
## West x -150..-46 and east 46..120 of the plaza: two-lane road, sidewalks, shop rows on both sides
## (offices, an inn, a bathhouse, izakaya, a bike shop, houses, a car park, a vacant lot). Utility poles + wires on
## the south side, lamps with street banners on the north. The lane mouths at x ±46..52 are left open for the
## back lanes that will run south to the 県道.

const WY := TownPlan.WALK_Y
const RY := TownPlan.ROAD_Y
const BY := TownPlan.PAD_Y - 0.1
const XW := -152.0
const XE := 122.0
const ZN := -3.0     # north shop fronts
const ZR0 := 0.0
const ZR1 := 8.0
const ZS := 11.0     # south shop fronts

const C_DARK := Color("2e241c")
const C_CREAM := Color("f2e6cc")

var B: Kit.Batch
var body: StaticBody3D
var north: ShopRow
var south: ShopRow

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	B = Kit.Batch.new()
	body = Kit.make_body(self, "paving", "EkimaeBody")
	_ground()
	north = ShopRow.new(B, body, self, ZN, 1.0, 11.0, 31)
	south = ShopRow.new(B, body, self, ZS, -1.0, 11.0, 47)
	north.build(XW + 2.0, -50.0, _nw())
	north.build(50.0, XE - 2.0, _ne())
	south.build(XW + 2.0, -52.0, _sw())
	south.build(52.0, XE - 2.0, _se())
	_street()
	B.commit(self, "Ekimae")
	_lamps()
	_cars()
	_markers()
	print("ekimae built in %d ms" % (Time.get_ticks_msec() - t0))

func _e(w: float, name: String, kind: String, style := "modern", bg := Color(0.92, 0.9, 0.84), fg := Color(0.15, 0.12, 0.1), vert := "", extra := "", floors := 2, more := {}) -> Dictionary:
	var d := {"w": w, "name": name, "kind": kind, "style": style, "bg": bg, "fg": fg, "vert": vert, "extra": extra, "floors": floors}
	d.merge(more, true)
	return d

# west → east; north side faces south (the station is behind it), south side faces north
func _nw() -> Array:
	return [
		_e(9.0, "杉本", "house"),
		_e(7.0, "うどん 千歳", "noren", "machiya", C_DARK, C_CREAM, "うどん", "blue"),
		_e(6.0, "眼鏡 よしむら", "glass", "modern", Color("e8eef4"), Color("1e3050"), "", "watch", 2, {"gap": 1.0}),
		_e(14.0, "旅館 朝霧荘", "noren", "machiya", Color("3a2c22"), Color("efe4c8"), "旅館", "cream", 3),
		_e(10.0, "売地", "vacant"),
		_e(6.0, "整骨院 たかの", "office", "modern", Color("eaf2ea"), Color("24502e"), "", "plants", 2, {"upper": "受付 9:00-19:00"}),
		_e(5.0, "", "shutter", "modern", Color("b8b4aa"), Color("5a5650"), "", "lease"),
		_e(7.0, "自転車 オオタ", "open", "modern", Color("f0f0e8"), Color("2a3a6a"), "自転車", "bikes"),
		_e(6.0, "ラーメン 霧笛", "izakaya", "modern", Color("c8281c"), Color("fff6e0"), "らーめん", "red"),
		_e(8.0, "不動産 朝霧ホーム", "office", "modern", Color("1f4e78"), Color("ffffff"), "", "", 3, {"upper": "賃貸・売買"}),
		_e(12.0, "朝霧郵便局", "office", "modern", Color("f4f4f0"), Color("c8281c"), "", "post", 2, {"facade": "plaster_white"}),
	]

func _ne() -> Array:
	return [
		_e(12.0, "朝霧信用組合", "office", "modern", Color("23406e"), Color("ffffff"), "", "", 3, {"facade": "concrete_old", "upper": "ATM 8:00-21:00"}),
		_e(6.0, "喫茶 ルピナス", "glass", "modern", Color("f3e6d6"), Color("5a2e1e"), "珈琲", "plants"),
		_e(10.0, "月極駐車場", "lot"),
		_e(7.0, "学習塾 あすなろ", "office", "modern", Color("f6f2d8"), Color("2a4a24"), "", "", 3, {"upper": "中学・高校 受験指導"}),
		_e(6.0, "居酒屋 とり吉", "izakaya", "machiya", C_DARK, C_CREAM, "やきとり", "red"),
		_e(5.0, "", "shutter", "machiya", Color("a89c88"), Color("4a4036"), "", "closing"),
		_e(9.0, "ドラッグ ふじ", "glass", "modern", Color("e8f4f8"), Color("1a5a8a"), "くすり", "drug"),
		_e(8.0, "森下", "house"),
		_e(5.0, "スナック 夕凪", "glass", "modern", Color("3a2448"), Color("f0d8f0"), "", "vending"),
	]

func _sw() -> Array:
	return [
		_e(12.0, "松の湯", "noren", "machiya", Color("2a3a4e"), Color("f0e8d8"), "ゆ", "blue", 2, {"extra": "sento"}),
		_e(8.0, "小川", "house"),
		_e(6.0, "時計・宝石 きくち", "glass", "modern", Color("1e1e24"), Color("e8d090"), "", "watch"),
		_e(7.0, "定食 たつみ", "noren", "modern", Color("f6e6cc"), Color("7c281c"), "定食", "red"),
		_e(10.0, "朝霧交通 駐車場", "lot"),
		_e(6.0, "そろばん教室", "office", "modern", Color("fbf4e0"), Color("4a3018"), "", "", 2, {"upper": "生徒募集中"}),
		_e(5.0, "", "shutter", "modern", Color("c4c0b8"), Color("5a5650"), "", "lease"),
		_e(6.0, "おもちゃ ひよこ堂", "glass", "modern", Color("fff0a0"), Color("c03020"), "", "toys"),
		_e(6.0, "居酒屋 まんぷく", "izakaya", "machiya", C_DARK, C_CREAM, "酒処", "red"),
		_e(9.0, "朝霧交通", "office", "modern", Color("f2e8b0"), Color("4a3a10"), "", "", 2, {"upper": "タクシー配車 24時間"}),
		_e(7.0, "観光案内所", "glass", "modern", Color("2e5a3a"), Color("ffffff"), "", "info"),
	]

func _se() -> Array:
	return [
		_e(14.0, "ビジネスホテル あさぎり", "office", "modern", Color("2a2a30"), Color("e8d8a8"), "", "", 4, {"facade": "plaster_cream", "upper": "HOTEL ASAGIRI"}),
		_e(7.0, "焼肉 ひので", "izakaya", "modern", Color("1e1a18"), Color("f0c060"), "焼肉", "red"),
		_e(6.0, "コインランドリー", "glass", "modern", Color("e0eef8"), Color("1a4a7a"), "", "vending"),
		_e(5.0, "", "shutter", "modern", Color("bcb8ae"), Color("5a5650"), "", ""),
		_e(7.0, "歯科 にしだ", "office", "modern", Color("f0f8f8"), Color("206060"), "", "plants", 3, {"upper": "診療時間 9:00-18:00"}),
		_e(8.0, "長谷川", "house"),
		_e(6.0, "古本 鳥羽書房", "glass", "machiya", Color("e8e0cc"), Color("222838"), "古本", "books"),
		_e(9.0, "売地", "vacant"),
	]

# ------------------------------------------------------------------ ground
func _slab(mat: Material, key: String, x0: float, x1: float, z0: float, z1: float, top: float) -> void:
	var mn := Vector3(x0, BY, z0)
	var mx := Vector3(x1, top, z1)
	B.add_box_mat(key, mat, (mn + mx) * 0.5, mx - mn)
	Kit.add_box_collider(body, (mn + mx) * 0.5, mx - mn)

func _paint(c: Vector3, size: Vector2, col := Color(0.92, 0.92, 0.88)) -> void:
	B.add_box_mat("paint_%s" % col.to_html(false), Mats.solid_color(col, 0.75), Vector3(c.x, RY + 0.004, c.z), Vector3(size.x, 0.008, size.y))

func _kerb(x0: float, x1: float, z: float) -> void:
	B.add_box_mat("kerb", Mats.solid_color(Color(0.66, 0.65, 0.62), 0.7), Vector3((x0 + x1) * 0.5, (RY - 0.1 + WY) * 0.5, z), Vector3(x1 - x0, WY - RY + 0.1, 0.18))

func _ground() -> void:
	var asph := M.asphalt()
	var pave := M.paving()
	for seg: Array in [[XW, -46.0], [46.0, XE]]:
		var a: float = seg[0]
		var b: float = seg[1]
		_slab(asph, "asphalt", a, b, ZR0, ZR1, RY)
		_slab(pave, "paving", a, b, ZN, ZR0, WY)
		_slab(pave, "paving", a, b, ZR1, ZS, WY)
		_kerb(a, b, ZR0)
		_kerb(a, b, ZR1)
		# centre line + edge lines
		var x := a + 2.0
		while x < b - 4.0:
			_paint(Vector3(x + 1.5, 0, (ZR0 + ZR1) * 0.5), Vector2(3.0, 0.15))
			x += 6.0
		_paint(Vector3((a + b) * 0.5, 0, ZR0 + 0.35), Vector2(b - a - 1.0, 0.12))
		_paint(Vector3((a + b) * 0.5, 0, ZR1 - 0.35), Vector2(b - a - 1.0, 0.12))
	# lane mouths / corners next to the plaza (future back lanes run south from here)
	for s: float in [-1.0, 1.0]:
		var x0 := minf(s * 46.0, s * 50.0); var x1 := maxf(s * 46.0, s * 50.0)
		_slab(pave, "paving", x0, x1, -14.0, ZN, WY)
		x0 = minf(s * 46.0, s * 52.0); x1 = maxf(s * 46.0, s * 52.0)
		_slab(pave, "paving", x0, x1, ZS, 22.0, WY)
	# a zebra crossing between the bank and the hotel side
	var z := ZR0 + 0.5
	while z + 0.45 <= ZR1 - 0.4:
		_paint(Vector3(72.0, 0, z + 0.225), Vector2(3.5, 0.45))
		z += 0.9
	for zz: float in [ZR0 - 0.4, ZR1 + 0.4]:
		B.add_box_mat("tactile_y", Mats.solid_color(Color(0.85, 0.7, 0.15), 0.55), Vector3(72.0, WY + 0.006, zz), Vector3(3.5, 0.012, 0.5))

func _street() -> void:
	# poles + wires on the south sidewalk edge, with service drops to the north row every other span
	for seg: Array in [[XW + 4.0, -50.0], [54.0, XE - 3.0]]:
		var prev: Array[Vector3] = []
		var x: float = seg[0]
		var k := 0
		while x <= seg[1]:
			var p := Vector3(x, WY, ZS - 0.4)
			Kit.utility_pole(B, p, 9.5, k % 3 == 1, PI * 0.5, body)
			var an := Kit.pole_wire_anchors(p, 9.5, PI * 0.5)
			if not prev.is_empty():
				for i in an.size():
					Kit.wire_to_batch(B, prev[i], an[i], 0.55 if i < 5 else 0.8, 0.014 if i < 5 else 0.02, 12)
			if k % 2 == 0:
				Kit.wire_to_batch(B, an[5], Vector3(x + 1.5, WY + 6.0, ZN - 0.3), 0.4, 0.012, 10)
				Kit.wire_to_batch(B, an[6], Vector3(x - 1.0, WY + 5.6, ZS + 0.3), 0.2, 0.012, 8)
			prev = an
			x += 26.0
			k += 1
	# bicycles parked along the north sidewalk near the post office and bank
	for bx: float in [-58.0, -57.3, -56.6, 58.0, 58.8]:
		Kit.bicycle(B, Vector3(bx, WY, ZN + 0.7), PI * 0.5 + 0.08 * bx, "steel_painted_green" if int(bx) % 2 else "aluminium")

func _lamps() -> void:
	var banner := Mats.solid_color(Color(0.75, 0.28, 0.2), 0.8)
	for seg: Array in [[XW + 10.0, -48.0], [56.0, XE - 4.0]]:
		var x: float = seg[0]
		while x <= seg[1]:
			Kit.street_lamp(self, Vector3(x, WY, ZR0 - 0.5), 5.6, Vector3(0, 0, 1))
			# street banner (駅前通り商店会) hanging from the lamp pole
			var bb := Kit.Batch.new()
			var bp := Vector3(x + 0.35, WY + 3.4, ZR0 - 0.5)
			bb.add_box("metal_dark", bp + Vector3(0, 1.0, 0), Vector3(0.7, 0.03, 0.03))
			bb.add_box_mat("banner", banner, bp, Vector3(0.6, 1.9, 0.01))
			bb.commit(self, "Banner")
			for f: float in [1.0, -1.0]:
				var l := Label3D.new()
				l.text = "駅\n前\n通\nり"
				l.font = Kit._sign_font()
				l.font_size = 64
				l.pixel_size = 0.006
				l.modulate = Color(1, 0.96, 0.88)
				l.outline_size = 0
				l.double_sided = false
				l.position = bp + Vector3(0, 0.1, f * 0.008)
				l.rotation.y = 0.0 if f > 0 else PI
				add_child(l)
			x += 22.0

func _cars() -> void:
	# left-hand traffic: eastbound in the north lane, westbound in the south lane
	Car.spawn(self, body, "kei", Color(0.9, 0.85, 0.6), Vector3(-96.0, RY, 2.0), 0.0)
	Car.spawn(self, body, "sedan", Color(0.3, 0.32, 0.36), Vector3(95.0, RY, 6.0), PI)
	Car.spawn(self, body, "van", Color(0.92, 0.92, 0.9), Vector3(-70.0, RY, 6.2), PI)

func _markers() -> void:
	var defs := [
		["ekimae_west", Vector3(-100.0, WY, ZR0 - 1.5), PI * 0.5],
		["ekimae_east", Vector3(85.0, WY, ZR1 + 1.5), -PI * 0.5],
		["sento_front", south.spots.get("松の湯", Vector3(-140, WY, 10)), 0.0],
		["inn_front", north.spots.get("旅館 朝霧荘", Vector3(-110, WY, -2)), PI],
		["post_office", north.spots.get("朝霧郵便局", Vector3(-56, WY, -2)), PI],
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
		["tourist_map", "관광 안내도", south.spots.get("観光案内所", Vector3.ZERO) + up, "both"],
		["sento", "목욕탕 굴뚝", south.spots.get("松の湯", Vector3.ZERO) + up, "both"],
		["inn", "료칸 현관", north.spots.get("旅館 朝霧荘", Vector3.ZERO) + up, "both"],
		["post_office", "우체국", north.spots.get("朝霧郵便局", Vector3.ZERO) + up, "both"],
		["izakaya_torikichi", "붉은 초롱", north.spots.get("居酒屋 とり吉", Vector3.ZERO) + up, "both"],
		["juku_sign", "학원 간판", north.spots.get("学習塾 あすなろ", Vector3.ZERO) + up, "both"],
	]
	for d: Array in ints:
		var it := Interactable.new()
		it.id = d[0]
		it.label = d[1]
		it.position = d[2]
		it.era = d[3]
		it.name = "I_" + d[0]
		add_child(it)
