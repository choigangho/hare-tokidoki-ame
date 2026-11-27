class_name Sando
extends Node3D
## 参道 and 宮橋 — the shrine approach on the town axis (DESIGN_WALK §7.1, §7.3 #1).
## Leaves the station north exit, passes the stone 一の鳥居, climbs onto 宮橋 over 朝霧川 — a bridge lined with
## small shops on both sides, broken in the middle by an open balcony over the water — then runs between
## stone lanterns and a few old houses to the vermilion 二の鳥居 at the foot of the shrine mountain.
## Everything is built in one local frame: +X (s) runs up the approach, +Z (c) is to the right (east).

const WY := TownPlan.WALK_Y
const A := Vector2(26.0, -52.5)      # station north exit
const T := Vector2(31.0, -171.0)     # 二の鳥居 (foot of the shrine steps)
const HW := 3.2                      # paved half width on land
const STREET := 2.6                  # half width of the walkway between the bridge shops
const SHOP_D := 4.0                  # shop depth on the bridge
const BW := STREET + SHOP_D + 0.7    # half width of the bridge deck
const DECK := 3.6
const RAMP := 9.0                    # 1 : RAMP
const STONE := Color(0.62, 0.6, 0.56)
const VERMILION := Color(0.78, 0.24, 0.13)

var B: Kit.Batch
var body: StaticBody3D
var F := Transform3D.IDENTITY
var L := 0.0
var sb0 := 0.0                       # bridge abutments (s)
var sb1 := 0.0
var mid := 0.0
var rows: Array[ShopRow] = []
var glows: Array[Node3D] = []
var lamps: Array[OmniLight3D] = []
var lots: Array = []

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	var d := (T - A)
	L = d.length()
	F = Kit.frame_along(Vector3(A.x, 0, A.y), Vector3(d.x, 0, d.y))
	B = Kit.Batch.new()
	body = Kit.make_body(self, "stone", "SandoBody")
	_find_bridge()
	Kit.push_frame(F)
	_path()
	_bridge()
	_shops()
	_balcony()
	_lanterns()
	_torii(9.0, false)
	_torii(L - 1.5, true)
	_name_posts()
	Kit.pop_frame()
	_houses()
	B.commit(self, "Sando")
	_markers()
	Game.scene_changed.connect(_on_scene)
	_on_scene(Game.state)
	var prof := ""
	for k in range(0, int(L) + 1, 10): prof += " %d:%.2f" % [k, yat(float(k))]
	print("sando profile", prof, " | W(mid)=", W(mid, 0.0))
	print("sando built in %d ms: L %.0f, bridge s %.1f..%.1f, %d shops, %d lots (%d types)" % [Time.get_ticks_msec() - t0, L, sb0, sb1, _shop_count(), lots.size(), Parcels.mix_count(lots)])

# ------------------------------------------------------------------ frame helpers
func W(s: float, c: float) -> Vector2:
	var p := F * Vector3(s, 0, c)
	return Vector2(p.x, p.z)

func ground(s: float, c: float) -> float:
	var q := W(s, c)
	return Terrain.hg(q.x, q.y)

## highest ground across the paved width
func gmax(s: float, hw: float) -> float:
	return maxf(maxf(ground(s, -hw), ground(s, hw)), ground(s, 0.0))

func gmin(s: float, hw: float) -> float:
	return minf(minf(ground(s, -hw), ground(s, hw)), ground(s, 0.0))

func _find_bridge() -> void:
	var first := -1.0
	var last := -1.0
	var s := 0.0
	while s < L:
		var q := W(s, 0.0)
		if Terrain.river_d(q.x, q.y) < 21.0:
			if first < 0.0: first = s
			last = s
		s += 0.5
	sb0 = first
	sb1 = last
	mid = (sb0 + sb1) * 0.5

## walking surface height along the approach: deck over the river, 1:RAMP ramps, never below ground
func yat(s: float) -> float:
	var ramp := DECK - maxf(0.0, maxf(sb0 - s, s - sb1)) / RAMP
	var g := gmax(s, HW) + 0.06
	if s < 1.5: g = maxf(g, WY)
	return maxf(ramp, g)

func lbl(text: String, pos: Vector3, yaw: float, px: float, col: Color, fs := 64) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Kit._sign_font()
	l.font_size = fs
	l.pixel_size = px
	l.modulate = col
	l.outline_size = 0
	l.double_sided = false
	l.transform = Kit.frame * Transform3D(Basis(Vector3.UP, yaw), pos)
	add_child(l)
	return l

# ------------------------------------------------------------------ paving, ramps, embankment
func _path() -> void:
	var step := 2.0
	var s := 0.0
	while s < L - 0.01:
		var s1 := minf(s + step, L)
		var on_bridge := s >= sb0 - 0.5 and s1 <= sb1 + 0.5
		var y0 := yat(s)
		var y1 := yat(s1)
		var a := Vector3(s, y0, 0); var b := Vector3(s1, y1, 0)
		var fx := (b - a).normalized()
		var bas := Basis(fx, Vector3(0, 0, 1).cross(fx), Vector3(0, 0, 1))
		var c := (a + b) * 0.5
		var hw := BW if on_bridge else HW
		if not on_bridge:
			# stone flags, joints every 2 m
			B.add_box("stone_wall", c - bas.y * 0.09, Vector3(a.distance_to(b) - 0.04, 0.18, hw * 2.0), bas)
			Kit.add_box_collider(body, c - bas.y * 0.09, Vector3(a.distance_to(b) + 0.02, 0.18, hw * 2.0), bas)
			# gravel margins
			for sg: float in [-1.0, 1.0]:
				B.add_box("gravel", c + Vector3(0, -0.13, sg * (hw + 0.6)), Vector3(a.distance_to(b), 0.1, 1.2), bas)
			# embankment where the ramp stands above the ground
			var lo := minf(gmin(s, hw + 1.2), gmin(s1, hw + 1.2))
			var top := minf(y0, y1) - 0.17
			if top - lo > 0.25:
				var h := top - lo + 0.4
				B.add_box("stone_wall", Vector3(c.x, lo - 0.4 + h * 0.5, 0), Vector3(a.distance_to(b) + 0.02, h, hw * 2.0 + 2.4))
				Kit.add_box_collider(body, Vector3(c.x, lo - 0.4 + h * 0.5, 0), Vector3(a.distance_to(b) + 0.02, h, hw * 2.0 + 2.4))
				# low stone fence (玉垣) along the raised part
				for sg: float in [-1.0, 1.0]:
					B.add_box("concrete_old", c + Vector3(0, 0.35, sg * (hw + 1.05)), Vector3(a.distance_to(b), 0.12, 0.22), bas)
					B.add_box("concrete_old", Vector3(c.x, (y0 + y1) * 0.5 + 0.18, sg * (hw + 1.05)), Vector3(0.22, 0.56, 0.22))
					Kit.add_box_collider(body, c + Vector3(0, 0.3, sg * (hw + 1.05)), Vector3(a.distance_to(b), 0.6, 0.22), bas)
		s = s1

# ------------------------------------------------------------------ bridge deck, piers, railings
func _bridge() -> void:
	var conc := M.concrete()
	var bed := Terrain.RIVER_Y - 1.4
	var blen := sb1 - sb0
	# deck: stone-faced slab the shops stand on
	B.add_box("stone_wall", Vector3(mid, DECK - 0.55, 0), Vector3(blen + 2.0, 1.1, BW * 2.0))
	Kit.add_box_collider(body, Vector3(mid, DECK - 0.55, 0), Vector3(blen + 2.0, 1.1, BW * 2.0))
	B.add_box("wood_weathered", Vector3(mid, DECK - 0.03, 0), Vector3(blen + 2.0, 0.06, STREET * 2.0))
	# cornice strip under the shops
	for sg: float in [-1.0, 1.0]:
		B.add_box("concrete_old", Vector3(mid, DECK - 1.15, sg * (BW + 0.1)), Vector3(blen + 2.2, 0.2, 0.3))
	# abutments
	for sa: float in [sb0 - 1.0, sb1 + 1.0]:
		var gl := gmin(sa, BW)
		B.add_box("stone_wall", Vector3(sa, (gl - 0.8 + DECK - 1.1) * 0.5, 0), Vector3(2.4, DECK - 1.1 - gl + 0.8, BW * 2.0 + 0.6))
	# piers: long stone piers parallel to the current, pointed cutwaters both ends
	for k in [1, 2, 3]:
		var sp := sb0 + blen * float(k) / 4.0
		var top := DECK - 1.1
		B.add_box_mat("pier", conc, Vector3(sp, (bed + top) * 0.5, 0), Vector3(1.6, top - bed, BW * 2.0 - 0.4))
		for sg: float in [-1.0, 1.0]:
			B.add_cylinder_mat("pier", conc, Vector3(sp, bed, sg * (BW - 0.2)), Vector3(sp, top - 0.4, sg * (BW - 0.2)), 0.8, -1.0, 4, true)
		B.add_box("stone_wall", Vector3(sp, top - 0.2, 0), Vector3(2.2, 0.4, BW * 2.0 + 0.5))
	# back railing along both deck edges (behind the shops; visible from the water and the balcony)
	for sg: float in [-1.0, 1.0]:
		var z := sg * (BW - 0.1)
		B.add_box("wood_dark", Vector3(mid, DECK + 1.0, z), Vector3(blen + 2.0, 0.1, 0.14))
		B.add_box("wood_dark", Vector3(mid, DECK + 0.5, z), Vector3(blen + 2.0, 0.06, 0.08))
		var p := sb0 - 1.0
		while p <= sb1 + 1.01:
			B.add_box("wood_dark", Vector3(p, DECK + 0.5, z), Vector3(0.14, 1.0, 0.14))
			p += 2.0
		Kit.add_box_collider(body, Vector3(mid, DECK + 0.55, z), Vector3(blen + 2.0, 1.1, 0.16))

# ------------------------------------------------------------------ shops on the bridge
func _e(w: float, name: String, kind: String, bg: Color, fg: Color, extra := "", floors := 1, facade := "") -> Dictionary:
	var d := {"w": w, "name": name, "kind": kind, "style": "machiya", "bg": bg, "fg": fg, "extra": extra, "floors": floors}
	if facade != "": d["facade"] = facade
	return d

func _shops() -> void:
	var s0 := sb0 + 0.6
	var s1 := mid - 3.2
	var s2 := mid + 3.2
	var s3 := sb1 - 0.6
	var wa := (s1 - s0) / 4.0
	var wb := (s3 - s2) / 4.0
	var cream := Color(0.93, 0.9, 0.82)
	var ink := Color(0.12, 0.1, 0.08)
	var indigo := Color(0.16, 0.2, 0.34)
	var west_a := [
		_e(wa, "団子 川音", "noren", indigo, Color(0.95, 0.93, 0.88), "", 2),
		_e(wa, "土産 朝霧堂", "open", cream, ink, "", 1, "wood_weathered"),
		_e(wa, "御守 清水屋", "glass", Color(0.9, 0.86, 0.76), ink, "", 2, "plaster_white"),
		_e(wa, "喫茶 らんかん", "glass", Color(0.36, 0.22, 0.14), Color(0.96, 0.9, 0.78), "plants", 1, "wood_dark"),
	]
	var west_b := [
		_e(wb, "こま屋 玩具", "open", Color(0.88, 0.3, 0.2), Color(1, 0.96, 0.9), "", 1, "wood_weathered"),
		_e(wb, "和紙 灯屋", "noren", Color(0.85, 0.78, 0.6), ink, "", 2, "plaster_cream"),
		_e(wb, "焼餅 はしもと", "noren", Color(0.6, 0.16, 0.12), Color(1, 0.95, 0.88), "red", 1, "wood_dark"),
		_e(wb, "", "shutter", cream, ink, "", 1, "wood_weathered"),
	]
	var east_a := [
		_e(wa, "豆腐 白川", "open", Color(0.95, 0.95, 0.92), indigo, "", 1, "plaster_white"),
		_e(wa, "骨董 古橋堂", "glass", Color(0.3, 0.26, 0.2), Color(0.92, 0.86, 0.7), "", 2, "wood_dark"),
		_e(wa, "茶舗 霧の香", "noren", Color(0.24, 0.36, 0.22), Color(0.95, 0.94, 0.86), "", 2, "plaster_cream"),
		_e(wa, "煎餅 かわせ", "open", cream, Color(0.5, 0.15, 0.1), "", 1, "wood_weathered"),
	]
	var east_b := [
		_e(wb, "貸本 ひとつ橋", "glass", Color(0.86, 0.84, 0.78), ink, "", 1, "plaster_white"),
		_e(wb, "酒 宮前", "noren", indigo, Color(0.95, 0.93, 0.88), "", 2, "wood_dark"),
		_e(wb, "花 さくらぎ", "open", Color(0.95, 0.9, 0.9), Color(0.55, 0.2, 0.3), "plants", 1, "plaster_cream"),
		_e(wb, "", "shutter", cream, ink, "lease", 1, "mortar_grey"),
	]
	Kit.push_frame(Transform3D(Basis.IDENTITY, Vector3(0, DECK - WY, 0)))
	var specs := [[-STREET, 1.0, west_a, s0, s1, 61], [-STREET, 1.0, west_b, s2, s3, 62], [STREET, -1.0, east_a, s0, s1, 63], [STREET, -1.0, east_b, s2, s3, 64]]
	for sp: Array in specs:
		var r := ShopRow.new(B, body, self, float(sp[0]), float(sp[1]), SHOP_D, int(sp[5]))
		r.build(float(sp[3]), float(sp[4]), sp[2])
		rows.append(r)
		glows.append_array(r.glows)
	Kit.pop_frame()

func _shop_count() -> int:
	var n := 0
	for r: ShopRow in rows: n += r.spots.size()
	return n

# ------------------------------------------------------------------ open balcony in the middle of the bridge
func _balcony() -> void:
	var w := 6.4
	for sg: float in [-1.0, 1.0]:
		var z := sg * (BW - 0.1)
		# open wooden railing (the deck-edge rail runs through); a wide cap to lean on
		B.add_box("wood_weathered", Vector3(mid, DECK + 1.07, z), Vector3(w, 0.06, 0.36))
		# side walls of the neighbouring shops are already there; a bench faces each view
		var bz := sg * (BW - 1.4)
		B.add_box("wood_weathered", Vector3(mid, DECK + 0.42, bz), Vector3(2.6, 0.08, 0.5))
		for bx: float in [-1.1, 1.1]:
			B.add_box("stone_wall", Vector3(mid + bx, DECK + 0.19, bz), Vector3(0.3, 0.38, 0.42))
		Kit.add_box_collider(body, Vector3(mid, DECK + 0.23, bz), Vector3(2.6, 0.46, 0.5))
	# deck boards continue across the balcony
	B.add_box("wood_weathered", Vector3(mid, DECK - 0.025, 0), Vector3(w, 0.06, BW * 2.0 - 0.4))
	# a small stone 道標 (way-post)
	var p := Vector3(mid + 2.6, DECK, -STREET + 0.3)
	B.add_box("concrete_old", p + Vector3(0, 0.55, 0), Vector3(0.26, 1.1, 0.26))
	Kit.add_box_collider(body, p + Vector3(0, 0.55, 0), Vector3(0.26, 1.1, 0.26))
	lbl("右 朝霧神社\n左 あさぎり駅", p + Vector3(0, 0.62, 0.135), 0.0, 0.0016, Color(0.2, 0.19, 0.17))
	# overhead lamp strings at night
	for k in range(-1, 2):
		_lamp(Vector3(mid + k * 2.6, DECK + 3.1, 0), 7.0, Color(1.0, 0.78, 0.5), 0.9)

# ------------------------------------------------------------------ stone lanterns (石灯籠) and night lamps
func _lanterns() -> void:
	var glow := Mats.emissive(Color(1.0, 0.8, 0.5), 1.4)
	var stone := Mats.solid_color(STONE, 0.95)
	var s := 14.0
	while s < L - 4.0:
		if s > sb0 - (DECK - 0.6) * RAMP - 2.0 and s < sb1 + (DECK - 0.6) * RAMP + 2.0:
			s += 9.0
			continue
		for sg: float in [-1.0, 1.0]:
			var c := sg * (HW + 0.9)
			var y := yat(s) - 0.15
			var b := Vector3(s, y, c)
			B.add_box_mat("toro", stone, b + Vector3(0, 0.12, 0), Vector3(0.7, 0.24, 0.7))
			B.add_cylinder_mat("toro", stone, b + Vector3(0, 0.24, 0), b + Vector3(0, 1.05, 0), 0.14, 0.12, 8, false)
			B.add_box_mat("toro", stone, b + Vector3(0, 1.12, 0), Vector3(0.56, 0.14, 0.56))
			B.add_box_mat("toro_l", glow, b + Vector3(0, 1.38, 0), Vector3(0.34, 0.38, 0.34))
			B.add_box_mat("toro", stone, b + Vector3(0, 1.38, 0), Vector3(0.44, 0.38, 0.12))
			B.add_cylinder_mat("toro", stone, b + Vector3(0, 1.57, 0), b + Vector3(0, 1.85, 0), 0.46, 0.06, 6, true)
			Kit.add_box_collider(body, b + Vector3(0, 0.9, 0), Vector3(0.6, 1.8, 0.6))
		s += 9.0
	# lamps for night along the bridge walkway
	var p := sb0 + 4.0
	while p < sb1 - 2.0:
		if absf(p - mid) > 4.0:
			_lamp(Vector3(p, DECK + 3.0, 0), 8.0, Color(1.0, 0.76, 0.48), 0.8)
		p += 8.0
	for sa: float in [sb0 - 8.0, sb1 + 8.0, 20.0, L - 12.0]:
		_lamp(Vector3(sa, yat(sa) + 2.6, 0), 10.0, Color(1.0, 0.82, 0.58), 0.6)

func _lamp(p: Vector3, r: float, c: Color, e: float) -> void:
	var l := OmniLight3D.new()
	l.transform = Kit.frame * Transform3D(Basis.IDENTITY, p)
	l.omni_range = r
	l.light_color = c
	l.light_energy = e
	l.shadow_enabled = false
	add_child(l)
	lamps.append(l)

# ------------------------------------------------------------------ torii
func _torii(s: float, painted: bool) -> void:
	var y := yat(s) - 0.1
	var span := 5.6 if painted else 6.4
	var h := 5.4 if painted else 5.8
	var mat := Mats.solid_color(VERMILION, 0.7) if painted else Mats.solid_color(STONE, 0.95)
	var key := "torii_r" if painted else "torii_s"
	var black := Mats.solid_color(Color(0.08, 0.08, 0.08), 0.6)
	for sg: float in [-1.0, 1.0]:
		var b := Vector3(s, y, sg * span * 0.5)
		B.add_cylinder_mat(key, mat, b, b + Vector3(0, h, 0), 0.3, 0.26, 14, false)
		if painted:
			B.add_cylinder_mat("torii_k", black, b, b + Vector3(0, 0.5, 0), 0.34, 0.34, 14, false)
		B.add_box_mat(key, mat if painted else Mats.solid_color(STONE.darkened(0.1), 0.95), b + Vector3(0, 0.15, 0), Vector3(0.9, 0.3, 0.9))
		Kit.add_box_collider(body, b + Vector3(0, h * 0.5, 0), Vector3(0.6, h, 0.6))
	# 貫 (tie beam) through the pillars
	B.add_box_mat(key, mat, Vector3(s, y + h - 1.25, 0), Vector3(0.24, 0.36, span + 1.0))
	# 島木 + 笠木, ends lifted a little
	B.add_box_mat(key, mat, Vector3(s, y + h - 0.12, 0), Vector3(0.34, 0.3, span + 1.6))
	var top := black if painted else mat
	B.add_box_mat("torii_k" if painted else key, top, Vector3(s, y + h + 0.17, 0), Vector3(0.44, 0.28, span + 1.4))
	for sg: float in [-1.0, 1.0]:
		var e := Basis(Vector3(1, 0, 0), -sg * 0.18)
		B.add_box_mat("torii_k" if painted else key, top, Vector3(s, y + h + 0.24, sg * (span * 0.5 + 0.95)), Vector3(0.44, 0.26, 0.9), e)
	# 額束 with the plaque
	B.add_box_mat(key, mat, Vector3(s, y + h - 0.7, 0), Vector3(0.2, 0.8, 0.3))
	B.add_box_mat("torii_k", black, Vector3(s - 0.13, y + h - 0.72, 0), Vector3(0.06, 0.74, 0.5))
	lbl("朝\n霧\n神\n社", Vector3(s - 0.17, y + h - 0.72, 0), -PI * 0.5, 0.0024, Color(0.92, 0.8, 0.45))

# ------------------------------------------------------------------ 親柱
func _name_posts() -> void:
	var names := [["宮橋", "みやはし"], ["朝霧川", "大正十二年架橋"]]
	var k := 0
	for sa: float in [sb0 - 1.6, sb1 + 1.6]:
		var y := yat(sa) - 0.1
		var out := -1.0 if sa < mid else 1.0
		for sg: float in [-1.0, 1.0]:
			var base := Vector3(sa, y, sg * (HW + 0.6))
			B.add_box("stone_wall", base + Vector3(0, 0.75, 0), Vector3(0.7, 1.5, 0.7))
			B.add_cylinder("concrete_old", base + Vector3(0, 1.5, 0), base + Vector3(0, 1.85, 0), 0.42, 0.05, 4, true)
			Kit.add_box_collider(body, base + Vector3(0, 0.9, 0), Vector3(0.7, 1.8, 0.7))
			var txt: String = names[k % 2][0 if sg < 0 else 1]
			# face people walking toward the bridge
			lbl(txt, base + Vector3(out * 0.36, 0.95, 0), PI * 0.5 * out, 0.0028 if txt.length() < 5 else 0.0017, Color(0.15, 0.14, 0.12))
		k += 1

# ------------------------------------------------------------------ houses on the north bank, facing the approach
func _houses() -> void:
	var s0 := sb1 + 18.0
	var s1 := L - 6.0
	if s1 - s0 < 12.0: return
	var pts := [W(s0, 0.0), W(s1, 0.0)]
	var mix := {"machiya": 3, "shophouse": 2, "kura": 1, "noka": 1, "showa": 1, "vacant": 1}
	var allow := func(q: Vector2) -> bool:
		if Terrain.river_d(q.x, q.y) < 23.0: return false
		if Forest.density(q.x, q.y) > 0.3: return false
		return true
	for side: float in [1.0, -1.0]:
		lots.append_array(Parcels.line(B, body, self, pts, side, HW + 1.6, 730 + int(side), mix, [], allow, 1.6))

# ------------------------------------------------------------------ anchors, interactables, night
func _markers() -> void:
	var a := Anchor.new()
	a.anchor_name = "miyabashi"
	a.position = F * Vector3(mid, DECK, 0)
	a.name = "A_miyabashi"
	add_child(a)
	var a2 := Anchor.new()
	a2.anchor_name = "ni_no_torii"
	a2.position = F * Vector3(L - 4.0, yat(L - 4.0), 0)
	a2.name = "A_ni_no_torii"
	add_child(a2)
	var ints := [
		["miyabashi_rail", "다리 난간", F * Vector3(mid, DECK + 1.0, BW - 0.3), "both"],
		["miyabashi_post", "길 안내 돌", F * Vector3(mid + 2.6, DECK + 0.8, -STREET + 0.3), "both"],
		["ichi_no_torii", "一の鳥居", F * Vector3(9.0, yat(9.0) + 1.2, 0), "both"],
	]
	for d: Array in ints:
		var it := Interactable.new()
		it.id = d[0]; it.label = d[1]; it.position = d[2]; it.era = d[3]
		it.name = "I_" + d[0]
		add_child(it)

func _on_scene(st: Dictionary) -> void:
	var h: float = st.get("hour", 15.0)
	var night: bool = h < 6.5 or h > 17.0
	for g: Node3D in glows:
		g.visible = night
	for l: OmniLight3D in lamps:
		l.visible = night
