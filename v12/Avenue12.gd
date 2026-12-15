class_name Avenue12 extends "res://Structure12.gd"
## 건널목부터 육교 너머까지. 도로 중심은 지도 좌표, 차선과 거리 시설 배치는 연출이다.
const Walk := preload("res://Walk12.gd")
const PAINT := "d7d3bc"
const STEEL := "626963"
var corner_edges := PackedVector3Array()
var line := PackedVector3Array()
var sides := PackedVector3Array()

var grain: Texture2D

func part_material(tint: String) -> Material:
	if not grain or tint not in [PAINT,"cf963e","88867c","b2ae9e"]:
		return super.part_material(tint)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://Avenue12.gdshader")
	mat.set_shader_parameter("grain",grain)
	mat.set_shader_parameter("paint",Color(tint))
	mat.set_shader_parameter("stripe",tint in [PAINT,"cf963e"])
	return mat

func build(roads: Array, walker: Walk, asphalt: Texture2D) -> void:
	grain = asphalt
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
		if i<49 or i>=59:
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
	crossing(walker)
	finish_parts()

func point_at(i: int,d: float) -> Vector3:
	# 육교 하단이 사선으로 도로와 가까워진다. 차선 양쪽을 서서히 좁혀 계단 앞을 비운다.
	var bend := smoothstep(40,62,i)*(1.0-smoothstep(63,87,i))
	var shift := lerpf(2.66,1.26,clampf((d+4.44)/8.88,0,1))
	return line[i]+sides[i]*(d+bend*shift)

func strip(i: int,d: float,w: float,y: float,h: float,tint: String) -> void:
	span(point_at(i,d)+Vector3.UP*y,point_at(i+1,d)+Vector3.UP*y,w,h,tint)

# 육교 옆 삼거리. t는 지선 안쪽, d는 지선에 수직인 거리다.
func branch_point(walker: Walk,t: float,d: float) -> Vector3:
	var axis := Vector3(0.653,0,0.7574).normalized()
	var p := line[54]+axis*t+Vector3(-axis.z,0,axis.x)*d
	p.y = walker.height_at(Vector2(p.x,p.z))
	return p

func corner(walker: Walk,sgn: float) -> void:
	var start := 44 if sgn>0 else 63
	var radius := 2.7
	var t0 := 3.39 if sgn>0 else 2.12
	for offset: float in [0,0.28,0.61]:
		var prev := point_at(start,-4.44+offset)
		for j in range(13):
			var angle := PI*j/24.0
			var t := t0+radius-(radius+offset)*cos(angle)
			var d := 3.53+radius-(radius+offset)*sin(angle)
			var p := branch_point(walker,t,sgn*d)
			edge_part(prev,p,offset,false)
			prev = p
		for j in range(1,17):
			var t := lerpf(t0+radius,13.0 if sgn>0 else 11.5,j/16.0)
			var p := branch_point(walker,t,sgn*(3.53-offset))
			edge_part(prev,p,offset,t<8.55 or j==16)
			prev = p

func edge_part(a: Vector3,b: Vector3,offset: float,lowered: bool) -> void:
	if offset==0:
		corner_edges.append_array(PackedVector3Array([a,b]))
		var rise := 0.024 if lowered else 0.078
		span(a+Vector3.UP*rise*0.33,b+Vector3.UP*rise*0.33,0.19,rise*1.34,"b2ae9e")
	elif offset<0.5:
		span(a+Vector3.UP*0.004,b+Vector3.UP*0.004,0.38,0.018,"88867c")
	else:
		span(a+Vector3.UP*0.014,b+Vector3.UP*0.014,0.12,0.014,PAINT)

# 건너는 방향을 따라 양쪽 보도 끝에 두 줄의 점형 블록을 놓는다.
func warning_tiles(walker: Walk,sgn: float) -> void:
	var axis := Vector3(0.653,0,0.7574).normalized()
	var across := Vector3(-axis.z,0,axis.x)
	var axes := Basis(-across,Vector3.UP,axis)
	for i in range(6):
		for row in range(2):
			var p := branch_point(walker,6.2+i*0.3,sgn*(4.01+row*0.3))
			piece(p,Vector3(0.295,0.036,0.295),"cf9f43",axes)
			for x in range(-2,3):
				for z in range(-2,3):
					var dot := p+across*x*0.058+axis*z*0.058+Vector3.UP*0.02
					piece(dot,Vector3(0.024,0.006,0.024),"e5b75b",axes)
	var a := branch_point(walker,9.85,sgn*3.25)
	var b := branch_point(walker,10.36,sgn*3.25)
	span(a,b,0.31,0.034,"464846")
	for i in range(9):
		var bar := a.lerp(b,(i+0.5)/9.0)+Vector3.UP*0.019
		span(bar-across*0.15,bar+across*0.15,0.024,0.009,"898b80")

func crossing(walker: Walk) -> void:
	for sgn: float in [-1,1]:
		corner(walker,sgn)
		warning_tiles(walker,sgn)
	for j in range(8):
		var d := (j-3.5)*0.77
		for k in range(6):
			var a := branch_point(walker,5.75+k*0.4,d)
			var b := branch_point(walker,6.15+k*0.4,d)
			span(a+Vector3.UP*0.015,b+Vector3.UP*0.015,0.39,0.013,PAINT)
	# 지선에서 큰길로 나가는 왼쪽 차로에만 정지선.
	for k in range(8):
		var a := branch_point(walker,9.25,-k*0.36)
		var b := branch_point(walker,9.25,-(k+1)*0.36)
		span(a+Vector3.UP*0.015,b+Vector3.UP*0.015,0.33,0.013,PAINT)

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
