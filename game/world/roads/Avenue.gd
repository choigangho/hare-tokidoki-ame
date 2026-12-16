class_name HareAvenue extends "res://world/buildings/Structure.gd"
## 건널목부터 육교 너머까지. 도로 중심은 지도 좌표, 차선과 거리 시설 배치는 연출이다.
const Walk := preload("res://player/Walk.gd")
const PAINT := "d7d3bc"
const STEEL := "626963"
const BRANCH := Vector3(.653,0,.7574)
const STOP_T := 9.25
const STOP_D := 3.89
const StopMark := preload("res://world/roads/StopMark.gd")
var stop_sign: StopMark
var corner_edges := PackedVector3Array()
var line := PackedVector3Array()
var sides := PackedVector3Array()

var grain: Texture2D

func part_material(tint: String) -> Material:
	if not grain or tint not in [PAINT,"cf963e","88867c","b2ae9e"]:
		return super.part_material(tint)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Avenue.gdshader")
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
		push_warning("[town] 큰길 중심선 변경. 교차로와 육교 위치 확인 필요")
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
	station_road(roads,walker)
	shore_branch(roads,walker)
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
	var axis := BRANCH.normalized()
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
	var axis := BRANCH.normalized()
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
		var d := (j-3.5)*0.70
		for k in range(6):
			var a := branch_point(walker,5.75+k*0.4,d)
			var b := branch_point(walker,6.15+k*0.4,d)
			span(a+Vector3.UP*0.015,b+Vector3.UP*0.015,0.39,0.013,PAINT)
	# 지선에서 큰길로 나가는 왼쪽 차로에만 정지선.
	for k in range(8):
		var a := branch_point(walker,STOP_T,k*0.36)
		var b := branch_point(walker,STOP_T,(k+1)*0.36)
		span(a+Vector3.UP*0.015,b+Vector3.UP*0.015,0.33,0.013,PAINT)

	bakery_path(walker)
	stop_sign = StopMark.new()
	add_child(stop_sign)
	stop_sign.build(branch_point(walker,STOP_T,STOP_D),BRANCH.normalized())
	walker.lamp_posts.append(stop_sign.position)
	var paint := part_material(PAINT)
	for j in range(3):
		var center := branch_point(walker,11.38+j*2.51,1.46)
		stop_sign.paint_glyph("止まれ"[j],center,paint,walker.height_at)

# 빵집 옆문 앞에서 보도를 골목 쪽으로 굽힌다. 각 단면은 지선 거리, 안쪽과 바깥쪽 거리.
func bakery_path(walker: Walk) -> void:
	var sections := [
		Vector3(9.5,3.62,4.96),Vector3(10.6,3.62,5.04),Vector3(11.8,3.62,5.13),
		Vector3(13,3.53,5.2),Vector3(14,3.59,5.35),Vector3(15,3.77,5.6),
		Vector3(15.8,4.04,5.94),Vector3(16.46,4.48,6.28),Vector3(16.98,5.13,6.62),
		Vector3(17.35,5.9,7.04),Vector3(17.55,6.27,7.47)]
	var paving := SurfaceTool.new()
	paving.begin(Mesh.PRIMITIVE_TRIANGLES)
	paving.set_normal(Vector3.UP)
	var prev := PackedVector3Array()
	for section: Vector3 in sections:
		var row := PackedVector3Array()
		for k in range(5):
			var p := branch_point(walker,section.x,lerpf(section.y,section.z,k*.25))
			p.y += .022
			row.append(p)
		if not prev.is_empty():
			for k in range(4):
				for v: Vector3 in [prev[k],row[k],row[k+1],prev[k],row[k+1],prev[k+1]]:
					paving.add_vertex(v)
			if section.x>13:
				span(prev[0],row[0],.19,.054,"b2ae9e")
			span(prev[4]-Vector3.UP*.03,row[4]-Vector3.UP*.03,.10,.11,"b2ae9e")
			for k in range(4):
				span(row[k],row[k+1],.016,.009,"65635a")
		prev = row
	var path := MeshInstance3D.new()
	path.mesh = paving.commit()
	path.material_override = part_material("88867c")
	add_child(path)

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

# 역 남쪽 도로 세 토막. 건널목 차선 앞에서 정류장 쪽 보도를 끝낸다.
func station_road(roads: Array,walker: Walk) -> void:
	var points := PackedVector3Array()
	var corners := [Vector2(157.26,-.95),Vector2(166.29,8.22),Vector2(199.83,45.39)]
	for corner: Vector2 in corners:
		for road: Dictionary in roads:
			var pts: Array = road.pts
			if pts.is_empty() or Vector2(pts[0][0],pts[0][1]).distance_to(corner)>.03 or road.w<14.:
				continue
			for k in range(mini(pts.size()-1,49) if points.is_empty() else pts.size()-2,-1,-1):
				points.append(walker.point(pts[k]))
			break
	if points.size()!=112:
		push_error("[town] 역 남쪽 큰길 중심선 확인 %d"%points.size())
		return
	var sides_at := PackedVector3Array()
	for i in points.size():
		var axis := points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]
		sides_at.append(axis.cross(Vector3.DOWN).normalized())
	var first := points.size()-51
	for i in range(points.size()-1):
		var j := i-first
		var a := points[i]
		var b := points[i+1]
		var side := sides_at[i]
		var next := sides_at[i+1]
		if j<42 and (j< -19 or j>2) and (j<15 or j>=19):
			span(a+Vector3.UP*.01,b+Vector3.UP*.01,.117,.012,"cf963e")
		if j>=-18 and j<1 and i%4<2:
			span(a+Vector3.UP*.01,b+Vector3.UP*.01,.117,.012,PAINT)
		for sign_side: float in [-1.,1.]:
			if sign_side<0. and (j>=-19 and j<=3 or j>=42):
				continue
			if sign_side>0. and j>=36:
				continue
			var sa := side*sign_side
			var sb := next*sign_side
			var d := 3.72
			# 흰 선이 기존 건널목의 바깥 선과 만나는 쪽으로 벌어진다.
			var da := d+3.86*smoothstep(26,36,j) if sign_side>0. else d
			var db := d+3.86*smoothstep(26,36,j+1) if sign_side>0. else d
			var end := b+sb*db
			if sign_side>0. and j==35:
				end = Vector3(184.684,3.025,-40.072)
			span(a+sa*da+Vector3.UP*.011,end+Vector3.UP*.011,.148,.012,PAINT)
			if (sign_side<0. or j<26) and (j<15 or j>=19):
				span(a+sa*4.02,b+sb*4.02,.37,.024,"88867c")
				span(a+sa*4.286+Vector3.UP*.021,b+sb*4.286+Vector3.UP*.021,.172,.085,"b2ae9e")
				if i%6==0:
					var mid := a.lerp(b,.5)+sa*4.02
					span(a+sa*4.02,mid,.31,.032,"474d49")
					for k in 10:
						var bar := (a+sa*4.02).lerp(mid,(k+.5)/10.)+Vector3.UP*.018
						span(bar-sa*.15,bar+sa*.15,.021,.012,"88867c")
		if j in [-57,-32,-6,12,32]:
			var sign_side := -1. if j==32 else 1.
			var foot := a+side*(4.78*sign_side)
			lamp(foot,-side*sign_side)
			walker.lamp_posts.append(foot)
	# 세 단 앞에서 건너편 상점으로 이어지는 횡단보도.
	var cross_index := first+17
	var axis := points[cross_index].direction_to(points[cross_index+1])
	var side := sides_at[cross_index]
	for k in range(-4,5):
		var center := points[cross_index]+side*(k*.81)+Vector3.UP*.016
		span(center-axis*1.33,center+axis*1.33,.408,.009,PAINT)
	for direction: float in [-1.,1.]:
		var base := points[cross_index]-axis*2.52*direction+Vector3.UP*.014
		span(base+side*.12*direction,base+side*3.59*direction,.34,.008,PAINT)

# 자전거 보관소 옆으로 내려가는 항구 지선. 건물 사이로 보이는 실제 도로의 경사를 따른다.
func shore_branch(roads: Array,walker: Walk) -> void:
	for road: Dictionary in roads:
		var raw: Array = road.pts
		if raw.size()!=23 or walker.point(raw[0]).distance_to(Vector3(157.26,2.91,.95))>.04:
			continue
		var side := Vector3(.931,0,-.364).normalized()
		for i in range(6,raw.size()-1):
			var a := walker.point(raw[i])
			var b := walker.point(raw[i+1])
			for sign_side: float in [-1.,1.]:
				if sign_side>0. and i>=17:
					continue
				var offset := side*sign_side
				span(a+offset*2.283+Vector3.UP*.012,b+offset*2.283+Vector3.UP*.012,.115,.012,PAINT)
				span(a+offset*2.608,b+offset*2.608,.39,.022,"88867c")
				span(a+offset*2.892,b+offset*2.892,.171,.126,"b2ae9e")
		var stop := walker.point(raw[8])+Vector3.UP*.017
		span(stop-side*.13,stop-side*2.24,.346,.014,PAINT)
		var sign_node := StopMark.new()
		add_child(sign_node)
		sign_node.build(stop-side*2.95,Vector3(.364,0,.931).normalized())
		# 보행 지도 밖의 글씨도 차선과 같은 지선 높이를 사용한다.
		var rise := func(at: Vector2) -> float:
			var along := Vector2(.364,.931)
			var t := (at-Vector2(157.26,.95)).dot(along)/1.026
			var k := clampi(floori(t),0,raw.size()-2)
			return lerpf(float(raw[k][2]),float(raw[k+1][2]),t-k)
		var paint := part_material(PAINT)
		for i in 3:
			var center := walker.point(raw[10+i*2])-side*1.126
			sign_node.paint_glyph("止まれ"[i],center,paint,rise)
		return
