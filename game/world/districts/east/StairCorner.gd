extends "res://world/districts/east/HighStreet.gd"
## 육교 계단 발치(N290 H000·H045). 지붕 기둥의 보행자 표지와 길 안내판, 세워 둔 자전거와 스쿠터, 벽보.
## 표지는 일반 보행 표지만 쓰고 안내판의 이름은 지어냈다.
const BLUE := "1f5aa8"
const SHEET := "e9e7df"
# HighStreet.gd의 계단 동쪽 기둥
const POST := Vector2(269.93,-77.60)
var feet := PackedVector3Array()

func build(world: Dictionary,_village: Node3D,height: Callable) -> void:
	load_type()
	post_signs(height)
	for house: Dictionary in world.houses:
		if house.id=="B2495":
			notices(house)
	bikes(height)

func post_signs(height: Callable) -> void:
	var y: float = height.call(POST)
	# 네거리에서 보이는 남서쪽을 향한다.
	var out := Vector3(-.42,0,.91).normalized()
	var x := Vector3.UP.cross(out)
	wall = Transform3D(Basis(x,Vector3.UP,out),Vector3(POST.x,y,POST.y))
	var tubes := {}
	var saved := wall
	# 둥근 보행자 전용 표지
	disc(Vector3(-.20,3.20,.13),.30,.02,"e8e9e6")
	disc(Vector3(-.20,3.20,.137),.275,.02,BLUE)
	walker(Vector3(-.28,3.20,.152),.30)
	walker(Vector3(-.10,3.16,.152),.22)
	# 네모난 횡단보도 표지
	b(-.16,2.16,.13,.60,.60,.02,"e8e9e6")
	b(-.16,2.16,.137,.56,.56,.02,BLUE)
	var tri := PrismMesh.new()
	tri.size = Vector3(.50,.46,.012)
	tri.material = part_material("e8e9e6")
	var node := MeshInstance3D.new()
	node.mesh = tri
	node.transform = saved*Transform3D(Basis.IDENTITY,Vector3(-.16,2.17,.150))
	add_child(node)
	for k in 4:
		b(-.28+k*.08,1.985,.158,.045,.05,.006,BLUE)
	walker(Vector3(-.16,2.17,.160),.23,BLUE)
	b(-.18,2.72,.12,.50,.11,.02,SHEET)
	# 길 안내판
	b(.30,3.98,.10,1.02,.50,.04,"5b4336")
	b(.30,3.98,.105,.96,.44,.04,SHEET)
	letter("山手小径",saved*Vector3(.30,4.06,.130),.17,"3d332c",atan2(out.x,out.z),45.)
	letter("この階段を上る",saved*Vector3(.30,3.87,.130),.095,"a3422f",atan2(out.x,out.z),30.)
	finish_tubes(tubes,12)
	close("StairSigns_")

# 계단 옆 비스듬한 벽에 붙인 벽보와 계량기 관
func notices(house: Dictionary) -> void:
	var w := face(house,1,3.35)
	for item: Array in [[.36,1.95,.26,.34,SHEET],[.70,1.98,.24,.32,"d9dfe2"],[.98,1.92,.22,.30,"efe6cf"],
			[.44,1.50,.30,.22,"e3e0d6"],[.84,1.46,.28,.38,SHEET],[1.12,1.44,.18,.24,"e6cfc6"]]:
		b(item[0],item[1],.075,item[2],item[3],.008,item[4])
		for k in 4:
			b(item[0],item[1]+item[3]*(.28-k*.17),.081,item[2]*(.70 if k else .50),.018,.004,"6d7072" if k else "35507a")
	b(1.20,2.28,.09,.32,.24,.05,"2d4d86")
	bar(Vector3(.10,.1,.085),Vector3(.101,3.0,.085),.04,"8b8f90")
	close("StairNotices_")

# 계단 앞에 세워 둔 자전거와 스쿠터(N290 H000·H315). +x가 앞이다.
# 원본의 빨간 자전거와 스쿠터는 계단 왼쪽 앞인데, 霧屋로 가는 길을 막아 셔터 앞으로 옮겼다.
func bikes(height: Callable) -> void:
	var gear := HareStreetProps.new()
	add_child(gear)
	for item: Array in [["bike_city",Vector2(268.62,-77.40),2.10,"4b4a45"],["bike_city",Vector2(269.28,-77.98),1.86,"2f3b38"],
			["bike_city",Vector2(263.60,-76.20),1.97,"b3323a"],["scooter",Vector2(264.32,-76.50),1.90,"3b3d40"]]:
		var flat: Vector2 = item[1]
		var y: float = level(flat,height,{})
		gear.put(item[0],Transform3D(Basis(Vector3.UP,item[2]),Vector3(flat.x,y,flat.y)),item[3])
		var ahead := Vector3(cos(item[2]),0,-sin(item[2]))
		for side: float in [-.45,.45]:
			feet.append(Vector3(flat.x,y,flat.y)+ahead*side)
	gear.finish()
	coffee_board(height)
	grate(height)

# 셔터집 모퉁이의 접이식 칠판. 글은 지어냈다.
func coffee_board(height: Callable) -> void:
	var foot := Vector3(264.50,level(Vector2(264.50,-77.95),height,{}),-77.95)
	var out := Vector3(.50,0,.87).normalized()
	wall = Transform3D(Basis(Vector3.UP.cross(out),Vector3.UP,out),foot)
	for side: float in [-1.,1.]:
		var turn := wall.basis*Basis(Vector3.RIGHT,-side*.16)
		for x: float in [-.24,.24]:
			piece(wall*Vector3(x,.47,side*.10),Vector3(.035,.96,.03),"5a3a2a",turn)
		for y: float in [.16,.92]:
			piece(wall*Vector3(0,y,side*(.175-y*.16)),Vector3(.48,.04,.03),"5a3a2a",turn)
		piece(wall*Vector3(0,.54,side*.092),Vector3(.45,.74,.018),"22292a",turn)
	close("StairBoard_")
	var saved := wall
	wall.basis = wall.basis*Basis(Vector3.RIGHT,-.16)
	wall.origin = saved*Vector3(0,.54,.104)
	paint("珈琲",0,.20,.004,.150,"ece7d6")
	paint("ほっとひと息\n奥の霧屋へどうぞ",0,-.03,.004,.050,"d9d3bd")
	paint("いらっしゃい",0,-.24,.004,.050,"d8b06a")
	wall = Transform3D.IDENTITY
	feet.append(foot)

# 계단 발치의 검은 쇠 덮개
func grate(height: Callable) -> void:
	var mid := Vector2(267.25,-78.15)
	var axis := Vector3(ALONG.x,0,ALONG.y).normalized()
	wall = Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),Vector3(mid.x,0,mid.y))
	var saved := wall
	for item: Array in [[0.,1.06,.72],[-1.35,1.55,.24],[1.10,1.05,.24]]:
		wall = saved
		var at := saved*Vector3(item[0],0,0)
		wall.origin = Vector3(at.x,level(Vector2(at.x,at.z),height,{})+.030,at.z)
		b(0,0,0,item[1],.008,item[2],"15171a")
		for i in roundi((item[1] as float)/.055):
			b(-item[1]*.5+.0275+i*.055,.006,0,.014,.008,item[2],"4a4e52")
		for i in roundi((item[2] as float)/.10)+1:
			b(0,.006,-item[2]*.5+i*.10,item[1],.008,.012,"4a4e52")
	close("StairGrate_")
	wall = Transform3D.IDENTITY
