extends Node3D
## 서부 능선 산책길(N042·N039·N038·F125·N041)의 소품. 모양은 tools/mesh/street_crest.py 가 만든다.
## 석축·집·담·바닥은 건물 쪽 파일이 맡고, 여기서는 붙이거나 세우는 물건만 놓는다.
## 산책길 바닥 가운데 줄. 서쪽 아래에서 돌계단 앞까지다.
const LANE := [Vector3(56.,88.62,-227.3),Vector3(62.2,89.95,-228.05),Vector3(66.2,90.95,-228.55),Vector3(69.3,91.75,-229.05),Vector3(72.,92.3,-230.),Vector3(73.9,92.6,-232.2),Vector3(74.,92.8,-236.4)]
## 난간 두 줄. 사이의 틈으로 비탈을 손보러 내려간다.
const RAIL_WEST := [Vector2(56.25,-225.6),Vector2(62.4,-226.5),Vector2(66.4,-227.),Vector2(69.6,-227.5)]
const RAIL_EAST := [Vector2(71.3,-227.94),Vector2(72.3,-228.2),Vector2(74.,-229.),Vector2(76.,-230.14)]
## 관은 기둥 앞쪽(길 쪽)으로 이만큼 나와 물린다.
const RAIL_OUT := .058
const POST_GAP := 2.
## 가로등 받침 윗면의 높이
const PLINTH := .62
## 철문의 아래 두 끝(왼쪽, 오른쪽)
const DOOR_LEFT := Vector3(75.24,92.95,-238.28)
const DOOR_RIGHT := Vector3(75.75,92.95,-237.4)
## 울타리 끝의 계량기 기둥과 비탈의 전봇대, 노란 버팀줄의 발
const METER_POLE := Vector2(76.25,-229.95)
const HIGH_POLE := Vector2(76.4,-227.)
## 석등을 얹은 턱의 윗면, 언덕 위아래 전봇대, 이층집 처마의 전선 고리
const LEDGE := Vector3(68.35,96.24,-243.5)
const UP_POLE := Vector3(63.5,96.5,-258.)
const DOWN_POLE := Vector3(84.,80.2,-206.)
const EAVE := Vector3(77.4,98.7,-241.2)
const GUY := Vector2(74.1,-228.8)
var gear: HareStreetProps
var feet: Array[Vector3] = []
var floor_at: Callable

func build(height: Callable,climb: Callable) -> void:
	floor_at = height
	gear = HareStreetProps.new()
	gear.name = "StoneGear"
	add_child(gear)
	lamps()
	rail(gear,posts(RAIL_WEST),[2,5,6])
	rail(gear,posts(RAIL_EAST),[0,1])
	poles()
	fence_end()
	door()
	shed()
	slope()
	wall_green()
	barbs(climb)
	gear.finish()

func turned(at: Vector3,yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw),at)

## 앞(+Z)이 out 을 보게 세운다.
func facing(at: Vector3,out: Vector3) -> Transform3D:
	return turned(at,atan2(out.x,out.z))

# 걷는 바닥이 없는 길가는 가장 가까운 산책길 높이로 본다.
func ground(at: Vector2) -> Vector3:
	var y: float = floor_at.call(at)
	return Vector3(at.x,y if is_finite(y) else lane_level(at),at.y)

func lane_level(at: Vector2) -> float:
	var best := INF
	var level := 0.
	for i in LANE.size()-1:
		var a: Vector3 = LANE[i]
		var c: Vector3 = LANE[i+1]
		var way := Vector2(c.x-a.x,c.z-a.z)
		var t := clampf((at-Vector2(a.x,a.z)).dot(way)/way.length_squared(),0.,1.)
		var far := at.distance_to(Vector2(a.x,a.z)+way*t)
		if far<best:
			best = far
			level = lerpf(a.y,c.y,t)
	return level

func lamps() -> void:
	# 등은 길 가운데 위로 뻗는다.
	for q: Array in [[Vector2(71.4,-233.1),Vector2(.80,.60)],[Vector2(65.4,-230.2),Vector2(.12,.99)],[Vector2(56.8,-229.3),Vector2(.12,.99)]]:
		var at := Vector3(q[0].x,lane_level(q[0]),q[0].y)
		var arm: Vector2 = q[1]
		var stand := turned(at,-atan2(arm.y,arm.x))
		gear.put("lane_lamp_plinth",stand)
		gear.put("lane_lamp_cast",stand*Transform3D(Basis.IDENTITY,Vector3.UP*PLINTH))
		feet.append(at)

## 꺾인 줄을 따라 기둥 자리를 2 m 안팎으로 고르게 나눈다.
func posts(line: Array) -> Array[Vector3]:
	var run := 0.
	for i in line.size()-1:
		run += line[i].distance_to(line[i+1])
	var count := maxi(1,roundi(run/POST_GAP))
	var out: Array[Vector3] = []
	for k in count+1:
		var left := run*k/count
		var at: Vector2 = line[-1]
		for i in line.size()-1:
			var part: float = line[i].distance_to(line[i+1])
			if left<=part:
				at = line[i].lerp(line[i+1],left/part)
				break
			left -= part
		out.append(Vector3(at.x,lane_level(at),at.y))
	return out

## 흰 쇠관 난간. points 는 기둥이 서는 바닥의 자리이고, 길은 가는 방향의 왼쪽에 있다.
## rusty 는 윗관을 녹슨 것으로 바꿀 칸의 번호다.
static func rail(to: HareStreetProps,points: Array[Vector3],rusty: Array = []) -> void:
	for i in points.size():
		var way := points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]
		var face := Vector3(way.x,0,way.z).normalized().cross(Vector3.DOWN)
		to.put("lane_walk_post",Transform3D(Basis(Vector3.UP.cross(face),Vector3.UP,face),points[i]))
	for i in points.size()-1:
		var step := points[i+1]-points[i]
		var out := Vector3(step.x,0,step.z).normalized().cross(Vector3.DOWN)
		# 관은 기울이되 기둥에 물리는 높이는 그대로다. 길이만 x 로 늘인다.
		to.put("lane_walk_rail_rust" if i in rusty else "lane_walk_rail",Transform3D(Basis(-step*.5,Vector3.UP,out),points[i+1]+out*RAIL_OUT))

func poles() -> void:
	# 계량기는 돌계단 앞을 본다.
	var foot := ground(METER_POLE)
	feet.append(foot)
	# 기둥은 길보다 낮은 비탈에 박혀 계량기가 눈높이 아래로 온다.
	foot.y -= .72
	var meter := facing(foot,Vector3(-.90,0,-.44))
	gear.put("lane_pole_service",meter)
	var high := Vector3(HIGH_POLE.x,lane_level(HIGH_POLE)-1.2,HIGH_POLE.y)
	for key: String in ["pole","pole_trans_one"]:
		gear.put(key,turned(high,.35))
	# 버팀줄 덮개는 전봇대 쪽으로 기운다.
	var low := ground(GUY)
	feet.append(low)
	var top := high+Vector3.UP*8.6
	var lean := low.direction_to(top)
	var side := lean.cross(Vector3.FORWARD).normalized()
	gear.put("lane_guy_yellow",Transform3D(Basis(side,lean,side.cross(lean)),low))
	gear.wire(low+lean*2.3,top,.02,.012)
	hill_wires(high)
	gear.wire(meter*Vector3(.12,6.24,0),high+Vector3.UP*7.4,.25,.014)
	gear.wire(meter*Vector3(-.12,6.24,0),high+Vector3.UP*7.1,.30,.014)
	gear.wire(meter*Vector3(.24,2.76,.16),high+Vector3.UP*6.1,.55,.016)

func fence_end() -> void:
	# 앞바퀴를 울타리에 붙여 세운 오토바이. 짐 상자는 빈터 쪽 짐받이에 얹는다.
	var at := ground(Vector2(75.15,-230.95))
	var ride := turned(at,atan2(.5,.85))
	gear.put("scooter",ride,"0f1113")
	gear.put("lane_scooter_box",ride*Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(-.78,.80,0)))
	feet.append(at)
	# 블록 기둥에 걸린 나무판과 동백 판
	var a := Vector3(76.25,0,-236.6)
	var c := Vector3(75.78,0,-237.35)
	var out := (c-a).normalized().cross(Vector3.UP)
	if out.x>0.:
		out = -out
	var pillar := facing(a.lerp(c,.5),out)
	gear.put("lane_wood_oval",pillar*Transform3D(Basis.IDENTITY,Vector3(.14,94.36,.01)))
	gear.put("lane_plate_camellia",pillar*Transform3D(Basis.IDENTITY,Vector3(-.21,94.27,.01)))

func door() -> void:
	var way := DOOR_RIGHT-DOOR_LEFT
	var out := way.normalized().cross(Vector3.UP)
	var at := facing(DOOR_LEFT.lerp(DOOR_RIGHT,.5),out)
	gear.put("lane_door_brown",at.scaled_local(Vector3(way.length()/.98,.94,1.)))
	gear.put("lane_cord_red",at*Transform3D(Basis.IDENTITY,Vector3(way.length()*.5-.06,1.86,.05)))
	gear.put("lane_bird_box",facing(Vector3(74.8,94.45,-239.05),out))

func shed() -> void:
	gear.put("lane_round_dormer",facing(Vector3(79.9,96.2,-233.7),Vector3.LEFT))

func slope() -> void:
	var lid := ground(Vector2(73.6,-236.2))
	gear.put("lane_lid_twohole",turned(lid,.2))
	# 석등은 석축 밑 수로를 건너지른 턱 위에 놓인다.
	var ledge := turned(LEDGE,.12)
	gear.put("lane_lantern_ledge",ledge)
	gear.put("lane_stone_lantern_box",ledge*turned(Vector3(-.12,.03,0),.10))

## 큰 석축 남쪽 면에 붙이는 자리. x 는 동쪽, y 는 높이다. 면은 위로 갈수록 뒤로 기운다.
func on_wall(x: float,y: float) -> Transform3D:
	var south := Vector3(.161,0,.987)
	var lean := .62*(1.-clampf((y-88.)/9.3,0.,1.))+.10
	var at := Vector3(x,y,-(232.2+(x-56.6)*.1633))+south*lean
	return facing(at,south)*Transform3D(Basis(Vector3.RIGHT,-.066),Vector3.ZERO)

func wall_green() -> void:
	# 가로 자리, 크기, 높이, 석축에서 떨어진 거리
	for q: Array in [[64.6,1.15,.62,0.],[66.8,1.35,.66,0.],[69.,1.25,.60,0.],[65.8,1.05,.34,1.],[68.,1.1,.36,1.]]:
		var foot := on_wall(q[0],lane_level(Vector2(q[0],-232.))+q[2])
		foot.origin += Vector3(.161,0,.987)*q[3]
		gear.put("lane_squash_mound",facing(foot.origin,foot.basis.z*Vector3(1,0,1)).scaled_local(Vector3.ONE*q[1]))
	for q: Array in [[68.2,1.12,.45],[70.2,.92,.5],[65.6,.62,.5]]:
		gear.put("lane_squash_climb",on_wall(q[0],lane_level(Vector2(q[0],-232.))+q[2]).scaled_local(Vector3(q[1],q[1],1.)))
	for q: Array in [[61.4,91.2,1.],[60.2,90.9,.72],[57.7,90.2,.95]]:
		gear.put("lane_creeper_dry",on_wall(q[0],q[1]).scaled_local(Vector3(q[2],q[2],1.)))

## 언덕 위아래 전봇대로 이어지는 전선과 이층집 처마로 드는 전선
func hill_wires(high: Vector3) -> void:
	var here := turned(high,.35)
	for q: Array in [[UP_POLE,.42],[DOWN_POLE,.30]]:
		var there := turned(q[0],q[1])
		gear.put("pole",there)
		gear.link(here,there)
	var drop := high+Vector3(-.1,6.3,0)
	for q: Array in [[Vector3(0,0,0),.50,.018],[Vector3(.05,-.35,.05),.72,.013]]:
		gear.wire(drop+q[0],EAVE+q[0],q[1],q[2])
	# 처마 쪽으로 드는 전선의 이음함
	var near := drop.lerp(EAVE,.16)-Vector3.UP*4.*.5*.16*.84
	var half := drop.direction_to(EAVE)*.16
	gear.pipe([near-half,near+half],.045,"232426",false,10)

## 블록담 위 쇠막대에 친 가시철사 세 줄. climb 은 StoneRidge.climb_at 이다.
func barbs(climb: Callable) -> void:
	var tops: Array[Vector3] = []
	for k in 8:
		var t := .055+.109*k
		var a: Vector2 = climb.call(t)[1]
		var level := lerpf(92.8,100.43,t+.02725)
		tops.append(Vector3(a.x+.07,snappedf(level+1.42,.2)+.55,-a.y))
	for i in tops.size()-1:
		for down: float in [.02,.17,.32]:
			var a := tops[i]-Vector3.UP*down
			var c := tops[i+1]-Vector3.UP*down
			var way := a.direction_to(c)
			gear.wire(a,c,.025,.0045)
			gear.wire(a+Vector3.UP*.006,c+Vector3.UP*.004,.020,.0035)
			var count := int(a.distance_to(c)/.13)
			for n in range(1,count):
				var p := a.lerp(c,float(n)/count)-Vector3.UP*4.*.022*float(n)/count*(1.-float(n)/count)
				var prick := (Vector3.UP+way.cross(Vector3.UP)*(1. if n%2 else -1.)).normalized()*.016
				gear.wire(p-prick,p+prick,0.,.0035)
