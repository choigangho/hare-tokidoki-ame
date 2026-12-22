extends "res://world/districts/east/HighStreet.gd"
## 육교 계단 발치(N290 H000·H045). 지붕 기둥의 보행자 표지와 길 안내판, 벽에 기댄 자전거, 벽보.
## 표지는 일반 보행 표지만 쓰고 안내판의 이름은 지어냈다.
const BLUE := "1f5aa8"
const SHEET := "e9e7df"
# HighStreet.gd의 계단 동쪽 기둥
const POST := Vector2(269.75,-76.75)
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

# 걷는 사람 그림. at은 몸 가운데, size는 키.
func walker(at: Vector3,size: float,tint:="f0f1ee") -> void:
	disc(at+Vector3(0,size*.42,0),size*.10,.006,tint)
	var hip := at-Vector3(0,size*.05,0)
	var neck := at+Vector3(0,size*.27,0)
	var w := size*.13
	b(at.x,at.y+size*.11,at.z,w*1.2,size*.34,.006,tint)
	for side: float in [-1.,1.]:
		bar(hip,hip+Vector3(side*size*.17,-size*.42,0),w*.75,tint)
		bar(neck,neck+Vector3(side*size*.20,-size*.24,0),w*.55,tint)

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

func bikes(height: Callable) -> void:
	for item: Array in [[Vector2(269.72,-77.43),-.415]]:
		var flat: Vector2 = item[0]
		var y: float = height.call(flat)
		if not is_finite(y):
			push_error("[town] 계단 발치 자전거 자리의 바닥 높이 없음 "+str(flat))
			continue
		var turn := Basis(Vector3.UP,item[1])*Basis(Vector3.RIGHT,.07)
		prop("bicycle",Vector3(flat.x,y,flat.y),1.,turn,bike_finish())
		feet.append(Vector3(flat.x,y,flat.y))
