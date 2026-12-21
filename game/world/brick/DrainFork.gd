extends RefCounted
## N228에서 본 가로 배수로와 N231 돌계단. 가로·세로는 이 골목의 지역 좌표(m).
const INLET := [
	[-4.61,.94,-4.78,-.14,-4.28],[-3.22,.72,-3.42,-.33,-4.54],
	[-1.84,.61,-1.91,-.41,-4.86],[-.89,.52,-.92,-.43,-5.06],
	[0.,.49,0.,-.46,-5.24],[.86,.49,.86,-.44,-5.43],
	[1.82,.23,1.53,-.52,-5.68],[2.30,.476,2.31,-1.20,-5.77],
	[3.18,-.92,2.94,-2.13,-5.77]
]
const OUTLET := [
	[4.323,-.527,3.93,-1.93,-5.77],[5.22,-.075,5.19,-1.79,-5.98],
	[6.12,-.21,6.12,-1.53,-6.19],[7.34,.13,7.72,-.91,-6.42],
	[8.68,.89,9.06,-.17,-6.68],[10.61,1.56,10.86,.55,-6.99],
	[12.44,1.94,12.61,.96,-7.24],[14.32,2.06,14.42,1.09,-7.48]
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
			scene.wall(a,l,z,h,height,STONE)
			var off := (b-a).normalized()*.117
			scene.quad(scene.xyz(a,z+.006),scene.xyz(l,h+.006),scene.xyz(l+off,h+.006),scene.xyz(a+off,z+.006),"49494a")
		if row[0]<2.:
			scene.wall(b,r,z,h,.73,WALL)
		else:
			scene.wall(b,r,z,h,.045,WALL)
		if row[0]>=6.:
			var off := (l-r).normalized()*.16
			scene.quad(scene.xyz(b,z+.005),scene.xyz(r,h+.005),scene.xyz(r+off,h+.005),scene.xyz(b+off,z+.005),"999083")
		if row==INLET[-1]:
			route.append(p(2.58,-.83))
		route.append((l+r)*.5)
		a = l
		b = r
		z = h
	route[-1] = route[-1].lerp(route[-2],.24)
	houses(scene)

func stairs(scene,a: Vector2,b: Vector2) -> void:
	bottom = scene.xyz(b,BASE+.151)
	var run := (a-b).orthogonal().normalized()
	var z := BASE
	var l := a
	var r := b
	branch.append((a+b)*.5-run*.29)
	for i in 7:
		var next := z+.151
		scene.quad(scene.xyz(l,z),scene.xyz(r,z),scene.xyz(r,next),scene.xyz(l,next),STONE)
		var d := run*.247
		scene.strip(l,r,r+d,l+d,next,next,"b5a896")
		scene.wall(l,l+d,z,next,0.,STONE)
		branch.append((l+r+d)*.5)
		l += d
		r += d
		z = next
	top = scene.xyz(l,z)
	scene.strip(l,r,r+run*.93,l+run*.93,z,z,WALL)
	scene.wall(b,r,BASE,z,.015,STONE)
	scene.wall(r,r+run*.93,z,z,1.73,STONE)
	scene.wall(l,l+run*.93,z,z,.12,STONE)
	scene.beam(l+run*.93,l+run*3.18,-10.,z+2.61,.18,"927d62")
	scene.beam(a,l+run*.93,-9.,BASE,.19,STONE)
	scene.wall(p(2.30,.476),l+run*.93,BASE,z,1.42,STONE)
	scene.beam(r+run*.45,r+run*4.,z-.2,z+3.95,.15,"909295")
	scene.beam(p(1.4,.84),p(.03,3.23),-10.,-1.37,.66,"b9a282")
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
	scene.beam(p(4.88,2.46),p(12.88,5.11),-10.,-4.52,4.24,STONE)
	scene.beam(p(4.98,2.61),p(10.57,4.38),-10.,-4.37,4.35,STONE)
	scene.beam(p(6.34,3.84),p(15.66,6.55),-15.,-5.57,6.32,STONE)
	scene.beam(p(3.83,1.64),p(5.36,2.97),-9.,-3.97,1.33,STONE)
	scene.beam(p(5.67,2.69),p(11.53,5.23),-5.42,-.54,4.58,"929399")
	scene.beam(p(5.54,2.69),p(11.74,5.23),-.54,-.36,5.07,CAP)
	scene.beam(p(3.89,1.87),p(6.21,3.35),-4.15,-.54,2.14,"88898e")
	scene.beam(p(6.99,-3.92),p(14.8,-1.39),-15.,-5.19,4.13,"685349")
	scene.beam(p(6.79,-3.92),p(14.98,-1.39),-5.19,-4.96,4.58,CAP)
	scene.beam(p(14.74,4.22),p(18.91,4.64),-16.,-2.28,3.65,"ad967d")
	scene.beam(p(15.14,-1.41),p(19.74,-1.14),-16.,-4.77,3.3,"757771")
	scene.beam(p(14.01,1.48),p(20.,1.48),-20.,-7.71,4.57,STONE)
	scene.beam(p(-5.36,-4.19),p(-1.68,-4.11),-16.,-2.96,4.25,"ad967d")
	scene.beam(p(-5.48,-4.19),p(-1.56,-4.11),-2.96,-2.71,4.73,CAP)
	scene.beam(p(-6.,-1.86),p(.85,-1.66),-12.,-6.73,2.84,STONE)
	scene.beam(p(-7.,-6.),p(20.,-6.),-26.,-9.26,12.,STONE)
	scene.beam(p(-5.,-1.),p(16.,-1.),-24.,-8.53,15.,STONE)
	scene.beam(p(1.62,-.51),p(1.62,-2.41),-8.83,-4.83,.15,WALL)
	scene.beam(p(1.62,-2.41),p(-.46,-2.41),-9.,-4.61,.15,WALL)
	scene.beam(p(1.56,-1.13),p(2.18,-1.13),-8.72,BASE,1.14,WALL)
	# H270의 붉은 상자와 H135의 푸른 구조물은 위치 대조용 단순 형상.
	scene.beam(p(1.84,-.943),p(2.16,-.943),BASE,BASE+.92,.68,"863731")
	scene.beam(p(1.80,-.943),p(2.23,-.943),BASE+.92,BASE+1.01,.79,"ad4841")
	red = scene.xyz(p((1.80+2.23)*.5,-.943),BASE+1.01)
	scene.beam(p(3.70,-3.447),p(4.58,-3.447),-9.,-6.29,.98,STONE)
	scene.beam(p(3.70,-3.447),p(4.58,-3.447),-6.29,-4.43,.98,"547899")
	scene.beam(p(3.65,-3.447),p(4.63,-3.447),-4.43,-4.317,1.06,"b8b7a8")
	blue = scene.xyz(p((3.65+4.63)*.5,-3.447),-4.317)
	grate_a = scene.xyz(p(2.30,.476),BASE+.012)
	grate_b = scene.xyz(p(2.31,-1.20),BASE+.012)
	scene.beam(p(2.30,.476),p(2.31,-1.20),BASE-.22,BASE+.012,.23,"454749")
	for i in 15:
		scene.beam(p(2.18+i*.0007,.43-i*.113),p(2.43+i*.0007,.43-i*.113),BASE+.013,BASE+.021,.019,WALL)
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
		scene.rail(p(2.11,-2.23),p(4.12,-2.11),h,h-.28,CAP)
	for u in [2.11,3.12,4.12]:
		scene.block(p(u,-2.2),Vector2(.05,.05),-8.,-4.97-(u-2.11)*.14,CAP)

func views() -> Array:
	var shots := []
	for row in [[228,.366,-.26,-5.32,11.53],[231,2.887,-.699,BASE,11.12],[236,6.02,-.652,-6.167,-5.13]]:
		for h in range(0,360,45):
			shots.append([p(row[1],row[2]),h+row[4],row[3],"N%d_%03d" % [row[0],h]])
	shots.append([branch[-1],171.,BASE+7*.151+9*.159,"fork_top"])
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
			"N231_135":
				refs = [[blue,446,200]]
			"N231_270":
				refs = [[red,244,370]]
			"N236_270":
				refs = [[red,396,200],[bottom,410,370]]
			"N236_315":
				refs = [[red,102,206]]
			_:
				continue
		if not is_finite(scene.floor_at(view[0],view[2])):
			push_error("촬영 위치 바닥 누락 "+name)
			errors += 1
		var inv := Basis.from_euler(Vector3(deg_to_rad(-25.),deg_to_rad(13.-view[1]),0.)).inverse()
		for ref in refs:
			var ray: Vector3 = inv*(ref[0]-scene.xyz(view[0],view[2]+scene.EYE))
			if ray.z>=0.:
				return 1
			var delta := Vector2(320.,320.)+Vector2(ray.x,-ray.y)*320./(-ray.z)-Vector2(ref[1],ref[2])
			print(name," offset ",delta.round())
			if delta.length()>22.:
				errors += 1
	return errors
