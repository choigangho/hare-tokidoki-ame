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

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"cement":["503f30"],
	"plaster":["b9ab91"],
	"old_wood":["473a31","544337","514337","443931","4c4036","4b3b31","594639","453a33","493c31","645b4d"],
	"stone":["a39d8f","999889"],
	"painted":["9a9b8b","a46b5b","925f50","ba8270","9d7568","96533f","934d3c","80584e"],
	"glazed":["3d4f4a","334241"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	match tint:
		"paving": return paving
		"stone": return stone
		"rim": return edge
		"strip": return strip
	return super.part_material(tint)

func local_point(at: Vector2) -> Vector3:
	return (Vector3(at.x,BASE.y,at.y)-BASE)*basis

# N191의 안쪽 모서리는 두 단이 한 격자에 겹쳐 34cm가 된다. 낮은 쪽에 돌 두 장을 받친다.
const BEND := Rect2(77.5,-122.8,2.6,2.6)
const SLAB := Vector3(78.74,44.785,-121.78)
const ACROSS := Vector3(.83,0,.56)
const SIZE := Vector3(2.20,.51,.79)
const LOWER := Vector3(79.05,44.555,-121.06)
const LOWER_SIZE := Vector3(1.64,.42,.84)

func slab_frame(lower := false) -> Basis:
	var x := Vector3(.91,0,.41).normalized() if lower else ACROSS.normalized()
	return Basis(x,Vector3.UP,x.cross(Vector3.UP))

func floor_at(at: Vector2,ground: float) -> float:
	if BEND.has_point(at):
		var q := (Vector3(at.x,SLAB.y,at.y)-SLAB)*slab_frame()
		if absf(q.x)<=SIZE.x*.5 and absf(q.z)<=SIZE.z*.5:
			return maxf(ground,SLAB.y)
		q = (Vector3(at.x,LOWER.y,at.y)-LOWER)*slab_frame(true)
		if absf(q.x)<=LOWER_SIZE.x*.5 and absf(q.z)<=LOWER_SIZE.z*.5:
			return maxf(ground,LOWER.y)
		return ground
	var p := local_point(at)
	if p.z>.01 and absf(p.x-DOOR)<HALF:
		for i in STOPS.size():
			if p.z<STOPS[i]:
				if i==3 and p.x>DOOR+.198:
					return BASE.y+OUTER
				return BASE.y+float(HEIGHTS[i])
	return ground

# 골판 모서리와 계단 사이의 실제 통로를 남긴다. 좌표는 N191 사진에서 추정.
const TURN := Vector3(77.38,44.52,-121.53)
const END := Vector3(76.89,44.65,-121.91)
const RIM := Vector3(3.99,2.3,3.63)
const RUN := Vector3(-.30,0,.95)

var tin_edges := PackedVector2Array()

func blocked(at: Vector2) -> bool:
	if at.x<77.65 and at.y< -120.2:
		for i in range(1,tin_edges.size()):
			var nearest := Geometry2D.get_closest_point_to_segment(at,tin_edges[i-1],tin_edges[i])
			if at.distance_squared_to(nearest)<.22*.22:
				return true
	var p := local_point(at)
	var flat := Vector2(p.x,p.z)
	if (p.x>=6.82 and p.x<8.46 or p.x>9.87 and p.x<=11.87) and p.z>1.4 and p.z<wall_depth(p.x)+.24:
		return true
	if SIDE_GATE.grow(.13).has_point(flat) or RECESS.grow(.14).has_point(flat) or BOARDS.grow(.14).has_point(flat):
		return true
	if EAVE.grow(.18).has_point(flat) or EAVE_TREE.distance_squared_to(flat)<.27*.27:
		return true
	if p.x<.02 or p.x>11.88 or p.z<-.04:
		return false
	if absf(p.x-DOOR)<HALF:
		return p.z<.365
	if p.x>=1.12 and p.x<4.22 and p.z<1.35+.073*(p.x-1.14):
		return true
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
	landing_greenery(hill.tile_beds,beds)
	stepped_blocks()
	yard_eave(hill.tile_beds)
	passage(hill.tile_beds)
	descent_wall(hill.tile_beds)
	if DisplayServer.get_name()!="headless":
		bend_stones(hill.aggregate)
	finish_parts()

func tread(left: float,right: float,start: float,stop: float,h: float,nose: bool) -> void:
	var width := right-left
	var x := DOOR+(left+right)*.5
	piece(Vector3(x,h-.568,(start+stop)*.5),Vector3(width,1.136,stop-start+.002),"paving")
	if nose:
		piece(Vector3(x,h-.009,start+.067),Vector3(.106,.029,width-.113),"strip",Basis(Vector3.UP,PI*.5))

# N197. 목조집 쪽문의 양옆은 비우고 기존 계단식 화단에서 잎이 흘러내리도록 한다.
func landing_greenery(plants: Array,beds: Array) -> void:
	for i in range(1,beds.size()-1):
		var row: Array = beds[i]
		if i==5 or i==6:
			continue
		var root := Vector3((row[0]+row[1])*.5,row[2],row[3]-(.94 if i<4 else .62))
		var fork := root+Vector3(.11*sin(i),.39+.17*cos(i),.06)
		span(root,fork,.077,.066,"54483b")
		for j in 6:
			var tip := fork+Vector3(.37*cos(j*2.4),.18+.24*j,.28*sin(j*2.4))
			span(fork,tip,.026,.027,"514338")
			var p := transform*tip
			plants.append(["shrub",p.x,p.y,p.z,(.37 if i<4 else .54)+.14*sin(j+i),i+j*.74])
		for j in 4:
			var p := transform*(root+Vector3(.19*j-.31,.15*sin(i+j),.48))
			plants.append(["fern",p.x,p.y,p.z,.38+.08*sin(j),i+1.3*j])
	# 아래쪽 계단 너머에서 뻗은 나무 사이로 바다를 남긴다.
	var base := Vector3(10.96,-1.64,4.63)
	var trunk := base+Vector3(-.57,3.85,.45)
	span(base,trunk,.19,.16,"534739")
	for i in 9:
		var split := trunk+Vector3(1.26*cos(i*2.4),.39+.23*i,1.03*sin(i*2.4))
		span(trunk,split,.078,.069,"514338")
		for j in 5:
			var ray := Vector3(.84*cos(i+j*2.4),.19+.3*cos(j+i),.69*sin(i+j*2.4))
			var tip := split+ray
			span(split,tip-Vector3.UP*.17,.036,.032,"514338")
			var p := transform*tip
			plants.append(["shrub",p.x,p.y,p.z,.79+.21*sin(j+i),i*.91+j])
	# 난간 바깥 비탈에서 자라 계단 쪽으로 기운 잎과 잔가지.
	for j in range(3,14):
		var x := 6.31+j*.41
		var h := 2.19-.373*(x-5.24)+.12*sin(j*1.75)
		var root := Vector3(x,h-.92,3.81+.14*cos(j))
		var fork := Vector3(x+.14*sin(j),h+.32,3.72)
		span(root,fork,.061,.064,"584232")
		for k in 4:
			var tip := fork+Vector3(.34*cos(j+k*2.4),.22*k+.22*sin(j),.23*sin(k*2.4))
			span(fork,tip,.028,.027,"514338")
			var p := transform*tip
			plants.append(["shrub",p.x,p.y,p.z,.41+.115*sin(j*2.+k),k*.92+j])
		if j>=4:
			var runner := fork+Vector3(.06,.17,-.42)
			span(fork,runner,.019,.02,"514338")
			for k in 3+j%4:
				var down := runner+Vector3(.045*cos(k),-.128,.018*sin(k))
				span(runner,down,.014,.013,"544236")
				var leaf := transform*down
				plants.append(["shrub",leaf.x,leaf.y,leaf.z,.19+.045*sin(j+k),j+k*.83])
				runner = down
	# 윗길의 붉은 골판과 기단, 기단을 따라 꺾이는 빗물관.
	var rim := RIM
	var axis := RUN.normalized()
	var frame := Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	for j in 3:
		var mid := rim+axis*(.41+j*.82)+Vector3.UP*j*.21
		piece(mid-Vector3.UP*.61,Vector3(.84,2.54,.33),"stone",frame)
		piece(mid+Vector3.UP*1.14,Vector3(.83,1.04,.042),"80584e",frame)
		for k in 17:
			var rib := mid+axis*(k-8)*.048
			piece(rib+Vector3.UP*1.14,Vector3(.019,1.04,.063),"9d7568" if k%3 else "925f50",frame)
		piece(mid+Vector3.UP*1.67,Vector3(.84,.043,.075),"594542",frame)
		var root := mid+frame.z*.067-Vector3.UP*.48
		var fork := root+Vector3.UP*1.87+axis*.09+frame.z*.185
		span(root,fork,.068,.064,"594539")
		for k in 5:
			var branch := fork+axis*(.36*sin(k+j))+frame.z*.086+Vector3.UP*(.27+.25*k)
			span(fork,branch,.031,.031,"514338")
			var pos := transform*branch
			plants.append(["shrub",pos.x,pos.y,pos.z,.76+.16*sin(j-k),j*.92+k])
	tin_edges.clear()
	for point: Vector3 in [transform*(rim+axis*2.46),transform*rim,TURN,END]:
		tin_edges.append(Vector2(point.x,point.z))
	var corner := transform.affine_inverse()*TURN
	tin_return(rim,corner,1.67,2.11)
	tin_return(corner,transform.affine_inverse()*END,2.11,1.94)
	# 담 위로 넘어와 골을 타고 처지는 덩굴.
	var stem := corner+Vector3.UP*2.06
	span(stem+axis*.4-Vector3.UP*.68,stem,.033,.035,"514338")
	for j in 4:
		var tip := stem.lerp(rim+Vector3.UP*1.67,.035+.19*j)+Vector3.UP*.13
		span(stem,tip,.018,.017,"514338")
		for k in 5-j:
			var next := tip+Vector3(.034*cos(j+k),-.117,-.053*sin(j+k*.7))
			span(tip,next,.012,.013,"594539")
			var leaf := transform*next
			plants.append(["shrub",leaf.x,leaf.y,leaf.z,.19-.019*k,.9*k+j])
			tip = next
	var elbow := rim-frame.z*.242+axis*.098+Vector3.UP*.43
	var tubes := {}
	tube(tubes,elbow-Vector3.UP*.48,.065,.96,"888883")
	tube(tubes,elbow,.093,.126,"787c7a")
	tube(tubes,elbow+axis*.232,.061,.49,"959892",PI*.5,atan2(axis.z,-axis.x))
	finish_tubes(tubes)

# N191. 비탈 화단 앞에서 계단을 따라 한 칸씩 낮아지는 장식 블록담.
func stepped_blocks() -> void:
	var first := Vector3(1.14,0,1.19)
	var axis := Vector3(1,0,.073).normalized()
	var frame := Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	for j in 8:
		var top := 4.59-.185*j
		var mid := first+axis*(.191+.382*j)
		piece(mid+Vector3.UP*(top-.92),Vector3(.385,1.81,.113),"rim",frame)
		for k in 10:
			var center := mid+Vector3.UP*(top-.103-.185*k)
			if center.y<1.95:
				break
			piece(center+frame.z*.041,Vector3(.377,.180,.103),"a39d8f" if (j+k)%3 else "999889",frame)
			piece(center+frame.z*.098,Vector3(.317,.122,.018),"rim",frame)
			for side: float in [-1.,1.]:
				piece(center+frame.z*.11+axis*side*.164,Vector3(.011,.144,.015),"aaa591",frame)
				piece(center+frame.z*.11+Vector3.UP*side*.067,Vector3(.334,.010,.015),"aaa591",frame)
		piece(mid+frame.z*.019+Vector3.UP*top,Vector3(.40,.071,.258),"rim",frame)

# 굽이에서 안쪽으로 돌아가는 녹슨 골판. 경사를 따라 세로 골의 길이가 달라진다.
func tin_return(a: Vector3,b: Vector3,low: float,high: float) -> void:
	var run := (b-a)*Vector3(1,0,1)
	var axis := run.normalized()
	var frame := Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	var count := ceili(run.length()/.05)
	var width := run.length()/count
	for j in count:
		var t := (j+.5)/count
		var base := a.lerp(b,t)
		var h := lerpf(low,high,t)
		var center := base+Vector3.UP*(h+.13)*.5
		piece(center,Vector3(width+.001,h-.13,.033),"a46b5b" if j%7 else "925f50",frame)
		piece(center,Vector3(.016,h-.13,.061),"ba8270" if j%4 else "925f50",frame)
		if j%5==1:
			for y: float in [.31,1.06]:
				piece(base+Vector3.UP*y,Vector3(.018,.018,.077),"593f35",frame)
	span(a+Vector3.UP*.13,b+Vector3.UP*.13,.216,.12,"rim")
	piece((a+b)*.5-Vector3.UP*.76,Vector3(run.length()+.01,1.88,.21),"stone",frame)
	span(a+Vector3.UP*low,b+Vector3.UP*high,.078,.047,"514845")
	piece(b+Vector3.UP*high*.5,Vector3(.068,high,.068),"774536",frame)

# N191에서 내려다보는 붉은 골판 지붕과 N197의 검은 판벽.
# 사진 밖의 뒤쪽 깊이와 기둥 위치는 추정. 아래 마당으로 가는 통로는 열어 둔다.
const EAVE := Rect2(4.94,4.11,3.38,1.01)
const EAVE_TREE := Vector2(4.37,5.03)

func yard_eave(plants: Array) -> void:
	var mid := EAVE.get_center()
	var slope := Vector3(0,.46,1.29)
	var frame := Basis(Vector3.RIGHT,slope.normalized().cross(Vector3.RIGHT),slope.normalized())
	var center := Vector3(mid.x,3.53,mid.y)
	var lip := center-slope*.5
	var ridge := center+slope*.5
	piece(center,Vector3(3.72,.056,slope.length()),"934d3c",frame)
	for j in 57:
		var rib := center+Vector3((j-28.)*.065,.034,0)
		piece(rib,Vector3(.022,.024,slope.length()+.016),"b86951" if j%8 else "9c5742",frame)
	piece(lip-Vector3.UP*.056,Vector3(3.77,.116,.083),"4c4037")
	piece(ridge,Vector3(3.78,.138,.117),"76382f",frame)
	for side: float in [-1.,1.]:
		piece(center+Vector3(side*1.84,-.067,0),Vector3(.078,.148,slope.length()),"5e4335",frame)
		for z: float in [EAVE.position.y,EAVE.end.y]:
			var top := 3.27 if z==EAVE.position.y else 3.62
			piece(Vector3(mid.x+side*1.63,top*.5-.43,z),Vector3(.115,top+.86,.115),"493c31")
	for j in 31:
		piece(Vector3(mid.x+(j-15.)*.11,1.24,EAVE.position.y),Vector3(.109,4.09,.078),"473a31" if j%4 else "544337")
	for y: float in [1.63,3.08]:
		piece(Vector3(mid.x,y,EAVE.position.y-.05),Vector3(3.41,.079,.048),"372f29")

	piece(Vector3(mid.x,1.37,EAVE.end.y),Vector3(EAVE.size.x,4.56,.085),"473a31")
	for side: float in [-1.,1.]:
		for i in 13:
			var t := (i+.5)/13.
			var z := EAVE.position.y+t*EAVE.size.y
			var h := 3.27+t*.36
			piece(Vector3(mid.x+1.65*side,(h-.86)*.5,z),Vector3(.08,h+.86,.077),"514337")
	# 골판과 낮은 지붕 사이에 뿌리 내린 가지가 처마 끝으로 뻗는다.
	var foot := Vector3(EAVE_TREE.x,-.81,EAVE_TREE.y)
	var fork := foot+Vector3(-.13,4.52,-.07)
	span(foot,fork,.157,.164,"504234")
	for j in 8:
		var tip := fork+Vector3(.62*cos(j*2.4),.36+j*.22,.95*sin(j*2.4))
		span(fork,tip,.063,.052,"4c4033")
		for k in 4:
			var leaf := tip+Vector3(.57*cos(k*2.4+j),.19*k,.62*sin(k*2.4+j))
			span(tip,leaf,.028,.022,"514338")
			var pos := transform*leaf
			plants.append(["shrub",pos.x,pos.y,pos.z,.78+.17*sin(k+j),j+k*.84])

	for j in 8:
		var trail := lip+Vector3(.51+.156*j,-.062,-.046)
		for k in 2+j%4:
			var point := transform*trail
			plants.append(["shrub",point.x,point.y,point.z,.074+.023*cos(j+k),k+j*.82])
			var lower := trail+Vector3(.031*sin(k+j),-.083,.007)
			span(trail,lower,.009,.008,"49442b")
			trail = lower
	var bough := fork+Vector3(.89,.31,.32)
	span(fork,bough,.086,.061,"504234")
	for j in 6:
		var tip := bough+Vector3(.18*j-.33,.27+.28*sin(j*2.),.24*cos(j))
		span(bough,tip,.027,.029,"514338")
		var pos := transform*tip
		plants.append(["shrub",pos.x,pos.y,pos.z,.48+.07*j,j*1.64])

# N191에서 N185로 꺾이는 곳. 가려진 난간 안쪽 돌턱은 추정하며 서쪽 돌담길 입구를 비운다.
func bend_verge(hill: Node3D,rail: Array) -> void:
	var line := PackedVector3Array()
	for i in [0,1,3,4,5,6,7,8]:
		var r: Array = rail[i]
		var offset := Vector3(.12,0,.36) if i<4 else Vector3(.25,0,.21)
		line.append(Vector3(r[0],r[2],-r[1])+offset)
	hill.wall_boundary(line)
	for i in range(1,line.size()):
		var a := line[i-1]
		var b := line[i]
		var run := (b-a)*Vector3(1,0,1)
		var side := run.normalized().cross(Vector3.UP)
		var frame := Basis(run.normalized(),Vector3.UP,side)
		var top := a.lerp(b,.5)-side*.148+Vector3.UP*(.27+.09*sin(1.74*i))
		hill.piece(top-Vector3.UP*.52,Vector3(run.length()+.036,1.,.31),"ridge_stone",frame)
		hill.piece(top,Vector3(run.length()+.021,.064,.308),"665b49",frame)
		var root := top-side*.04
		var tip := root+Vector3(-.11,.21+.13*cos(i),.09)
		hill.span(root,tip,.048,.037,"514433")
		for j in 4:
			var leaf := tip+Vector3(.18*cos(j*2.4+i),.11*j,.16*sin(j*2.4+i))
			hill.span(tip,leaf,.021,.023,"584338")
			hill.tile_beds.append(["shrub",leaf.x,leaf.y,leaf.z,.31+.12*sin(i+j),i+j*.86])
		var fern := top+side*.14
		hill.tile_beds.append(["fern",fern.x,fern.y,fern.z,.36+.12*cos(i),i*.73])

# 두 디딤돌의 보행 높이는 고정하고 가장자리만 불규칙하게 깎는다.
func bend_stones(grain: Texture2D) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/PressSteps.gdshader")
	mat.set_shader_parameter("grain",grain)
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_material(mat)
	for lower: bool in [false,true]:
		var center := LOWER if lower else SLAB
		var size := LOWER_SIZE if lower else SIZE
		var axes := slab_frame(lower)
		var color := Color("abaea8" if lower else "a6aaa4").srgb_to_linear()
		var corners := [Vector3(1,0,1),Vector3(-1,0,1),Vector3(-1,0,-1),Vector3(1,0,-1)]
		var prev := PackedVector3Array()
		var light := [.27,.47,.68,.88,1.]
		for n in 81:
			var side := floori(n/20.)%4
			var f := (n%20)*.05
			var delta: Vector3 = corners[side].lerp(corners[(side+1)%4],f)*size*.5
			var chip := .009+.016*pow(sin(n*TAU*13./80.+int(lower)),4.)+.012*pow(1.-sin(f*PI),5.)
			var edge := center+axes*delta
			var inset := (center-edge).normalized()
			var band := PackedVector3Array([edge-Vector3.UP*size.y,edge-Vector3.UP*chip,
				edge+inset*chip-Vector3.UP*.004,edge+inset*.071,center])
			if n>0:
				for k in 4:
					var indices := [k,k+5,k+6] if k==3 else [k,k+5,k+6,k,k+6,k+1]
					for idx: int in indices:
						var q := prev[idx] if idx<5 else band[idx-5]
						var tint: Color = color*light[idx%5]
						tint.a = 1.
						mesh.set_color(tint)
						mesh.set_uv(Vector2(q.x,q.z-q.y))
						mesh.add_vertex(to_local(q))
			prev = band
	mesh.generate_normals()
	var stone_mesh := MeshInstance3D.new()
	stone_mesh.mesh = mesh.commit()
	add_child(stone_mesh)


# N197. 사진에 잡힌 유리블록과 낮은 판담. 가려진 안쪽 길이는 추정.
const SIDE_GATE := Rect2(4.15,1.56,.78,.15)
const RECESS := Rect2(4.91,1.25,1.91,.46)
const BOARDS := Rect2(4.59,3.09,2.42,1.04)

func passage(plants: Array) -> void:
	var x := RECESS.get_center().x
	# 윗길 블록담과 창 사이의 짧은 문과 문설주.
	for px: float in [4.2,4.865]:
		piece(Vector3(px,2.54,1.64),Vector3(.113,1.58,.154),"rim")
	for y: float in [2.19,2.77,3.07]:
		piece(Vector3(4.53,y,1.682),Vector3(.63,.041,.039),"655e50")
	for j in 10:
		piece(Vector3(4.28+j*.056,2.62,1.676),Vector3(.019,.87,.028),"8b806b")
	piece(Vector3(x,2.73,1.43),Vector3(RECESS.size.x,3.62,.39),"b9ab91")
	piece(Vector3(x,4.54,1.44),Vector3(2.02,.085,.6),"645b4d")
	piece(Vector3(x,3.12,1.633),Vector3(1.23,1.58,.046),"504f48")
	for col in 7:
		for row in 9:
			var cell := Vector3(x+(col-3)*.172,3.12+(row-4)*.172,1.658)
			piece(cell,Vector3(.168,.168,.054),"9a9b8b")
			piece(cell+Vector3.BACK*.024,Vector3(.142,.142,.031),"3d4f4a" if (row+2*col)%5 else "334241")
			piece(cell+Vector3(.009,.059,.041),Vector3(.123,.012,.006),"b6b9a6")
			if (row+col*3)%4!=0:
				var shine := Vector3(.032*sin(row+col),-.017,.041)
				piece(cell+shine,Vector3(.046,.064,.004),"627269" if row>3 else "53605b",Basis(Vector3.BACK,.19*sin(row+col)))
			piece(cell+Vector3(-.061,.004,.041),Vector3(.01,.124,.006),"848d81")
	piece(Vector3(x,2.31,1.66),Vector3(1.31,.074,.129),"rim")
	for j in 9:
		var base := Vector3(x-.81+.2*j,4.49,1.66)
		for k in 4+(j*5)%7:
			var pos := transform*(base+Vector3(.054*sin(j+k),-.102*k,.028))
			plants.append(["shrub",pos.x,pos.y,pos.z,.122+.026*cos(k),.74*j+k])
	var slope := Vector3(BOARDS.size.x,-.42,0)
	var cap := Vector3(BOARDS.get_center().x,3.13,3.139)
	span(cap-slope*.5,cap+slope*.5,.186,.092,"765448")
	for j in 22:
		var top := cap+slope*((j+.5)/22.-.5)
		piece(top-Vector3.UP*1.08,Vector3(.109,2.16,.086),"443931" if j%3 else "4c4036")
		piece(top-Vector3.UP*.074,Vector3(.109,.11,.152),"895947")
		if j%4==0:
			piece(top+Vector3(0,-1.09,.074),Vector3(.084,2.14,.086),"453a33")
	# 판담과 기존 지붕의 높이 차를 경사진 골판으로 잇는다.
	for j in 38:
		var start := cap+slope*((j+.5)/38.-.5)
		var stop := Vector3(start.x,3.292,4.085)
		var frame := Basis.looking_at(stop-start)
		piece((start+stop)*.5,Vector3(.067,.047,start.distance_to(stop)),"96533f",frame)
		span(start+Vector3.UP*.029,stop+Vector3.UP*.029,.018,.019,"be7459")
	for side: float in [-1.,1.]:
		var beam := cap+slope*.5*side
		var end := Vector3(beam.x,3.24,4.08)
		span(beam,end,.082,.099,"504235")
		for j in 9:
			var pt := beam.lerp(end,(j+.5)/9.)
			piece(pt-Vector3.UP*1.12,Vector3(.066,2.24,.106),"4b3b31" if j%3 else "594639")
	for j in 15:
		var at := cap+slope*(.46*sin(j*.31))
		var leaf := transform*(at+Vector3(0,-.077*cos(j),-.089))
		plants.append(["shrub",leaf.x,leaf.y,leaf.z,.115+.046*sin(j),j*.94])

# 판담 안으로 손잡이가 뚫고 나오지 않도록 양쪽 끝을 옆판에 붙인다.
func passage_rail(hill: Node3D,run: Array) -> void:
	var upper := run.slice(0,6)
	upper.append(rail_point(BOARDS.position.x,2.14,3.47))
	var lower := run.slice(12)
	lower.push_front(rail_point(BOARDS.end.x,1.43,3.2))
	hill.fence(upper)
	hill.fence(lower)


# N197 내리막. 쪽문을 남기고 계단을 따라 낮아지는 왼쪽 담을 잇는다.
func wall_depth(x: float) -> float:
	return 1.62+.074*(x-6.82)

func descent_wall(plants: Array) -> void:
	var axis := Vector3(1,0,.074).normalized()
	var frame := Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	for i in 9:
		var width := .41 if i<4 else .4
		var x := 6.82+width*(i+.5) if i<4 else 9.87+width*(i-3.5)
		var top := 3.02-.2*i if i<4 else 1.55-.20*(i-4)
		var cap := Vector3(x,top,wall_depth(x))
		piece(cap-Vector3.UP*1.14,Vector3(width+.002,2.27,.152),"stone",frame)
		for j in 10:
			var face := cap+frame.z*.066-Vector3.UP*(.124+.2*j)
			piece(face,Vector3(width-.004,.194,.08),"stone",frame)
		piece(cap,Vector3(width+.009,.072,.251),"rim",frame)
		var root := cap-frame.z*.28-Vector3.UP*1.27
		var fork := root+Vector3(.076*cos(i),1.36,.042)
		span(root,fork,.047,.055,"514338")
		for j in 5:
			var leaf := fork+Vector3(.23*cos(i+j*2.4),.16*j,.2*sin(j*2.4+i))
			span(fork,leaf,.022,.026,"514338")
			var pos := transform*leaf
			plants.append(["shrub",pos.x,pos.y,pos.z,.34+.09*sin(j+i),i+j*.73])
		if i in [0,2,4,7]:
			var trail := cap+Vector3(0,.028,.11)
			for k in 5+i%4:
				var next := cap+Vector3(.064*sin(i+k),-.088*k,.14)
				span(trail,next,.011,.014,"534834")
				trail = next
				var pos := transform*next
				plants.append(["shrub",pos.x,pos.y,pos.z,.136-.008*k,i+.91*k])

# N197의 긴 내리막은 기존 보행면과 단별 폭을 따라 닳은 회색 포장으로 덮는다.
func descent_finish(lips: Array,grain: Texture2D) -> void:
	if DisplayServer.get_name()=="headless":
		return
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/PressSteps.gdshader")
	material.set_shader_parameter("grain",grain)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	for i in range(1,16):
		var lip: Array = lips[i]
		var above: Array = lips[i-1]
		var y: float = lip[2]+.009
		var a := Vector3(lip[0],y,-lip[1])
		var b := Vector3(lip[3],y,-lip[4])
		var c := Vector3(above[3],y,-above[4])
		var d := Vector3(above[0],y,-above[1])
		var prev := PackedVector3Array()
		for j in 17:
			var t := j/16.
			var front := a.lerp(b,t)
			var back := d.lerp(c,t)
			var chip := .012+.011*sin(i+j*2.4)
			var band := PackedVector3Array([front-Vector3.UP*.017,front+front.direction_to(back)*chip,front.lerp(back,.09),back])
			if j>0:
				var wear := .62+.36*sin(t*PI)+.05*cos(j+i)
				for k in 3:
					for idx: int in [k,k+1,k+5,k,k+5,k+4]:
						var point := prev[idx] if idx<4 else band[idx-4]
						var tint := Color("aeb0a9").srgb_to_linear()*wear*float([.36,.73,1.,.77][idx%4])
						tint.a = 1.
						surface.set_color(tint)
						surface.set_uv(Vector2(point.x,point.z))
						surface.add_vertex(to_local(point))
			prev = band
	surface.generate_normals()
	var finish := MeshInstance3D.new()
	finish.mesh = surface.commit()
	add_child(finish)
