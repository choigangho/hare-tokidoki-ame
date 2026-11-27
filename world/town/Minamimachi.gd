class_name Minamimachi
extends Node3D
## 南町 — the old blocks south of the 県道 between 南通り and the 朝霧川 levee (DESIGN_WALK §8 step 4).
## No grid: two crank lanes leave the 県道 through gaps in its south wall, 南通り's lane C carries on east and
## bends into the first of them, a shoulder-wide 抜け道 links the two, and a lane along the back of the
## 旧街道 frontage runs east to the levee. A gravel path climbs the levee to a stone landing; stairs drop to a
## concrete walkway along the water that passes under the 松里橋 deck (the 県道 underpass) and climbs back up
## on the far side. A vegetable plot with a tool shed sits on the lane by the levee.

const WY := TownPlan.WALK_Y
const BERM_Y := -0.85          # riverside walkway top
const BERM_D := 12.0           # walkway centre line, river distance
const BERM_HW := 1.0
const STAIR_Z := [112.0, 206.0]
const BRIDGE_Z := 140.0
## lanes: [half width, points (x, z)], straight legs with square cranks
const LANES := [
	[1.5, [Vector2(93.5, 149.2), Vector2(93.5, 166.0), Vector2(99.5, 166.0), Vector2(99.5, 200.0), Vector2(95.5, 200.0), Vector2(95.5, 221.0)]],
	[1.5, [Vector2(62.0, 180.0), Vector2(84.0, 180.0), Vector2(84.0, 184.0), Vector2(98.0, 184.0)]],
	[1.3, [Vector2(129.5, 149.2), Vector2(129.5, 162.0), Vector2(123.5, 162.0), Vector2(123.5, 190.0), Vector2(127.5, 190.0), Vector2(127.5, 219.5)]],
	[0.75, [Vector2(101.0, 176.0), Vector2(110.0, 176.0), Vector2(110.0, 181.0), Vector2(122.2, 181.0)]],
	[1.5, [Vector2(94.0, 221.0), Vector2(138.0, 221.0), Vector2(138.0, 215.0), Vector2(170.0, 215.0)]],
	[1.1, [Vector2(162.0, 213.5), Vector2(162.0, 192.0), Vector2(156.0, 192.0), Vector2(156.0, 166.5)]],
]
const INARI := Rect2(153.4, 160.6, 5.2, 4.6)      # 稲荷 at the dead end of the last lane
## gaps the lanes need in the 県道 south wall (Kendo.gd)
const WALL_GAPS := [[91.8, 95.2], [128.0, 131.0]]
const HATAKE := Rect2(141.0, 199.5, 17.0, 13.0)
const MIX := {"showa": 3.0, "mortar": 2.5, "prefab": 2.0, "machiya": 1.2, "nagaya": 1.0, "bunka": 1.0, "noka": 0.8, "vacant": 1.0, "kura": 0.6, "narrow3": 0.8}

var B: Kit.Batch
var body: StaticBody3D
var lots: Array = []
var lights: Array[OmniLight3D] = []
var glows: Array[MeshInstance3D] = []
var _under_p := Vector3.ZERO
var _shed_p := Vector3.ZERO
var _levee_top := Vector3.ZERO

static func reserve(occ: Array) -> void:
	for l: Array in LANES:
		var hw: float = l[0]
		var pts: Array = l[1]
		for i in pts.size() - 1:
			Lanes.reserve(occ, Nakamachi._leg(pts[i], pts[i + 1], hw), -hw - 0.5, hw + 0.5)
	for rr: Rect2 in [INARI.grow(0.8)]:
		occ.append(PackedVector2Array([rr.position, Vector2(rr.end.x, rr.position.y), rr.end, Vector2(rr.position.x, rr.end.y)]))
	var r := HATAKE.grow(0.6)
	occ.append(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]))

## west-bank point at river distance d for a given z
static func bank_x(z: float, d: float) -> float:
	var xc := 150.0
	var best := INF
	var x := 150.0
	while x < 260.0:
		var rd := Terrain.river_d(x, z)
		if rd < best:
			best = rd
			xc = x
		x += 2.0
	var lo := xc - 90.0
	var hi := xc
	for i in 32:
		var m := (lo + hi) * 0.5
		if Terrain.river_d(m, z) > d: lo = m
		else: hi = m
	return (lo + hi) * 0.5

## unit vector from the bank toward the water at z
static func to_river(z: float) -> Vector2:
	var t := Vector2(bank_x(z + 2.0, 16.0) - bank_x(z - 2.0, 16.0), 4.0).normalized()
	return Vector2(t.y, -t.x)

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	B = Kit.Batch.new()
	body = Kit.make_body(self, "paving", "MinamimachiBody")
	_lanes()
	_levee_path()
	_berm()
	_underpass()
	_hatake()
	_inari()
	_lots()
	_poles()
	_lamps()
	B.commit(self, "Minamimachi")
	_markers()
	Game.scene_changed.connect(_on_scene)
	_on_scene(Game.state)
	print("minamimachi built in %d ms: %d lots (%d types)" % [Time.get_ticks_msec() - t0, lots.size(), Parcels.mix_count(lots)])

# ------------------------------------------------------------------ lanes
func _lanes() -> void:
	var asph := Mats.solid_color(Color(0.31, 0.31, 0.3), 0.95)
	var conc := Mats.solid_color(Color(0.58, 0.57, 0.54), 0.92)
	var gutter := Mats.solid_color(Color(0.42, 0.41, 0.39), 1.0)
	for li in LANES.size():
		var l: Array = LANES[li]
		var hw: float = l[0]
		var pts: Array = l[1]
		var mat: Material = asph if hw >= 1.5 else conc
		var key := "mm_asph" if hw >= 1.5 else "mm_conc"
		for i in pts.size() - 1:
			var leg := Nakamachi._leg(pts[i], pts[i + 1], hw)
			var lift := 0.08 + 0.004 * float((i + li) % 2)
			var sy := WY - 0.015 if i == 0 and (li == 0 or li == 2) else NAN
			Lanes.ribbon(B, body, leg, -hw, hw, lift, key, mat, true, NAN, sy)
			if hw >= 1.2:
				Lanes.ribbon(B, null, leg, hw - 0.35, hw - 0.05, lift + 0.006, "mm_gutter", gutter, false, NAN, sy + 0.006 if not is_nan(sy) else NAN)

# ------------------------------------------------------------------ levee: gravel path up to the stair landings
func _landing(z: float) -> Dictionary:
	var r := to_river(z)
	var a := Vector2(bank_x(z, 21.5), z)
	var e := a + r * 4.0            # out to river distance ~17.5
	var top := -INF
	for q: Vector2 in [a, (a + e) * 0.5, e]:
		top = maxf(top, Terrain.hg(q.x, q.y))
	top += 0.12
	return {"a": a, "e": e, "r": r, "top": top}

func _levee_path() -> void:
	var gravel := Mats.solid_color(Color(0.56, 0.53, 0.47), 1.0)
	var s := _landing(STAIR_Z[1])
	var a: Vector2 = s.a
	var lane_end: Vector2 = LANES[4][1][LANES[4][1].size() - 1]
	var pts := Lanes.dense([lane_end, lane_end + Vector2(6.0, 0.0), a - (s.r as Vector2) * 1.0, a + (s.r as Vector2) * 0.6], false, 2.0)
	Lanes.ribbon(B, body, pts, -1.1, 1.1, 0.05, "mm_gravel", gravel, true, s.top - 0.02)
	_levee_top = Vector3(a.x, s.top, a.y)
	# north side: a short gravel spur off the far landing so the walk comes back up onto the levee
	var n := _landing(STAIR_Z[0])
	var na: Vector2 = n.a
	var spur := Lanes.dense([na - (n.r as Vector2) * 10.0, na + (n.r as Vector2) * 0.6], false, 2.0)
	Lanes.ribbon(B, body, spur, -1.1, 1.1, 0.05, "mm_gravel", gravel, true, n.top - 0.02)

# ------------------------------------------------------------------ riverside walkway + stairs
func _berm() -> void:
	var conc := M.concrete()
	var pts: Array = []
	var z := STAIR_Z[0] - 4.0
	while z <= STAIR_Z[1] + 4.0:
		pts.append(Vector2(bank_x(z, BERM_D), z))
		z += 3.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]; var b: Vector2 = pts[i + 1]
		var f := (b - a)
		var len := f.length() + 0.05
		f = f.normalized()
		var bas := Basis(Vector3(f.y, 0, -f.x), Vector3.UP, Vector3(f.x, 0, f.y))
		var c := (a + b) * 0.5
		var h := 2.4
		B.add_box_mat("mm_berm", conc, Vector3(c.x, BERM_Y - h * 0.5, c.y), Vector3(BERM_HW * 2.0, h, len), bas)
		Kit.add_box_collider(body, Vector3(c.x, BERM_Y - h * 0.5, c.y), Vector3(BERM_HW * 2.0, h, len), bas)
		# pipe railing on the water side
		var r := Vector2(f.y, -f.x)      # toward the river (east bank lies at +x)
		if r.x < 0.0: r = -r
		var ra := a + r * (BERM_HW - 0.1)
		var rb := b + r * (BERM_HW - 0.1)
		Kit.railing(B, Vector3(ra.x, BERM_Y, ra.y), Vector3(rb.x, BERM_Y, rb.y), 0.9, "pipe")
	# stairs from each landing down to the walkway
	for zs: float in STAIR_Z:
		var s := _landing(zs)
		var a: Vector2 = s.a; var e: Vector2 = s.e; var r: Vector2 = s.r
		var top: float = s.top
		var bas := Basis(Vector3(r.y, 0, -r.x), Vector3.UP, Vector3(r.x, 0, r.y))
		var pc := (a + e) * 0.5
		var hh := top + 1.6
		B.add_box("stone_wall", Vector3(pc.x, top - hh * 0.5, pc.y), Vector3(2.6, hh, a.distance_to(e)), bas)
		Kit.add_box_collider(body, Vector3(pc.x, top - hh * 0.5, pc.y), Vector3(2.6, hh, a.distance_to(e)), bas)
		var bot := Vector2(bank_x(zs, BERM_D + BERM_HW - 0.2), zs)
		Kit.stairs(B, body, Vector3(e.x, top, e.y), Vector3(bot.x, BERM_Y, bot.y), 1.8, "stone_wall")

# ------------------------------------------------------------------ under the 松里橋 deck
func _underpass() -> void:
	var conc := M.concrete()
	var stain := Mats.solid_color(Color(0.36, 0.36, 0.34), 0.95)
	# concrete revetment under the deck: the bank turns into a sloping wall behind the walkway
	var z0 := BRIDGE_Z - 7.5
	var z1 := BRIDGE_Z + 7.5
	var lo := Vector2(bank_x(BRIDGE_Z, BERM_D + BERM_HW), BRIDGE_Z)
	var hi := Vector2(bank_x(BRIDGE_Z, 21.0), BRIDGE_Z)
	var p0 := Vector3(lo.x, BERM_Y, lo.y)
	var p1 := Vector3(hi.x, Terrain.hg(hi.x, hi.y) + 0.1, hi.y)
	var up := (p1 - p0)
	var slope_len := up.length()
	var fwd := up.normalized()
	var side := Vector3(0, 0, 1)
	var nrm := side.cross(fwd).normalized()
	if nrm.y < 0.0: nrm = -nrm
	var bas := Basis(fwd, nrm, fwd.cross(nrm))
	var mid := (p0 + p1) * 0.5 - nrm * 0.2
	B.add_box_mat("mm_revet", conc, mid, Vector3(slope_len, 0.4, z1 - z0), bas)
	# dark water stain band along the foot and a darker strip in the deck shadow
	B.add_box_mat("mm_stain", stain, p0 + fwd * 0.6 + nrm * 0.005, Vector3(1.2, 0.01, z1 - z0 - 0.2), bas)
	# fluorescent fitting on the deck underside, lit at night
	var lp := Vector3(bank_x(BRIDGE_Z, BERM_D), 2.0, BRIDGE_Z)
	B.add_box("concrete_old", lp + Vector3(0, 0.06, 0), Vector3(0.25, 0.1, 1.3))
	var gm := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.12, 0.05, 1.2)
	gm.mesh = bm
	gm.material_override = Mats.emissive(Color(0.85, 0.95, 1.0), 2.0)
	gm.position = lp
	add_child(gm)
	glows.append(gm)
	_light(lp + Vector3(0, -0.3, 0), 10.0, Color(0.85, 0.95, 1.0), 0.9)
	_under_p = Vector3(lp.x, BERM_Y + 1.2, lp.z)
	# warning sign on a post at the south mouth of the underpass
	var sp := Vector2(bank_x(BRIDGE_Z + 10.0, BERM_D - BERM_HW + 0.3), BRIDGE_Z + 10.0)
	var sb := Vector3(sp.x, BERM_Y, sp.y)
	B.add_cylinder("metal_dark", sb, sb + Vector3(0, 2.1, 0), 0.04, 0.04, 6, false)
	B.add_box_mat("mm_sign", Mats.solid_color(Color(0.95, 0.94, 0.9), 0.6), sb + Vector3(0, 1.75, 0), Vector3(0.62, 0.8, 0.03))
	var l := Label3D.new()
	l.text = "増水時は\n通行しないで\nください\n\n朝霧町"
	l.font = Kit._sign_font()
	l.font_size = 64
	l.pixel_size = 0.0011
	l.modulate = Color(0.75, 0.1, 0.08)
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.position = sb + Vector3(0, 1.75, 0.025)
	add_child(l)
	# someone's folding stool, bucket and rod left on the walkway
	var fp := Vector2(bank_x(BRIDGE_Z - 12.0, BERM_D + 0.3), BRIDGE_Z - 12.0)
	var fb := Vector3(fp.x, BERM_Y, fp.y)
	B.add_box_mat("mm_stool", Mats.solid_color(Color(0.2, 0.35, 0.25), 0.8), fb + Vector3(0, 0.38, 0), Vector3(0.4, 0.05, 0.4))
	for dx: float in [-0.17, 0.17]:
		B.add_box("metal_dark", fb + Vector3(dx, 0.18, 0), Vector3(0.03, 0.36, 0.36))
	B.add_cylinder_mat("mm_bucket", Mats.solid_color(Color(0.75, 0.55, 0.2), 0.7), fb + Vector3(-0.1, 0, 0.55), fb + Vector3(-0.1, 0.3, 0.55), 0.15, 0.17, 10, true)
	B.add_cylinder("metal_dark", fb + Vector3(0.15, 0.5, -0.1), fb + Vector3(2.4, 2.1, -0.6), 0.012, 0.006, 4, false)

# ------------------------------------------------------------------ vegetable plot
func _hatake() -> void:
	var soil := Mats.solid_color(Color(0.33, 0.24, 0.17), 1.0)
	var leaf := Mats.solid_color(Color(0.3, 0.48, 0.2), 0.9)
	var r := HATAKE
	var g := -INF
	for q: Vector2 in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
		g = maxf(g, Terrain.hg(q.x, q.y))
	var y := g + 0.06
	B.add_box_mat("mm_soil", soil, Vector3(r.get_center().x, y - 0.3, r.get_center().y), Vector3(r.size.x, 0.6, r.size.y))
	Kit.add_box_collider(body, Vector3(r.get_center().x, y - 0.3, r.get_center().y), Vector3(r.size.x, 0.6, r.size.y))
	var z := r.position.y + 1.0
	var k := 0
	while z < r.end.y - 3.6:
		B.add_box_mat("mm_soil", soil, Vector3(r.get_center().x + 1.5, y + 0.1, z), Vector3(r.size.x - 4.0, 0.2, 0.55))
		if k % 3 != 2:
			var x := r.position.x + 2.0
			while x < r.end.x - 1.2:
				B.add_box_mat("mm_leaf", leaf, Vector3(x, y + 0.32, z), Vector3(0.45, 0.28 + 0.12 * float(k % 2), 0.45))
				x += 0.75
		z += 1.2
		k += 1
	# tool shed (corrugated) and a blue water tank by the lane
	var sp := Vector3(r.position.x + 1.4, y, r.end.y - 1.6)
	B.add_box_mat("mm_tin", Mats.solid_color(Color(0.36, 0.5, 0.62), 0.55, 0.3), sp + Vector3(0, 1.0, 0), Vector3(2.0, 2.0, 2.4))
	Kit.add_box_collider(body, sp + Vector3(0, 1.0, 0), Vector3(2.0, 2.0, 2.4))
	B.add_box("concrete_old", sp + Vector3(0, 2.08, 0), Vector3(2.3, 0.08, 2.7))
	var tp := sp + Vector3(2.0, 0, 0.6)
	B.add_cylinder_mat("mm_tank", Mats.solid_color(Color(0.2, 0.38, 0.65), 0.6), tp, tp + Vector3(0, 0.9, 0), 0.45, 0.45, 12, true)
	_shed_p = sp + Vector3(0, 1.0, 1.4)

# ------------------------------------------------------------------ 稲荷 at the dead end
func _inari() -> void:
	var red := Mats.solid_color(Color(0.78, 0.18, 0.1), 0.75)
	var stone := Mats.solid_color(Color(0.6, 0.59, 0.56), 0.95)
	var wood := Mats.solid_color(Color(0.42, 0.3, 0.2), 0.85)
	var cx := INARI.get_center().x
	var g := Terrain.hg(cx, INARI.get_center().y)
	var y := g + 0.08
	# gravel forecourt, two small red torii in a row, stone kitsune pair, the hokora on a stone plinth
	B.add_box_mat("mm_gravel2", Mats.solid_color(Color(0.62, 0.6, 0.55), 1.0), Vector3(cx, y - 0.1, INARI.get_center().y), Vector3(INARI.size.x, 0.2, INARI.size.y))
	for tz: float in [INARI.end.y - 0.4, INARI.end.y - 1.5]:
		for sx: float in [-0.75, 0.75]:
			B.add_cylinder_mat("mm_red", red, Vector3(cx + sx, y, tz), Vector3(cx + sx, y + 2.0, tz), 0.07, 0.07, 8, false)
		B.add_box_mat("mm_red", red, Vector3(cx, y + 1.75, tz), Vector3(1.7, 0.09, 0.1))
		B.add_box_mat("mm_black", Mats.solid_color(Color(0.1, 0.1, 0.1), 0.8), Vector3(cx, y + 2.04, tz), Vector3(2.1, 0.1, 0.16))
		B.add_box_mat("mm_red", red, Vector3(cx, y + 1.96, tz), Vector3(1.95, 0.08, 0.12))
	for sx: float in [-1.4, 1.4]:
		var kp := Vector3(cx + sx, y, INARI.position.y + 1.9)
		B.add_box_mat("mm_stone", stone, kp + Vector3(0, 0.25, 0), Vector3(0.45, 0.5, 0.45))
		B.add_box_mat("mm_stone", stone, kp + Vector3(0, 0.72, 0), Vector3(0.24, 0.45, 0.3))
		B.add_box_mat("mm_red", red, kp + Vector3(0, 0.62, 0.14), Vector3(0.22, 0.12, 0.03))
	var hp := Vector3(cx, y, INARI.position.y + 0.9)
	B.add_box_mat("mm_stone", stone, hp + Vector3(0, 0.35, 0), Vector3(1.4, 0.7, 1.1))
	B.add_box_mat("mm_wood", wood, hp + Vector3(0, 1.15, 0), Vector3(0.9, 0.9, 0.75))
	Kit.gable_roof(B, hp.x - 0.65, hp.z - 0.55, hp.x + 0.65, hp.z + 0.6, hp.y + 1.6, 30.0, 0.12, "tile_roof_grey", "z", "plaster_white")
	Kit.add_box_collider(body, hp + Vector3(0, 0.9, 0), Vector3(1.4, 1.8, 1.1))
	# a hedge on three sides
	var hedge := Mats.solid_color(Color(0.22, 0.36, 0.18), 0.95)
	B.add_box_mat("mm_hedge", hedge, Vector3(cx, y + 0.5, INARI.position.y - 0.2), Vector3(INARI.size.x, 1.0, 0.5))
	for sx: float in [-1.0, 1.0]:
		var hx := cx + sx * (INARI.size.x * 0.5 + 0.0)
		B.add_box_mat("mm_hedge", hedge, Vector3(hx, y + 0.5, INARI.get_center().y), Vector3(0.5, 1.0, INARI.size.y))
		Kit.add_box_collider(body, Vector3(hx, y + 0.5, INARI.get_center().y), Vector3(0.5, 1.0, INARI.size.y))
	_inari_p = hp + Vector3(0, 1.0, 0.8)

var _inari_p := Vector3.ZERO

# ------------------------------------------------------------------ lots
func _allow(q: Vector2) -> bool:
	if q.x < 73.5 or q.y < 151.2 or q.y > 234.0 or q.x > 190.0: return false
	if Terrain.river_d(q.x, q.y) < 33.5: return false
	return TownPlan.dist_polyline(TownPlan.KYUKAIDO, q.x, q.y) > 23.5

func _lots() -> void:
	var al := Callable(self, "_allow")
	var k := 0
	for l: Array in LANES:
		var hw: float = l[0]
		var pts: Array = l[1]
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			if a.distance_to(b) < 7.0: continue
			for pass_i in 2:
				for side: float in [1.0, -1.0]:
					lots.append_array(Parcels.line(B, body, self, [a, b], side, hw + 1.5, 7700 + k, MIX, [], al, 1.5, Parcels.shared))
					k += 1
	var got := Parcels.infill(B, body, self, LANES, al, Rect2(74.0, 151.0, 100.0, 82.0), MIX, 7950, 1400)
	lots.append_array(got)
	print("minamimachi infill %d" % got.size())

# ------------------------------------------------------------------ poles, lamps
func _poles() -> void:
	var prev: Array[Vector3] = []
	var spots := [Vector2(95.35, 154.0), Vector2(95.35, 163.0), Vector2(101.35, 174.0), Vector2(101.35, 193.0), Vector2(97.35, 210.0), Vector2(110.0, 222.85), Vector2(124.0, 222.85)]
	var k := 0
	for q: Vector2 in spots:
		var pp := Vector3(q.x, Terrain.hg(q.x, q.y), q.y)
		var yaw := PI * 0.5 if k < 5 else 0.0
		Kit.utility_pole(B, pp, 9.0, k == 3, yaw, body)
		var an := Kit.pole_wire_anchors(pp, 9.0, yaw)
		if not prev.is_empty():
			for i in an.size():
				Kit.wire_to_batch(B, prev[i], an[i], 0.5 if i < 5 else 0.75, 0.014 if i < 5 else 0.02, 12)
		prev = an
		k += 1

func _lamps() -> void:
	for d: Array in [[Vector2(91.8, 158.0), Vector3(1, 0, 0)], [Vector2(101.2, 188.0), Vector3(-1, 0, 0)], [Vector2(121.6, 176.0), Vector3(1, 0, 0)], [Vector2(150.0, 216.7), Vector3(0, 0, -1)]]:
		var q: Vector2 = d[0]
		Kit.street_lamp(self, Vector3(q.x, Terrain.hg(q.x, q.y) + 0.05, q.y), 4.2, d[1])

func _light(p: Vector3, r: float, c: Color, e: float) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.omni_range = r
	l.light_color = c
	l.light_energy = e
	l.shadow_enabled = false
	add_child(l)
	lights.append(l)

func _on_scene(st: Dictionary) -> void:
	var h: float = st.get("hour", 15.0)
	var night: bool = h < 6.5 or h > 17.0
	for g: MeshInstance3D in glows: g.visible = night
	for l: OmniLight3D in lights: l.visible = night

# ------------------------------------------------------------------ markers
func _markers() -> void:
	var an := Anchor.new()
	an.anchor_name = "minamimachi"
	an.position = Vector3(99.5, Terrain.hg(99.5, 184.0) + 0.1, 184.0)
	an.name = "A_minamimachi"
	add_child(an)
	var ints := [
		["matsusato_underpass", "다리 밑 둔치 길", _under_p, "both"],
		["minamimachi_hatake", "텃밭 창고", _shed_p, "both"],
		["minamimachi_inari", "골목 끝 稲荷", _inari_p, "both"],
	]
	for d: Array in ints:
		var it := Interactable.new()
		it.id = d[0]; it.label = d[1]; it.position = d[2]; it.era = d[3]
		it.name = "I_" + d[0]
		add_child(it)
