extends "res://world/districts/west/StoneRidge.gd"
## 능선 서쪽 끝의 대숲 갈림길. N048·N045·N043 사진에서 읽었다. F128·V04는 돌집 옥상에서 찍은 것이라 보이는 마루와 난간만 둔다.
## 대숲 앞 갈림길에서 왼쪽 수레 비탈과 오른쪽 돌턱 계단이 나란히 올라, 쇠 격자를 건너 큰 석축 밑 산책길로 이어진다.
## 바닥의 줄과 높이는 tools/world/bamboo_turn.py와 같다. 둔덕 속과 옥상 뒤쪽은 추정이다.
const LEFT := [Vector2(45.9,224.9),Vector2(47.4,226.1),Vector2(49.6,227.5),Vector2(52.3,228.6)]
const RIGHT := [Vector2(48.0,222.2),Vector2(49.2,223.3),Vector2(50.9,224.6),Vector2(53.1,225.5)]
const BASE := 84.45
const CREST := 88.0
const DEEP := [1.5,1.35,1.2,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.]
const FORK_WEST := [Vector2(42.73,223.49),Vector2(44.65,219.13)]
const FORK_SOUTH := [Vector2(47.35,218.5),Vector2(49.45,220.85)]
const FORK_NORTH := [Vector2(42.73,223.49),Vector2(43.6,224.05),Vector2(44.9,224.75),Vector2(45.9,224.9)]
const FORK_EDGE := [Vector2(44.65,219.13),Vector2(45.6,219.1),Vector2(46.5,219.2),Vector2(47.35,218.5)]
const GRATE := .46
## 산책길 난간이 시작하는 기둥
const RAIL_TOP := Vector2(56.25,225.6)
const CABINET := Vector2(44.30,224.18)
const WAYMARK := Vector2(48.62,221.62)
const OLD_TREE := Vector2(43.2,226.1)
const SASA := ["6f8f3c","88a24a","5a7a34","9aa65a"]
var cuts_at := []

func build_turn(village: Node3D,height: Callable) -> void:
	start(village,height,"BambooGear",4845)
	var run := 0.
	var total: float = DEEP.reduce(func(a: float,c: float) -> float: return a+c)
	cuts_at = [0.]
	for deep: float in DEEP:
		run += deep
		cuts_at.append(run/total)
	flight_tone = Color(.76,.79,.84)
	fork_floor()
	stone_flight(LEFT,RIGHT,BASE,CREST,cuts_at,"Bamboo")
	rest_floor()
	low_walls()
	banks()
	close("BambooWall_")
	roof_deck()
	close("BambooDeck_")
	wall = Transform3D.IDENTITY
	rails()
	goods()
	green()
	turn_marks(height)
	finish_cards("BambooLeaves",70.)
	finish_masses("BambooGreen")
	finish_sprigs("BambooSprigs")
	finish_tubes(tubes,12)
	gear.finish()
	close("BambooSmall_")

## 계단 길이의 비율 t에서 단 코를 이은 높이
func flight_level(t: float) -> float:
	for i in DEEP.size():
		if t<=cuts_at[i+1]:
			return lerpf(BASE,CREST,(i+(t-cuts_at[i])/(cuts_at[i+1]-cuts_at[i]))/DEEP.size())
	return CREST

func rest_level(p: Vector2) -> float:
	return CREST+.62*clampf((p.x-52.7)/3.3,0.,1.)

func near_line(p: Vector2,a: Vector2,c: Vector2) -> Vector2:
	var t := clampf((p-a).dot(c-a)/(c-a).length_squared(),0.,1.)
	return Vector2(t,p.distance_to(a.lerp(c,t)))

func fork_level(p: Vector2) -> float:
	var total := 0.
	var mix := 0.
	for q: Array in [[FORK_WEST[1],FORK_WEST[0],84.05,84.05],[FORK_SOUTH[0],FORK_SOUTH[1],83.90,83.97],[LEFT[0],RIGHT[0],BASE,BASE]]:
		var near := near_line(p,q[0],q[1])
		var w := 1./(near.y*near.y+1e-4)
		total += w
		mix += w*lerpf(q[2],q[3],near.x)
	return mix/total

# --- 바닥 ------------------------------------------------------------------

func fork_floor() -> void:
	var level := func(p: Vector2) -> float: return fork_level(p)
	var skin := floor_skin(Color(.46,.48,.505))
	var cells := []
	for side: Array in [[FORK_NORTH,[FORK_EDGE[0],FORK_EDGE[1],FORK_EDGE[2],FORK_EDGE[3]]],[[LEFT[0],RIGHT[0]],FORK_SOUTH]]:
		for k in 3:
			var strip_of := func(s: float) -> Array: return range(side[0].size()).map(func(i: int) -> Vector2: return (side[0][i] as Vector2).lerp(side[1][i],s))
			cells.append_array(floor_cells(strip_of.call(k/3.),strip_of.call((k+1)/3.),level,false))
	sheet(cells,skin,"BambooFork")
	# 서쪽 계단에서 올라서는 돌턱
	var kerb := SurfaceTool.new()
	kerb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rough := FastNoiseLite.new()
	rough.seed = 48
	rough.frequency = .8
	var a: Vector2 = FORK_WEST[0]
	var c: Vector2 = FORK_WEST[1]
	for k in 5:
		kerb_stone(kerb,rough,a.lerp(c,k/5.+.002),a.lerp(c,(k+1)/5.-.002),Vector2(.915,.403),83.80,84.055+dice.randf_range(-.008,.008),.20)
	stones_up(kerb,"BambooSill")

func rest_floor() -> void:
	# 산책길 앞에서 쇠 격자 폭만큼 물러나 끝난다.
	var u: Vector2 = (WAY_IN[0]-WAY_OUT[0]).normalized()
	var back := Vector2(-u.y,u.x)*GRATE
	if back.x>0.:
		back = -back
	var level := func(p: Vector2) -> float: return rest_level(p)
	sheet(floor_cells([LEFT[3],Vector2(54.0,228.72),WAY_IN[0]+back],[RIGHT[3],Vector2(54.6,225.55),WAY_OUT[0]+back],level),floor_skin(Color(.50,.52,.54)),"BambooRest")
	# 맨 위 단과 참 사이의 돌턱
	var kerb := SurfaceTool.new()
	kerb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rough := FastNoiseLite.new()
	rough.seed = 61
	rough.frequency = .8
	var ahead: Vector2 = ((LEFT[3]+RIGHT[3])-(LEFT[2]+RIGHT[2])).normalized()
	for k in 3:
		var p: Vector2 = LEFT[3].lerp(RIGHT[3],lerpf(RAMP,1.,k/3.)+.002)
		var q: Vector2 = LEFT[3].lerp(RIGHT[3],lerpf(RAMP,1.,(k+1)/3.)-.002)
		kerb_stone(kerb,rough,p,q,ahead,CREST-.12,CREST+.078,.22)
	stones_up(kerb,"BambooTopKerb")
	# 길을 가로지르는 쇠 격자 세 장
	var a: Vector2 = WAY_IN[0]+back*.5-u*.02
	var c: Vector2 = WAY_OUT[0]+back*.5+u*.02
	for k in 3:
		var p := ground_at(a.lerp(c,k/3.),rest_level(a.lerp(c,k/3.)))
		var q := ground_at(a.lerp(c,(k+1)/3.),rest_level(a.lerp(c,(k+1)/3.)))
		var x := q-p
		var z := Vector3(back.x,0,-back.y).normalized()
		z.y = rest_level(a+back*.5)-rest_level(a)
		z = Vector3(z.x,z.y/(GRATE*.5),z.z).normalized()
		gear.put("lane_grate_long",Transform3D(Basis(x,z.cross(x).normalized(),z),p.lerp(q,.5)))

# --- 낮은 담과 턱 -------------------------------------------------------------

## 위가 둥글게 닳은 콘크리트 담. line의 y는 윗면 높이이고 deep만큼 땅으로 내려간다.
func low_wall(line: Array,deep: float,wide: float,title: String,gain := Color(.62,.61,.575)) -> void:
	var spots: Array[Vector3] = []
	for i in line.size()-1:
		var parts := maxi(1,roundi((line[i] as Vector3).distance_to(line[i+1])/.16))
		for k in parts:
			spots.append((line[i] as Vector3).cubic_interpolate(line[i+1],line[maxi(i-1,0)],line[mini(i+2,line.size()-1)],float(k)/parts))
	spots.append(line[-1])
	var rough := FastNoiseLite.new()
	rough.seed = 77
	rough.frequency = 1.1
	var rows := []
	var run := 0.
	for i in spots.size():
		var p := spots[i]
		if i>0:
			run += p.distance_to(spots[i-1])
		var way := spots[mini(i+1,spots.size()-1)]-spots[maxi(i-1,0)]
		var n := Vector3(way.x,0,way.z).normalized().cross(Vector3.UP)
		var chip := .030*maxf(0.,rough.get_noise_2d(run*3.,4.)-.12)
		var top := p.y+.012*rough.get_noise_2d(run*1.3,9.)
		var half := wide*.5
		var row := []
		var v := 0.
		var last := Vector2.INF
		for q: Array in [[-half-.012,-deep,.42],[-half-.008,-deep*.55,.72],[-half,-.12,.95],[-half+.004+chip*.4,-.034-chip,1.],[-half+.030+chip,-.005-chip*.3,1.04],[0.,0.,1.],[half-.030-chip*.6,-.005,1.04],[half-.004,-.034-chip*.5,1.],[half,-.12,.95],[half+.008,-deep*.55,.72],[half+.012,-deep,.42]]:
			var at := Vector2(q[0],q[1])
			v += 0. if last==Vector2.INF else last.distance_to(at)
			last = at
			var spot_of := Vector3(p.x,top+at.y,p.z)+n*(at.x+.006*rough.get_noise_2d(run*4.,at.y*5.+at.x*9.))
			var blot := clampf(q[2]+.30*rough.get_noise_2d(run*2.2+30.,v*3.),.3,1.08)
			var moss := smoothstep(.10,.42,rough.get_noise_2d(run*1.7+80.,v*2.))*.45
			row.append([spot_of,Vector2(run,v),Color(blot*(1.-moss*.35),blot*(1.-moss*.12),blot*(1.-moss*.55))])
		rows.append(row)
	var cells := []
	for i in rows.size()-1:
		for j in rows[i].size()-1:
			var c := [rows[i][j],rows[i+1][j],rows[i+1][j+1],rows[i][j+1]]
			cells.append([c.map(func(e: Array) -> Vector3: return e[0]),c.map(func(e: Array) -> Vector2: return e[1]),c.map(func(e: Array) -> Color: return e[2])])
	for i: int in [0,rows.size()-1]:
		for j in 5:
			var c := [rows[i][j],rows[i][j+1],rows[i][9-j],rows[i][10-j]]
			if i>0:
				c.reverse()
			cells.append([c.map(func(e: Array) -> Vector3: return e[0]),c.map(func(e: Array) -> Vector2: return Vector2(e[0].x+e[0].z,e[0].y)),c.map(func(e: Array) -> Color: return e[2])])
	sheet(cells,floor_skin(gain,"p_conc_pebbled",1.1),title)

func top_at(p: Vector2,y: float) -> Vector3:
	return Vector3(p.x,y,-p.y)

func low_walls() -> void:
	# 계단 오른쪽을 따라 내려와 길표지 앞에서 둥글게 돌아 바닷길 옆으로 간다.
	var line := [top_at(RAIL_TOP+Vector2(-.05,-.10),88.62+.13),top_at(Vector2(54.6,225.45),88.36+.20)]
	for t: float in [1.,.84,.68,.52,.36,.2,.06]:
		var row := pair_at(LEFT,RIGHT,t)
		var out: Vector2 = ((row[1] as Vector2)-row[0]).normalized()
		line.append(top_at(row[1]+out*.10,flight_level(t)+.44))
	line.append_array([top_at(Vector2(48.22,221.93),84.72),top_at(Vector2(48.50,221.72),84.52),top_at(Vector2(48.68,221.58),84.47)])
	low_wall(line,1.0,.19,"BambooStairWall")
	low_wall([top_at(Vector2(48.66,221.60),84.46),top_at(Vector2(49.50,221.02),84.42),top_at(Vector2(50.75,219.92),84.20),top_at(Vector2(52.0,218.80),83.85),top_at(Vector2(53.7,217.52),83.30),top_at(Vector2(54.7,216.82),82.95)],1.0,.21,"BambooSeaWall",Color(.66,.64,.59))
	# 비탈길 왼쪽의 낮은 턱
	var kerb := [top_at(Vector2(42.66,223.62),84.17)]
	for p: Vector2 in [Vector2(43.55,224.18),Vector2(44.86,224.88)]:
		kerb.append(top_at(p,fork_level(p)+.10))
	for t: float in [.03,.2,.4,.6,.8,1.]:
		var row := pair_at(LEFT,RIGHT,t)
		var out: Vector2 = ((row[0] as Vector2)-row[1]).normalized()
		kerb.append(top_at(row[0]+out*.09,flight_level(t)+.11))
	kerb.append_array([top_at(Vector2(54.0,228.84),88.25+.13),top_at(Vector2(55.72,229.06),88.57+.15)])
	low_wall(kerb,.55,.15,"BambooKerb")
	low_wall([top_at(FORK_EDGE[0]+Vector2(-.05,-.10),84.12),top_at(FORK_EDGE[1]+Vector2(0,-.12),84.11),top_at(FORK_EDGE[2]+Vector2(.05,-.11),84.09),top_at(Vector2(47.32,218.40),84.02)],.9,.16,"BambooEdge")
	# 담쟁이를 인 담. 가운데가 트여 작은 돌계단으로 오른다.
	low_wall([top_at(Vector2(42.95,224.75),85.40),top_at(Vector2(44.0,225.25),85.44),top_at(Vector2(45.12,225.62),85.50)],1.6,.17,"BambooIvyWallA",Color(.68,.67,.63))
	low_wall([top_at(Vector2(46.02,226.10),85.62),top_at(Vector2(46.9,226.72),85.86),top_at(Vector2(48.0,227.42),86.40),top_at(Vector2(48.9,227.95),86.72)],1.6,.17,"BambooIvyWallB",Color(.68,.67,.63))
	var step := SurfaceTool.new()
	step.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rough := FastNoiseLite.new()
	rough.seed = 5
	rough.frequency = .8
	var a := Vector2(45.17,225.38)
	var c := Vector2(46.03,225.92)
	var ahead := Vector2(-.53,.85)
	for k in 4:
		kerb_stone(step,rough,a+ahead*.30*k,c+ahead*.30*k,ahead,84.35+k*.17,84.70+k*.17,.36)
	stones_up(step,"BambooNookSteps")
	# 비탈 옆의 깨진 콘크리트 화단
	var spot_of := pair_at(LEFT,RIGHT,.66)
	var u: Vector2 = ((pair_at(LEFT,RIGHT,.72)[0] as Vector2)-spot_of[0]).normalized()
	var n := Vector2(-u.y,u.x)
	var from: Vector2 = spot_of[0]+n*.26
	var y := flight_level(.66)
	for q: Array in [[Vector2(0,0),Vector2(1.45,0),.50],[Vector2(0,.0),Vector2(0,.55),.46],[Vector2(1.45,0),Vector2(1.45,.55),.38]]:
		var p0: Vector2 = from+u*q[0].x+n*q[0].y
		var p1: Vector2 = from+u*q[1].x+n*q[1].y
		low_wall([top_at(p0,y+q[2]+.12),top_at(p1,y+q[2]+.14)],.75,.10,"BambooBox",Color(.76,.75,.70))
	prism([from+u*.05+n*.05,from+u*1.4+n*.05,from+u*1.4+n*.7,from+u*.05+n*.7],y-.4,y+.45,"s#5d5444")

# --- 둔덕 ------------------------------------------------------------------

## 안쪽 줄에서 바깥 줄까지 부푼 흙. 바깥 줄은 구운 땅 밑으로 파고든다.
func bank(inner: Array,outer: Array,hump: float,title: String) -> void:
	var rough := FastNoiseLite.new()
	rough.seed = 45
	rough.frequency = .7
	var cells := []
	# 어느 쪽으로 이어도 윗면이 하늘을 보게 한다.
	var up := ((inner[1]-inner[0]) as Vector3).cross(outer[0]-inner[0]).y>0.
	for i in inner.size()-1:
		for k in 4:
			for j in 6:
				var points := []
				var tones := []
				for q: Vector2 in [Vector2(k,j),Vector2(k,j+1),Vector2(k+1,j+1),Vector2(k+1,j)] if up else [Vector2(k,j),Vector2(k+1,j),Vector2(k+1,j+1),Vector2(k,j+1)]:
					var s := q.y/6.
					var p: Vector3 = (inner[i] as Vector3).lerp(inner[i+1],q.x/4.).lerp((outer[i] as Vector3).lerp(outer[i+1],q.x/4.),s)
					p.y += sin(PI*s)*(hump+.12*rough.get_noise_2d(p.x*2.,p.z*2.))
					points.append(p)
					var d := .75+.3*rough.get_noise_2d(p.x*3.+9.,p.z*3.)
					tones.append(Color(d,d,d))
				cells.append([points,points.map(func(v: Vector3) -> Vector2: return Vector2(v.x,-v.z)),tones])
	sheet(cells,floor_skin(Color(.60,.66,.53),"p_soil_weedy",1.5),title)

func banks() -> void:
	# 계단 담의 뒤쪽 줄에서 바닷길 옆 담까지
	var behind := [Vector3(48.50,84.30,-221.70)]
	for t: float in [.06,.2,.36,.52,.68,.84,1.]:
		var row := pair_at(LEFT,RIGHT,t)
		behind.append(top_at(row[1]+((row[1] as Vector2)-row[0]).normalized()*.12,flight_level(t)+.12))
	behind.append_array([Vector3(54.6,88.35,-225.35),Vector3(56.3,88.55,-225.45)])
	bank(behind,[Vector3(48.85,84.2,-221.6),Vector3(49.2,84.25,-221.35),Vector3(49.7,84.2,-221.0),Vector3(50.2,84.12,-220.55),Vector3(50.85,84.0,-219.98),Vector3(52.1,83.72,-218.86),Vector3(53.0,83.45,-218.15),Vector3(53.75,83.15,-217.62),Vector3(56.2,86.5,-223.2),Vector3(57.4,87.2,-224.0)],.55,"BambooMound")
	bank([Vector3(43.0,84.75,-224.80),Vector3(44.0,85.2,-225.32),Vector3(45.10,85.3,-225.70),Vector3(45.35,85.20,-226.45),Vector3(46.0,85.5,-226.2),Vector3(46.95,85.75,-226.82),Vector3(48.0,86.3,-227.5),Vector3(49.2,86.65,-227.75),Vector3(50.9,87.35,-228.35),Vector3(52.2,87.92,-228.85),Vector3(54.0,88.3,-229.0),Vector3(56.15,88.64,-229.12)],
		[Vector3(41.9,82.7,-226.3),Vector3(43.0,84.0,-227.4),Vector3(44.0,84.9,-228.3),Vector3(45.0,85.6,-228.8),Vector3(46.0,86.2,-229.2),Vector3(47.0,86.4,-229.4),Vector3(48.2,86.5,-229.6),Vector3(49.4,86.5,-229.9),Vector3(51.0,86.6,-230.3),Vector3(52.8,86.8,-230.9),Vector3(54.6,87.9,-231.3),Vector3(56.9,89.1,-231.6)],.10,"BambooNorth")
	# 턱과 담 밑에 깔려 틈을 막는 흙
	var under := []
	var beyond := []
	for t: float in [0.,.2,.4,.6,.8,1.]:
		var row := pair_at(LEFT,RIGHT,t)
		var out: Vector2 = ((row[0] as Vector2)-row[1]).normalized()
		under.append(top_at(row[0]-out*.06,flight_level(t)-.07))
		beyond.append(top_at(row[0]+out*(1.7 if t<.5 else .9),flight_level(t)+(.05 if t<.5 else -.12)))
	under.append_array([top_at(Vector2(54.0,228.66),88.16),top_at(Vector2(56.1,228.9),88.50)])
	beyond.append_array([top_at(Vector2(54.0,229.7),88.1),top_at(Vector2(56.4,230.0),88.6)])
	bank(under,beyond,0.,"BambooUnder")
	bank([top_at(Vector2(42.6,223.42),83.98),top_at(Vector2(43.6,223.98),84.08),top_at(Vector2(44.9,224.68),84.28),top_at(Vector2(46.0,224.95),84.42),top_at(Vector2(47.3,226.0),84.95)],[top_at(Vector2(41.6,226.0),82.9),top_at(Vector2(43.0,227.2),84.1),top_at(Vector2(44.6,227.9),85.0),top_at(Vector2(46.4,227.9),85.5),top_at(Vector2(48.3,228.6),86.3)],-.10,"BambooUnderWest")
	# 배전함 둘레의 흙과 갈림길 남쪽 턱 아래의 비탈
	bank([Vector3(42.5,84.05,-223.7),Vector3(43.5,84.24,-224.24),Vector3(44.85,84.45,-224.95),Vector3(46.0,84.75,-225.3)],[Vector3(42.7,84.2,-224.75),Vector3(43.9,84.4,-225.2),Vector3(45.0,84.55,-225.6),Vector3(46.05,84.8,-226.05)],.03,"BambooNook")
	bank([Vector3(43.9,83.6,-219.2),Vector3(44.6,83.95,-218.98),Vector3(45.6,83.95,-218.92),Vector3(46.55,83.95,-219.05),Vector3(47.3,83.85,-218.35)],[Vector3(43.9,81.6,-217.3),Vector3(44.8,82.2,-217.2),Vector3(45.8,82.5,-217.1),Vector3(46.6,82.8,-217.1),Vector3(47.2,82.9,-217.2)],.06,"BambooSouth")

# --- 돌집 옥상 --------------------------------------------------------------

## F128·V04의 옥상. 걸어 올라가는 길이 없어 아래와 정상에서 보이는 만큼만 만든다.
func roof_deck() -> void:
	const W := 9.6
	const D := 10.2
	const Y := 101.78
	frame(Vector3(56.85,0,-232.52),Vector3(.9869,0,-.1611))
	b(W*.5,Y+.012,-D*.5,W+.9,.024,D+.9,"s#b9bbba")
	# 주황 마루널. 계단 구멍 앞에서 끊긴다.
	var hole := Rect2(4.6,-9.2,4.0,2.3)
	for k in 62:
		var z := -.35-k*.153
		var tint: String = ["c07a48","b87243","c5804e","bd7646"][dice.randi()%4]
		if z<hole.end.y+.06 and z>hole.position.y-.06:
			b((hole.position.x+.3)*.5,Y+.05,z,hole.position.x-.3,.05,.146,"w#"+tint)
			b((hole.end.x+W-.3)*.5,Y+.05,z,W-.3-hole.end.x,.05,.146,"w#"+tint)
		else:
			b(W*.5,Y+.05,z,W-.6,.05,.146,"w#"+tint)
	# 계단 구멍: 흰 벽과 내려가는 단
	var mid := hole.get_center()
	b(mid.x,Y+.03,mid.y,hole.size.x,.02,hole.size.y,"34363a")
	for k in 5:
		b(hole.position.x+.35+k*.30,Y+.16-k*.028,mid.y,.28,.03,hole.size.y-.2,"d4d4ce")
	fence_run([Vector2(hole.position.x,hole.position.y),Vector2(hole.end.x,hole.position.y),hole.end,Vector2(hole.position.x+1.,hole.end.y)],Y,false)
	b(mid.x,Y+.24,hole.end.y+.20,hole.size.x+.1,.05,.40,"w#c98350")
	b(mid.x,Y+.13,hole.end.y+.37,hole.size.x,.20,.03,"w#b87243")
	# 서쪽과 북쪽은 뿌연 판, 바다 쪽은 흰 살 난간
	fence_run([Vector2(-.3,.25),Vector2(-.3,-D-.3),Vector2(W+.3,-D-.3)],Y,true)
	fence_run([Vector2(W+.3,-D-.3),Vector2(W+.3,.25),Vector2(-.3,.25)],Y,false)

func fence_run(line: Array,y: float,panes: bool) -> void:
	for i in line.size()-1:
		var a := Vector3(line[i].x,y,line[i].y)
		var c := Vector3(line[i+1].x,y,line[i+1].y)
		var parts := maxi(1,roundi(a.distance_to(c)/1.05))
		for k in parts+1:
			var p := a.lerp(c,float(k)/parts)
			b(p.x,y+.56,p.z,.05,1.12,.05,"d9dbda")
		bar(a+Vector3.UP*1.13,c+Vector3.UP*1.13,.055,"e2e4e3")
		bar(a+Vector3.UP*.10,c+Vector3.UP*.10,.035,"d3d5d4")
		var turn := absf(c.x-a.x)<.01
		if panes:
			for k in parts:
				var p := a.lerp(c,(k+.5)/parts)
				var wide := a.distance_to(c)/parts-.07
				b(p.x,y+.60,p.z,.012 if turn else wide,.94,wide if turn else .012,"9aa3a0")
		else:
			for k in range(1,roundi(a.distance_to(c)/.13)):
				var p := a.lerp(c,k/roundf(a.distance_to(c)/.13))
				b(p.x,y+.61,p.z,.018,1.,.018,"dfe1e0")

# --- 난간과 물건 -------------------------------------------------------------

func rails() -> void:
	var goods_of := preload("res://world/districts/west/StoneGoods.gd")
	# 셋째 단부터 산책길 난간까지
	var up: Array[Vector3] = []
	for t: float in [.165,.33,.50,.67,.84,1.]:
		var row := pair_at(LEFT,RIGHT,t)
		var in_of: Vector2 = ((row[0] as Vector2)-row[1]).normalized()
		up.append(top_at(row[1]+in_of*.05,flight_level(t)+.05))
	up.append(top_at(Vector2(54.7,225.60),rest_level(Vector2(54.7,225.6))))
	up.append(top_at(RAIL_TOP,88.62))
	goods_of.rail(gear,up,[6])
	# 갈림길 남쪽. 바닷길 난간으로 이어진다.
	var low: Array[Vector3] = [top_at(Vector2(44.12,219.20),83.93),top_at(Vector2(45.35,219.02),84.03),top_at(Vector2(46.6,218.98),84.02),top_at(Vector2(47.76,218.16),83.70)]
	goods_of.rail(gear,low,[0])

func goods() -> void:
	var stand := func(key: String,p: Vector2,y: float,out: Vector2) -> void:
		gear.put(key,Transform3D(Basis(Vector3.UP,atan2(out.x,-out.y)),top_at(p,y)))
		feet.append(top_at(p,y))
	stand.call("lane_cabinet_post",CABINET,fork_level(CABINET)+.03,Vector2(.62,-.78))
	stand.call("lane_waymark_rose",WAYMARK,84.02,Vector2(-.94,-.34))
	stand.call("lane_post_worn",Vector2(42.62,223.86),84.05,Vector2(.9,-.4))
	gear.put("lane_elbow_vent",Transform3D(Basis(Vector3.UP,atan2(.55,.83)),top_at(Vector2(46.45,226.42),85.72)))
	gear.put("lane_light_stake",Transform3D(Basis(Vector3.UP,atan2(-.5,-.85)),top_at(Vector2(52.2,224.55),87.45)))
	gear.put("school_palm",Transform3D(Basis(Vector3.UP,.7).scaled(Vector3.ONE*.8),top_at(Vector2(41.5,225.6),82.3)))
	feet.append(top_at(OLD_TREE,84.55))
	# 바람에 몰린 낙엽. 배전함 앞이 가장 두껍다.
	for q: Array in [[Vector2(44.95,223.95),1.05],[Vector2(44.3,223.35),1.],[Vector2(45.6,224.1),.8],[Vector2(43.6,222.9),.9],[Vector2(46.1,220.0),.9],[Vector2(47.0,221.3),.8],[Vector2(45.1,219.9),.9],[Vector2(43.8,221.4),.8]]:
		var p: Vector2 = q[0]
		litter(p,q[1],func(at_of: Vector2) -> float: return fork_level(at_of))
	for q: Array in [[.10,.10,.8],[.24,.08,.7],[.38,.14,.7],[.55,.08,.7],[.74,.10,.7],[.93,.12,.7]]:
		var row := pair_at(LEFT,RIGHT,q[0])
		litter((row[0] as Vector2).lerp(row[1],q[1]+.05),q[2],func(at_of: Vector2) -> float: return ramp_level(at_of))
	for p: Vector2 in [Vector2(54.4,227.9),Vector2(53.6,226.2)]:
		litter(p,.8,func(at_of: Vector2) -> float: return rest_level(at_of))

func ramp_level(p: Vector2) -> float:
	var best := INF
	var level := 0.
	for i in 61:
		var row := pair_at(LEFT,RIGHT,i/60.)
		var far := near_line(p,row[0],row[1]).y
		if far<best:
			best = far
			level = flight_level(i/60.)
	return level

# 바닥이 기운 만큼 눕혀 뿌린다.
func litter(p: Vector2,big: float,level: Callable) -> void:
	var turn := dice.randf()*TAU
	var x := Vector2(cos(turn),sin(turn))
	var z := Vector2(-x.y,x.x)
	var y: float = level.call(p)
	var ax := Vector3(x.x,(level.call(p+x*.3)-level.call(p-x*.3))/.6,-x.y)
	var az := Vector3(z.x,(level.call(p+z*.3)-level.call(p-z*.3))/.6,-z.y)
	var up := ax.cross(az).normalized()
	if up.y<0.:
		up = -up
		az = -az
	gear.put("lane_litter_patch",Transform3D(Basis(ax*big,up,az*big),top_at(p,y+.006)))

# --- 풀과 덩굴 ---------------------------------------------------------------

func green() -> void:
	var put_green := func(key: String,p: Vector3,out: Vector2,big: float) -> void:
		gear.put(key,Transform3D(Basis(Vector3.UP,atan2(out.x,-out.y)).scaled(Vector3.ONE*big),p))
	# 담을 넘쳐 늘어진 담쟁이. 원점은 담 앞면의 윗줄이다.
	for q: Array in [[Vector2(43.55,225.0),85.42,1.05],[Vector2(44.75,225.42),85.47,.62],[Vector2(47.35,226.93),86.02,1.],[Vector2(48.5,227.62),86.55,.8]]:
		put_green.call("lane_ivy_mat",top_at(q[0],q[1]),Vector2(.45,-.89) if q[0].x<46. else Vector2(.55,-.83),q[2])
	# 석축 서쪽 면을 타고 오르는 담쟁이. 벽은 위로 갈수록 뒤로 눕는다.
	var out := Vector3(-1.,.066,.018).normalized()
	var side := Vector3(.018,0,1.)
	gear.put("lane_ivy_wall",Transform3D(Basis(side,out.cross(side).normalized()*1.2,out),Vector3(55.96,88.9,-233.85)))
	var face := func(p: Vector2) -> Vector3: return Vector3(56.6-.62*(1.-clampf((p.y-88.)/9.3,0.,1.))-.045+(p.x-232.2)*-.018,p.y,-p.x)
	for q: Array in [[232.6,88.6,8.2,13,-.02],[233.2,88.6,7.6,15,-.04],[234.0,88.6,6.6,15,-.08],[234.9,88.5,5.4,14,-.12],[235.9,88.5,4.0,12,-.12]]:
		creeper(face,Vector3(-1,.066,0),Vector2(q[0],q[1]),q[2],q[3],.07,["6f9a34","84ad42","5d862d","98b548","74993a","4f7a2b","83a63e","8a4a30"],q[4],.58)
	# 둔덕: 아래는 조릿대, 위는 칡
	for q: Array in [[49.25,84.55,221.75,1.05],[50.0,84.75,221.35,1.1],[50.85,84.75,220.65,1.],[51.7,84.55,219.85,1.1],[52.7,84.2,218.95,1.05],[53.7,83.85,218.25,1.],[49.35,84.95,222.45,1.],[50.3,85.3,222.0,1.1],[51.3,85.35,221.2,1.05],[52.4,85.2,220.3,1.05]]:
		put_green.call("lane_sasa_clump",Vector3(q[0],q[1],-q[2]),Vector2(-.75,-.66).rotated(dice.randf_range(-.4,.4)),q[3]*dice.randf_range(.9,1.1))
	for q: Array in [[50.6,85.6,223.05,.85],[52.1,86.2,223.2,1.],[53.4,86.9,224.0,.95],[53.7,86.3,222.2,1.05],[55.2,87.4,223.9,1.],[51.6,85.9,221.9,.9],[52.6,87.0,224.45,.7],[54.0,87.9,224.75,.75],[55.6,88.1,224.75,.8],[49.4,84.95,222.75,.55]]:
		put_green.call("lane_kudzu_bank",Vector3(q[0],q[1],-q[2]),Vector2(-.5,.85).rotated(dice.randf_range(-.8,.8)),q[3])
	# 담 앞의 좁은 흙에는 조릿대와 낙엽, 가로등 옆 빈 비탈에는 칡
	for q: Array in [[43.35,84.35,224.62,.55],[44.75,84.55,225.28,.50],[46.75,85.05,226.22,.55],[47.75,85.6,226.95,.5]]:
		put_green.call("lane_sasa_clump",Vector3(q[0],q[1],-q[2]),Vector2(.5,-.85).rotated(dice.randf_range(-.5,.5)),q[3])
	for q: Array in [[44.1,84.52,224.98,.6],[45.5,84.72,225.3,.6],[46.3,84.95,225.75,.55]]:
		litter(Vector2(q[0],q[2]),q[3],func(_p: Vector2) -> float: return q[1])
	for q: Array in [[54.75,88.55,230.1,.62],[55.75,88.95,230.9,.55]]:
		put_green.call("lane_kudzu_bank",Vector3(q[0],q[1],-q[2]),Vector2(.3,-.9),q[3])
	# 북쪽 비탈의 키 큰 풀과 떨기
	for q: Array in [[47.4,86.3,228.4,.7,3],[49.0,86.8,229.4,.75,0],[50.2,87.1,230.2,.85,1],[51.7,87.5,230.3,.8,0],[55.0,89.05,230.0,.50,0],[55.9,89.2,230.75,.42,1],[55.75,89.55,231.7,.45,2],[54.2,88.5,232.2,.65,0],[53.0,88.0,230.3,.75,1],[54.4,88.5,230.6,.65,2],[45.6,85.8,228.0,.7,1],[44.2,85.3,227.4,.6,2],[42.9,84.6,226.9,.7,0],[55.2,88.9,232.0,.6,0]]:
		shrub(Vector3(q[0],q[1],-q[2]),Vector3(q[3]*1.25,q[3]*.85,q[3]),2300,[["44682f","567f3a","385a29","6b9546"],["5d8b34","7aa444","48702a","8fb552"],["3c6034","4c7440","31522c","5d8550"],["6a8a4a","7f9b58","55763c"]][q[4]],.95)
	# 갈림길 옆 도랑과 담 뒤를 메우는 낮은 풀
	for q: Array in [[43.4,84.7,225.9,.45],[44.6,85.3,226.6,.5],[46.4,86.0,227.5,.5],[49.4,86.9,228.4,.42],[51.2,87.5,229.0,.45],[52.8,88.05,229.4,.42],[53.9,88.25,229.8,.42],[54.9,88.5,230.0,.45],[45.6,85.4,227.0,.4],[45.3,83.8,218.1,.42],[46.5,83.7,217.8,.45],[44.2,83.3,218.2,.4]]:
		shrub(Vector3(q[0],q[1],-q[2]),Vector3(q[3]*1.3,q[3]*.8,q[3]),1300,["44682f","567f3a","385a29","6b9546","7f9b58"],.8)
	# 화단에서 넘친 풀과 담 밑의 잡초
	var box := pair_at(LEFT,RIGHT,.70)
	shrub(top_at(box[0]+Vector2(-.35,.42),flight_level(.7)+.55),Vector3(.55,.38,.40),1500,["5d8b34","7aa444","48702a"],.8)
	for i in 90:
		var t := dice.randf()
		var row := pair_at(LEFT,RIGHT,t)
		var u: float = [.015,.96,RAMP][i%3]+dice.randf_range(-.012,.012)
		tuft(top_at((row[0] as Vector2).lerp(row[1],u),flight_level(t)+(.05 if i%3==1 else .0)))
	for i in 60:
		var line: Array = [FORK_NORTH,FORK_EDGE][i%2]
		var k := dice.randi()%3
		var p: Vector2 = (line[k] as Vector2).lerp(line[k+1],dice.randf())
		tuft(top_at(p,fork_level(p)))

func turn_marks(height: Callable) -> void:
	var marks := HareMarks.new(4845)
	marks.name = "BambooMarks"
	marks.ground = func(p: Vector2) -> float: return height.call(p)+.02
	add_child(marks)
	for q: Array in [[Vector2(45.2,221.6),1.7,.3],[Vector2(46.6,220.4),1.5,1.4],[Vector2(44.3,222.6),1.3,2.2],[Vector2(47.0,222.9),1.5,.8],[Vector2(54.4,227.2),1.4,.5],[Vector2(53.4,226.8),1.1,2.6]]:
		var p: Vector2 = q[0]
		marks.put("crack",top_at(p,height.call(Vector2(p.x,-p.y))),Vector3.UP,Vector2(q[1],q[1]),.9,q[2])
	for q: Array in [[Vector2(45.9,221.0),1.6],[Vector2(44.2,220.6),1.4],[Vector2(46.8,219.9),1.2]]:
		var p: Vector2 = q[0]
		marks.put("tarmac",top_at(p,height.call(Vector2(p.x,-p.y))),Vector3.UP,Vector2(q[1],q[1]),.6,dice.randf()*3.)
	marks.finish()
