extends RefCounted
## N228에서 본 가로 배수로와 N231 돌계단. 가로·세로는 이 골목의 지역 좌표(m).
const INLET := [
	[-4.61,.94,-4.78,-.14,-4.39],[-3.22,.72,-3.42,-.33,-4.77],
	[-1.84,.61,-1.91,-.41,-5.19],[-.89,.52,-.92,-.43,-5.44],
	[0.,.53,0.,-.47,-5.56],[.86,.59,.86,-.39,-5.67],
	[1.38,.65,1.05,-.41,-5.71],[1.76,.735,1.73,-.69,-5.77],
	[2.42,-.08,1.81,-1.74,-5.77],[2.90,-1.,2.44,-2.08,-5.77]
]
const OUTLET := [
	[3.85,-.46,3.30,-2.35,-5.77],[4.19,-.69,4.21,-2.22,-5.994],
	[4.91,-1.03,4.91,-2.14,-6.14],[5.60,-.86,5.99,-1.78,-6.26],
	[6.45,-.61,6.81,-1.36,-6.37],[8.12,.14,8.47,-.62,-6.58],
	[9.52,.77,9.87,.01,-6.77],[11.61,1.75,11.98,.97,-7.04],
	[11.96,2.22,12.31,1.51,-7.09],[12.60,2.52,12.95,1.81,-7.16],
	[13.53,2.96,13.88,2.25,-7.27],[15.84,4.05,16.19,3.34,-7.55]
]
const BASE := -5.77
const STONE := "82786a"
const WALL := "999080"
const CAP := "555862"
var origin: Vector2
var east: Vector2
var north: Vector2
var red: Vector3
var blue: Vector3
var grate_a: Vector3
var grate_b: Vector3
var top: Vector3
var bottom: Vector3
var nosings: Array[Vector3] = []
var gate: Vector3
var roof_joint: Vector3
var branch: Array[Vector2] = []

func p(u: float,v: float) -> Vector2:
	return origin+east*u+north*v

func build(scene,route: Array[Vector2],a: Vector2,b: Vector2,z: float) -> void:
	east = scene.FACE*.55919+scene.SIDE*.82904
	north = -east.orthogonal()
	origin = (a+b)*.5+east*5.87-north*.45
	branch.clear()
	for row in INLET+OUTLET:
		var l := p(row[0],row[1])
		var r := p(row[2],row[3])
		var h: float = row[4]
		scene.strip(a,b,r,l,z,h,"635f60")
		scene.beam((a+b)*.5,(l+r)*.5,-15.,h-.27,1.57,STONE)
		if row==OUTLET[0]:
			stairs(scene,a,l)
			route.append_array(branch)
			var down := branch.duplicate()
			down.reverse()
			route.append_array(down)
		else:
			var height := 1.46 if row[0]>=5. else (2.52 if row[0]<0. else 1.72)
			if row==INLET[-1] or row==OUTLET[1]:
				height = .05
			if row!=INLET[-1] and row!=INLET[-2] and row[0]<9.52:
				scene.wall(a,l,z,h,height,STONE)
			var off := (b-a).normalized()*.117
			scene.quad(scene.xyz(a,z+.006),scene.xyz(l,h+.006),scene.xyz(l+off,h+.006),scene.xyz(a+off,z+.006),"49494a")
		if row==OUTLET[6]:
			scene.wall(a,l,z,h,1.51,STONE)
		if row==OUTLET[-2]:
			side_flight(scene,route,a,l)
		if row[0]<=1.38:
			scene.wall(b,r,z,h,.96 if row[0]<=0. else .73,WALL)
		else:
			scene.wall(b,r,z,h,.045,WALL)
		if row[0]>=4.19:
			var off := (l-r).normalized()*.16
			scene.quad(scene.xyz(b,z+.005),scene.xyz(r,h+.005),scene.xyz(r+off,h+.005),scene.xyz(b+off,z+.005),"999083")
		if row==INLET[-1]:
			route.append(p(2.26,-.52))
			route.append(p(2.25,-1.05))
		route.append((l+r)*.5)
		a = l
		b = r
		z = h
	route[-1] = route[-1].lerp(route[-2],.24)
	houses(scene)

# N216 H315에서 돌계단은 길을 거슬러 올라간다. H045의 철문 뒤는 비보행.
func side_flight(scene,route: Array[Vector2],start: Vector2,end: Vector2) -> void:
	var along := (end-start).normalized()
	var inward := -along.orthogonal()
	var left := start+inward*.05
	var right := start+inward*.99
	var z := -7.16
	scene.strip(start,end,end+inward*.99,right,z,z,"9e9585")
	scene.wall(right,end+inward*.99,z,z,2.62,STONE)
	var hinge := end+inward*.23
	gate = scene.xyz(hinge,z+.90)
	scene.rail(hinge,end+inward*.99,z+.90,z+.90,"e2e5e6")
	for i in 7:
		var post := hinge+inward*(i*.12667)
		scene.block(post,Vector2(.028,.028),z,z+.90,"e2e5e6")
	var path: Array[Vector2] = [start+along*.32-inward*.26,start+along*.32+inward*.53]
	for i in 12:
		var d := -along*.232
		var h := z+.159
		scene.quad(scene.xyz(left,z),scene.xyz(right,z),scene.xyz(right,h),scene.xyz(left,h),STONE)
		scene.strip(left,right,right+d,left+d,h,h,"aa9d8c")
		scene.wall(left,left+d,z,h,.096,STONE)
		scene.quad(scene.xyz(right,z-.2),scene.xyz(right+d,h-.2),scene.xyz(right+d,-4.54),scene.xyz(right,-4.54),STONE)
		path.append((left+right+d)*.5)
		left += d
		right += d
		z = h
	scene.wall(right,right-along*.83,z,z,-4.54-z,STONE)
	scene.wall(left,left-along*.83,z,z,.1,STONE)
	scene.strip(left,right,right-along*.83,left-along*.83,z,z,WALL)
	path.append((left+right)*.5-along*.44)
	route.append_array(path)
	path.reverse()
	route.append_array(path)
	var foot := end+inward*.09
	scene.beam(foot+inward*1.48,foot+inward*1.48+along*3.56,-8.,-.87,.94,"817569")
	for i in 14:
		var d := along*.218
		scene.quad(scene.xyz(foot,-7.35),scene.xyz(foot+d,-7.35),scene.xyz(foot+d,-6.99+i*.17),scene.xyz(foot,-6.99+i*.17),STONE)
		scene.quad(scene.xyz(foot,-7.16+i*.17),scene.xyz(foot+inward,-7.16+i*.17),scene.xyz(foot+inward,-6.99+i*.17),scene.xyz(foot,-6.99+i*.17),STONE)
		scene.quad(scene.xyz(foot,-6.99+i*.17),scene.xyz(foot+d,-6.99+i*.17),scene.xyz(foot+d+inward,-6.99+i*.17),scene.xyz(foot+inward,-6.99+i*.17),WALL)
		if i%3==0:
			scene.block(foot,Vector2(.032,.032),-7.16+i*.17,-6.4+i*.17,"e2e5e6")
		foot += d
	scene.rail(end+inward*.09,foot,-6.40,-4.02,"e2e5e6")

func stairs(scene,a: Vector2,b: Vector2) -> void:
	nosings.clear()
	# H090·N236 H270에서 함께 보이는 첫 단 아래 받침의 모서리.
	var apron := a.lerp(b,.16)+(b-a).orthogonal().normalized()*.132
	bottom = scene.xyz(apron,BASE+.01)
	scene.quad(scene.xyz(a,BASE+.01),bottom,scene.xyz(b,BASE+.01),scene.xyz((a+b)*.5,BASE+.01),STONE)
	var run := (a-b).orthogonal().normalized()
	var z := BASE
	var l := a
	var r := b
	branch.append((a+b)*.5-run*.29)
	for i in 9:
		var next := z+.133
		nosings.append(scene.xyz(r,next))
		top = scene.xyz(l,next)
		scene.quad(scene.xyz(l,z),scene.xyz(r,z),scene.xyz(r,next),scene.xyz(l,next),STONE)
		var d := run*.204
		scene.strip(l,r,r+d,l+d,next,next,"b5a896")
		scene.wall(l,l+d,z,next,0.,STONE)
		branch.append((l+r+d)*.5)
		l += d
		r += d
		z = next
	scene.strip(l,r,r+run*.93,l+run*.93,z,z,WALL)
	scene.wall(b,r,BASE,z,.015,STONE)
	var back := (b-a).normalized()*.035
	scene.beam(b+back,r+back,BASE-.23,z+.04,.07,STONE)
	scene.beam(b+back,r+back,z+.04,z+3.27,.08,"88898e")
	scene.wall(r,r+run*.93,z,z,1.73,STONE)
	scene.wall(l,l+run*.93,z,z,.12,STONE)
	scene.beam(l+run*.93,l+run*3.18,-10.,z+2.61,.18,"927d62")
	scene.beam(a,l+run*.93,-9.,BASE,.19,STONE)
	scene.wall(p(1.76,.735),l+run*.93,BASE,z,1.42,STONE)
	scene.beam(r,r+run*4.,z-.2,z+3.95,.15,"909295")
	scene.beam(r+east*.62+run*.51,r+run*3.+east*.62,z-1.,z+3.8,1.04,"909295")
	scene.beam(p(1.32,.73),p(.03,3.23),-10.,-1.37,.66,"b9a282")
	branch.append((l+r)*.5+run*.53)
	l += run*.93
	r += run*.93
	# H000에서 참 뒤로 보이는 계단의 단수와 끝은 임시.
	for i in 9:
		var d := run*.222
		scene.quad(scene.xyz(l,z),scene.xyz(r,z),scene.xyz(r,z+.159),scene.xyz(l,z+.159),STONE)
		scene.strip(l,r,r+d,l+d,z+.159,z+.159,"a59987")
		scene.wall(l,l+d,z,z+.159,2.48,STONE)
		scene.wall(r,r+d,z,z+.159,1.56,WALL)
		z += .159
		l += d
		r += d
	scene.strip(l,r,r+run*.82,l+run*.82,z,z,STONE)
	branch.append((l+r)*.5+run*.46)
	scene.beam(l+run*.82,r+run*.82,z-.42,z+1.44,.14,STONE)

func houses(scene) -> void:
	# N228 왼쪽 판벽, N231 계단 위의 회색 집과 N236의 긴 처마.
	scene.beam(p(-5.42,3.06),p(1.14,2.59),-5.22,-3.96,4.06,STONE)
	scene.beam(p(-5.42,3.06),p(1.14,2.59),-3.96,.02,4.18,"d7c5a8")
	scene.beam(p(-5.64,3.06),p(1.25,2.59),.02,.23,4.63,CAP)
	scene.beam(p(5.2,2.95),p(12.88,6.48),-10.,-4.52,4.24,STONE)
	scene.beam(p(3.83,1.42),p(5.67,.85),-9.,-4.52,2.56,STONE)
	scene.beam(p(3.84,1.42),p(5.82,.84),-4.52,-.54,2.58,"88898e")
	scene.beam(p(5.67,3.12),p(8.31,4.38),-5.42,-.54,4.58,"929399")
	scene.beam(p(9.48,4.83),p(17.1,8.46),-7.37,-.46,3.95,"887e77")
	# N236 H090과 N216 H225에서 회색·적색 지붕이 이어지는 위치.
	var join := p(11.09,.60)
	roof_joint = scene.xyz(join,-5.90)
	for row in [[p(5.13,-2.05),join,CAP,"685349"],[join,p(17.15,3.81),"88484a","92847c"]]:
		var a: Vector2 = row[0]
		var b: Vector2 = row[1]
		var depth := (b-a).normalized().orthogonal()
		scene.beam(a+depth*2.37,b+depth*2.37,-15.,-5.90,4.13,row[3])
		scene.quad(scene.xyz(a,-5.90),scene.xyz(b,-5.90),scene.xyz(b+depth*2.44,-4.6),scene.xyz(a+depth*2.44,-4.6),row[2])
		scene.beam(a,b,-5.98,-5.90,.065,CAP)
	scene.beam(p(14.01,1.48),p(20.,1.48),-20.,-7.71,4.57,STONE)
	scene.beam(p(-5.36,-4.19),p(-1.68,-4.11),-16.,-2.96,4.25,"ad967d")
	scene.beam(p(-5.48,-4.19),p(-1.56,-4.11),-2.96,-2.71,4.73,CAP)
	scene.beam(p(-6.,-1.86),p(.85,-1.66),-12.,-6.73,2.84,STONE)
	scene.beam(p(-7.,-6.),p(20.,-6.),-26.,-9.26,12.,STONE)
	scene.beam(p(-5.,-1.),p(16.,-1.),-24.,-8.53,15.,STONE)
	scene.beam(p(.02,-.54),p(1.08,-.47),-9.,-4.83,.14,WALL)
	scene.beam(p(-.68,-.86),p(-3.82,-.79),-8.,-5.91,.69,STONE)
	scene.rail(p(-.75,-.94),p(-3.6,-.89),-5.22,-4.76,"d3d0c5")
	scene.beam(p(1.01,-.415),p(1.01,-2.41),-8.83,-4.69,.15,WALL)
	scene.beam(p(1.01,-2.41),p(-.46,-2.41),-9.,-4.61,.15,WALL)
	scene.beam(p(1.0,-.89),p(1.65,-.89),-8.72,BASE,1.07,WALL)
	# H270의 붉은 상자와 H135의 푸른 구조물은 위치 대조용 단순 형상.
	scene.beam(p(1.14,-.811),p(1.46,-.811),BASE,BASE+.863,.68,"863731")
	scene.beam(p(1.09,-.811),p(1.51,-.811),BASE+.863,BASE+.95,.79,"ad4841")
	red = scene.xyz(p(1.30,-.811),BASE+.95)
	scene.beam(p(2.91,-2.9),p(3.79,-2.9),-9.,-6.29,.98,STONE)
	scene.beam(p(2.91,-2.9),p(3.79,-2.9),-6.29,-4.51,.98,"547899")
	scene.beam(p(2.86,-2.9),p(3.84,-2.9),-4.51,-4.395,1.06,"b8b7a8")
	blue = scene.xyz(p(3.35,-2.9),-4.395)
	grate_a = scene.xyz(p(1.76,.735),BASE+.012)
	grate_b = scene.xyz(p(1.73,-.69),BASE+.012)
	scene.beam(p(1.76,.735),p(1.73,-.69),BASE-.22,BASE+.012,.23,"454749")
	for i in 15:
		scene.beam(p(1.65-i*.002,.68-i*.094),p(1.88-i*.002,.68-i*.094),BASE+.013,BASE+.021,.019,WALL)
	# N228·231에서 계곡 너머 보이는 지붕선. 보행면과 분리한다.
	for row in [[-5.,-14.,-5.1],[1.,-17.,-7.5],[8.,-16.,-6.14],[15.,-12.,-6.73],[21.,-7.,-5.29],[25.,1.,-6.22]]:
		var spot := p(row[0],row[1])
		scene.beam(spot-east*2.95,spot+east*2.95,-25.,row[2],5.67,"b4ae9f")
		scene.beam(spot-east*3.14,spot+east*3.14,row[2],row[2]+.36,6.11,CAP)
	scene.beam(p(-41.,-51.),p(43.,-51.),-45.,-15.,82.,"8b9284")
	scene.beam(p(52.,-40.),p(52.,37.),-45.,-14.,68.,"8c9588")
	for i in 6:
		var u := -64.+22.*i
		scene.quad(scene.xyz(p(u,-89.),-36.),scene.xyz(p(u+22.,-89.),-36.),scene.xyz(p(u+22.,-89.),6.+4.*sin(i+1)),scene.xyz(p(u,-89.),6.+4.*sin(i)),"859799")
	scene.beam(p(2.09,-2.65),p(4.26,-2.35),-10.,-6.42,1.21,STONE)
	for h in [-5.41,-4.98]:
		scene.rail(p(1.86,-1.79),p(2.93,-2.39),h,h-.28,CAP)
	for u in [1.86,2.39,2.93]:
		scene.block(p(u,-1.79-(u-1.86)*.56),Vector2(.05,.05),-8.,-4.97-(u-2.11)*.14,CAP)

func views() -> Array:
	var shots := []
	# tools/validation/drain_grade.py로 추정한 상대 이동과 방위. 방향별 보정 없음.
	for row in [[228,0.,0.,-5.56,11.],[231,2.26,-.52,BASE,10.63],[236,4.91,-1.6,-6.14,10.62],[216,12.135,1.865,-7.09,12.145]]:
		for h in range(0,360,45):
			shots.append([p(row[1],row[2]),h+row[4],row[3],"N%d_%03d" % [row[0],h]])
	shots.append([branch[-1],171.,BASE+9*.133+9*.159,"fork_top"])
	return shots

func check(scene) -> int:
	var errors := 0
	for view in views():
		var name: String = view[3]
		var refs: Array = []
		match name:
			"N228_090":
				refs = [[grate_a,220,440],[grate_b,414,444],[blue,606,220]]
			"N231_000":
				refs = [[top,260,310]]
			"N231_045":
				var edges := [[226,259],[267,285],[307,315],[347,344],[384,370],[419,398],[455,425],[491,455],[523,486]]
				for j in edges.size():
					refs.append([nosings[-1-j],edges[j][0],edges[j][1]])
			"N231_135":
				refs = [[blue,446,200]]
			"N231_270":
				refs = [[red,244,370]]
			"N236_090":
				refs = [[roof_joint,212,250]]
			"N216_225":
				refs = [[roof_joint,286,252]]
			"N216_045":
				refs = [[gate,312,304]]
			"N236_270":
				refs = [[red,396,200],[bottom,410,370]]
			"N236_315":
				refs = [[red,102,206]]
			_:
				continue
		if absf(scene.floor_at(view[0],view[2])-view[2])>.01:
			push_error("촬영 위치 바닥 누락 "+name)
			errors += 1
		var inv := Basis.from_euler(Vector3(deg_to_rad(-25.),deg_to_rad(13.-view[1]),0.)).inverse()
		for ref in refs:
			var ray: Vector3 = inv*(ref[0]-scene.xyz(view[0],view[2]+scene.EYE))
			if ray.z>=0.:
				return 1
			var delta := Vector2(320.,320.)+Vector2(ray.x,-ray.y)*320./(-ray.z)-Vector2(ref[1],ref[2])
			print(name," offset ",delta.round())
			if delta.length()>12.:
				errors += 1
	return errors
