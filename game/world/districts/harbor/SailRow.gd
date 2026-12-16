extends "res://world/buildings/Shop.gd"
## 원본 base.json B2611~B2621. 항구 윗길과 나란한 축에 투영하고 처마·담만큼 물린 폭.
const Walk := preload("res://player/Walk.gd")
const ORIGIN := Vector3(374.1,0,-115.65)
const LOFT := Vector3(-3.46,3.61,4.58)
const SIDE := Vector3(.934655,0,-.355557)
const SEA := Vector3(.355557,0,.934655)
const LIGHT := "ffe4a7"
const DARK := "493a32"
const BOARD := "77533c"
const TEAK := "a07851"
const GLASS := "55676a"
const FROST := "a7afa3"
const TILE := "454d52"
const METAL := "66716d"
const STONE := "958e82"
const BLUE := "294f66"
const RUST := "ab4c32"
const CLOTH := "ead7ac"
const WHITE := "dbd4bc"
var pipes: Dictionary = {}

func part_material(tint: String) -> Material:
	if tint in [BOARD,TEAK,DARK] and timber:
		return joinery(tint)
	var m := super.part_material(tint) as StandardMaterial3D
	if tint in [GLASS,FROST,CLOTH,LIGHT]:
		m.emission_enabled = true
		m.emission = Color(tint)
		m.emission_energy_multiplier = 1.65 if tint==LIGHT else .14
		m.roughness = .28
	return m

static func floor_at(p: Vector2,ground: float) -> float:
	var v := Vector3(p.x,0,p.y)-ORIGIN
	var x := v.dot(SIDE)-LOFT.x
	var z := v.dot(SEA)-LOFT.z
	if z<-.72 or z>10.56 or x< -1.82 or x>1.82:
		return ground
	# 수국 화분과 재봉대, 뒤쪽 양편 천 진열장의 여유 폭.
	if (x< -1.18 and z>-.04 and z<1.42) or (z>9.65 and absf(x)>1.04):
		return -INF
	if z>-.12 and x>(.77 if z<6.24 else 1.14):
		return -INF
	if z>6.16 and z<9.67 and x< -1.22:
		return -INF
	return LOFT.y+(.095 if z>=-.03 else .014)

func build(roads: Array,walker: Walk) -> void:
	transform = Transform3D(Basis(SIDE,Vector3.UP,SEA),ORIGIN)
	load_type()
	east_corner(roads,walker)
	# 북쪽은 감나무 뒤뜰과 계단 샛길 앞의 돌담을 피한다.
	house(-12.06,-5.02,-4.57,-7.76,3.76,5.39,WHITE,0)
	house(-4.57,-1.99,-5.54,-11.06,3.93,2.92,"978471",1)
	house(1.85,4.72,-4.7,-13.49,3.92,5.84,"bfbea9",2)
	house(5.19,8.5,-4.68,-13.93,3.98,5.28,"829b94",1)
	# 남쪽 두 줄. 처마 아래 시야로 맞은편 조선소를 볼 수 있게 돛 수선소 한 칸은 연다.
	house(-17.79,-13.41,4.54,7.61,3.55,3.01,"aca696",1)
	house(-13.01,-6.05,4.68,8.48,3.61,5.28,"d1bd98",2)
	house(-17.83,-10.37,9.12,15.04,3.4,5.57,"97887b",0)
	house(-10.02,-6.14,9.09,15.34,3.44,3.29,WHITE,1)
	house(-.69,4.17,4.63,15.36,3.69,5.62,WHITE,0)
	house(4.58,8.27,7.87,15.29,3.54,5.39,WHITE,2)
	house(4.55,8.03,4.71,7.36,3.71,2.83,"919589",1)
	loft()
	street()
	finish_parts()
	finish_tubes(pipes)

func house(left: float,right: float,front: float,back: float,floor_y: float,high: float,paint: String,style: int) -> void:
	var w := right-left
	var d := absf(back-front)
	var outward := Vector3.BACK*signf(front-back)
	var c := Vector3((left+right)*.5,floor_y,(front+back)*.5)
	var p := c+outward*d*.5
	piece(c-Vector3.UP*.57,Vector3(w+.025,1.52,d+.025),STONE)
	piece(c+Vector3.UP*(high+.18)*.5,Vector3(w,high-.18,d),paint)
	for x: float in [left+.07,right-.07]:
		piece(Vector3(x,p.y+high*.5,p.z)+outward*.031,Vector3(.115,high,.109),DARK)
	# 1층 미닫이문과 나무 덧살, 2층 빨래 장대
	var count := maxi(2,roundi(w/1.17))
	var bay := (w-.29)/count
	for j in range(count):
		var door := j==(0 if style==1 else count-1)
		var center := p+Vector3.RIGHT*bay*(j-(count-1)*.5)
		var bottom := .195 if door or style==0 else .77
		window(center+Vector3.UP*bottom,outward,bay-.051,2.27-bottom,style!=1 or door)
		if not door and bottom>.7:
			piece(center+Vector3.UP*.473+outward*.04,Vector3(bay-.01,.58,.07),BOARD)
	if high>4.:
		var n := maxi(1,floori(w/2.05))
		for j in range(n):
			window(p+Vector3.RIGHT*w/n*(j-(n-1)*.5)+Vector3.UP*3.24,outward,w/n-.46,1.51,false)
		for x: float in [left+.34,right-.34]:
			var start := Vector3(x,p.y+3.37,p.z)
			span(start,start+outward*.44+Vector3.UP*.48,.033,.043,METAL)
		tube(pipes,p+outward*.43+Vector3.UP*3.85,.022,w-.28,METAL,PI*.5)
		if style==2:
			for j in range(3):
				piece(p+outward*.437+Vector3((j-1)*.57,3.54,0),Vector3(.51,.66+.13*sin(j),.034),[CLOTH,BLUE,"b28b78"][j])
	piece(p+outward*.38+Vector3.UP*2.57,Vector3(w+.15,.092,.91),TILE,Basis(Vector3.RIGHT,.17*outward.z))
	piece(p+outward*.81+Vector3.UP*2.46,Vector3(w+.15,.127,.071),BOARD)
	for j in range(count+1):
		piece(p+Vector3.RIGHT*(j-count*.5)*bay+outward*.35+Vector3.UP*2.458,Vector3(.066,.11,.74),DARK,Basis(Vector3.RIGHT,.17*outward.z))
	roof(c+Vector3.UP*high,w,d,style)
	# 골목 쪽 옆창
	for s: float in [-1.,1.]:
		var axis := Vector3.RIGHT*s
		var center := c+axis*w*.5
		for j in range(floori(d/2.75)):
			var q := center+Vector3.BACK*(j-(floori(d/2.75)-1)*.5)*2.55
			window(q+Vector3.UP*1.29,axis,1.27,.73,true)
			if high>4.:
				window(q+Vector3.UP*3.48,axis,1.55,1.12,false)
		if d>5.:
			for j in range(1,13):
				piece(center+axis*.019+Vector3.UP*(.24+j*.193),Vector3(.038,.031,d),BOARD)
	var pipe := p+Vector3.RIGHT*(w*.5-.068)+outward*.13
	tube(pipes,pipe+Vector3.UP*(high*.5-.17),.047,high+.45,METAL)
	span(pipe+Vector3.UP*(high-.05),pipe+outward*.32+Vector3.UP*(high-.18),.09,.09,METAL)
	tube(pipes,p+outward*.432+Vector3.UP*(high-.18),.065,w+.25,METAL,PI*.5)

func window(base: Vector3,normal: Vector3,w: float,h: float,bars: bool) -> void:
	var axis := Vector3.UP.cross(normal)
	var frame := Basis(axis,Vector3.UP,normal)
	var p := base+Vector3.UP*h*.5
	piece(p+normal*.045,Vector3(w,h,.096),DARK,frame)
	piece(p+normal*.097,Vector3(w-.11,h-.11,.02),FROST if bars else GLASS,frame)
	var n := maxi(2,roundi(w/.132)) if bars else 2
	for j in range(1,n):
		piece(p+normal*.12+axis*w*(float(j)/n-.5),Vector3(.025 if bars else .047,h,.043),BOARD,frame)
	for fraction: float in [.0,.36,1.]:
		piece(base+normal*.119+Vector3.UP*h*fraction,Vector3(w+.025,.047,.065),DARK,frame)

func roof(eave: Vector3,w: float,d: float,style: int) -> void:
	var pitch := minf(.34,2.55/d)
	var ridge := eave+Vector3.UP*(d*.5*pitch)
	var tint := TILE if style!=1 else "496864"
	for s: float in [-1.,1.]:
		var edge := eave+Vector3(0,-.43*pitch,s*(d*.5+.43))
		span(ridge,edge,w+.29,.15,tint)
		var n := ceili(w/.31)
		for j in range(n+1):
			var off := Vector3((w+.22)*(float(j)/n-.5),.084,0)
			span(ridge+off,edge+off,.038,.041,METAL)
	# 박공 벽
	var n := ceili(d/.162)
	for j in range(n):
		var z := d*((j+.5)/n-.5)
		var h := (d*.5-absf(z))*pitch+.09
		piece(eave+Vector3(0,h*.5-.055,z),Vector3(w,h,d/n+.001),BOARD)
	piece(ridge+Vector3.UP*.085,Vector3(w+.37,.151,.184),TILE)

func loft() -> void:
	var c := LOFT
	piece(c+Vector3(0,-.21,-.34),Vector3(4.67,.448,.67),STONE)
	piece(c+Vector3(0,-.525,5.44),Vector3(4.73,1.18,11.),STONE)
	for j in range(22):
		piece(c+Vector3(0,.075,.219+.497*j),Vector3(4.48,.04,.494),TEAK if j%4 else BOARD)
	for s: float in [-1.,1.]:
		var a := c+Vector3.RIGHT*s*2.29
		piece(a+Vector3(0,1.55,5.48),Vector3(.135,3.12,10.96),BOARD)
		for j in range(6):
			piece(a+Vector3(-s*.09,1.57,j*2.16),Vector3(.182,3.15,.18),DARK)
	piece(c+Vector3(0,4.21,5.46),Vector3(4.74,2.52,11.),"839895")
	roof(c+Vector3(0,5.47,5.46),4.74,11.,1)
	window(c+Vector3(0,3.87,-.047),Vector3.FORWARD,3.46,1.18,false)
	piece(c+Vector3(0,3.32,-.147),Vector3(4.62,.826,.14),BLUE)
	letter("汐 見 帆 布",c+Vector3(0,3.33,-.225),.485,CLOTH,PI)
	for j in range(5):
		piece(c+Vector3(0,2.92,2.16*j),Vector3(4.6,.185,.16),DARK)
	# 작업대에 둥글게 만 범포와 천 꾸러미
	piece(c+Vector3(1.57,.913,3.38),Vector3(1.01,.064,4.85),TEAK)
	for j in range(4):
		for x: float in [1.21,1.96]:
			piece(c+Vector3(x,.49,1.12+1.48*j),Vector3(.084,.83,.084),BOARD)
	piece(c+Vector3(1.57,.31,3.38),Vector3(.93,.061,4.8),BOARD)
	for j in range(12):
		var p := c+Vector3(1.55,.392+.099*(j%3),1.62+floori(j/3.)*1.08)
		piece(p,Vector3(.762,.098,.84),[CLOTH,BLUE,RUST,WHITE][(j+floori(j/3.))%4])

	for j in range(3):
		var p := c+Vector3(1.55,1.073,1.21+j*.39)
		tube(pipes,p,.128,.9,CLOTH if j%2 else BLUE,PI*.5)
		tube(pipes,p,.044,.95,TEAK,PI*.5)
		tube(pipes,p,.03,.958,DARK,PI*.5)
		for dx: float in [-.33,.33]:
			tube(pipes,p+Vector3.RIGHT*dx,.13,.026,WHITE,PI*.5)
	for j in range(4):
		tube(pipes,c+Vector3(1.36+j*.213,.943-.08*j,.49),.1,1.68-.16*j,CLOTH if j%2 else RUST)
	for j in range(3):
		piece(c+Vector3(1.84-.81*j,2.455,-.034),Vector3(.786,.85+.065*cos(j),.042),BLUE)
	for j in range(3):
		letter(["帆","布","店"][j],c+Vector3(1.84-.81*j,2.47,-.065),.344,CLOTH,PI)
	var blooms := preload("res://world/buildings/Border.gd").new().build(true)
	for a: Vector3 in [Vector3(-1.71,.095,.49),Vector3(-1.81,.095,.97),Vector3(1.64,.095,10.21),Vector3(-1.75,.095,10.26)]:
		var pot := MeshInstance3D.new()
		pot.mesh = blooms
		pot.position = c+a
		pot.scale = Vector3.ONE*(.84 if a.z<1. else 1.26)
		pot.rotation.y = a.x
		add_child(pot)
	# 작업등과 긴 천장 장선
	for j in range(9):
		piece(c+Vector3((j-4)*.48,2.923,5.47),Vector3(.067,.088,10.94),BOARD)
	for j in range(3):
		var p := c+Vector3(.84,2.452,1.05+j*3.28)
		tube(pipes,p+Vector3.UP*.246,.014,.49,DARK)
		tube(pipes,p,.158,.079,METAL)
		tube(pipes,p-Vector3.UP*.067,.093,.076,LIGHT)
	sewing(c+Vector3(1.51,.948,3.44))
	# 벽에 걸어 둔 천 가방과 염색 견본
	for j in range(2):
		var a := c+Vector3(-2.12,1.91,1.08+2.16*j)
		piece(a,Vector3(.186,.088,1.94),TEAK)
		for k in range(3):
			var p := a+Vector3(.115,0,(k-1)*.578)
			tube(pipes,p,.021,.15,METAL,PI*.5)
			var color: String = [RUST,BLUE,CLOTH,WHITE][(k+j)%4]
			var tall := .394+.07*cos(k+3*j)
			for s: float in [-1.,1.]:
				span(p,p+Vector3(0,-.241,.105*s),.032,.023,WHITE)
			piece(p+Vector3(0,-.214-.5*tall,0),Vector3(.121,tall,.436),color)
			piece(p+Vector3(0,-.213-tall,0),Vector3(.13,.088,.438),TEAK)
			piece(p+Vector3(.064,-.279,.07),Vector3(.008,.055,.094),CLOTH)
	for j in range(4):
		var p := c+Vector3(-1.824,.305+.405*j,7.9)
		piece(p,Vector3(.642,.055,2.41),TEAK)
		for k in range(6):
			var roll := p+Vector3(0,.188,(k-2.5)*.366)
			tube(pipes,roll,.159,.637,[CLOTH,BLUE,RUST,WHITE][(j+k*k)%4],PI*.5)
			tube(pipes,roll,.045,.66,DARK,PI*.5)
	for z: float in [6.68,9.12]:
		piece(c+Vector3(-1.824,.985,z),Vector3(.65,1.82,.048),BOARD)
	# 뒤뜰 쪽 개구부. 아래는 널판, 손잡이 위로 수로가 보인다.
	for j in range(4):
		piece(c+Vector3(0,.214+j*.154,10.948),Vector3(4.52,.146,.089),TEAK)
	for x: float in [-2.12,-.69,.69,2.12]:
		piece(c+Vector3(x,.56,10.871),Vector3(.088,.95,.088),DARK)
	piece(c+Vector3(0,1.044,10.884),Vector3(4.51,.074,.137),BOARD)
	for j in range(3):
		var a := c+Vector3(1.83,.15+j*.43,8.14)
		piece(a,Vector3(.67,.052,3.28),TEAK)
		for k in range(4):
			for layer in range(3):
				var off := Vector3(.021*sin(k+j+layer),.087+.104*layer,(k-1.5)*.814)
				piece(a+off,Vector3(.581,.101,.72),[CLOTH,BLUE,WHITE,RUST][(j+k+layer)%4])
	for z: float in [6.51,9.77]:
		piece(c+Vector3(1.83,.755,z),Vector3(.67,1.35,.047),BOARD)
	piece(c+Vector3(1.83,1.441,8.14),Vector3(.732,.069,3.38),TEAK)
	# 뒤뜰의 낮은 판담. 마루와 바깥 지면의 높이 차만 가린다.
	for j in range(8):
		piece(Vector3(-13.+j*2.,3.21,19.87),Vector3(.103,1.42,.105),DARK)
	for j in range(6):
		piece(Vector3(-6.,2.866+j*.18,19.79),Vector3(14.18,.164,.047),BOARD if j%2 else TEAK)
	for j in range(2):
		var light := OmniLight3D.new()
		light.position = c+Vector3(.84,2.247,1.05+j*3.28)
		light.light_color = Color("ffd7a1")
		light.light_energy = 1.82
		light.omni_range = 3.08
		light.distance_fade_enabled = true
		light.distance_fade_begin = 22.
		add_child(light)

func sewing(at: Vector3) -> void:
	# 팔이 긴 범포용 재봉틀. 바늘 아래에서 작업대 모서리로 원단을 늘어뜨린다.
	var brass := "bb9056"
	piece(at+Vector3(0,.024,0),Vector3(.365,.048,1.14),METAL)
	piece(at+Vector3(-.04,.058,-.3),Vector3(.81,.018,.562),CLOTH)
	piece(at+Vector3(-.456,-.278,-.3),Vector3(.027,.689,.562),CLOTH)
	for z: float in [-.54,-.063]:
		piece(at+Vector3(-.471,-.28,z),Vector3(.006,.658,.012),RUST)
	piece(at+Vector3(0,.233,.322),Vector3(.211,.41,.21),DARK)
	piece(at+Vector3(0,.42,.024),Vector3(.19,.163,.89),DARK)
	piece(at+Vector3(0,.337,-.34),Vector3(.186,.271,.157),DARK)
	for z: float in [-.368,-.307]:
		tube(pipes,at+Vector3(0,.14,z),.009,.179,METAL)
	tube(pipes,at+Vector3(0,.413,.517),.176,.081,METAL,0.,PI*.5)
	tube(pipes,at+Vector3(0,.413,.517),.116,.086,DARK,0.,PI*.5)
	piece(at+Vector3(-.099,.42,.024),Vector3(.014,.045,.31),brass)
	for j in range(8):
		var base := at+Vector3(.289,0,.78+j*.176)
		tube(pipes,base+Vector3.UP*.103,.062,.206,[RUST,CLOTH,BLUE][j%3])
		tube(pipes,base+Vector3.UP*.109,.031,.24,TEAK)
	# 색실 선반과 돛의 재단도
	var rack := LOFT+Vector3(2.138,1.55,3.23)
	piece(rack,Vector3(.071,.807,1.72),DARK)
	for j in range(4):
		var a := rack+Vector3(-.096,.236*(j-1.5),0)
		piece(a,Vector3(.197,.026,1.7),TEAK)
		if j==3:
			break
		for k in range(9):
			if (k+4*j)%7==2:
				continue
			var p := a+Vector3(-.026,.102,.18*(k-4))
			tube(pipes,p,.068,.144,[BLUE,WHITE,RUST,"cb943b","56756b",CLOTH][(k+j*2)%6])
			tube(pipes,p,.035,.179,TEAK)
	var drawing := LOFT+Vector3(2.172,1.622,1.41)
	piece(drawing,Vector3(.054,1.029,1.057),DARK)
	piece(drawing-Vector3.RIGHT*.031,Vector3(.012,.926,.967),BLUE)
	var origin := drawing-Vector3.RIGHT*.042
	var mast := origin+Vector3(0,.344,.012)
	var keel := origin+Vector3(0,-.228,.012)
	piece(origin+Vector3(0,.0015,.012),Vector3(.014,.685,.014),CLOTH)
	for s: float in [-1.,1.]:
		var tip := keel+Vector3(0,.024,s*.371)
		span(tip,mast-Vector3.UP*(.08 if s>0 else .0),.013,.014,CLOTH)
		span(tip,keel,.012,.014,CLOTH)
		span(tip-Vector3.UP*.078,keel-Vector3.UP*.119,.037,.017,CLOTH)

func street() -> void:
	# 1층에는 갈대발과 빗물받이, 통창 앞에는 짧은 남색 차양
	for i in range(2):
		var p := Vector3(-12.06+i*1.69,5.846,4.488)
		tube(pipes,p,.048,1.68,DARK,PI*.5)
		for k in range(32):
			piece(p-Vector3.UP*(.035*k),Vector3(1.645,.031,.019),TEAK if k%3 else BOARD)
		for s: float in [-1.,1.]:
			piece(p+Vector3(.528*s,-.556,-.014),Vector3(.016,1.14,.014),DARK)
	var base := Vector3(1.71,6.023,4.251)
	piece(base,Vector3(4.689,.052,.94),"416364",Basis(Vector3.RIGHT,-.224))
	for i in range(6):
		piece(base+Vector3(.779*(i-2.5),-.247,-.458),Vector3(.774,.274,.032),"416364")
	for s: float in [-1.,1.]:
		var p := base+Vector3(2.2*s,-.574,.382)
		span(p,p+Vector3(0,.456,-.837),.029,.033,METAL)
	var bush := preload("res://world/buildings/Border.gd").new().build(false)
	for i in range(2):
		var p := Vector3(-9.8+1.78*i,3.67,-4.313)
		piece(p,Vector3(1.76,.397,.442),DARK)
		piece(p+Vector3.UP*.294,Vector3(1.745,.256,.343),"a0684c")
		for j in range(4):
			var plant := MeshInstance3D.new()
			plant.mesh = bush
			plant.position = p+Vector3(.414*(j-1.5),.305,0)
			plant.scale = Vector3.ONE*(.637+.07*cos(j))
			plant.rotation.y = 1.47*j
			add_child(plant)

func east_corner(roads: Array,walker: Walk) -> void:
	# coast_lots의 세 집 중 두 채는 좁은 오르막을 향한다. 처마 아래 2.8m를 비운다.
	house(-11.93,-5.44,-15.63,-19.61,4.29,5.55,"cdc3ab",1)
	house(-21.73,-13.63,-16.77,-22.08,5.04,5.73,"a6aaa0",2)
	var turn := Transform3D(Basis(Vector3.UP,-PI*.5),Vector3.ZERO)
	for batches: Dictionary in [pieces,pipes]:
		for tint: String in batches:
			var transforms: Array = batches[tint]
			for i in range(transforms.size()):
				transforms[i] = turn*transforms[i]
	house(11.32,16.74,4.94,14.42,3.97,5.19,"af9b89",0)
	# 길 끝의 기와 담장과 앞쪽 화단
	piece(Vector3(15.04,4.247,.01),Vector3(.296,1.922,9.26),STONE)
	piece(Vector3(15.02,5.178,.01),Vector3(.409,.109,9.33),WHITE)
	for s: float in [-1.,1.]:
		piece(Vector3(15.022+.144*s,5.342,0),Vector3(.369,.084,9.51),TILE,Basis(Vector3.BACK,-.34*s))
	tube(pipes,Vector3(15.022,5.433,0),.082,9.55,TILE,0.,PI*.5)
	for i in range(5):
		piece(Vector3(14.839,4.58,-4.43+i*2.218),Vector3(.148,1.235,.16),STONE)
	for j in range(3):
		piece(Vector3(14.883,4.165+j*.307,.01),Vector3(.021,.014,9.16),METAL)
	var foliage := preload("res://world/buildings/Border.gd").new().build(true)
	for j in range(5):
		var plant := MeshInstance3D.new()
		plant.mesh = foliage
		plant.position = Vector3(14.47,3.966,-1.64+j*.7)
		plant.rotation.y = j*1.43
		plant.scale = Vector3.ONE*(.89+.15*sin(3.15+j))
		add_child(plant)
		walker.pots.append(plant.global_position)
	# 담이 끝나면 돌길 가장자리를 따라 낮은 연석을 잇는다.
	var prev := Vector3(11.92,3.965,-4.32)
	for road: Dictionary in roads:
		var pts: Array = road.pts
		if pts.size()!=33 or walker.point(pts[0]).distance_to(Vector3(386.25,3.74,-120.93))>.02:
			continue
		for i in range(5,26):
			var axis := walker.point(pts[i+1])-walker.point(pts[i-1])
			var center := walker.point(pts[i])+Vector3.UP*(.012+.21*minf(1.,(25-i)/3.))
			var edge := to_local(center-axis.cross(Vector3.UP).normalized()*1.41)
			span(prev-Vector3.UP*.137,edge-Vector3.UP*.137,.151,.368,STONE)
			span(prev+Vector3.UP*.053,edge+Vector3.UP*.053,.172,.051,WHITE)
			prev = edge
		break

func market_office() -> void:
	load_type()
	house(-3.62,3.62,3.326,-3.326,0.,5.94,"b09b80",2)
	piece(Vector3(2.84,.087,3.78),Vector3(1.43,.219,.726),STONE)
	piece(Vector3(2.84,.205,3.78),Vector3(1.44,.056,.73),"c3b899")
	piece(Vector3(1.96,1.62,3.536),Vector3(.192,.538,.077),WHITE)
	letter("事\n務\n所",Vector3(1.96,1.62,3.584),.114,INK,0.,28.)
	piece(Vector3(1.92,1.1,3.584),Vector3(.348,.368,.232),RUST)
	piece(Vector3(1.92,1.199,3.705),Vector3(.27,.035,.02),DARK)
	piece(Vector3(1.92,1.312,3.59),Vector3(.382,.036,.289),RUST,Basis(Vector3.RIGHT,.1))
	piece(Vector3(2.7,2.31,3.537),Vector3(.66,.075,.134),LIGHT)
	# 벽을 따라 놓인 접이식 운반 상자. 출입문 앞은 비워 둔다.
	for i in 4:
		for j in [3,2,1,3][i]:
			var p := Vector3(-2.98+i*.716,.116+j*.23,3.784)
			var tint := BLUE if (i+j)%3 else "6d908c"
			piece(p,Vector3(.65,.221,.453),tint)
			piece(p+Vector3.UP*.111,Vector3(.674,.033,.478),tint)
			piece(p+Vector3.UP*.13,Vector3(.605,.014,.411),DARK)
			piece(p+Vector3(0,.037,.228),Vector3(.155,.043,.012),DARK)
			for dx: float in [-.272,-.212,.212,.272]:
				piece(p+Vector3(dx,0,.232),Vector3(.019,.201,.016),tint)
	# 2층 창틀과 처마 사이에 건 간판.
	piece(Vector3(-.43,2.988,3.414),Vector3(3.46,.44,.114),BLUE)
	letter("朝 霧 港　共 同 荷 捌 所",Vector3(-.43,2.988,3.484),.225,CLOTH,0.,55.)
	finish_parts()
	finish_tubes(pipes)
