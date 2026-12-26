extends "res://world/buildings/Shop.gd"
## 역 구내 선로 아래. 계단 두 줄은 같은 방향으로 오르고 아래에서 직각으로 만난다.
const X := 88.6
const LOW := .32
const WIDTH := .9
const RUN := .30
const FLIGHTS := [[-20.85,16,3.20],[20.35,20,4.04]]
const METAL := "486466"
const CEMENT := "988e7d"
const EDGE := "b9b8a8"
const LIGHT := "fff8de"
const WALL := "dad6c3"
const FLOOR := "777a77"
const LID := "908d81"
const BENCH := Vector3(99.32,4.16,22.47)
const REST := BENCH+Vector3(0,1.19,-.04)
const VIEW := REST+Vector3(-2.4,2.1,-16.)
const TREES := [
	["kusu",101.65,4.03,23.61,.93,.63],["kaki",92.47,3.91,24.16,.83,1.42],
	["kaki",104.51,3.96,18.69,.91,-1.02],["shrub",100.85,4.01,23.54,.9,.78],
	["shrub",98.79,3.97,23.51,.83,2.51],["ajisai",99.66,4.01,23.34,1.34,-.57],
	["shrub",94.32,3.98,22.57,.71,.4],["ajisai",93.14,3.92,22.43,1.13,-.7],
	["shrub",90.63,3.91,22.68,1.,1.2],["shrub",89.34,3.8,22.52,1.05,.61],
	["ajisai",91.5,3.92,22.71,1.35,1.46],["shrub",87.08,3.64,22.32,.89,-.06]]
var grain: Texture2D

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"cement":["988e7d"],
	"painted":["486466","b9b8a8"]}

static func by_seat(eye: Vector3) -> bool:
	var d := eye-BENCH
	return absf(d.y-1.56)<.3 and absf(d.x)<1.05 and d.z<-.24 and d.z> -1.36

static func floor_at(at: Vector2) -> float:
	if absf(at.x-BENCH.x)<1.13 and absf(at.y-BENCH.z)<.61:
		return 4.16
	if at.x>=94.30 and at.x<=96.54 and at.y>=-24.35 and at.y<=-19.87:
		return 3.32
	if at.x>=95.5 and at.x<=100.45 and absf(at.y-20.35)<=1.47:
		return 4.15
	if absf(at.x-X)<.70 and at.y>=-20.85 and at.y<=20.35:
		return LOW
	for row: Array in FLIGHTS:
		var count: int = row[1]
		var top: float = row[2]
		var start := X+WIDTH
		var end := start+count*RUN
		if absf(at.y-row[0])<.67 and at.x>X-.7 and at.x<end+.02:
			var n := clampi(floori((at.x-start)/RUN)+1,0,count)
			return lerpf(LOW,top,float(n)/count)
	return -INF

static func blocked(at: Vector2) -> bool:
	if absf(at.x-BENCH.x)<.91 and absf(at.y-BENCH.z)<.47:
		return true
	for tree: Array in TREES:
		if Vector2(tree[1],tree[3]).distance_squared_to(at)<(.46 if tree[0]=="kusu" else .19):
			return true
	if is_finite(floor_at(at)):
		return false
	for row: Array in FLIGHTS:
		var end := X+WIDTH+RUN*float(row[1])
		if at.x>X-1.34 and at.x<end+.15 and absf(at.y-row[0])<1.36:
			return at.x<end or absf(at.y-row[0])>.67
	return absf(at.x-X)<1.12 and at.y> -19.9 and at.y<19.45

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if tint in [WALL,FLOOR,LID]:
		var surface := ShaderMaterial.new()
		surface.shader = preload("res://shaders/Underpass.gdshader")
		surface.set_shader_parameter("grain",grain)
		surface.set_shader_parameter("finish",0 if tint==WALL else (1 if tint==FLOOR else 2))
		return surface
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==LIGHT:
		mat.emission_enabled = true
		mat.emission = Color(LIGHT)
		mat.emission_energy_multiplier = 2.4
	return mat

func build(concrete: Texture2D) -> void:
	grain = concrete
	load_type()
	piece(BENCH-Vector3.UP*.13,Vector3(2.26,.26,1.22),CEMENT)
	var seat := preload("res://world/railway/TrainSeat.gd").new()
	add_child(seat)
	seat.build()
	seat.transform = Transform3D(Basis(Vector3.UP,PI),BENCH)
	piece(Vector3(95.42,3.03,-22.09),Vector3(2.24,.54,4.52),METAL)
	for i in 4:
		for j in 8:
			piece(Vector3(94.58+i*.56,3.3,-20.1125-j*.565),Vector3(.553,.04,.558),CEMENT)
	piece(Vector3(97.975,3.89,20.35),Vector3(4.95,.48,2.94),METAL)
	for i in 10:
		for j in 6:
			piece(Vector3(95.7475+i*.495,4.13,19.125+j*.49),Vector3(.488,.04,.483),CEMENT)
	for i in 6:
		var stripe := Vector3(95.84+.49*i,4.157,20.35)
		piece(stripe,Vector3(.482,.015,.452),"c49d4e")
		for j in 5:
			piece(stripe+Vector3.BACK*(j-2)*.081+Vector3.UP*.011,Vector3(.44,.009,.03),"dfb762")
	for i in range(4):
		var at := Vector3(95.24,3.327,-20.9-i*.51)
		piece(at,Vector3(.5,.015,.5),"c49d4e")
		for j in 5:
			piece(at+Vector3.RIGHT*(j-2)*.087+Vector3.UP*.011,Vector3(.034,.009,.432),"dfb762")
	# 지하 구간의 천장은 도상 밑으로 들어가고 계단실에서는 하늘을 연다.
	piece(Vector3(X,.20,-.25),Vector3(1.84,.24,39.4),FLOOR)
	piece(Vector3(X,2.53,-.25),Vector3(2.14,.18,39.72),LID)
	for side: float in [-1.,1.]:
		piece(Vector3(X+side*.99,1.41,-.25),Vector3(.18,2.26,39.4),WALL)
		for h: float in [.39,2.43]:
			piece(Vector3(X+.879*side,h,-.25),Vector3(.048,.13,39.39),METAL)
		span(Vector3(X+.81*side,1.13,-19.95),Vector3(X+.81*side,1.13,19.45),.041,.041,EDGE)
		for i in 25:
			piece(Vector3(X+.85*side,1.106,-19.65+i*1.61),Vector3(.095,.037,.042),METAL)
	for i in range(-4,5):
		var z := i*4.4-.25
		piece(Vector3(X,2.409,z),Vector3(.274,.078,1.35),METAL)
		piece(Vector3(X,2.365,z),Vector3(.188,.041,1.22),LIGHT)
	for row: Array in FLIGHTS:
		stair(row[0],row[1],row[2])
	finish_parts()

func stair(z: float,count: int,top: float) -> void:
	var start := X+WIDTH
	var end := start+RUN*count
	var rise := (top-LOW)/count
	var outer := signf(z)
	var wall_top := top+.38
	var length := end-X+WIDTH
	var middle := end-length*.5
	var direction := -signf(z)
	var board := Vector3(X,1.94,z+signf(z)*.87)
	piece(board,Vector3(1.41,.383,.043),METAL)
	letter("海岸通り　←" if z>0 else "駅北口　→",board+Vector3.BACK*direction*.029,.19,PAPER,PI if z>0 else 0.,24.)
	piece(Vector3(X,.20,z),Vector3(1.802,.24,1.802),FLOOR)
	piece(Vector3(X-.99,wall_top*.5,z),Vector3(.18,wall_top,2.16),WALL)
	piece(Vector3(X-.99,wall_top,z),Vector3(.223,.086,2.22),EDGE)
	for i in count:
		var h := LOW+(i+1)*rise
		var x := start+RUN*(i+.5)
		piece(Vector3(x,h*.5,z),Vector3(RUN,h,1.81),CEMENT)
		piece(Vector3(x-.123,h+.002,z),Vector3(.041,.008,1.78),EDGE)
		for j in 2:
			piece(Vector3(x-.078+.026*j,h+.002,z),Vector3(.009,.006,1.76),METAL)
	for side: float in [-1.,1.]:
		var depth := z+side*.99
		var outside := side==outer
		var width := length if outside else length-1.8
		piece(Vector3(end-width*.5,wall_top*.5,depth),Vector3(width,wall_top,.18),WALL)
		piece(Vector3(end-width*.5,wall_top,depth),Vector3(width,.082,.214),EDGE)
		if not outside:
			piece(Vector3(X,(wall_top+2.50)*.5,depth),Vector3(1.81,wall_top-2.50,.18),LID)
		var a := Vector3(start,LOW+.88,z+side*.81)
		var b := Vector3(end,top+.88,a.z)
		span(a,b,.052,.052,METAL)
		span(b,b+Vector3.RIGHT*.17,.052,.052,METAL)
		for i in range(0,count+1,4):
			var point := a.lerp(b,float(i)/count)
			piece(point-Vector3.UP*.096,Vector3(.034,.194,.034),METAL)
			piece(point+Vector3(0,-.175,side*.05),Vector3(.047,.041,.116),METAL)
		if outside:
			var corner := Vector3(X-.81,a.y,a.z)
			span(corner,a,.052,.052,METAL)
			span(corner,Vector3(corner.x,1.13,z-outer*.9),.052,.052,METAL)
		else:
			span(a,Vector3(X+.81,1.13,z-outer*.9),.052,.052,METAL)
		# 선로 북쪽에는 낮은 안전 난간을 두고 밖에서 승강장이 보이게 한다.
		if z<0.:
			for j in 13:
				piece(Vector3(middle+length*(j/12.-.5),top+.72,depth),Vector3(.036,.69,.038),EDGE)
			piece(Vector3(middle,top+1.06,depth),Vector3(length,.056,.052),EDGE)
			continue
		# 얇은 금속 지붕과 네모 기둥
		for x: float in [X-.76,middle+.35,end-.13]:
			piece(Vector3(x,wall_top+1.07,depth),Vector3(.088,2.19,.088),METAL)
		piece(Vector3(middle,top+2.47,depth),Vector3(length+.49,.15,.109),METAL)
	if z<0.:
		piece(Vector3(end-.31,top+.73,z-.98),Vector3(.062,.47,.84),METAL)
		letter("地下道",Vector3(end-.272,top+.73,z-.98),.164,PAPER,PI*.5,43.)
		return
	piece(Vector3(middle,top+2.59,z),Vector3(length+.62,.104,2.34),EDGE)
	piece(Vector3(middle,top+2.495,z),Vector3(1.56,.067,.18),LIGHT)
	piece(Vector3(end+.09,top+2.26,z),Vector3(.132,.417,2.17),METAL)
	letter("駅 北 口　地下道" if z>0 else "海 岸 通 り　地下道",Vector3(end+.165,top+2.26,z),.188,PAPER,PI*.5,43.)
