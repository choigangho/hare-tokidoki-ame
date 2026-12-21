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
