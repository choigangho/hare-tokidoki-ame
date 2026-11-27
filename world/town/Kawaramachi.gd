class_name Kawaramachi
extends Node3D
## 河原町 — the old riverside quarter between the viaduct and 朝霧川, west of the 参道 (DESIGN_WALK §7.3 #4, §8 step 4).
## 高架裏の道: an old asphalt lane along the north side of the viaduct, bike parking against the station wall.
## 土手の道: a narrow lane on the levee crest. Bent 路地 tie the two together; houses fill the blocks between
## (Parcels with shared footprints so nothing overlaps). On the river side of the levee lane a row of houses stands
## on wooden stilts over the bank, each with a small 川床 deck over the water; stone steps lead down to a 洗い場.

const XW := -186.0
const XE := 12.0
const BACK_HW := 2.2
const LEVEE_HW := 1.7
const ALLEY_HW := 1.1
const LEVEE_DZ := 22.0       # levee lane centre: distance from the river centre line
const STEP := 3.0
const LANDING_Y := -1.2      # 洗い場 slab top (water at Terrain.RIVER_Y -1.6)
## old quarter: town houses, row houses, the odd storehouse and mortar house, a few gaps
const MIX := {"machiya": 3.0, "nagaya": 1.6, "showa": 2.0, "mortar": 2.0, "kura": 1.0, "narrow3": 1.0, "bunka": 0.8, "vacant": 0.8, "prefab": 0.5}
const STILT_MIX := {"machiya": 3.0, "showa": 2.0, "mortar": 2.0, "shophouse": 1.0, "nagaya": 0.8}
const ALLEY_X := [-178.0, -134.0, -90.0, -46.0, 4.0]

var B: Kit.Batch
var body: StaticBody3D
var occ: Array = []
var lots: Array = []
var stilt_types := {}
var back: Array = []
var levee: Array = []
var lev_y: Array[float] = []
var lev_s: Array[float] = []
var alleys: Array = []
var stairs: Array[float] = []

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	B = Kit.Batch.new()
	body = Kit.make_body(self, "concrete", "KawaramachiBody")
	_layout()
	_surfaces()
	_stilts()
	_lots()
	_poles()
	_lamps()
	_props()
	B.commit(self, "Kawaramachi")
	_markers()
	var st := 0
	for k: String in stilt_types: st += int(stilt_types[k])
	print("kawaramachi built in %d ms: %d lots (%d types), %d stilt houses (%d types), %d alleys" % [Time.get_ticks_msec() - t0, lots.size(), Parcels.mix_count(lots), st, stilt_types.size(), alleys.size()])

# ------------------------------------------------------------------ helpers
static func _rt(d: Vector2) -> Vector2:
	return Vector2(-d.y, d.x)

static func _dirp(pts: Array, i: int) -> Vector2:
	var a: Vector2 = pts[maxi(i - 1, 0)]
	var b: Vector2 = pts[mini(i + 1, pts.size() - 1)]
	return (b - a).normalized()

static func _dense(ctrl: Array, smooth: bool) -> Array:
	var out: Array = []
	for i in ctrl.size() - 1:
		var p0: Vector2 = ctrl[maxi(i - 1, 0)]; var p1: Vector2 = ctrl[i]
		var p2: Vector2 = ctrl[i + 1]; var p3: Vector2 = ctrl[mini(i + 2, ctrl.size() - 1)]
		var n := maxi(1, int(p1.distance_to(p2) / STEP))
		for k in n:
			var t := float(k) / n
			out.append(Terrain._catmull(p0, p1, p2, p3, t) if smooth else p1.lerp(p2, t))
	out.append(ctrl[ctrl.size() - 1])
	return out

static func _cum(pts: Array) -> Array[float]:
	var s: Array[float] = [0.0]
	for i in range(1, pts.size()): s.append(s[i - 1] + (pts[i] as Vector2).distance_to(pts[i - 1]))
	return s

## levee lane top at arc length s
func lev_at(s: float) -> float:
	for i in range(1, lev_s.size()):
		if lev_s[i] >= s:
			return lerpf(lev_y[i - 1], lev_y[i], (s - lev_s[i - 1]) / maxf(lev_s[i] - lev_s[i - 1], 0.001))
	return lev_y[lev_y.size() - 1]

## terrain-following strip between lateral offsets o0..o1: flat across, top = highest ground + lift,
## skirts down into the ground, one tilted collider per segment. Returns the top height per sample.
func _ribbon(pts: Array, o0: float, o1: float, lift: float, key: String, mat: Material, collide := true, end_y := NAN) -> Array[float]:
	var n := pts.size()
	var ys: Array[float] = []
	for i in n:
		var r := _rt(_dirp(pts, i))
		var g := -INF
		for o: float in [o0, (o0 + o1) * 0.5, o1]:
			var q: Vector2 = pts[i] + r * o
			g = maxf(g, Terrain.hg(q.x, q.y))
		ys.append(g + lift)
	if not is_nan(end_y):
		# ramp the last few metres onto the street it joins so there is no step
		var cs := _cum(pts)
		var tot: float = cs[n - 1]
		for i in n:
			var k := clampf(1.0 - (tot - cs[i]) / 6.0, 0.0, 1.0)
			ys[i] = lerpf(ys[i], end_y, k)
	var Lp := Streets.offset(pts, o0)
	var Rp := Streets.offset(pts, o1)
	for i in n - 1:
		var a0 := Vector3(Lp[i].x, ys[i], Lp[i].y); var a1 := Vector3(Lp[i + 1].x, ys[i + 1], Lp[i + 1].y)
		var b0 := Vector3(Rp[i].x, ys[i], Rp[i].y); var b1 := Vector3(Rp[i + 1].x, ys[i + 1], Rp[i + 1].y)
		B.add_quad_mat(key, mat, a0, a1, b1, b0, Vector3.UP)
		var dn := Vector3(0, 1.0, 0)
		B.add_quad_mat(key, mat, a0 - dn, a1 - dn, a1, a0)
		B.add_quad_mat(key, mat, b0, b1, b1 - dn, b0 - dn)
		if collide:
			var m0: Vector2 = (Lp[i] + Rp[i]) * 0.5
			var m1: Vector2 = (Lp[i + 1] + Rp[i + 1]) * 0.5
			var p0 := Vector3(m0.x, ys[i], m0.y); var p1 := Vector3(m1.x, ys[i + 1], m1.y)
			var fx := (p1 - p0).normalized()
			var fz := fx.cross(Vector3.UP).normalized()
			var bas := Basis(fx, fz.cross(fx), fz)
			Kit.add_box_collider(body, (p0 + p1) * 0.5 - bas.y * 0.3, Vector3(p0.distance_to(p1) + 0.3, 0.6, o1 - o0), bas)
	return ys

## keep a street's footprint free of lots
func _reserve(pts: Array, o0: float, o1: float) -> void:
	var Lp := Streets.offset(pts, o0)
	var Rp := Streets.offset(pts, o1)
	for i in pts.size() - 1:
		occ.append(PackedVector2Array([Lp[i], Lp[i + 1], Rp[i + 1], Rp[i]]))

# ------------------------------------------------------------------ layout
func _layout() -> void:
	# back lane: along the viaduct, clear of the station's north wall (z -51) and the deck edge
	back = _dense([Vector2(XW, -53.6), Vector2(-140, -54.8), Vector2(-90, -54.2), Vector2(-40, -55.0), Vector2(-26, -55.0), Vector2(22.0, -55.0)], true)
	# levee lane: on the crest, gently wandering
	var ctrl: Array = []
	var x := XW
	while x <= XE + 0.01:
		ctrl.append(Vector2(x, Terrain.river_z(x) + LEVEE_DZ + 0.9 * sin(x * 0.045)))
		x += STEP
	levee = ctrl
	lev_s = _cum(levee)
	# 路地: bent alleys from the back lane up onto the levee lane
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	for ax: float in ALLEY_X:
		var zl := Terrain.river_z(ax + 2.0) + LEVEE_DZ + 0.9 * sin((ax + 2.0) * 0.045)
		var j1 := rng.randf_range(-3.5, 3.5)
		var j2 := rng.randf_range(-3.0, 3.0)
		var zm := lerpf(-55.0, zl, rng.randf_range(0.35, 0.55))
		var c: Array = [Vector2(ax, -55.0), Vector2(ax, -59.5), Vector2(ax + j1, zm), Vector2(ax + j1 + j2 * 0.5, zl + 4.0), Vector2(ax + 2.0, zl + LEVEE_HW - 0.15)]
		if ax > 0.0:
			c = [Vector2(ax, -55.0), Vector2(ax, -60.0), Vector2(ax + 1.5, zm), Vector2(XE - 1.5, zl + 3.6), Vector2(XE - 1.0, zl + LEVEE_HW - 0.15)]
		alleys.append(_dense(c, false))
	_reserve(back, -BACK_HW - 0.4, BACK_HW + 3.0)
	_reserve(levee, -LEVEE_HW - 0.4, LEVEE_HW + 0.4)
	for a: Array in alleys: _reserve(a, -ALLEY_HW - 0.4, ALLEY_HW + 0.4)

func _surfaces() -> void:
	var asph := Mats.solid_color(Color(0.27, 0.27, 0.27), 0.95)
	var earth := Mats.solid_color(Color(0.55, 0.52, 0.46), 0.98)
	var flag := Mats.solid_color(Color(0.5, 0.49, 0.46), 0.92)
	var gravel := Mats.solid_color(Color(0.47, 0.45, 0.42), 1.0)
	_ribbon(back, -BACK_HW, BACK_HW, 0.09, "km_asphalt", asph)
	_ribbon(back, BACK_HW, BACK_HW + 1.3, 0.05, "km_gravel", gravel)
	lev_y = _ribbon(levee, -LEVEE_HW, LEVEE_HW, 0.1, "km_earth", earth)
	for a: Array in alleys:
		var ey := lev_at(Streets.station(levee, a[a.size() - 1])) - 0.012
		_ribbon(a, -ALLEY_HW, ALLEY_HW, 0.06, "km_flag", flag, true, ey)
		# drain gutter stones along one side
		_ribbon(a, ALLEY_HW, ALLEY_HW + 0.25, 0.03, "km_gravel", gravel, false)
	# white edge line on the back lane
	var white := Mats.solid_color(Color(0.86, 0.86, 0.82), 0.8)
	var ys := _ribbon(back, -BACK_HW + 0.15, -BACK_HW + 0.27, 0.095, "km_white", white, false)
	ys.clear()

# ------------------------------------------------------------------ houses on stilts over the bank
func _stilts() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4401
	var total: float = lev_s[lev_s.size() - 1]
	stairs = [total * 0.22, total * 0.56, total * 0.85]
	var spans: Array = []
	for st: float in stairs: spans.append([st - 1.0, st + 1.0])
	var front := LEVEE_HW + 0.35
	var s := 3.0
	var guard := 0
	while s < total - 5.0 and guard < 200:
		guard += 1
		var t := Parcels._pick(rng, STILT_MIX)
		var Lr: Array = HouseKit.LOT[t]
		var w := rng.randf_range(Lr[0], Lr[1])
		if t == "nagaya": w = rng.randf_range(12.0, 15.0)
		if s + w > total - 1.0: break
		var hit := false
		for st: float in stairs:
			if s + w > st - 3.0 and s < st + 3.0:
				s = st + 3.0 + rng.randf_range(0.0, 1.5)
				hit = true
				break
		if hit: continue
		if rng.randf() < 0.12:
			s += rng.randf_range(4.0, 8.0)
			continue
		var p0 := Streets.point_at(levee, s)
		var p1 := Streets.point_at(levee, s + w)
		var dv := (p1 - p0).normalized()
		var r := -_rt(dv)
		var a := p0 + r * front
		var b := p1 + r * front
		var d := rng.randf_range(7.4, 9.0)
		while d > 5.5 and minf(Terrain.river_d((a + r * d).x, (a + r * d).y), Terrain.river_d((b + r * d).x, (b + r * d).y)) < 11.4:
			d -= 0.4
		if d <= 5.5:
			s += 3.0
			continue
		var hi := maxf(lev_at(s), lev_at(s + w))
		for u: float in [0.0, 0.5, 1.0]:
			for v: float in [0.0, 0.5, 1.0]:
				var q := a.lerp(b, u) + r * d * v
				hi = maxf(hi, Terrain.hg(q.x, q.y))
		var base := hi + 0.2
		var fdir := Vector3(-dv.x, 0, -dv.y)
		HouseKit.build(B, body, self, t, Vector3(b.x, base, b.y), fdir, w, d, rng.randi())
		occ.append(PackedVector2Array([a, b, b + r * d, a + r * d]))
		stilt_types[t] = int(stilt_types.get(t, 0)) + 1
		Kit.push_frame(Kit.frame_along(Vector3(b.x, 0, b.y), fdir))
		_stilt_frame(rng, w, d, base)
		Kit.pop_frame()
		spans.append([s - 0.3, s + w + 0.3])
		s += w + rng.randf_range(0.5, 2.5)
	_fences(spans, total)
	for st: float in stairs: _steps(st)

## posts, 貫 tie beams, floor slab and the 川床 deck, in the house frame (x along, z toward the river)
func _stilt_frame(rng: RandomNumberGenerator, w: float, d: float, base: float) -> void:
	var fr := Kit.frame
	var deck := 1.5
	B.add_box("wood_dark", Vector3(w * 0.5, base - 0.14, d * 0.5), Vector3(w + 0.08, 0.28, d + 0.08))
	Kit.add_box_collider(body, Vector3(w * 0.5, base - 0.14, d * 0.5), Vector3(w + 0.08, 0.28, d + 0.08))
	var nx := maxi(2, int(ceil(w / 2.3)) + 1)
	var nz := maxi(2, int(ceil((d + deck) / 2.3)) + 1)
	var grid := {}
	var pos := {}
	for i in nx:
		for j in nz:
			var lx := lerpf(0.2, w - 0.2, float(i) / (nx - 1))
			var lz := lerpf(0.2, d + deck - 0.1, float(j) / (nz - 1))
			var wp := fr * Vector3(lx, 0, lz)
			var g := Terrain.hg(wp.x, wp.z)
			var top := base - 0.28 if lz <= d else base - 0.5
			if top - g < 0.3: continue
			B.add_box("wood_dark", Vector3(lx, (g - 0.4 + top) * 0.5, lz), Vector3(0.2, top - g + 0.4, 0.2))
			grid[Vector2i(i, j)] = g
			pos[Vector2i(i, j)] = Vector2(lx, lz)
	for k: Vector2i in grid:
		for nb: Vector2i in [k + Vector2i(1, 0), k + Vector2i(0, 1)]:
			if not grid.has(nb): continue
			var lo := maxf(float(grid[k]), float(grid[nb]))
			var pa: Vector2 = pos[k]
			var pb: Vector2 = pos[nb]
			for yb: float in [base - 1.25, base - 2.8]:
				if yb < lo + 0.35: continue
				var c := Vector3((pa.x + pb.x) * 0.5, yb, (pa.y + pb.y) * 0.5)
				var size := Vector3(pa.distance_to(pb) + 0.2, 0.13, 0.09) if nb.x != k.x else Vector3(0.09, 0.13, pa.distance_to(pb) + 0.2)
				B.add_box("wood_weathered", c, size)
	# 川床 deck over the water: full or part width, laundry on some
	var dw := w - 0.6 if rng.randf() < 0.6 else maxf(2.4, w * 0.5)
	var dx := w * 0.5 if dw >= w - 0.7 else rng.randf_range(dw * 0.5 + 0.3, w - dw * 0.5 - 0.3)
	Kit.balcony(B, Vector3(dx, base - 0.5, d), dw, deck, Vector3(0, 0, 1), "wood", rng.randf() < 0.45, rng.randi())

## wooden fence on the river edge of the levee lane wherever no house or stair stands
func _fences(spans: Array, total: float) -> void:
	spans.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	var free: Array = []
	var cur := 0.0
	for sp: Array in spans:
		if float(sp[0]) > cur + 0.8: free.append([cur, float(sp[0])])
		cur = maxf(cur, float(sp[1]))
	if total - cur > 0.8: free.append([cur, total])
	var o := -LEVEE_HW - 0.15
	for f: Array in free:
		var s0: float = f[0]
		while s0 < float(f[1]) - 0.2:
			var s1 := minf(s0 + 3.0, float(f[1]))
			var q0: Vector2 = Streets.point_at(levee, s0) + _rt(Streets.dir_at(levee, s0)) * o
			var q1: Vector2 = Streets.point_at(levee, s1) + _rt(Streets.dir_at(levee, s1)) * o
			var a3 := Vector3(q0.x, lev_at(s0), q0.y)
			var b3 := Vector3(q1.x, lev_at(s1), q1.y)
			Kit.railing(B, a3, b3, 1.0, "wood")
			var fx := (b3 - a3).normalized()
			var bas := Basis(fx, Vector3.UP, fx.cross(Vector3.UP).normalized())
			Kit.add_box_collider(body, (a3 + b3) * 0.5 + Vector3(0, 0.5, 0), Vector3(a3.distance_to(b3), 1.0, 0.12), bas)
			s0 = s1

## stone steps from the lane down the bank to a 洗い場 slab at the water
func _steps(st: float) -> void:
	var p := Streets.point_at(levee, st)
	var dv := Streets.dir_at(levee, st)
	var r := -_rt(dv)
	var top := p + r * (LEVEE_HW - 0.1)
	var dz := Terrain.river_d(p.x, p.y)
	var ly := lev_at(st)
	var bas := Basis(Vector3(-dv.x, 0, -dv.y), Vector3.UP, Vector3(r.x, 0, r.y))
	# stone-walled platform out over the bank shoulder, then a straight flight down to the water
	var pe := p + r * (dz - 17.5)
	var pc := (top + pe) * 0.5
	var plen := top.distance_to(pe)
	B.add_box("stone_wall", Vector3(pc.x, (ly - 2.4) * 0.5, pc.y), Vector3(2.6, ly + 2.4, plen), bas)
	Kit.add_box_collider(body, Vector3(pc.x, (ly - 2.4) * 0.5, pc.y), Vector3(2.6, ly + 2.4, plen), bas)
	var bot := p + r * (dz - 13.0)
	Kit.stairs(B, body, Vector3(pe.x, ly, pe.y), Vector3(bot.x, LANDING_Y, bot.y), 1.8, "stone_wall")
	var lc := bot + r * 0.9
	B.add_box("stone_wall", Vector3(lc.x, LANDING_Y - 0.8, lc.y), Vector3(3.0, 1.6, 1.8), bas)
	Kit.add_box_collider(body, Vector3(lc.x, LANDING_Y - 0.8, lc.y), Vector3(3.0, 1.6, 1.8), bas)
	# low kerb on the water side
	B.add_box("stone_wall", Vector3(lc.x, LANDING_Y + 0.12, lc.y) + Vector3(r.x, 0, r.y) * 0.8, Vector3(3.0, 0.24, 0.2), bas)

# ------------------------------------------------------------------ lots
func _allow(q: Vector2) -> bool:
	if q.y > -51.6 or q.x > 18.0 or q.x < XW - 6.0: return false
	return Terrain.river_d(q.x, q.y) > 24.5

func _lots() -> void:
	var al := Callable(self, "_allow")
	lots.append_array(Parcels.line(B, body, self, levee, 1.0, LEVEE_HW + 1.2, 7101, MIX, [], al, 2.4, occ))
	var k := 0
	for a: Array in alleys:
		lots.append_array(Parcels.line(B, body, self, a, 1.0, ALLEY_HW + 1.0, 7200 + k, MIX, [], al, 2.4, occ))
		lots.append_array(Parcels.line(B, body, self, a, -1.0, ALLEY_HW + 1.0, 7300 + k, MIX, [], al, 2.4, occ))
		k += 1
	lots.append_array(Parcels.line(B, body, self, back, -1.0, BACK_HW + 1.2, 7401, MIX, [], al, 2.4, occ))

# ------------------------------------------------------------------ poles, lamps, props
func _poles() -> void:
	var total := Streets.length(back)
	var prev: Array[Vector3] = []
	var s := total - 6.0
	var k := 0
	while s > 4.0:
		var p := Streets.point_at(back, s)
		var o := -_rt(Streets.dir_at(back, s))
		var q := p + o * (BACK_HW + 0.45)
		var pp := Vector3(q.x, Terrain.hg(q.x, q.y), q.y)
		var yaw := atan2(o.x, o.y)
		Kit.utility_pole(B, pp, 9.5, k % 3 == 1, yaw, body)
		var an := Kit.pole_wire_anchors(pp, 9.5, yaw)
		if not prev.is_empty():
			for i in an.size():
				Kit.wire_to_batch(B, prev[i], an[i], 0.55 if i < 5 else 0.8, 0.014 if i < 5 else 0.02, 12)
		prev = an
		s -= 27.0
		k += 1

func _lamps() -> void:
	var total: float = lev_s[lev_s.size() - 1]
	var s := 10.0
	while s < total - 4.0:
		var p := Streets.point_at(levee, s)
		var rr := _rt(Streets.dir_at(levee, s))
		var q := p + rr * (LEVEE_HW + 0.4)
		# keep alley mouths clear
		var blocked := false
		for a: Array in alleys:
			if (a[a.size() - 1] as Vector2).distance_to(q) < 4.0: blocked = true
		if blocked:
			s += 5.0
			continue
		Kit.street_lamp(self, Vector3(q.x, lev_at(s) - 0.05, q.y), 4.6, Vector3(-rr.x, 0, -rr.y))
		s += 33.0
	var tb := Streets.length(back)
	s = 30.0
	while s < tb - 10.0:
		var p := Streets.point_at(back, s)
		var rr := _rt(Streets.dir_at(back, s))
		var q := p + rr * (BACK_HW + 0.9)
		Kit.street_lamp(self, Vector3(q.x, Terrain.hg(q.x, q.y) + 0.05, q.y), 5.0, Vector3(-rr.x, 0, -rr.y))
		s += 48.0

func _props() -> void:
	# bikes against the station's north wall
	var rng := RandomNumberGenerator.new()
	rng.seed = 818
	var x := -22.0
	while x < 16.0:
		if rng.randf() < 0.7:
			Kit.bicycle(B, Vector3(x, 0.55, -51.95), PI * 0.5 + rng.randf_range(-0.15, 0.15), ["steel_painted_green", "metal_dark", "aluminium"][rng.randi() % 3])
		x += rng.randf_range(0.7, 1.4)
	_pump()
	_name_post()

## 共同井戸の手押しポンプ at the second alley's foot
func _pump() -> void:
	var a: Array = alleys[1]
	var p: Vector2 = a[1]
	var q := p + Vector2(ALLEY_HW + 0.9, 0.0)
	var g := Terrain.hg(q.x, q.y)
	var c := Vector3(q.x, g, q.y)
	B.add_box("concrete_old", c + Vector3(0, 0.12, 0), Vector3(1.1, 0.24, 1.1))
	B.add_box("concrete_old", c + Vector3(0, 0.3, 0.0), Vector3(0.7, 0.12, 0.7))
	B.add_cylinder("metal_dark", c + Vector3(0, 0.36, 0), c + Vector3(0, 1.25, 0), 0.09, 0.08, 10, true)
	B.add_cylinder("metal_dark", c + Vector3(0, 0.95, 0), c + Vector3(-0.32, 0.88, 0), 0.04, 0.035, 8, true)
	B.add_cylinder("metal_dark", c + Vector3(0.05, 1.25, 0), c + Vector3(0.62, 1.42, 0), 0.025, 0.025, 6, true)
	B.add_box("concrete", c + Vector3(-0.38, 0.44, 0), Vector3(0.36, 0.16, 0.36))
	Kit.add_box_collider(body, c + Vector3(0, 0.6, 0), Vector3(0.6, 1.2, 0.6))
	_pump_pos = c + Vector3(0, 1.1, 0)

var _pump_pos := Vector3.ZERO

## 町名 post at the back lane's east end, by the 参道 foot
func _name_post() -> void:
	var p := Vector3(19.6, Terrain.hg(19.6, -57.6), -57.6)
	B.add_box("wood_dark", p + Vector3(0, 1.0, 0), Vector3(0.12, 2.0, 0.12))
	B.add_box("plaster_white", p + Vector3(0.08, 1.35, 0), Vector3(0.04, 1.1, 0.26))
	var lab := Label3D.new()
	lab.text = "河\n原\n町"
	lab.font = Kit._sign_font()
	lab.font_size = 64
	lab.pixel_size = 0.004
	lab.modulate = Color(0.12, 0.1, 0.08)
	lab.outline_size = 0
	lab.line_spacing = -8
	lab.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), p + Vector3(0.105, 1.36, 0))
	add_child(lab)

func _markers() -> void:
	var total: float = lev_s[lev_s.size() - 1]
	var mp := Streets.point_at(levee, total * 0.5)
	var an := Anchor.new()
	an.anchor_name = "kawaramachi"
	an.position = Vector3(mp.x, lev_at(total * 0.5), mp.y)
	an.name = "A_kawaramachi"
	add_child(an)
	var sp := Streets.point_at(levee, stairs[1])
	var ints := [
		["kawara_pump", "손펌프", _pump_pos, "both"],
		["araiba_steps", "빨래터 계단", Vector3(sp.x, lev_at(stairs[1]) + 0.9, sp.y), "both"],
	]
	for d: Array in ints:
		var it := Interactable.new()
		it.id = d[0]; it.label = d[1]; it.position = d[2]; it.era = d[3]
		it.name = "I_" + d[0]
		add_child(it)
	# route helper for specs
	for i in alleys.size():
		var a: Array = alleys[i]
		var p0: Vector2 = a[0]; var p1: Vector2 = a[a.size() - 1]
		var line := "kawaramachi alley %d:" % i
		for k in range(0, a.size(), 3):
			var q: Vector2 = a[k]
			line += " (%.1f,%.2f,%.1f)" % [q.x, Terrain.hg(q.x, q.y), q.y]
		line += " -> (%.1f,%.2f,%.1f)" % [p1.x, Terrain.hg(p1.x, p1.y), p1.y]
		print(line)
	for k in range(0, levee.size(), 6):
		print("kawaramachi levee (%.1f,%.2f,%.1f)" % [levee[k].x, lev_y[k], levee[k].y])
	for st: float in stairs:
		var q := Streets.point_at(levee, st)
		print("kawaramachi stair s %.0f at (%.1f,%.2f,%.1f)" % [st, q.x, lev_at(st), q.y])
