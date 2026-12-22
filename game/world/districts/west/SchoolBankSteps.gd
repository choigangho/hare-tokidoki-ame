extends RefCounted
## N148 방수포 왼쪽의 돌계단. 사진 밖 윗참은 기존 집 기초 높이에 맞춘 추정이다.
const AREA := Rect2(172.,-151.,6.5,5.)
const START := Vector3(177.72,24.57,-149.60)
const UPHILL := Vector3(-.83205,0,.55470)
const SIDE := Vector3(.55470,0,.83205)
const FRAME := Basis(UPHILL,Vector3.UP,-SIDE)
const TOP := 27.25
const EDGES := [0.,.267,.515,.77,1.015,1.255,1.515,1.792,2.067,2.32,2.58,2.825,3.086,3.34]
const END := 4.56

static func point(s: float,d: float,y: float) -> Vector3:
	return START+UPHILL*s+SIDE*d+Vector3.UP*(y-START.y)

static func level(i: int) -> float:
	return lerpf(START.y,TOP,float(i+1)/EDGES.size())

static func floor_at(p: Vector2,base: float) -> float:
	var delta := Vector3(p.x,0,p.y)-START
	var s := delta.dot(UPHILL)
	var d := delta.dot(SIDE)
	if s<0. or s>END or d>.55 or d<(-1.94 if s>=EDGES[-1] else -.55):
		return base
	for i in range(EDGES.size()-1,-1,-1):
		if s>=EDGES[i]:
			return level(i)
	return base

static func build(hill: Node3D) -> void:
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	for i in EDGES.size():
		var s: float = EDGES[i]
		var y := level(i)
		var last := i==EDGES.size()-1
		var length: float = (END if last else EDGES[i+1])-s
		var middle := s+length*.5
		var depth := y-24.38
		hill.piece(point(middle,0,y-depth*.5-.046),Vector3(length+.001,depth-.092,1.107),"ridge_stone",FRAME)
		hill.piece(point(middle-.011,0,y-.046),Vector3(length+.019,.092,1.133+.012*sin(i)),"938e80",FRAME)
		left.append(point(s,-.57,y))
		right.append(point(s,.57,y))
		if not last:
			hill.piece(point(middle,-.58,y-.08),Vector3(length,.44,.12),"817e74",FRAME)
	# 윗참의 짧은 꺾임을 집 쪽으로 연장한다.
	var width: float = END-EDGES[-1]
	hill.piece(point(END-width*.5,-1.245,26.16),Vector3(width,2.,1.39),"ridge_stone",FRAME)
	hill.piece(point(END-width*.5,-1.245,TOP-.09),Vector3(width,.18,1.39),"west_landing",FRAME)
	left.append(point(EDGES[-1],-1.92,TOP))
	right.append(point(END,.57,TOP))
	right.append(point(END,-.6,TOP))
	right.append(point(END,-1.92,TOP))
	hill.wall_boundary(left)
	hill.wall_boundary(right)
	var pipes := {}
	var previous := Vector3.ZERO
	for i: int in [0,4,8,11,13,14,15,16]:
		var foot := right[i]
		hill.tube(pipes,foot+Vector3.UP*.367,.026,.91,"758e89")
		hill.tube(pipes,foot+Vector3.UP*.035,.045,.074,"537374")
		var grip := foot+Vector3.UP*.82
		if i>0:
			hill.span(previous,grip,.046,.045,"758e89")
			hill.span(previous-Vector3.UP*.38,grip-Vector3.UP*.38,.026,.028,"537374")
		previous = grip
	hill.finish_tubes(pipes,10)
	bank(hill)

static func bank(hill: Node3D) -> void:
	# 계단 오른쪽의 옹벽은 집 기초와 사이에 좁은 흙자리를 남긴다.
	for i in 4:
		var s := .99+.66*i
		var cap := 26.14+.34*i
		hill.piece(point(s,-1.03,(cap+24.37)*.5),Vector3(.66,cap-24.37,.84),"ridge_stone",FRAME)
		hill.piece(point(s,-1.03,cap),Vector3(.655,.055,.81),"817e74",FRAME)
		for j in 3:
			var root := point(s+.2*(j-1),-1.18+.10*sin(i+j),cap-.11)
			hill.tile_beds.append(["fern" if j==1 else "shrub",root.x,root.y,root.z,.235+.085*sin(2.2*i+j),i+1.64*j])
	var tree := point(7.12,-.08,26.16)
	hill.tile_beds.append(["kusu",tree.x,tree.y,tree.z,.41,2.11])
