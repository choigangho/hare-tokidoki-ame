extends RefCounted
## N288 H135. 벽돌담 원점에서 서쪽 거리, 판자담 위치, 석축 위치, 담 뒤 식재 거리(m).
## 네 번째 값은 담을 옮겨도 유지하는 간격이다.
const ORIGIN := Vector3(101.51,29.79,-71.88)
const GRADE := -.054
const ROWS := [
	[0.,.015,1.49,.305],
	[.84,.0,1.39,.1556],
	[1.72,.31,1.42,.3248],
	[2.84,.69,1.56,.5256],
	[3.86,.82,1.69,.4924],
	[4.94,.97,1.85,.4696],
	[5.95,1.06,2.055,.398],
	[6.53,1.115,2.19,.3602],
]
# 계단 아래 축대만 판자담보다 먼저 끝난다.
const HEEL := Vector2(6.26,-.34)

static func frame() -> Transform3D:
	var west := Vector3(-5.93,0,1.38).normalized()
	return Transform3D(Basis(west,Vector3.UP,west.cross(Vector3.UP)),ORIGIN)

static func edge(side: int) -> PackedVector3Array:
	var points := PackedVector3Array()
	var axes := frame()
	for row in ROWS:
		points.append(axes*Vector3(row[0],GRADE*row[0],row[side]))
	if side==2:
		points[-1] = axes*Vector3(HEEL.x,HEEL.y,ROWS[-1][2])
	return points

static func planting(u: float) -> float:
	for i in range(1,ROWS.size()):
		var a: Array = ROWS[i-1]
		var b: Array = ROWS[i]
		if u<=b[0]:
			return lerpf(a[1]-a[3],b[1]-b[3],clampf(inverse_lerp(a[0],b[0],u),0.,1.))
	# 담을 지난 가지는 계단 입구 쪽으로 이어진다.
	return ROWS[-1][1]-ROWS[-1][3]+.16*(u-ROWS[-1][0])

# 전주 밑동까지 내린 뒤 벽돌담 끝에서 기존 노면으로 복귀한다.
# N288의 투영을 기준으로 한 시험값. 배수 덮개 구간은 한 평면으로 유지한다.
const DROP := .49
const ROAD_BOUNDS := AABB(Vector3(95.4,27.,-78.),Vector3(12.6,3.55,10.))

static func road_level(at: Vector2, height: float) -> float:
	if ROAD_BOUNDS.has_point(Vector3(at.x,height,at.y)):
		return height-lowering(at)
	return height

static func lowering(at: Vector2) -> float:
	if at.x<=95.4 or at.x>=108. or absf(at.y+73.)>5.:
		return 0.
	var center := -72.04-.10*(at.x-95.)-.30*maxf(0.,at.x-101.4)
	var weight := 1.-smoothstep(1.14,2.1,absf(at.y-center))
	var approach := clampf((at.x-95.4)/5.,0.,1.)
	return DROP*weight*minf(approach,1.-smoothstep(102.7,108.,at.x))

# 생성 파일은 그대로 두고 해당 지면의 정점만 보행면과 같은 양으로 내린다.
static func lower_surface(src: ArrayMesh) -> ArrayMesh:
	if not ROAD_BOUNDS.intersects(src.get_aabb()):
		return src
	var result := ArrayMesh.new()
	for i in src.get_surface_count():
		var arrays := src.surface_get_arrays(i)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for j in vertices.size():
			var p := vertices[j]
			if ROAD_BOUNDS.has_point(p):
				p.y -= lowering(Vector2(p.x,p.z))
				vertices[j] = p
		arrays[Mesh.ARRAY_VERTEX] = vertices
		result.add_surface_from_arrays(src.surface_get_primitive_type(i),arrays)
	return result
