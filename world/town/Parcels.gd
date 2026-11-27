class_name Parcels
extends RefCounted
## Cuts frontage lots along a road polyline and fills them with HouseKit types (DESIGN_WALK §3.3).
## Same rule as tools/mapfig/town_figure.py `frontage()`: lots of the type's own width, random gaps and
## setbacks, a small angle wobble, skipped where `allow` rejects the lot (river, rail, fields kept open).
## Lots on sloping ground stand on a concrete plinth levelled to their highest corner.

## footprints claimed so far by builders that share them (cleared by the scene before building)
static var shared: Array = []

## mix: {type: weight}. side: +1 = right of travel, -1 = left. front: lateral distance of the lot line.
## Returns [{type, door, centre}] for every placed lot.
static func line(B: Kit.Batch, body: StaticBody3D, parent: Node3D, pts: Array, side: float, front: float, seed_val: int, mix: Dictionary, skip: Array = [], allow: Callable = Callable(), max_slope := 2.2, occ: Array = []) -> Array:
	## occ: footprints (PackedVector2Array) already taken; new lots must not overlap them and are appended to it
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var out: Array = []
	var total := Streets.length(pts)
	var s := rng.randf_range(1.0, 6.0)
	var guard := 0
	while s < total - 5.0 and guard < 400:
		guard += 1
		var t := _pick(rng, mix)
		var L: Array = HouseKit.LOT[t]
		var w := rng.randf_range(L[0], L[1])
		var d := rng.randf_range(L[2], L[3])
		var gap := rng.randf_range(0.6, 3.5)
		if s + w > total - 1.0: break
		var blocked := false
		for sk: Array in skip:
			if s + w > float(sk[0]) and s < float(sk[1]):
				s = float(sk[1]) + rng.randf_range(0.5, 2.0)
				blocked = true
				break
		if blocked: continue
		var p0 := Streets.point_at(pts, s)
		var p1 := Streets.point_at(pts, s + w)
		var dv := (p1 - p0).normalized()
		var r := Vector2(-dv.y, dv.x) * side
		var setb := rng.randf_range(0.0, 2.0)
		var a := p0 + r * (front + setb)
		var b := p1 + r * (front + setb)
		# with shared footprints, a lot that runs into a neighbour is tried shallower before giving up
		var depths: Array[float] = [d]
		if not occ.is_empty():
			depths.append(maxf(L[2] * 0.75, d * 0.7))
			depths.append(maxf(5.5, L[2] * 0.55))
		var ok := false
		var lo := INF; var hi := -INF
		var c := Vector2.ZERO
		var poly := PackedVector2Array()
		for dd: float in depths:
			d = dd
			c = (a + b) * 0.5 + r * d * 0.5
			var corners := [a, b, a + r * d, b + r * d]
			lo = INF; hi = -INF
			for q: Vector2 in corners:
				var hq := Terrain.hg(q.x, q.y)
				lo = minf(lo, hq); hi = maxf(hi, hq)
			ok = hi - lo <= max_slope
			if ok and allow.is_valid():
				for q: Vector2 in corners + [c]:
					if not allow.call(q):
						ok = false
						break
			poly = PackedVector2Array([a, b, b + r * d, a + r * d])
			if ok and not occ.is_empty() and overlaps(poly, occ):
				ok = false
			if ok: break
		if not ok:
			s += rng.randf_range(4.0, 9.0)
			continue
		occ.append(poly)
		var base := hi + 0.12
		# lots on the left are built travelling the other way so the facade still faces the road
		var origin := a if side > 0 else b
		var fdir := dv if side > 0 else -dv
		var wob := deg_to_rad(rng.randf_range(-3.0, 3.0))
		fdir = fdir.rotated(wob)
		_plinth(B, body, origin, fdir, w, d, lo - 0.4, base)
		var res := HouseKit.build(B, body, parent, t, Vector3(origin.x, base, origin.y), Vector3(fdir.x, 0, fdir.y), w, d, rng.randi())
		res["centre"] = Vector3(c.x, base, c.y)
		out.append(res)
		s += w + gap
	return out

## true when `poly` (a convex quad) shares area with any footprint in `occ`
static func overlaps(poly: PackedVector2Array, occ: Array) -> bool:
	var c := (poly[0] + poly[1] + poly[2] + poly[3]) * 0.25
	for o: PackedVector2Array in occ:
		if Geometry2D.is_point_in_polygon(c, o): return true
		for q: Vector2 in poly:
			if Geometry2D.is_point_in_polygon(q.lerp(c, 0.05), o): return true
		var oc := (o[0] + o[1] + o[2] + o[3]) * 0.25
		if Geometry2D.is_point_in_polygon(oc, poly): return true
		for q: Vector2 in o:
			if Geometry2D.is_point_in_polygon(q.lerp(oc, 0.05), poly): return true
	return false

static func _pick(rng: RandomNumberGenerator, mix: Dictionary) -> String:
	var tot := 0.0
	for k: String in mix: tot += float(mix[k])
	var v := rng.randf() * tot
	for k: String in mix:
		v -= float(mix[k])
		if v <= 0.0: return k
	return mix.keys()[0]

## levelled pad under the lot: grass top, concrete sides (only visible where the ground falls away)
static func _plinth(B: Kit.Batch, body: StaticBody3D, origin: Vector2, dir: Vector2, w: float, d: float, y0: float, y1: float) -> void:
	var fx := Vector3(dir.x, 0, dir.y)
	var fz := fx.cross(Vector3.UP).normalized()
	var bas := Basis(fx, Vector3.UP, fz)
	var c := Vector3(origin.x, (y0 + y1) * 0.5, origin.y) + fx * (w * 0.5) + fz * (d * 0.5)
	var size := Vector3(w + 0.2, y1 - y0, d + 0.2)
	B.add_box("concrete_old", c - Vector3(0, 0.02, 0), size - Vector3(0, 0.04, 0), bas)
	B.add_box("grass", Vector3(c.x, y1 - 0.01, c.z), Vector3(w + 0.1, 0.02, d + 0.1), bas)
	Kit.add_box_collider(body, c, size, bas)

## distinct house types per lot list (DESIGN_WALK §6 house_mix)
static func mix_count(lots: Array) -> int:
	var seen := {}
	for l: Dictionary in lots: seen[l.type] = true
	return seen.size()

## back-lot infill: random points inside `area`, each house turned square to its nearest lane leg and pushed into
## `occ` so neighbours keep a gap. lanes: [[half width, points], ...] with straight legs.
static func infill(B: Kit.Batch, body: StaticBody3D, parent: Node3D, lanes: Array, allow: Callable, area: Rect2, mix: Dictionary, seed_val: int, attempts := 1600, occ_in = null, max_d := 22.0) -> Array:
	var occ: Array = shared if occ_in == null else occ_in
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var out: Array = []
	for attempt in attempts:
		var q := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if not allow.call(q): continue
		var best := INF
		var cp := Vector2.ZERO
		for l: Array in lanes:
			var pts: Array = l[1]
			for i in pts.size() - 1:
				var a: Vector2 = pts[i]
				var ab: Vector2 = pts[i + 1] - a
				var t := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
				var dd := q.distance_to(a + ab * t)
				if dd < best:
					best = dd
					cp = a + ab * t
		if best > max_d: continue
		var f := cp - q
		f = Vector2(signf(f.x), 0.0) if absf(f.x) > absf(f.y) else Vector2(0.0, signf(f.y))
		var tname := _pick(rng, mix)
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
			if not allow.call(c):
				ok = false
				break
			var h := Terrain.hg(c.x, c.y)
			lo = minf(lo, h); hi = maxf(hi, h)
		if not ok or hi - lo > 1.5: continue
		var m := 0.6
		var test := PackedVector2Array([origin - dir * m + f * m, origin + dir * (w + m) + f * m, origin + dir * (w + m) - f * (d + m), origin - dir * m - f * (d + m)])
		if overlaps(test, occ): continue
		occ.append(PackedVector2Array(corners))
		var base := hi + 0.12
		_plinth(B, body, origin, dir, w, d, lo - 0.4, base)
		var res := HouseKit.build(B, body, parent, tname, Vector3(origin.x, base, origin.y), Vector3(dir.x, 0, dir.y), w, d, rng.randi())
		res["centre"] = Vector3(q.x, base, q.y)
		out.append(res)
	return out
