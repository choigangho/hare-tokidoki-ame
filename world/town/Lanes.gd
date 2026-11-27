class_name Lanes
extends RefCounted
## Narrow terrain-following lanes (路地, levee paths, back lanes) shared by the old quarters.

static func rt(d: Vector2) -> Vector2:
	return Vector2(-d.y, d.x)

static func dirp(pts: Array, i: int) -> Vector2:
	var a: Vector2 = pts[maxi(i - 1, 0)]
	var b: Vector2 = pts[mini(i + 1, pts.size() - 1)]
	return (b - a).normalized()

static func dense(ctrl: Array, smooth: bool, step := 3.0) -> Array:
	var out: Array = []
	for i in ctrl.size() - 1:
		var p0: Vector2 = ctrl[maxi(i - 1, 0)]; var p1: Vector2 = ctrl[i]
		var p2: Vector2 = ctrl[i + 1]; var p3: Vector2 = ctrl[mini(i + 2, ctrl.size() - 1)]
		var n := maxi(1, int(p1.distance_to(p2) / step))
		for k in n:
			var t := float(k) / n
			out.append(Terrain._catmull(p0, p1, p2, p3, t) if smooth else p1.lerp(p2, t))
	out.append(ctrl[ctrl.size() - 1])
	return out

static func cum(pts: Array) -> Array[float]:
	var s: Array[float] = [0.0]
	for i in range(1, pts.size()): s.append(s[i - 1] + (pts[i] as Vector2).distance_to(pts[i - 1]))
	return s

## terrain-following strip between lateral offsets o0..o1: flat across, top = highest ground + lift,
## skirts down into the ground, one tilted collider per segment. Returns the top height per sample.
static func ribbon(B: Kit.Batch, body: StaticBody3D, pts: Array, o0: float, o1: float, lift: float, key: String, mat: Material, collide := true, end_y := NAN, start_y := NAN) -> Array[float]:
	var n := pts.size()
	var ys: Array[float] = []
	for i in n:
		var r := rt(dirp(pts, i))
		var g := -INF
		for o: float in [o0, (o0 + o1) * 0.5, o1]:
			var q: Vector2 = pts[i] + r * o
			g = maxf(g, Terrain.hg(q.x, q.y))
		ys.append(g + lift)
	if not is_nan(start_y):
		var c0 := cum(pts)
		for i in n:
			var k := clampf(1.0 - c0[i] / 5.0, 0.0, 1.0)
			ys[i] = lerpf(ys[i], start_y, k)
	if not is_nan(end_y):
		# ramp the last few metres onto the street it joins so there is no step
		var cs := cum(pts)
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
static func reserve(occ: Array, pts: Array, o0: float, o1: float) -> void:
	var Lp := Streets.offset(pts, o0)
	var Rp := Streets.offset(pts, o1)
	for i in pts.size() - 1:
		occ.append(PackedVector2Array([Lp[i], Lp[i + 1], Rp[i + 1], Rp[i]]))
