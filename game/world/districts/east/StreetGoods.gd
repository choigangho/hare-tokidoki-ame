extends "res://world/districts/east/HighStreet.gd"
## 본통 가게 앞에 내놓은 것(N277·N269). 입간판, 자료관 앞 안내와 나무 궤짝, 세워 둔 스쿠터, 지붕 밑에 건 큰 천.
## 자리는 두 지점의 사진 방위로 어림했다. 글과 그림은 모두 지어냈다.
var feet := PackedVector3Array()

func build_goods(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	for house: Dictionary in world.houses:
		if house.id=="B2501":
			var whole := face(house,4,2.98)
			eatery_board(height)
			wall.origin += wall.basis.x*(whole-4.6)
			archive_front(height)
		elif house.id=="B2498":
			var w := face(house,0,3.36)
			drop("scooter",w-1.05,.62,height,.12,"2c2f33",[-.5,0.,.5])
			close("GoodsScooter_")
	hanging(height)
	wall = Transform3D.IDENTITY

# 벽 좌표의 (x,z) 바닥 높이
func ground_y(x: float,z: float,height: Callable) -> float:
	var p := wall*Vector3(x,0,z)
	return level(Vector2(p.x,p.z),height,{})-wall.origin.y

func drop(key: String,x: float,z: float,height: Callable,turn: float,tint: String,along: Array) -> void:
	place_prop(key,Vector3(x,ground_y(x,z,height),z),turn,tint)
	for d: float in along:
		block_at(x+d*cos(turn),z-d*sin(turn),height)

func block_at(x: float,z: float,height: Callable) -> void:
	var p := wall*Vector3(x,0,z)
	feet.append(Vector3(p.x,wall.origin.y+ground_y(x,z,height),p.z))

# 은색 틀에 끼운 노란 입간판(N277 H135)
func eatery_board(height: Callable) -> void:
	const X := 13.0
	const Z := 1.05
	var y := ground_y(X,Z,height)
	var saved := wall
	wall = wall*Transform3D(Basis(Vector3.UP,.10),Vector3(X,y,Z))
	for side: float in [-1.,1.]:
		var turn := wall.basis*Basis(Vector3.RIGHT,-side*.17)
		piece(wall*Vector3(0,.60,side*.11),Vector3(.62,.98,.022),"b4b6b4",turn)
		piece(wall*Vector3(0,.60,side*.123),Vector3(.55,.91,.012),"e3b23c",turn)
		for x: float in [-.29,.29]:
			piece(wall*Vector3(x,.07,side*.20),Vector3(.03,.16,.03),"8f9290",turn)
			tube_foot(x*1.15,side*.24)
	close("GoodsBoard_")
	wall = wall*Transform3D(Basis(Vector3.RIGHT,-.17),Vector3(0,.60,.132))
	disc(Vector3(0,.10,0),.155,.008,"f1ead8")
	disc(Vector3(0,.10,.005),.125,.008,"8a4a26")
	for i in 5:
		b(-.075+i*.037,.10+.03*sin(i*2.),.013,.020,.13,.004,["d9c79a","4f7a3a","c23a2c"][i%3])
	close("GoodsBoardArt_")
	block("本日のおすすめ",0,.37,.004,.060,"6b3420",2)
	block("牡蠣入り",0,-.17,.004,.115,"b03a26",4)
	block("八百五十円",0,-.33,.004,.080,"6b3420",2)
	wall = saved
	for d: float in [-.25,.25]:
		block_at(X+d,Z,height)

func tube_foot(x: float,z: float) -> void:
	b(x,.012,z,.16,.024,.16,"a7aaa8")

# 기념관 자리의 목조 집 앞(N277 H225): 처마 밑 세로 등간판, 세운 안내판, 궤짝, 검은 입간판, 낮은 발판
func archive_front(height: Callable) -> void:
	b(.02,5.10,.46,.20,2.05,.52,"3b2a20")
	b(.02,5.10,.46,.215,1.90,.40,"ece8dc")
	flag("汐\n見\nこ\nと\nば\n資\n料\n館",.02,5.10,.46,.112,.21,"2f2b28",3)
	(get_child(-1) as Label3D).line_spacing = -20.
	(get_child(-2) as Label3D).line_spacing = -20.
	var y := ground_y(.62,.42,height)
	b(.62,y+.92,.42,.62,1.72,.07,"4a3426")
	b(.62,y+.95,.458,.50,1.52,.012,"efece2")
	for x: float in [.36,.88]:
		b(x,y+.05,.42,.09,.10,.34,"4a3426")
	block("資料館",.62,y+1.36,.468,.145,"2b2725",4)
	paint("手紙と船の町",.62,y+1.08,.468,.075,"5a5048")
	paint("本日公開中",.62,y+.62,.468,.085,"a3422f")
	for d: float in [-.22,.22]:
		block_at(.62+d,.42,height)
	drop("crate",1.62,.46,height,.05,"ffffff",[-.15,.15])
	place_prop("crate_empty",Vector3(1.62,ground_y(1.62,.46,height)+.30,.46),.12)
	# 검은 입간판
	y = ground_y(3.42,.50,height)
	for side: float in [-1.,1.]:
		piece(wall*Vector3(3.42,y+.47,.50+side*.09),Vector3(.46,.94,.025),"24272a",wall.basis*Basis(Vector3.RIGHT,-side*.17))
	var saved := wall
	close("GoodsArchive_")
	wall = wall*Transform3D(Basis(Vector3.RIGHT,-.17),Vector3(3.42,y+.50,.607))
	for item: Array in [[-.10,.18,"d9b84a"],[.10,.18,"dcd8cc"],[0.,-.16,"8fb0bd"]]:
		b(item[0],item[1],.004,.17 if item[1]>0 else .34,.24,.005,item[2])
	close("GoodsArchiveArt_")
	wall = saved
	block_at(3.42,.50,height)
	# 문 옆 낮은 발판
	y = ground_y(4.15,.42,height)
	b(4.15,y+.13,.42,.60,.045,.34,"8a6440")
	for x: float in [3.90,4.40]:
		b(x,y+.06,.42,.05,.12,.30,"6e4e32")
	block_at(4.15,.42,height)
	close("GoodsStep_")

# 길 가운데 지붕 밑에 건 큰 천(N269 H045). 걸을 때 머리 위로 3 m 넘게 떠 있다.
func hanging(height: Callable) -> void:
	var at := Vector2(289.1,-82.1)+ALONG*9.
	var x := Vector3(-ALONG.y,0,ALONG.x)
	wall = Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),Vector3(at.x,level(at,height,{}),at.y))
	const W := 2.5
	b(0,5.02,0,W,2.40,.016,"e6e4da")
	b(0,6.26,0,W+.16,.05,.05,"8d9290")
	b(0,3.82,0,W+.04,.035,.035,"8d9290")
	for s: float in [-1.,1.]:
		bar(Vector3(s*1.1,6.26,0),Vector3(s*1.1,6.75,0),.012,"7d817e")
		var z := s*.012
		b(0,5.62,z,W-.14,1.02,.006,"b9d0da")
		b(0,5.24,z*1.2,W-.14,.26,.006,"6f93a6")
		for i in 12:
			var h := .16+.13*sin(i*.75+.4)+.04*(i%2)
			b(-W*.5+.07+(i+.5)*(W-.14)/12.,5.37+h*.5,z*1.3,(W-.14)/12.+.004,h,.006,"5d7a5a" if i%3 else "6c8862")
		disc(Vector3(.38,5.86,z*1.4),.20,.006,"c8412f")
	close("GoodsBanner_")
	for s: float in [-1.,1.]:
		var saved := wall
		if s<0:
			wall = wall*Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
		block("坂と海のまち",0,4.78,.024,.30,"2f4a66",5)
		block("しおみ本通り 春の市",0,4.30,.024,.19,"a3422f",3)
		wall = saved
