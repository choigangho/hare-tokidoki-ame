extends RefCounted
## 피아노 골목 굽이에서 세 단 올라 레몬나무 사이로 내려가는 작은 전망터.
const JOIN := Vector2(-7.267,-52.06)
const SKEW := .462
const LOWER := 9.897
const SEAT := Vector3(-3.911,9.84,-47.36)
const REST := SEAT+Vector3(.0,1.244,.08)
const VIEW := REST+Vector3(-2.52,-2.27,16.)
const FIRST := 42
const LAST := 44
const AREA := Rect2(-7.58,-52.86,4.52,7.64)
# 서쪽 끝, 동쪽 끝, 남쪽 끝, 북쪽 끝, 윗면. 화면과 보행면이 같은 모서리를 쓴다.
const PADS := [
	[-7.36,-6.76,51.72,52.63,10.061],
	[-6.76,-6.33,51.69,52.62,10.25],
	[-6.33,-5.91,51.69,52.62,10.41],
	[-5.91,-3.88,51.53,52.68,10.56],
	[-5.21,-3.88,51.06,51.53,10.405],
	[-5.21,-3.88,50.55,51.06,10.25],
	[-5.21,-3.88,49.47,50.55,10.10],
	[-5.21,-3.88,48.75,49.47,9.965],
	[-5.21,-3.88,47.89,48.75,9.84],
	[-5.61,-3.25,45.63,47.89,9.84]]
const TREES := [Vector3(-6.015,9.45,-47.86),Vector3(-2.62,9.53,-48.73),Vector3(-2.63,9.95,-51.04)]

static func by_seat(eye: Vector3) -> bool:
	var d := eye-SEAT
	return absf(d.y-1.56)<.23 and absf(d.x)<.93 and d.z>.35 and d.z<1.37

static func blocked(flat: Vector2) -> bool:
	if absf(flat.x-SEAT.x)<.681 and absf(flat.y-SEAT.z)<.44:
		return true
	if flat.x> -6.4 and flat.x< -2.24 and flat.y< -47.4 and flat.y> -51.46:
		for p: Vector3 in TREES:
			if flat.distance_squared_to(Vector2(p.x,p.z))<.34*.34:
				return true
	return false

static func floor_at(p: Vector2,ground: float) -> float:
	var entry: Array = PADS[0]
	if p.x>=entry[0] and p.x<entry[1] and -p.y>=entry[2] and p.y>JOIN.y+SKEW*(p.x-JOIN.x):
		return LOWER
	for row: Array in PADS:
		if p.x>=row[0] and p.x<=row[1] and -p.y>=row[2] and -p.y<=row[3]:
			return row[4]
	return ground

static func build(hill: Node3D,rail: Array,gate: Array) -> void:
	hill.fence(rail.slice(0,FIRST+1),false,false,false,false,false,gate)
	# 굽이 위 비탈 포장의 바다 쪽은 흰 관 난간이다. west/ShadeFoot.gd가 세운다.
	hill.wall_boundary(hill.edge_of(rail.slice(LAST)))
	# 첫 디딤판은 본계단 코 선과 같은 각도로 접는다. 포장 면을 3~4 mm 낮춰 겹침을 피한다.
	var entry: Array = PADS[0]
	var x: float = (entry[0]+entry[1])*.5
	var edge_z := JOIN.y+SKEW*(x-JOIN.x)
	var lip := Basis(Vector3(1.,0,SKEW),Vector3.UP,Vector3.BACK)
	hill.piece(Vector3(x,LOWER-.312,-52.175),Vector3(.60,.624,.91),"938e80")
	hill.piece(Vector3(x,entry[4]-.099,edge_z-.4855),Vector3(.60,.198,.971),"938e80",lip)
	for i in range(1,PADS.size()):
		var r: Array = PADS[i]
		var width: float = r[1]-r[0]
		var depth: float = r[3]-r[2]
		var p := Vector3((r[0]+r[1])*.5,r[4],-(r[2]+r[3])*.5)
		var base := 1.48 if i==PADS.size()-1 else .826
		hill.piece(p-Vector3.UP*(base*.5+.064),Vector3(width,base,depth),"ridge_stone")
		var columns := ceili(width/1.18)
		var rows := ceili(depth/1.14)
		var dx := width/columns
		var dz := depth/rows
		for u in columns:
			for v in rows:
				var off := Vector3(dx*(u+.5)-width*.5,-.046,dz*(v+.5)-depth*.5)
				hill.piece(p+off,Vector3(dx-.009,.092,dz-.009),"9d9586" if (u+v+i)%3 else "938e80")

	# 계단 손잡이의 실제 끝에서 전망터까지 비탈을 받친다.
	hill.fence([rail[FIRST],[-6.44,51.71,10.31],[-5.19,51.61,10.48]],false,false,true)
	hill.fence([rail[LAST],[-5.87,52.75,10.56],[-4.82,52.75,10.56],[-3.8,52.75,10.56]],false,false,true)
	hill.fence([[-5.62,47.93,9.84],[-5.62,46.77,9.84],[-5.62,45.63,9.84],
		[-4.43,45.63,9.84],[-3.25,45.63,9.84],[-3.25,46.77,9.84],[-3.25,47.93,9.84]],false,false,true)
	for i in TREES.size():
		var p: Vector3 = TREES[i]
		hill.tile_beds.append(["lemon",p.x,p.y,p.z,1.31+.16*i,i*2.72])
	walls(hill)
	planting(hill)
	house_edge(hill)
	for i in 4:
		hill.piece(SEAT+Vector3(0,.418,.117*i-.1755),Vector3(1.024,.058,.107),"896849" if i%2 else "78573c")
	for side: float in [-.359,.359]:
		var base := SEAT+Vector3.RIGHT*side
		hill.piece(base+Vector3.UP*.079,Vector3(.153,.162,.432),"938e80")
		hill.piece(base+Vector3.UP*.251,Vector3(.078,.213,.35),"537374")
		hill.piece(base+Vector3.UP*.364,Vector3(.106,.053,.441),"537374")
		for i in 4:
			hill.piece(base+Vector3(0,.448,.117*i-.1755),Vector3(.013,.004,.013),"4f5a57")

static func walls(hill: Node3D) -> void:
	# 흙이 급하게 솟은 양쪽 모서리와 기존 현관 위쪽 벽을 한 줄로 잇는다.
	var edge := [Vector3(-6.65,10.26,-51.68),Vector3(-6.78,9.87,-49.18),
		Vector3(-6.81,9.86,-45.12),Vector3(-5.61,9.86,-44.16),
		Vector3(-4.58,9.86,-43.99),Vector3(-3.14,9.86,-44.23),Vector3(-2.42,9.86,-47.35)]
	for i in range(1,edge.size()):
		var a: Vector3 = edge[i-1]
		var b: Vector3 = edge[i]
		var d := a.direction_to(b)
		var h := 2.91 if i<=2 else 3.57
		hill.span(a-d*.084-Vector3.UP*h*.5,b+d*.084-Vector3.UP*h*.5,.336,h,"ridge_stone")
		hill.span(a-d*.079,b+d*.079,.399,.107,"938e80")

static func planting(hill: Node3D) -> void:
	# 돌담 안쪽에 흙을 채우고 열매가 있는 가지 아래에는 관목을 낮게 둔다.
	hill.piece(Vector3(-4.47,9.49,-44.94),Vector3(2.39,.602,1.42),"5d5140")
	hill.piece(Vector3(-6.103,9.142,-47.942),Vector3(1.072,1.158,4.944),"5d5140")
	for i in 8:
		hill.tile_beds.append(["ajisai" if i in [0,1,6] else "sedge",-5.455+i*.299,9.749,-45.132,.85+.15*cos(i*1.3),i*2.19])
	for i in 7:
		hill.tile_beds.append(["sedge" if i%3 else "ajisai",-5.28+.283*i,9.747,-44.67+.048*sin(i*4.),.71+.151*sin(i*2.9),i*2.16])
	for i in 14:
		var n := 45.72+.327*i
		hill.tile_beds.append(["ajisai" if i%5<2 else "sedge",-6.226+.2*sin(i*2.),9.689,-n,.976+.23*cos(i),i*.95])
	hill.tile_beds.append_array([["shrub",-5.77,9.73,-50.01,.56,1.],
		["shrub",-6.32,9.87,-50.42,.65,1.41],["ajisai",-5.66,10.,-50.89,1.23,.7],
		["shrub",-3.23,9.53,-47.96,.44,1.53],["ajisai",-3.28,9.568,-49.19,1.04,2.87],
		["sedge",-3.52,9.754,-49.81,1.1,2.22],["shrub",-3.18,9.84,-50.22,.51,.33]])
	var ivy := preload("res://world/nature/BankPlants.gd").new()
	hill.add_child(ivy)
	ivy.transform = Transform3D(Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT),Vector3(-6.983,9.886,-49.16))
	ivy.leaves.rng.seed = 13069
	for patch: Vector3 in [Vector3(.73,1.17,.86),Vector3(3.07,1.44,1.71)]:
		var count := ceili(patch.y/.106)
		for i in count:
			var t := (i+.5)/count
			var root := Vector3(patch.x+(t-.5)*patch.y,0,0)
			ivy.tendril(ivy,root,patch.z*(.45+.55*sin(t*PI))*ivy.leaves.rng.randf_range(.61,1.23),i*2.43,true)
	for j in range(13):
		var root := Vector3(-5.53+j*.099,9.902,-43.933+.149*minf(1.,j*.105))
		var frame := Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT)
		ivy.tendril(ivy,ivy.transform.affine_inverse()*root,.85+.61*sin(j*.4),j*1.31,true,frame)
	ivy.finish_bank()

static func house_edge(hill: Node3D) -> void:
	# B2290 기초 바깥에 남은 격자식 모서리를 비스듬한 석축으로 받친다.
	var lip := PackedVector3Array([Vector3(-1.36,10.13,-49.97),Vector3(1.46,10.13,-48.11),Vector3(3.61,10.13,-47.68)])
	for i in range(1,lip.size()):
		var a := lip[i-1]
		var b := lip[i]
		var d := a.direction_to(b)
		hill.span(a-d*.063-Vector3.UP*2.01,b+d*.063-Vector3.UP*2.01,.48,4.04,"ridge_stone")
		hill.span(a-d*.078+Vector3.UP*.052,b+d*.078+Vector3.UP*.052,.538,.099,"9d9586")
	hill.tile_beds.append_array([["shrub",-1.23,9.51,-49.25,.68,.92],
		["ajisai",-1.55,9.39,-48.89,.95,.55],["shrub",-.71,9.22,-49.12,.57,2.12],
		["shrub",-1.43,8.59,-48.19,.77,1.33],["shrub",-.78,8.34,-48.5,.78,1.82]])
	var vine := preload("res://world/nature/BankPlants.gd").new()
	hill.add_child(vine)
	var axis := lip[0].direction_to(lip[1])
	vine.transform = Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),lip[0]+axis.cross(Vector3.UP)*.28)
	vine.leaves.rng.seed = 2290
	for i in 14:
		vine.tendril(vine,Vector3(1.66+.109*i,.096,0),.54+.83*pow(sin(i*.28),2),i*2.3,true)
	vine.finish_bank()
