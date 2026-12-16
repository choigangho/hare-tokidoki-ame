extends "res://world/districts/hillside/RidgeLaundry.gd"
## B2393. 모퉁이에서 학교 쪽으로 내려갈수록 아랫층이 드러난다.
func dress(house: Dictionary,glass: Material) -> void:
	var a: Array = house.poly[2]
	var b: Array = house.poly[3]
	var uphill := Vector3(float(a[0])-b[0],0.,float(b[1])-a[1]).normalized()
	basis = Basis(uphill,Vector3.UP,uphill.cross(Vector3.UP))
	position = Vector3(a[0],17.571,-float(a[1]))
	# 세탁실의 높은 창과 부엌 창. 턱 아래까지 길이 올라오지 않는 두 칸만 연다.
	panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	window(-8.68,.224,1.31,.485,.33,true)
	window(-11.275,-.218,1.705,1.055,.74,true)
	finish_windows(glass)
	for i in 12:
		piece(Vector3(-9.331+i*.118,.223,.193),Vector3(.017,.548,.021),DARK)
	for h: float in [-.023,.479]:
		piece(Vector3(-8.68,h,.154),Vector3(1.407,.032,.067),ZINC)
	piece(Vector3(-11.275,.484,.192),Vector3(2.016,.06,.431),ZINC,Basis(Vector3.RIGHT,.149))
	for x: float in [-12.091,-10.459]:
		span(Vector3(x,.223,.011),Vector3(x,.456,.332),.032,.034,DARK)
	# 윗창에 이미 걸린 스테인리스 장대는 해발 19.665 m.
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	towel(-1.195,.741,.754,Color("9bb0bb"),Color("314e68"))
	towel(-1.941,.47,.656,Color("eee3cf"),Color("b56447"))
	finish_cloth()
	# 외벽을 따라 내려오는 선홈통과 기초 안으로 굽힌 배수관.
	tube(pipes,Vector3(-9.797,1.19,.113),.044,4.394,ZINC)
	span(Vector3(-9.797,-.995,.113),Vector3(-9.797,-1.11,-.019),.084,.088,ZINC)
	for y: float in [-.832,.659,2.114,3.282]:
		tube(pipes,Vector3(-9.797,y,.113),.05,.035,DARK)
		piece(Vector3(-9.797,y,.039),Vector3(.046,.028,.097),DARK)
	span(Vector3(-9.797,3.372,.113),Vector3(-9.797,3.633,.459),.082,.082,ZINC)
	drain()
	trellis()
	entrance()
	finish_parts()
	finish_tubes(pipes,14)

func drain() -> void:
	# 길이 꺾일 때마다 좁아지는 갓돌의 바깥 선을 따라 측구를 낸다.
	const RIM := [Vector3(-1.4,17.869,.93),Vector3(-1.78,17.858,1.10),
			Vector3(-2.82,17.821,1.089),Vector3(-3.51,17.773,1.083),
			Vector3(-4.705,17.64,1.016),Vector3(-5.213,17.58,1.015),
			Vector3(-6.236,17.43,.95),Vector3(-7.258,17.21,.886),
			Vector3(-8.281,16.95,.821),Vector3(-9.309,16.66,.765),
			Vector3(-10.332,16.36,.7),Vector3(-11.348,16.04,.627),
			Vector3(-11.86,15.95,.635),Vector3(-12.385,15.80,.675)]
	for i in range(1,RIM.size()):
		var a: Vector3 = RIM[i-1]-Vector3(0,position.y,.151)
		var b: Vector3 = RIM[i]-Vector3(0,position.y,.151)
		for z: float in [-.101,.101]:
			var side := Vector3(0,-.045,z)
			span(a+side,b+side,.072,.146,"89877e")
		span(a,b,.147,.029,"353b3c")
		if i in [3,7,10]:
			for j in 10:
				var p := a.lerp(b,.29+.045*j)
				piece(p+Vector3.UP*.024,Vector3(.019,.019,.172),DARK)
	# 경사가 급해지는 끝은 흙받이를 세워 낮은 길 쪽에서도 밑면을 닫는다.
	piece(Vector3(-1.124,-.116,.268),Vector3(.831,1.02,.482),"80786c")
	piece(Vector3(-1.124,.382,.268),Vector3(.886,.081,.517),"a59b87")
	piece(Vector3(-1.124,.423,.268),Vector3(.801,.019,.422),"44352b")
	var herbs := HareBorder.new().build(false,false)
	for i in 3:
		var plant := MeshInstance3D.new()
		plant.mesh = herbs
		plant.position = Vector3(-.862-.254*i,.418,.244+.047*sin(i*2.))
		plant.rotation.y = i*1.82
		add_child(plant)

func trellis() -> void:
	# 통신선과 환기구 사이. 비탈에 맞춰 두 화분을 한 단씩 내려 놓는다.
	var flowers := HareGlory.new()
	add_child(flowers)
	flowers.leaves.rng.seed = 2393
	for row in 2:
		var x := -3.789-row*1.127
		var y := .482-.105*row
		piece(Vector3(x,y-.185,.316),Vector3(1.062,.389,.401),"98634a")
		piece(Vector3(x,y,.316),Vector3(1.098,.069,.429),"bb845b")
		piece(Vector3(x,y+.036,.316),Vector3(1.017,.014,.372),"44362c")
		for i in 5:
			var p := Vector3(x+(i-2)*.209,y+.041,.357)
			var high := 1.988 if row==0 else 1.61
			var slope := .16/(high-p.y)
			span(p,Vector3(p.x,high,.197),.009,.009,"b4966b")
			flowers.climb(p,(high-p.y)*(.858+.132*cos(i*1.672+row)),slope,i+5*row)
		piece(Vector3(x,1.61 if row else 1.988,.197),Vector3(1.117,.024,.026),OAK)
		for side: float in [-.444,.444]:
			piece(Vector3(x+side,1.61 if row else 1.988,.102),Vector3(.025,.026,.215),DARK)
	flowers.finish_vines()
	flowers.finish_parts()
	# 옛 계량기 자리의 끊긴 전선관에 새 계량함과 고정쇠를 잇는다.
	piece(Vector3(-1.88,.74,.105),Vector3(.239,.289,.153),"a5aba2")
	piece(Vector3(-1.88,.781,.189),Vector3(.171,.094,.02),DARK)
	piece(Vector3(-1.88,.781,.202),Vector3(.111,.038,.009),"d4cdb6")
	piece(Vector3(-1.88,.41,.067),Vector3(.03,.421,.051),ZINC)
	piece(Vector3(-1.88,.928,.087),Vector3(.032,.118,.175),ZINC)

func entrance() -> void:
	# 아래 골목 문턱. 내리막 쪽 받침은 기존 우편함보다 위로 올린다.
	var porch := HareStructure.new()
	add_child(porch)
	var outward := Vector3(-.841228,0,.54068).normalized()
	porch.global_transform = Transform3D(Basis(Vector3.UP.cross(outward),Vector3.UP,outward),Vector3(203.81718,15.92,-115.69176))
	porch.piece(Vector3(0,2.339,.395),Vector3(2.164,.052,.831),ZINC,Basis(Vector3.RIGHT,.144))
	porch.piece(Vector3(0,2.261,.802),Vector3(2.186,.079,.037),DARK)
	for side: float in [-.939,.939]:
		porch.piece(Vector3(side,2.284,.376),Vector3(.054,.059,.771),OAK,Basis(Vector3.RIGHT,.144))
		porch.span(Vector3(side,1.972,.014),Vector3(side,2.235,.598),.044,.048,OAK)
	porch.piece(Vector3(0,2.118,.067),Vector3(.388,.16,.138),DARK)
	porch.piece(Vector3(0,2.11,.149),Vector3(.34,.118,.075),"e4dcc3")
	porch.finish_parts()
