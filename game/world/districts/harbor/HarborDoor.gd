extends "res://world/buildings/Structure.gd"
## LN011 동쪽 B2279. 집을 따라 내려가는 방향이 +X, 거리 쪽이 +Z.
const BASE := Vector3(82.02,42.,-122.39)
const DOOR := 9.146
const HALF := .645
const STOPS := [.892,1.162,1.432,1.787]
const HEIGHTS := [.022,.211,.407,.607]
const OUTER := .526
var paving: Material
var stone: Material
var edge: Material
var strip: Material

func part_material(tint: String) -> Material:
	match tint:
		"paving": return paving
		"stone": return stone
		"rim": return edge
		"strip": return strip
	return super.part_material(tint)

func local_point(at: Vector2) -> Vector3:
	return (Vector3(at.x,BASE.y,at.y)-BASE)*basis

func floor_at(at: Vector2,ground: float) -> float:
	var p := local_point(at)
	if p.z>.01 and absf(p.x-DOOR)<HALF:
		for i in STOPS.size():
			if p.z<STOPS[i]:
				if i==3 and p.x>DOOR+.198:
					return BASE.y+OUTER
				return BASE.y+float(HEIGHTS[i])
	return ground

func blocked(at: Vector2) -> bool:
	var p := local_point(at)
	if p.x<.02 or p.x>11.88 or p.z<-.04:
		return false
	if absf(p.x-DOOR)<HALF:
		return p.z<.365
	if p.x<4.1:
		return p.z<1.32
	if p.x<DOOR:
		return p.z<1.54
	return p.z<1.79

func rail_point(x: float,h: float,d: float) -> Array:
	var p := transform*Vector3(x,h,d)
	return [p.x,-p.z,p.y]

func connect_rail(hill: Node3D,run: Array) -> void:
	var before := []
	var after := []
	for pt: Array in run:
		var u := local_point(Vector2(pt[0],-pt[1])).x
		if u<DOOR-HALF-.1:
			before.append(pt)
		elif u>DOOR+HALF+.1:
			after.append(pt)
	# 단 높이가 다른 양쪽 끝을 각각 문 옆으로 접어 내린다. 난간과 충돌은 같은 선을 쓴다.
	before.append(rail_point(DOOR-HALF,.837,1.785))
	before.append(rail_point(DOOR-HALF,.621,1.33))
	before.append(rail_point(DOOR-HALF,.204,.717))
	after.push_front(rail_point(DOOR+HALF,.37,1.883))
	after.push_front(rail_point(DOOR+HALF,.268,1.39))
	after.push_front(rail_point(DOOR+HALF,.092,.707))
	hill.fence(before)
	hill.fence(after)

func build(hill: Node3D) -> void:
	var side := Vector3(-5.31,0,10.61).normalized()
	transform = Transform3D(Basis(side,Vector3.UP,side.cross(Vector3.UP)),BASE)
	paving = hill.part_material("west_landing")
	stone = hill.part_material("ridge_stone")
	edge = hill.part_material("938e80")
	strip = hill.part_material("nosing")
	# 기존 세 단의 코를 감싸 계단 폭 전체를 닫는다.
	var start := .011
	for i in STOPS.size():
		var stop: float = STOPS[i]
		var h: float = HEIGHTS[i]
		var half_width := .938 if i==0 else HALF-.025
		if i==3:
			# 주계단의 코를 경계로 작은 참 높이가 달라진다.
			tread(-half_width,.198,start,stop,h,true)
			tread(.198,half_width,start,stop,OUTER,true)
		else:
			tread(-half_width,half_width,start,stop,h,i>0)
		for sign_side: float in [-1.,1.]:
			var side_x := DOOR+sign_side*HALF
			var rise := h+.128
			if i==3:
				rise += .167 if sign_side<0 else -.061
			if i>0:
				piece(Vector3(side_x,rise-.46,(start+stop)*.5),Vector3(.162,.92,stop-start+.001),"rim")
		start = stop
	# 윗길 마지막 단의 잘린 옆면을 두 기둥 밑까지 받친다.
	piece(Vector3(8.463,.277,1.642),Vector3(.234,1.121,.386),"rim")
	piece(Vector3(9.784,.144,1.743),Vector3(.21,.848,.36),"rim")
	# 미닫이문 물끊기와 얇은 처마. 한쪽은 우편함 너머까지 빗물을 흘린다.
	piece(Vector3(DOOR,.039,.092),Vector3(1.568,.038,.185),"rim")
	piece(Vector3(DOOR,2.187,.461),Vector3(2.104,.067,.97),"53584f",Basis(Vector3.RIGHT,.166))
	piece(Vector3(DOOR,2.11,.944),Vector3(2.158,.072,.066),"464840")
	for s: float in [-1.,1.]:
		var x := DOOR+.856*s
		piece(Vector3(x,2.162,.352),Vector3(.062,.074,.761),"77533d",Basis(Vector3.RIGHT,.166))
		span(Vector3(x,1.714,.016),Vector3(x,2.097,.639),.057,.059,"77533d")
	piece(Vector3(DOOR,2.048,.185),Vector3(.487,.077,.126),"484c47")
	piece(Vector3(DOOR,2.011,.187),Vector3(.432,.044,.107),"ded6ba")
	# 맨 위의 반쯤 묻힌 창과 계단 아래로 벌어진 지면을 석축으로 잇는다.
	var beds := [[.05,1.15,3.746,1.074],[1.15,2.17,3.48,1.064],
			[2.17,3.19,2.778,1.287],[3.19,4.21,2.588,1.451],
			[4.21,5.28,2.161,1.548],[5.28,6.33,1.836,1.541],
			[6.33,7.14,1.511,1.586],[7.14,8.02,1.228,1.631],
			[8.02,8.5,.713,1.737]]
	var bloom := preload("res://world/buildings/Border.gd").new().build(true,false)
	var clumps := [[],[]]
	var herb := preload("res://world/buildings/Border.gd").new().build(false,false)
	for i in beds.size():
		var row: Array = beds[i]
		var w: float = row[1]-row[0]
		var d: float = row[3]
		var top := Vector3(row[0]+w*.5,row[2],d*.5)
		piece(top-Vector3.UP*.97,Vector3(w,1.88,d),"stone")
		piece(top-Vector3.UP*.037,Vector3(w-.01,.074,d-.01),"503f30")
		for sign_side: float in [-1.,1.]:
			piece(top+Vector3(0,.002,(d*.5-.059)*sign_side),Vector3(w-.004,.132,.119),"rim")
			piece(top+Vector3((w*.5-.05)*sign_side,.002,0),Vector3(.098,.132,d-.237),"rim")
		for j in 8:
			var flower := (j+2*i)%7==0 and i in [0,2,5,7]
			var at := top+Vector3(w*(.222*(j%3)-.22),-.015,(d-.37)*(.125*j-.435))
			var size_factor := .83+.18*sin(i+1.9*j)
			clumps[int(flower)].append(Transform3D(Basis(Vector3.UP,2.4*j+i).scaled(Vector3.ONE*size_factor),at))
	for i in 2:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = bloom if i else herb
		batch.instance_count = clumps[i].size()
		for j in batch.instance_count:
			batch.set_instance_transform(j,clumps[i][j])
		var leaves := MultiMeshInstance3D.new()
		leaves.multimesh = batch
		leaves.visibility_range_end = 36.
		add_child(leaves)
	# 아래쪽 화분 받침과 비탈 사이.
	piece(Vector3(10.822,-.728,.982),Vector3(2.061,1.472,1.938),"stone")
	piece(Vector3(10.822,-.029,1.319),Vector3(2.073,.106,1.244),"rim")
	piece(Vector3(10.984,-.013,.364),Vector3(1.796,.084,.707),"rim")
	piece(Vector3(10.483,.038,.706),Vector3(.801,.025,.156),"42433d")
	for i in 18:
		piece(Vector3(10.107+i*.044,.054,.706),Vector3(.019,.018,.155),"82827b")
	finish_parts()

func tread(left: float,right: float,start: float,stop: float,h: float,nose: bool) -> void:
	var width := right-left
	var x := DOOR+(left+right)*.5
	piece(Vector3(x,h-.568,(start+stop)*.5),Vector3(width,1.136,stop-start+.002),"paving")
	if nose:
		piece(Vector3(x,h-.009,start+.067),Vector3(.106,.029,width-.113),"strip",Basis(Vector3.UP,PI*.5))
