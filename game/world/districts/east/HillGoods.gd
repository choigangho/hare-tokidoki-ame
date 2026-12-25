extends Node3D
## 참배길 옆 화강암 계단 둘레(N110·N107·N103)의 소품. 자리는 사진 두 장을 견줘 쟀고(tools/photo/pose.py) 모양은 tools/mesh/street_hill.py가 만든다.
## 집의 자는 원점이 현관 문턱 높이, x가 남쪽, z가 길 쪽이다. 문패·팻말·게시판의 글은 지어냈다.
const HOUSE_AT := Vector3(285.14,19.17,-181.28)
const HOUSE_X := Vector3(.41472,0,.90995)
var level_of: Callable
var gear: HareStreetProps
var marks: HareMarks
var front: Node3D
var house: Transform3D
var feet: Array[Vector3] = []

func build(height: Callable) -> void:
	level_of = height
	front = get_parent().get_node("SchoolFront")
	house = facing(HOUSE_AT,HOUSE_X)
	gear = HareStreetProps.new()
	gear.name = "HillGear"
	add_child(gear)
	marks = HareMarks.new(110)
	marks.name = "HillMarks"
	marks.ground = height
	add_child(marks)
	brown_house()
	yard()
	trellis()
	steps()
	gear.finish()
	marks.finish()

# x 쪽을 주면 앞(+z)이 그 오른쪽을 보는 자리
static func facing(at: Vector3,along: Vector3) -> Transform3D:
	var x := Vector3(along.x,0,along.z).normalized()
	return Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),at)

func ground(at: Vector3,other: float) -> Vector3:
	var y: float = level_of.call(Vector2(at.x,at.z))
	return Vector3(at.x,y if is_finite(y) else other,at.z)

func hang(key: String,x: float,y: float,z: float,yaw := 0.,size := Vector3.ONE) -> void:
	gear.put(key,house*Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(size),Vector3(x,y,z)))

# 갈색 단층집 앞. 길에 놓인 것만 발밑 높이를 따른다.
func brown_house() -> void:
	hang("hill_kitchen_pipes",.45,-.08,1.10)
	hang("hill_corner_drain",.50,-.10,1.12)
	hang("hill_box_things",4.37,.65,.48)
	hang("hill_chair",5.12,.0,.62,.42)
	hang("hill_red_post",7.12,.72,.02)
	hang("hill_door_plates",6.96,1.26,.07)
	hang("hill_planters",7.92,.0,.20,.03)
	# 앞 모퉁이에서 처마 위로 비스듬히 나온 배기관. 관 끝은 N096 사진의 방향에 맞췄다.
	hang("hill_vent_stack",-.25,-.35,.75,-1.23,Vector3(.82,.80,1.))
	hang("lane_antenna",12.2,2.85,-.9,.6,Vector3.ONE*1.25)
	var bench := house*Vector3(7.74,0,1.95)
	var base := -INF
	for x: float in [7.1,8.4]:
		var foot := ground(house*Vector3(x,0,1.95),18.25)
		base = maxf(base,foot.y)
		feet.append(foot)
	bench.y = base
	feet.append(bench)
	gear.put("hill_bench",Transform3D(house.basis,bench))
	# 도랑 바닥과 축대 밑에서 자란 풀. 도랑이 길보다 20 cm 낮다.
	for x: float in [.5,.8,1.05,1.5,1.75,2.3,2.7,3.3,3.5,4.2,7.4,8.1,9.3,9.6,10.6]:
		var at := ground(house*Vector3(x,0,1.75),18.4)
		var spot := house*Vector3(x,0,1.43+.05*sin(x*11.))
		gear.put("gakko_wall_grass",Transform3D(house.basis.rotated(Vector3.UP,sin(x*5.)).scaled(Vector3.ONE*(.85+.3*sin(x*7.))),Vector3(spot.x,at.y-.17,spot.z)))
	marks.put("rust",house*Vector3(3.04,.50,1.106),house.basis.z,Vector2(.10,.8),.35)

# 담의 철망 줄에서 가장 가까운 자리. out만큼 길 쪽으로 나온다.
func on_wall(at: Vector3,out: float) -> Transform3D:
	var p := Vector2(at.x,-at.z)
	var best := INF
	var spot := Transform3D.IDENTITY
	var line: Array = front.WALL_LINE
	for k in range(15,line.size()-1):
		var a: Vector2 = line[k]
		var c: Vector2 = line[k+1]
		var q := Geometry2D.get_closest_point_to_segment(p,a,c)
		if p.distance_to(q)<best:
			best = p.distance_to(q)
			spot = facing(Vector3(q.x,at.y,-q.y),Vector3(c.x-a.x,0,a.y-c.y))
	spot.origin += spot.basis.z*out
	return spot

# 운동장 담: 쇠문, 팻말, 안내판, 걸쳐 둔 그물, 길가의 짧은 쇠통
func yard() -> void:
	var a: Vector2 = front.GATE[0]
	var c: Vector2 = front.GATE[1]
	var way := Vector3(c.x-a.x,0,a.y-c.y)
	var mid := ground(Vector3((a.x+c.x)*.5,0,-(a.y+c.y)*.5),18.6)
	var gate := facing(mid,way)
	gate.basis = gate.basis.scaled_local(Vector3((way.length()-.42)/.95,1.,1.))
	gear.put("hill_gate",gate)
	feet.append(mid)
	gear.put("hill_red_sign",on_wall(Vector3(281.08,19.68,-173.79),.045))
	gear.put("hill_info_board",on_wall(Vector3(280.355,19.55,-175.195),.045))
	gear.put("hill_green_net",on_wall(Vector3(280.66,19.10,-174.52),.19))
	var lid := ground(Vector3(281.04,0,-175.79),18.45)
	gear.put("hill_stub_lid",Transform3D(Basis.IDENTITY,lid))
	feet.append(lid)
	gear.put("hill_dry_bush",Transform3D(Basis(Vector3.UP,.8),Vector3(278.0,18.78+.45,-172.3)))
	for at: Vector3 in [Vector3(279.45,0,-181.31),Vector3(280.73,0,-181.97),Vector3(280.51,0,-180.75)]:
		var p := ground(at,18.6)
		gear.put("manhole_plain",Transform3D(Basis.from_scale(Vector3(.62,1.,.62)),p+Vector3.UP*.004))

# 하늘색 시렁과 등나무. 앞줄 양 끝 기둥은 낮은 담의 철망 끝과 붙어 있다.
func trellis() -> void:
	var from := Vector3(278.41,18.74,-178.53)
	var to := Vector3(277.02,18.74,-181.30)
	var at := facing((from+to)*.5,to-from)
	at.basis = at.basis.scaled_local(Vector3(from.distance_to(to)/3.8,1.06,1.))
	gear.put("hill_trellis",at)
	gear.put("hill_wisteria",at)

# 계단: 가운데 손잡이, 게시판, 비탈의 떨기나무
func steps() -> void:
	var tops: Array[Vector3] = []
	for item: Array in front.rail_line:
		tops.append(Vector3(item[0],item[2],-item[1]))
	for i in tops.size():
		if i%5==0 or i==tops.size()-1:
			gear.pipe([tops[i]-Vector3.UP*.06,tops[i]+Vector3.UP*.84],.021,"3d2a23",false,12)
			marks.put("rust",tops[i]+Vector3.UP*.006,Vector3.UP,Vector2(.16,.16),.5)
	gear.pipe([tops[0]+Vector3.UP*.84,tops[-1]+Vector3.UP*.84],.024,"47302a",false,12)
	var board := facing(ground(Vector3(282.665,0,-184.205),19.05),Vector3(1.27,0,-.39))
	gear.put("hill_board",board)
	feet.append(board.origin+board.basis.x*.66)
	feet.append(board.origin-board.basis.x*.66)
	# 게시판 뒤 돌축대를 덮은 덩굴(N103). 벽면은 (283.74, -183.94)와 (283.51, -184.47)를 지난다.
	var bank := Vector3(.394,0,.919)
	for item: Array in [["hill_wall_vine",-.50,21.62,1.,1.12],["hill_wall_vine_pink",-1.95,21.70,1.06,.95],["hill_wall_vine",-3.3,21.9,.95,1.]]:
		var vine := facing(Vector3(283.74,0,-183.94)+bank*float(item[1])+Vector3(-.919,0,.394)*.05,bank)
		vine.origin.y = item[2]
		vine.basis = vine.basis.scaled_local(Vector3(item[3],item[4],1.25))
		gear.put(item[0],vine)
	# 돌기둥 뒤 변압기 전봇대
	var pole := Transform3D(facing(Vector3.ZERO,Vector3(.95,0,.3)).basis.scaled_local(Vector3(.92,1.19,.92)),Vector3(275.75,18.4,-182.95))
	gear.put("pole",pole)
	gear.put("pole_trans",pole)
	gear.put("hill_red_bush",Transform3D(Basis(Vector3.UP,.4),ground(Vector3(275.4,0,-184.7),20.3)))
