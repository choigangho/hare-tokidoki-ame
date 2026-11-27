class_name Streets
extends RefCounted
## Curved streets: centre lines are polylines of Vector2(x, z). Offsets are lateral, + = right of travel.
## `strip()` lays a mitred ribbon (surface + kerb faces + colliders), `rows_along()` cuts the frontage
## into building rows that follow every segment (bends leave wedge gardens outside and trim inside).

const WY := TownPlan.WALK_Y
const BY := TownPlan.PAD_Y - 0.1

static func _dir(pts: Array, i: int) -> Vector2:
	return (pts[i + 1] - pts[i]).normalized()

static func _right(d: Vector2) -> Vector2:
	# x east, z south: right of travel = rotate +90° in (x, z)
	return Vector2(-d.y, d.x)

## mitred lateral offset of a polyline
static func offset(pts: Array, o: float) -> Array:
	var out: Array = []
	var n := pts.size()
	for i in n:
		var r: Vector2
		if i == 0:
			r = _right(_dir(pts, 0))
		elif i == n - 1:
			r = _right(_dir(pts, n - 2))
		else:
			var r0 := _right(_dir(pts, i - 1))
			var r1 := _right(_dir(pts, i))
			var m := (r0 + r1).normalized()
			r = m / maxf(m.dot(r1), 0.35)
		out.append(pts[i] + r * o)
	return out

static func length(pts: Array) -> float:
	var L := 0.0
	for i in pts.size() - 1:
		L += pts[i].distance_to(pts[i + 1])
	return L

## arc length of the point on the polyline nearest to p
static func station(pts: Array, p: Vector2) -> float:
	var best := INF
	var bs := 0.0
	var acc := 0.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var ab: Vector2 = pts[i + 1] - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		if d < best:
			best = d
			bs = acc + ab.length() * t
		acc += ab.length()
	return bs

static func point_at(pts: Array, s: float) -> Vector2:
	var acc := 0.0
	for i in pts.size() - 1:
		var L: float = pts[i].distance_to(pts[i + 1])
		if s <= acc + L or i == pts.size() - 2:
			return pts[i].lerp(pts[i + 1], clampf((s - acc) / L, 0.0, 1.0))
		acc += L
	return pts[pts.size() - 1]

static func dir_at(pts: Array, s: float) -> Vector2:
	var acc := 0.0
	for i in pts.size() - 1:
		var L: float = pts[i].distance_to(pts[i + 1])
		if s <= acc + L or i == pts.size() - 2:
			return _dir(pts, i)
		acc += L
	return _dir(pts, pts.size() - 2)

static func v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)

## Ribbon between lateral offsets o0 < o1, top at `top`. Kerb faces drawn down to BY on both edges.
static func strip(B: Kit.Batch, body: StaticBody3D, pts: Array, o0: float, o1: float, top: float, key: String, mat: Material, collide := true) -> void:
	var L := offset(pts, o0)
	var R := offset(pts, o1)
	for i in pts.size() - 1:
		var a0 := v3(L[i], top); var a1 := v3(L[i + 1], top)
		var b0 := v3(R[i], top); var b1 := v3(R[i + 1], top)
		B.add_quad_mat(key, mat, a0, a1, b1, b0, Vector3.UP)
		var dn := Vector3(0, top - BY, 0)
		var d := _dir(pts, i)
		var rr := v3(_right(d), 0)
		B.add_quad_mat(key, mat, a0, a1, a1 - dn, a0 - dn, -rr)
		B.add_quad_mat(key, mat, b0, b1, b1 - dn, b0 - dn, rr)
		if collide and body:
			var c: Vector2 = (L[i] + L[i + 1] + R[i] + R[i + 1]) * 0.25
			var seg_len: float = pts[i].distance_to(pts[i + 1])
			var w := o1 - o0
			var bas := Basis(v3(d, 0), Vector3.UP, rr)
			Kit.add_box_collider(body, Vector3(c.x, (top + BY) * 0.5, c.y), Vector3(seg_len + w * 0.6, top - BY, w), bas)

## Small square items (grate lids, studs) every `step` metres at lateral offset o.
static func dots(B: Kit.Batch, pts: Array, o: float, step: float, size: Vector3, y: float, key: String, mat: Material) -> void:
	var line := offset(pts, o)
	var total := length(line)
	var s := step * 0.5
	while s < total:
		var p := point_at(line, s)
		var d := dir_at(line, s)
		B.add_box_mat(key, mat, v3(p, y), size, Basis(v3(d, 0), Vector3.UP, v3(_right(d), 0)))
		s += step

## Building rows along one side of a street (side +1 = right of travel, -1 = left).
## front = lateral distance of the building line from the centre, depth = lot depth.
## skip: arc-length intervals [s0, s1] left open (side lanes, fields). entries_for(seg_index, length) → entries Array.
static func rows_along(B: Kit.Batch, body: StaticBody3D, parent: Node3D, pts: Array, side: float, front: float, depth: float, seed_val: int, skip: Array, entries_for: Callable, lot_mat: Material = null) -> Array:
	var rows: Array = []
	var acc := 0.0
	var n := pts.size()
	for i in n - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var L := a.distance_to(b)
		var d := _dir(pts, i)
		# trims at both ends from the bend angle: inside of a bend overlaps, outside leaves a wedge
		var t0 := 0.4
		var t1 := 0.4
		if i > 0:
			var dp := _dir(pts, i - 1)
			var cr := dp.x * d.y - dp.y * d.x
			var ang := absf(dp.angle_to(d))
			if signf(cr) == side:
				t0 += (front + depth) * tan(ang * 0.5)
		if i < n - 2:
			var dn := _dir(pts, i + 1)
			var cr2 := d.x * dn.y - d.y * dn.x
			var ang2 := absf(d.angle_to(dn))
			if signf(cr2) == side:
				t1 += (front + depth) * tan(ang2 * 0.5)
		# split [t0, L - t1] by skip intervals (given in arc length)
		var spans: Array = [[t0, L - t1]]
		for sk: Array in skip:
			var k0: float = float(sk[0]) - acc
			var k1: float = float(sk[1]) - acc
			var nxt: Array = []
			for sp: Array in spans:
				if k1 <= sp[0] or k0 >= sp[1]:
					nxt.append(sp)
				else:
					if k0 > sp[0]: nxt.append([sp[0], k0])
					if k1 < sp[1]: nxt.append([k1, sp[1]])
			spans = nxt
		Kit.push_frame(Kit.frame_along(v3(a, 0.0), v3(d, 0.0)))
		for sp: Array in spans:
			if float(sp[1]) - float(sp[0]) < 4.0:
				continue
			var row := ShopRow.new(B, body, parent, side * front, -side, depth, seed_val + i * 7 + rows.size(), false)
			row.build(sp[0], sp[1], entries_for.call(i, float(sp[1]) - float(sp[0])))
			if lot_mat:
				var z0 := side * front
				var z1 := side * (front + depth)
				var mn := Vector3(sp[0], BY, minf(z0, z1))
				var mx := Vector3(sp[1], WY - 0.01, maxf(z0, z1))
				B.add_box_mat("lot_ground", lot_mat, (mn + mx) * 0.5, mx - mn)
			rows.append(row)
		Kit.pop_frame()
		acc += L
	return rows
