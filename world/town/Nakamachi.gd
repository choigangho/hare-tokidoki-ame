class_name Nakamachi
extends Node3D
## 中町 — the triangle block cut off by the 県道 diagonal, between 裏通り and the 朝霧停車場線 (DESIGN_WALK §8 step 4:
## 南町-style bent lanes). No through street: a crank lane comes in from the diagonal's sidewalk and dead-ends at a
## 地蔵 by the 裏通り backs; a bent lane climbs up from the 県道 corner past the filling station; a shoulder-wide
## 抜け道 links the two, and a short lane off the bent one dead-ends in a cul-de-sac. The 銭湯 霞湯 sits at the
## crank and its chimney is the quarter's landmark, visible over the roofs from the station front and the 県道.

const WY := TownPlan.WALK_Y
## lanes: [half width, points (x, z)], legs are straight; corners are square cranks
const LANES := [
	[1.6, [Vector2(128.6, 56.0), Vector2(112.0, 56.0), Vector2(112.0, 62.0), Vector2(94.0, 62.0), Vector2(94.0, 50.0), Vector2(68.0, 50.0)]],
	[1.5, [Vector2(94.2, 121.5), Vector2(94.2, 106.0), Vector2(86.5, 98.0), Vector2(86.5, 72.0), Vector2(94.0, 66.0), Vector2(94.0, 63.6)]],
	[0.75, [Vector2(85.0, 84.0), Vector2(78.0, 84.0), Vector2(78.0, 66.0), Vector2(81.0, 61.0), Vector2(81.0, 51.6)]],
	[1.2, [Vector2(85.0, 90.0), Vector2(76.0, 90.0), Vector2(76.0, 94.0), Vector2(69.0, 94.0)]],
	[1.2, [Vector2(119.0, 54.4), Vector2(119.0, 40.0), Vector2(102.0, 40.0), Vector2(102.0, 32.0)]],
]
const BATH := Rect2(96.5, 65.6, 13.0, 12.0)      # 霞湯 main hall (x, z, w, d), entrance on the north side
const CHIMNEY := Vector2(107.6, 76.0)
const CHIMNEY_H := 23.0
const MIX := {"showa": 3.0, "mortar": 2.5, "bunka": 1.5, "narrow3": 1.5, "prefab": 1.5, "machiya": 1.0, "nagaya": 0.8, "vacant": 0.8, "kura": 0.5, "shophouse": 0.6}

var B: Kit.Batch
var body: StaticBody3D
var lots: Array = []
var lights: Array[OmniLight3D] = []
var glows: Array[MeshInstance3D] = []

## claim the lanes and the bathhouse before anyone else cuts lots here
static func reserve(occ: Array) -> void:
	for l: Array in LANES:
		var hw: float = l[0]
		var pts: Array = l[1]
		for i in pts.size() - 1:
			Lanes.reserve(occ, _leg(pts[i], pts[i + 1], hw), -hw - 0.5, hw + 0.5)
	var r := BATH.grow(1.0)
	r = r.grow_individual(0, 1.8, 0, 0)
	occ.append(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]))

## a straight leg, lengthened by the half width at both ends so cranks meet in square corners
static func _leg(a: Vector2, b: Vector2, hw: float) -> Array:
	var d := (b - a).normalized()
	return Lanes.dense([a - d * hw, b + d * hw], false, 3.0)

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	B = Kit.Batch.new()
	body = Kit.make_body(self, "paving", "NakamachiBody")
	_lanes()
	_bath()
	_jizo()
	_lots()
	_infill()
	_poles()
	_lamps()
	B.commit(self, "Nakamachi")
	_markers()
	Game.scene_changed.connect(_on_scene)
	_on_scene(Game.state)
	print("nakamachi built in %d ms: %d lots (%d types), %d lanes" % [Time.get_ticks_msec() - t0, lots.size(), Parcels.mix_count(lots), LANES.size()])

# ------------------------------------------------------------------ lanes
func _lanes() -> void:
	var asph := Mats.solid_color(Color(0.3, 0.3, 0.3), 0.95)
	var conc := Mats.solid_color(Color(0.58, 0.57, 0.54), 0.92)
	var gutter := Mats.solid_color(Color(0.42, 0.41, 0.39), 1.0)
	for li in LANES.size():
		var l: Array = LANES[li]
		var hw: float = l[0]
		var pts: Array = l[1]
		var mat: Material = asph if hw >= 1.5 else conc
		var key := "nk_asph" if hw >= 1.5 else "nk_conc"
		for i in pts.size() - 1:
			var leg := _leg(pts[i], pts[i + 1], hw)
			var lift := 0.08 + 0.004 * float((i + li) % 2)
			# the two street ends ramp onto the sidewalk they leave from
			var sy := WY - 0.015 if i == 0 and li < 2 else NAN
			Lanes.ribbon(B, body, leg, -hw, hw, lift, key, mat, true, NAN, sy)
			# concrete gutter cover strip along one side of the wider lanes
			if hw >= 1.2:
				Lanes.ribbon(B, null, leg, hw - 0.35, hw - 0.05, lift + 0.006, "nk_gutter", gutter, false, NAN, sy + 0.006 if not is_nan(sy) else NAN)

# ------------------------------------------------------------------ 霞湯
func _bath() -> void:
	var x0 := BATH.position.x; var z0 := BATH.position.y
	var x1 := BATH.end.x; var z1 := BATH.end.y
	var g := -INF
	for q: Vector2 in [BATH.position, BATH.end, Vector2(x0, z1), Vector2(x1, z0)]:
		g = maxf(g, Terrain.hg(q.x, q.y))
	var y0 := g + 0.25
	var wall_h := 5.2
	var plaster := Mats.solid_color(Color(0.9, 0.88, 0.82), 0.9)
	var wood := Mats.solid_color(Color(0.3, 0.2, 0.13), 0.85)
	var tile := Mats.solid_color(Color(0.44, 0.42, 0.38), 0.95)
	# base, body, timber skirting
	B.add_box("concrete_old", Vector3((x0 + x1) * 0.5, y0 - 0.3, (z0 + z1) * 0.5), Vector3(x1 - x0 + 0.3, 0.7, z1 - z0 + 0.3))
	B.add_box_mat("nk_plaster", plaster, Vector3((x0 + x1) * 0.5, y0 + wall_h * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, wall_h, z1 - z0))
	B.add_box_mat("nk_wood", wood, Vector3((x0 + x1) * 0.5, y0 + 0.6, (z0 + z1) * 0.5), Vector3(x1 - x0 + 0.06, 1.2, z1 - z0 + 0.06))
	Kit.add_box_collider(body, Vector3((x0 + x1) * 0.5, y0 + wall_h * 0.5 - 0.3, (z0 + z1) * 0.5), Vector3(x1 - x0, wall_h + 0.6, z1 - z0))
	# high clerestory windows (steam) on the long sides, lit at night
	var glow := Mats.emissive(Color(1.0, 0.86, 0.6), 1.6)
	var dark := Mats.solid_color(Color(0.22, 0.24, 0.26), 0.3, 0.2)
	for zz: float in [z0 - 0.03, z1 + 0.03]:
		var x := x0 + 1.2
		while x < x1 - 1.6:
			B.add_box_mat("nk_win", dark, Vector3(x + 0.7, y0 + 3.9, zz), Vector3(1.3, 0.8, 0.05))
			x += 2.1
	Kit.gable_roof(B, x0, z0, x1, z1, y0 + wall_h, 26.0, 0.7, "tile_roof_grey", "x", "plaster_white")
	# 越屋根 vent ridge on top
	var ridge_y := y0 + wall_h + (z1 - z0) * 0.5 * tan(deg_to_rad(26.0))
	B.add_box_mat("nk_plaster", plaster, Vector3((x0 + x1) * 0.5, ridge_y + 0.35, (z0 + z1) * 0.5), Vector3(5.0, 0.9, 1.6))
	Kit.gable_roof(B, (x0 + x1) * 0.5 - 2.8, (z0 + z1) * 0.5 - 1.1, (x0 + x1) * 0.5 + 2.8, (z0 + z1) * 0.5 + 1.1, ridge_y + 0.8, 26.0, 0.3, "tile_roof_grey", "x", "plaster_white")
	# entrance porch (gable to the lane), noren, name board
	var px := x0 + 4.0
	var pz0 := z0 - 1.8
	B.add_box_mat("nk_wood", wood, Vector3(px, y0 + 1.5, z0 - 0.04), Vector3(3.2, 3.0, 0.08))
	for sx: float in [-1.5, 1.5]:
		B.add_box_mat("nk_wood", wood, Vector3(px + sx, y0 + 1.6, pz0 + 0.15), Vector3(0.18, 3.2, 0.18))
	B.add_box("concrete_old", Vector3(px, y0 - 0.12, (pz0 + z0) * 0.5), Vector3(3.4, 0.24, z0 - pz0))
	Kit.add_box_collider(body, Vector3(px, y0 - 0.12, (pz0 + z0) * 0.5), Vector3(3.4, 0.24, z0 - pz0))
	Kit.gable_roof(B, px - 1.9, pz0 - 0.2, px + 1.9, z0 + 0.4, y0 + 3.2, 34.0, 0.25, "tile_roof_grey", "z", "plaster_white")
	Kit.noren(B, Vector3(px, y0 + 2.65, z0 - 0.12), 2.4, 0.9, Vector3(0, 0, -1), "cloth_noren_blue", 3)
	_label("ゆ", Vector3(px, y0 + 2.25, z0 - 0.2), PI, 0.006, Color(0.97, 0.96, 0.92), 96)
	B.add_box_mat("nk_wood", wood, Vector3(px, y0 + 3.75, pz0 - 0.18), Vector3(2.0, 0.6, 0.08))
	_label("霞 湯", Vector3(px, y0 + 3.75, pz0 - 0.23), PI, 0.0055, Color(0.95, 0.9, 0.75), 96)
	# boiler shed + chimney
	B.add_box("mortar_grey", Vector3(CHIMNEY.x - 0.6, y0 + 1.4, z1 + 1.4), Vector3(4.0, 2.8, 2.8))
	Kit.add_box_collider(body, Vector3(CHIMNEY.x - 0.6, y0 + 1.4, z1 + 1.4), Vector3(4.0, 2.8, 2.8))
	var cb := Vector3(CHIMNEY.x, y0, CHIMNEY.y + 2.6)
	var chim := Mats.solid_color(Color(0.62, 0.6, 0.57), 0.95)
	var band := Mats.solid_color(Color(0.18, 0.17, 0.17), 0.9)
	B.add_cylinder_mat("nk_chim", chim, cb, cb + Vector3(0, CHIMNEY_H, 0), 1.0, 0.6, 12, true)
	B.add_cylinder_mat("nk_band", band, cb + Vector3(0, CHIMNEY_H - 1.2, 0), cb + Vector3(0, CHIMNEY_H + 0.05, 0), 0.67, 0.62, 12, true)
	Kit.add_box_collider(body, cb + Vector3(0, 2.0, 0), Vector3(1.8, 4.0, 1.8))
	for k in 2:
		var face := [Vector3(0, 0, -1), Vector3(-1, 0, 0)][k] as Vector3
		var yaw := PI if k == 0 else -PI * 0.5
		var r := lerpf(1.0, 0.6, 0.62) + 0.02
		_label("霞\n湯", cb + Vector3(0, CHIMNEY_H * 0.62, 0) + face * r, yaw, 0.012, Color(0.15, 0.13, 0.12), 96)
	# night: warm windows + porch light
	for zz: float in [z0 - 0.06, z1 + 0.06]:
		var gm := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(x1 - x0 - 2.6, 0.75, 0.02)
		gm.mesh = bm
		gm.material_override = glow
		gm.position = Vector3((x0 + x1) * 0.5, y0 + 3.9, zz)
		add_child(gm)
		glows.append(gm)
	_light(Vector3(px, y0 + 2.9, pz0 - 0.4), 9.0, Color(1.0, 0.8, 0.55), 1.0)
	_bath_door = Vector3(px, y0 + 1.2, pz0)

var _bath_door := Vector3.ZERO

func _label(text: String, p: Vector3, yaw: float, px: float, col: Color, fs := 64) -> void:
	var lab := Label3D.new()
	lab.text = text
	lab.font = Kit._sign_font()
	lab.font_size = fs
	lab.pixel_size = px
	lab.modulate = col
	lab.outline_size = 0
	lab.transform = Transform3D(Basis(Vector3.UP, yaw), p)
	add_child(lab)

func _light(p: Vector3, r: float, c: Color, e: float) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.omni_range = r
	l.light_color = c
	l.light_energy = e
	l.shadow_enabled = false
	add_child(l)
	lights.append(l)

# ------------------------------------------------------------------ 地蔵 at the dead end of the crank lane
func _jizo() -> void:
	var a: Array = LANES[0][1]
	var end: Vector2 = a[a.size() - 1]
	var p := Vector3(end.x - 2.4, Terrain.hg(end.x - 2.4, end.y), end.y)
	var stone := Mats.solid_color(Color(0.6, 0.59, 0.56), 0.95)
	var red := Mats.solid_color(Color(0.75, 0.14, 0.1), 0.8)
	var wood := Mats.solid_color(Color(0.32, 0.22, 0.14), 0.85)
	B.add_box_mat("nk_stone", stone, p + Vector3(0, 0.2, 0), Vector3(1.4, 0.4, 1.2))
	# small hut
	for sx: float in [-0.65, 0.65]:
		for sz: float in [-0.5, 0.5]:
			B.add_box_mat("nk_wood", wood, p + Vector3(sx, 1.1, sz), Vector3(0.08, 1.4, 0.08))
	Kit.gable_roof(B, p.x - 0.85, p.z - 0.7, p.x + 0.85, p.z + 0.7, p.y + 1.8, 30.0, 0.15, "tile_roof_grey", "x", "plaster_white")
	B.add_cylinder_mat("nk_stone", stone, p + Vector3(0, 0.4, 0), p + Vector3(0, 1.0, 0), 0.2, 0.17, 10, true)
	B.add_cylinder_mat("nk_stone", stone, p + Vector3(0, 1.0, 0), p + Vector3(0, 1.22, 0), 0.13, 0.12, 10, true)
	B.add_box_mat("nk_red", red, p + Vector3(0.21, 0.86, 0), Vector3(0.05, 0.22, 0.3))
	B.add_box_mat("nk_stone", stone, p + Vector3(0.45, 0.48, 0.3), Vector3(0.18, 0.16, 0.18))
	Kit.add_box_collider(body, p + Vector3(0, 0.9, 0), Vector3(1.5, 1.8, 1.3))
	_jizo_pos = p + Vector3(0.6, 1.0, 0)

var _jizo_pos := Vector3.ZERO

# ------------------------------------------------------------------ lots
func _allow(q: Vector2) -> bool:
	if q.x < 65.0 or q.y < 27.5 or q.y > 108.5: return false
	return TownPlan.dist_polyline(Teishaba.LINE, q.x, q.y) > Teishaba.HALF + Teishaba.SW + 0.8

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
			# three passes: later passes fill the gaps the first one left
			for pass_i in 3:
				for side: float in [1.0, -1.0]:
					lots.append_array(Parcels.line(B, body, self, [a, b], side, hw + 1.5, 6600 + k, MIX, [], al, 1.5, Parcels.shared))
					k += 1

## back-lot houses: 密集 infill behind the frontage, each turned to face its nearest lane
func _infill() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6900
	var n := 0
	var why := {}
	for attempt in 1600:
		var q := Vector2(rng.randf_range(66.0, 128.0), rng.randf_range(28.0, 108.0))
		if not _allow(q):
			why["q"] = why.get("q", 0) + 1
			continue
		# nearest lane leg
		var best := INF
		var cp := Vector2.ZERO
		for l: Array in LANES:
			var pts: Array = l[1]
			for i in pts.size() - 1:
				var a: Vector2 = pts[i]
				var ab: Vector2 = pts[i + 1] - a
				var t := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
				var dd := q.distance_to(a + ab * t)
				if dd < best:
					best = dd
					cp = a + ab * t
		if best > 22.0:
			why["far"] = why.get("far", 0) + 1
			continue
		var f := cp - q
		f = Vector2(signf(f.x), 0.0) if absf(f.x) > absf(f.y) else Vector2(0.0, signf(f.y))
		var tname := Parcels._pick(rng, MIX)
		var L: Array = HouseKit.LOT[tname]
		var k := rng.randf_range(0.7, 0.9)
		var w := rng.randf_range(L[0], L[1]) * k
		var d := rng.randf_range(L[2], L[3]) * k
		var dir := Vector2(-f.y, f.x)
		var origin := q - dir * (w * 0.5) + f * (d * 0.5)
		var corners := [origin, origin + dir * w, origin + dir * w - f * d, origin - f * d]
		var ok := true
		var lo := INF; var hi := -INF
		for c: Vector2 in corners + [q]:
			if not _allow(c):
				ok = false
				break
			var h := Terrain.hg(c.x, c.y)
			lo = minf(lo, h); hi = maxf(hi, h)
		if not ok or hi - lo > 1.5:
			why["c"] = why.get("c", 0) + 1
			continue
		# test with a 0.8 m margin so back-lot houses keep a gap to their neighbours
		var m := 0.6
		var test := PackedVector2Array([origin - dir * m + f * m, origin + dir * (w + m) + f * m, origin + dir * (w + m) - f * (d + m), origin - dir * m - f * (d + m)])
		if Parcels.overlaps(test, Parcels.shared):
			why["ov"] = why.get("ov", 0) + 1
			continue
		Parcels.shared.append(PackedVector2Array(corners))
		var base := hi + 0.12
		Parcels._plinth(B, body, origin, dir, w, d, lo - 0.4, base)
		var res := HouseKit.build(B, body, self, tname, Vector3(origin.x, base, origin.y), Vector3(dir.x, 0, dir.y), w, d, rng.randi())
		res["centre"] = Vector3(q.x, base, q.y)
		lots.append(res)
		n += 1
	print("nakamachi infill %d %s" % [n, str(why)])

# ------------------------------------------------------------------ poles, lamps
func _poles() -> void:
	var prev: Array[Vector3] = []
	var spots := [Vector2(96.0, 116.0), Vector2(96.0, 107.0), Vector2(88.3, 92.0), Vector2(88.3, 78.0), Vector2(97.0, 60.15), Vector2(108.0, 60.15)]
	var k := 0
	for q: Vector2 in spots:
		var pp := Vector3(q.x, Terrain.hg(q.x, q.y), q.y)
		var yaw := PI * 0.5
		Kit.utility_pole(B, pp, 9.0, k == 2, yaw, body)
		var an := Kit.pole_wire_anchors(pp, 9.0, yaw)
		if not prev.is_empty():
			for i in an.size():
				Kit.wire_to_batch(B, prev[i], an[i], 0.5 if i < 5 else 0.75, 0.014 if i < 5 else 0.02, 12)
		prev = an
		k += 1

func _lamps() -> void:
	for d: Array in [[Vector2(110.2, 54.2), Vector3(0, 0, 1)], [Vector2(84.8, 79.0), Vector3(1, 0, 0)], [Vector2(70.5, 48.2), Vector3(0, 0, 1)]]:
		var q: Vector2 = d[0]
		Kit.street_lamp(self, Vector3(q.x, Terrain.hg(q.x, q.y) + 0.05, q.y), 4.2, d[1])

func _on_scene(st: Dictionary) -> void:
	var h: float = st.get("hour", 15.0)
	var night: bool = h < 6.5 or h > 17.0
	for g: MeshInstance3D in glows: g.visible = night
	for l: OmniLight3D in lights: l.visible = night

# ------------------------------------------------------------------ markers
func _markers() -> void:
	var an := Anchor.new()
	an.anchor_name = "nakamachi"
	an.position = Vector3(94.0, Terrain.hg(94.0, 62.0) + 0.1, 62.0)
	an.name = "A_nakamachi"
	add_child(an)
	var ints := [
		["kasumi_yu", "목욕탕 霞湯", _bath_door, "both"],
		["nakamachi_jizo", "골목 끝 지장", _jizo_pos, "both"],
	]
	for d: Array in ints:
		var it := Interactable.new()
		it.id = d[0]; it.label = d[1]; it.position = d[2]; it.era = d[3]
		it.name = "I_" + d[0]
		add_child(it)
