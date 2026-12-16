extends "res://world/buildings/Shop.gd"
## B2430 선로 쪽 꽃집 뒤편. 시장 흙길 끝에서 창 아래 작업대와 양옆 골목이 보인다.
const WOOD := "966849"
const DARK := "55493d"
const TEAL := "39645f"
const ZINC := "9c9e93"
const CLAY := "aa6041"
const PAIL := "647e81"
var pipes := {}
var flowers := preload("res://world/districts/shopping/FlowerBuckets.gd").new()

func part_material(tint: String) -> Material:
	if timber and tint in [WOOD,DARK]:
		return joinery(tint)
	return super.part_material(tint)

func build(walker: HareWalk,wood: Texture2D) -> void:
	var along := Vector3(5.05,0,-.54).normalized()
	transform = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),Vector3(217.16,3.231,-38.69))
	timber = wood
	flowers.rng.seed = 243012
	porch(walker)
	# 처마 아래 양철 차양. 창 위 기존 벽등은 가리지 않는다.
	var slope := Basis(Vector3.RIGHT,.218)
	var roof := Vector3(2.59,2.733,.502)
	piece(roof,Vector3(3.68,.061,1.07),TEAL,slope)
	for i in 12:
		piece(roof+slope*Vector3((i-5.5)*.327,.04,0),Vector3(.024,.032,1.074),PAIL,slope)
	piece(roof+slope*Vector3(0,-.027,.529),Vector3(3.72,.116,.057),TEAL)
	for x: float in [1.03,4.12]:
		span(Vector3(x,2.795,.006),Vector3(x,2.58,.979),.062,.075,DARK)
		span(Vector3(x,2.19,.012),Vector3(x,2.619,.741),.056,.056,DARK)
	# 작업대 위의 반쯤 감아 둔 갈대발. 기존 벽등을 비켜 양쪽 고리에 건다.
	for x: float in [1.88,3.17]:
		piece(Vector3(x,2.522,.218),Vector3(.019,.386,.019),DARK)
		piece(Vector3(x,2.01,.234),Vector3(.013,.705,.011),DARK)
	for j in 23:
		piece(Vector3(2.52,2.328-j*.029,.213),Vector3(1.989,.024,.016),"b59460" if j%4 else WOOD)
	tube(pipes,Vector3(2.52,1.685,.217),.049,2.041,WOOD,PI/2)
	tube(pipes,Vector3(4.928,1.429,.077),.046,2.83,PAIL)
	tube(pipes,Vector3(4.928,2.951,.077),.064,.218,PAIL)
	for h: float in [.23,1.39,2.61]:
		tube(pipes,Vector3(4.928,h,.077),.056,.034,ZINC)
		piece(Vector3(4.928,h,.04),Vector3(.11,.034,.07),ZINC)
	# 창턱 높이 아래로 작업대와 접어 둔 빈 상자를 둔다.
	for x: float in [1.17,3.34]:
		for z: float in [.115,.58]:
			piece(Vector3(x,.368,z),Vector3(.067,.775,.067),DARK)
		for h: float in [.192,.69]:
			piece(Vector3(x,h,.347),Vector3(.071,.074,.52),WOOD)
	for j in 4:
		piece(Vector3(2.26,.771,.094+j*.166),Vector3(2.48,.057,.16),WOOD)
	for j in 3:
		piece(Vector3(2.26,.246,.188+j*.156),Vector3(2.34,.034,.151),DARK)
	for x: float in [1.65,2.49]:
		for i in 2:
			var p := Vector3(x,.359+i*.194,.364)
			piece(p,Vector3(.766,.188,.417),TEAL if i==0 else PAIL)
			piece(p+Vector3.UP*.083,Vector3(.78,.026,.439),ZINC)
			piece(p+Vector3(0,.023,.211),Vector3(.157,.044,.008),DARK)
	bucket(Vector3(1.32,.8,.34),.237,CLAY,"f5b866")
	bucket(Vector3(1.859,.8,.39),.185,PAIL,"f2e6cf")
	bucket(Vector3(3.92,.0,.37),.469,PAIL,"aa91c4")
	bucket(Vector3(4.38,.0,.552),.319,CLAY,"ed9985")
	for i in 3:
		var p := Vector3(3.135,.8+i*.089,.308)
		tube(pipes,p+Vector3.UP*.097,.118,.194,CLAY)
		tube(pipes,p+Vector3.UP*.196,.139,.036,CLAY)
		tube(pipes,p+Vector3.UP*.216,.116,.005,DARK)
	# 황동 수도꼭지와 감아 둔 호스
	tube(pipes,Vector3(.637,.442,.104),.026,1.01,ZINC)
	tube(pipes,Vector3(.637,.928,.203),.028,.229,"967947",0,PI/2)
	tube(pipes,Vector3(.637,.881,.315),.029,.122,"967947")
	piece(Vector3(.637,.995,.18),Vector3(.151,.024,.032),DARK)
	piece(Vector3(.637,.963,.18),Vector3(.021,.08,.021),ZINC)
	piece(Vector3(.713,.724,.143),Vector3(.075,.052,.29),ZINC)
	for coil in 4:
		var center := Vector3(.71,.504,.147+coil*.029)
		var last := center+Vector3.RIGHT*.24
		for i in range(1,25):
			var p := center+Vector3.RIGHT.rotated(Vector3.BACK,i*TAU/24.)*.24
			span(last,p,.028,.028,TEAL)
			last = p
	for j in 12:
		walker.pots.append(to_global(Vector3(.624+.353*j,0,.493 if j>1 else .218)))
	var display := MeshInstance3D.new()
	display.mesh = flowers.mesh_from_faces()
	add_child(display)
	finish_parts()
	finish_tubes(pipes)
	for child in get_children():
		if child is GeometryInstance3D:
			child.visibility_range_end = 46.

func bucket(at: Vector3,h: float,tint: String,hue: String) -> void:
	tube(pipes,at+Vector3.UP*h*.5,.145,h,tint)
	tube(pipes,at+Vector3.UP*(h-.023),.164,.051,tint)
	tube(pipes,at+Vector3.UP*h,.138,.009,DARK)
	flowers.bunch(at+Vector3.UP*h,.413,Color(hue),12)

func porch(walker: HareWalk) -> void:
	# 맞은편 B2431 미닫이의 방향을 따른다. 출입문과 우편함 사이를 비워 둔다.
	var axis := Vector3(1.41,0,5.26).normalized()
	var wall := global_transform.affine_inverse()*Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),Vector3(223.35,3.2,-36.05))
	piece(wall*Vector3(1.37,2.32,.402),Vector3(2.24,.075,.89),DARK,wall.basis*Basis(Vector3.RIGHT,.188))
	piece(wall*Vector3(1.37,2.358,.402),Vector3(2.29,.04,.923),PAIL,wall.basis*Basis(Vector3.RIGHT,.188))
	piece(wall*Vector3(1.37,2.219,.842),Vector3(2.29,.109,.049),WOOD,wall.basis)
	for x: float in [.43,2.285]:
		span(wall*Vector3(x,2.342,.01),wall*Vector3(x,2.188,.791),.047,.06,WOOD)
		span(wall*Vector3(x,1.886,.012),wall*Vector3(x,2.228,.612),.043,.054,WOOD)
	tube(pipes,wall*Vector3(.142,2.997,.114),.042,6.014,PAIL)
	for h: float in [.42,1.77,3.12,4.47]:
		piece(wall*Vector3(.142,h,.073),Vector3(.107,.047,.165),ZINC,wall.basis)
	var garden := preload("res://world/buildings/Border.gd").new()
	var pot := garden.build(true)
	for i in 3:
		var plant := MeshInstance3D.new()
		var factor := [.89,.66,.81][i] as float
		plant.mesh = pot
		plant.position = wall*Vector3(2.87+i*.413,.004,.258+.04*sin(i*2.))
		plant.rotation.y = 1.39*i
		plant.scale = Vector3.ONE*factor
		add_child(plant)
		walker.pots.append(to_global(plant.position))
