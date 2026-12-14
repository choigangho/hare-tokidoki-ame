class_name Bridge12 extends "res://Structure12.gd"
## 학교 쪽 길의 끝에서 상점길 쪽으로 +X, 상점길을 따라 내려가는 계단은 +Z.
## 실제 지도는 육교 중심선만 제공한다. 계단과 지주 위치는 양쪽 길의 높이에 맞춘 설계다.
const TOP := 9.58
const LOW := 3.46
const HALF := 1.10
const RISERS := 18
const RUN := 5.22
const REST := 1.60
const TURN := HALF+RUN
const END := TURN+REST+RUN
const PAINT := "78978d"
const SHADE := "496861"
const RIM := "d9d3bc"
const SLAB := "a29b89"
const DARK := "4f534e"
const CONCRETE := "b4ad9a"
var length := 0.0

func build(record: Dictionary) -> void:
	var a: Array = record.pts[0]
	var b: Array = record.pts[-1]
	position = Vector3(a[0],0,-float(a[1]))
	var axis := Vector3(b[0],0,-float(b[1]))-position
	length = axis.length()
	axis = axis.normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	deck()
	stairs()
	finish_parts()

func fence(a: Vector3,b: Vector3) -> void:
	span(a+Vector3.UP*0.06,b+Vector3.UP*0.06,0.115,0.13,PAINT)
	span(a+Vector3.UP*1.13,b+Vector3.UP*1.13,0.068,0.058,RIM)
	span(a+Vector3.UP*0.25,b+Vector3.UP*0.25,0.042,0.041,PAINT)
	var intervals := ceili(a.distance_to(b)/1.52)
	for i in range(intervals*10+1):
		var p := a.lerp(b,float(i)/(intervals*10))
		if i%10 == 0:
			piece(p+Vector3.UP*0.565,Vector3(0.058,1.13,0.058),PAINT)
			piece(p+Vector3.UP*0.155,Vector3(0.09,0.06,0.09),SHADE)
		else:
			piece(p+Vector3.UP*0.68,Vector3(0.017,0.88,0.017),PAINT)

func pier(x: float,z: float,h: float) -> void:
	piece(Vector3(x,(h+2.0)/2,z),Vector3(0.46,h-2.0,0.46),PAINT)
	piece(Vector3(x,2.94,z),Vector3(0.72,1.78,0.72),CONCRETE)
	piece(Vector3(x,h-0.17,z),Vector3(0.55,0.34,2.28),SHADE)
	for side: float in [-1,1]:
		span(Vector3(x,h-1.14,z),Vector3(x,h-0.22,z+side*0.96),0.21,0.22,PAINT)

func deck() -> void:
	var far := length+HALF
	piece(Vector3((far+0.28)/2,TOP-0.112,0),Vector3(far-0.28,0.224,2.24),SLAB)
	for side: float in [-1,1]:
		var z := side*HALF
		var last := far if side < 0 else length-HALF
		fence(Vector3(0.60,TOP,z),Vector3(last,TOP,z))
		piece(Vector3(far/2+0.36,TOP-0.374,z*0.86),Vector3(far-0.72,0.48,0.105),PAINT)
		piece(Vector3(far/2+0.36,TOP-0.615,z*0.86),Vector3(far-0.72,0.048,0.28),SHADE)
		for j in range(1,20):
			piece(Vector3(1.50*j,TOP-0.37,z*0.92),Vector3(0.055,0.46,0.085),SHADE)
	fence(Vector3(far,TOP,-HALF),Vector3(far,TOP,HALF))
	for j in range(1,10):
		piece(Vector3(j*3,TOP+0.002,0),Vector3(0.022,0.005,2.07),DARK)
	for x: float in [2.8,14.45,length]:
		pier(x,0,TOP-0.635)

func stairs() -> void:
	var middle := (TOP+LOW)*0.5
	var rise := (TOP-LOW)/(2*RISERS)
	var tread := RUN/RISERS
	piece(Vector3(length,middle-0.12,TURN+REST/2),Vector3(2.22,0.24,REST),SLAB)
	var center := Vector3(length,middle-0.25,TURN+REST/2)
	piece(center,Vector3(2.24,0.35,0.46),SHADE)
	piece(Vector3(length,(middle+1.7)/2,center.z),Vector3(0.48,middle-2.25,0.48),PAINT)
	piece(Vector3(length,3.1,center.z),Vector3(0.68,1.56,0.68),CONCRETE)
	for flight in range(2):
		var z := HALF+flight*(RUN+REST)
		var high := TOP if flight == 0 else middle
		for i in range(RISERS):
			var h := high-(i+1)*rise
			var pos := Vector3(length,h,z+(i+0.5)*tread)
			piece(pos-Vector3.UP*0.10,Vector3(2.11,0.2,tread),CONCRETE)
			piece(pos+Vector3(0,0.002,0.113),Vector3(2.08,0.007,0.034),DARK)
		for side: float in [-1,1]:
			var x := length+side*HALF
			var a := Vector3(x,high,z)
			var b := Vector3(x,high-RISERS*rise,z+RUN)
			fence(a,b)
			span(a-Vector3.UP*0.17,b-Vector3.UP*0.17,0.14,0.42,PAINT)
			if flight == 0:
				fence(b,b+Vector3.BACK*REST)
				span(b-Vector3.UP*0.16,b+Vector3.BACK*REST-Vector3.UP*0.16,0.14,0.38,PAINT)

func step_height(z: float) -> float:
	var progress := clampf(z-HALF,0,RUN)+clampf(z-TURN-REST,0,RUN)
	return lerpf(TOP,LOW,progress/(RUN*2))

func floor_for(flat: Vector2, feet: float, ground: float) -> float:
	var local := to_local(Vector3(flat.x,0,flat.y))
	var x := local.x
	var z := local.z
	if x < -0.2 or x > length+1.5 or z < -1.6 or z > END+0.2:
		return ground
	var on_deck := absf(z)<HALF-0.23 and x>=0.25 and x<=length+HALF-0.23
	var on_steps := absf(x-length)<HALF-0.23 and z>=0.8 and z<=END
	var upper := step_height(z) if on_steps else TOP
	if (on_deck or on_steps) and absf(feet-upper)<=0.30:
		return upper
	# 2층 길 바로 아래를 지나는 차도는 독립된 높이를 유지한다.
	if absf(x-length)<HALF+0.18 and z>HALF and z<END and step_height(z)-feet<2.25:
		return -INF
	if absf(z)<0.52 and (absf(x-14.45)<0.52 or absf(x-length)<0.52):
		return -INF
	if absf(x-length)<0.53 and absf(z-TURN-REST/2)<0.53:
		return -INF
	return ground
