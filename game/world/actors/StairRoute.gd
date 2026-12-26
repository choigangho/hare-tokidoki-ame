extends RefCounted
## 이동 순서대로 놓인 수평 디딤판의 외곽선에서 발 디딜 중심을 구한다.
const MAX_RISE := 0.30
const STRIDE := 0.50
const INSET := 0.20
const EPS := 0.00001

static func plan(treads: Array) -> PackedVector3Array:
	var centers := PackedVector3Array()
	for face in treads:
		if not face is PackedVector3Array or face.size() < 3:
			return PackedVector3Array()
		var ring := PackedVector2Array()
		var center := Vector3.ZERO
		for p: Vector3 in face:
			if not p.is_finite() or absf(p.y - face[0].y) > EPS:
				return PackedVector3Array()
			ring.append(Vector2(p.x, p.z))
			center += p
		center /= face.size()
		if Geometry2D.triangulate_polygon(ring).is_empty() or not Geometry2D.is_point_in_polygon(Vector2(center.x, center.z), ring):
			return PackedVector3Array()
		if not centers.is_empty() and absf(center.y - centers[-1].y) > MAX_RISE + EPS:
			return PackedVector3Array()
		centers.append(center)

	var route := PackedVector3Array()
	for i in centers.size():
		var center := centers[i]
		if i > 0:
			var entry := _landing(treads[i], center, centers[i-1])
			entry.reverse()
			route.append_array(entry)
		route.append(center)
		if i+1 < centers.size():
			route.append_array(_landing(treads[i], center, centers[i+1]))
	return route

# 긴 참에서는 이웃 단과 가장 가까운 변까지 걷는다. 단차를 경사로 바꾸지 않는다.
static func _landing(face: PackedVector3Array, center: Vector3, neighbor: Vector3) -> PackedVector3Array:
	neighbor.y = center.y
	var edge := face[0]
	for i in face.size():
		var foot := Geometry3D.get_closest_point_to_segment(neighbor, face[i-1], face[i])
		if foot.distance_squared_to(neighbor) < edge.distance_squared_to(neighbor):
			edge = foot
	var points := PackedVector3Array()
	var run := center.distance_to(edge) - INSET
	if run > INSET:
		var count := ceili(run / STRIDE)
		var delta := center.direction_to(edge) * run / count
		for j in range(1, count+1):
			points.append(center + delta*j)
	return points
