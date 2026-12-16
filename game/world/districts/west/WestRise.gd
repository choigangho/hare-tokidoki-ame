extends "res://world/buildings/Structure.gd"
## LN061. 지도 거리는 위에서 아래로 잰다. 서쪽 차도부터 보행 격자 바깥으로 나간다.
const AREA := Rect2(-36,-81,28,63)
const CAP := "9c9688"
const TOP := Vector3(-10.6,14.732,-77.92)
const FORWARD := Vector3(.46,0,-.8879)
const RIGHT := Vector3(.8879,0,.46)
const FRAME := Basis(RIGHT,Vector3.UP,-FORWARD)
const APPROACH := [
	Vector3(-22.88,2.72,-28.99),Vector3(-24.77,2.71,-29.86),Vector3(-26.66,2.69,-30.72),
	Vector3(-28.55,2.692,-31.59),Vector3(-30.43,2.697,-32.51),Vector3(-31.72,2.699,-33.38),
	Vector3(-32.59,2.701,-34.54),Vector3(-32.98,2.708,-35.81),Vector3(-32.93,2.717,-37.16)]
var line := PackedVector3Array()
var distance := PackedFloat32Array()
var runs: Array = []
var cement: Texture2D
var masonry: Material

func part_material(tint: String) -> Material:
	if tint=="stone":
		return masonry
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==CAP and cement:
		mat.albedo_texture = cement
		mat.albedo_color *= Color(1.35,1.35,1.35)
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
	return mat

func build(lanes: Array,hill: Node3D,texture: Texture2D,rock: Material) -> void:
	cement = texture
	masonry = rock
	for lane: Dictionary in lanes:
		if lane.id!="LN061":
			continue
		for p: Array in lane.pts:
			var point := Vector3(p[0],p[2],-float(p[1]))
			var length := 0.
			if not line.is_empty():
				var offset := point-line[-1]
				length = distance[-1]+Vector2(offset.x,offset.z).length()
			distance.append(length)
			line.append(point)
		for section: Dictionary in lane.segs:
			if section.has("edges_t"):
				runs.append(section)
		break
	if line.is_empty():
		push_error("[town] 서쪽 50단 골목 중심선이 없음")
		return
	approach()
	landing()
	neighbors(hill)
	verges(hill)
	wayside(hill)
	for interval: Vector3 in [Vector3(39.45,24.54,.807),Vector3(17.02,11.96,-.796),Vector3(5.05,2.69,.63),Vector3(1.47,-.49,.633)]:
		var rail := []
		var count := ceili((interval.x-interval.y)/.42)
		for j in count+1:
			var t := lerpf(interval.x,interval.y,float(j)/count)
			var p := at_distance(t)
			var side := (at_distance(t-.29)-at_distance(t+.29)).cross(Vector3.UP).normalized()
			p += side*interval.z
			rail.append([p.x,-p.z,p.y])
		hill.fence(rail,false,false,false,false,true)
	finish_parts()

func at_distance(t: float) -> Vector3:
	if t<=4.96:
		var drop := .92*clampf((t-.25)/1.25,0.,1.)+1.84*clampf((t-2.71)/2.25,0.,1.)
		return TOP-FORWARD*t-Vector3.UP*drop
	var i := clampi(distance.bsearch(t),1,line.size()-1)
	return line[i-1].lerp(line[i],inverse_lerp(distance[i-1],distance[i],t))

func level(t: float,base: float) -> float:
	if t<=4.96:
		for i in 15:
			if t<lip(i):
				return TOP.y-.184*i
		return TOP.y-2.76
	for run: Dictionary in runs:
		if t>=run.t[0] and t<=run.t[1]:
			var i := maxi(0,run.edges_t.bsearch(t)-1)
			return lerpf(run.z[0],run.z[1],float(i)/run.steps)
	return base

func floor_at(p: Vector2,ground: float) -> float:
	if p.y< -73.1:
		var d := FRAME.transposed()*(Vector3(p.x,TOP.y,p.y)-TOP)
		if d.z< -.48 and absf(d.x)<1.25:
			return -INF
		if d.z>=-.48 and d.z<=4.96 and d.x> -.505 and d.x<(.706 if d.z<.45 else .505):
			return level(d.z,TOP.y)
	var best := INF
	var h := ground
	if p.y> -38.:
		for i in range(1,APPROACH.size()):
			var a: Vector3 = APPROACH[i-1]
			var b: Vector3 = APPROACH[i]
			var v := Vector2(b.x-a.x,b.z-a.z)
			var t := clampf((p-Vector2(a.x,a.z)).dot(v)/v.length_squared(),0.,1.)
			var foot := a.lerp(b,t)
			var gap := p.distance_to(Vector2(foot.x,foot.z))
			if gap<best and gap<approach_width(i-1+t)-.18:
				h = foot.y
				best = gap
	if p.y> -36.3 or p.y< -74.71:
		return h
	for i in range(1,line.size()-1):
		var a := line[i-1]
		var b := line[i]
		if p.y<a.z-.72 or p.y>b.z+.72:
			continue
		var v := Vector2(b.x-a.x,b.z-a.z)
		var t := clampf((p-Vector2(a.x,a.z)).dot(v)/v.length_squared(),0.,1.)
		var foot := a.lerp(b,t)
		var gap := p.distance_to(Vector2(foot.x,foot.z))
		if gap<best and gap<(.484 if i<26 else .62):
			best = gap
			h = level(lerpf(distance[i-1],distance[i],t),foot.y)
	return h

func approach_width(i: float) -> float:
	return lerpf(1.76,.83,smoothstep(3.,8.,i))

func approach() -> void:
	var slab := SurfaceTool.new()
	slab.begin(Mesh.PRIMITIVE_TRIANGLES)
	slab.set_material(part_material(CAP))
	var old := PackedVector3Array()
	for i in range(2,APPROACH.size()):
		var p: Vector3 = APPROACH[i]
		var u: Vector3 = (p-APPROACH[i-1]).cross(Vector3.UP).normalized()
		var v: Vector3 = (APPROACH[i+1]-p).cross(Vector3.UP).normalized() if i+1<APPROACH.size() else u
		var side := (u+v)/(1.+u.dot(v))*approach_width(i)
		var edge := PackedVector3Array([p-side,p+side])
		if not old.is_empty():
			slab.set_normal(Vector3.UP)
			for q: Vector3 in [old[0],edge[0],old[1],old[1],edge[0],edge[1]]:
				slab.add_vertex(q)
			for j in 2:
				span(old[j]-Vector3.UP*.214,edge[j]-Vector3.UP*.214,.134,.475,CAP)
		old = edge
	var deck := MeshInstance3D.new()
	deck.mesh = slab.commit()
	add_child(deck)

# 횡방향 문계단 두 곳 사이에 평평한 참을 둔다. 각 단의 앞선이 보행 높이의 경계다.
func lip(i: int) -> float:
	return .5+.25*i if i<5 else 2.71+.25*(i-5)

func landing() -> void:
	for i in 15:
		var front := lip(i)
		var rear := lip(i-1) if i>0 else .25
		var p := TOP-FORWARD*front-Vector3.UP*(.184*i)
		var depth := front-rear
		piece(p+FORWARD*(depth*.5)-Vector3.UP*.462,Vector3(1.369,.924,depth+.001),CAP,FRAME)
		for k in 2:
			piece(p+FORWARD*(.032+.019*k),Vector3(1.18,.003,.007),"655f56",FRAME)
	piece(TOP+FORWARD*.406-Vector3.UP*.55,Vector3(1.937,1.1,1.40),CAP,FRAME)
	piece(TOP+FORWARD*1.189+RIGHT*.22-Vector3.UP*.39,Vector3(2.26,2.36,.34),"stone",FRAME)
	piece(TOP+FORWARD*1.189+RIGHT*.22+Vector3.UP*.806,Vector3(2.33,.083,.397),CAP,FRAME)
	# 맞은편 집은 사유지다. 문계단은 공용 참 높이에서 끝낸다.
	var link := TOP-FORWARD*2.08-Vector3.UP*.92
	piece(link-RIGHT*.748-Vector3.UP*.292,Vector3(.304,.584,1.195),CAP,FRAME)
	piece(link+RIGHT*.934-Vector3.UP*.324,Vector3(.534,.647,1.086),CAP,FRAME)
	for side: float in [-1.,1.]:
		var gate := link+RIGHT*(.82*side)
		for z: float in [-.469,.469]:
			piece(gate+Vector3.UP*.36+FORWARD*z,Vector3(.063,1.02,.063),"614838",FRAME)
		for h: float in [.187,.77]:
			piece(gate+Vector3.UP*h,Vector3(.049,.066,.934),"704f3e",FRAME)
		for j in 9:
			piece(gate+Vector3.UP*.477+FORWARD*(j-4)*.098,Vector3(.038,.626,.05),"805e48",FRAME)

# B1509·B1507은 공원에서 오르는 차도 쪽, 긴 B1502는 높이를 달리한 두 채로 구성한다.
const HOUSES := [
	[-27.67,23.78,2.878,2.698,5.42,6.79,5.22,"b8a38b",1],
	[-32.7,26.02,2.86,2.706,3.63,6.95,3.14,"83634e",0],
	[-28.45,38.48,3.21,-2.069,5.48,3.02,3.29,"ab9c84",0],
	[-25.28,44.32,4.79,-2.069,6.02,3.39,5.24,"c5beb0",2]]
var plots: Array[Transform3D] = []

func in_house(p: Vector2) -> bool:
	for i in plots.size():
		var local := plots[i]*Vector3(p.x,0,p.y)
		if absf(local.x)<HOUSES[i][4]*.5+.23 and local.z> -HOUSES[i][5]*.5-.23 and local.z<HOUSES[i][5]*.5+.82:
			return true
	return false

func neighbors(hill: Node3D) -> void:
	var row := preload("res://world/districts/east/EastBank.gd").new()
	add_child(row)
	row.plaster = cement
	for h: Array in HOUSES:
		row.home(h[0],h[1],h[2],h[3],h[4],h[5],h[6],h[7],h[8])
		var pose := Transform3D(Basis(Vector3.UP,h[3]),Vector3(h[0],0,-h[1]))
		plots.append(pose.inverse())
		var front := pose*Vector3(0,h[2],h[5]*.5)
		piece(front+pose.basis.z*.31-Vector3.UP*.92,Vector3(h[4]+.07,1.864,.724),"stone",pose.basis)
		piece(front+pose.basis.z*.31+Vector3.UP*.033,Vector3(h[4]+.092,.086,.794),CAP,pose.basis)
		for k: float in [-.32,-.24,.34]:
			var pot := front+pose.basis*Vector3(h[4]*k,.085,.414)
			hill.tile_beds.append(["bloom",pot.x,pot.y,pot.z,.77+.19*sin(pot.x),pot.x])
	row.finish_parts()
	row.finish_tubes(row.pipes)

func verges(hill: Node3D) -> void:
	# B1655의 셔터 밑 받침과 남쪽 마당의 석축을 같은 모서리에서 잇는다.
	var corner := Vector3(-18.82,9.85,-58.76)
	var along := Vector3(.49,0,-.872)
	var face := along.cross(Vector3.DOWN)
	var frame := Basis(-along,Vector3.UP,face)
	piece(corner+frame*Vector3(-1.834,-1.267,.195),Vector3(4.68,2.501,1.117),"stone",frame)
	piece(corner+frame*Vector3(-1.834,-.048,.485),Vector3(4.71,.128,.61),CAP,frame)
	var end := corner+frame*Vector3(.432,-1.029,-.326)
	piece(end,Vector3(.37,2.03,2.175),"stone",frame)
	piece(end+Vector3.UP*.98,Vector3(.409,.113,2.26),CAP,frame)
	for j in 3:
		var p := corner+frame*Vector3(.462,.017,.47-.373*j)
		hill.tile_beds.append(["bloom",p.x,p.y,p.z,.75 if j==1 else .96,j*2.4])
	# 18단 왼편에서 계단 경사를 따르는 돌담. 낮은 부분은 풀 사이로 갓돌만 내민다.
	var prior := Vector3.ZERO
	for i in 32:
		var t := 40.5-i*.442
		var p := at_distance(t)
		var side := (at_distance(t+.25)-at_distance(t-.25)).cross(Vector3.UP).normalized()
		p += side*1.126+Vector3.UP*(.35+.62*(1.-smoothstep(31.,37.,t)))
		if i>0:
			var axis := p-prior
			var horizontal := Vector3(axis.x,0,axis.z)
			var axes := Basis(axis/horizontal.length(),Vector3.UP,horizontal.cross(Vector3.UP).normalized())
			piece((prior+p)*.5-Vector3.UP*.991,Vector3(horizontal.length()+.004,1.98,.297),"stone",axes)
			piece((prior+p)*.5+Vector3.UP*.021,Vector3(horizontal.length()+.005,.083,.335),CAP,axes)
		prior = p
		var bed := p+side*.21-Vector3.UP*.091
		piece(bed-Vector3.UP*.618,Vector3(.58,1.12,.57),"65543d")
		hill.tile_beds.append(["ajisai" if i%9 in [2,3,4] else "sedge",bed.x,bed.y-.094,bed.z,.85+.21*sin(i*1.51),i*1.73])
	# 아래 굽이의 계단참을 향하는 여름 꽃과 흙 가장자리.
	for p: Vector3 in [Vector3(-34.19,2.64,-36.31),Vector3(-34.04,2.64,-35.61),
			Vector3(-33.82,2.62,-34.95),Vector3(-33.5,2.62,-34.34),
			Vector3(-31.38,2.73,-36.2),Vector3(-30.97,2.74,-35.6),
			Vector3(-30.64,2.73,-35.11),Vector3(-30.14,2.72,-34.88),
			Vector3(-29.64,2.73,-34.73),Vector3(-29.32,2.74,-34.79)]:
		hill.tile_beds.append(["ajisai",p.x,p.y,p.z,1.+sin(3.*p.x)*.237,p.z*3.9])

func wayside(hill: Node3D) -> void:
	# 골목 맨 위의 작은 나무 사당. 두 이웃집 사이의 잘린 흙면을 등진다.
	var base := TOP+FORWARD*1.072+Vector3.UP*1.069+RIGHT*.397
	piece(base-Vector3.UP*.54,Vector3(1.52,1.04,.74),"stone",FRAME)
	piece(base-Vector3.UP*.043,Vector3(1.58,.086,.786),CAP,FRAME)
	piece(TOP+FRAME*Vector3(-.55,.524,-.85),Vector3(.642,2.11,.64),"stone",FRAME)
	piece(TOP+FRAME*Vector3(-.55,1.59,-.85),Vector3(.69,.067,.676),CAP,FRAME)
	var wood := "855134"
	var rail := "583826"
	var roof := "3a504f"
	piece(TOP+FRAME*Vector3(-1.18,-.26,-.39),Vector3(.875,3.42,2.26),"stone",FRAME)
	piece(TOP+FRAME*Vector3(.989,-.244,-.135),Vector3(.205,1.662,2.015),"stone",FRAME)
	piece(TOP+FRAME*Vector3(.991,.594,-.135),Vector3(.245,.078,2.06),CAP,FRAME)
	piece(base+FORWARD*.24,Vector3(1.395,.127,.91),rail,FRAME)
	piece(base+FORWARD*.24+Vector3.UP*.514,Vector3(1.096,.952,.591),wood,FRAME)
	for side: float in [-1.,1.]:
		var front := base+RIGHT*(side*.231)-FORWARD*.078
		piece(front+Vector3.UP*.54,Vector3(.438,.742,.071),rail,FRAME)
		for j in 6:
			piece(front+RIGHT*((j-2.5)*.068)+Vector3.UP*.59-FORWARD*.048,Vector3(.023,.563,.031),wood,FRAME)
		for h: float in [.25,.683,.873]:
			piece(front+Vector3.UP*h-FORWARD*.059,Vector3(.44,.036,.044),wood,FRAME)
		piece(base+RIGHT*(side*.535)+Vector3.UP*.554-FORWARD*.135,Vector3(.087,1.041,.087),wood,FRAME)
		var axes := FRAME*Basis(Vector3.BACK,-side*.391)
		var eave := base+RIGHT*(side*.38)+Vector3.UP*1.174+FORWARD*.177
		piece(eave,Vector3(.852,.086,1.081),roof,axes)
		piece(eave-Vector3.UP*.069,Vector3(.796,.066,1.026),rail,axes)
		for j in 5:
			piece(base+RIGHT*(side*(j+.48)*.091)+Vector3.UP*(1.13-.035*j)+FORWARD*.264,Vector3(.096,.259-.032*j,.59),wood,FRAME)
		if side<0:
			continue
		var pot := base+RIGHT*.871-Vector3.UP*.221
		hill.tile_beds.append(["bloom",pot.x,pot.y,pot.z,.84,2.2*side])
	piece(base+Vector3.UP*1.358+FORWARD*.178,Vector3(.123,.096,1.113),roof,FRAME)
	piece(base+Vector3.UP*.973-FORWARD*.15,Vector3(1.255,.089,.157),wood,FRAME)
	var cord := base+Vector3.UP*.81-FORWARD*.256
	var tubes := {}
	tube(tubes,cord,.066,.119,"ab8141")
	tube(tubes,cord-Vector3.UP*.067,.079,.026,"bd995d")
	tube(tubes,cord-Vector3.UP*.333,.017,.49,"d6b483")
	for i in range(6):
		tube(tubes,cord-Vector3.UP*(.12+i*.077),.018,.042,"a83e2c")
	tube(tubes,cord-Vector3.UP*.62,.037,.117,"a83e2c")
	finish_tubes(tubes)
