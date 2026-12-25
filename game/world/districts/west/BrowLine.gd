extends RefCounted
## 전망 계단을 끝까지 오른 굽이(N070·N080)의 선과 높이. 모습은 LookoutBrow.gd가 그린다.
## s는 계단 맨 위에서 오르는 거리, d는 길 가운데에서 오른쪽(비탈 쪽)으로 잰 거리다.
## 옆선과 단 자리는 사진에서 읽었고, 바탕 높이는 구운 길과 같다.
const AREA := Rect2(123.6,-201.2,17.6,22.6)
const AXIS := [Vector3(139.46,49.01,-197.29),Vector3(139.08,49.13,-196.71),Vector3(138.68,49.25,-196.14),Vector3(138.27,49.38,-195.58),Vector3(137.86,49.54,-195.02),
	Vector3(137.58,49.69,-194.39),Vector3(137.41,49.82,-193.72),Vector3(137.22,49.95,-193.05),Vector3(136.96,50.09,-192.41),Vector3(136.64,50.25,-191.80),
	Vector3(136.32,50.40,-191.18),Vector3(136.03,50.54,-190.55),Vector3(135.75,50.68,-189.92),Vector3(135.49,50.83,-189.28),Vector3(135.25,50.99,-188.63),
	Vector3(135.02,51.15,-187.98),Vector3(134.76,51.29,-187.33),Vector3(134.48,51.42,-186.70),Vector3(134.16,51.54,-186.08),Vector3(133.80,51.67,-185.49),
	Vector3(133.42,51.82,-184.91),Vector3(133.01,51.99,-184.36),Vector3(132.55,52.17,-183.84),Vector3(132.03,52.36,-183.39),Vector3(131.46,52.56,-182.99),
	Vector3(130.85,52.74,-182.65),Vector3(130.23,52.93,-182.36),Vector3(129.58,53.10,-182.10),Vector3(128.93,53.27,-181.87),Vector3(128.28,53.45,-181.62),
	Vector3(127.67,53.61,-181.31),Vector3(127.08,53.79,-180.94),Vector3(126.51,53.96,-180.55),Vector3(125.93,54.14,-180.16),Vector3(125.36,54.32,-179.77)]
const STEP := 0.6930
const FROM := .02
const TO := 23.13
## 격자 비탈 앞의 낮은 턱 하나와, 나무 옆에서 시작하는 긴 계단. 가로등·나무·격자는 두 사진에서 함께 잰 자리다.
const LOW := [11.1]
const HIGH := 14.95
const GOING := .73
const COUNT := 11
const LIFT := .025
const LAMP := Vector2(7.54,.46)
const TREE := Vector2(15.1,.50)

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
	return .70+.60*smoothstep(11.6,15.,s)+.55*smoothstep(19.3,23.,s)

static func rim(s: float) -> float:
	# 가로등 받침이 나온 데서는 조금 더 물러난다.
	return foot(s)-.52*smoothstep(LAMP.x-.85,LAMP.x-.4,s)+.12*smoothstep(LAMP.x+.4,LAMP.x+.75,s)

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
		# 턱 위에서는 덜 가파르게 이어져 계단 앞에서 원래 비탈과 만난다.
		return maxf(base,along(LOW[0]).y+LIFT+.13+(s-LOW[0])*.165)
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
	edge.append_array(side(rim,1.7,22.8,.8))
	edge.append(spot(23.2,2.9))
	hill.wall_boundary(edge)
	var post := PackedVector3Array()
	for k in 7:
		post.append(spot(TREE.x,TREE.y)+Vector3(cos(TAU*k/6.),0,sin(TAU*k/6.))*.14)
	hill.wall_boundary(post)
	hill.brow_net = net_path(source)
	hill.wall_boundary(hill.brow_net)

# 집 모서리에서 굽이를 돌아 계단 난간으로 이어지는 철망의 밑선
static func net_path(source: PackedVector3Array) -> PackedVector3Array:
	var line := side(net,15.6,.8,.7)
	for p: Vector3 in source:
		if p.x>140.4:
			line.append(p)
	return line
