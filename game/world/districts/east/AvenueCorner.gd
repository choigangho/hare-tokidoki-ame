extends "res://world/districts/east/AvenueShops.gd"
## 건널목 건너편 샛길 모퉁이. N190·N187·N186·N182·N184 사진에서 읽었다. 높이와 깊이는 추정이다.
## 1층이 차고인 흰 타일 3층 건물(汐見建築設計室, 설계 사무소), 베이지색 4층 건물(あさなぎ新聞店, 신문 보급소),
## 검은 널벽 박공집과 그 앞 주차 칸, 노란 점자 블록, 흰 가드레일이다.
## 동쪽 유료 주차장(うしお不動産 관리)과 그 뒤 벽돌색 5층 건물은 N181·N177·N173에서 읽었다.
## 옛 B2522·B2533·B2534를 헐고 B2532의 앞쪽과 B2521의 북쪽 날개는 새 벽으로 감싼다. 벽 제거는 tools/world/avenue_corner.py가 맡는다.
const TILE_WHITE := "2#dedbd2"
const SIDE_CREAM := "2#d6cba9"
const BEIGE_WALL := "2#cbbba4"
const DARK_BOARD := ["3b312b","352c27","41362f","382f2a"]
const LETTER_GREEN := "3f9a4f"
var gear: HareStreetProps

func build(_world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	gear = HareStreetProps.new()
	gear.name = "CornerGear"
	add_child(gear)
	tile_office()
	beige_block()
	dark_house()
	yard()
	yard_lip(height)
	parking(height)
	brick_tower()
	wall = Transform3D.IDENTITY
	road_mark()
	pavement_marks(height)
	rails_white(height)
	bank_wall()
	road_poles(height)
	gear.finish()
	close("CornerSmall_")

# 벽면 좌표의 볼록한 윤곽을 앞에서 뒤로 밀어낸 덩어리
func extrude(points: Array,front: float,back: float,tint: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := points.size()
	for z: float in [front,back]:
		st.set_normal(Vector3.BACK if z==front else Vector3.FORWARD)
		for i in range(1,n-1):
			for k: int in [0,i,i+1]:
				st.add_vertex(Vector3(points[k].x,points[k].y,z))
	for i in n:
		var a: Vector2 = points[i]
		var c: Vector2 = points[(i+1)%n]
		var u := (c-a).normalized()
		st.set_normal(Vector3(u.y,-u.x,0))
		var q := [Vector3(a.x,a.y,front),Vector3(c.x,c.y,front),Vector3(c.x,c.y,back),Vector3(a.x,a.y,back)]
		for k: int in [0,1,2,0,2,3]:
			st.add_vertex(q[k])
	var mat := part_material(tint).duplicate()
	if mat is BaseMaterial3D:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var body := MeshInstance3D.new()
	body.name = "Extruded"
	body.mesh = st.commit()
	body.material_override = mat
	body.transform = wall
	add_child(body)

# 흰 큰 타일을 붙인 3층 건물. 1층은 기둥 사이로 뚫린 차고다. x는 동쪽 끝에서 샛길 모퉁이로 잰다.
func tile_office() -> void:
	const DEEP := 6.2
	const HIGH := 10.3
	const LIFT := 2.95
	var w := face({"poly":[[316.8,116.2],[325.8,120.3]]},0,4.30)
	low()
	# 위 두 층
	extrude([Vector2(0,LIFT),Vector2(w,LIFT),Vector2(w,HIGH-.25),Vector2(0,HIGH-.25)],0.,-DEEP,SIDE_CREAM)
	b(w*.5,(LIFT+HIGH)*.5-.12,.03,w,HIGH-LIFT-.25,.08,TILE_WHITE)
	b(w*.5,HIGH-.12,-DEEP*.5+.06,w+.16,.24,DEEP+.30,"8a857a")
	b(w+.03,LIFT+.10,-DEEP*.5,.06,.12,DEEP,"8a857a")
	# 타일 줄눈. 창이 있는 두 띠는 비운다.
	var bands := [[LIFT,4.75],[6.25,7.75],[9.15,HIGH-.25]]
	for band: Array in bands:
		var rows := maxi(1,roundi((band[1]-band[0])/.50))
		for k in rows+1:
			b(w*.5,lerpf(band[0],band[1],float(k)/rows),.073,w,.022,.012,"a09c92")
		for i in 17:
			b(w*i/16.,(band[0]+band[1])*.5,.073,.022,band[1]-band[0],.012,"a09c92")
	# 창 띠 둘
	for item: Array in [[4.75,6.25,8],[7.75,9.15,10]]:
		var y: float = (item[0]+item[1])*.5
		b(w*.5,y,.055,w-.16,item[1]-item[0],.05,"39444a")
		for i in int(item[2])+1:
			b(.10+(w-.20)*i/float(item[2]),y,.10,.07,item[1]-item[0],.06,"5a5148")
		for edge: float in [item[0],item[1]]:
			b(w*.5,edge,.10,w-.10,.08,.09,"5a5148")
	b(w*.5,8.70,.09,w-.2,.035,.05,"5a5148")
	# 유리 안쪽에 붙인 초록 글자. 맨 끝 칸은 하늘색 알림 그림이다.
	var pane_w := (w-.20)/8.
	for i in 7:
		b(.10+pane_w*(i+.5),5.50,.085,pane_w-.12,1.26,.01,"cfe3cf")
		block("汐見建築設計室"[i],.10+pane_w*(i+.5),5.50,.10,.86,LETTER_GREEN,8)
	b(.10+pane_w*7.5,5.50,.085,pane_w-.12,1.26,.01,"a9b8c2")
	b(.10+pane_w*7.5,5.62,.093,pane_w-.5,.34,.006,"dfe6ea")
	b(.10+pane_w*7.5,5.10,.093,pane_w-.34,.10,.006,"6a7f8d")
	# 차고 안
	b(w*.5,LIFT-.04,-DEEP*.5,w,.10,DEEP,"6e695f")
	b(w*.5,1.4,-DEEP+.08,w,3.0,.16,"4b463f")
	b(.10,1.4,-DEEP*.5,.20,3.0,DEEP,SIDE_CREAM)
	b(w-.06,1.4,-DEEP*.5,.12,3.0,DEEP,SIDE_CREAM)
	b(w*.5,-.06,-DEEP*.5+.2,w,.24,DEEP+.4,"7d796f")
	b(w*.5,-.06,.20,w+.1,.24,.52,"8a867b")
	b(w*.5,LIFT-.18,.0,w,.40,.30,TILE_WHITE)
	for x: float in [.16,4.35,8.62]:
		b(x,1.4,-.05,.34,2.9,.44,TILE_WHITE)
	b(4.35,1.4,-DEEP*.5,.14,2.9,DEEP-.5,"6a5748")
	# 모퉁이 쪽 갈색 문과 흰 벽
	b(9.28,1.4,-.10,1.24,2.9,.20,TILE_WHITE)
	b(9.12,1.12,.02,.86,2.20,.06,"4a3326")
	for i in 7:
		b(9.12,.22+i*.31,.055,.80,.018,.014,"33231a")
	b(8.80,1.05,.07,.05,.16,.05,"b8b6ab")
	b(9.70,1.55,.02,.20,.42,.03,"e3e0d6")
	b(9.35,2.72,.045,.9,.16,.02,"6f6a60")
	b(.20+2.1,2.05,-DEEP+.20,1.5,1.1,.04,"3c4a52")
	# 차고에 넣어 둔 붉은 스쿠터와 어두운 승합차
	gear.put("scooter",wall*Transform3D(Basis(Vector3.UP,.25),Vector3(3.62,.06,-1.1)),"b54238")
	van("GarageVan",Color("3b4046"),wall*Transform3D(Basis(Vector3.UP,PI),Vector3(2.0,.07,-3.7)))
	van("GarageCar",Color("8b8f8c"),wall*Transform3D(Basis(Vector3.UP,PI),Vector3(6.6,.07,-4.1)))
	gear.put("pot_shrub",wall*Transform3D(Basis.from_scale(Vector3.ONE*1.8),Vector3(-.42,-.04,.42)))
	# 옆벽의 빗물관과 작은 창, 음료 자판기
	gear.pipe([wall*Vector3(w+.10,HIGH-.4,-2.9),wall*Vector3(w+.10,.05,-2.9)],.05,"b7ad92")
	b(w+.02,8.3,-4.2,.05,.9,1.1,"4a5358")
	gear.put("vending",wall*Transform3D(Basis(Vector3.UP,.12),Vector3(w+.62,-.10,.02)),"e8e8e4")
	gear.put("vending_bin",wall*Transform3D(Basis.IDENTITY,Vector3(w+1.28,-.10,-.10)))
	for x: float in [.16,4.35,8.62,8.9,9.3,9.8,10.3,10.8]:
		feet.append(wall*Vector3(x,0,-.02))
	for i in 17:
		feet.append(wall*Vector3(.2+i*.53,0,-1.5))
	garage_odds(w,DEEP,LIFT)
	close("TileOffice_")

# 설계 사무소 차고의 살림(추정): 벽 선반과 도면통, 소화기, 타이어, 천장 등과 전선관, 바닥 선
func garage_odds(w: float,deep: float,lift: float) -> void:
	var odds := HareHouseOdds.new(wall)
	var back := -deep+.17
	# 두 칸의 천장 등과 전선관
	for x: float in [2.2,7.0]:
		for z: float in [-1.5,-4.2]:
			odds.box(Vector3(x,lift-.115,z),Vector3(1.25,.05,.16),"d9d8cf")
			odds.rod(Vector3(x-.58,lift-.155,z),Vector3(x+.58,lift-.155,z),.018,.018,"f4f2e6",8)
		odds.rod(Vector3(x,lift-.10,-.4),Vector3(x,lift-.10,back),.014,.014,"a9a59a",6)
	# 뒷벽 선반: 상자, 공구함, 세워 둔 도면통
	for item: Array in [[.35,1.05],[4.55,1.15],[8.45,1.20]]:
		for k in 3:
			odds.box(Vector3(item[0]+item[1]*.5,.35+k*.62,back+.21),Vector3(item[1],.03,.40),"8f9490")
		for x: float in [.02,item[1]-.02]:
			for z: float in [.03,.39]:
				odds.box(Vector3(item[0]+x,.90,back+z),Vector3(.035,1.80,.035),"6f7471")
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for start: float in [.40,4.60,8.50]:
		for k in 3:
			var x := start
			while x<start+.82:
				var wide := rng.randf_range(.18,.34)
				var high := rng.randf_range(.16,.38)
				var tint: String = ["b08a5a","a67f50","c9c3b2","4f6f86","8a4a3a","5f6b52"][rng.randi()%6]
				odds.box(Vector3(x+wide*.5,.37+k*.62+high*.5,back+.20),Vector3(wide,high,.30),tint)
				odds.box(Vector3(x+wide*.5,.37+k*.62+high*.55,back+.353),Vector3(wide*.45,high*.28,.004),"e4dfd0")
				x += wide+rng.randf_range(.02,.07)
	for i in 5:
		odds.rod(Vector3(5.85+i*.10,.06,back+.22),Vector3(5.82+i*.11,1.0+.12*(i%3),back+.06),.038,.038,["d8d2c0","3f4a52","c9bfa4","8a3b2e","d8d2c0"][i],10)
	# 가운데 벽: 소화기와 표지, 감아 건 호스
	for side: float in [-1.,1.]:
		var x := 4.35+side*.16
		odds.rod(Vector3(x,.12,-1.35),Vector3(x,.52,-1.35),.075,.075,"b5362c",12)
		odds.rod(Vector3(x,.52,-1.35),Vector3(x,.60,-1.35),.055,.022,"b5362c",10)
		odds.box(Vector3(x,.62,-1.33),Vector3(.03,.03,.13),"2f3032")
		odds.box(Vector3(4.35+side*.076,1.35,-1.35),Vector3(.006,.34,.12),"c23b30")
		odds.box(Vector3(4.35+side*.080,1.35,-1.35),Vector3(.006,.28,.03),"efece2")
		# 차가 긁은 자국과 모서리의 노랑 검정 띠
		for k in 6:
			odds.box(Vector3(4.35+side*.176,.30+k*.14,.0),Vector3(.006,.14,.30),("d0a63a" if k%2 else "33322e"))
	# 동쪽 벽: 타이어 넷과 빗자루, 배전함
	for k in 4:
		odds.rod(Vector3(.56,.07+k*.19,-3.05),Vector3(.56,.24+k*.19,-3.05),.30,.30,"2b2c2d",16)
		odds.rod(Vector3(.56,.235+k*.19,-3.05),Vector3(.56,.245+k*.19,-3.05),.17,.17,"77797a",12)
	odds.rod(Vector3(.30,.10,-2.30),Vector3(.23,1.45,-2.36),.013,.013,"b08a5a",6)
	odds.box(Vector3(.31,.12,-2.30),Vector3(.10,.20,.32),"8d7a4a")
	odds.box(Vector3(.25,1.62,-1.30),Vector3(.10,.52,.38),"b9b8ae")
	odds.box(Vector3(.305,1.62,-1.30),Vector3(.006,.46,.32),"c9c8be")
	odds.rod(Vector3(.23,1.88,-1.30),Vector3(.23,lift-.12,-1.30),.014,.014,"a9a59a",6)
	# 바닥의 칸 선, 바퀴 막이, 기름 자국
	for x: float in [.85,3.45,5.35,8.05]:
		odds.box(Vector3(x,.066,-3.3),Vector3(.07,.006,4.2),"c9c7bc")
	for x: float in [2.0,6.6]:
		for s: float in [-.45,.45]:
			odds.box(Vector3(x+s,.11,-5.35),Vector3(.55,.10,.14),"a9a59a")
	# 갈색 문의 손잡이와 문패, 우편함 글자
	odds.rod(Vector3(8.80,1.05,.095),Vector3(8.80,1.05,.14),.016,.016,"c4c2b8",8)
	odds.box(Vector3(9.12,1.62,.066),Vector3(.44,.15,.012),"d9d4c6")
	odds.box(Vector3(9.70,1.68,.040),Vector3(.15,.022,.006),"4a4a46")
	odds.box(Vector3(9.70,1.44,.040),Vector3(.022,.05,.010),"6a6a64")
	odds.done("GarageOdds")
	add_child(odds)
	block("汐見設計",9.12,1.62,.078,.085,"3a3733",3)

# 신문 보급소(추정): 셔터의 골과 얼룩, 모집 종이, 신문 뭉치, 비옷과 배달 구역 지도
func news_odds(w: float,deep: float) -> void:
	var odds := HareHouseOdds.new(wall)
	for k in 25:
		odds.box(Vector3(1.30,.14+k*.092,.118),Vector3(1.94,.010,.012),("8f938f" if k%2 else "a9ada9"))
	odds.paper(Vector3(1.78,1.42,.128),Vector2(.34,.48),93,"efe6b8",.52)
	odds.box(Vector3(.62,1.10,.128),Vector3(.30,.05,.010),"55585a")
	odds.box(Vector3(.62,1.10,.134),Vector3(.24,.022,.006),"2c2e30")
	# 오른쪽 벽 앞의 신문 뭉치. 끈으로 열십자를 묶었다.
	var rng := RandomNumberGenerator.new()
	rng.seed = 94
	for item: Array in [[-2.7,4],[-3.35,6],[-4.0,3]]:
		for k in int(item[1]):
			var at := Vector3(w-.42+rng.randf_range(-.02,.02),.15+k*.165,item[0]+rng.randf_range(-.02,.02))
			odds.box(at,Vector3(.40,.15,.54),["d5d0c2","cbc6b7","dedacd"][rng.randi()%3])
			for j in 3:
				odds.box(at+Vector3(-.201,-.045+j*.045,0),Vector3(.003,.006,.53),"9c978a")
			odds.box(at,Vector3(.408,.156,.018),"3f74a8")
			odds.box(at,Vector3(.018,.156,.548),"3f74a8")
	# 벽걸이의 노란 비옷 셋과 헬멧
	var turned := Basis(Vector3.UP,-PI*.5)
	odds.box(Vector3(w-.17,1.86,-1.9),Vector3(.03,.07,1.5),"7a5a38")
	var side_frame := odds.frame
	odds.frame = wall*Transform3D(turned,Vector3(w-.20,0,-1.9))
	for i in 3:
		odds.cloth(Vector3(-.50+i*.48,.92,.02),Vector2(.44,.88),HareShopDisplay.SHIRT,["d9b23c","cfa732","3f5d7a"][i],.06)
	odds.box(Vector3(-1.75,1.55,.02),Vector3(1.0,.74,.02),"8a6a44")
	odds.box(Vector3(-1.75,1.55,.032),Vector3(.90,.64,.004),"e6e3d4")
	for i in 5:
		odds.box(Vector3(-2.12+i*.18,1.55,.036),Vector3(.010,.60,.002),"9aa7a0")
		odds.box(Vector3(-1.75,1.32+i*.115,.036),Vector3(.86,.009,.002),"9aa7a0")
	for i in 9:
		odds.ball(Vector3(-2.10+fposmod(i*.37,.72),1.29+fposmod(i*.23,.52),.042),Vector3(.013,.013,.010),["c2463a","3f74a8","d9b23c"][i%3])
	odds.frame = side_frame
	for x: float in [4.0,6.5]:
		odds.box(Vector3(x,2.76,-2.3),Vector3(1.25,.05,.16),"d9d8cf")
		odds.rod(Vector3(x-.58,2.72,-2.3),Vector3(x+.58,2.72,-2.3),.018,.018,"f4f2e6",8)
	# 위층 창의 커튼
	for item: Array in [[1.35,3.75,5.35,1.05,"d8cfb4"],[4.75,3.75,5.45,1.25,"b7c3c4"],[1.35,6.55,8.05,1.05,"cbb79a"],[4.75,6.35,8.15,1.35,"d9d6ca"]]:
		var half: float = item[3]*.5-.06
		for s: float in [-1.,1.]:
			for k in 4:
				var x: float = item[0]+s*(half-.035-k*.06)
				odds.box(Vector3(x,(item[1]+item[2])*.5,.214),Vector3(.058,item[2]-item[1]-.16,.006),(Color(item[4]).darkened(.10) if k%2 else Color(item[4])).to_html(false))
	odds.done("NewsOdds")
	add_child(odds)
	block("配達員\n募集",1.78,1.56,.134,.085,"b23a30",4)

# 널벽 집 문가(추정): 창가 살림, 살을 댄 문과 손잡이, 문패, 우편함, 갓등
func board_odds(w: float) -> void:
	var odds := HareHouseOdds.new(wall)
	odds.frost(1.61,2.12,3.60,4.30,.188,1,95,"c9b99a")
	odds.frost(2.18,2.69,3.60,4.30,.188,1,96)
	for i in 5:
		odds.box(Vector3(.22+i*.165,1.05,.19),Vector3(.022,1.98,.012),"4a3c33")
	for y: float in [.35,1.05,1.80]:
		odds.box(Vector3(.55,y,.193),Vector3(.82,.045,.014),"4a3c33")
	odds.box(Vector3(.86,1.0,.205),Vector3(.045,.18,.014),"9a978c")
	odds.rod(Vector3(.86,1.04,.21),Vector3(.86,1.04,.25),.012,.012,"b9b7ae",8)
	odds.plate(Vector3(1.16,1.62,.185))
	odds.box(Vector3(1.24,1.18,.23),Vector3(.30,.22,.12),"7d3a30")
	odds.box(Vector3(1.24,1.30,.235),Vector3(.32,.02,.15),"6a3028")
	odds.box(Vector3(1.24,1.22,.292),Vector3(.20,.022,.004),"2c2422")
	odds.rod(Vector3(.55,2.42,.16),Vector3(.55,2.46,.36),.010,.010,"3a3c3d",6)
	odds.rod(Vector3(.55,2.46,.36),Vector3(.55,2.36,.36),.03,.13,"4f6a5c",14)
	odds.ball(Vector3(.55,2.34,.36),Vector3(.045,.055,.045),"f2ead0")
	odds.done("BoardOdds")
	add_child(odds)
	letter("藤\n江",wall*Vector3(1.16,1.62,.198),.068,"33291f",atan2(wall.basis.z.x,wall.basis.z.z),24.)

func van(title: String,paint_color: Color,at: Transform3D) -> void:
	var body := preload("res://world/roads/KeiVan.gd").new()
	body.name = title
	add_child(body)
	body.build(paint_color)
	body.transform = at

# 베이지색 4층. 서쪽으로 지붕이 비스듬히 낮아진다.
func beige_block() -> void:
	const DEEP := 5.5
	var w := face({"poly":[[326.05,120.3],[333.25,123.65]]},0,4.36)
	low()
	extrude([Vector2(0,2.85),Vector2(w,2.85),Vector2(w,9.6),Vector2(w*.60,12.2),Vector2(0,12.2)],.16,-DEEP,BEIGE_WALL)
	b(w*.30,12.24,-DEEP*.5,w*.60+.10,.10,DEEP+.34,"8d8070")
	# 세로로 골이 진 벽
	for i in 37:
		var x := w*i/36.
		var top := 12.15 if x<w*.60 else lerpf(12.15,9.6,(x-w*.60)/(w*.40))
		b(x,(2.9+top)*.5,.165,.018,top-2.95,.012,"b3a48d")
	for item: Array in [[1.35,3.75,5.35,1.05],[4.75,3.75,5.45,1.25],[1.35,6.55,8.05,1.05],[4.75,6.35,8.15,1.35],[2.55,9.45,10.85,1.15]]:
		pane(item[0]-item[3]*.5,item[0]+item[3]*.5,item[1],item[2],.18,2,"c9c5b8")
		b(item[0],(item[1]+item[2])*.5,.205,item[3]-.12,item[2]-item[1]-.12,.01,"6f8fa3")
	# 위층 창의 낮은 난간과 벽등
	for i in 8:
		b(4.15+i*.172,6.50,.36,.02,.42,.02,"4d463d")
	b(4.75,6.72,.36,1.32,.04,.04,"4d463d")
	for x: float in [2.95,6.5]:
		b(x,8.55,.30,.18,.12,.30,"3e4244")
	# 1층: 셔터 가게와 뚫린 차고
	b(w*.5,1.4,-DEEP+.1,w,3.0,.2,"544c43")
	b(w*.5,-.04,-DEEP*.5+.15,w,.20,DEEP+.3,"7d796f")
	b(w*.5,-.05,.24,w+.1,.24,.50,"8a867b")
	b(w*.5,2.80,.02,w,.30,.32,BEIGE_WALL)
	for x: float in [.15,2.75,5.25,w-.15]:
		b(x,1.4,-.06,.30,2.9,.42,BEIGE_WALL)
	b(2.75,1.4,-DEEP*.5,.12,2.9,DEEP-.4,BEIGE_WALL)
	for x: float in [.05,w-.05]:
		b(x,1.4,-DEEP*.5,.10,2.9,DEEP,BEIGE_WALL)
	shutter(.30,2.30,.08,2.35,"c3c6c2",.02)
	b(1.45,2.68,.24,2.7,.46,.10,"dfe3e6")
	block("あさなぎ新聞店",1.45,2.68,.30,.30,"2f5f9c",6)
	for x: float in [.32,2.58]:
		b(x,2.68,.30,.18,.20,.01,"2f5f9c")
	van("NewsVan",Color("5d6468"),wall*Transform3D(Basis(Vector3.UP,PI),Vector3(4.0,.07,-2.7)))
	for i in 3:
		gear.put("bike_city",wall*Transform3D(Basis(Vector3.UP,1.35),Vector3(5.75+i*.55,.06,-.9)),["a13d35","3f4a52","b8bcbb"][i])
	flag_sign(.02,3.9)
	for i in 23:
		feet.append(wall*Vector3(w*i/22.,0,-.05))
	news_odds(w,DEEP)
	close("NewsBlock_")

# 모서리에서 옆으로 내민 세로 간판
func flag_sign(x: float,y: float) -> void:
	b(x-.36,y+.75,.02,.62,1.9,.14,"e4e6e4")
	b(x-.36,y+.75,.02,.66,1.94,.08,"7d8284")
	for side: float in [-1.,1.]:
		block("新聞\n配達",x-.36,y+.75,.02+side*.085,.36,"2f5f9c",6).rotation.y += 0. if side>0. else PI

# 옛 집 B2521의 북쪽 날개를 감싼 검은 널벽 박공집
func dark_house() -> void:
	const DEEP := 5.3
	const EAVE := 5.95
	const PEAK := 7.55
	var w := face({"poly":[[310.62,107.62],[314.80,109.50]]},0,3.88)
	low()
	extrude([Vector2(-.12,-.5),Vector2(w+.12,-.5),Vector2(w+.12,EAVE),Vector2(w*.5,PEAK),Vector2(-.12,EAVE)],.14,-DEEP,"4a3d34")
	var count := 22
	for i in count:
		var x := (i+.5)*w/count
		var top := lerpf(EAVE,PEAK,1.-absf(x-w*.5)/(w*.5))-.06
		b(x,top*.5,.155,w/count-.018,top,.03,DARK_BOARD[(i*7)%4])
	for i in 26:
		var z := .05-i*.205
		for x: float in [-.135,w+.135]:
			b(x,EAVE*.5,z,.03,EAVE,.187,DARK_BOARD[(i*5)%4])
	# 지붕 두 면과 기와 골
	for side: float in [-1.,1.]:
		var eave := Vector3(w*.5+side*(w*.5+.55),EAVE-.30,0)
		var peak := Vector3(w*.5,PEAK+.10,0)
		var mid := (eave+peak)*.5
		var long := eave.distance_to(peak)
		var turn := wall.basis*Basis(Vector3.BACK,atan2(peak.y-eave.y,peak.x-eave.x))
		piece(wall*Vector3(mid.x,mid.y,-DEEP*.5+.30),Vector3(long,.13,DEEP+1.0),"3a3c3f",turn)
		for i in 23:
			piece(wall*Vector3(mid.x,mid.y+.08,.72-i*.275),Vector3(long,.06,.10),"484b4e",turn)
		bar(Vector3(eave.x,eave.y-.02,.82),Vector3(peak.x,peak.y-.02,.82),.13,"6a4c39")
	b(w*.5,PEAK+.22,-DEEP*.5+.30,.26,.20,DEEP+1.05,"33363a")
	pane(1.55,2.75,3.55,4.35,.17,2,"4d3a2c")
	b(3.35,1.55,.19,.26,.40,.02,"dcdad0")
	b(.55,1.05,.17,.86,2.05,.03,"2c241f")
	gear.pipe([wall*Vector3(w+.02,EAVE-.35,.32),wall*Vector3(w+.02,.05,.24)],.04,"6d6a63")
	for i in 14:
		feet.append(wall*Vector3(w*i/13.,0,.05))
	board_odds(w)
	close("DarkHouse_")

# 주차 칸 북쪽 테두리와 차도 사이의 콘크리트 턱받이. 솟아 보이던 맨땅을 덮고 길 높이로 완만하게 내려간다.
func yard_lip(height: Callable) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var cells := []
	for i in 25:
		var x := lerpf(309.75,314.0,i/24.)
		var row := []
		# 가운데가 길 쪽으로 가장 넓다.
		var reach := .10+.82*pow(sin(PI*clampf((x-309.6)/4.5,0.,1.)),.5)
		for j in 7:
			var y := lerpf(113.42,113.50+reach,j/6.)
			var h: float = height.call(Vector2(x,-y))
			h = h if is_finite(h) else 4.05
			row.append(Vector3(x,maxf(h+.018,[4.158,4.158,4.158,4.158,4.150,4.115][j]) if j<6 else h+.004,-y))
		cells.append(row)
	for i in 24:
		for j in 6:
			for k: Array in [[i,j],[i,j+1],[i+1,j+1],[i,j],[i+1,j+1],[i+1,j]]:
				var p: Vector3 = cells[k[0]][k[1]]
				st.set_uv(Vector2(p.x,-p.z))
				st.add_vertex(p)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = grain
	mat.albedo_color = Color(.74,.76,.76)
	mat.uv1_scale = Vector3.ONE*.6
	mat.roughness = .95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lip := MeshInstance3D.new()
	lip.name = "ParkingLip"
	lip.mesh = st.commit()
	lip.material_override = mat
	add_child(lip)

# 박공집 앞 주차 칸과 珠算 교실 건물의 갈색 골판 옆벽
func yard() -> void:
	var lot_edge := [Vector2(307.85,112.15),Vector2(310.72,107.55),Vector2(314.85,109.45),Vector2(313.05,113.55),Vector2(310.6,113.6)]
	var level := func(p: Vector2) -> float: return lerpf(3.86,4.14,clampf((p.y-107.6)/5.6,0.,1.))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in range(1,lot_edge.size()-1):
		for k: int in [0,i,i+1]:
			var p: Vector2 = lot_edge[k]
			st.set_uv(p)
			st.add_vertex(Vector3(p.x,level.call(p)+.015,-p.y))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = grain
	mat.albedo_color = Color(.40,.39,.37)
	mat.uv1_scale = Vector3.ONE*.6
	mat.roughness = .95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var floor_plate := MeshInstance3D.new()
	floor_plate.name = "ParkingLot"
	floor_plate.mesh = st.commit()
	floor_plate.material_override = mat
	add_child(floor_plate)
	for i in lot_edge.size():
		var p: Vector2 = lot_edge[i]
		var q: Vector2 = lot_edge[(i+1)%lot_edge.size()]
		if i in [0,1]:
			continue
		span(Vector3(p.x,level.call(p)-.10,-p.y),Vector3(q.x,level.call(q)-.10,-q.y),.14,.24,"8f8b80")
	face({"poly":[[310.62,107.62],[314.80,109.50]]},0,3.98)
	low()
	van("LotCar",Color("dfe1df"),wall*Transform3D(Basis(Vector3.UP,PI+.05),Vector3(2.35,.03,2.45)))
	for p: Vector3 in [Vector3(1.7,0,1.2),Vector3(3.0,0,1.2),Vector3(1.7,0,2.4),Vector3(3.0,0,2.4),Vector3(1.7,0,3.7),Vector3(3.0,0,3.7),Vector3(2.35,0,3.9),Vector3(2.35,0,1.0)]:
		feet.append(wall*p)
	# 좁은 집의 동쪽 옆벽: 아래는 갈색 골판, 위는 얼룩진 시멘트
	face({"poly":[[304.42,110.46],[307.72,112.02]]},0,4.14)
	low()
	for i in 34:
		b(-.05,2.15,-.10-i*.18,.07,4.3,.15,["5b4334","523c2f","614838"][(i*5)%3])
	b(-.06,4.33,-3.1,.10,.07,6.1,"3f3530")
	for i in 6:
		b(-.02,6.4,-.6-i*.95,.03,4.2,.012,"5d5a53")
	close("CornerYard_")

# 베이지색 건물 동쪽의 유료 주차장. 옆 벽돌집 이발소의 옆벽은 검붉은 골판이다.
const LOT := [Vector2(333.75,124.1),Vector2(340.9,127.3),Vector2(344.7,119.0),Vector2(339.7,116.7),Vector2(336.2,118.9)]
const LOT_LEVEL := 4.50
func parking(height: Callable) -> void:
	prism(LOT,3.4,LOT_LEVEL,"2#5b5954")
	var w := face({"poly":[[LOT[0].x,LOT[0].y],[LOT[1].x,LOT[1].y]]},0,LOT_LEVEL)
	low()
	# x는 동쪽 끝에서, z는 길 쪽으로 잰다.
	for i in 3:
		b(2.6*i+1.1,.012,-6.0,.10,.012,4.2,"d3d2ca")
	b(3.7,.012,-3.9,5.4,.012,.10,"d3d2ca")
	b(w*.5,-.03,.12,w,.10,.30,"8a867b")
	van("LotVanA",Color("54575b"),wall*Transform3D(Basis(Vector3.UP,PI),Vector3(2.4,.02,-6.0)))
	van("LotVanB",Color("aeb2b3"),wall*Transform3D(Basis(Vector3.UP,PI),Vector3(5.0,.02,-6.1)))
	van("LotVanC",Color("26292c"),wall*Transform3D(Basis(Vector3.UP,PI*.5),Vector3(5.6,.02,-1.6)))
	for p: Vector3 in [Vector3(2.4,0,-4.6),Vector3(2.0,0,-5.4),Vector3(2.8,0,-5.4),Vector3(2.4,0,-6.6),Vector3(5.0,0,-4.7),Vector3(4.6,0,-5.5),Vector3(5.4,0,-5.5),Vector3(4.3,0,-1.6),Vector3(4.9,0,-1.2),Vector3(4.9,0,-2.0),Vector3(5.7,0,-1.2),Vector3(5.7,0,-2.0),Vector3(6.6,0,-1.6)]:
		feet.append(wall*p)
	# 파란 안내판
	for x: float in [6.15,7.45]:
		b(x,1.2,-3.35,.07,2.4,.07,"8d9192")
		feet.append(wall*Vector3(x,0,-3.35))
	b(6.8,2.35,-3.30,2.0,1.35,.05,"234a93")
	b(6.8,2.35,-3.33,2.06,1.41,.04,"d9dcdc")
	block("月極駐車場",6.8,2.72,-3.26,.32,"f0f1ee",6)
	block("うしお不動産",6.8,2.28,-3.26,.27,"f0f1ee",5)
	block("空きあり",6.8,1.90,-3.26,.20,"f3d35a",4)
	close("ParkingLot_")
	# 이발소 옆벽의 골판
	var side := face({"poly":[[344.62,120.42],[341.32,127.42]]},0,LOT_LEVEL)
	low()
	var tall := 6.3
	for i in int(side/.155)+1:
		b(i*.155,tall*.5,.24,.115,tall,.09,["4a3638","43312f","523c3e"][(i*5)%3])
	b(side*.5,tall*.5,.14,side+.1,tall,.12,"3d2f30")
	b(side*.5,tall+.05,.12,side+.2,.12,.42,"3a3331")
	b(side*.62,4.6,.29,.9,.7,.05,"5d6669")
	b(side*.62,4.6,.32,.05,.7,.04,"a9aca8")
	for i in 20:
		feet.append(wall*Vector3(side*i/19.,0,.05))
	# 뒤쪽 끝의 낮은 담과 옆 건물의 갈색 골판 창고
	face({"poly":[[LOT[4].x,LOT[4].y],[LOT[3].x,LOT[3].y]]},0,LOT_LEVEL)
	low()
	b(2.0,.55,-.05,4.2,1.1,.14,"2#8c877b")
	face({"poly":[[LOT[3].x,LOT[3].y],[LOT[2].x,LOT[2].y]]},0,LOT_LEVEL)
	low()
	for i in 34:
		b(.08+i*.16,2.1,-.20,.12,4.2,.10,["4f3d38","46352f","584540"][(i*7)%3])
	b(2.7,4.25,-.20,5.7,.10,.30,"3a3331")
	pane(1.6,2.8,2.4,3.3,-.13,2,"8e8f8a")
	for i in 16:
		feet.append(wall*Vector3(i*.36,0,-.1))
	close("ParkingWall_")

# 주차장 뒤로 보이는 벽돌색 5층 건물. 방위를 네 지점에서 맞췄고 높이는 추정이다.
func brick_tower() -> void:
	const CLAY := "2#9a4e39"
	const HIGH := 15.6
	var foot := [Vector2(345.1,119.9),Vector2(352.0,123.0),Vector2(354.4,116.9),Vector2(347.4,114.0)]
	var w := face({"poly":[[foot[0].x,foot[0].y],[foot[1].x,foot[1].y]]},0,3.9)
	low()
	const DEEP := 6.4
	extrude([Vector2(0,0),Vector2(w,0),Vector2(w,HIGH-2.6),Vector2(w-2.2,HIGH),Vector2(0,HIGH)],0.,-DEEP,CLAY)
	extrude([Vector2(2.1,HIGH),Vector2(5.0,HIGH),Vector2(5.0,HIGH+2.5),Vector2(2.1,HIGH+2.5)],-1.2,-4.6,CLAY)
	b(3.55,HIGH+2.56,-2.9,3.1,.12,3.7,"8a4a38")
	b((w-2.2)*.5,HIGH+.05,-DEEP*.5,w-2.2,.14,DEEP+.16,"8a4a38")
	for k in 6:
		b(w*.5,2.4+k*2.55,.02,w,.10,.06,"8e4833")
	for k in 5:
		var y := 3.9+k*2.35
		for x: float in [1.2,3.4,5.6]:
			if x>5. and k==4:
				continue
			pane(x-.45,x+.45,y,y+1.05,.02,2,"6b4438")
	# 서쪽 옆면의 창과 배관
	var side := face({"poly":[[foot[3].x,foot[3].y],[foot[0].x,foot[0].y]]},0,3.9)
	low()
	for k in 5:
		var y := 3.9+k*2.35
		for x: float in [1.4,3.6]:
			pane(x-.40,x+.40,y,y+.95,.03,2,"6b4438")
	for x: float in [side-.5,.4]:
		b(x,HIGH*.45,.09,.10,HIGH*.88,.10,"8e4833")
	for i in 9:
		b(2.4+i*.32,HIGH-.6+.9,-1.0,.03,.9,.03,"6b5f58")
	b(3.7,HIGH+.75,-1.0,2.7,.04,.04,"6b5f58")
	close("BrickTower_")

# 남쪽 차로의 주황색 속도 숫자. 서쪽으로 오는 차가 읽는다.
func road_mark() -> void:
	var road := get_parent().get_children().filter(func(n: Node) -> bool: return n.get_script()==preload("res://world/roads/EastAvenue.gd"))
	if road.is_empty():
		return
	var at: Vector3 = road[0].point_at(40,-1.55)
	var ahead: Vector3 = (road[0].line[40]-road[0].line[41]).normalized()
	letter("40",at,.95,"b58a42")
	var sign := get_child(-1) as Label3D
	sign.font = gothic
	sign.outline_size = 5
	sign.outline_modulate = sign.modulate
	sign.transform = Transform3D(Basis(ahead.cross(Vector3.UP).normalized()*.80,ahead*3.0,Vector3.UP),at+Vector3.UP*.03)

# 노란 점자 블록과 맨홀 뚜껑
func pavement_marks(height: Callable) -> void:
	var u := Vector2(.907,.4213)
	var n := Vector2(-u.y,u.x)
	var base := Vector2(310.77,121.76)
	var turn := Basis(Vector3(u.x,0,-u.y),Vector3.UP,Vector3(u.y,0,u.x))
	var put_tile := func(t: float,d: float,dots: bool) -> void:
		var p := ground_at(base+u*t+n*d,height)+Vector3.UP*.012
		# 블록마다 바닥 기울기를 따라 눕혀 이웃과 턱이 지지 않게 한다.
		var ahead := ground_at(base+u*(t+.15)+n*d,height)-ground_at(base+u*(t-.15)+n*d,height)
		var back := ground_at(base+u*t+n*(d-.15),height)-ground_at(base+u*t+n*(d+.15),height)
		var lay := turn
		if absf(ahead.y)<.06 and absf(back.y)<.06:
			var up := back.cross(ahead).normalized()
			lay = Basis(ahead.normalized(),up,ahead.normalized().cross(up))
		piece(p,Vector3(.292,.03,.292),["c2a14a","b89a49","c9a850"][absi(int(t*7.))%3],lay)
		if dots:
			for i in 4:
				for j in 4:
					piece(p+lay*Vector3((i-1.5)*.068,.018,(j-1.5)*.068),Vector3(.030,.010,.030),"d3b45e",lay)
		else:
			for j in 4:
				piece(p+lay*Vector3(0,.018,(j-1.5)*.068),Vector3(.26,.010,.024),"d3b45e",lay)
	# 모퉁이 동쪽의 유도선과 건너기 전의 멈춤 자리
	var t := 6.6
	while t<34.6:
		put_tile.call(t,-6.35,false)
		t += .30
	for i in 5:
		for j in 3:
			put_tile.call(5.15+i*.30,-5.85-j*.30,true)
	# 신문 보급소 앞의 밝은 콘크리트 진입판
	for i in 4:
		for j in 2:
			var p := ground_at(base+u*(17.9+i*1.2)+n*(-5.32-j*1.26),height)
			piece(p+Vector3.UP*.002,Vector3(1.19,.03,1.25),["8f8b82","99958b","858178"][(i+j)%3],turn)
	# 서쪽 모퉁이
	for i in 4:
		for j in 2:
			put_tile.call(-3.55-i*.30,-6.2-j*.30,true)
	for item: Array in [[8.9,-5.55,"manhole_plain"],[8.1,-5.15,"lid_hydrant"],[17.2,-5.5,"manhole_plain"]]:
		var p := ground_at(base+u*item[0]+n*item[1],height)
		gear.put(item[2],Transform3D(turn,p+Vector3.UP*.006))

# 차도 쪽 흰 가드레일 두 토막과 붉은 표지 기둥
func rails_white(height: Callable) -> void:
	var u := Vector2(.907,.4213)
	var n := Vector2(-u.y,u.x)
	var base := Vector2(310.77,121.76)
	var masts := {}
	for run: Array in [[6.7,9.5],[11.3,13.7],[30.6,33.4]]:
		var a := ground_at(base+u*run[0]+n*-4.98,height)
		var c := ground_at(base+u*run[1]+n*-4.98,height)
		for p: Vector3 in [a,c]:
			tube(masts,p+Vector3.UP*.42,.062,.88,"dfe0dc")
			tube(masts,p+Vector3.UP*.80,.066,.06,"b8483c")
		for h: float in [.36,.56,.76]:
			span(a+Vector3.UP*h,c+Vector3.UP*h,.055,.055,"e4e5e1")
		for i in 9:
			feet.append(a.lerp(c,i/8.))
	var foot := ground_at(base+u*7.6+n*-5.25,height)
	tube(masts,foot+Vector3.UP*2.05,.034,4.1,"a5483f")
	var look := Basis(Vector3(-u.y,0,-u.x),Vector3.UP,Vector3(-u.x,0,u.y))
	for item: Array in [[.30,.02,"c23b30"],[.24,.026,"e8e6df"],[.20,.032,"c23b30"]]:
		if not masts.has(item[2]+"0"):
			masts[item[2]+"0"] = []
		masts[item[2]+"0"].append(Transform3D(look*Basis(Vector3.RIGHT,PI/2)*Basis.from_scale(Vector3(item[0],item[1],item[0])),foot+Vector3.UP*3.72+look.z*.05))
	piece(foot+Vector3.UP*3.72+look.z*.075,Vector3(.27,.075,.02),"e8e6df",look)
	feet.append(foot)
	var keep := {}
	for tint: String in masts:
		keep[tint.left(6)] = keep.get(tint.left(6),[])+masts[tint]
	finish_tubes(keep,18)

# 남쪽 보도의 전봇대 둘. 샛길 모퉁이의 큰 전봇대(AvenueShops.gd line_pole)에서 전선이 이어진다.
func road_poles(height: Callable) -> void:
	var u := Vector2(.907,.4213)
	var n := Vector2(-u.y,u.x)
	var base := Vector2(310.77,121.76)
	var turn := Basis(Vector3.UP,atan2(u.x,-u.y))
	var frames: Array[Transform3D] = []
	for t: float in [24.4,44.6]:
		var foot := ground_at(base+u*t+n*-4.92,height)
		frames.append(Transform3D(turn,foot))
		feet.append(foot)
	gear.put("pole",frames[0])
	gear.put("pole_trans",frames[0])
	gear.put("pole",frames[1])
	gear.link(frames[0],frames[1])
	var old := ground_at(Vector2(310.3,115.95),height)
	var across := Vector3(-n.x,0,n.y)
	var points: Array = HareStreetProps.ANCHORS["pole"]
	var tops := [[-.82,11.34],[.42,11.34],[.82,11.34],[-.42,10.54],[-.2,10.54],[.42,10.54],[.1,7.4],[.1,7.1],[-.1,6.9]]
	for i in points.size():
		var item: Array = points[i]
		var end: Vector3 = frames[0]*(item[0] as Vector3)
		gear.wire(old+across*float(tops[i][0])+Vector3.UP*float(tops[i][1]),end,.45+.08*(i%3),item[1])

# 돌계단 동쪽 비탈을 받치는 거친 콘크리트 블록 옹벽(N184·N187 북쪽)
func bank_wall() -> void:
	var walk := preload("res://world/districts/east/RailWalk.gd")
	var o: Vector2 = walk.ORIGIN
	var u: Vector2 = walk.AXIS
	var n := Vector2(-u.y,u.x)
	const LOW := 4.75
	const TOP := 8.75
	const FIRST := 21.2
	const LAST := 33.4
	var turn := Basis(Vector3(u.x,0,-u.y),Vector3.UP,Vector3(u.y,0,u.x))
	var lean := turn*Basis(Vector3.RIGHT,-.13)
	var rng := RandomNumberGenerator.new()
	rng.seed = 184
	var spot := func(t: float,d: float) -> Vector2: return o+u*t+n*d
	prism([spot.call(FIRST,18.75),spot.call(FIRST,21.3),spot.call(LAST,21.3),spot.call(LAST,18.75)],LOW-.4,TOP-.02,"2#6f695c")
	var rows := 11
	for r in rows:
		var y := LOW+(r+.5)*(TOP-LOW)/rows
		var d := 18.42+(y-LOW)*.13
		# 모서리는 긴 돌과 짧은 돌을 한 단씩 엇갈려 옆면과 물린다.
		var t := FIRST
		while t<LAST:
			var long := rng.randf_range(.62,.78)
			if t==FIRST and r%2:
				long = .40
			var p: Vector2 = spot.call(t+long*.5,d+rng.randf_range(-.02,.02))
			piece(Vector3(p.x,y,-p.y),Vector3(long-.022,(TOP-LOW)/rows-.02,.34),["2#7d7565","2#726b5c","2#86806f","2#6a6455"][rng.randi()%4],lean)
			t += long
	for i in 6:
		var a: Vector2 = spot.call(lerpf(FIRST-.2,LAST+.1,i/6.),19.05)
		var c: Vector2 = spot.call(lerpf(FIRST-.2,LAST+.1,(i+.99)/6.),19.05)
		span(Vector3(a.x,TOP+.06,-a.y),Vector3(c.x,TOP+.06,-c.y),.50,.16,"2#8b8576")
	# 계단 쪽 옆면
	for r in rows:
		var y := LOW+(r+.5)*(TOP-LOW)/rows
		var d := 18.42+(y-LOW)*.13+(.17 if r%2 else -.17)
		while d<21.9:
			var long := minf(rng.randf_range(.62,.78),21.96-d)
			if d<19. and r%2==0:
				long = .42
			var p: Vector2 = spot.call(FIRST+.13,d+long*.5)
			piece(Vector3(p.x,y,-p.y),Vector3(.30,(TOP-LOW)/rows-.02,long-.022),["2#7d7565","2#726b5c","2#86806f","2#6a6455"][rng.randi()%4],turn)
			d += long
	# 옆면 위의 갓돌
	var near: Vector2 = spot.call(FIRST+.13,19.3)
	var far: Vector2 = spot.call(FIRST+.13,21.9)
	span(Vector3(near.x,TOP+.06,-near.y),Vector3(far.x,TOP+.06,-far.y),.44,.16,"2#8b8576")
