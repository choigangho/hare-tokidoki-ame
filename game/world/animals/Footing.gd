class_name AnimalFooting extends RefCounted
## 새와 곤충이 내려앉거나 떠다닐 자리를 실제 보행 바닥에서 고른다.
const Walk := preload("res://player/Walk.gd")

## 바닥이 고르고 걸리는 것이 없으면 그 높이, 아니면 -INF.
static func flat(walker: Walk,at: Vector2) -> float:
	var h := walker.height_at(at)
	if not is_finite(h) or walker.near_obstacle(at):
		return -INF
	for d: Vector2 in [Vector2(.12,0),Vector2(-.12,0),Vector2(0,.12),Vector2(0,-.12)]:
		var side := walker.height_at(at+d)
		if not is_finite(side) or absf(side-h)>.03:
			return -INF
	return h

## want 둘레 radius 안에서 쓸 만한 자리를 가까운 것부터 most 개까지 모은다.
static func spots(walker: Walk,want: Vector2,radius: float,step: float,most: int) -> PackedVector3Array:
	var found := PackedVector3Array()
	for ring in range(floori(radius/step)+1):
		var turns := maxi(1,ring*6)
		for k in turns:
			var at := want+Vector2.from_angle(TAU*(k+.31*ring)/turns)*ring*step
			var h := flat(walker,at)
			if is_finite(h):
				found.append(Vector3(at.x,h,at.y))
				if found.size()>=most:
					return found
	return found

## 두 자리 사이가 끊기거나 막히지 않았는지 본다. rise 는 한 걸음에 허락하는 높이차다.
static func open(walker: Walk,a: Vector3,b: Vector3,stride: float,rise: float) -> bool:
	var from := Vector2(a.x,a.z)
	var to := Vector2(b.x,b.z)
	var n := maxi(1,ceili(from.distance_to(to)/stride))
	var last := a.y
	for k in range(1,n):
		var at := from.lerp(to,float(k)/n)
		var h := walker.height_at(at)
		if not is_finite(h) or absf(h-last)>rise or walker.near_obstacle(at):
			return false
		last = h
	return true
