extends RefCounted
## 전망 계단을 끝까지 오른 굽이(N070·N080)의 선과 높이. 모습은 LookoutBrow.gd가 그린다.
## s는 계단 맨 위에서 오르는 거리, d는 길 가운데에서 오른쪽(비탈 쪽)으로 잰 거리다.
## 옆선과 단 자리는 사진에서 읽었고, 바탕 높이는 구운 길과 같다.
const AREA := Rect2(123.6,-201.2,17.6,22.6)
const AXIS := [Vector3(139.37,49.01,-199.86),Vector3(139.02,49.11,-199.48),Vector3(138.55,49.22,-198.97),Vector3(138.05,49.33,-198.42),Vector3(137.56,49.45,-197.86),
	Vector3(137.12,49.58,-197.27),Vector3(136.80,49.71,-196.61),Vector3(136.57,49.85,-195.90),Vector3(136.37,49.98,-195.18),Vector3(136.17,50.13,-194.46),
	Vector3(135.94,50.29,-193.75),Vector3(135.66,50.47,-193.06),Vector3(135.33,50.65,-192.38),Vector3(134.98,50.83,-191.72),Vector3(134.62,51.00,-191.07),
	Vector3(134.26,51.17,-190.41),Vector3(133.90,51.35,-189.75),Vector3(133.55,51.53,-189.09),Vector3(133.19,51.69,-188.43),Vector3(132.83,51.84,-187.77),
	Vector3(132.47,51.97,-187.11),Vector3(132.11,52.10,-186.45),Vector3(131.75,52.24,-185.80),Vector3(131.37,52.40,-185.15),Vector3(130.94,52.58,-184.55),
	Vector3(130.45,52.77,-183.99),Vector3(129.93,52.95,-183.45),Vector3(129.40,53.12,-182.92),Vector3(128.86,53.27,-182.39),Vector3(128.31,53.43,-181.89),
	Vector3(127.73,53.59,-181.41),Vector3(127.13,53.77,-180.98),Vector3(126.51,53.96,-180.55),Vector3(125.90,54.15,-180.14),Vector3(125.36,54.32,-179.77)]
const STEP := .7347
const FROM := .02
const TO := 24.36
## 낮은 세 단과, 나무 옆에서 시작하는 긴 계단
const LOW := [8.62,9.04,9.46]
const HIGH := 15.10
const GOING := .66
const COUNT := 14
const LIFT := .025
const LAMP := Vector2(4.55,.46)
const TREE := Vector2(14.55,.42)

static func along(s: float) -> Vector3:
	var k := clampf(s/STEP,0.,AXIS.size()-1.001)
	var i := int(k)
	return (AXIS[i] as Vector3).lerp(AXIS[i+1],k-i)

static func right_of(s: float) -> Vector3:
	var way := along(s+.5)-along(s-.5)
	return Vector3(-way.z,0,way.x).normalized()

static func spot(s: float,d: float) -> Vector3:
	var p := along(s)+right_of(s)*d
	p.y = floor_level(s)
	return p

# 격자 비탈과 매끈한 옹벽이 바닥에 닿는 선. 양 끝에서는 구운 담 앞까지 물러난다.
static func foot(s: float) -> float:
	if s<4.2:
		return lerpf(1.34,.70,smoothstep(1.6,4.2,s))
	return .70+.60*smoothstep(13.,16.4,s)+.55*smoothstep(20.6,24.3,s)

static func rim(s: float) -> float:
	# 가로등 받침이 나온 데서는 조금 더 물러난다.
	return foot(s)-.52*smoothstep(3.7,4.15,s)+.12*smoothstep(4.95,5.3,s)

# 철망이 서는 바깥 선
static func net(s: float) -> float:
	return lerpf(-1.36,-1.68,smoothstep(.6,3.,s))

static func risers() -> Array:
	var list := LOW.duplicate()
	for k in COUNT:
		list.append(HIGH+k*GOING)
	return list

static func floor_level(s: float) -> float:
	var base := along(s).y+LIFT
	if s<LOW[0] or s>=TO:
		return base
	if s<HIGH:
		# 세 단 위에서는 덜 가파르게 이어져 다시 원래 비탈과 만난다.
		var top := along(LOW[0]).y+LIFT
		if s<LOW[2]:
			return top+(.13 if s<LOW[1] else .26)
		return maxf(base,top+.39+(s-LOW[2])*.10)
	var k := mini(floori((s-HIGH)/GOING),COUNT-1)
	return along(HIGH+(k+1)*GOING).y+LIFT

# 바닥 위 한 점의 (s, d). 굽이가 완만해 가장 가까운 토막이면 된다.
static func place(flat: Vector2) -> Vector2:
	var best := INF
	var found := Vector2(-1,INF)
	for i in AXIS.size()-1:
		var a := Vector2(AXIS[i].x,AXIS[i].z)
		var way := Vector2(AXIS[i+1].x,AXIS[i+1].z)-a
		var t := (flat-a).dot(way)/way.length_squared()
		if t<-.2 or t>1.2:
			continue
		var near := clampf(t,0.,1.)
		var off := flat-a-way*near
		if off.length_squared()<best:
			best = off.length_squared()
			found = Vector2((i+near)*STEP,off.length()*signf(way.x*off.y-way.y*off.x))
	return found

static func floor_at(flat: Vector2) -> float:
	var at := place(flat)
	if at.x<FROM or at.x>TO or at.y<net(at.x)-.12 or at.y>foot(at.x):
		return -INF
	return floor_level(at.x)

static func side(offset: Callable,from: float,to: float,gap: float) -> PackedVector3Array:
	var line := PackedVector3Array()
	var n := ceili(absf(to-from)/gap)
	for i in n+1:
		var s := lerpf(from,to,float(i)/n)
		line.append(spot(s,offset.call(s)))
	return line

static func bounds(hill: HareHill,source: PackedVector3Array) -> void:
	# 물길 앞 턱에서 막는다. 양 끝은 구운 담에 붙는다.
	var edge := PackedVector3Array([spot(1.6,1.62)])
	edge.append_array(side(rim,1.7,24.2,.8))
	edge.append(spot(24.6,2.9))
	hill.wall_boundary(edge)
	var post := PackedVector3Array()
	for k in 7:
		post.append(spot(TREE.x,TREE.y)+Vector3(cos(TAU*k/6.),0,sin(TAU*k/6.))*.14)
	hill.wall_boundary(post)
	hill.brow_net = net_path(source)
	hill.wall_boundary(hill.brow_net)

# 집 모서리에서 굽이를 돌아 계단 난간으로 이어지는 철망의 밑선
static func net_path(source: PackedVector3Array) -> PackedVector3Array:
	var line := side(net,17.6,.8,.7)
	for p: Vector3 in source:
		if p.x>140.4:
			line.append(p)
	return line
