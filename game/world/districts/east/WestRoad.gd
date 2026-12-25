extends "res://world/districts/east/HighStreet.gd"
## N272·N293·N268 본통 서쪽 도로. 흰 난간과 연석, 볼라드, 넓은 포장, 전봇대. 은행 앞 쉼터는 PlazaFront.gd에 있다.
## 자리는 다섯 지점 사진의 방위각을 함께 풀어 얻은 지도 좌표다. 높이와 굵기는 사진 비례로 추정했다.
const WHITE := "bfc5c7"
const KERB := "4b4e50"
const POST := "64686b"
# 골함석집 앞을 감싸는 난간. 이 앞에는 육교 쪽 큰길 연석을 따라온 난간이 이어진다.
const RAIL := [Vector2(248.22,-80.21),Vector2(248.42,-79.11),Vector2(248.83,-77.87),
	Vector2(249.51,-76.27),Vector2(250.36,-74.63),Vector2(251.29,-73.32),Vector2(252.04,-72.08)]
const BOLLARDS := [Vector2(243.05,-71.2),Vector2(241.1,-70.15),Vector2(239.1,-68.95),Vector2(237.1,-67.6),
	Vector2(235.15,-66.2),Vector2(233.2,-64.75),Vector2(231.25,-63.3),Vector2(229.3,-61.85)]
# 길 쪽 모서리는 StationRoad.gd의 쇠살 덮개 밑에서 끝난다(N295 H225·H270).
const PLAZA := [Vector2(253.42,72.07),Vector2(248.81,70.41),Vector2(244.72,67.45),Vector2(244.35,68.95),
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
	pole(height,village)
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
	var soil := HareMarks.new(2951)
	soil.name = "KerbMarks"
	add_child(soil)
	var luck := RandomNumberGenerator.new()
	luck.seed = 2951
	for i in run.size():
		var p := at(run[i],height)
		if i>0:
			var along := prev.direction_to(p)
			var out := Vector3(along.z,0,-along.x)
			span(prev+Vector3.UP*.12,p+Vector3.UP*.12,.34,.28,KERB)
			span(prev-out*.18+Vector3.UP*.02,p-out*.18+Vector3.UP*.02,.05,.05,"5a5c5a")
			# 골이 진 흰 판. 위아래 볼록한 두 줄 사이가 들어간다.
			for y: float in [.60,.80]:
				span(prev+Vector3.UP*y-out*.075,p+Vector3.UP*y-out*.075,.055,.115,WHITE)
			span(prev+Vector3.UP*.70-out*.045,p+Vector3.UP*.70-out*.045,.03,.12,"9fa6a9")
			block_line(prev,p)
			# 이음매의 볼트와, 거친 연석에 앉은 때와 이끼(N295 H045)
			for y: float in [.60,.80]:
				for gap: float in [.10,.24]:
					piece(p-along*gap-out*.108+Vector3.UP*y,Vector3(.030,.030,.016),"4b4f52",Basis(along,Vector3.UP,out))
			var reach := prev.distance_to(p)
			for face_out: Vector3 in [out,-out]:
				for k in ceili(reach*9.):
					var spot := prev.lerp(p,luck.randf())+face_out*.176+Vector3.UP*luck.randf_range(.04,.22)
					soil.put("stain",spot,face_out,Vector2(luck.randf_range(.12,.42),luck.randf_range(.08,.22)),luck.randf_range(.3,.75),0.,Color(["24231f","2f3324","1c1c1b"][k%3]))
			for k in ceili(reach*4.):
				soil.put("stain",prev.lerp(p,luck.randf())+out*luck.randf_range(-.13,.13)+Vector3.UP*.262,Vector3.UP,Vector2(luck.randf_range(.12,.36),luck.randf_range(.08,.2)),luck.randf_range(.4,1.),0.,Color(["2a2925","353a28"][k%2]))
		# 어귀를 감아 도는 마지막 구간은 기둥이 한 칸 걸러 선다(N297 H270).
		if i<run.size()-RAIL.size() or (run.size()-1-i)%2==0:
			# 맨 끝 기둥은 판 끝에서 조금 안쪽에 선다.
			var foot := p if i<run.size()-1 else p+p.direction_to(prev)*.42
			tube(tubes,foot+Vector3.UP*.42,.057,.80,WHITE)
		prev = p
	# 어귀 쪽 끝의 둥근 마구리
	tube(tubes,prev+Vector3.UP*.70,.062,.32,WHITE)
	soil.finish()

func bollards(height: Callable) -> void:
	for flat: Vector2 in BOLLARDS:
		var p := at(flat,height)
		tube(tubes,p+Vector3.UP*.40,.094,.80,"74746f")
		tube(tubes,p+Vector3.UP*.755,.088,.014,"4a4a48")
		tube(tubes,p+Vector3.UP*.795,.097,.066,"868680")
		# 기둥을 심고 되메운 모르타르. 깨지고 때 타서 크기와 각도가 조금씩 다르다.
		var turn := fposmod(flat.x*3.7+flat.y*1.9,.7)
		piece(p+Vector3.UP*.004,Vector3(.31,.03,.29),"4d4a41",Basis(Vector3.UP,.35+turn))
		piece(p+Vector3.UP*.007,Vector3(.23,.03,.25),"565248",Basis(Vector3.UP,.75+turn))
		feet.append(p)

func pole(height: Callable,town: Node3D) -> void:
	var p := at(POLE,height)
	feet.append(p)
	# 짙게 그을린 콘크리트. 아래는 흰 칠이 벗겨진 덮개이고 위쪽에는 오르지 못하게 두른 검은 띠가 층층이다(N295 H180).
	tube(tubes,p+Vector3.UP*.28,.186,.60,"3d3c39")
	tube(tubes,p+Vector3.UP*1.66,.196,2.20,"a9a79f")
	tube(tubes,p+Vector3.UP*2.79,.190,.10,"55534e")
	for i in 7:
		tube(tubes,p+Vector3.UP*(3.55+i*1.45),.186-i*.007,1.48,["464644","4e4e4b","575753","5d5d59","61615c","5e5b55","564e45"][i])
	pole_marks(p)
	var u := Vector3(.91,0,-.41)
	var turn := Basis(u,Vector3.UP,u.cross(Vector3.UP))
	var side := turn.z
	var gear := preload("res://world/districts/east/PoleGear.gd").new()
	gear.name = "PoleGear"
	add_child(gear)
	gear.raise_gear(p,town)
	piece(p+turn.z*.2+Vector3.UP*2.6,Vector3(.24,.42,.12),"8d918d",turn)
	for i in 8:
		piece(p+Vector3.UP*(2.2+i*.55),Vector3(.44,.022,.022),"55585a",turn if i%2 else Basis(turn.z,Vector3.UP,-turn.x))
	# 양쪽 집으로 내려가는 인입선
	for drop: Array in [[Vector3(247.25,8.6,-60.95),.15],[Vector3(251.2,7.0,-61.95),-.15]]:
		var from: Vector3 = p+u*(drop[1] as float)+Vector3.UP*8.35
		var last := from
		for k in range(1,9):
			var t := k/8.
			var next: Vector3 = from.lerp(drop[0],t)-Vector3.UP*sin(PI*t)*.35
			span(last,next,.012,.012,"2f3031")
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
	# 키보다 높은 데까지 겹겹이 붙였다 뜯긴 종이의 허연 자국(N295 H180)
	for i in 34:
		var turn := rng.randf()*TAU
		var out := Vector3(cos(turn),0,sin(turn))
		var y := rng.randf_range(2.95,4.5)
		var wide := rng.randf_range(.06,.15)
		marks.put(["peel","stain"][i%2],p+out*.183+Vector3.UP*y,out,Vector2(wide,wide*rng.randf_range(1.,2.4)),rng.randf_range(.5,1.1),0.,Color("8f8b81"))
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
	var far := Vector3(255.92,0,-72.52)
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
