extends RefCounted
## N148 방수포 왼쪽의 돌계단. 사진 밖 윗참은 기존 집 기초 높이에 맞춘 추정이다.
const AREA := Rect2(170.,-151.,8.5,7.)
const APPROACH := 1.96
const START := Vector3(177.72,24.57,-149.60)
const UPHILL := Vector3(-.83205,0,.55470)
const SIDE := Vector3(.55470,0,.83205)
const FRAME := Basis(UPHILL,Vector3.UP,-SIDE)
const TOP := 27.25
const EDGES := [0.,.267,.515,.77,1.015,1.255,1.515,1.792,2.067,2.32,2.58,2.825,3.086,3.34]
const END := 4.56

static func point(s: float,d: float,y: float) -> Vector3:
	return START+UPHILL*(s+APPROACH)+SIDE*d+Vector3.UP*(y-START.y)

static func level(i: int) -> float:
	return lerpf(START.y,TOP,float(i+1)/EDGES.size())+RISE[i]

# 단마다 다른 앞선과 가운데가 닳은 정도를 보행과 메시가 함께 쓴다.
const RISE := [.004,-.009,.006,.012,-.006,-.003,.008,-.004,.011,-.007,.004,.009,-.004,0.]
const SKEW := [.042,.024,-.017,-.033,.015,.048,.022,-.013,-.042,-.028,.012,.031,.018,0.]
const WIDTH := .57

static func edge(i: int,d: float) -> float:
	var u := clampf(d/WIDTH,-1.,1.)
	return EDGES[i]+SKEW[i]*u+(.012+.007*sin(i*1.7))*(1.-absf(u))

static func floor_at(p: Vector2,base: float) -> float:
	var delta := Vector3(p.x,0,p.y)-START
	var s := delta.dot(UPHILL)-APPROACH
	var d := delta.dot(SIDE)
	if s< -APPROACH or s>END or d>.55 or d<(-1.94 if s>=EDGES[-1] else -.55):
		return base
	if s<edge(0,d):
		return START.y+.022
	for i in range(EDGES.size()-1,-1,-1):
		if s>=edge(i,d):
			return level(i)
	return base

# 디딤면에서 단의 앞면까지 결을 이어 주고 발길이 덜 닿는 양쪽 끝을 어둡게 한다.
static func stone_vertex(mesh: SurfaceTool,v: Vector3,shade: float,side := false) -> void:
	var rel := v-START
	var d := rel.dot(SIDE)
	var s := rel.dot(UPHILL)
	var tone := shade*(1.-.23*smoothstep(.29,.58,absf(d)))+.046*sin(15.*d+4.3*s)
	mesh.set_color(Color(tone,tone*.965,tone*.89))
	mesh.set_uv((Vector2(s,rel.y) if side else Vector2(d,s+rel.y))*.61)
	mesh.add_vertex(v)

# 앞 모서리는 중앙에서 조금 더 둥글게 깎고 디딤판 뒤는 다음 단과 맞물린다.
static func stone_steps(hill: Node3D) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = hill.aggregate
	stone.vertex_color_use_as_albedo = true
	stone.roughness = .93
	mesh.set_material(stone)
	const TONES := [.34,.67,.94,1.,.62]
	for i in EDGES.size():
		var y := level(i)
		var low := level(i-1) if i>0 else 24.56
		var previous := PackedVector3Array()
		for j in 9:
			var d := WIDTH*(j*.25-1.)
			var s := edge(i,d)
			var back := END if i==EDGES.size()-1 else edge(i+1,d)
			var wear := .009+.015*(1.-absf(d/WIDTH))+.003*sin(i*2.7+j)
			var profile := PackedVector3Array([point(s,d,low),point(s,d,y-wear),
				point(s+wear*.38,d,y-wear*.33),point(s+wear,d,y),point(back,d,y)])
			if j>0:
				for k in 4:
					for idx in [0,1,3,0,3,2]:
						var n: int = k+(idx>>1)
						var v := profile[n] if idx%2 else previous[n]
						stone_vertex(mesh,v,TONES[n]*(.94+.06*sin(4.2*i)))
			if j==0 or j==8:
				var rim := PackedVector3Array([point(s,d,24.38),profile[1],profile[2],profile[3],profile[4],point(back,d,24.38)])
				if j==8:
					rim.reverse()
				for k in range(1,rim.size()-1):
					for v: Vector3 in [rim[0],rim[k],rim[k+1]]:
						stone_vertex(mesh,v,.55,true)
			previous = profile
	mesh.generate_normals()
	var stairs := MeshInstance3D.new()
	stairs.mesh = mesh.commit()
	hill.add_child(stairs)

static func build(hill: Node3D) -> void:
	stone_steps(hill)
	approach(hill)
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	for i in EDGES.size():
		var s := edge(i,-WIDTH)
		var y := level(i)
		var last := i==EDGES.size()-1
		var length: float = (END if last else edge(i+1,-WIDTH))-s
		var middle := s+length*.5
		left.append(point(edge(i,-WIDTH),-WIDTH,y))
		right.append(point(edge(i,WIDTH),WIDTH,y))
		if not last:
			hill.piece(point(middle,-.603,y-.152),Vector3(length+.002,.40,.124),"817e74",FRAME)
	# 윗참의 짧은 꺾임을 집 쪽으로 연장한다.
	var width: float = END-EDGES[-1]
	hill.piece(point(END-width*.5,-1.245,26.16),Vector3(width,2.,1.39),"ridge_stone",FRAME)
	hill.piece(point(END-width*.5,-1.245,TOP-.09),Vector3(width,.18,1.37),"west_landing",FRAME)
	left.append(point(EDGES[-1],-1.92,TOP))
	right.append(point(END,.57,TOP))
	right.append(point(END,-.6,TOP))
	right.append(point(END,-1.92,TOP))
	hill.wall_boundary(left)
	hill.wall_boundary(right)
	var pipes := {}
	var previous := Vector3.ZERO
	for i: int in [0,4,8,11,13,14]:
		var foot := right[i]
		if i<14:
			foot += UPHILL*.078-SIDE*.036
		hill.tube(pipes,foot+Vector3.UP*.367,.026,.91,"758e89")
		hill.tube(pipes,foot+Vector3.UP*.035,.045,.074,"537374")
		var grip := foot+Vector3.UP*.82
		if i>0:
			hill.span(previous,grip,.046,.045,"758e89")
			hill.span(previous-Vector3.UP*.38,grip-Vector3.UP*.38,.026,.028,"537374")
		previous = grip
	hill.finish_tubes(pipes,10)
	bank(hill)
	veranda(hill)

# 윗참 뒤는 담으로 막히고 통로는 집 쪽으로 꺾인다. 아래 모서리는 기존 충돌선에 둔다.
static func landing_wall(hill: Node3D) -> void:
	var slope := Basis(SIDE,.135)*Basis(-SIDE,Vector3.UP,-UPHILL)
	var toe := point(END,-.50,TOP)
	var crest := toe+slope.y*2.96
	hill.piece(toe+slope.y*.94-slope.z*.39,Vector3(2.97,4.04,.78),"ridge_stone",slope)
	hill.piece(crest-slope.z*.40,Vector3(3.04,.105,.86),"817e74",slope)
	var ivy := preload("res://world/nature/BankPlants.gd").new()
	hill.add_child(ivy)
	ivy.leaves.rng.seed = 149
	for i in 23:
		var x := -1.39+.121*i
		var length := .54+.27*sin(i*.87)+1.46*exp(-pow((x+.59)*2.65,2.))
		ivy.tendril(ivy,crest+slope.x*x+slope.z*.035,length,i*.84,true,slope)
	ivy.finish_bank()

static func bank(hill: Node3D) -> void:
	landing_wall(hill)
	# 계단 오른쪽의 옹벽은 집 기초와 사이에 좁은 흙자리를 남긴다.
	for i in 4:
		var s := .45+.82*i
		var cap := 26.12+.31*i
		hill.piece(point(s,-1.03,(cap+24.37)*.5),Vector3(.82,cap-24.37,.84),"ridge_stone",FRAME)
		hill.piece(point(s,-1.03,cap),Vector3(.815,.055,.836),"817e74",FRAME)
		for j in 3:
			var root := point(s+.2*(j-1),-1.18+.10*sin(i+j),cap-.11)
			hill.tile_beds.append(["fern" if j==1 else "shrub",root.x,root.y,root.z,.235+.085*sin(2.2*i+j),i+1.64*j])
	# 난간 너머 흙비탈과 입구 옹벽 사이에 드러난 흙을 따라 작은 관목을 심는다.
	for i in 12:
		var s := i*.41
		var d := 1.43+.13*cos(i*1.8)
		var root := point(s,d,24.01+.36*s-.29*(d-1.16))
		hill.tile_beds.append(["shrub",root.x,root.y,root.z,.39+.12*cos(i*2.3),i*1.43])
	for i in 5:
		var root := point(-1.35+i*.28,-1.16,25.64+.12*sin(i))
		hill.tile_beds.append(["fern",root.x,root.y,root.z,.68+.24*sin(2.*i),i*1.08])
	var tree := point(6.27,.16,27.35)
	hill.tile_beds.append(["kusu",tree.x,tree.y,tree.z,.41,2.11])
	thicket(hill)

# N148·149 흰집과 윗참 사이. 비탈의 높이에 맞춰 가지가 처마 위로 겹치되 계단 쪽은 비운다.
static func thicket(hill: Node3D) -> void:
	for row: Array in [
		[171.03,28.21,-144.12,.19,.52,1.73],
		[171.91,26.77,-142.78,.20,.39,-.46],
		[172.54,25.96,-144.13,.13,.48,2.45],
		[173.18,25.37,-143.08,.105,.27,.56]]:
		var crown := Vector3(row[3],row[4],row[3])
		hill.tile_beds.append(["kusu",row[0],row[1],row[2],crown,row[5]])
		hill.farm_trees.append(Vector2(row[0],row[2]))
	# 높은 쪽의 드러난 흙에서 아래 문 옆까지. 지형 표본 사이를 따라 낮은 풀을 섞는다.
	var roots := PackedVector3Array([
		Vector3(170.4,28.44,-145.32),Vector3(171.5,27.57,-144.56),
		Vector3(172.4,26.43,-144.87),Vector3(172.97,25.75,-143.37),
		Vector3(173.86,25.31,-144.29),Vector3(174.29,25.04,-143.24)])
	for i in range(roots.size()-1):
		for j in 4:
			var n := i*4+j
			var root := roots[i].lerp(roots[i+1],j*.25)
			root.z += .29*sin(2.37*n)
			# 계단 쪽 잎이 디딤판을 뚫지 않게 난간 바깥으로 물린다.
			var shift := maxf(0.,1.68-(root-START).dot(SIDE))
			root += SIDE*shift
			root.y -= .42*shift
			var size_m := .55+.23*cos(n*1.4)
			hill.tile_beds.append(["fern" if n%3==1 else "shrub",root.x,root.y-.14,root.z,size_m,2.41*n])

# 사진에서는 파란 천 끝을 지나야 첫 단이 나온다. 비탈을 잘라 좁은 진입로를 낸다.
static func approach(hill: Node3D) -> void:
	hill.piece(point((.06-APPROACH)*.5,0,24.48),Vector3(APPROACH+.06,.224,1.15),"west_landing",FRAME)
	hill.piece(point(-.95,-.64,25.19),Vector3(1.99,1.68,.2),"ridge_stone",FRAME)
	hill.piece(point(-.95,-.64,26.04),Vector3(1.99,.066,.218),"817e74",FRAME)
	hill.piece(point(-.95,.615,24.43),Vector3(2.,.59,.16),"817e74",FRAME)
	for side: float in [-.57,.57]:
		hill.wall_boundary(PackedVector3Array([point(-APPROACH,side,24.59),point(-1.,side,24.59),point(0.,side,24.59)]))
	var pipes := {}
	for s: float in [-1.93,-1.]:
		hill.tube(pipes,point(s,.57,25.01),.029,.84,"758e89")
	for height: float in [24.99,25.43]:
		hill.span(point(-1.93,.57,height),point(.078+SKEW[0],.534,height),.043,.04,"758e89")
	hill.finish_tubes(pipes,10)

# 창 아래 두 줄의 블록과 그 위 구멍이 난 장식 한 줄. 모서리에서 짧은 면으로 돌아간다.
static func screen(hill: Node3D,origin: Vector3,axis: Vector3,frame: Basis,count: int) -> void:
	for i in count:
		var at := origin+axis*(.2+.4*i)
		for j in 2:
			hill.piece(at+Vector3.UP*(j*.19),Vector3(.396,.186,.135),"9d9586" if (i+j)%3 else "938e80",frame)
		hill.piece(at+Vector3.UP*.383,Vector3(.399,.2,.049),"514c41",frame)
		for h: float in [.292,.471]:
			hill.piece(at+Vector3.UP*h,Vector3(.399,.032,.14),"9d9586",frame)
		for x: float in [-.18,0.,.18]:
			hill.piece(at+axis*x+Vector3.UP*.38,Vector3(.034,.153,.135),"938e80",frame)
		for sign_x: float in [-1.,1.]:
			hill.piece(at+axis*.09*sign_x+Vector3.UP*.38,Vector3(.031,.213,.125),"9d9586",Basis(frame.z,sign_x*.75)*frame)

# 계단 오른쪽에서 보이는 낮은 목조 창과 얕은 처마. 안쪽 구조는 추정이다.
static func veranda(hill: Node3D) -> void:
	const TIMBER := "45392e"
	const HEAD := 28.87
	const FACE := -1.57
	var center := 1.02
	hill.piece(point(center,-2.09,26.475),Vector3(4.56,.73,1.15),"ridge_stone",FRAME)
	hill.piece(point(center,-2.09,27.83),Vector3(4.41,2.08,1.01),"a19b84",FRAME)
	screen(hill,point(-1.18,-1.525,26.925),UPHILL,FRAME,11)
	screen(hill,point(-1.25,-1.46,26.925),-SIDE,Basis(-SIDE,Vector3.UP,-UPHILL),3)
	hill.piece(point(center,-2.07,HEAD),Vector3(4.86,.088,1.66),TIMBER,FRAME)
	var roof := Basis(UPHILL,-.18)*FRAME
	hill.piece(point(center,-2.09,HEAD+.205),Vector3(4.92,.095,1.76),"414440",roof)
	for i in 29:
		hill.piece(point(center-2.38+.17*i,-2.09,HEAD+.257),Vector3(.045,.035,1.77),"54564f",roof)
	for i in 7:
		var s := center-2.16+.72*i
		hill.piece(point(s,FACE,28.13),Vector3(.065,1.47,.085),TIMBER,FRAME)
		if i==6:
			break
		hill.piece(point(s+.36,FACE,28.12),Vector3(.68,1.4,.043),"505f5e" if i%3 else "66716c",FRAME)
		for j in range(1 if i%2 else 2):
			hill.piece(point(s+.36+.137*j,FACE+.029,28.12),Vector3(.021,1.4,.027),TIMBER,FRAME)
	hill.piece(point(-1.211,-2.08,28.12),Vector3(.033,1.4,1.01),"536260",FRAME)
	for i in 5:
		hill.piece(point(-1.23,-1.59-.247*i,28.12),Vector3(.056,1.45,.032),TIMBER,FRAME)
	for y: float in [27.44,27.98,28.47,28.79]:
		hill.piece(point(center,FACE+.039,y),Vector3(4.48,.048,.073),TIMBER,FRAME)
		hill.piece(point(-1.24,-2.057,y),Vector3(.061,.044,1.04),TIMBER,FRAME)
	var ivy := preload("res://world/nature/BankPlants.gd").new()
	hill.add_child(ivy)
	ivy.leaves.rng.seed = 148
	var facade := Basis(-UPHILL,Vector3.UP,SIDE)
	var end_wall := Basis(-SIDE,Vector3.UP,-UPHILL)
	for i in 15:
		var s := -1.32+.084*i
		ivy.tendril(ivy,point(s,-1.23,HEAD+.08),.83+.46*sin(i*.78)+.21*cos(i*1.27),i*.87,true,facade)
	for i in 9:
		ivy.tendril(ivy,point(-1.43,-1.33-.10*i,HEAD+.12),.52+.24*cos(i*1.09),i*1.35,true,end_wall)
	for i in 8:
		var root := point(-1.46+.085*i,-1.09+.16*sin(i),25.36+.08*i)
		hill.tile_beds.append(["fern" if i%2==0 else "shrub",root.x,root.y,root.z,.42+.12*cos(i),2.38*i])
	for i in 10:
		ivy.tendril(ivy,point(-1.81+i*.108,-.53,26.09),.31+.21*cos(i*.81),i*1.12,true,facade)
	ivy.finish_bank()
