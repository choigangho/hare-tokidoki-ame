extends "res://world/roads/Avenue.gd"
## 육교 동쪽부터 항구 샛길까지. 기존 큰길의 중심과 너비를 이어 간다.
const CORNERS := [Vector2(294.82,114.11),Vector2(310.77,121.76),Vector2(361.83,145.48),Vector2(374.47,151.5),Vector2(400.74,163.55)]
var stone: Texture2D
var edge_levels := PackedVector3Array()
var repairs := preload("res://world/districts/shopping/Repairs.gd").new()
var junctions := PackedInt32Array()
var mouths: Array[PackedVector3Array] = []
var gutter_ends := PackedVector3Array()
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
		push_error("[town] 철길 앞 큰길 중심선 변경 확인")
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
	# 앞 구간의 마지막 방향을 이어받아 선로 쪽 연석과 흰 선이 어긋나지 않게 한다.
	var before := get_parent().get_node_or_null("Avenue") as HareAvenue
	if before:
		for i in 6:
			sides[i] = before.sides[-1].lerp(sides[i],i/6.).normalized()
	# 샛길이 합류하는 지점은 도로 가운데와 양옆의 높이가 다르다.
	for i in range(line.size()):
		var levels := Vector3.ONE*line[i].y
		if i<94:
			for j in range(3):
				var p := line[i]-sides[i]*(3.83+.33*j)
				var h := walker.height_at(Vector2(p.x,p.z))
				if is_finite(h) and absf(h-line[i].y)<.2:
					levels[j] = h
		edge_levels.append(levels)
	var fork := junctions[1]
	for i in range(line.size()-1):
		if i<fork-9 or i>=fork+4:
			lane_line(i,0,.135+.055*drift(i),.021,.017,"c67c26")
		for sign_d: float in [-1.,1.]:
			if sign_d<0 and (abs(i+.5-junctions[0])<3 or abs(i+.5-fork)<3 or abs(i+.5-junctions[2])<3.5):
				continue
			lane_line(i,1 if sign_d>0. else -1,.13,.023,.016,PAINT)
			if sign_d>0. and i<STRAIGHT.y:
				# 선로 쪽은 빗물받이 없이 1 m 블록 연석만 있다(N193·N186).
				var from := point_at(i,north(i,2))
				var to := point_at(i+1,north(i+1,2))
				var gap := (to-from).normalized()*.008
				# 건널목으로 오르는 경사 앞은 연석을 낮춘다.
				if i>=16 and i<20:
					from.y -= .085
					to.y -= .085
				span(from+gap+sides[i]*.05+Vector3.UP*.05,to-gap+sides[i+1]*.05+Vector3.UP*.05,.24,.18,"88867c" if i<4 else "6b665b")
				continue
			# 남쪽은 아스팔트가 연석까지 바로 닿는다(N187). 연석은 비에 젖고 마르며 거멓게 삭았다.
			var south := sign_d<0. and i<fork
			strip(i,sign_d*4.16,.38,.014,.019,"494845" if south else "88867c")
			if i<fork-7 or (i>=fork-4 and not (i==fork-4 and sign_d<0)):
				strip(i,sign_d*4.44,.19,.047,.114,"6b665b" if south else "b2ae9e")
			if i%5==1:
				var a := point_at(i,sign_d*4.16)
				var b := point_at(i+1,sign_d*4.16)
				span(a+Vector3.UP*.027,a.lerp(b,.54)+Vector3.UP*.027,.32,.013,"45494a")
				for j in range(8):
					var p := a.lerp(b,(j+.5)*.067)+Vector3.UP*.037
					span(p-sides[i]*.16,p+sides[i]*.16,.026,.012,"88867c")
	# 지선은 큰길에서 처음 꺾이기 전의 실제 방향을 따른다.
	for k in range(3):
		var idx := junctions[k]
		for road: Dictionary in roads:
			var pts: Array = road.pts
			if road.w>3.1 or pts.size()<8:
				continue
			var start := walker.point(pts[0]).distance_to(line[idx])<.05
			if not start and walker.point(pts[-1]).distance_to(line[idx])>=.05:
				continue
			var end := walker.point(pts[7 if start else -8])
			var branch := end-line[idx]
			branch.y = 0.
			branch = branch.normalized()
			for side: int in [-1,1]:
				mouth(walker,idx,branch,side,road.w*.5,end)
			break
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
				var a := start.lerp(end,.201+.1*j)
				var b := start.lerp(end,.298+.1*j)
				span(a+Vector3.UP*.035,b+Vector3.UP*.035,.295,.04,"cf9f43")
				var frame := Basis.looking_at(b-a)
				for x in range(-2,3):
					for z in range(-2,3):
						var dot := (a+b)*.5+frame*Vector3(x*.057,.058,z*.057)
						piece(dot,Vector3(.024,.009,.024),"e5b75b",frame)
		var idx := fork-9 if side>0 else fork+3
		var p := line[idx]+Vector3.UP*.028
		span(p+sides[idx]*side*.13,p+sides[idx]*side*3.81,.32,.017,PAINT)
	# N199 사진의 선로 쪽 보도에는 가로등이 없다(13번).
	for i: int in [81,104,122,137]:
		var base := point_at(i,4.92)
		lamp(base,-sides[i])
		walker.lamp_posts.append(base)
	# 건널목 양쪽 보도에는 난간이 없다(N193·N186).
	for interval: Array in [[69,79],[82,86],[88,101],[105,114]]:
		rail(interval[0],interval[1])
	add_child(repairs)
	repairs.build_shop(stone)
	var branch := Vector3(12.27,0,29.83).normalized()
	stop_sign = StopMark.new()
	add_child(stop_sign)
	var across := Vector3.UP.cross(branch)
	var post := line[fork]+branch*8.1+across*1.76
	var foot := walker.height_at(Vector2(post.x,post.z))
	if is_finite(foot):
		post.y = foot
	stop_sign.build(post,branch)
	var stop := line[fork]+branch*8.1
	stop.y = walker.height_at(Vector2(stop.x,stop.z))+.031
	span(stop-across*1.12,stop+across*1.12,.265,.016,PAINT)
	walker.lamp_posts.append(stop_sign.position)
	var shop := preload("res://world/nature/Citrus.gd").new()
	add_child(shop)
	shop.build()
	var lane := preload("res://world/districts/hillside/CitrusPath.gd").new()
	lane.name = "CitrusDrain"
	add_child(lane)
	lane.build(roads,walker,stone)
	var barber := preload("res://world/districts/shopping/Barber.gd").new()
	add_child(barber)
	walker.pots.append_array(barber.build())
	walker.lamp_posts.append(barber.to_global(Vector3(.16,.1,.439)))
	finish_parts()
	var wear := HareAvenueWear.new()
	add_child(wear)
	wear.build(self,asphalt)

# 육교 쪽에서 1.2 m 치우쳐 온 차선은 건널목 동쪽(N184·N187)까지 이어지고 x 335~350에서 지도 중심선으로 돌아온다. 돌아오는 구간은 추정이다.
const STRAIGHT := Vector2i(44,60)

func drift(i: int) -> float:
	return 1.-smoothstep(STRAIGHT.x,STRAIGHT.y,i)

# 0 주황 선, 1 선로 쪽 흰 선, 2 선로 쪽 연석, -1 남쪽 흰 선
func north(i: int,which: int) -> float:
	if which== -1:
		return lerpf(-2.4,-3.83,smoothstep(0,13,i))
	var wide := .5*smoothstep(0,10,i)
	return lerpf([0.,3.83,4.44][which],[1.2,4.67+wide,5.45+wide][which],drift(i))

func lane_line(i: int,which: int,w: float,y: float,h: float,tint: String) -> void:
	span(point_at(i,north(i,which))+Vector3.UP*y,point_at(i+1,north(i+1,which))+Vector3.UP*y,w,h,tint)

func point_at(i: int,d: float) -> Vector3:
	var p := line[i]+sides[i]*d
	if d< -3.5:
		var levels := edge_levels[i]
		var t := clampf((-d-3.83)/.33,0.,2.)
		p.y = lerpf(levels.x,levels.y,t) if t<1. else lerpf(levels.y,levels.z,t-1.)
	return p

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

# 차도 바깥선·배수로·연석의 양 가장자리를 같은 매개변수로 감는다.
func mouth(walker: Walk,idx: int,axis: Vector3,side: int,half: float,end: Vector3) -> void:
	var across := Vector3.UP.cross(axis)*side
	var entry := idx+3*side
	var center := line[idx]
	var edge := PackedVector3Array()
	for band in range(3):
		var d: float = [3.83,4.16,4.44][band]
		var width: float = [.13,.38,.19][band]
		var tint: String = [PAINT,"494845" if idx==junctions[0] else "88867c","6b665b" if idx==junctions[0] else "b2ae9e"][band]
		var mesh := SurfaceTool.new()
		# 횡단보도 옆 짧은 연석도 곡선 구간에 포함해 양 끝을 낮춘다.
		var crossing_side := idx==junctions[1] and side<0 and band==2
		var along := sides[entry].cross(Vector3.UP)*side
		mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
		mesh.set_smooth_group(-1)
		var prev := PackedVector3Array()
		for j in range(-1 if crossing_side else 0,13):
			var t := maxf(0.,float(j)/12.)
			var ring := PackedVector3Array()
			for sign_d: float in [-1.,1.]:
				var offset := d+width*.5*sign_d
				var a := point_at(entry-1 if j<0 else entry,-offset)
				a.y = point_at(entry-1 if j<0 else entry,-d).y
				var reach := 5.91 if band==0 else 6.43
				var lateral := half+offset-4.44+.135
				if band==1:
					lateral = half-.151+sign_d*.1575
				var b := center+axis*reach+across*lateral
				var pivot := a+along*((b-a).dot(across)/along.dot(across))
				var p := a.lerp(pivot,t).lerp(pivot.lerp(b,t),t)
				var h := walker.height_at(Vector2(p.x,p.z))
				if not is_finite(h):
					h = end.y
				p.y = lerpf(a.y,h,smoothstep(0.,.31,t))
				var lift: float = [.031,.0235,lerpf(.104,.024,smoothstep(.14,.82,t))][band]
				if crossing_side:
					lift = .024 if j<0 else lift
				ring.append(p+Vector3.UP*lift)
			if band==1 and j==12 and idx==junctions[1]:
				var inlet := (ring[0]+ring[1])*.5
				var outlet := end+across*1.344+Vector3.UP*.023
				span(inlet-Vector3.UP*.028,outlet-Vector3.UP*.028,.315,.038,"414543")
				for k in range(15):
					var bar := inlet.lerp(outlet,(k+.5)/15.)
					span(bar-across*.153,bar+across*.153,.019,.014,"777a70")
				gutter_ends.append(outlet)
			if band==2:
				edge.append((ring[0]+ring[1])*.5)
			if not prev.is_empty():
				var a := prev[0]
				var b := prev[1]
				var c := ring[1]
				var d2 := ring[0]
				quad(mesh,a,b,c,d2,side)
				if band==0:
					prev = ring
					continue
				var sink := Vector3.DOWN*(.22 if band==2 else .062)
				quad(mesh,a,d2,d2+sink,a+sink,side)
				quad(mesh,b,b+sink,c+sink,c,side)
				if j==12:
					quad(mesh,d2,c,c+sink,d2+sink,side)
				if crossing_side and j==0:
					quad(mesh,b,a,a+sink,b+sink,side)
			prev = ring
		mesh.generate_normals()
		var part := MeshInstance3D.new()
		part.mesh = mesh.commit()
		part.material_override = part_material(tint)
		if band==0:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
	mouths.append(edge)

func quad(mesh: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,side: int) -> void:
	for p in ([a,b,c,a,c,d] if side>0 else [a,c,b,a,d,c]):
		mesh.add_vertex(p)
