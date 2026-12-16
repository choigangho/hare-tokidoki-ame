extends RefCounted
## B2311 옆에서 B2297.1 아래까지. 수국 화단 사이 계단과 지장당 위 산책로는 연출이다.
const AREA := Rect2(33.8,-39.7,19.65,14.25)
const X := 51.51
const HALF := .77
const SIDE := X-HALF
const END := 34.04
const START := 25.86
const BASE := 2.82
const RISE := .185
const FLIGHTS := [[START,.28,8,0],[29.05,.27,24,8]]
const TOP := BASE+32*RISE
const TURN := 35.75
const DEPTH := 1.6
const BIAS := .123
const CAP := "938e80"
const WALL := "ridge_stone"
const PAVE := "west_landing"

# 위 골목의 남쪽 가장자리. 옹벽과 충돌선, 난간 모두 같은 기울기로 꺾는다.
static func lip(x: float) -> float:
	return TURN+maxf(0.,SIDE-x)*BIAS

static func floor_at(p: Vector2) -> float:
	var n := -p.y
	if p.x<END or p.x>X+HALF or n<START or n>lip(p.x)+DEPTH:
		return -INF
	if n>=lip(p.x):
		return TOP
	if p.x<SIDE:
		return -INF
	var count := 0
	for run: Array in FLIGHTS:
		if n>=run[0]:
			count = run[3]+mini(run[2],1+floori((n-run[0])/run[1]))
	return BASE+RISE*count

static func blocked(p: Vector2,height: float) -> bool:
	if -p.y<START-.13 or -p.y>TURN:
		return false
	# 아래 주택 통로에서 화단 뒤의 높은 계단으로 들어가지 않게 한다.
	if height<floor_at(p)-.31:
		return true
	return (p.x>49.94 and p.x<SIDE) or (p.x>X+HALF and p.x<53.37)

static func build(hill: HareHill) -> void:
	var flower := HareBorder.new().build(true,false)
	var green := HareBorder.new().build(false,false)
	for i in FLIGHTS.size():
		var run: Array = FLIGHTS[i]
		var start: float = run[0]
		var tread: float = run[1]
		var count: int = run[2]
		var stop: float = FLIGHTS[i+1][0] if i+1<FLIGHTS.size() else TURN
		for j in count:
			var n := start+j*tread
			var y: float = BASE+RISE*(run[3]+j+1)
			var depth := tread if j<count-1 else stop-n
			var front := Vector3(X,y,-n)
			hill.piece(front+Vector3(0,-.435,-depth*.5),Vector3(HALF*2,.87,depth),PAVE)
			hill.piece(front+Vector3(0,-.029,-.056),Vector3(1.51,.058,.119),"nosing")
			for k in 2:
				hill.piece(front+Vector3(0,.001,-.032-k*.026),Vector3(1.34,.003,.009),"6e6b63")
		for sign_x: float in [-1.,1.]:
			var offset := .376 if sign_x<0. else .46
			var x := X+sign_x*(HALF+offset)
			# 네 단마다 한 줄씩 올려 세운 화단. 위 골목으로 돌아서는 안쪽 모서리는 낮게 둔다.
			for j in range(0,count,4):
				var n := start+j*tread
				var end := n+4*tread if j+4<count else stop
				var top: float = BASE+RISE*(run[3]+j+3)+.126
				var at := Vector3(x,top,-(n+end)*.5)
				hill.piece(at-Vector3.UP*(top-2.31)*.5,Vector3(offset*2,top-2.31,end-n),WALL)
				hill.piece(at,Vector3(offset*2+.04,.083,end-n+.006),CAP)
				hill.piece(at+Vector3.UP*.046,Vector3(offset*2-.09,.022,end-n-.097),"594734")
				for k in 3:
					var shrub := MeshInstance3D.new()
					shrub.mesh = flower if (k+i+j+int(sign_x))%3!=0 else green
					shrub.position = at+Vector3(.122*sin(j+k*2.7),.053,(k-1)*(end-n)*.286)
					shrub.rotation.y = j*.41+k*2.38+sign_x
					shrub.scale = Vector3.ONE*(1.19+.24*cos(k*2.7+j))
					shrub.visibility_range_end = 53.
					hill.add_child(shrub)
	terrace(hill)
	rails(hill)
	upper_gardens(hill)

static func terrace(hill: HareHill) -> void:
	var corner := Vector3(X,TOP,-TURN-DEPTH*.5)
	hill.piece(corner-Vector3.UP*.89,Vector3(2*HALF,1.45,DEPTH),WALL)
	hill.piece(corner-Vector3.UP*.088,Vector3(2*HALF,.176,DEPTH),PAVE)
	# 평면에서만 비스듬한 판을 쓴다. 집과 가까운 북쪽은 창 앞과 실외기를 비워 둔다.
	var axes := Basis(Vector3(1,0,BIAS),Vector3.UP,Vector3.BACK)
	var length := SIDE-END
	var center := Vector3((END+SIDE)*.5,TOP,-lip((END+SIDE)*.5)-DEPTH*.5)
	hill.piece(center-Vector3.UP*1.842,Vector3(length,3.39,DEPTH),WALL,axes)
	for j in 17:
		var at := center+axes.x*(j-8)*length/17.
		hill.piece(at-Vector3.UP*.084,Vector3(length/17.-.008,.168,DEPTH),PAVE,axes)
	for sign_z: float in [-1.,1.]:
		hill.piece(center+Vector3(0,-.037,sign_z*.744),Vector3(length,.16,.118),CAP,axes)

static func rails(hill: HareHill) -> void:
	for sign_x: float in [-1.,1.]:
		var x := X+sign_x*HALF
		var line := []
		for run: Array in FLIGHTS:
			var count: int = run[2]
			for j in range(0,count,4):
				line.append([x,run[0]+(j+.5)*run[1],BASE+RISE*(run[3]+j+1)])
			line.append([x,run[0]+(count-.5)*run[1],BASE+RISE*(run[3]+count)])
		if sign_x<0.:
			line.append([x,TURN,TOP])
			for i in range(1,16):
				var px := lerpf(SIDE,END,i/15.)
				line.append([px,lip(px),TOP])
			line.append([END,lip(END)+DEPTH,TOP])
		else:
			line.append([x,TURN+.54,TOP])
			line.append([x,TURN+DEPTH,TOP])
			line.append([SIDE,TURN+DEPTH,TOP])
		hill.fence(line,true)

static func upper_gardens(hill: HareHill) -> void:
	# 서쪽 끝 난간 너머 목조집 사이에 있는 작은 빨래 마당. 바닥은 기존 집터 높이 그대로.
	var rack := preload("res://world/districts/hillside/RidgeLaundry.gd").new()
	hill.add_child(rack)
	rack.position = Vector3(30.29,8.386,-39.51)
	rack.rotation.y = .118
	var pipes := {}
	for x: float in [.13,2.81]:
		rack.piece(Vector3(x,.107,.525),Vector3(.215,.236,.524),CAP)
		rack.tube(pipes,Vector3(x,1.117,.525),.026,2.051,"85918e")
		rack.piece(Vector3(x,2.076,.525),Vector3(.079,.079,.126),"425b57")
	rack.tube(pipes,Vector3(1.47,2.094,.525),.019,3.08,"b8b9aa",PI*.5)
	rack.cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	rack.towel(.916,1.23,1.324,Color("f1e6cf"),Color("9d5348"))
	rack.towel(1.919,.548,.886,Color("719797"),Color("f6e7ca"))
	rack.towel(2.478,.376,.654,Color("c78c69"),Color("e9ddce"))
	rack.finish_cloth()
	rack.finish_parts()
	rack.finish_tubes(pipes)
	hill.tile_beds.append_array([
		["lemon",29.63,8.35,-38.69,.72,.71],["shrub",29.85,8.34,-39.75,.64,2.3],
		["ajisai",32.06,8.34,-37.86,.96,1.14],["ajisai",32.61,8.34,-37.91,1.12,2.73],
		["bloom",33.37,8.398,-39.59,.82,.4],["bloom",33.55,8.4,-39.14,.67,2.17],
		["kusu",55.31,12.32,-40.31,.91,.25],["kaki",54.13,11.96,-43.22,.72,1.2],
		["shrub",53.46,9.51,-38.17,1.04,.13],["shrub",54.16,10.45,-39.,.83,2.41],
		["ajisai",52.68,9.06,-37.98,1.22,.73],["ajisai",53.12,9.16,-37.7,1.06,.21],
		["sedge",52.35,8.64,-37.62,.9,1.15],["sedge",52.81,8.72,-37.44,.89,2.11],
		["shrub",55.39,10.17,-38.2,1.08,.66],["shrub",56.42,10.44,-38.72,1.34,.32],
		["meadow",52.26,9.51,-39.5,.97,.5],["meadow",52.65,9.82,-40.3,1.13,1.15]])
	# 바깥으로 걸어 둔 화분 받침. 굽이와 내려다보는 끝 두 칸은 비운다.
	var along := Vector3(1.,0,BIAS).normalized()
	var out := along.cross(Vector3.UP)
	var frame := Basis(along,Vector3.UP,out)
	for bay: int in [2,3,8,12]:
		var x := lerpf(SIDE,END,(bay+.5)/15.)
		var center := Vector3(x,TOP+.559,-lip(x))+out*.218
		hill.piece(center,Vector3(1.048,.215,.293),"975d48",frame)
		hill.piece(center+Vector3.UP*.086,Vector3(1.081,.058,.331),"b88768",frame)
		hill.piece(center+Vector3.UP*.114,Vector3(.99,.016,.261),"57412e",frame)
		for side: float in [-.403,.403]:
			var base := center+along*side-Vector3.UP*.123
			var hook := base-out*.215
			hill.span(hook-out*.046+Vector3.UP*.47,hook+out*.046+Vector3.UP*.47,.038,.022,"485854")
			hill.piece(hook+out*.041+Vector3.UP*.101,Vector3(.036,.754,.024),"485854",frame)
			hill.piece(hook-out*.04+Vector3.UP*.437,Vector3(.036,.083,.024),"485854",frame)
			hill.span(base-out*.221,base+out*.169,.036,.038,"485854")
			hill.span(base+out*.152,base-out*.224-Vector3.UP*.268,.025,.024,"485854")
		for j in 4:
			var p := center+along*(j-1.5)*.253
			hill.tile_beds.append(["ajisai" if (bay+j)%3==0 else "sedge",p.x,p.y+.112,p.z,.58+.19*cos(j*3.4),j*1.41])
