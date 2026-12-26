class_name HareAvenue extends "res://world/buildings/Structure.gd"
## 건널목부터 육교 너머까지. 도로 중심은 지도 좌표, 차선과 거리 시설 배치는 연출이다.
const Walk := preload("res://player/Walk.gd")
const PAINT := "d7d3bc"
# 바퀴에 오래 밟혀 회색이 된 남쪽 가장자리 선(N293·N282)
# 가게 쪽 흰 선이 중심선에서 떨어진 거리
const SHOP_LINE := 2.87
const WORN_PAINT := "66676a"
# 역 앞 큰길의 닳은 흰 선. 볕에 빛나 보이지 않게 낮춘다(N368 H180·N354 H45).
const SUN_PAINT := "a3a4a1"
const STEEL := "626963"
const BRANCH := Vector3(.653,0,.7574)
const STOP_AT := Vector2(251.69,-72.57)
# 본통 어귀 앞에서 차로가 달라지는 구간
const OPEN := Vector2i(36,117)
const KERB_BACK := 60
const StopMark := preload("res://world/roads/StopMark.gd")
var stop_sign: StopMark
var line := PackedVector3Array()
var sides := PackedVector3Array()

var station_crossing := PackedVector3Array()
# 역 앞 가게 쪽 연석. 서쪽에서 동쪽으로
var south_kerb := PackedVector3Array()
# 선로 쪽 보도의 칸마다 [차선 중심, 바깥 방향, 번호]
var rail_rows := []
# 공원 쪽 판석 보도와 난간이 시작하는 큰길 구간(N399·N400 H225·H270)
const PARK_FROM := -58
# 보도 옆 풀밭 턱에 쓰는 흙 재질(Town 이 넘긴다)
var soil: Material
var grain: Texture2D

# 선로 쪽 연석이 곧게 뻗기 시작하는 칸
const RAIL_START := 11

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"cement":["8f908d","55585c"],
	"painted":["8d9092","626963","787f79"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if not grain or tint not in [PAINT,WORN_PAINT,SUN_PAINT,"a96f16","c67c26","88867c","b2ae9e","62625f","565654","6b665b","305671","476575"]:
		return super.part_material(tint)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Avenue.gdshader")
	mat.set_shader_parameter("grain",grain)
	mat.set_shader_parameter("paint",Color(tint))
	mat.set_shader_parameter("aged",tint in ["c67c26","a96f16"])
	# 가게 앞 푸른 도색은 바퀴에 거의 지워졌다(N303 H135).
	if tint=="476575":
		mat.set_shader_parameter("paint",Color("3f6176"))
		mat.set_shader_parameter("peel",1.16)
		mat.set_shader_parameter("gone",.125)
	# 건널목 앞 푸른 도색도 바퀴에 닳아 아스팔트가 비친다(N314 H000·H045).
	if tint=="305671":
		mat.set_shader_parameter("paint",Color("2f4c63"))
		mat.set_shader_parameter("peel",.8)
		mat.set_shader_parameter("gone",.05)
	mat.set_shader_parameter("stripe",tint in [PAINT,WORN_PAINT,SUN_PAINT,"a96f16","c67c26","305671","476575"])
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
		if i<OPEN.x or i>=OPEN.y:
			span(point_at(i,middle(i))+Vector3.UP*.011,point_at(i+1,middle(i+1))+Vector3.UP*.011,.15,.014,"a96f16")
			for sign_side: float in [-1,1]:
				edge(i,sign_side)
	for i in range(OPEN.x,OPEN.y):
		wide(i)
	# N303 북쪽 보도에는 직진 표지만 남고 가로등은 식당 쪽에 있다.
	var base := lamp_base(14)
	var top := base+Vector3.UP*5.01
	var stem := top
	piece((base+top)*.5,Vector3(.092,5.01,.092),"4c4540")
	for j in range(1,7):
		var angle := j*PI/12.
		var end := top+Vector3.UP*sin(angle)*.87+sides[15]*(1.-cos(angle))*1.14
		span(stem,end,.076,.076,"4c4540")
		stem = end
	span(stem,stem+sides[15]*.55,.29,.13,STEEL)
	span(stem-Vector3.UP*.075,stem+sides[15]*.49-Vector3.UP*.075,.24,.051,"ebe4cb")
	walker.lamp_posts.append(base)
	crossing(walker)
	# N314·N313에서 확인한 주황 중심선은 건널목 앞까지 이어진다.
	for i in 6:
		strip(i,0,.13,.023,.014,"a96f16")
	# 건널목 쪽은 비워 두고 가게 쪽만 동쪽 기존 연석까지 잇는다.
	for i in 6:
		edge(i,-1.)
	station_road(roads,walker)
	station_lights(walker)
	florist_corner(walker)
	# 가게 쪽 점자 띠와 판석, 선로 쪽 보도
	for i in 36:
		south_kerb.append(point_at(i,-4.44-1.55*smoothstep(23.,26.,i)*(1.-smoothstep(32.,36.,i))))
	var walks := preload("res://world/districts/station/StationWalks.gd").new()
	add_child(walks)
	walks.soil = soil
	walks.build(walker,south_kerb,rail_rows)
	finish_parts()

func point_at(i: int,d: float) -> Vector3:
	# 육교 하단이 사선으로 도로와 가까워진다. 차선 양쪽을 서서히 좁혀 계단 앞을 비운다.
	var bend := smoothstep(40,62,i)*(1.0-smoothstep(63,87,i))
	var shift := lerpf(2.66,1.26,clampf((d+4.44)/8.88,0,1))
	# 건널목 앞 선로 쪽 보도만 좁히고 육교 앞에서 기존 연석을 잇는다.
	if d>=3.8 and i>=6 and i<21:
		d += 1.78*(1.-smoothstep(10,21,i))
	var pos := line[i]+sides[i]*(d+bend*shift)
	if i in [6,7] and d>5.9:
		# 건널목으로 약간 솟은 포장에 묻히는 연석 끝을 맞춘다.
		pos.y += .079 if i==6 else .027
	return pos

func rail_kerb(i: int) -> Vector3:
	var t := smoothstep(33.,36.,i)
	return point_at(i,4.44)+Vector3.UP*(.026+.063*t)+sides[i]*.05*t

func edge(i: int,sign_side: float) -> void:
	# 건널목 모퉁이의 선로 쪽 연석과 흰 선은 rail_corner 가 곡선으로 잇는다.
	if sign_side>0 and i<RAIL_START:
		return
	if sign_side>0 and i>=25 and i<36:
		if i%3!=1:
			strip(i,3.19,.112,.011,.014,PAINT)
	elif sign_side<0:
		span(point_at(i,south_paint(i))+Vector3.UP*.011,point_at(i+1,south_paint(i+1))+Vector3.UP*.011,.14,.014,SUN_PAINT if i<14 else WORN_PAINT)
	else:
		strip(i,sign_side*3.83,0.12,0.011,0.014,PAINT)
	if sign_side<0 and i>=23 and i<36:
		var start := point_at(i,-4.44)-sides[i]*1.55*smoothstep(23.,26.,i)*(1.-smoothstep(32.,36.,i))
		var end := point_at(i+1,-4.44)-sides[i+1]*1.55*smoothstep(23.,26.,i+1)*(1.-smoothstep(32.,36.,i+1))
		span(start+Vector3.UP*.026,end+Vector3.UP*.026,.19,.103,"918e83")
		span(start+sides[i]*.2+Vector3.UP*.009,end+sides[i+1]*.2+Vector3.UP*.009,.189,.012,"625f59")
		return
	# N313·N314. 이 구간은 아스팔트가 연석까지 이어지고 콘크리트 물길이 없다.
	if sign_side>0 and i<16:
		pass
	elif sign_side>0 and i<35:
		strip(i,4.16,.21,.003,.016,"625f59")
	else:
		strip(i,sign_side*4.16,0.38,0.003,0.016,"565654" if i<14 else "88867c")
	if sign_side>0 and i>=25:
		# N298. 육교 쪽 두꺼운 연석으로 이어지는 마지막 세 칸은 조금씩 높아진다.
		var left := rail_kerb(i)
		var right := rail_kerb(i+1)
		span(left,right,.19,.103,"88867c")
		span(left-Vector3.UP*.063,right-Vector3.UP*.063,.186,.082,"625f59")
		for t: float in [0.,.5]:
			var mark := left.lerp(right,t)+Vector3.UP*.052
			span(mark-sides[i]*.093,mark+sides[i]*.093,.012,.004,"625f59")
	else:
		strip(i,sign_side*4.44,0.19,0.026,0.103,"62625f" if i<14 else "b2ae9e")
	if i%6==2 and (sign_side<0 or i>=16):
		var mid := point_at(i,sign_side*4.16)
		drain_lid(mid,mid.lerp(point_at(i+1,sign_side*4.16),0.5),i)

# 가게 쪽 흰 선의 가로 자리. 점포 앞에서 볼라드 앞까지 거의 곧게 이어진다(N303 H090·H180, N282 H180).
func south_paint(i: int) -> float:
	if i<42:
		return lerpf(-SHOP_LINE,-2.42,smoothstep(14,36,i))
	return lerpf(-2.42,-3.83,smoothstep(48,56,i))

func drain_lid(a: Vector3,b: Vector3,i: int) -> void:
	span(a,b,0.305,0.033,"464846")
	for j in range(9):
		var bar := a.lerp(b,(j+0.5)/9.0)+Vector3.UP*0.019
		span(bar-sides[i]*0.15,bar+sides[i]*0.15,0.024,0.009,"898b80")

# 본통 어귀 앞에서는 차로가 셋이다. 주황 선과 양쪽 끝선을 사진 자리로 서서히 옮긴다.
# 0 주황 선, 1 차로를 나누는 점선, 2 선로 쪽 연석, -1 남쪽 흰 선, -2 난간 밑 남쪽 연석.
func lane(i: int,which: int) -> Vector3:
	# 육교 동쪽(N226)은 차도가 지도 중심선보다 선로 쪽으로 1.2 m 치우친다. 선로 쪽 보도는 약 2.6 m만 남는다.
	# 치우친 채로 EastAvenue.gd의 건널목 앞까지 이어진다(N193).
	var past := smoothstep(70,88,i)
	var near := smoothstep(36,54,i)
	var far := 1.-smoothstep(76,92,i)
	if which<0:
		var plain := point_at(i,south_paint(i) if which==-1 else -4.44)
		if which==-1:
			plain = plain.lerp(line[i]-sides[i]*2.4,past)
		return plain.lerp(line[i]+sides[i]*(-2.48 if which==-1 else -3.15),smoothstep(36,46,i)*(1.-smoothstep(58,78,i)))
	var base := point_at(i,[0.,2.5,4.44][which])
	base = base.lerp(line[i]+sides[i]*([1.2,3.,5.45][which] as float),past)
	if which==0:
		near = smoothstep(20,56,i)
	return base.lerp(line[i]+sides[i]*([1.9,4.5,7.1][which] as float),near*far)

# 주황 선은 점포 앞에서부터 천천히 선로 쪽으로 옮겨 가 굽지 않아 보인다(N282 H225).
func middle(i: int) -> float:
	return 1.9*smoothstep(20,56,i)

func lane_strip(i: int,which: int,shift: float,w: float,y: float,h: float,tint: String) -> void:
	span(lane(i,which)+sides[i]*shift+Vector3.UP*y,lane(i+1,which)+sides[i+1]*shift+Vector3.UP*y,w,h,tint)

func wide(i: int) -> void:
	lane_strip(i,0,0.,0.19,0.011,0.014,"a96f16")
	lane_strip(i,-1,0.,0.13,0.011,0.014,WORN_PAINT)
	if i<80 and i%4<2:
		lane_strip(i,1,0.,0.13,0.011,0.014,PAINT)
	if i<44:
		lane_strip(i,2,-.28,0.38,0.003,0.016,"88867c")
	# 선로 쪽은 어른 발목 높이의 도톰한 블록 연석이다(N253·N264).
	# 육교 동쪽은 오래 젖어 거뭇하다(N230).
	lane_strip(i,2,.05,0.24,0.05,0.18,"88867c" if i<74 else "69665c")
	if i>=80:
		lane_strip(i,2,-.78,.14,.011,.014,PAINT)
	if i%6==2:
		var mid := lane(i,2)-sides[i]*.28
		drain_lid(mid,mid.lerp(lane(i+1,2)-sides[i+1]*.28,0.5),i)
	# 남쪽 연석은 볼라드 줄 앞에서 끝나고 난간 뒤에서 다시 시작한다.
	if i>=KERB_BACK:
		lane_strip(i,-2,.28,0.38,0.003,0.016,"5b5954")
		lane_strip(i,-2,0.,0.19,0.026,0.103,"8b887e")

func lamp_base(i: int) -> Vector3:
	if i==14:
		return point_at(i+1,-4.91)
	return lane(i,2)+sides[i]*.38 if i>=OPEN.x and i<OPEN.y else point_at(i,4.82)

func strip(i: int,d: float,w: float,y: float,h: float,tint: String) -> void:
	span(point_at(i,d)+Vector3.UP*y,point_at(i+1,d)+Vector3.UP*y,w,h,tint)

# 육교 옆 삼거리. t는 지선 안쪽, d는 지선에 수직인 거리다.
func branch_point(walker: Walk,t: float,d: float) -> Vector3:
	var axis := BRANCH.normalized()
	var p := line[54]+axis*t+Vector3(-axis.z,0,axis.x)*d
	p.y = walker.height_at(Vector2(p.x,p.z))
	return p

func crossing(walker: Walk) -> void:
	# 난간 끝의 정지 표지 자리. 표지는 districts/east/MouthGoods.gd가 N295 사진대로 세운다.
	stop_sign = StopMark.new()
	add_child(stop_sign)
	# 난간 연석의 동쪽 끝 바로 뒤에 선다(N297 H270·H315).
	stop_sign.stand(Vector3(STOP_AT.x,walker.height_at(STOP_AT),STOP_AT.y),BRANCH.normalized())
	walker.lamp_posts.append(stop_sign.position)
	# 길바닥의 止まれ와 정지선은 districts/east/StationRoad.gd가 그린다.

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
	HareLamps.mark(self,end+arm*.26-Vector3.UP*.10,Vector3(.30,.06,.30),true)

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
		# 역 앞 횡단보도에서는 끊는다(N319·N314).
		var zebra := Vector2(a.x+b.x,a.z+b.z)*.5-Vector2(192.7,-37.49)
		if (j<15 or j>=19) and zebra.length()>2.5:
			# N382의 주황 실선을 상점 쪽으로 물리고 횡단보도 전에 원래 선에 잇는다.
			var da := station_offset(j)
			var db := station_offset(j+1)
			span(a-side*da+Vector3.UP*.015,b-next*db+Vector3.UP*.015,.20,.013,"a96f16")
			island_paint(a,b,-side,-next,da,db)
			# 가게 쪽 차로 한가운데를 따라가는 포장 이음
			if j<4:
				var wave := .02*sin(j*1.7)
				span(a-side*(da+1.86+wave)+Vector3.UP*.006,b-next*(db+1.86+.02*sin((j+1)*1.7))+Vector3.UP*.006,.018,.012,"1c1c1d")
		if j== -2:
			turn_ban(a,a.direction_to(b),side)
		if j>=PARK_FROM and j<27:
			rail_rows.append([a,side,j])
		if j>=PARK_FROM and j<-4:
			# N377 앞에서 연석을 떠나 남서쪽으로 이어지는 흰 선(N382 H225·H270)
			var out_a := lerpf(3.02,3.50,smoothstep(-10.,-4.,j))
			var out_b := lerpf(3.02,3.50,smoothstep(-10.,-4.,j+1.))
			span(a+side*out_a+Vector3.UP*.012,b+next*out_b+Vector3.UP*.012,.14,.012,SUN_PAINT)
		if j>=PARK_FROM and j<12:
			station_paving(a,b,side,next)
			if walker.station_garden:
				walker.station_garden.paving.append(a+side*5.68+Vector3.UP*.104)
				if j==11:
					walker.station_garden.paving.append(b+next*5.68+Vector3.UP*.104)
		for sign_side: float in [-1.,1.]:
			if sign_side<0. and (j>=-19 and j<=3):
				continue
			if sign_side>0. and j>=36:
				continue
			var sa := side*sign_side
			var sb := next*sign_side
			var d := 3.72
			# 흰 선이 기존 건널목의 바깥 선과 만나는 쪽으로 벌어진다.
			var da := d+3.86*smoothstep(26,36,j) if sign_side>0. else d
			var db := d+3.86*smoothstep(26,36,j+1) if sign_side>0. else d
			# 두 중심선의 접점에서 끝점을 공유해 연석 틈을 없앤다.
			if sign_side<0. and i==points.size()-2:
				span(a+sa*SHOP_LINE+Vector3.UP*.011,point_at(0,-SHOP_LINE)+Vector3.UP*.011,.14,.014,SUN_PAINT)
				span(a+sa*4.02,point_at(0,-4.16),.37,.024,"565654")
				span(a+sa*4.286+Vector3.UP*.021,point_at(0,-4.44)+Vector3.UP*.026,.172,.085,"62625f")
				continue
			var end := b+sb*db
			if sign_side>0. and j==35:
				end = Vector3(184.684,3.025,-40.072)
			# 가게 쪽 흰 선은 연석에서 1 m 넘게 들어온 자리를 지나고 횡단보도에서 끊긴다(N339 H225·N355 H045·N313 H090).
			if sign_side<0. and j>=4:
				da = lerpf(3.72,SHOP_LINE,smoothstep(4.,9.,j))
				end = b+sb*lerpf(3.72,SHOP_LINE,smoothstep(4.,9.,j+1))
			if sign_side>0. or j<4 or zebra.length()>1.9:
				span(a+sa*da+Vector3.UP*.011,end+Vector3.UP*.011,.148,.012,SUN_PAINT)
			if sign_side<0. and j>=4:
				south_kerb.append(a+sa*4.286)
			# 은행 앞의 물받이는 StationEdge.bank_walk() 가 연석에 붙여 깐다.
			if (sign_side<0. and j>-20 or sign_side>0. and j<26) and (j<15 or j>=19):
				span(a+sa*4.02,b+sb*4.02,.37,.024,"565654")
				span(a+sa*4.286+Vector3.UP*.021,b+sb*4.286+Vector3.UP*.021,.172,.085,"62625f")
				if i%6==0:
					var mid := a.lerp(b,.5)+sa*4.02
					span(a+sa*4.02,mid,.31,.032,"474d49")
					for k in 10:
						var bar := (a+sa*4.02).lerp(mid,(k+.5)/10.)+Vector3.UP*.018
						span(bar-sa*.15,bar+sa*.15,.021,.012,"565654")
		if j in [-57,-32,-6,12,32]:
			var sign_side := -1. if j==32 else 1.
			var foot := a+side*(4.78*sign_side)
			if j== -6:
				foot += Vector3(-.48,0,.48)
				station_sign(foot)
			else:
				lamp(foot,-side*sign_side)
			walker.lamp_posts.append(foot)
	# 역 쪽으로 가는 차로의 주황 제한 속도 글자(N355 H045·N339 H225). 사진은 횡단보도에서 20 m쯤이나 둘째 횡단보도를 비켜 16 m에 둔다.
	var spot := 0
	for i in range(first,points.size()-1):
		if Vector2(points[i].x,points[i].z).distance_to(Vector2(181.8,-25.7))<Vector2(points[spot].x,points[spot].z).distance_to(Vector2(181.8,-25.7)):
			spot = i
	var back := points[spot].direction_to(points[spot+1])
	var heart := points[spot]-sides_at[spot]*(station_offset(spot-first)+SHOP_LINE)*.5
	var ahead := -back
	var right := ahead.cross(Vector3.UP).normalized()
	# 글꼴이 아니라 각진 형판 글자다. 획은 [시작, 끝, 굵기]이고 x 는 읽는 사람의 오른쪽, y 는 글자 위쪽(m)이다.
	for stroke: Array in [
		[Vector2(-.26,-2.3),Vector2(-.26,2.3),.20],[Vector2(-.80,-1.35),Vector2(-.12,-1.35),.36],[Vector2(-.70,-1.35),Vector2(-.30,2.2),.20],
		[Vector2(.20,-2.15),Vector2(.20,2.15),.20],[Vector2(.70,-2.15),Vector2(.70,2.15),.20],[Vector2(.10,2.12),Vector2(.80,2.12),.36],[Vector2(.10,-2.12),Vector2(.80,-2.12),.36]]:
		var from := heart+right*(stroke[0] as Vector2).x+ahead*(stroke[0] as Vector2).y
		var to := heart+right*(stroke[1] as Vector2).x+ahead*(stroke[1] as Vector2).y
		span(from+Vector3.UP*.015,to+Vector3.UP*.015,stroke[2],.013,"a96f16")
	# 세 단 앞에서 건너편 상점으로 이어지는 횡단보도.
	var cross_index := first+17
	var axis := points[cross_index].direction_to(points[cross_index+1])
	var side := sides_at[cross_index]
	for k in range(-4,5):
		var center := points[cross_index]+side*(k*.81)+Vector3.UP*.016
		span(center-axis*1.33,center+axis*1.33,.408,.009,SUN_PAINT)
	for direction: float in [-1.,1.]:
		var base := points[cross_index]-axis*2.52*direction+Vector3.UP*.014
		span(base+side*.12*direction,base+side*3.59*direction,.34,.008,SUN_PAINT)

func turn_ban(at: Vector3,forward: Vector3,side: Vector3) -> void:
	const TINT := "a96f16"
	const LONG := 3.9
	var bend := at+side*.62+Vector3.UP*.0165
	for k in 10:
		var t := PI*k/10.
		var t2 := PI*(k+1)/10.
		span(bend+(forward*1.5*sin(t)+side*cos(t))*.40,bend+(forward*1.5*sin(t2)+side*cos(t2))*.40,.15,.012,TINT)
	span(bend+side*.40,bend+side*.40-forward*LONG,.15,.012,TINT)
	span(bend-side*.40,bend-side*.40-forward*(LONG-1.7),.15,.012,TINT)
	for k in 17:
		var t := (k+.5)/17.
		var w := .46*(1.-t)+.02
		var mid := bend-side*(.475-w*.5)-forward*(LONG-1.7+1.7*t)
		span(mid+forward*.052,mid-forward*.052,w,.012,TINT)
	for sign_side: float in [-1.,1.]:
		var heart := bend-forward*(LONG+3.2)
		span(heart-forward*1.75+side*.42*sign_side,heart+forward*1.75-side*.42*sign_side,.15,.012 if sign_side>0. else .013,TINT)

# 은행 앞에서 주황 선 옆으로 벌어지는 흰 사선 구역(N389 H225, N391 H180). way 는 은행 쪽이다.
const ISLAND_FROM := Vector2(153.6,5.2)
const ISLAND_WAY := Vector2(-.695,.719)
func island_wide(p: Vector3) -> float:
	var t := (Vector2(p.x,p.z)-ISLAND_FROM).dot(ISLAND_WAY)
	return lerpf(.24,1.35,clampf(t/20.,0.,1.)) if t>=0. and t<=36. else 0.

func island_paint(a: Vector3,b: Vector3,way: Vector3,next: Vector3,da: float,db: float) -> void:
	var wa := island_wide(a)
	var wb := island_wide(b)
	if wa==0. or wb==0.:
		return
	var up := Vector3.UP*.015
	span(a+way*(da+wa)+up,b+next*(db+wb)+up,.15,.012,SUN_PAINT)
	# 막대는 흰 선에서 주황 선 쪽으로, 은행에서 볼 때 앞으로 기운다.
	var ta := (Vector2(a.x,a.z)-ISLAND_FROM).dot(ISLAND_WAY)
	var tb := (Vector2(b.x,b.z)-ISLAND_FROM).dot(ISLAND_WAY)
	for k in range(1,22):
		var t := 1.6*k
		if t<minf(ta,tb) or t>=maxf(ta,tb):
			continue
		var part := (t-ta)/(tb-ta)
		var line_at := a.lerp(b,part)
		var out := way.lerp(next,part)
		var off := lerpf(da,db,part)
		var wide := lerpf(wa,wb,part)
		var lean := Vector3(ISLAND_WAY.x,0,ISLAND_WAY.y)*wide*.55
		var from := line_at+out*(off+wide-.04)+up*.9
		var to := line_at+out*(off+.20)-lean+up*.9
		if wide>.34:
			span(from,to,.42,.010,SUN_PAINT)

func station_offset(j: int) -> float:
	return 1.28*smoothstep(-56.,-22.,j)*(1.-smoothstep(4.,29.,j))

func station_paving(a: Vector3,b: Vector3,side: Vector3,next: Vector3) -> void:
	# 판석은 StationWalks.gd 의 station_side() 가 편다.
	span(a+side*5.71+Vector3.UP*.035,b+next*5.71+Vector3.UP*.035,3.02,.10,"8f908d")
	span(a+side*3.78+Vector3.UP*.045,b+next*3.78+Vector3.UP*.045,.37,.204,"55585c")

func station_sign(foot: Vector3) -> void:
	var round_parts := {}
	tube(round_parts,foot+Vector3.UP*3.58,.115,7.24,"92948c")
	for i in 2:
		var disc := foot+Vector3(-.41+i*.116,6.17-i*1.04,.147)
		span(disc-Vector3.BACK*.095,foot+Vector3.UP*(6.17-i*1.04),.057,.064,STEEL)
		tube(round_parts,disc,.452,.065,"aa4234",0.,PI*.5)
		# 뒷면은 칠하지 않은 회색 판이다(N371 H225).
		tube(round_parts,disc-Vector3.BACK*.028,.458,.030,"8d9092",0.,PI*.5)
		tube(round_parts,disc+Vector3.BACK*.039,.365,.024,PAINT if i==0 else "436bab",0.,PI*.5)
		if i==1:
			piece(disc+Vector3.BACK*.061,Vector3(.565,.057,.021),"aa4234",Basis(Vector3.BACK,-.76))
		else:
			# 두 숫자를 칠한 제한 속도 표지.
			for x: float in [.038,.151]:
				piece(disc+Vector3(x,0,.066),Vector3(.031,.191,.019),STEEL)
			for y: float in [-.095,.095]:
				piece(disc+Vector3(.094,y,.066),Vector3(.132,.031,.019),STEEL)
			piece(disc+Vector3(-.059,0,.066),Vector3(.031,.224,.019),STEEL)
			piece(disc+Vector3(-.101,-.03,.066),Vector3(.156,.031,.019),STEEL)
			piece(disc+Vector3(-.124,.044,.066),Vector3(.032,.16,.019),STEEL,Basis(Vector3.BACK,-.57))
	var board := foot+Vector3(.41,4.12,.03)
	var red := "9a3631"
	var ink := "30465b"
	piece(foot+Vector3(0,4.13,0),Vector3(1.11,.093,.093),STEEL)
	piece(foot+Vector3(-.26,4.12,0),Vector3(.29,.51,.29),"747774")
	piece(board,Vector3(.593,.95,.087),red)
	piece(board-Vector3.BACK*.04,Vector3(.606,.962,.03),"8d9092")
	piece(board+Vector3(0,.123,.054),Vector3(.51,.591,.026),"ccd5da")
	var center := board+Vector3(0,.12,.089)
	tube(round_parts,center+Vector3.UP*.163,.043,.033,ink,0.,PI*.5)
	span(center+Vector3(-.014,.1,0),center+Vector3(.029,-.062,0),.062,.062,ink)
	for side: float in [-1.,1.]:
		span(center+Vector3(.028,-.061,0),center+Vector3(.132*side,-.211,0),.028,.033,ink)
		span(center+Vector3(0,.081,0),center+Vector3(.127*side,.015,0),.031,.032,ink)
	piece(center+Vector3.BACK*.04,Vector3(.684,.042,.023),red,Basis(Vector3.BACK,-.83))
	var arrow := board+Vector3(0,-.349,.057)
	piece(arrow,Vector3(.59,.232,.033),PAINT)
	piece(arrow+Vector3.BACK*.03,Vector3(.403,.037,.025),red)
	for side: float in [-1.,1.]:
		piece(arrow+Vector3(.156,.031*side,.033),Vector3(.122,.03,.027),red,Basis(Vector3.BACK,-side*.55))
	finish_tubes(round_parts,24)

# N319. 차량 신호등의 기둥은 횡단보도 바깥에 두고 철도 차단기 동작과 분리한다.
func station_lights(walker: Walk) -> void:
	var along := Vector3(.67,0,-.74236).normalized()
	var across := along.cross(Vector3.UP)
	var center := Vector3(192.7,3.07,-37.49)-across*.56
	station_crossing = PackedVector3Array([center-across*6.19,center+across*6.19])
	for k in 10:
		var mid := center+across*((k-5.)*.826)
		var start := mid-along*1.71
		var end := mid+along*1.71
		start.y = walker.height_at(Vector2(start.x,start.z))
		end.y = walker.height_at(Vector2(end.x,end.z))
		if is_finite(start.y) and is_finite(end.y):
			span(start+Vector3.UP*.019,end+Vector3.UP*.019,.442,.012,SUN_PAINT)
	var tubes := {}
	var gear := HareStreetProps.new()
	add_child(gear)
	var poles: Array[Transform3D] = []
	for side: float in [-1.,1.]:
		var base := center+across*side*(7.5 if side<0. else 6.94)+along*(1.87 if side<0. else -10.8)
		base.y = walker.height_at(Vector2(base.x,base.z))
		if side<0. and not is_finite(base.y):
			# 구운 보행 지도에서 풀밭과 차도 사이가 비는 자리다. 보도(StationWalks) 높이에 세운다.
			base.y = 3.31
		if not is_finite(base.y):
			push_error("N319 신호등 바닥 누락")
			continue
		walker.lamp_posts.append(base)
		if side<0.:
			tube(tubes,base+Vector3.UP*3.42,.099,7.02,"54524e")
		else:
			# 상점 쪽은 신호를 전봇대에 함께 단다.
			for pos: Vector3 in [base,Vector3(213.7,0,-49.35)]:
				pos.y = walker.height_at(Vector2(pos.x,pos.z))
				if not is_finite(pos.y):
					push_error("N319 전봇대 접지 누락")
					continue
				if pos!=base:
					walker.lamp_posts.append(pos)
				var post := Transform3D(Basis(-across,Vector3.UP,along),pos)
				gear.put("pole",post)
				gear.put("pole_trans",post)
				poles.append(post)
			if poles.size()==2:
				gear.link(poles[0],poles[1])
		for j in 9:
			tube(tubes,base+Vector3.UP*(.142+j*.177),.107,.175,"e6b442" if j%2 else "322e2a")
		var mount := base+Vector3.UP*5.46
		var signal_at := mount-across*side*(2.91 if side<0. else 1.74)
		var axes := Basis(-across,Vector3.UP,along)
		span(mount,signal_at,.078,.091,STEEL)
		span(mount+Vector3.UP*.54,signal_at,.036,.04,STEEL)
		piece(signal_at+along*.15,Vector3(1.41,.49,.19),"343a39",axes)
		for j in 3:
			var eye := signal_at+along*.273-across*(j-1)*.45
			var tint := "37c995" if j==0 else "222827"
			tube(tubes,Vector3.ZERO,.163,.054,tint,0.,PI*.5)
			tubes[tint][-1] = Transform3D(axes,eye)*tubes[tint][-1]
			piece(eye+Vector3.UP*.187+along*.09,Vector3(.38,.046,.33),"323b37",axes)
		if side<0.:
			var disc := mount+across*1.31+along*.12
			tube(tubes,Vector3.ZERO,.433,.059,"29629c",0.,PI*.5)
			tubes["29629c"][-1] = Transform3D(axes,disc)*tubes["29629c"][-1]
			var arrow := disc+along*.038
			piece(arrow,Vector3(.09,.55,.017),"eeeae0",axes)
			for turn: float in [-1.,1.]:
				span(arrow+Vector3.UP*.273,arrow+across*turn*.163+Vector3.UP*.083,.093,.049,"eeeae0")
	finish_tubes(tubes,24)
	gear.finish()

# N313. 건널목 입구는 열어 두고 꽃집 앞의 짧은 난간만 보행 경계로 쓴다.
func florist_corner(walker: Walk) -> void:
	var tubes := {}
	var a := point_at(6,-4.69)
	var b := point_at(13,-4.69)
	var forward := a.direction_to(b)
	var normal := forward.cross(Vector3.DOWN).normalized()
	var frame := Basis(Vector3.UP.cross(normal).normalized(),Vector3.UP,normal).orthonormalized()
	for p: Vector3 in [a,b]:
		walker.shop_edges.append(Vector2(p.x,p.z))
	for h: float in [.26,.54,.79]:
		span(a+Vector3.UP*h,b+Vector3.UP*h,.043,.042,"464039")
	for i in 5:
		tube(tubes,a.lerp(b,i*.25)+Vector3.UP*.38,.032,.84,"494438")
	var at := a+Vector3.UP*2.69+normal*.055
	tube(tubes,a+Vector3.UP*1.37,.032,2.78,"dedacf")
	for ring: Array in [[.343,.0,"e0dfd1"],[.316,.008,"32669b"]]:
		tube(tubes,Vector3.ZERO,ring[0],.045,ring[2],0.,PI*.5)
		tubes[ring[2]][-1] = Transform3D(frame,at+normal*float(ring[1]))*tubes[ring[2]][-1]
	bent_arrow(frame,at+normal*.033,.316)
	piece(at+normal*.012-Vector3.UP*.45,Vector3(.40,.145,.03),"f7f3df",frame)
	var note := Label3D.new()
	note.text = "二輪を除く"
	note.font = HareFonts.of(HareFonts.GOTHIC)
	note.font_size = 48
	note.pixel_size = .00145
	note.outline_size = 0
	note.modulate = Color("2d3a5c")
	note.visibility_range_end = 24.
	note.transform = Transform3D(frame,at+normal*.031-Vector3.UP*.45)
	add_child(note)
	finish_tubes(tubes,24)
	bicycle_lane(walker)
	var wear := HareAvenueWear.new()
	add_child(wear)
	wear.build_shops(self,grain,walker)
	rail_corner(walker)
	cycle_posts(walker)
	# B2432 차양 북동쪽 끝. 샛길 입구를 막지 않는 기둥 한 곳.
	if walker.track_garden:
		walker.lamp_posts.append(walker.track_garden.canopy_post)

## 아래에서 올라와 왼쪽으로 굽는 흰 화살표. 둥근 표지 한 장에 납작한 한 면으로 붙인다.
func bent_arrow(frame: Basis,at: Vector3,radius: float) -> void:
	var outline := PackedVector2Array([Vector2(-.05,-.06),Vector2(-.78,.29),Vector2(-.05,.62),Vector2(-.05,.44)])
	for k in 9:
		outline.append(Vector2(.17,-.10)+Vector2.from_angle(PI*.5*(1.-k/8.))*Vector2(.52,.54))
	outline.append_array([Vector2(.69,-.62),Vector2(.40,-.62)])
	for k in 9:
		outline.append(Vector2(.17,-.10)+Vector2.from_angle(PI*.5*k/8.)*Vector2(.23,.25))
	outline.append(Vector2(-.05,.15))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(frame.z)
	var order := Geometry2D.triangulate_polygon(outline)
	# 앞뒤 어느 쪽으로 감겨도 보이게 뒤집어 한 번 더 넣는다.
	var back := order.duplicate()
	back.reverse()
	for k: int in order+back:
		tool.add_vertex(at+frame*Vector3(outline[k].x*radius,outline[k].y*radius,0))
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = part_material("f7f3df")
	node.visibility_range_end = 120.
	add_child(node)

# N305·N307. 보도 끝 반사봉과 그 뒤의 선로 철기둥은 서로 떨어져 있다.
func cycle_posts(walker: Walk) -> void:
	var tubes := {}
	for i: int in [19,23,31]:
		var base := point_at(i,4.44)+Vector3.UP*.072
		walker.lamp_posts.append(base)
		if i!=31:
			tube(tubes,base+Vector3.UP*.48,.034,.96,"efeee1")
			tube(tubes,base+Vector3.UP*.57,.036,.73,"d39b31")
			tube(tubes,base+Vector3.UP*.94,.037,.065,"fbf3d8")
			continue
		var dir := (line[i-1]-line[i]).normalized()
		dir.y = 0.
		var frame := Basis.looking_at(-dir)
		var center := base+Vector3.UP*2.58
		tube(tubes,base+Vector3.UP*1.28,.044,2.6,STEEL)
		for tint: String in ["e0dfd1","32709d"]:
			var blue := tint=="32709d"
			tube(tubes,Vector3.ZERO,.309 if blue else .342,.043,tint,0.,PI*.5)
			tubes[tint][-1] = Transform3D(frame,center+frame.z*(.036 if blue else 0.))*tubes[tint][-1]
		var face := center+frame.z*.064
		piece(face,Vector3(.072,.43,.012),PAINT,frame)
		for side: float in [-1.,1.]:
			span(face+Vector3.UP*.217,face+frame.x*side*.141+Vector3.UP*.057,.068,.014,PAINT)
		var panel := center-Vector3.UP*.489+frame.z*.074
		piece(panel,Vector3(.642,.229,.039),"626963",frame)
		piece(panel+frame.z*.022,Vector3(.614,.207,.012),PAINT,frame)
		for y: float in [.031,-.037]:
			tube(tubes,center-Vector3.UP*(.489+y),.052,.022,STEEL)
		var label := Label3D.new()
		label.text = "自転車を除く"
		label.font = stop_sign.typeface
		label.font_size = 48
		label.pixel_size = .00192
		label.outline_size = 0
		label.modulate = Color("383632")
		label.visibility_range_end = 24.
		label.transform = Transform3D(frame,panel+frame.z*.032)
		add_child(label)
	finish_tubes(tubes,24)

# 보도 연석의 끝을 차단기 바깥쪽으로 감아 돌린다. 기존 통행면과 선로 경계는 유지한다.
func rail_corner(walker: Walk) -> void:
	# N313·N314. 차도와 거의 같은 높이의 경계석이 노란 턱 앞에서 시작해 보도로 돌아 들어가고, 흰 선이 그 바깥을 따라간다.
	var end := HareCrossing.local_at(point_at(RAIL_START,4.44))
	var stripe := HareCrossing.local_at(point_at(RAIL_START,3.83))
	for part: Array in [
		[[Vector2(4.7,-3.5),Vector2(5.8,-4.55),Vector2(7.3,-5.45),Vector2(8.9,-5.98),end],.17,.05,.020,"62625f"],
		[[Vector2(4.9,-4.75),Vector2(6.0,-5.6),Vector2(7.5,-6.35),Vector2(9.1,-6.72),stripe],.12,.014,.011,SUN_PAINT]]:
		var line_points: Array = part[0]
		var before := Vector3.INF
		for i in (line_points.size()-1)*5+1:
			var k := mini(i/5,line_points.size()-2)
			var p: Vector2 = line_points[k]
			var at := p.cubic_interpolate(line_points[k+1],line_points[maxi(k-1,0)],line_points[mini(k+2,line_points.size()-1)],i/5.-k)
			var next := HareCrossing.world_at(at.x,at.y,0)
			var y := walker.height_at(Vector2(next.x,next.z))
			next.y = (y if is_finite(y) else before.y)
			if before.is_finite():
				span(before+Vector3.UP*part[3],next+Vector3.UP*part[3],part[1],part[2],part[4])
			before = next
	var grass := preload("res://world/buildings/Border.gd").new()
	grass.rng.seed = 313
	for i in 104:
		var t := i/103.
		var root := Vector3(198.75,3.19,-56.83).lerp(Vector3(212.8,3.48,-67.42),t)
		root.z += grass.rng.randf_range(-.17,.21)
		var tint := Color("806541").lerp(Color("c99252"),grass.rng.randf())
		var height := grass.rng.randf_range(.42,.98)*(.85+.22*sin(i*.4))
		for j in 13:
			grass.leaf(root,Vector3.RIGHT.rotated(Vector3.UP,j*2.39+i),height,grass.rng.randf_range(.09,.32),.019,tint)
	var clumps := MeshInstance3D.new()
	clumps.mesh = grass.mesh_from_faces()
	clumps.visibility_range_end = 57.
	add_child(clumps)

# N314·N307. 선로 쪽 회전 유도 점선은 자전거 차로 입구에서 실선으로 바뀐다.
func bicycle_lane(walker: Walk) -> void:
	for k in range(1,8):
		var pos := line[0]+sides[0]*3.75+(line[0]-line[1])*k
		var end := pos+(line[1]-line[0])*.52
		pos.y = walker.height_at(Vector2(pos.x,pos.z))
		end.y = walker.height_at(Vector2(end.x,end.z))
		if is_finite(pos.y) and is_finite(end.y):
			span(pos+Vector3.UP*.029,end+Vector3.UP*.029,.193,.013,SUN_PAINT)
	for i in range(0,21):
		var d := 3.75-1.41*smoothstep(11.,21.,i)
		var d2 := 3.75-1.41*smoothstep(11.,21.,i+1)
		var a := line[i]+sides[i]*d+Vector3.UP*.019
		var b := line[i+1]+sides[i+1]*d2+Vector3.UP*.019
		if i<9:
			var tip := a.lerp(b,.51)
			a.y = walker.height_at(Vector2(a.x,a.z))+.026
			tip.y = walker.height_at(Vector2(tip.x,tip.z))+.026
			if is_finite(a.y) and is_finite(tip.y):
				span(a,tip,.196,.012,SUN_PAINT)
		else:
			span(a,b,.107,.012,SUN_PAINT)
		if i>=8 and i<=19:
			span(a+sides[i]*.758,b+sides[i+1]*.758,1.361,.011,"305671")
	# N307·N305 사이. 중앙선과 양쪽 가장자리 선을 피해서 끊어 칠한다.
	for i: int in [18,21]:
		var origin := line[i]+Vector3.UP*.024
		for j in range(-5,4):
			var at := origin+sides[i]*(j+.5)*.68
			span(at-sides[i]*.198,at+sides[i]*.198,.14,.01,SUN_PAINT)
	for i: int in [19,23]:
		var stop := line[i]+Vector3.UP*.023
		span(stop-sides[i]*.16,stop-sides[i]*3.72,.36,.011,SUN_PAINT)
	var mark := StopMark.new()
	add_child(mark)
	mark.load_type()
	var back := (line[10]-line[14]).normalized()
	mark.basis = Basis(Vector3.UP.cross(back).normalized()*.88,Vector3.UP,back*.52)
	var paint := part_material(SUN_PAINT)
	for j in 3:
		var i := 16-j
		var center := line[i]+sides[i]*(4.61-1.41*smoothstep(11.,21.,i))
		var rise := func(at: Vector2) -> float:
			var offset := Vector3(at.x,center.y,at.y)-center
			return center.y+offset.dot(back)*back.y+.039
		mark.paint_glyph("自転車"[j],center,paint,rise)
	# N303. 상점 앞의 반대 방향 자전거 도색은 샛길 앞에서 끝난다.
	var facing := line[27].direction_to(line[31])
	var other := StopMark.new()
	add_child(other)
	other.typeface = mark.typeface
	other.basis = Basis(Vector3.UP.cross(facing).normalized()*.71,Vector3.UP,facing*.4)
	for i in range(25,33):
		var a := line[i]-sides[i]*4.98+Vector3.UP*.018
		var b := line[i+1]-sides[i+1]*4.98+Vector3.UP*.018
		span(a,b,.98,.008,"476575")
	for j in 3:
		var i := 27+j
		var center := line[i]-sides[i]*4.98
		var rise := func(at: Vector2) -> float:
			var offset := Vector3(at.x,center.y,at.y)-center
			return center.y+offset.dot(facing)*facing.y+.021
		other.paint_glyph("自転車"[j],center,part_material("b2ae9e"),rise)
