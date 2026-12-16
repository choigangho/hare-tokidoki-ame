extends "res://world/nature/Glory.gd"
## 공원 남쪽. 낮은 측선 너머로 본선 열차의 옆모습이 보인다.
const CENTER := Vector3(-5,3.037,21.5)
const FACE := Vector3(.646,0,.76335)
const SIDE := Vector3(.76335,0,-.646)
const AXES := Basis(SIDE,Vector3.UP,FACE)
const REST := CENTER+Vector3.UP*1.218+FACE*.085
const VIEW := Vector3(19.5,4.23,47.)
const ZONE := Rect2(-8.1,18.7,6.5,6.)
# 수돗가에서 감나무를 끼고 돌아 그늘막 정면으로, 다시 승강장 옆 주택까지.
const PATH := [Vector2(-16.,3.02),Vector2(-15.5,7.86),Vector2(-13.2,12.5),
	Vector2(-10.49,17.14),Vector2(-8.94,21.14),Vector2(-7.17,23.9),
	Vector2(-5.66,24.4),Vector2(-3.38,23.67),Vector2(-.38,22.85),
	Vector2(5.53,21.09),Vector2(9.4,19.06),Vector2(12.07,16.19),
	Vector2(15.35,14.64),Vector2(20.53,13.27),Vector2(24.83,11.44),
	Vector2(27.27,10.03),Vector2(33.31,8.59),Vector2(37.61,7.21),
	Vector2(43.5,4.76),Vector2(49.22,2.19)]
const BEAM := "80573c"
const ANCHORS := [Vector2(-1.57,-.69),Vector2(1.57,-.69),Vector2(-1.57,1.19),Vector2(1.57,1.19)]

static func by_seat(eye: Vector3) -> bool:
	var d := eye-CENTER
	return absf(d.y-1.56)<.3 and absf(d.dot(SIDE))<1.08 and d.dot(FACE)>.39 and d.dot(FACE)<1.42

static func blocked(p: Vector2) -> bool:
	var local := AXES.transposed()*(Vector3(p.x,0,p.y)-CENTER)
	if absf(local.x)<1.034 and absf(local.z)<.46:
		return true
	for post: Vector2 in ANCHORS:
		if Vector2(local.x,local.z).distance_squared_to(post)<.39*.39:
			return true
	return false

static func floor_at(p: Vector2,ground: float) -> float:
	var local := AXES.transposed()*(Vector3(p.x,0,p.y)-CENTER)
	if absf(local.x)<1.86 and absf(local.z-.25)<1.36:
		return CENTER.y
	return ground

func build_shade(wood: Texture2D) -> void:
	transform = Transform3D(AXES,CENTER)
	var seat := preload("res://world/districts/hillside/RidgeSeat.gd").new()
	add_child(seat)
	seat.build(wood)
	seat.transform = Transform3D.IDENTITY
	leaves.rng.seed = 9507
	for i in 8:
		for j in 6:
			piece(Vector3((i-3.5)*.465,-.103,.25+(j-2.5)*.453),Vector3(.46,.206,.448),"a29681" if (i+j*3)%5 else "988e7c")
	for post: Vector2 in ANCHORS:
		var foot := Vector3(post.x,0,post.y)
		piece(foot+Vector3.UP*.106,Vector3(.287,.215,.287),"918a7c")
		piece(foot+Vector3.UP*1.244,Vector3(.142,2.298,.142),BEAM)
		piece(foot+Vector3.UP*.246,Vector3(.159,.113,.159),FRAME)
		span(foot+Vector3.UP*1.941,foot+Vector3.UP*2.36-Vector3.RIGHT*signf(post.x)*.403,.09,.093,WOOD)
		climb(foot+Vector3(.064*signf(post.x),.12,.065),2.38,0.,int(6+post.y+post.x))
	for z: float in [-.69,1.19]:
		piece(Vector3(0,2.389,z),Vector3(4.23,.173,.143),BEAM)
	for i in range(-7,8):
		piece(Vector3(i*.264,2.529,.25),Vector3(.084,.12,2.966),WOOD)
	var rng := leaves.rng
	for j in 10:
		var last := Vector3(-1.99,2.59,j*.294-1.08)
		for i in 31:
			var t := i/30.
			var at := Vector3(-1.99+3.98*t,2.611+.043*sin(6.*t+j),j*.294-1.08+.09*sin(j+12.*t))
			if i>0:
				span(last,at,.016,.016,GREEN)
			last = at
			if j>6 and absf(at.x)<.83 and rng.randf()<.72:
				continue
			for side: float in [-1.,1.]:
				var tip := at+Vector3(side*.032,rng.randf_range(-.043,.082),side*.061)
				var tint := Color("3e6739").lerp(Color("a2ba58"),rng.randf()*.92)
				heart(tip,rng.randf_range(.16,.301),tint,side,side*rng.randf_range(.56,1.44))
	finish_vines()
	finish_parts()

# 서쪽의 직선 경계부터 측선 옆 보행 지도의 끝을 따라간다.
static func border(height_at: Callable) -> PackedVector3Array:
	var points := PackedVector3Array()
	for j in range(-13,32):
		var x := j*2.
		var z := minf(27.52,minf(27.48-.443*x,29.15-.5*x))
		var y: float = height_at.call(Vector2(maxf(x,-24.),z-.32))
		if not is_finite(y):
			y = 2.94
		points.append(Vector3(x,y,z))
	# 세 번째 측선이 시작되는 지점에서는 그 끝을 감싸고 지하도 쪽으로 돌아간다.
	for p: Vector2 in [Vector2(61.42,-3.79),Vector2(62.58,-5.87)]:
		points.append(Vector3(p.x,height_at.call(p),p.y))
	for j in 11:
		var x := 64.+2.*j
		var z := 27.67-x*.543
		points.append(Vector3(x,height_at.call(Vector2(x,z-.19)),z))
	points.append(Vector3(85.82,3.18,-19.07))
	points.append(Vector3(87.32,3.20,-19.94))
	points.append(Vector3(86.73,3.20,-21.21))
	return points

static func verge(points: PackedVector3Array,height_at: Callable) -> Array:
	var plants := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 62519
	for i in range(1,points.size()):
		var a := points[i-1]
		var b := points[i]
		for j in 7:
			var p := a.lerp(b,(j+rng.randf())/7.)
			p += (b-a).cross(Vector3.DOWN).normalized()*rng.randf_range(.19,.67)
			var y: float = height_at.call(Vector2(p.x,p.z))
			if not is_finite(y):
				continue
			var kind := "meadow" if j%3 else "sedge"
			if i in [3,4,8,9,20,21,31,32,39,55,56,57] and j%2:
				kind = "ajisai"
			plants.append([kind,p.x,y-.041,p.z,rng.randf_range(.58,1.17),rng.randf()*TAU])
	for anchor: Vector2 in [Vector2(-7.,22.9),Vector2(-4.,19.32),Vector2(-7.04,21.67),Vector2(-3.23,20.1)]:
		for j in 8:
			var p := anchor+Vector2.from_angle(j*2.4)*(.13+j*.065)
			var y: float = height_at.call(p)
			plants.append(["ajisai" if j<3 else "sedge",p.x,y-.04,p.y,.65+.32*rng.randf(),j*1.45])
	# 모서리마다 같은 간격으로 심지 않고 맨땅이 드러나는 구간을 남긴다.
	for i in [1,2,3,4,5,9,10,12,13,15,16,17]:
		var start: Vector2 = PATH[i-1]
		var end: Vector2 = PATH[i]
		var normal := start.direction_to(end).orthogonal()
		for j in 19:
			var t := .12+.69*rng.randf()
			var at := start.lerp(end,t)+normal*(1.12+rng.randf()*.69)*(-1. if i%3 else 1.)
			var y: float = height_at.call(at)
			if is_finite(y) and not ZONE.has_point(at) and at.distance_to(Vector2(-19.58,5.53))>1.:
				plants.append(["meadow" if j%4 else "sedge",at.x,y-.023,at.y,rng.randf_range(.47,.79),rng.randf()*TAU])
	return plants
