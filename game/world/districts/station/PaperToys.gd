extends "res://world/buildings/Shop.gd"
## N338. 문 닫은 종이 장난감 가게와 동쪽 차고. 원점은 B2403 남서 모서리.
var pipes := {}

func part_material(tint: String) -> Material:
	var skin := HareRowSkin.of(tint)
	return skin if skin else super.part_material(tint)

func fit(wood: Texture2D,font: FontFile,edges: PackedVector2Array) -> void:
	timber = wood
	typeface = font
	for pt: Vector2 in [Vector2(.06,.67),Vector2(4.11,.67),Vector2(5.12,.34),Vector2(6.89,.34)]:
		var q := to_global(Vector3(pt.x,0,pt.y))
		edges.append(Vector2(q.x,q.z))
	piece(Vector3(2.08,3.22,-2.92),Vector3(4.14,6.68,6.16),"siding_bfb093")
	piece(Vector3(2.08,.46,.18),Vector3(4.14,1.12,.12),"aaa6a0")
	piece(Vector3(2.08,1.05,.24),Vector3(4.14,.068,.09),"64574a")
	piece(Vector3(2.08,6.59,-2.92),Vector3(4.63,.14,7.18),"494744")
	for side: float in [.12,4.05]:
		piece(Vector3(side,3.03,.224),Vector3(.073,6.25,.12),"706355")
	# 2층 미닫이창
	piece(Vector3(2.34,5.67,.208),Vector3(1.98,1.12,.11),"564c45")
	for j in 2:
		piece(Vector3(1.86+.96*j,5.67,.276),Vector3(.908,1.02,.04),"lace")
	piece(Vector3(2.34,5.10,.29),Vector3(2.02,.063,.21),"c1b9aa")
	# 셔터와 계량기
	piece(Vector3(2.48,1.32,.265),Vector3(1.95,2.65,.15),"534e46")
	piece(Vector3(2.48,1.33,.35),Vector3(1.82,2.56,.03),"slat_b0aca1")
	piece(Vector3(2.48,.05,.37),Vector3(1.82,.07,.05),"77756e")
	for x: float in [1.54,3.42]:
		piece(Vector3(x,1.34,.379),Vector3(.074,2.61,.081),"d3cec0")
	HareStreetProps.attach(self,[["cover_box",HareStreetProps.spot(Vector3(.80,1.63,.24)),"cbb98c"],["meter_slim",HareStreetProps.spot(Vector3(1.12,1.64,.24)),"e9d8bf"]])
	piece(Vector3(2.12,3.21,.32),Vector3(4.28,.36,.32),"53483b")
	letter("紙あそび　風の輪",Vector3(2.13,3.21,.49),.19,"f1e6cf")
	for i in 30:
		var x := .341+i*.129
		var dye := "325853" if i%2 else "d7c499"
		piece(Vector3(x,2.73,.75),Vector3(.13,.045,1.09),dye,Basis(Vector3.RIGHT,.29))
		piece(Vector3(x,2.38,1.265),Vector3(.13,.395,.035),dye)
	piece(Vector3(2.21,2.56,1.29),Vector3(3.94,.052,.073),"928779")
	for x: float in [.61,1.73]:
		piece(Vector3(x,.17,.66),Vector3(.16,.37,.65),"86847d")
	piece(Vector3(1.32,.37,.67),Vector3(1.62,.079,.78),"b08a64")
	var pole := Vector3(.34,0,1.07)
	tube(pipes,pole+Vector3.UP*3.34,.129,6.84,"a19f96")
	tube(pipes,pole+Vector3.UP*.84,.149,.89,"d2a338")
	for j in 10:
		var t := j*PI*.2
		piece(pole+Vector3(.15*sin(t),.84,.15*cos(t)),Vector3(.049,.89,.012),"242627",Basis(Vector3.UP,t))
	for h: float in [.34,1.34,3.71,5.42,6.39]:
		tube(pipes,pole+Vector3.UP*h,.154,.093,"4e4a45")
	for j in 4:
		var a := pole+Vector3.UP*(5.4+j*.22)
		for k in range(1,13):
			var u := k/12.
			var b := pole+Vector3(20.*u,5.4+j*.22-2.9*u*(1.-u),-.9*u)
			span(a,b,.024,.024,"292725")
			a = b
	# 차고 위 베란다와 안쪽의 긴 창.
	piece(Vector3(4.164,4.57,-2.16),Vector3(.055,1.69,3.45),"434445")
	for j in 4:
		piece(Vector3(4.20,4.57,-.55-j*.99),Vector3(.063,1.68,.049),"bfb69e")
	piece(Vector3(4.76,3.64,-2.33),Vector3(1.49,.15,5.08),"9b9280")
	piece(Vector3(5.45,4.24,-2.33),Vector3(.097,1.19,5.08),"siding_c2b498")
	piece(Vector3(4.76,4.24,.16),Vector3(1.48,1.19,.11),"siding_c2b498")
	piece(Vector3(5.45,4.86,-2.33),Vector3(.12,.046,5.13),"635749")
	# 차고의 안쪽 창고와 차양
	piece(Vector3(6.45,.005,-2.77),Vector3(4.58,.06,6.4),"apron")
	piece(Vector3(6.45,1.24,-5.32),Vector3(4.58,2.63,1.45),"676257")
	piece(Vector3(6.45,2.69,-5.31),Vector3(4.75,.12,2.12),"555453",Basis(Vector3.RIGHT,.23))
	for i in 13:
		piece(Vector3(6.45,.12+.156*i,-4.05),Vector3(4.58,.135,.082),"b2afa1")
	for x: float in [4.31,6.5,8.62]:
		piece(Vector3(x,1.,-4.11),Vector3(.074,2.07,.084),"726b5d")
	for j in 25:
		var dye := "355651" if j%2 else "dac894"
		piece(Vector3(5.19,2.86,.08-j*.143),Vector3(2.11,.053,.144),dye,Basis(Vector3.BACK,-.25))
		piece(Vector3(6.21,2.5,.08-j*.143),Vector3(.044,.216,.144),dye)
	# 주차 자리 앞의 강철 격자 배수로
	piece(Vector3(4.4,.0,.18),Vector3(8.9,.24,.40),"apron")
	piece(Vector3(2.05,.0,.27),Vector3(4.15,.30,.56),"apron")
	piece(Vector3(4.4,.0,.55),Vector3(8.9,.075,.4),"apron")
	piece(Vector3(6.45,.075,.40),Vector3(4.58,.05,.13),"apron",Basis(Vector3.RIGHT,.5))
	piece(Vector3(6.45,.03,.55),Vector3(4.58,.02,.30),"262826")
	for j in 115:
		piece(Vector3(4.18+.0398*j,.043,.55),Vector3(.009,.014,.29),"8f928d")
	for z: float in [.40,.55,.70]:
		piece(Vector3(6.45,.044,z),Vector3(4.58,.016,.014),"8f928d")
	var car := preload("res://world/roads/KeiVan.gd").new()
	add_child(car)
	car.build(Color("8e8c85"))
	car.transform = Transform3D(Basis(Vector3.UP,PI-.08),Vector3(6.02,.035,-1.46))
	var blue_car := preload("res://world/roads/KeiVan.gd").new()
	add_child(blue_car)
	blue_car.build(Color("7f888f"))
	blue_car.transform = Transform3D(Basis(Vector3.UP,PI+.04),Vector3(7.995,.035,-1.71))
	# 서쪽 점포 전면과 셔터 집 사이의 회색 타일 벽.
	piece(Vector3(-2.29,3.97,.07),Vector3(4.46,8.24,.29),"94a6b4")
	for j in 11:
		piece(Vector3(-2.29,3.28+j*.44,.225),Vector3(4.45,.014,.015),"777976")
	for j in 4:
		piece(Vector3(-.29-j*1.19,5.58,.225),Vector3(.016,5.,.015),"777976")
	for x: float in [-3.48,-2.32,-1.16]:
		piece(Vector3(x,5.21,.25),Vector3(1.16,1.78,.09),"47494a")
		piece(Vector3(x,5.21,.306),Vector3(1.08,1.67,.033),"354350")
	# 2층은 한 창에 세 칸. 아래 간판은 입구 양쪽 기둥과 같은 잔 타일.
	for x: float in [-4.06,-2.9,-1.74,-.58]:
		piece(Vector3(x,5.21,.331),Vector3(.046,1.79,.046),"d0d4d4")
	for y: float in [4.33,6.09]:
		piece(Vector3(-2.32,y,.339),Vector3(3.52,.044,.059),"c2c8c6")
	piece(Vector3(-2.29,3.995,.412),Vector3(4.44,.662,.495),"94a6b4")
	piece(Vector3(-2.29,3.286,.432),Vector3(4.44,.762,.47),"96999a")
	for j in 7:
		piece(Vector3(-2.29,2.964+.104*j,.672),Vector3(4.45,.008,.013),"686767")
	for j in 42:
		piece(Vector3(-4.46+.106*j,3.286,.673),Vector3(.006,.75,.011),"686767")
	letter("渚製本所",Vector3(-1.22,3.34,.701),.24,"292e38")
	piece(Vector3(-2.31,1.38,.261),Vector3(3.86,2.86,.089),"ae9982")
	piece(Vector3(-1.49,1.38,.33),Vector3(1.92,2.7,.086),"25343c")
	for x: float in [-1.94,-1.04]:
		piece(Vector3(x,1.25,.393),Vector3(.852,2.26,.038),"2a3338")
		piece(Vector3(x,1.75,.426),Vector3(.38,.51,.023),"c1bbaa" if x< -1.5 else "b17243")
		piece(Vector3(x,1.74,.44),Vector3(.29,.016,.011),"583b2b")
	for x: float in [-2.37,-1.49,-.61]:
		piece(Vector3(x,1.38,.436),Vector3(.048,2.62,.04),"727476")
	piece(Vector3(-1.56,1.07,.49),Vector3(.21,.035,.087),"b2b0aa")
	piece(Vector3(-3.11,1.69,.336),Vector3(.392,.446,.052),"4f372a")
	piece(Vector3(-3.11,1.69,.372),Vector3(.29,.35,.023),"d7cdb7")
	piece(Vector3(-2.25,2.94,1.021),Vector3(4.06,.104,1.13),"d5be95",Basis(Vector3.RIGHT,.315))
	piece(Vector3(-2.25,2.69,1.542),Vector3(4.06,.223,.068),"c8b58e")
	for x: float in [-4.01,-.115]:
		piece(Vector3(x,1.4,.46),Vector3(.39,2.92,.57),"989da1")
		for j in 28:
			piece(Vector3(x,.05+j*.104,.751),Vector3(.392,.009,.01),"736f69")
		for dx: float in [-.117,0.,.117]:
			piece(Vector3(x+dx,1.46,.751),Vector3(.007,2.91,.01),"777575")
	# 제본소 앞 좁은 벤치와 유리문 손잡이.
	for x: float in [-3.74,-2.84]:
		piece(Vector3(x,.213,.666),Vector3(.071,.386,.248),"52473b")
	piece(Vector3(-3.29,.43,.666),Vector3(1.19,.075,.271),"875839")
	piece(Vector3(-2.36,.046,.48),Vector3(4.23,.09,1.06),"845248")
	finish_parts()
	finish_tubes(pipes,18)
