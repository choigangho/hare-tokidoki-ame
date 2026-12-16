extends "res://world/buildings/Shop.gd"
## 공원에서 77단으로 진입하는 작은 길. B2289 문턱과 B2293 옆 측구를 실제 집 모서리에 맞춘다.
const AREA := Rect2(-12.2,-39.,10.75,13.5)
const START := Vector3(-11.7,2.89,-26.06)
const SIDE := Vector3(3.69,0,-12.56)/sqrt(3.69*3.69+12.56*12.56)
const FRAME := Basis(SIDE,Vector3.UP,Vector3(-SIDE.z,0,SIDE.x))
const DOOR := 3.595
const BOARD := "714a35"
const COPPER := "45645e"
const STONE := "a49b8c"
const GRATE := "5a6260"
var concrete: Texture2D

func part_material(tint: String) -> Material:
	if tint==BOARD and timber:
		return joinery(tint)
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==STONE and concrete:
		mat.albedo_texture = concrete
		mat.albedo_color *= Color(1.34,1.34,1.34)
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
	return mat

static func channel(n: float) -> Vector3:
	# 북쪽 30 m 지점에서 경사가 바뀐다. 덮개 한 장마다 같은 기준선을 쓴다.
	var h := 2.79+.005*(n-30.)+.035*maxf(0.,n-30.)
	return Vector3(-3.75-.156*(n-26.),h,-n)

static func floor_at(p: Vector2,ground: float) -> float:
	var gutter := channel(-p.y)
	if -p.y>=26. and -p.y<=35. and absf(p.x-gutter.x)<.19:
		return gutter.y
	# 두 포장 방향이 달라지는 삼각형 틈. 왼쪽은 문 앞 디딤돌 아래까지 들어간다.
	var local := FRAME.transposed()*(Vector3(p.x,0,p.y)-START)
	if absf(local.x-DOOR)<1.04 and local.z>=0. and local.z<=.83:
		return START.y
	var t := (p.x+10.26)/5.88
	if t>=0. and t<=1. and absf(-p.y-lerpf(29.64,30.127,t))<=.38-.215*t:
		return 2.794
	return ground

static func blocked(p: Vector2) -> bool:
	var n := -p.y
	if n>=28.5 and n<=35. and p.x>channel(n).x+.18:
		return true
	if n>35. and n<38.88 and p.x> -5.02:
		return true
	var local := FRAME.transposed()*(Vector3(p.x,0,p.y)-START)
	return local.x>6.97 and local.x<9.53 and local.z<.68 and local.z>-.1

func build(wood: Texture2D,cement: Texture2D,beds: Array) -> void:
	timber = wood
	concrete = cement
	porch()
	practice_plate()
	flower_shelf(beds)
	for i in 12:
		var t := (i+.5)/12.
		var p := Vector3(-10.26+5.88*t,2.794,-lerpf(29.64,30.127,t))
		var frame := Basis(Vector3(1,0,-.487/5.88),Vector3.UP,Vector3.BACK)
		piece(p-Vector3.UP*.183,Vector3(.491,.35,.687-.43*t),INK,frame)
		piece(p-Vector3.UP*.046,Vector3(.484,.092,.706-.43*t),STONE,frame)
	for i in 18:
		var n := 26.+.5*i
		var a := channel(n)
		var b := channel(n+.5)
		var along := a.direction_to(b)
		var side := along.cross(Vector3.UP).normalized()
		var axes := Basis(along,side.cross(along),side)
		var mid := (a+b)*.5
		var w := a.distance_to(b)
		piece(mid-Vector3.UP*.202,Vector3(w+.003,.33,.352),INK,axes)
		for sign_side: float in [-1.,1.]:
			piece(mid+side*sign_side*.149-Vector3.UP*.189,Vector3(w,.374,.067),STONE,axes)
		if i%5==2 or i==17:
			for k in 16:
				piece(a.lerp(b,(k+.5)/16.)-Vector3.UP*.014,Vector3(.012,.027,.236),GRATE,axes)
			for d: float in [-.09,0.,.09]:
				piece(mid+side*d-Vector3.UP*.021,Vector3(w,.02,.012),GRATE,axes)
		else:
			piece(mid-Vector3.UP*.032,Vector3(w-.009,.064,.228),STONE,axes)
			for k: float in [-.183,.183]:
				piece(mid+along*k+Vector3.UP*.001,Vector3(.024,.003,.088),INK,axes)
		if i>=5:
			piece(mid+side*.239-Vector3.UP*.127,Vector3(w-.004,.403,.11),STONE,axes)
	# 계단이 시작되는 자리에서 물길을 따라 꺾인 낮은 화단.
	span(Vector3(-4.93,2.816,-34.96),Vector3(-4.93,2.816,-38.87),.129,.489,STONE)
	for i in 7:
		piece(Vector3(-4.93,3.076,-35.25-.56*i),Vector3(.156,.054,.552),STONE)
	# 두 통 앞에 통풍이 되는 세로살 가림막.
	for x: float in [-3.62,-3.04]:
		for z: float in [-32.59,-34.04]:
			piece(Vector3(x,3.43,z),Vector3(.055,1.52,.055),BOARD)
	for h: float in [2.903,4.103]:
		piece(Vector3(-3.62,h,-33.315),Vector3(.041,.066,1.47),BOARD)
		for z: float in [-32.59,-34.04]:
			piece(Vector3(-3.33,h,z),Vector3(.59,.064,.044),BOARD)
	for z: float in [-32.59,-34.04]:
		for i in 6:
			piece(Vector3(-3.576+.09*i,3.51,z),Vector3(.053,1.305,.042),BOARD)
	for i in 17:
		piece(Vector3(-3.666,3.51,-32.647-.084*i),Vector3(.038,1.304,.05),BOARD)
	piece(Vector3(-3.646,4.19,-33.315),Vector3(.14,.035,1.575),COPPER)
	beds.append(["kaki",-3.55,2.69,-36.76,.78,1.62])
	for i in 38:
		var n := 28.76+i*.262
		var x := maxf(-4.56,channel(n).x+.446)+.068*sin(2.21*i)
		var h := 2.653 if n<34. else 2.689
		beds.append(["ajisai" if i%6 in [1,2] else "sedge",x,h,-n,.97+.24*sin(i*1.29),i*2.36])
		if n>34.9:
			beds.append(["shrub",x+.43,2.69,-n,.46+.077*cos(i),i*1.22])
	finish_parts()
	for child: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		child.visibility_range_end = 64.
		child.visibility_range_end_margin = 6.

func porch() -> void:
	var origin := START+SIDE*DOOR
	piece(origin+FRAME*Vector3(0,-.211,.39),Vector3(2.08,.341,.84),STONE,FRAME)
	for i in 4:
		piece(origin+FRAME*Vector3((i-1.5)*.52,-.022,.409),Vector3(.516,.044,.838),STONE,FRAME)
	var roof := FRAME*Basis(Vector3.RIGHT,.132)
	piece(origin+FRAME*Vector3(0,2.237,.414),Vector3(2.72,.077,.95),BOARD,roof)
	piece(origin+FRAME*Vector3(0,2.289,.442),Vector3(2.807,.038,.994),COPPER,roof)
	piece(origin+FRAME*Vector3(0,2.192,.933),Vector3(2.815,.09,.032),COPPER,FRAME)
	for i in 9:
		piece(origin+FRAME*Vector3((i-4)*.318,2.163,.411),Vector3(.052,.083,.895),BOARD,roof)
	for x: float in [-1.15,1.15]:
		span(origin+FRAME*Vector3(x,1.723,0),origin+FRAME*Vector3(x,2.119,.613),.053,.067,BOARD)

# 나무집 작은 창 아래. 기존 화분을 지나 계단이 좁아지기 전까지 선반을 둔다.
func flower_shelf(beds: Array) -> void:
	var center := START+FRAME*Vector3(8.25,.276,.291)
	for x: float in [-1.019,0.,1.019]:
		for z: float in [-.16,.16]:
			piece(center+FRAME*Vector3(x,-.313,z),Vector3(.063,.603,.066),BOARD,FRAME)
		piece(center+FRAME*Vector3(x,-.066,0),Vector3(.068,.078,.48),BOARD,FRAME)
	for j in 4:
		piece(center+FRAME*Vector3(0,-.021,(j-1.5)*.118),Vector3(2.252,.042,.109),BOARD,FRAME)
	var tubes := {}
	for j in 4:
		var p := center+FRAME*Vector3(-.984+j*.417,.006,.038*sin(j*2.2))
		if j in [1,2]:
			var h := .215 if j==1 else .145
			tube(tubes,p+Vector3.UP*h*.5,h*.65,h,BOARD if j==1 else COPPER)
			tube(tubes,p+Vector3.UP*h,h*.69,.022,INK)
			beds.append(["sedge",p.x,p.y+h,p.z,1.02 if j==1 else .63,j*2.11])
		else:
			beds.append(["bloom",p.x,p.y,p.z,.774+.225*cos(j*1.69),j*2.11])
	var can := center+SIDE*.774
	tube(tubes,can+Vector3.UP*.125,.119,.245,COPPER)
	tube(tubes,can+Vector3.UP*.243,.127,.018,GRATE)
	tube(tubes,can+Vector3.UP*.249,.079,.01,INK)
	for x: float in [-.083,.083]:
		piece(can+FRAME*Vector3(x,.292,0),Vector3(.019,.126,.02),GRATE,FRAME)
	piece(can+Vector3.UP*.354,Vector3(.182,.02,.023),BOARD,FRAME)
	span(can+FRAME*Vector3(.094,.05,0),can+FRAME*Vector3(.342,.266,.052),.041,.041,COPPER)
	piece(can+FRAME*Vector3(.34,.267,.052),Vector3(.05,.091,.092),GRATE,FRAME*Basis(Vector3.BACK,.707))
	finish_tubes(tubes)

# 교실 모퉁이에서 계단 쪽으로 올려다보면 보이는 연습실 안내판.
func practice_plate() -> void:
	load_type()
	var at := Vector3(-3.238,4.267,-26.597)
	var angle := -PI*.5-atan2(.41,8.6)
	var axes := Basis(Vector3.UP,angle)
	piece(at,Vector3(.83,.278,.145),BOARD,axes)
	piece(at+axes.z*.076,Vector3(.79,.24,.016),COPPER,axes)
	letter("練習室",at+axes*Vector3(.102,0,.089),.134,PAPER,angle)
	var tip := at+axes*Vector3(-.328,0,.089)
	piece(tip+axes.x*.089,Vector3(.177,.019,.009),PAPER,axes)
	for side: float in [-1.,1.]:
		span(tip,tip+axes*Vector3(.056,.054*side,0),.011,.018,PAPER)
