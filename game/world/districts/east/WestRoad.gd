extends "res://world/districts/east/HighStreet.gd"
## N272·N293·N268 본통 서쪽 도로. 흰 난간과 연석, 볼라드, 돌 화단, 넓은 포장, 전봇대.
## 자리는 다섯 지점 사진의 방위각을 함께 풀어 얻은 지도 좌표다. 높이와 굵기는 사진 비례로 추정했다.
const WHITE := "e3e4e0"
const KERB := "a9a598"
const POST := "9b9a92"
const GRID := "464846"
const COBBLE := "8f897b"
const PINK := "cf8f86"
const PAVING := "454543"
# 골함석집 앞을 감싸는 난간. 이 앞에는 육교 쪽 큰길 연석을 따라온 난간이 이어진다.
const RAIL := [Vector2(248.35,-79.05),Vector2(248.3,-78.1),Vector2(248.65,-77.0),Vector2(249.35,-75.85),
	Vector2(250.35,-74.8),Vector2(251.6,-73.95)]
const BOLLARDS := [Vector2(243.05,-71.2),Vector2(241.1,-70.15),Vector2(239.1,-68.95),Vector2(237.1,-67.6),
	Vector2(235.15,-66.2),Vector2(233.2,-64.75)]
# 화단의 큰길 쪽 앞선
const BEDS := [[Vector2(244.35,-69.0),Vector2(230.9,-59.95)]]
const BED_WIDTH := 1.35
const PLAZA := [Vector2(253.6,72.9),Vector2(249.9,71.35),Vector2(246.3,69.7),Vector2(244.35,68.95),
	Vector2(230.9,59.95),Vector2(232.4,54.2),Vector2(234.0,54.9),Vector2(247.35,60.98),
	Vector2(249.75,62.35),Vector2(255.15,64.5)]
const POLE := Vector2(248.95,-63.35)
# 선로 쪽 낮은 담이 시작하는 큰길 중심선 번호. 벤치 바로 동쪽이다.
const WALL_FROM := 54
const STAIR_FOOT := Vector2(263.186,-82.874)
const STAIR_UP := Vector2(-.2599,-.9656)
# 큰길 중심선 번호마다 선로 철망까지의 거리(CheckRoute의 track_edge와 같은 줄)
const FENCE := [Vector2(43,10.01),Vector2(49,9.75),Vector2(55,9.53),Vector2(64,9.42),Vector2(73,9.31),Vector2(76,9.04),
	Vector2(79,8.76),Vector2(82,8.58),Vector2(88,8.34),Vector2(94,8.07),Vector2(100,7.96),Vector2(117,8.0)]
var feet := PackedVector3Array()
var tubes := {}

func build(_world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	wall = Transform3D.IDENTITY
	guard(height)
	bollards(height)
	var rng := RandomNumberGenerator.new()
	rng.seed = 272
	for bed: Array in BEDS:
		flower_bed(bed[0],bed[1],rng,height)
	paving(village,height)
	drain(height)
	pole(height)
	bench(height)
	road_signs(height)
	tower_slab(height)
	railside(height)
	finish_tubes(tubes,14)
	close("WestRoad_")

func outline_points() -> Array:
	return PLAZA

func at(flat: Vector2,height: Callable) -> Vector3:
	var y: float = height.call(flat)
	if not is_finite(y):
		push_error("[town] 서쪽 도로 바닥 높이 없음 "+str(flat))
		y = 3.25
	return Vector3(flat.x,y,flat.y)

# 충돌은 가로등과 같은 점 목록을 쓴다. 반경 36 cm가 서로 겹치도록 촘촘히 놓는다.
func block_line(a: Vector3,c: Vector3) -> void:
	var count := maxi(1,ceili(a.distance_to(c)/.4))
	for i in count+1:
		var foot := a.lerp(c,float(i)/count)
		# 막는 점은 위아래 1.8 m까지 막는다. 육교 계단 바로 밑에서는 계단을 걷는 사람까지 걸리므로 뺀다.
		if absf((Vector2(foot.x,foot.z)-STAIR_FOOT).cross(STAIR_UP))>1.75:
			feet.append(foot)

func guard(height: Callable) -> void:
	var prev := Vector3.ZERO
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	var run := PackedVector2Array()
	# 육교 기둥 앞까지. 그 동쪽은 AvenueBacks.gd의 검은 난간이다.
	for i in range(78,avenue.KERB_BACK,-2):
		var q := avenue.lane(i,-2)
		run.append(Vector2(q.x,q.z))
	run.append_array(PackedVector2Array(RAIL))
	for i in run.size():
		var p := at(run[i],height)
		if i>0:
			var along := prev.direction_to(p)
			var out := Vector3(along.z,0,-along.x)
			span(prev+Vector3.UP*.09,p+Vector3.UP*.09,.30,.22,KERB)
			span(prev-out*.18+Vector3.UP*.02,p-out*.18+Vector3.UP*.02,.05,.05,"77756b")
			# 골이 진 흰 판. 위아래 볼록한 두 줄 사이가 들어간다.
			for y: float in [.60,.80]:
				span(prev+Vector3.UP*y-out*.075,p+Vector3.UP*y-out*.075,.055,.115,WHITE)
			span(prev+Vector3.UP*.70-out*.045,p+Vector3.UP*.70-out*.045,.03,.12,"cdcfca")
			block_line(prev,p)
		tube(tubes,p+Vector3.UP*.42,.057,.80,WHITE)
		prev = p
	# 어귀 쪽 끝의 둥근 마구리
	tube(tubes,prev+Vector3.UP*.70,.10,.32,WHITE)

func bollards(height: Callable) -> void:
	for flat: Vector2 in BOLLARDS:
		var p := at(flat,height)
		tube(tubes,p+Vector3.UP*.40,.10,.80,POST)
		tube(tubes,p+Vector3.UP*.70,.103,.05,"c7c5bb")
		tube(tubes,p+Vector3.UP*.815,.085,.03,"8a897f")
		feet.append(p)

func flower_bed(from: Vector2,to: Vector2,rng: RandomNumberGenerator,height: Callable) -> void:
	var stones := ["8f897b","a39d8e","7d786c","989184","b0aa9b"]
	var a := at(from,height)
	var c := at(to,height)
	var u := a.direction_to(c)
	u.y = 0.
	u = u.normalized()
	var back := Vector3(u.z,0,-u.x)
	if back.z<0:
		back = -back
	var turn := Basis(u,Vector3.UP,u.cross(Vector3.UP))
	var length := Vector2(a.x,a.z).distance_to(Vector2(c.x,c.z))
	var middle := (a+c)*.5
	piece(middle+back*BED_WIDTH*.5+Vector3.UP*.18,Vector3(length,.62,BED_WIDTH-.16),"5c574c",turn)
	piece(middle+back*BED_WIDTH*.5+Vector3.UP*.50,Vector3(length-.3,.02,BED_WIDTH-.55),"4a4033",turn)
	for z: float in [.12,BED_WIDTH-.12]:
		piece(middle+back*z+Vector3.UP*.545,Vector3(length+.06,.10,.28),"a39e90",turn)
		var side := -1. if z<.5 else 1.
		for row in 3:
			var count := int(length/.19)
			for k in count:
				var x := (k+.5+(.5 if row%2 else 0.))*length/count-length*.5
				if absf(x)>length*.5-.05:
					continue
				piece(middle+u*x+back*(z+side*(.055+rng.randf()*.018))+Vector3.UP*(.09+row*.165),
					Vector3(length/count-.022,.145,.10),stones[rng.randi()%5],turn)
	block_line(a+back*.2,c+back*.2)
	block_line(a+back*(BED_WIDTH-.2),c+back*(BED_WIDTH-.2))
	# 화단의 낮은 풀
	for k in int(length*5.):
		var q := a.lerp(c,rng.randf_range(.04,.96))+back*rng.randf_range(.38,BED_WIDTH-.38)
		var h := rng.randf_range(.12,.27)
		piece(q+Vector3.UP*(.50+h*.5),Vector3(rng.randf_range(.16,.32),h,rng.randf_range(.14,.28)),
			["4f6638","5f7541","6d7d49"][rng.randi()%3],Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-.3,.3)))
	for e: Vector3 in [a,c]:
		piece(e+back*BED_WIDTH*.5+Vector3.UP*.545,Vector3(.28,.10,BED_WIDTH+.05),"a39e90",turn)
		piece(e+back*BED_WIDTH*.5+Vector3.UP*.25,Vector3(.16,.52,BED_WIDTH-.02),COBBLE,turn)
		block_line(e,e+back*BED_WIDTH)

# 포장과 차도 사이의 쇠 배수 덮개
func drain(height: Callable) -> void:
	for i in 3:
		var a: Vector2 = PLAZA[i]
		var c: Vector2 = PLAZA[i+1]
		var count := roundi(a.distance_to(c)/.5)
		for k in count:
			var p := at(Vector2(a.lerp(c,float(k)/count).x,-a.lerp(c,float(k)/count).y),height)+Vector3.UP*.012
			var q := at(Vector2(a.lerp(c,(k+1.)/count).x,-a.lerp(c,(k+1.)/count).y),height)+Vector3.UP*.012
			span(p,q,.42,.02,GRID)
			var u := p.direction_to(q)
			for j in 7:
				var m := p.lerp(q,(j+.5)/7.)+Vector3.UP*.012
				piece(m,Vector3(.40,.01,.022),"85877e",Basis.looking_at(u))

func pole(height: Callable) -> void:
	var p := at(POLE,height)
	feet.append(p)
	for i in 6:
		tube(tubes,p+Vector3.UP*(.95+i*1.9),.165-i*.012,1.92,"8b8880")
	var u := Vector3(.91,0,-.41)
	var turn := Basis(u,Vector3.UP,u.cross(Vector3.UP))
	for y: float in [9.3,10.2,10.9]:
		piece(p+Vector3.UP*y,Vector3(1.75,.09,.09),"6b6f6c",turn)
		for x: float in [-.8,-.4,.4,.8]:
			tube(tubes,p+u*x+Vector3.UP*(y+.12),.045,.17,"dddbd0")
	for x: float in [-.42,.42]:
		tube(tubes,p+u*x+Vector3.UP*8.35,.24,.82,"a7aba7")
		tube(tubes,p+u*x+Vector3.UP*8.80,.15,.10,"7e827f")
	piece(p+Vector3.UP*7.75,Vector3(1.2,.07,.16),"6b6f6c",turn)
	piece(p+turn.z*.2+Vector3.UP*2.6,Vector3(.24,.42,.12),"8d918d",turn)
	for i in 8:
		piece(p+Vector3.UP*(2.2+i*.55),Vector3(.44,.022,.022),"55585a",turn if i%2 else Basis(turn.z,Vector3.UP,-turn.x))
	# 양쪽 집으로 내려가는 인입선
	for drop: Array in [[Vector3(247.25,8.6,-60.95),.6],[Vector3(251.2,7.0,-61.95),-.6]]:
		var from: Vector3 = p+u*(drop[1] as float)+Vector3.UP*9.35
		var last := from
		for k in range(1,9):
			var t := k/8.
			var next: Vector3 = from.lerp(drop[0],t)-Vector3.UP*sin(PI*t)*.35
			span(last,next,.022,.022,"2f3031")
			last = next

# 도로 표지 둘과 버스 정류장. 자리는 N264·N268에서 본 방위의 교점이다. 정류장 이름은 지어냈다.
func road_signs(height: Callable) -> void:
	const RED := "b3282d"
	const PALE := "e6e7e3"
	const BLUE := "2d5f9e"
	# 난간 안쪽의 보행자 횡단 금지 표지
	stand_at(Vector2(251.43,-81.15),Vector3(-.95,0,-.30),height)
	tube(tubes,wall.origin+Vector3.UP*2.2,.042,4.4,PALE)
	b(0,3.98,.055,.56,.72,.02,PALE)
	b(0,3.98,.062,.52,.68,.02,RED)
	b(0,3.98,.069,.41,.57,.02,PALE)
	walker(Vector3(0,3.99,.084),.42,BLUE)
	bar(Vector3(-.19,4.25,.092),Vector3(.19,3.71,.092),.035,RED)
	b(0,3.48,.055,.56,.22,.02,PALE)
	b(-.02,3.48,.070,.34,.035,.012,RED)
	for side: float in [-1.,1.]:
		bar(Vector3(.20,3.48,.070),Vector3(.10,3.48+side*.065,.070),.03,RED)
	# 거꾸로 선 붉은 삼각 표지
	stand_at(Vector2(234.66,-84.22),Vector3(.93,0,.37),height)
	tube(tubes,wall.origin+Vector3.UP*1.85,.038,3.7,PALE)
	for item: Array in [[.80,.70,.050,PALE],[.71,.62,.060,RED]]:
		var tri := PrismMesh.new()
		tri.size = Vector3(item[0],item[1],.016)
		tri.material = part_material(item[3])
		var node := MeshInstance3D.new()
		node.mesh = tri
		node.transform = wall*Transform3D(Basis(Vector3.BACK,PI),Vector3(0,3.56+(.80-(item[0] as float))*.15,item[2]))
		add_child(node)
	block("止まれ",0,3.70,.075,.15,PALE,4)
	# 정류장
	stand_at(Vector2(233.75,-83.37),Vector3(.95,0,.30),height)
	b(0,.05,0,.56,.10,.42,"6d6c68")
	b(0,1.05,0,.46,1.80,.07,"3a2a2c")
	b(0,1.80,.040,.42,.26,.012,"7b2233")
	tube(tubes,wall.origin+Vector3.UP*2.05,.022,.30,PALE)
	disc(Vector3(0,2.32,.0),.21,.03,PALE)
	disc(Vector3(0,2.32,.004),.185,.032,"8e2a36")
	block("バス",0,2.32,.024,.12,PALE,4)
	block("山手小径口",0,1.80,.050,.072,PALE,3)
	for item: Array in [[-.10,1.42,.19,.25],[.11,1.44,.17,.22],[-.10,1.14,.19,.20],[.0,.70,.34,.46]]:
		b(item[0],item[1],.040,item[2],item[3],.010,PALE)
		for k in 5:
			b(item[0],item[1]+(item[3] as float)*(.32-k*.15),.047,(item[2] as float)*.76,.010,.004,"6e7478")
	wall = Transform3D.IDENTITY

# 골함석 3층집 모퉁이에서 포장이 둥글게 잘린 자리를 덮는 낮은 콘크리트 바닥판. 두께는 추정이다.
func tower_slab(height: Callable) -> void:
	var near := Vector3(253.88,0,-77.61)
	var far := Vector3(255.4,0,-73.82)
	var u := near.direction_to(far)
	var out := Vector3(u.z,0,-u.x)
	if out.x>0.:
		out = -out
	const WIDE := 1.12
	const PARTS := 4
	const FROM := -.32
	const TO := 2.65
	for i in PARTS:
		var ends: Array[Vector3] = []
		for k in 2:
			var foot := near+u*lerpf(FROM,TO,float(i+k)/PARTS)
			var edge := foot+out*(WIDE+.12)
			var y: float = height.call(Vector2(edge.x,edge.z))
			if i+k==0:
				y -= .06
			ends.append(Vector3(foot.x,y,foot.z)+out*WIDE*.5)
		var gap := ends[0].direction_to(ends[1])*.008
		span(ends[0]+gap-Vector3.UP*.05,ends[1]-gap-Vector3.UP*.05,WIDE,.19,["5f5b54","625e57","5c5851","615d55"][i])

# 발밑을 원점으로 out을 바라보는 틀을 놓고 걸을 때 막는다.
func stand_at(flat: Vector2,out: Vector3,height: Callable) -> void:
	var p := at(flat,height)
	feet.append(p)
	out = out.normalized()
	wall = Transform3D(Basis(Vector3.UP.cross(out),Vector3.UP,out),p)

# 선로 쪽 보도의 분홍 벤치
func bench(height: Callable) -> void:
	var avenue := get_parent().get_node("Avenue")
	# 삼각 표지의 오른쪽(N264 H315·N268 H315 방위의 교점)
	var p := at(Vector2(235.55,-84.58),height)
	var u: Vector3 = (avenue.line[49]-avenue.line[47]).normalized()
	u.y = 0.
	u = u.normalized()
	var turn := Basis(u,Vector3.UP,u.cross(Vector3.UP))
	var rail: Vector3 = avenue.sides[48]
	for i in 4:
		piece(p+rail*(-.18+i*.115)+Vector3.UP*.42,Vector3(1.75,.035,.095),PINK,turn)
	for i in 3:
		piece(p+rail*(.26+i*.025)+Vector3.UP*(.56+i*.125),Vector3(1.75,.095,.03),PINK,turn)
	for x: float in [-.68,.68]:
		piece(p+u*x+Vector3.UP*.20,Vector3(.09,.40,.44),"b9b4a8",turn)
		piece(p+u*x+rail*.28+Vector3.UP*.60,Vector3(.06,.46,.05),"b9b4a8",turn)
	block_line(p-u*.8,p+u*.8)

func fence_at(i: int) -> float:
	for k in range(1,FENCE.size()):
		if i<=FENCE[k].x:
			return lerpf(FENCE[k-1].y,FENCE[k].y,(i-FENCE[k-1].x)/(FENCE[k].x-FENCE[k-1].x))
	return FENCE[-1].y

# 선로 쪽 보도. 연석부터 철망까지 한 높이의 낡은 아스팔트다(땅은 tools/world/rail_walk.py가 낮춘다).
# 담 밑에는 콘크리트 배수 덮개가 한 줄 있고, 벤치 동쪽부터 육교 기둥 앞까지 담을 세운다.
func railside(height: Callable) -> void:
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	# 103번 동쪽은 RailWalk.gd의 보도다.
	for i in range(43,103):
		var rows: Array = [[],[]]
		for k in 2:
			var from: Vector3 = avenue.line[i+k]
			var side: Vector3 = avenue.sides[i+k]
			var far := fence_at(i+k)-.08
			for d: float in [minf(7.24,far-1.5),far-.86,far-.40,far]:
				var q := from+side*d
				var h: float = height.call(Vector2(q.x,q.z))
				q.y = (h if is_finite(h) and h<from.y+.5 else from.y)+.012
				(rows[k] as Array).append(q)
		for j in 3:
			var lid := j==1 and i>=52 and i<76
			var a: Vector3 = ((rows[0][j] as Vector3)+(rows[0][j+1] as Vector3))*.5
			var c: Vector3 = ((rows[1][j] as Vector3)+(rows[1][j+1] as Vector3))*.5
			var wide := maxf((rows[0][j] as Vector3).distance_to(rows[0][j+1]),(rows[1][j] as Vector3).distance_to(rows[1][j+1]))
			span(a,c,wide+.03,.03,PAVING)
			if lid:
				# 덮개는 한 장에 60 cm쯤이고 사이가 벌어져 있다.
				for part in 2:
					span(a.lerp(c,part*.5+.02)+Vector3.UP*.012,a.lerp(c,part*.5+.48)+Vector3.UP*.012,.36,.03,"7f7c73")
	var prev := Vector3.ZERO
	for i in range(WALL_FROM,75):
		var q: Vector3 = avenue.line[i]+avenue.sides[i]*(fence_at(i)-.24)
		q.y = avenue.line[i].y
		var tall := lerpf(.40,1.02,smoothstep(WALL_FROM,WALL_FROM+4,i))
		if i>WALL_FROM:
			var mid := Vector3.UP*tall*.5
			span(prev+mid,q+mid,.26,tall+.1,["4f4d46","4a4841","55534b"][i%3])
			# 군데군데 드러난 흰 회반죽 자국
			if i%3==0:
				var along := (q-prev).normalized()
				var face_out: Vector3 = -(avenue.sides[i] as Vector3)*.133
				for k in 3:
					var spot: Vector3 = prev.lerp(q,.2+.27*k)+face_out+Vector3.UP*tall*(.46+.13*sin(i*2.3+k*1.9))
					span(spot-along*(.07+.05*sin(i+k*2.)),spot+along*(.10+.06*cos(i*1.7+k)),.012,tall*(.12+.07*sin(i*3.1+k)),"65635b")
			# 밑동의 젖은 얼룩
			span(prev+Vector3.UP*.09,q+Vector3.UP*.09,.268,.20,"37352f")
			span(prev+Vector3.UP*(tall+.03),q+Vector3.UP*(tall+.03),.285,.07,"625f57")
			block_line(prev,q)
		prev = q
