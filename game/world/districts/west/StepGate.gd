extends RefCounted
## 흰 3층집 옆 돌계단(N365)의 어귀의 바닥과 막힘. 모양은 StepCorner.gd 가 짓고 계단은 QuayRise.gd 가 잇는다.
const AREA := Rect2(49.05,-34.,4.6,8.5)
const ORIGIN := Vector3(45.03,2.65,-25.42)
const FOOT := -2.18
# 분홍 차고 앞에 남은 옛 처마 밑 바닥을 새 문턱 높이로 덮는다.
const PINK := Rect2(33.05,-25.45,3.75,.5)
const PINK_LEVEL := 2.685
const LEFT := 6.60
const RIGHT := 7.98
const SOLID := [Rect2(4.93,-2.45,1.17,.62),Rect2(6.14,-2.54,.40,.42),Rect2(8.12,-2.54,.40,.42),
	Rect2(6.70,-2.06,.52,.10),Rect2(5.30,-.60,.08,.08),
	Rect2(3.,-9.,3.55,6.9),Rect2(8.10,-9.,1.,6.86)]

## 계단 앞 땅은 길을 따라 동쪽으로 조금 오른다.
static func ground(x: float) -> float:
	return lerpf(.07,.19,clampf((x-4.4)/4.2,0.,1.))

static func floor_at(flat: Vector2) -> float:
	var x := flat.x-ORIGIN.x
	var z := flat.y-ORIGIN.z
	if z>-.08 or x<4.0:
		return -INF
	if z<=FOOT:
		return -INF
	if x>6.1 and x<8.6 and z<FOOT+.36:
		return ORIGIN.y+.40
	if x>5.9 and x<8.62 and z<FOOT+.86:
		return ORIGIN.y+maxf(.20,ground(x)+.02)
	return ORIGIN.y+ground(x)

static func blocked(flat: Vector2) -> bool:
	var at := Vector2(flat.x-ORIGIN.x,flat.y-ORIGIN.z)
	if at.x<4.27 and at.y<-.1:
		return true
	for box: Rect2 in SOLID:
		if at.distance_to(at.clamp(box.position,box.end))<.21:
			return true
	return false
