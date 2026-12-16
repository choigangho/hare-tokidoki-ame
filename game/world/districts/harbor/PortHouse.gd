extends "res://world/buildings/Structure.gd"
## B2271. 집 앞에서 길이 한 층 가까이 높아진다. 창과 처마는 수평, 측구만 길을 따라 올린다.
const METAL := "4b5956"
const RIM := "77837d"
const TIMBER := "694837"
const BOARD := "956e4e"
var pipes := {}
var stone: Material

func build() -> void:
	var out := Vector3(.943986,0,.329987).normalized()
	transform = Transform3D(Basis(Vector3.UP.cross(out),Vector3.UP,out),Vector3(63.47295,34.39,-89.95889))
	# 맞은편 목조집도 같은 색의 부재를 한 번에 그린다.
	upper_door()
	var front := Vector3(-.999941,0,.010869).normalized()
	var upper := Transform3D(Basis(Vector3.UP.cross(front),Vector3.UP,front),Vector3(71.64022,36.5,-99.459755))
	var frame := transform.affine_inverse()*upper
	for batch: Dictionary in [pieces,pipes]:
		for tint: String in batch:
			for j in range(batch[tint].size()):
				batch[tint][j] = frame*batch[tint][j]
	porch()
	lower_door()
	for i in range(2):
		var center := Vector3(3.26+1.333*i,1.56,-.053)
		var window := preload("res://world/buildings/AlleyWindow.gd").new().build("B2271",0,0,i,center,Vector3.BACK)
		add_child(window)
	# 두 환기창에 걸쳐 얕게 내민 비막이와 물끊기.
	piece(Vector3(3.925,2.222,.128),Vector3(2.773,.04,.335),METAL,Basis(Vector3.RIGHT,.135))
	piece(Vector3(3.925,2.188,.293),Vector3(2.785,.048,.021),RIM)
	for x: float in [2.674,3.925,5.176]:
		span(Vector3(x,2.098,0),Vector3(x,2.183,.235),.031,.03,TIMBER)
	drain()
	finish_parts()
	finish_tubes(pipes)
	for item: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		item.visibility_range_end = 52.
		item.visibility_range_end_margin = 5.

func porch() -> void:
	# 철판 차양 아래 뒤판과 서까래. 앞 물받이는 문 왼편 관으로 잇는다.
	var pitch := Basis(Vector3.RIGHT,.146)
	var roof := Vector3(.036,2.295,.404)
	piece(roof,Vector3(2.484,.047,.936),METAL,pitch)
	piece(roof+pitch*Vector3(0,-.044,0),Vector3(2.4,.048,.892),BOARD,pitch)
	for i in range(8):
		var x := (i-3.5)*.332
		piece(roof+pitch*Vector3(x,.03,0),Vector3(.021,.024,.927),RIM,pitch)
		piece(roof+pitch*Vector3(x,-.086,0),Vector3(.061,.055,.886),TIMBER,pitch)
	piece(Vector3(.036,2.165,.839),Vector3(2.47,.123,.079),TIMBER)
	for x: float in [-.894,1.211]:
		piece(Vector3(x,2.034,.021),Vector3(.069,.484,.077),TIMBER)
		span(Vector3(x,1.856,.035),Vector3(x,2.129,.697),.057,.06,BOARD)
		tube(pipes,Vector3(x,1.834,.067),.012,.019,METAL,0,PI/2)
	tube(pipes,Vector3(.036,2.188,.91),.052,2.531,METAL,PI/2)
	tube(pipes,Vector3(-1.117,2.147,.91),.074,.114,RIM)
	tube(pipes,Vector3(-1.117,2.017,.503),.036,.858,METAL,0,1.35)
	tube(pipes,Vector3(-1.117,.8,.086),.036,2.276,METAL)
	for y: float in [.19,1.53]:
		tube(pipes,Vector3(-1.117,y,.086),.043,.034,RIM)
		piece(Vector3(-1.117,y,.031),Vector3(.062,.035,.097),RIM)
	# 기존 환기구의 돌출된 덮개 아래로 빗살을 넣는다.
	piece(Vector3(1.949,2.052,.049),Vector3(.223,.104,.039),METAL)
	for i in range(4):
		piece(Vector3(1.949,2.018+i*.024,.079),Vector3(.218,.012,.042),RIM,Basis(Vector3.RIGHT,.33))
	piece(Vector3(1.949,2.169,.077),Vector3(.286,.026,.19),RIM,Basis(Vector3.RIGHT,.16))
	# 젖빛 유리를 끼운 현관등과 문 옆 초인종.
	piece(Vector3(1.039,1.865,.04),Vector3(.144,.261,.11),TIMBER)
	piece(Vector3(1.039,1.865,.111),Vector3(.117,.215,.076),"ffebbd")
	for y: float in [1.755,1.865,1.975]:
		piece(Vector3(1.039,y,.145),Vector3(.134,.014,.024),TIMBER)
	piece(Vector3(1.045,1.156,.014),Vector3(.092,.142,.063),METAL)
	tube(pipes,Vector3(1.045,1.138,.05),.023,.016,"ddd2b5",0,PI/2)

func drain() -> void:
	var incline := Basis(Vector3.BACK,.201)
	var foot := Vector3(.955,-.048,.182)
	var length := 6.55
	var mid := foot+incline*Vector3(length*.5,-.036,0)
	piece(mid,Vector3(length,.078,.36),METAL,incline)
	for i in range(11):
		var p := foot+incline*Vector3((i+.5)*length/11.,.012,0)
		if i in [2,9]:
			for j in range(16):
				piece(p+incline*Vector3((j-7.5)*.037,.003,0),Vector3(.016,.025,.341),RIM,incline)
		else:
			piece(p,Vector3(length/11.-.009,.02,.346),"958f80",incline)
	# 놓을 자리가 좁아지는 위쪽은 비워 두고 아래의 수평 받침에만 화분을 놓는다.
	var flowers := preload("res://world/buildings/Border.gd").new().build(true)
	for row: Vector3 in [Vector3(1.358,.118,.71),Vector3(1.741,.177,.87),Vector3(2.108,.247,.59)]:
		piece(Vector3(row.x,row.y-.078,.181),Vector3(.359,.156,.366),"948875")
		var pot := MeshInstance3D.new()
		pot.mesh = flowers
		pot.transform = Transform3D(Basis(Vector3.UP,row.x*11.).scaled(Vector3.ONE*row.z),Vector3(row.x,row.y+.01,.201))
		add_child(pot)

func upper_door() -> void:
	# 골목에서 내려다볼 때 차양 위의 접은 철판과 양끝의 고정쇠가 드러난다.
	var pitch := Basis(Vector3.RIGHT,.207)
	var roof := Vector3(-.101,2.382,.431)
	piece(roof,Vector3(2.638,.062,1.017),METAL,pitch)
	piece(roof+pitch*Vector3(0,-.05,0),Vector3(2.577,.042,.977),TIMBER,pitch)
	piece(Vector3(-.101,2.238,.922),Vector3(2.674,.119,.062),METAL)
	piece(Vector3(-.101,2.511,.022),Vector3(2.682,.143,.082),RIM)
	for i in range(9):
		var x := -.101+(i-4)*.323
		piece(roof+pitch*Vector3(x,.037,0),Vector3(.019,.028,1.02),RIM,pitch)
	for x: float in [-1.322,1.12]:
		piece(Vector3(x,2.156,.04),Vector3(.062,.531,.116),METAL)
		span(Vector3(x,1.95,.067),Vector3(x,2.213,.747),.035,.045,METAL)
		for h: float in [1.92,2.336]:
			tube(pipes,Vector3(x,h,.105),.016,.019,RIM,0,PI/2)
	# 어두운 처마 밑의 긴 유리등과 손잡이, 문턱 레일.
	piece(Vector3(0,2.108,.04),Vector3(.51,.126,.108),METAL)
	piece(Vector3(0,2.102,.107),Vector3(.438,.089,.079),"ffebbd")
	for x: float in [-.046,.046]:
		for h: float in [.876,1.094]:
			tube(pipes,Vector3(x,h,.065),.012,.098,RIM,0,PI/2)
		tube(pipes,Vector3(x,.984,.113),.011,.244,RIM)
	piece(Vector3(0,.02,.047),Vector3(1.586,.023,.06),RIM)
	# 계량기 아랫관이 끊기지 않게 기초까지 내리고, 물받이는 모서리에서 옹벽 앞으로 돌린다.
	piece(Vector3(-1.846,.725,.023),Vector3(.03,1.453,.027),RIM)
	for h: float in [.601,1.366,2.312]:
		piece(Vector3(-1.846,h,.024),Vector3(.073,.027,.052),METAL)
	tube(pipes,Vector3(-4.013,1.714,.092),.049,3.476,METAL)
	tube(pipes,Vector3(-4.013,3.489,.092),.082,.149,RIM)
	for h: float in [.22,1.605,3.03]:
		tube(pipes,Vector3(-4.013,h,.092),.056,.034,RIM)
		piece(Vector3(-4.013,h,.035),Vector3(.041,.034,.107),METAL)
	# 집 뒤의 낮은 작업 공간을 가린 나무살. 위아래 가로대는 벽에 박는다.
	for h: float in [.148,1.873]:
		piece(Vector3(-2.977,h,.064),Vector3(1.724,.063,.164),TIMBER)
	for i in range(18):
		piece(Vector3(-3.781+i*.095,1.01,.167),Vector3(.057,2.016,.059),BOARD if i%5==1 else TIMBER)

func lower_door() -> void:
	# B2277.3 옆문으로 내려서는 일곱 단. 비막이 왼쪽은 올라오는 사람 머리 위를 비운다.
	var entry := HareStructure.new()
	add_child(entry)
	var out := Vector3(-.91883737,0,-.39463639).normalized()
	entry.global_transform = Transform3D(Basis(Vector3.UP.cross(out),Vector3.UP,out),Vector3(67.01412,29.5,-74.38787))
	var pitch := Basis(Vector3.RIGHT,.106)
	var roof := Vector3(.155,2.508,.421)
	entry.piece(roof,Vector3(1.696,.054,.988),METAL,pitch)
	entry.piece(roof+pitch*Vector3(0,-.042,0),Vector3(1.654,.041,.955),RIM,pitch)
	entry.piece(Vector3(.155,2.418,.898),Vector3(1.706,.098,.048),METAL)
	for i in range(6):
		entry.piece(roof+pitch*Vector3((i-2.5)*.323,.032,0),Vector3(.021,.018,.979),RIM,pitch)
	for x: float in [-.599,.908]:
		entry.span(Vector3(x,2.904,0),Vector3(x,2.477,.765),.026,.026,METAL)
		entry.piece(Vector3(x,2.884,.013),Vector3(.057,.127,.086),RIM)
	entry.piece(Vector3(0,2.234,.026),Vector3(.329,.141,.125),METAL)
	entry.piece(Vector3(0,2.228,.108),Vector3(.273,.104,.082),"f2e6c3")
	# 2층 높이에서 차도 쪽으로 보이는 외벽의 통풍창과 계량기 배관.
	var side := HareStructure.new()
	add_child(side)
	var axis := Vector3(-2.99,0,-3.04).normalized()
	side.global_transform = Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),Vector3(70.45,29.5,-72.31))
	var window := preload("res://world/buildings/AlleyWindow.gd").new().build("B2277.3",0,0,0,Vector3(.943,2.431,-.042),Vector3.BACK)
	side.add_child(window)
	side.piece(Vector3(.943,3.106,.142),Vector3(1.397,.044,.324),METAL,Basis(Vector3.RIGHT,.16))
	side.piece(Vector3(.943,3.071,.301),Vector3(1.402,.062,.024),RIM)
	side.piece(Vector3(3.914,2.217,.032),Vector3(.037,2.217,.032),RIM)
	side.piece(Vector3(3.914,2.341,.061),Vector3(.228,.299,.136),RIM)
	side.piece(Vector3(3.914,2.386,.137),Vector3(.151,.08,.027),METAL)
	side.piece(Vector3(3.914,2.389,.154),Vector3(.107,.042,.009),"c9cab6")
	for h: float in [1.752,2.19,2.951]:
		side.piece(Vector3(3.914,h,.025),Vector3(.084,.031,.062),METAL)
	var downpipe := {}
	side.tube(downpipe,Vector3(2.627,2.328,.076),.045,2.465,METAL)
	side.tube(downpipe,Vector3(2.627,3.483,.076),.075,.153,RIM)
	for h: float in [1.831,3.123]:
		side.tube(downpipe,Vector3(2.627,h,.076),.051,.037,RIM)
		side.piece(Vector3(2.627,h,.034),Vector3(.055,.036,.081),METAL)
	side.finish_tubes(downpipe)
	side.finish_parts()
	entry.finish_parts()

func part_material(tint: String) -> Material:
	return stone if tint=="stone" else super.part_material(tint)

# B2297.2. 급경사에 묻히던 셔터와 미닫이 자리에 비탈을 따르는 기초를 올리고 채광창을 낸다.
func downhill(masonry: Material) -> void:
	stone = masonry
	var out := Vector3(-.935866,0,-.352356).normalized()
	transform = Transform3D(Basis(Vector3.UP.cross(out),Vector3.UP,out),Vector3(24.89636,18.65,-62.57882))
	# 기초와 갓돌의 윗선만 길과 나란히 기울이고 양 끝 단면은 수직으로 둔다.
	var slope := Basis(Vector3(1,-.302,0),Vector3.UP,Vector3.BACK)
	piece(Vector3(-3.96,.523,.006),Vector3(6.96,.74,.09),"stone",slope)
	piece(Vector3(-3.96,.914,.024),Vector3(6.96,.063,.15),"8e8980",slope)
	for i in 3:
		var at: Vector3 = [Vector3(-5.74,1.82,-.069),Vector3(-4.43,1.82,-.069),Vector3(-2.13,1.655,-.069)][i]
		var window := preload("res://world/buildings/AlleyWindow.gd").new().build("B2297.2",0,0,i,at,Vector3.BACK)
		add_child(window)
	for x: float in [-6.43,-3.451,-.52]:
		var bottom := .88-.302*(x+3.96)
		piece(Vector3(x,(2.55+bottom)*.5,.005),Vector3(.143,2.55-bottom,.078),TIMBER)
		piece(Vector3(x,2.675,.002),Vector3(.143,.25,.023),TIMBER)
	piece(Vector3(-3.475,2.518,.012),Vector3(7.91,.096,.085),TIMBER)
	# 물받이와 수직 홈통. 현관 계단 옆에서 길 쪽으로 짧게 꺾는다.
	tube(pipes,Vector3(-.841,1.22,.098),.036,2.73,METAL)
	tube(pipes,Vector3(-.841,2.534,.093),.061,.129,RIM)
	tube(pipes,Vector3(-.841,-.194,.15),.037,.16,METAL,0,-.785)
	for y: float in [.19,1.2,2.34]:
		tube(pipes,Vector3(-.841,y,.098),.043,.027,RIM)
		piece(Vector3(-.841,y,.018),Vector3(.038,.023,.12),METAL)
	finish_parts()
	finish_tubes(pipes)

func link_house(upper: bool) -> void:
	# 샛계단 양쪽 집. 아래는 계단에서 실내가 들여다보이지 않게 발을 내린다.
	var front := Vector3(.239214,0,-.970967) if upper else Vector3(-.756493,0,-.654002)
	front = front.normalized()
	var door := Vector3(7.4536,10.65,-56.78227) if upper else Vector3(13.24944,12.35,-54.98223)
	transform = Transform3D(Basis(Vector3.UP.cross(front),Vector3.UP,front),door)
	if upper:
		for i in 2:
			var at := Vector3(-3.95+i*2.35,3.81,-.052)
			add_child(preload("res://world/buildings/AlleyWindow.gd").new().build("B2290",0,1,i,at,Vector3.BACK))
		piece(Vector3(-2.3,2.694,.041),Vector3(5.46,.104,.128),TIMBER)
	else:
		# 1층은 오르막 위쪽으로 기초를 높인다. 수평 차양 아래는 물이 흐르는 홈을 낸다.
		var incline := Basis(Vector3(1,-.54,0),Vector3.UP,Vector3.BACK)
		piece(Vector3(-1.977,.37,.009),Vector3(3.1,1.54,.099),"878278",incline)
		piece(Vector3(-1.977,1.15,.018),Vector3(3.1,.064,.138),"b8af99",incline)
		for i in 2:
			var at := Vector3(-2.73+i*1.44,2.043,-.048)
			add_child(preload("res://world/buildings/AlleyWindow.gd").new().build("B2295",0,0,i,at,Vector3.BACK))
		add_child(preload("res://world/buildings/AlleyWindow.gd").new().build("B2295",0,1,2,Vector3(-1.59,3.78,-.048),Vector3.BACK))
		piece(Vector3(-1.47,2.746,.178),Vector3(4.04,.043,.449),METAL,Basis(Vector3.RIGHT,.16))
		piece(Vector3(-1.47,2.689,.396),Vector3(4.05,.062,.031),RIM)
		for x: float in [-3.32,-1.98,-.47,.38]:
			span(Vector3(x,2.53,-.025),Vector3(x,2.70,.322),.03,.03,METAL)
	finish_parts()
