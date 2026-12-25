extends "res://world/districts/east/HighStreet.gd"
## N272·N293·N268 본통 서쪽 도로. 흰 난간과 연석, 볼라드, 넓은 포장, 전봇대. 은행 앞 쉼터는 PlazaFront.gd에 있다.
## 자리는 다섯 지점 사진의 방위각을 함께 풀어 얻은 지도 좌표다. 높이와 굵기는 사진 비례로 추정했다.
const WHITE := "e3e4e0"
const KERB := "6d6b63"
const POST := "64686b"
const GRID := "464846"
# 골함석집 앞을 감싸는 난간. 이 앞에는 육교 쪽 큰길 연석을 따라온 난간이 이어진다.
const RAIL := [Vector2(248.35,-79.05),Vector2(248.3,-78.1),Vector2(248.65,-77.0),Vector2(249.35,-75.85),
	Vector2(250.35,-74.8),Vector2(251.6,-73.95)]
const BOLLARDS := [Vector2(243.05,-71.2),Vector2(241.1,-70.15),Vector2(239.1,-68.95),Vector2(237.1,-67.6),
	Vector2(235.15,-66.2),Vector2(233.2,-64.75),Vector2(231.25,-63.3),Vector2(229.3,-61.85)]
const PLAZA := [Vector2(253.6,72.9),Vector2(249.9,71.35),Vector2(246.3,69.7),Vector2(244.35,68.95),
	Vector2(230.9,59.95),Vector2(232.4,54.2),Vector2(234.0,54.9),Vector2(247.35,60.98),
	Vector2(249.75,62.35),Vector2(255.15,64.5)]
const POLE := Vector2(248.95,-63.35)
# 선로 쪽 낮은 담이 시작하는 큰길 중심선 번호. 벤치(BridgeGoods.gd) 바로 동쪽이다.
const WALL_FROM := 54
const STAIR_FOOT := Vector2(263.186,-82.874)
const STAIR_UP := Vector2(-.2599,-.9656)
# 큰길 중심선 번호마다 선로 철망까지의 거리(CheckRoute의 track_edge와 같은 줄)
const FENCE := [Vector2(27,10.66),Vector2(36,10.30),Vector2(43,10.01),Vector2(49,9.75),Vector2(55,9.53),Vector2(64,9.42),Vector2(73,9.31),Vector2(76,9.04),
	Vector2(79,8.76),Vector2(82,8.58),Vector2(88,8.34),Vector2(94,8.07),Vector2(100,7.96),Vector2(117,8.0)]
var feet := PackedVector3Array()
var tubes := {}

func build(_world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	wall = Transform3D.IDENTITY
	guard(height)
	bollards(height)
	paving(village,height)
	drain(height)
	pole(height)
	tower_slab(height)
	railside(height,village.surfaces.get("Asphalt031"))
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
		tube(tubes,p+Vector3.UP*.40,.082,.80,POST)
		tube(tubes,p+Vector3.UP*.745,.076,.018,"3e4042")
		tube(tubes,p+Vector3.UP*.79,.084,.07,"7f8385")
		# 기둥을 심고 되메운 모르타르. 깨지고 때 타서 크기와 각도가 조금씩 다르다.
		var turn := fposmod(flat.x*3.7+flat.y*1.9,.7)
		piece(p+Vector3.UP*.004,Vector3(.31,.03,.29),"4d4a41",Basis(Vector3.UP,.35+turn))
		piece(p+Vector3.UP*.007,Vector3(.23,.03,.25),"565248",Basis(Vector3.UP,.75+turn))
		feet.append(p)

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
	# 짙게 그을린 콘크리트. 아래는 흰 칠이 벗겨진 덮개이고 위쪽에는 오르지 못하게 두른 검은 띠가 층층이다(N295 H180).
	tube(tubes,p+Vector3.UP*.28,.186,.60,"3d3c39")
	tube(tubes,p+Vector3.UP*1.66,.196,2.20,"a9a79f")
	tube(tubes,p+Vector3.UP*2.79,.190,.10,"55534e")
	for i in 6:
		tube(tubes,p+Vector3.UP*(3.55+i*1.45),.180-i*.009,1.48,["45433f","3f3d3a","383735","33322f","302f2c","2e2d2b"][i])
	for i in 13:
		tube(tubes,p+Vector3.UP*(4.6+i*.29),.186-i*.0016,.022,"5f5d58")
	pole_marks(p)
	var u := Vector3(.91,0,-.41)
	var turn := Basis(u,Vector3.UP,u.cross(Vector3.UP))
	var side := turn.z
	for y: float in [9.75,10.35,10.95]:
		piece(p+Vector3.UP*y,Vector3(1.75,.09,.09),"4a4d4b",turn)
		for x: float in [-.8,-.4,.4,.8]:
			tube(tubes,p+u*x+Vector3.UP*(y+.12),.045,.17,"8f918b")
	# 높이가 서로 어긋난 변압기와 개폐기, 그 사이의 상자(N293 H135)
	for can: Array in [[-.62,8.15,.23,.80],[.40,8.65,.21,.74],[.60,7.45,.19,.66],[-.05,7.15,.0,.0]]:
		if can[2]==0.:
			piece(p+side*.24+Vector3.UP*can[1],Vector3(.30,.62,.22),"6b706d",turn)
			continue
		var c: Vector3 = p+u*can[0]+Vector3.UP*can[1]
		tube(tubes,c,can[2],can[3],"62686a")
		tube(tubes,c+Vector3.UP*((can[3] as float)*.5+.03),(can[2] as float)*.86,.06,"4d5254")
		for k: float in [-.09,.09]:
			tube(tubes,c+u*k+Vector3.UP*((can[3] as float)*.5+.13),.03,.16,"8f918b")
		piece(p+u*(can[0] as float)*.5+Vector3.UP*((can[1] as float)-.28),Vector3(absf(can[0]),.07,.10),"4a4d4b",turn)
	for arm: Array in [[-.72,10.55,.42],[.68,10.12,.36],[-.30,11.05,.34],[.34,10.75,.30],[-.55,9.55,.34]]:
		piece(p+u*arm[0]+side*.16+Vector3.UP*arm[1],Vector3(arm[2],.30,.34),"43494b",turn*Basis(Vector3.BACK,.22*signf(arm[0])))
	piece(p+side*.22+Vector3.UP*6.35,Vector3(.26,.70,.20),"747976",turn)
	# 기기 사이로 처진 굵은 점퍼선
	for loop: Array in [[-.8,10.9,-.62,8.75,.34],[.8,10.9,.40,9.2,.40],[-.4,9.8,-.66,8.75,-.22],[.4,10.3,.75,9.75,.30],[.05,7.7,.40,8.3,.26],[-.62,7.75,.0,6.7,-.24],[.6,9.8,.62,7.9,.42],[-.7,10.4,-.50,9.7,-.34],[.4,11.0,.34,10.9,.28],[.62,7.15,.05,6.2,.30],[-.8,9.8,-.05,7.4,-.46]]:
		var a: Vector3 = p+u*loop[0]+side*.10+Vector3.UP*loop[1]
		var c: Vector3 = p+u*loop[2]+side*.10+Vector3.UP*loop[3]
		var prev := a
		for k in range(1,9):
			var t := k/8.
			var q := a.lerp(c,t)+(u*(loop[4] as float)+side*.16)*sin(PI*t)
			span(prev,q,.026,.026,"232425")
			prev = q
	bar_down(p+side*.17,.3,9.6)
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

# 덮개의 긁힌 자국과 녹물, 붙였다 뗀 벽보, 글자 없는 붉은 표지
func pole_marks(p: Vector3) -> void:
	var marks := HareMarks.new(295)
	marks.name = "PoleMarks"
	add_child(marks)
	var rng := RandomNumberGenerator.new()
	rng.seed = 295
	for i in 46:
		var turn := rng.randf()*TAU
		var out := Vector3(cos(turn),0,sin(turn))
		var y := rng.randf_range(.75,2.7)
		var kind: String = ["drip","peel","crack","stain","drip"][i%5]
		var wide := rng.randf_range(.05,.13)
		marks.put(kind,p+out*.199+Vector3.UP*y,out,Vector2(wide,wide*rng.randf_range(1.,3.2)),rng.randf_range(.7,1.5),0.,Color("24221f") if kind in ["peel","stain"] else Color.TRANSPARENT)
	for i in 14:
		var turn := TAU*i/14.
		var out := Vector3(cos(turn),0,sin(turn))
		var ends := PackedVector3Array()
		for k: float in [-.5,.5]:
			ends.append(p+Vector3(cos(turn+k*TAU/14.),0,sin(turn+k*TAU/14.))*.199+Vector3.UP*.56)
		marks.strip("foot",ends,out,.30,1.2)
		for band in 3:
			marks.put("drip",p+out*.186+Vector3.UP*(3.9+band*1.5+.3*sin(i*2.1)),out,Vector2(.09,1.1),.6)
	marks.finish()
	var toward_street := Vector3(.25,0,-.97)
	var turn := Basis(toward_street.cross(Vector3.UP),Vector3.UP,-toward_street)
	piece(p+toward_street*.200+Vector3.UP*1.86,Vector3(.085,.46,.012),"8f3a2a",turn)
	for item: Array in [[2.42,.10,.17,"d4d2ca"],[3.42,.07,.26,"c9c8c2"],[3.05,.09,.13,"b9b6aa"]]:
		piece(p+toward_street*.200+Vector3.UP*item[0],Vector3(item[1],item[2],.012),item[3],turn)

# 전봇대를 타고 내려오는 전선관
func bar_down(foot: Vector3,low_y: float,high_y: float) -> void:
	tube(tubes,foot+Vector3.UP*(low_y+high_y)*.5,.032,high_y-low_y,"4a4a47")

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

func fence_at(i: int) -> float:
	for k in range(1,FENCE.size()):
		if i<=FENCE[k].x:
			return lerpf(FENCE[k-1].y,FENCE[k].y,(i-FENCE[k-1].x)/(FENCE[k].x-FENCE[k-1].x))
	return FENCE[-1].y

# 선로 쪽 보도. 연석부터 철망까지 한 높이의 낡은 아스팔트다(땅은 tools/world/rail_walk.py가 낮춘다).
# 담 밑에는 콘크리트 배수 덮개가 한 줄 있고, 벤치 동쪽부터 육교 기둥 앞까지 담을 세운다.
func railside(height: Callable,asphalt: Texture2D) -> void:
	var avenue := get_parent().get_node("Avenue") as HareAvenue
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 103번 동쪽은 RailWalk.gd의 보도다.
	for i in range(28,103):
		var rows: Array = [[],[]]
		for k in 2:
			var from: Vector3 = avenue.line[i+k]
			var side: Vector3 = avenue.sides[i+k]
			var far := fence_at(i+k)-.08
			# 연석 바로 안쪽부터 한 포장으로 잇는다.
			var start := (avenue.lane(i+k,2)-from).dot(side)+.22 if i+k>36 else 4.60
			for d: float in [minf(start,far-1.),far-.86,far-.40,far]:
				var q := from+side*d
				var h: float = height.call(Vector2(q.x,q.z))
				q.y = (h if is_finite(h) and h<from.y+.5 else from.y)+.012
				(rows[k] as Array).append(q)
		for j in 3:
			var lid := j==1 and i<76
			var a: Vector3 = ((rows[0][j] as Vector3)+(rows[0][j+1] as Vector3))*.5
			var c: Vector3 = ((rows[1][j] as Vector3)+(rows[1][j+1] as Vector3))*.5
			for v: Vector3 in [rows[0][j],rows[0][j+1],rows[1][j],rows[0][j+1],rows[1][j+1],rows[1][j]]:
				top.set_normal(Vector3.UP)
				top.set_uv(Vector2(v.x,v.z)*.34)
				top.add_vertex(v+Vector3.UP*.012)
			if lid:
				# 덮개는 한 장에 60 cm쯤이고 이음만 가늘게 벌어져 있다. 육교 기둥 서쪽 한 칸은 쇠살 덮개다(N253 H000).
				var grate := (a.x-251.4)*(c.x-251.4)<=0.
				for part in 2:
					var from_part := a.lerp(c,part*.5+.006)+Vector3.UP*.006
					var to_part := a.lerp(c,part*.5+.494)+Vector3.UP*.006
					span(from_part,to_part,.36,.03,"232321" if grate else "2#4f4d47" if (i+part)%3 else "2#57544d")
					if grate:
						for bar in 11:
							var t := (bar+.5)/11.
							var middle := from_part.lerp(to_part,t)+Vector3.UP*.006
							var half := (to_part-from_part).normalized()*.008
							span(middle-half,middle+half,.33,.03,"4b4a46")
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = asphalt
	paint.albedo_color = Color(.49,.505,.525)
	paint.roughness = .95
	var walk := MeshInstance3D.new()
	walk.name = "RailSide"
	walk.mesh = top.commit()
	walk.material_override = paint
	walk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(walk)
	var prev := Vector3.ZERO
	for i in range(WALL_FROM,75):
		var q: Vector3 = avenue.line[i]+avenue.sides[i]*(fence_at(i)-.24)
		q.y = avenue.line[i].y
		if i>WALL_FROM:
			# 담의 모양은 RoadBacks.gd의 track_wall()이 만든다. 여기서는 막는 자리만 잡는다.
			block_line(prev,q)
		prev = q
