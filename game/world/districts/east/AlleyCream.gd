extends "res://world/districts/east/ShopKit.gd"
## 골목 서쪽 끝(N139·N138)의 크림색 박공집과 그 옆 흰 벽 집의 앞면.
## 좌표는 AlleyRow.gd의 서쪽 끝 벽 좌표와 같고 높이만 FLOOR에서 잰다.
## 창 안쪽에 어렴풋이 보이는 물건과 물때의 자리는 지어냈다. 사진의 벽보는 빈 나무판으로 두었다.
const FLOOR := 14.60
const CREAM := "aaa082"
const LIME := "b4b1a6"
const SILVER := "8b9198"
const SOFFIT := "544a37"
const DARK := Color("191c1b")
const EAVE := 3.75
const FRONT := .134

func build_house(village: Node3D,house: Transform3D) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	wall = house*Transform3D(Basis.IDENTITY,Vector3(0,FLOOR,0))
	begin(139)
	shade(-.2,6.9,EAVE,.8,.75)
	cream_wall()
	tiles()
	door()
	windows()
	pipes()
	eaves()
	done("AlleyCream",70.)
	begin(138)
	shade(6.9,11.0,2.85,.7,.8)
	white_wall()
	done("AlleyWhite",70.)

# --- 크림색 집 ------------------------------------------------------------

func cream_wall() -> void:
	var small := [2.0,3.14,2.32,3.18]
	var wide := [4.60,6.64,2.15,2.98]
	ledge(1.95,3.20,2.26,.75,.85)
	ledge(4.5,6.7,2.05,.9,.75)
	plaster("mortar",[1.42,6.82,-1.2,EAVE],FRONT,CREAM,[small,wide,[3.40,4.32,.60,2.80]])
	plaster("mortar",[-.02,1.42,2.85,EAVE],FRONT-.03,CREAM)
	solid("mortar",.70,2.82,.02,1.44,.06,.17,CREAM)
	# 창 둘레를 두껍게 바른 테두리
	for hole: Array in [small,wide]:
		var c: float = (hole[0]+hole[1])*.5
		var w: float = hole[1]-hole[0]
		for side: float in [-1.,1.]:
			solid("mortar",c+side*(w*.5+.045),(hole[2]+hole[3])*.5,FRONT+.008,.09,hole[3]-hole[2]+.18,.026,"b2a88a",.006)
		for y: float in [hole[2]-.045,hole[3]+.045]:
			solid("mortar",c,y,FRONT+.008,w,.09,.026,"b2a88a",.006)
	# 큰 창 아래로 한 겹 두껍게 바른 허리벽과 콘크리트 굽
	plaster("mortar",[4.46,6.80,-.6,1.72],FRONT+.022,"a0967a")
	solid("mortar",5.63,1.73,FRONT+.010,2.34,.024,.034,"928869",.006)
	solid("mortar",5.63,.04,FRONT+.03,2.34,.22,.05,"8f897b",.012)

# 붉은 갈색, 흰 점박이, 황토색이 섞인 벽돌 타일
func tiles() -> void:
	const TONES := ["56301f","613a27","8f897c","77603a","4a291c","989286","633122","80663e"]
	patch("plain",Vector3(1.42,.78,FRONT+.004),Vector3(1.94,0,0),Vector3(0,.86,0),Color("5f584c"),.3)
	for row in 11:
		var x := 1.42-(.085 if row%2 else 0.)
		while x<3.36:
			var from := maxf(x,1.42)
			var to := minf(x+.162,3.36)
			if to-from>.02:
				solid("plain",(from+to)*.5,.815+row*.078,FRONT+.012,to-from,.070,.016,TONES[dice.randi()%TONES.size()],.004)
			x += .170
	solid("mortar",2.39,1.655,FRONT+.010,1.94,.018,.022,"a3946c",.005)

# 가로로 결이 진 어두운 유리와 회색 판을 끼운 알루미늄 문
func door() -> void:
	const X := 3.86
	patch("plain",Vector3(3.40,.60,FRONT+.002),Vector3(.92,0,0),Vector3(0,2.20,0),DARK,.5)
	for side: float in [-1.,1.]:
		solid("bare",X+side*.45,1.70,FRONT+.03,.05,2.20,.08,SILVER,.004)
		solid("bare",X+side*.385,1.70,FRONT+.036,.070,2.08,.040,"9aa0a6",.004)
	solid("bare",X,2.79,FRONT+.03,.95,.05,.09,SILVER,.004)
	for y: float in [2.70,1.55,.68]:
		solid("bare",X,y,FRONT+.036,.72,.10,.038,"9aa0a6",.004)
	solid("plain",X,1.11,FRONT+.026,.70,.80,.012,"7f868d",.002)
	patch("steel",Vector3(X-.35,1.60,FRONT+.022),Vector3(.70,0,0),Vector3(0,1.06,0),Color("20262a"),.3)
	for i in 40:
		solid("steel",X,1.614+i*.026,FRONT+.025,.70,.012,.007,"353d40",.0025)
	# 둥근 손잡이와 문턱
	stud(Vector3(X+.385,1.52,FRONT+.072),.030,Color("b9b8b2"),"steel")
	solid("bare",X,.60,FRONT+.05,.96,.035,.14,"77756e",.004)
	solid("mortar",X,.50,FRONT+.13,1.04,.18,.30,"85827a",.012)

func windows() -> void:
	glazed(2.0,3.14,2.32,3.18,[["3d4442",.24,.42],["7c776a",.50,.30],["2d3533",.80,.52]])
	glazed(4.60,6.64,2.15,2.98,[["5d6a66",.10,.34],["8b9088",.22,.50],["8a6d2c",.42,.24],["8d4a35",.62,.44],["6f7a77",.78,.30],["3d4945",.92,.55]])
	bars(1.88,3.12,11,2.17,3.34)
	bars(4.52,6.74,19,2.00,3.13)

# 어두운 방 안에 물건 몇 개가 희미하게 비치는 미닫이창
func glazed(x0: float,x1: float,y0: float,y1: float,things: Array) -> void:
	patch("plain",Vector3(x0,y0,FRONT-.002),Vector3(x1-x0,0,0),Vector3(0,y1-y0,0),DARK,.3)
	for item: Array in things:
		var h: float = (y1-y0)*float(item[2])
		solid("plain",lerpf(x0,x1,item[1]),y0+h*.5,FRONT+.004,.11,h,.008,item[0],.003)
	frame((x0+x1)*.5,(y0+y1)*.5,FRONT+.024,x1-x0-.07,y1-y0-.07,[.5],SILVER,"bare",.036)

# 네모난 알루미늄 창살. 아래위로 창보다 길게 나온다.
func bars(x0: float,x1: float,count: int,low: float,high: float) -> void:
	const OUT := .335
	for i in count:
		var x := lerpf(x0,x1,i/(count-1.))
		solid("bare",x,(low+high)*.5,OUT,.026,high-low,.018,["a2a5a7","9a9da0","a8abac"][i%3],.003)
	for y: float in [low+.17,high-.15]:
		solid("bare",(x0+x1)*.5,y,OUT-.020,x1-x0+.05,.046,.020,"969a9d",.003)
		for x: float in [x0+.10,x1-.10]:
			solid("bare",x,y,(OUT+FRONT)*.5-.01,.036,.036,OUT-FRONT-.02,"8b8f92",.003)

func pipes() -> void:
	# 처마에서 꺾여 내려오는 굵은 홈통. 이음매마다 고리가 있고 아래쪽은 새 관이다.
	pipe([Vector3(2.62,4.30,.88),Vector3(2.66,3.98,.84),Vector3(2.98,3.42,.40),Vector3(2.99,3.20,.385),Vector3(2.99,2.05,.385)],.044,"86816f","plain",12,.05)
	pipe([Vector3(2.99,2.08,.385),Vector3(2.99,.72,.385)],.050,"bdb59c","plain",12)
	for p: Vector3 in [Vector3(2.685,3.94,.81),Vector3(2.95,3.47,.44)]:
		solid("plain",p.x,p.y,p.z,.108,.05,.108,"6b6757",.016)
	solid("plain",2.99,2.08,.385,.112,.07,.112,"8f7a4c",.02)
	solid("bare",2.99,1.45,.26,.03,.03,.26,"8d897c",.003)
	# 처마 밑으로 나란히 지나는 관 두 줄과 큰 창을 돌아가는 관
	pipe([Vector3(.0,3.60,.20),Vector3(6.75,3.52,.20)],.026,"a59569","plain",8)
	pipe([Vector3(.0,3.66,.27),Vector3(4.42,3.61,.27)],.020,"9a8a60","plain",8)
	pipe([Vector3(4.42,3.52,.17),Vector3(4.42,1.86,.17),Vector3(4.50,1.80,.17),Vector3(6.72,1.76,.17),Vector3(6.78,1.68,.17),Vector3(6.78,.2,.17)],.024,"b0a071","plain",8,.05)
	for x: float in [4.9,5.7,6.5]:
		solid("plain",x,1.785,.165,.03,.07,.05,"a3946a",.004)
	# 벽의 전선 상자와 창살에 둘둘 감아 둔 전선
	solid("plain",3.62,3.33,FRONT+.03,.15,.24,.06,"625a4a",.008)
	solid("plain",3.62,3.26,FRONT+.065,.07,.07,.03,"3f3b33",.006)
	var line := [Vector3(3.62,3.24,.21),Vector3(3.63,3.10,.24),Vector3(3.58,2.98,.29),Vector3(3.44,2.90,.33),Vector3(3.24,2.89,.36)]
	for i in 15:
		var t := i*TAU/7.
		line.append(Vector3(3.17+cos(t)*(.17-.004*i),2.93+sin(t)*(.055-.001*i),.362+.004*(i%3)))
	pipe(line,.0075,"77766f","plain",6)

# 박공 밑 납작한 처마. 밑면은 때가 타 누런 갈색이고 끝에 어두운 물끊기가 있다.
func eaves() -> void:
	solid("mortar",3.4,EAVE+.02,.42,7.2,.10,.86,SOFFIT,.006)
	solid("wood",3.4,EAVE+.055,.86,7.3,.17,.05,"4d4030",.006)
	solid("mortar",3.4,EAVE-.005,.80,7.2,.035,.05,"4d4332",.004)
	for x: float in [-.2,1.55,3.3,5.05,6.8]:
		solid("mortar",x,EAVE-.032,.42,.018,.012,.84,"4a4130",.003)

# --- 흰 벽 집 -------------------------------------------------------------

func white_wall() -> void:
	const TOP := 2.85
	ledge(7.1,10.7,1.62,1.1,.75)
	plaster("old",[6.90,11.0,-1.6,TOP],.024,LIME,[[7.20,10.60,1.75,2.35]])
	patch("plain",Vector3(7.20,1.75,.026),Vector3(3.4,0,0),Vector3(0,.60,0),DARK,.4)
	# 낡은 나무 창틀. 창문은 네 짝이다.
	for y: float in [1.73,2.37]:
		solid("wood",8.9,y,.075,3.52,.055,.10,"54412d",.005)
	for i in 5:
		solid("wood",7.2+i*.85,2.05,.065,.05,.62,.08,"54412d",.005)
	for i in 4:
		var c := 7.625+i*.85
		for side: float in [-1.,1.]:
			solid("wood",c+side*.19,2.05,.052,.035,.56,.03,"5f4a35",.003)
		pane(c,2.05,.050,.78,.56)
	for x: float in [7.62,9.98,10.3]:
		solid("plain",x,1.90,.030,.10,.26,.006,"4f5a55",.003)
	# 바깥에 못으로 댄 세로 살. 짧고 간격이 고르지 않다.
	for y: float in [1.70,2.36]:
		solid("wood",8.9,y,.165,3.62,.042,.034,"5f4830",.004)
	var x := 7.16
	while x<10.68:
		if x<8.25 or x>9.35:
			solid("wood",x,2.04+dice.randf_range(-.02,.02),.196,.036,.80,.026,["634a30","574129","6b5136"][dice.randi()%3],.004)
		x += .245 if x<8.25 else .155
	# 벽보가 있던 자리의 빈 나무판 두 장
	solid("wood",8.56,1.98,.20,.58,.98,.020,"5a412b",.004)
	solid("wood",9.10,2.00,.214,.52,.94,.020,"664a31",.004)
	for spot: Vector2 in [Vector2(8.31,2.43),Vector2(8.80,2.43),Vector2(8.31,1.53),Vector2(8.88,1.57),Vector2(9.32,2.43),Vector2(9.32,1.57)]:
		stud(Vector3(spot.x,spot.y,.228),.007,Color("8b8a84"),"steel")
	# 벽을 세로로 지나는 이음매
	solid("plain",8.42,1.2,.026,.012,3.2,.006,"7f7c72",.002)
