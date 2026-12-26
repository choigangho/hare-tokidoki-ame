class_name HareBath extends "res://world/buildings/Shop.gd"
## 아사기리탕. 북쪽 길에 현관을 두고 역에서 올라오는 길 쪽에는 높은 환기창만 둔다.
const TEAL := "416968"
const TILE := "789c92"
const GLAZE := "a0b6ac"
const SASH := "51483e"
const COPPER := "78624c"
const ROOF := "35434a"
const INDIGO := "264564"
const VERMILION := "ac4233"
const FRAME := "603e2e"

const Lane := preload("res://world/districts/west/BathLane.gd")
var porch: HareBath

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"cement":["817c70","908a7c","868276","888477","716f65"],
	"glazed":["789c92"],
	"wood":["51483e","603e2e"],
	"painted":["416968","35434a","78624c"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if tint==GLAZE:
		var glass := ShaderMaterial.new()
		glass.shader = preload("res://shaders/BathGlass.gdshader")
		return glass
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in [PAPER,"ffd497"]:
		mat.emission_enabled = true
		mat.emission = Color(tint)
		mat.emission_energy_multiplier = .22 if tint==PAPER else .92
	return mat

func build(house: Dictionary,grain: Texture2D) -> void:
	var lane := Lane.new()
	add_child(lane)
	lane.build(grain)
	house.poly = Lane.Rear.recess(house.poly,Lane.PATH[9],Lane.AXIS,Lane.OUT)
	var outline := PackedVector3Array()
	for pt: Array in house.poly:
		var at := Vector3(pt[0],house.z+4.8,-float(pt[1]))
		if outline.is_empty() or outline[-1].distance_to(at)>.03:
			outline.append(at)
	# 지붕 둘레 턱이 외벽에서 15 cm 떨어져 있어 밑면과 빗물끊기를 잇는다.
	for i in range(1,outline.size()):
		var a := outline[i-1]
		var b := outline[i]
		var d := a.direction_to(b)
		span(a-d*.094,b+d*.094,.364,.152,TEAL)
		span(a+Vector3.UP*.591-d*.16,b+Vector3.UP*.591+d*.16,.397,.061,ROOF)
	# 북쪽 긴 두 면과 동쪽 측면의 꼭짓점을 찾는다.
	var corner := nearest(outline,Vector3(200.46,21.1,-117.33))
	var bend := nearest(outline,Vector3(188.13,21.1,-117.08))
	var end := nearest(outline,Vector3(200.38,21.1,-112.42))
	var west := nearest(outline,Vector3(188.25,21.1,-116.59))
	var far := nearest(outline,Vector3(173.01,21.1,-111.65))
	front(corner,bend,6,18.17)
	front(end,corner,3,16.58)
	retaining()
	front(west,far,8,18.74)
	finish_parts()
	porch = HareBath.new()
	add_child(porch)
	var right := corner.direction_to(bend)
	porch.position = corner+right*4.06-Vector3.UP*2.64
	porch.basis = Basis(right,Vector3.UP,right.cross(Vector3.UP))
	porch.entrance()

func floor_at(at: Vector2,ground: float) -> float:
	if at.x<193. or at.x>200. or at.y< -120. or at.y> -117.:
		return ground
	var p := porch.to_local(Vector3(at.x,0,at.y))
	if p.x< -2.86 and p.x> -3.54 and p.z<1.24:
		return -INF
	if p.z<1.43 and p.x< -1.62 and p.x> -2.86:
		return -INF
	if p.z<.84 and absf(p.x)<1.96:
		return -INF
	if p.z>=.84 and p.z<=1.25 and absf(p.x)<1.45:
		return porch.position.y+.048
	if p.z>1.25 and p.z<1.57 and p.x> -1.63 and p.x<.82:
		return maxf(ground,porch.position.y-.126)
	return ground

func retaining() -> void:
	# 목욕탕 모서리와 경사진 도로 사이. 옹벽 몸통은 단차 아래까지 내린다.
	# N200 아래 도로로 트인 내리막 북쪽까지만 남긴다.
	var a := Vector3(201.961,0,-110.83).lerp(Vector3(200.452,0,-115.05),.436)
	var b := Vector3(200.452,0,-115.05)
	var axis := a.direction_to(b)
	var out := axis.cross(Vector3.UP)
	var axes := Basis(axis,Vector3.UP,out)
	var length_m := a.distance_to(b)
	piece((a+b)*.5+Vector3.UP*14.785-out*.52,Vector3(length_m,2.825,1.08),"817c70",axes)
	for j in range(5):
		for i in range(6):
			var point := a.lerp(b,(i+.5)/6.)+Vector3.UP*(14.37+j*.407)
			piece(point+out*.045,Vector3(length_m/6.-.009,.398,.082),"908a7c" if (i+j)%3 else "868276",axes)
	span(a+Vector3.UP*16.224,b+Vector3.UP*16.224,.214,.113,"a6a294")
	# 선로 쪽에서 올려다볼 때 건물 밑이 열려 보이지 않도록 끝단도 닫는다.
	piece(Vector3(200.563,14.925,-113.312),Vector3(1.511,2.56,.492),"817c70",axes)
	piece(Vector3(199.925,15.65,-117.55),Vector3(1.146,2.55,1.046),"817c70")

func nearest(points: PackedVector3Array,at: Vector3) -> Vector3:
	var best := points[0]
	for p in points:
		if p.distance_squared_to(at)<best.distance_squared_to(at):
			best = p
	return best

func front(a: Vector3,b: Vector3,bays: int,low: float) -> void:
	var axis := a.direction_to(b)
	var normal := axis.cross(Vector3.UP)
	var axes := Basis(axis,Vector3.UP,normal)
	var length_m := a.distance_to(b)
	var width := (length_m-1.15)/bays
	for i in range(bays):
		var mid := a+axis*(.575+(i+.5)*width)
		# 높은 불투명 유리 위에 작은 환기창을 낸다.
		var frame := Vector3(mid.x,19.70,mid.z)+normal*.057
		piece(frame,Vector3(width+.012,1.66,.043),SASH,axes)
		piece(frame+normal*.034,Vector3(width-.066,1.562,.025),GLAZE,axes)
		for j in range(1,5):
			piece(frame+axis*(j-2.5)*width*.2+normal*.058,Vector3(.018,1.577,.032),TILE,axes)
		for y: float in [-.783,.37,.79]:
			piece(frame+Vector3.UP*y+normal*.076,Vector3(width,.046,.071),TEAL,axes)
		piece(frame+Vector3.UP*.897+normal*.154,Vector3(width+.01,.068,.422),ROOF,axes)
		piece(frame-Vector3.UP*.827+normal*.063,Vector3(width,.092,.238),TEAL,axes)
		if i%2==0:
			for row in range(4):
				piece(frame+Vector3.UP*(.44+row*.092)+normal*.084,Vector3(width-.093,.028,.103),TILE,axes)
	for i in range(ceili(length_m/.223)):
		var mid := a+axis*(i+.5)*length_m/ceili(length_m/.223)
		for j in range(5):
			var h := low+(18.83-low)*(j+.5)/5.
			piece(Vector3(mid.x,h,mid.z)+normal*.048,Vector3(length_m/ceili(length_m/.223)-.005,(18.83-low)/5.-.007,.047),TILE if (i*7+j*11)%13 else "8bada3",axes)
	for off: float in [.24,length_m-.24]:
		var mid := a+axis*off+normal*.126
		piece(mid-Vector3.UP*2.7,Vector3(.097,5.41,.098),TEAL,axes)
		for y: float in [17.03,18.35,19.81,20.92]:
			piece(Vector3(mid.x,y,mid.z),Vector3(.129,.046,.15),SASH,axes)

func entrance() -> void:
	load_type()
	piece(Vector3(0,-1.49,.598),Vector3(3.42,2.98,1.303),"888477")
	piece(Vector3(0,.013,.58),Vector3(3.46,.044,1.36),"bcb29b")
	piece(Vector3(0,1.26,.195),Vector3(3.49,2.52,.349),FRAME)
	piece(Vector3(-.416,-.87,1.387),Vector3(2.45,1.48,.365),"837e71")
	piece(Vector3(-.416,-.151,1.389),Vector3(2.49,.05,.379),"bab39f")
	piece(Vector3(-2.236,-1.605,.62),Vector3(.986,2.572,1.28),"716f65")
	piece(Vector3(-2.236,-.313,.62),Vector3(1.035,.062,1.305),"b7b09a")
	# 내리막과 화분대 사이의 삼각형 틈은 모서리를 물린 두 단의 콘크리트 기초로 받친다.
	for i in 2:
		var x := -2.901-i*.34
		var h := -.734-i*.238
		var depth := 1.151-i*.327
		piece(Vector3(x,h-1.,depth*.5-.035),Vector3(.351,2.,depth),"817c70")
		piece(Vector3(x,h,depth*.5-.035),Vector3(.375,.069,depth+.038),"a6a294")
	var flowers := preload("res://world/buildings/Border.gd").new().build(true)
	for i in range(2):
		var pot := MeshInstance3D.new()
		pot.mesh = flowers
		pot.position = Vector3(-2.48+i*.5,-.28,.63+i*.23)
		pot.rotation.y = 2.2*i
		pot.scale = Vector3.ONE*(.96-.24*i)
		add_child(pot)
	piece(Vector3(-2.214,.785,.202),Vector3(.726,.66,.093),FRAME)
	piece(Vector3(-2.214,.785,.253),Vector3(.648,.583,.023),PAPER)
	letter("朝 霧 湯",Vector3(-2.214,.957,.276),.102,INK)
	letter("午後三時 より\n夜十時 まで",Vector3(-2.214,.748,.276),.073,INDIGO)
	letter("水曜 定休",Vector3(-2.214,.57,.276),.059,VERMILION)
	for side: float in [-1.,1.]:
		piece(Vector3(side*1.596,1.19,.56),Vector3(.181,2.38,.49),FRAME)
		piece(Vector3(side*1.596,.224,.566),Vector3(.224,.389,.53),TEAL)
		piece(Vector3(side*.708,1.11,.385),Vector3(1.355,2.058,.053),COPPER)
		piece(Vector3(side*.708,1.19,.425),Vector3(1.22,1.74,.03),GLAZE)
		for j in range(9):
			piece(Vector3(side*(.139+j*.14),1.157,.459),Vector3(.024,1.79,.029),FRAME)
		for h: float in [.331,.883,1.433]:
			piece(Vector3(side*.708,h,.469),Vector3(1.286,.057,.051),FRAME)
		piece(Vector3(side*.141,.862,.52),Vector3(.036,.32,.057),PAPER)
		piece(Vector3(side*1.594,1.491,.858),Vector3(.207,.42,.176),FRAME)
		piece(Vector3(side*1.594,1.491,.896),Vector3(.168,.356,.178),"ffd497")
		for y in range(3):
			piece(Vector3(side*1.594,1.397+y*.095,.905),Vector3(.18,.015,.189),FRAME)
		span(Vector3(side*1.596,1.85,.689),Vector3(side*1.596,2.29,1.133),.096,.093,COPPER)
	for i in range(14):
		piece(Vector3((i-6.5)*.23,.039,.905),Vector3(.222,.018,.518),TILE if i%3 else TEAL)
	piece(Vector3(0,2.19,.839),Vector3(3.32,.058,.054),COPPER)
	for i in range(5):
		var x := (i-2)*.564
		var drop := .951+.019*sin(i*1.58)
		for j in range(10):
			var u := j/10.
			var depth := .878+.019*sin(TAU*u+i)
			piece(Vector3(x+(j-4.5)*.054,2.148-drop*.5,depth),Vector3(.056,drop,.017),INDIGO,Basis(Vector3.UP,-.203*cos(TAU*u+i)))
		for dx: float in [-.192,.192]:
			piece(Vector3(x+dx,2.159,.86),Vector3(.059,.131,.063),INDIGO)
		if i in [0,4]:
			letter("ゆ",Vector3(x,1.658,.91),.373,PAPER)
		else:
			letter(["朝","霧","湯"][i-1],Vector3(x,1.682,.913),.306,PAPER)
	piece(Vector3(0,2.342,.72),Vector3(3.91,.17,1.463),FRAME)
	for i in range(19):
		piece(Vector3((i-9)*.202,2.244,.868),Vector3(.071,.087,1.194),COPPER)
	for side: float in [-1.,1.]:
		var tilt := Basis(Vector3.BACK,-side*.268)
		piece(Vector3(side*1.039,2.812,.704),Vector3(2.2,.134,1.625),ROOF,tilt)
		piece(Vector3(side*1.039,2.747,1.51),Vector3(2.227,.127,.076),PAPER,tilt)
		for i in range(13):
			var x := .082+i*.162
			piece(Vector3(side*x,3.18-x*.275,.72),Vector3(.063,.073,1.658),SASH,tilt)
		for i in range(18):
			var x := .053+i*.104
			var h := .64-x*.27
			piece(Vector3(side*x,2.399+h*.5,1.38),Vector3(.106,h,.12),COPPER)
	piece(Vector3(0,3.184,.716),Vector3(.178,.148,1.72),ROOF)
	piece(Vector3(0,2.61,1.49),Vector3(1.317,.425,.076),FRAME)
	letter("朝 霧 湯",Vector3(0,2.618,1.543),.285,PAPER)
	# 길에서 옆으로 보이는 양면 돌출 간판.
	for y: float in [2.47,3.31]:
		piece(Vector3(-2.58,y,.594),Vector3(.069,.061,1.225),TEAL)
	piece(Vector3(-2.58,2.89,.721),Vector3(.18,1.014,.917),TEAL)
	for s: float in [-1.,1.]:
		piece(Vector3(-2.58+s*.093,2.89,.721),Vector3(.027,.914,.812),PAPER)
		letter("ゆ",Vector3(-2.58+s*.113,2.923,.721),.625,VERMILION,s*PI/2)
	# 서쪽 오르막에서는 작은 두 번째 간판이 먼저 보인다.
	piece(Vector3(2.43,1.89,.485),Vector3(.093,.085,.97),TEAL)
	piece(Vector3(2.43,1.518,.676),Vector3(.137,.713,.54),TEAL)
	for side: float in [-1.,1.]:
		piece(Vector3(2.43+side*.074,1.518,.676),Vector3(.02,.647,.489),PAPER)
		letter("ゆ",Vector3(2.43+side*.089,1.514,.676),.402,VERMILION,side*PI/2)
	finish_parts()
