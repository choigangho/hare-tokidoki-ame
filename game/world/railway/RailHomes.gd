extends "res://world/districts/hillside/RidgeLaundry.gd"
## 선로에서 세 번째 층계참까지. RailLanding의 계단 좌표를 쓴다.
var blocks: Material

func part_material(tint: String) -> Material:
	return blocks if tint=="blocks" else super.part_material(tint)

func dress(wall: Material,grain: Texture2D) -> Array:
	blocks = wall
	concrete = grain
	# 서쪽 목조 주택의 집터가 계단 쪽으로 9도 돌아선다. 화단 바깥을 따라 두 번 물린다.
	west(1.62,5.09,-1.51)
	west(5.09,6.77,-1.44)
	west(6.77,8.42,-1.224)
	# 창 아래 옹벽의 물빠짐 구멍.
	for t: float in [2.18,3.75,4.67]:
		tube(pipes,Vector3(-1.501,8.06,-t),.045,.046,STONE,PI/2)
		tube(pipes,Vector3(-1.477,8.06,-t),.032,.008,DARK,PI/2)
	# 동쪽 아래 실외기 받침과 집 사이의 경사면을 받친다.
	piece(Vector3(2.5,7.681,-3.217),Vector3(1.89,.075,3.649),STONE)
	piece(Vector3(1.913,7.637,-5.826),Vector3(.874,.64,1.585),"blocks")
	piece(Vector3(1.913,7.964,-5.826),Vector3(.91,.092,1.592),STONE)
	var plants: Array = []
	# 기존 화단이 끝나는 곳부터 문 앞 석축까지 세 단으로 잇는다.
	for j in 3:
		var t := 7.12+j*.99
		var h := 8.372+j*.275
		piece(Vector3(1.606,h-.72,-t),Vector3(1.548,1.403,.99),"blocks")
		piece(Vector3(1.557,h,-t),Vector3(1.333,.072,.951),"514334")
		piece(Vector3(.878,h,-t),Vector3(.134,.158,.984),STONE)
		piece(Vector3(1.61,h,-t+.454),Vector3(1.54,.145,.088),STONE)
		for i in 6:
			var at := to_global(Vector3(1.129+.36*(i%3),h+.021,-t+.158-.35*floorf(i/3.)))
			plants.append(["ajisai" if i==1+j else "sedge",at.x,at.y,at.z,.66+.047*i,i*1.87+j])
	drainage()
	finish_parts()
	finish_tubes(pipes)
	window_rack()
	west_window()
	for part: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		part.visibility_range_end = 78.
		part.visibility_range_end_margin = 6.
	return plants

func drainage() -> void:
	# 기초가 뒤로 빠지는 꺾임부터 실외기 받침 끝까지. 문턱과 배수로는 같은 높이.
	piece(Vector3(1.485,10.432,-15.183),Vector3(1.478,.226,3.994),STONE)
	# 난간 아래의 폭을 남겨 두고 물받이를 세 장으로 나눈다.
	for i in 3:
		var t := 13.991+i*1.227
		piece(Vector3(1.163,10.549,-t),Vector3(.248,.025,1.218),DARK)
		for side: float in [-.12,.12]:
			piece(Vector3(1.163+side,10.559,-t),Vector3(.019,.029,1.218),ZINC)
		for j in 22:
			piece(Vector3(1.163,10.567,-t+(j-10.5)*.055),Vector3(.238,.015,.021),ZINC)
	# 굽어 들어가는 벽 하단과 실외기 바닥 뒤의 옹벽.
	span(Vector3(1.51,10.726,-13.258),Vector3(1.919,10.726,-13.354),.119,.433,STONE)
	span(Vector3(1.919,10.726,-13.326),Vector3(1.819,10.726,-15.686),.119,.433,STONE)
	piece(Vector3(1.31,11.057,-17.683),Vector3(1.129,1.27,1.18),"blocks")
	piece(Vector3(1.31,11.71,-17.683),Vector3(1.147,.094,1.195),STONE)
	# 난간이 끝나는 윗길의 좁은 틈은 현관참 앞까지만 메운다.
	piece(Vector3(1.185,11.694,-18.766),Vector3(.904,2.08,.994),"blocks")
	piece(Vector3(1.185,12.753,-18.766),Vector3(.904,.104,.994),STONE)
	# 집 쪽으로 난간을 꺾어 한 층 아래 실외기 쪽으로 열린 모서리를 막는다.
	var iron := "254a46"
	for h: float in [13.237,13.687]:
		piece(Vector3(1.101,h,-18.518),Vector3(.914,.048,.048),iron)
	piece(Vector3(1.454,13.25,-18.518),Vector3(.052,.911,.052),iron)
	piece(Vector3(1.454,12.837,-18.518),Vector3(.114,.076,.114),DARK)
	# 실외기 응축수 호스가 받침 앞을 돌아 배수로 위에 끝난다.
	tube(pipes,Vector3(1.392,10.805,-16.048),.021,.397,ZINC)
	span(Vector3(1.392,10.996,-16.048),Vector3(1.553,11.043,-16.048),.042,.042,ZINC)
	span(Vector3(1.392,10.614,-16.048),Vector3(1.223,10.599,-16.048),.042,.042,ZINC)

func west(a: float,b: float,x: float) -> void:
	piece(Vector3(x-.56,7.131,-(a+b)*.5),Vector3(1.12,3.057,b-a),"blocks")
	var n := ceili((b-a)/.9)
	var depth := (b-a)/n
	for i in n:
		piece(Vector3(x-.545,8.692,-a-depth*(i+.5)),Vector3(1.144,.102,depth-.006),STONE)

func window_rack() -> void:
	# 창틀 양끝을 잇는 방향을 기준으로 장대와 벽 받침을 함께 돌린다.
	var rack := preload("res://world/districts/hillside/RidgeLaundry.gd").new()
	add_child(rack)
	var along := Vector3(-.12,0,1.646).normalized()
	rack.basis = Basis(along,Vector3.UP,along.cross(Vector3.UP))
	rack.position = Vector3(2.156,8.035,-7.133)
	for x: float in [-.947,.947]:
		rack.piece(Vector3(x,1.903,.019),Vector3(.056,.397,.094),DARK)
		rack.piece(Vector3(x,2.047,.297),Vector3(.039,.046,.617),ZINC)
		rack.span(Vector3(x,1.725,.046),Vector3(x,2.026,.474),.027,.029,ZINC)
		rack.piece(Vector3(x,2.092,.524),Vector3(.053,.052,.064),DARK)
	rack.tube(rack.pipes,Vector3(0,2.094,.525),.017,2.133,ZINC,PI/2)
	rack.cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	rack.towel(-.493,.412,.699,Color("618797"),Color("ded6bf"))
	rack.towel(-.078,.319,.454,Color("ddd7bf"),Color("986753"))
	rack.towel(.524,.421,.616,Color("a7b7ae"),Color("697889"))
	rack.finish_cloth()
	rack.finish_parts()
	rack.finish_tubes(rack.pipes)

func west_window() -> void:
	var vines := preload("res://world/districts/shopping/DyeBend.gd").new()
	add_child(vines)
	vines.position = Vector3(-1.478,8.743,-3.653)
	vines.rotation.y = PI*.5
	vines.leaves.rng.seed = 439
	vines.trough(0.,-.222,1.236,HareBorder.new().build(false,false))
	vines.spill(.085,0.,0.,9,.855)
	vines.spill(-.546,0.,0.,4,.385)
	vines.finish_bank()
	# 서쪽 미닫이문. 위쪽 받침을 계단 안으로 내밀지 않게 짧게 붙인다.
	var eave := HareStructure.new()
	add_child(eave)
	var front := Vector3(.996072,0,-.088542).normalized()
	eave.global_transform = Transform3D(Basis(Vector3.UP.cross(front),Vector3.UP,front),Vector3(206.98097,9.04,-94.75098))
	eave.piece(Vector3(0,2.591,.303),Vector3(2.256,.048,.677),DARK,Basis(Vector3.RIGHT,.134))
	eave.piece(Vector3(0,2.511,.632),Vector3(2.29,.092,.049),DARK)
	eave.piece(Vector3(0,2.496,.481),Vector3(2.154,.087,.069),OAK)
	for i in 9:
		eave.span(Vector3((i-4)*.254,2.584,0),Vector3((i-4)*.254,2.502,.604),.054,.062,OAK)
	for side: float in [-.925,.701]:
		eave.span(Vector3(side,2.109,.027),Vector3(side,2.488,.472),.052,.054,OAK)
	eave.piece(Vector3(0,1.946,.069),Vector3(.355,.153,.138),DARK)
	eave.piece(Vector3(0,1.946,.144),Vector3(.288,.108,.043),"ded1b6")
	eave.finish_parts()
