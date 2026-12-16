extends "res://world/buildings/Shop.gd"
## 공원 건너편 세 집. 각 건물의 가로변 모서리가 원점, 길 쪽이 +Z다.
const WALNUT := "593829"
const BOARD := "966448"
const IVORY := "faeac0"
const RED := "ab3e2f"
const BLUE := "275465"
const RIM := "97978a"
var tubes := {}

func part_material(tint: String) -> Material:
	if tint in [BOARD,WALNUT]:
		return joinery(tint)
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in [IVORY,"ffbc56","638980"]:
		mat.emission_enabled = true
		mat.emission = Color(tint)
		mat.emission_energy_multiplier = .34
	if tint in [RIM,"638980"]:
		mat.roughness = .29
	return mat

func build(house: Dictionary,wood: Texture2D,edges: PackedVector2Array) -> void:
	timber = wood
	name = "ParkShop"+str(house.id)
	var i := 6 if house.id=="B2296" else 2
	var a: Array = house.poly[i]
	var b: Array = house.poly[i-1]
	position = Vector3(a[0],house.z+.45,-float(a[1]))
	var right := position.direction_to(Vector3(b[0],position.y,-float(b[1])))
	basis = Basis(right,Vector3.UP,right.cross(Vector3.UP))
	load_type()
	match house.id:
		"B2293":
			piano()
			front_edge(edges,.41,4.98,.44)
		"B2294":
			sweets()
			front_edge(edges,.16,5.35,.62)
		"B2296":
			noodles()
	finish_parts()
	finish_tubes(tubes,16)
	for child in get_children():
		if child is MultiMeshInstance3D:
			child.visibility_range_end = 73.

func front_edge(edges: PackedVector2Array,left: float,right: float,depth: float) -> void:
	for x: float in [left,right]:
		var point := to_global(Vector3(x,0,depth))
		edges.append(Vector2(point.x,point.z))

func piano() -> void:
	piece(Vector3(2.65,3.02,.112),Vector3(4.34,.42,.049),BLUE)
	letter("夕 凪 ピ ア ノ 教 室",Vector3(2.89,3.025,.143),.21,IVORY)
	for i in 7:
		piece(Vector3(.75+i*.066,3.02,.144),Vector3(.061,.257,.01),IVORY)
	for i in [0,1,3,4,5]:
		piece(Vector3(.783+i*.066,3.073,.154),Vector3(.036,.153,.009),INK)
	# 1층 유리창 아래의 짧은 화단. 골목으로 꺾이는 모서리를 비운다.
	for x: float in [1.01,2.71,4.38]:
		piece(Vector3(x,-.267,.23),Vector3(1.19,.35,.401),BOARD)
		piece(Vector3(x,-.081,.23),Vector3(1.22,.064,.44),WALNUT)
		piece(Vector3(x,-.046,.23),Vector3(1.13,.013,.355),"45332a")
		for i in 4:
			var shrub := MeshInstance3D.new()
			shrub.mesh = preload("res://world/buildings/Border.gd").new().build(i%2==0,true)
			shrub.position = Vector3(x+(i-1.5)*.28,-.047,.23)
			shrub.rotation.y = i*2.2+x
			shrub.scale = Vector3.ONE*(.79+.08*i)
			shrub.visibility_range_end = 36.
			add_child(shrub)

func sweets() -> void:
	# 셔터 폭 안에 진열대와 판매 창을 나란히 맞춘다. 오른쪽 기존 출입문은 비운다.
	piece(Vector3(2.746,1.122,.071),Vector3(5.18,2.255,.071),WALNUT)
	piece(Vector3(2.746,1.321,.114),Vector3(5.09,1.59,.03),"372b26")
	piece(Vector3(2.746,.062,.241),Vector3(5.18,1.07,.468),BOARD)
	for i in 39:
		piece(Vector3(.23+i*.132,.105,.482),Vector3(.017,.94,.023),WALNUT)
	for x: float in [.192,1.807,3.45,5.3]:
		piece(Vector3(x,1.426,.382),Vector3(.084,1.684,.233),WALNUT)
	piece(Vector3(2.746,.589,.346),Vector3(5.28,.08,.55),BOARD)
	piece(Vector3(2.746,2.114,.265),Vector3(5.21,.175,.339),BOARD)
	for j in 3:
		var x := 1.+1.632*j
		piece(Vector3(x,2.064,.456),Vector3(1.28,.032,.07),IVORY)
		if j<2:
			rack(x,j)
		else:
			counter(x)
	piece(Vector3(3.15,2.401,.964),Vector3(5.95,.212,.034),RED)
	letter("ラムネ　　・　　駄菓子　　・　　かき氷",Vector3(3.15,2.401,.985),.132,IVORY)
	for x: float in [1.1,5.26]:
		span(Vector3(x,2.834,.015),Vector3(x,2.834,.606),.048,.055,RIM)
	piece(Vector3(3.18,2.954,.646),Vector3(5.43,.47,.123),BLUE)
	letter("風 待 ち 商 店",Vector3(3.18,2.956,.714),.309,IVORY)
	ice_flag()

func rack(x: float,bay: int) -> void:
	var colors := [RED,"d58b30","638980","c05e45",PAPER,"51718b"]
	for j in 3:
		var shelf := .644+j*.443
		piece(Vector3(x,shelf,.299),Vector3(1.56,.049,.33),BOARD)
		piece(Vector3(x,shelf,.47),Vector3(1.56,.036,.019),WALNUT)
		for i in 8:
			var at := Vector3(x+(i-3.5)*.185,shelf+.024,.307)
			var tint: String = colors[((i>>1)+3*j+bay)%6]
			if j==1 and bay==1:
				# 라무네 병. 가운데를 잘록하게 좁히고 종이 띠를 감는다.
				for row in [[.084,.049,.168],[.18,.031,.033],[.213,.041,.046],[.255,.022,.049]]:
					tube(tubes,at+Vector3.UP*float(row[0]),row[1],row[2],"638980")
				tube(tubes,at+Vector3.UP*.075,.051,.081,IVORY)
				tube(tubes,at+Vector3.UP*.286,.03,.024,BLUE)
			elif j==0:
				tube(tubes,at+Vector3.UP*.136,.079,.265,tint)
				tube(tubes,at+Vector3.UP*.28,.083,.033,RED)
				piece(at+Vector3(0,.14,.079),Vector3(.11,.078,.007),PAPER)
				piece(at+Vector3(0,.145,.084),Vector3(.061,.028,.005),RED if i%2 else BLUE)
				tube(tubes,at+Vector3.UP*.307,.029,.025,RED)
			else:
				var h := .213+.038*((i+bay)%3)
				piece(at+Vector3.UP*h*.5,Vector3(.155,h,.122),tint)
				piece(at+Vector3(0,.137,.063),Vector3(.142,.066,.006),IVORY)
				piece(at+Vector3(0,h-.022,.063),Vector3(.15,.012,.006),RED)
		var tag := Vector3(x+.273*(1-2*((j+bay)%2)),shelf+.034,.479)
		piece(tag,Vector3(.228,.097,.019),BLUE)
		letter(["五十円","八十円","百円"][j],tag+Vector3.BACK*.013,.059,IVORY,0.,8.)
	piece(Vector3(x,1.31,.506),Vector3(.034,1.41,.036),RIM)
	var pane := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.55,1.4)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(.47,.68,.71,.115)
	glass.roughness = .17
	quad.material = glass
	pane.mesh = quad
	pane.position = Vector3(x,1.33,.504)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)

func counter(x: float) -> void:
	for i in 4:
		var row := Vector3(x-.566+i*.206,1.69,.163)
		piece(row,Vector3(.173,.62,.016),IVORY)
		letter(["い\nち\nご","レ\nモ\nン","み\nぞ\nれ","抹\n茶"][i],row+Vector3(0,.051,.013),.102,RED if i==0 else INK)
		# 메뉴 순서대로 놓은 시럽병. 눌러 쓰는 꼭지는 매대 앞으로 향한다.
		var jar := Vector3(row.x,.629,.274)
		var syrup: String = ["af2525","ffbc56","96b9c6","526737"][i]
		tube(tubes,jar+Vector3.UP*.141,.072,.282,syrup)
		tube(tubes,jar+Vector3.UP*.279,.062,.047,syrup)
		tube(tubes,jar+Vector3.UP*.314,.033,.041,INK)
		tube(tubes,jar+Vector3.UP*.354,.011,.058,RIM)
		piece(jar+Vector3(0,.388,.037),Vector3(.036,.019,.116),PAPER)
		piece(jar+Vector3(0,.373,.088),Vector3(.031,.032,.018),PAPER)
		piece(jar+Vector3(0,.133,.071),Vector3(.095,.092,.009),PAPER)
		piece(jar+Vector3(0,.133,.077),Vector3(.043,.043,.008),syrup,Basis(Vector3.BACK,PI*.25))
	for i in 6:
		var cup := Vector3(x+.127,.682+i*.024,.456)
		tube(tubes,cup,.057,.106,PAPER)
		tube(tubes,cup+Vector3.UP*.047,.062,.014,BLUE)
	# 손으로 돌리는 옛 빙삭기. 받침 위에 그릇, 뒤에는 주철 바퀴.
	var base := Vector3(x+.445,.659,.35)
	piece(base,Vector3(.416,.066,.31),BLUE)
	for side: float in [-1,1]:
		piece(base+Vector3.RIGHT*.17*side+Vector3.UP*.34,Vector3(.035,.68,.049),BLUE)
	for h: float in [.318,.664]:
		tube(tubes,base+Vector3.UP*h,.191,.038,BLUE)
	tube(tubes,base+Vector3.UP*.111,.096,.13,IVORY)
	tube(tubes,base+Vector3.UP*.487,.022,.32,RIM)
	tube(tubes,base+Vector3.UP*.398,.137,.046,RIM)
	var hub := base+Vector3(.224,.611,0)
	tube(tubes,hub,.039,.179,RIM,PI*.5)
	for i in 24:
		var arm := Vector3.UP.rotated(Vector3.RIGHT,i*TAU/24.)
		var tip := hub+arm*.181
		span(tip,hub+arm.rotated(Vector3.RIGHT,TAU/24.)*.181,.019,.019,BLUE)
		if i%4==0:
			piece((hub+tip)*.5,Vector3(.014,.181,.014),BLUE,Basis(Vector3.RIGHT,i*TAU/24.))
	tube(tubes,hub+Vector3(.052,.166,0),.02,.11,BOARD,PI*.5)

func ice_flag() -> void:
	tube(tubes,Vector3(.64,2.262,.874),.016,.691,WALNUT,PI/2.)
	for x: float in [.37,.91]:
		span(Vector3(x,2.26,.874),Vector3(x,2.44,.69),.016,.016,RIM)
	var fabric := ShaderMaterial.new()
	fabric.shader = preload("res://shaders/IceFlag.gdshader")
	var panel := PlaneMesh.new()
	panel.orientation = PlaneMesh.FACE_Z
	panel.size = Vector2(.56,.74)
	panel.subdivide_width = 20
	panel.subdivide_depth = 20
	panel.material = fabric
	var flag := MeshInstance3D.new()
	flag.mesh = panel
	flag.position = Vector3(.64,1.89,.874)
	add_child(flag)
	letter("氷",Vector3(.64,1.999,.88),.371,RED)

func noodles() -> void:
	piece(Vector3(1.57,1.355,.425),Vector3(.473,1.262,.079),WALNUT)
	letter("う\nど\nん",Vector3(1.57,1.355,.473),.249,PAPER)
	for x: float in [1.43,1.71]:
		piece(Vector3(x,2.145,.421),Vector3(.018,.406,.019),INK)
	letter("な ぎ 庵",Vector3(4.99,1.68,.108),.14,IVORY)

	# 옆길에서 먼저 보이는 주름 등롱. 차양 안쪽 가로대에 매단다.
	var center := Vector3(6.29,1.61,.57)
	piece(center+Vector3.UP*.462,Vector3(.017,.341,.017),INK)
	for i in 17:
		var t := (i-8)*.125
		var radius := .188*sqrt(1.-.63*t*t)
		tube(tubes,center+Vector3.UP*t*.277,radius,.034,"c8492e" if i%2 else RED)
	for side: float in [-1,1]:
		tube(tubes,center+Vector3.UP*.305*side,.119,.047,INK)
	letter("麺",center+Vector3.BACK*.195,.173,IVORY)
