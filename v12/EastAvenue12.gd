extends "res://Avenue12.gd"
## 육교 동쪽부터 항구 샛길까지. 기존 큰길의 중심과 너비를 이어 간다.
const CORNERS := [Vector2(294.82,114.11),Vector2(310.77,121.76),Vector2(361.83,145.48),Vector2(374.47,151.5),Vector2(400.74,163.55)]
var stone: Texture2D
var repairs := preload("res://Repairs12.gd").new()
var junctions := PackedInt32Array()
var guards: Array[PackedVector2Array] = []

func build(roads: Array,walker: Walk,asphalt: Texture2D) -> void:
	grain = asphalt
	for k in range(CORNERS.size()-1):
		for road: Dictionary in roads:
			var pts: Array = road.pts
			if pts.is_empty() or Vector2(pts[0][0],pts[0][1]).distance_to(CORNERS[k])>.02:
				continue
			if Vector2(pts[-1][0],pts[-1][1]).distance_to(CORNERS[k+1])>.02:
				continue
			for j in range(0 if k==0 else 1,pts.size()):
				line.append(walker.point(pts[j]))
			junctions.append(line.size()-1)
			break
	if junctions!=PackedInt32Array([17,73,87,115]):
		push_error("[town12] 철길 앞 큰길 중심선 변경 확인")
		return
	# 지도의 끝에서부터는 배경 도로다. 원자료의 중심선을 따라 선로와 함께 이어진다.
	for i in range(88,line.size()):
		line[i].y += .012
	for end: Vector3 in [Vector3(436.64,7.262,-181.41),Vector3(471.95,8.132,-197.94),Vector3(502.48,9.262,-213.25)]:
		var begin := line[-1]
		var count := ceili(end.distance_to(begin)/2.)
		for j in range(count):
			line.append(begin.lerp(end,float(j+1)/count))
	for i in range(line.size()):
		var along := line[mini(i+1,line.size()-1)]-line[maxi(0,i-1)]
		sides.append(along.cross(Vector3.DOWN).normalized())
	var fork := junctions[1]
	for i in range(line.size()-1):
		if i<fork-9 or i>=fork+4:
			strip(i,0,.135,.021,.017,"cf963e")
		for sign_d: float in [-1.,1.]:
			if sign_d<0 and (abs(i+.5-junctions[0])<3 or abs(i+.5-fork)<3 or abs(i+.5-junctions[2])<3.5):
				continue
			strip(i,sign_d*3.83,.13,.023,.016,PAINT)
			strip(i,sign_d*4.16,.38,.014,.019,"88867c")
			if i<fork-7 or i>=fork-4:
				strip(i,sign_d*4.44,.19,.047,.114,"b2ae9e")
			if i%5==1:
				var a := point_at(i,sign_d*4.16)
				var b := point_at(i+1,sign_d*4.16)
				span(a+Vector3.UP*.027,a.lerp(b,.54)+Vector3.UP*.027,.32,.013,"45494a")
				for j in range(8):
					var p := a.lerp(b,(j+.5)*.067)+Vector3.UP*.037
					span(p-sides[i]*.16,p+sides[i]*.16,.026,.012,"88867c")
	# 샛길 전 횡단보도. 양쪽 보도에 출입구를 남긴다.
	for j in range(9):
		var d := (j-4)*.845
		span(point_at(fork-7,d)+Vector3.UP*.029,point_at(fork-4,d)+Vector3.UP*.029,.44,.015,PAINT)
	for side: float in [-1.,1.]:
		for row in range(2):
			var d := side*(4.63+.303*row)
			var start := point_at(fork-7,d)
			var end := point_at(fork-4,d)
			for j in range(6):
				span(start.lerp(end,.201+.1*j)+Vector3.UP*.035,start.lerp(end,.298+.1*j)+Vector3.UP*.035,.295,.04,"cf9f43")
		var idx := fork-9 if side>0 else fork+3
		var p := line[idx]+Vector3.UP*.028
		span(p+sides[idx]*side*.13,p+sides[idx]*side*3.81,.32,.017,PAINT)
	for i: int in [13,37,61,81,104,122,137]:
		var base := point_at(i,4.92)
		lamp(base,-sides[i])
		walker.lamp_posts.append(base)
	for interval: Array in [[4,12],[16,30],[32,36],[39,55],[57,60],[69,79],[82,86],[88,101],[105,114]]:
		rail(interval[0],interval[1])
	add_child(repairs)
	repairs.build_shop(stone)
	var branch := Vector3(12.27,0,29.83).normalized()
	add_child(stop_sign)
	stop_sign.build(line[fork]+branch*8.1+Vector3.UP.cross(branch)*1.76,branch)
	walker.lamp_posts.append(stop_sign.position)
	var shop := preload("res://Citrus12.gd").new()
	add_child(shop)
	shop.build()
	var lane := preload("res://CitrusPath12.gd").new()
	add_child(lane)
	lane.build(roads,walker,stone)
	var barber := preload("res://Barber12.gd").new()
	add_child(barber)
	walker.pots.append_array(barber.build())
	walker.lamp_posts.append(barber.to_global(Vector3(.16,.1,.439)))
	finish_parts()

func point_at(i: int,d: float) -> Vector3:
	return line[i]+sides[i]*d

func rail(first: int,last: int) -> void:
	var path := PackedVector2Array()
	var prev := Vector3.ZERO
	for i in range(first,last+1):
		if (i-first)%2 and i!=last:
			continue
		var p := point_at(i,4.48)
		path.append(Vector2(p.x,p.z))
		piece(p+Vector3.UP*.455,Vector3(.061,.927,.061),"848681")
		piece(p+Vector3.UP*.929,Vector3(.077,.037,.077),"bab8a9")
		if i!=first:
			for h: float in [.24,.55,.889]:
				span(prev+Vector3.UP*h,p+Vector3.UP*h,.044,.043,"bcbcb0")
		prev = p
	guards.append(path)

func blocked(at: Vector2) -> bool:
	if at.x>383. and at.y> -157. and repairs.blocked(at):
		return true
	if at.x<294 or at.x>402 or absf(at.y+121.76+(at.x-310.77)*.465+4.94)>.85:
		return false
	for path in guards:
		for i in range(1,path.size()):
			if at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at,path[i-1],path[i]))<.09:
				return true
	return false
