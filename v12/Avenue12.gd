class_name Avenue12 extends "res://Structure12.gd"
## 건널목부터 육교 너머까지. 도로 중심은 지도 좌표, 차선과 거리 시설 배치는 연출이다.
const Walk := preload("res://Walk12.gd")
const PAINT := "d7d3bc"
const STEEL := "626963"
var line := PackedVector3Array()
var sides := PackedVector3Array()

func build(roads: Array, walker: Walk) -> void:
	var west := PackedVector3Array()
	var east := PackedVector3Array()
	for road: Dictionary in roads:
		var pts: Array = road.pts
		if pts.is_empty() or walker.point(pts[0]).distance_to(Vector3(242.28,3.34,-79.08))>0.05:
			continue
		var end := walker.point(pts[-1])
		var branch := PackedVector3Array()
		for p: Array in pts:
			branch.append(walker.point(p))
		if end.distance_to(Vector3(199.83,3.12,-45.39))<0.05:
			west = branch
		elif end.distance_to(Vector3(294.82,4.06,-114.11))<0.05:
			east = branch
	if west.size()!=55 or east.size()!=64:
		push_warning("[town12] 큰길 중심선 변경. 교차로와 육교 위치 확인 필요")
		return
	west.reverse()
	line = west
	line.append_array(east.slice(1))
	for i in range(line.size()):
		var tangent := line[mini(i+1,line.size()-1)]-line[maxi(0,i-1)]
		sides.append(tangent.cross(Vector3.DOWN).normalized())
	for i in range(6,line.size()-1):
		var junction := i>=44 and i<63
		if not junction:
			strip(i,0,0.13,0.011,0.014,"cf963e")
		for sign_side: float in [-1,1]:
			if sign_side<0 and junction:
				continue
			strip(i,sign_side*3.83,0.12,0.011,0.014,PAINT)
			strip(i,sign_side*4.16,0.38,0.003,0.016,"88867c")
			strip(i,sign_side*4.44,0.19,0.026,0.103,"b2ae9e")
			if i%6==2:
				var mid := point_at(i,sign_side*4.16)
				var next := point_at(i+1,sign_side*4.16)
				span(mid,mid.lerp(next,0.5),0.305,0.033,"464846")
				for j in range(9):
					var bar := mid.lerp(next,(j+0.5)/18.0)+Vector3.UP*0.019
					span(bar-sides[i]*0.15,bar+sides[i]*0.15,0.024,0.009,"898b80")
	for i: int in [14,37,62,89,112]:
		var base := point_at(i,4.82)
		lamp(base,-sides[i])
		walker.lamp_posts.append(base)
	finish_parts()

func point_at(i: int,d: float) -> Vector3:
	# 육교 하단이 사선으로 도로와 가까워진다. 차선 양쪽을 서서히 좁혀 계단 앞을 비운다.
	var bend := smoothstep(40,62,i)*(1.0-smoothstep(63,87,i))
	var shift := lerpf(2.66,1.26,clampf((d+4.44)/8.88,0,1))
	return line[i]+sides[i]*(d+bend*shift)

func strip(i: int,d: float,w: float,y: float,h: float,tint: String) -> void:
	span(point_at(i,d)+Vector3.UP*y,point_at(i+1,d)+Vector3.UP*y,w,h,tint)

func lamp(base: Vector3,arm: Vector3) -> void:
	var top := base+Vector3.UP*6.72
	piece(base+Vector3.UP*0.13,Vector3(0.33,0.33,0.33),"938e80")
	piece(base+Vector3.UP*0.79,Vector3(0.19,1.1,0.19),STEEL)
	piece(base+Vector3.UP*3.95,Vector3(0.126,5.6,0.126),"787f79")
	piece(base+Vector3.UP*1.31,Vector3(0.2,0.085,0.2),"c9b987")
	var bend := top+arm*0.44+Vector3.UP*0.54
	var end := bend+arm*1.43+Vector3.UP*0.14
	span(top,bend,0.113,0.113,"787f79")
	span(bend,end,0.095,0.095,"787f79")
	span(top-Vector3.UP*0.51,bend.lerp(end,0.35),0.042,0.042,STEEL)
	span(end-arm*0.19,end+arm*0.69,0.34,0.145,STEEL)
	span(end-arm*0.08-Vector3.UP*0.08,end+arm*0.61-Vector3.UP*0.08,0.28,0.058,"ebe4cb")
