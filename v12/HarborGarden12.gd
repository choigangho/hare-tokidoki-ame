extends "res://Structure12.gd"
## 헌책방 골목이 해안도로와 만나는 수국밭. 좌표는 바닷길 중심선의 높이를 따른다.
const TREES := [["kusu",277.92,2.12,-26.0,1.06,1.7],["kaki",270.35,2.03,-24.36,.66,2.3]]
const EDGE := [Vector3(275.97,2.10,-21.98),Vector3(275.69,2.11,-22.95),
	Vector3(274.99,2.14,-25.87),Vector3(274.52,2.17,-27.83),Vector3(274.06,2.21,-29.78)]
const TONES := ["8f8877","99917e","817f72","a69e8b"]

const RAIL_A := Vector3(272.534,3.05,-30.589)+Vector3(.98,0,-.2)*.109-Vector3(.2,0,.98)*.059
const RAIL_B := RAIL_A+Vector3(.98,0,-.2)*.81-Vector3.UP*.592
const RAIL_BACK := RAIL_A-Vector3(.98,0,-.2)*.92

static func blocked(at: Vector2) -> bool:
	if at.x<271.3 or at.x>273.8 or at.y< -31.18 or at.y> -30.1:
		return false
	var first := Vector2(RAIL_BACK.x,RAIL_BACK.z)
	var last := Vector2(RAIL_B.x,RAIL_B.z)
	return Geometry2D.get_closest_point_to_segment(at,first,last).distance_squared_to(at)<.25*.25

func build() -> void:
	for side: int in [-1,1]:
		var shift := Vector3(.973,0,-.231)*side*1.48
		var near_end: Vector3 = EDGE[0]+shift
		if side<0:
			near_end += Vector3(.20,-.008,.60)
		else:
			near_end += Vector3(-.055,.002,-.23)
		var prev := near_end
		for i in range(1,EDGE.size()):
			var next: Vector3 = EDGE[i]+shift
			border(prev,next,i)
			prev = next
		if side<0:
			border(prev,Vector3(272.34,2.23,-30.57),5)
		else:
			border(prev,Vector3(274.43,2.306,-34.55),5)
		var turn := Vector3(.866,0,-.5)*side
		border(near_end,near_end+turn*(4.2 if side<0 else 2.4),0)
	porch()
	finish_parts()

func porch() -> void:
	# B2568 바다 쪽 현관의 기존 네 단. 손잡이가 마지막 단에서 보행로 쪽으로 나오지 않게 한다.
	var side := Vector3(.98,0,-.2)
	var face := Vector3(.2,0,.98)
	var frame := Basis(side,Vector3.UP,face)
	# 디딤판 밑으로 기존 돌담과 골목 사이의 빈틈이 드러나지 않게 기초를 내린다.
	for i in range(4):
		var top := Vector3(272.534,3.05,-30.589)+side*(.135+.27*i)-face*.45
		top.y -= .1973*i+.022
		var depth := top.y-1.94
		piece(top-Vector3.UP*depth*.5,Vector3(.269,depth,.894),"817f72",frame)
	var paint := "48635e"
	for point: Vector3 in [RAIL_BACK,RAIL_A,RAIL_B]:
		piece(point+Vector3.UP*.424,Vector3(.043,.855,.043),paint,frame)
		piece(point+Vector3.UP*.017,Vector3(.092,.035,.092),"79766b",frame)
	for h: float in [.42,.854]:
		var lift := Vector3.UP*h
		span(RAIL_BACK+lift,RAIL_A+lift,.045,.045,paint)
		span(RAIL_A+lift,RAIL_B+lift,.045,.045,paint)
	var flowers := preload("res://Border12.gd").new().build(true)
	for j in range(2):
		var pot := MeshInstance3D.new()
		pot.mesh = flowers
		pot.position = RAIL_BACK+side*(.19+.33*j)-face*.16
		pot.scale = Vector3.ONE*(.49 if j!=1 else .62)
		pot.rotation.y = j*1.8
		add_child(pot)

func border(a: Vector3,b: Vector3,seed_index: int) -> void:
	var count := maxi(1,roundi(a.distance_to(b)/.54))
	span(a-Vector3.UP*.09,b-Vector3.UP*.09,.145,.35,"645e53")
	for j in range(count):
		var p := a.lerp(b,float(j)/count)
		var q := a.lerp(b,float(j+1)/count)
		var axis := (q-p).normalized()
		var lift := Vector3.UP*(.042+.004*sin(j+seed_index))
		span(p+axis*.007+lift,q-axis*.007+lift,.168,.207,TONES[(j+seed_index)%4])
		span(p+axis*.009+lift,q-axis*.009+lift,.154,.222,TONES[(j+seed_index)%4])
