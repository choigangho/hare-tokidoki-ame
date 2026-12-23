extends "res://world/districts/east/ShrineSteps.gd"
const BikeCover := preload("res://world/props/BikeCover.gd")
## 학교 옹벽과 마주 보는 골목(LN059)의 집들. N117·N120·N126·N130 사진에서 읽었다.
## 동쪽부터 회색 널벽 집 뒤쪽, 둥근 까치발을 댄 주황 2층집, 푸른 골함석 담, 흰 널벽 별채, 갈색 2층집이다.
## x는 골목 동쪽 끝에서 서쪽으로, z는 골목 쪽으로 잰다. 자리는 tools/world/school_front.py의 ROW와 같다. 뒤쪽은 추정이다.
const ROW_AT := Vector3(285.5,0,-165.6)
const ROW_X := Vector3(-.9581,0,.2864)
const ORANGE := "4#8a5232"
const ORANGE_PLAIN := "2#9a6a4a"
const BLUE_TIN := "6#6f7d8b"
const PLASTER_WHITE := "2#c9c7be"
const GUTTER := "4a3c34"
var gear: HareStreetProps
var ripple: StandardMaterial3D

func build_row(village: Node3D) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	gear = HareStreetProps.new()
	gear.name = "AlleyGear"
	add_child(gear)
	frame(ROW_AT,ROW_X)
	floors()
	grey_back()
	orange_house()
	blue_fence()
	white_shed()
	brown_end()
	row_odds()
	close("AlleyRow_")
	frame(Vector3(253.7,0,-154.9),Vector3(-.9294,0,.3688))
	west_end()
	west_odds()
	close("AlleyWest_")
	gallery()
	close("SchoolGallery_")
	wall = Transform3D.IDENTITY
	alley_pole()
	tall_palm(Vector3(245.3,19.1,-156.9))
	finish_tubes(tubes,12)
	gear.finish()

func hang(key: String,x: float,y: float,z: float,tint := "ffffff") -> void:
	gear.put(key,wall*Transform3D(Basis.IDENTITY,Vector3(x,y,z)),tint)

func pipe_at(points: Array,r: float,tint: String) -> void:
	var line := []
	for p: Vector3 in points:
		line.append(wall*p)
	gear.pipe(line,r,tint)

# 가는 쇠창살 한 가닥
func rod(a: Vector3,c: Vector3,r: float) -> void:
	gear.pipe([wall*a,wall*c],r,"b9bdbf",false)

# 골목 집 창가와 문가의 살림. 이름은 지어냈다.
func row_odds() -> void:
	var odds := HareHouseOdds.new(wall)
	odds.frost(3.36,4.54,19.0,19.71,.108,2,3)
	odds.frost(22.58,23.52,19.19,19.71,-.088,2,5)
	odds.frost(25.39,26.11,19.19,19.71,-.088,1,8)
	odds.frost(32.05,32.95,18.64,19.46,-.532,2,11,"d8c9a2")
	# 주황 집의 미닫이: 젖빛 유리 아래쪽과 안쪽 커튼
	for i in 2:
		var x := 15.31+i*.88
		odds.frost(x-.38,x+.38,18.60,19.82,.098,1,14+i,"e2ddd0")
		odds.box(Vector3(x,18.30,.098),Vector3(.76,.44,.004),"8b8f8c")
		for k in 6:
			odds.box(Vector3(x,18.13+k*.07,.102),Vector3(.74,.012,.006),"a5a9a5")
	odds.rod(Vector3(15.66,18.95,.115),Vector3(15.66,19.10,.115),.012,.012,"d2d4cf",6)
	odds.plate(Vector3(16.80,19.28,.062))
	block_name("浜 岡",Vector3(16.80,19.28,.075),.055)
	# 붉은 문: 테를 두른 판, 편지 구멍, 도어 렌즈
	for item: Array in [[19.16,.72],[18.22,.40]]:
		for y: float in [-.5,.5]:
			odds.box(Vector3(24.12,item[0]+item[1]*y,-.072),Vector3(.60,.018,.012),"923a38")
		for x: float in [-.30,.30]:
			odds.box(Vector3(24.12+x,item[0],-.072),Vector3(.018,item[1],.012),"923a38")
	odds.rod(Vector3(24.12,19.22,-.075),Vector3(24.12,19.22,-.060),.014,.012,"3a2a28",10)
	odds.box(Vector3(24.12,18.545,-.058),Vector3(.24,.026,.008),"6b5428")
	odds.box(Vector3(24.40,19.06,-.072),Vector3(.09,.06,.004),"e9e4d2")
	odds.box(Vector3(24.40,19.075,-.069),Vector3(.075,.018,.003),"c2463a")
	odds.plate(Vector3(24.72,19.22,-.115),Vector2(.24,.10),"d9d4c6")
	block_name("三 枝",Vector3(24.72,19.22,-.10),.060)
	hang("intercom",24.72,18.72,-.12)
	hang("mailbox_old",25.10,18.42,-.12)
	# 회색 널벽 집의 알루미늄 문과 갈색 집의 벽
	odds.door_metal(Vector3(8.42,17.95,.140),.94,-1.)
	hang("intercom",9.12,19.12,.08)
	hang("mailbox",9.42,18.88,.08,"9a4a38")
	odds.crack(Vector3(31.55,19.75,-.545),Vector2(.25,-1.),1.25,21)
	odds.crack(Vector3(33.05,18.58,-.545),Vector2(-.3,-1.),.8,22)
	odds.patch(Vector3(31.35,18.28,-.547),Vector2(.62,.44),23,"9b9a93")
	hang("vent_round",31.75,19.55,-.55)
	odds.plate(Vector3(31.12,18.95,-.216))
	block_name("小 鳥",Vector3(31.12,18.95,-.203),.052)
	odds.done("AlleyOdds")
	add_child(odds)

func west_odds() -> void:
	var odds := HareHouseOdds.new(wall)
	odds.frost(2.07,3.07,17.0,17.70,.158,2,31)
	odds.frost(4.67,6.57,16.83,17.50,.158,3,33,"b9c4cc")
	odds.frost(7.25,10.55,16.40,16.90,.058,5,35)
	odds.door_metal(Vector3(3.86,15.36,.176),.88,1.)
	odds.box(Vector3(3.86,15.62,.178),Vector3(.74,.30,.006),"858d95")
	odds.plate(Vector3(4.50,16.52,.142),Vector2(.24,.10),"d9d4c6")
	block_name("西 尾",Vector3(4.50,16.52,.156),.060)
	hang("intercom",4.50,16.28,.13)
	hang("mailbox",4.92,16.00,.13,"4a6a72")
	odds.crack(Vector3(5.85,16.45,.137),Vector2(.2,-1.),1.05,41,"7d6d48")
	odds.crack(Vector3(4.55,15.80,.137),Vector2(-.1,-1.),.6,42,"7d6d48")
	odds.crack(Vector3(9.6,16.25,.027),Vector2(.35,-1.),1.3,45,"8d8b84")
	odds.patch(Vector3(9.35,15.05,.026),Vector2(.80,.52),46,"b5b3aa")
	odds.done("AlleyWestOdds")
	add_child(odds)

func block_name(words: String,at: Vector3,metres: float) -> void:
	letter(words.replace(" ","\n") if metres<.056 else words,wall*at,metres*1.25,"33291f",atan2(wall.basis.z.x,wall.basis.z.z),24.)

# 집터 바닥과 집 앞 시멘트 바닥
func floors() -> void:
	prism([at(.3,-.05),at(10.9,-.05),at(10.9,-5.0),at(.3,-5.0)],14.0,17.93,"s#6b6860")
	prism([at(10.9,.0),at(18.1,.0),at(18.1,-9.5),at(10.9,-9.5)],12.6,17.93,"s#6b6860")
	prism([at(18.1,-.35),at(26.4,-.35),at(26.6,-11.0),at(18.1,-11.0)],12.6,17.62,"s#77736a")
	# 헐어 낸 집터의 뒤쪽 바닥
	prism([at(9.4,-4.8),at(18.2,-4.8),at(18.2,-12.6),at(9.4,-12.6)],12.4,17.0,"s#6b6860")
	prism([at(18.,-10.),at(26.8,-10.),at(26.8,-12.9),at(18.,-12.9)],12.4,16.9,"s#77736a")
	prism([at(26.4,-.2),at(33.6,-.55),at(33.6,-13.4),at(26.4,-13.4)],12.4,17.2,"s#6b6860")
	for i in 8:
		var x := 18.4+i
		b(x,17.62-.03*i,.05,1.0,.30,.95,["s#7f7b71","s#77736a"][i%2])

# 경사가 한쪽인 기와지붕. 골목 쪽 처마에서 뒤로 올라간다.
func shed_roof(x0: float,x1: float,front: float,back: float,eave: float,peak: float,tint: String,rib: String,pitch := .27) -> void:
	var a := Vector3(0,eave,front)
	var c := Vector3(0,peak,back)
	var length := a.distance_to(c)
	var turn := wall.basis*Basis(Vector3.RIGHT,atan2(peak-eave,front-back))
	var mid := (a+c)*.5+Vector3((x0+x1)*.5,0,0)
	piece(wall*mid,Vector3(x1-x0,.09,length),tint,turn)
	var count := int((x1-x0)/pitch)
	for i in count:
		piece(wall*(mid+Vector3((i+.5)*(x1-x0)/count-(x1-x0)*.5,.06,0)),Vector3(pitch*.36,.05,length),rib,turn)

func ridge_roof(x0: float,x1: float,front: float,back: float,eave: float,peak: float,tint: String,rib: String) -> void:
	var mid := (front+back)*.5
	shed_roof(x0,x1,front,mid,eave,peak,tint,rib)
	shed_roof(x0,x1,back,mid,eave,peak,tint,rib)
	b((x0+x1)*.5,peak+.09,mid,x1-x0+.05,.18,.24,"33373a")

# 회색 널벽 집의 골목 쪽. 낮은 처마 밑에 창과 문, 개수대가 붙어 있다.
func grey_back() -> void:
	const EAVE := 20.35
	b(5.1,(18.85+EAVE)*.5,.02,9.6,EAVE-18.85,.10,BOARD)
	b(5.1,18.25,.03,9.6,1.25,.12,"2#a5a59f")
	prism([at(.3,0.),at(9.9,0.),at(9.9,-4.2),at(.3,-4.2)],17.5,EAVE,BOARD)
	ridge_roof(-.1,11.0,.62,-4.8,EAVE+.02,21.75,TILE,"4a4f53")
	for x: float in [.35,10.0]:
		prism([at(x-.05,-.1),at(x+.05,-.1),at(x+.05,-4.1),at(x-.05,-4.1)],EAVE,20.75,BOARD)
	b(5.4,EAVE-.05,.60,11.2,.14,.12,GUTTER)
	b(5.4,EAVE-.12,.30,11.0,.04,.60,"8f8b80")
	# 튀어나온 창틀. 유리에 비닐을 댔다.
	b(6.55,19.15,.16,2.1,1.10,.24,"9b9e9a")
	pane(5.55,7.55,18.68,19.66,.28,2)
	b(6.05,19.17,.325,.86,.86,.01,"b9c0c2")
	b(7.05,19.17,.325,.86,.86,.01,"aab2b6")
	b(7.72,19.15,.24,.10,1.12,.34,"7a4128")
	b(6.55,18.56,.30,2.2,.05,.36,"c7c8c3")
	# 창살을 댄 작은 창과 개수대
	pane(3.3,4.6,18.95,19.75,.09,2)
	for i in 9:
		b(3.35+i*.15,19.35,.19,.02,.86,.02,"b5b2a6")
	b(3.9,18.35,.42,1.5,.16,.60,"s#8a867b")
	for x: float in [3.35,4.45]:
		b(x,18.08,.42,.18,.40,.5,"s#77736a")
	b(4.2,18.55,.42,.30,.24,.30,"3f8fb5")
	b(3.6,18.52,.40,.24,.20,.24,"b7c94a")
	pipe_at([Vector3(4.75,19.0,.10),Vector3(4.75,18.3,.10),Vector3(5.3,18.15,.16),Vector3(6.3,18.02,.18)],.04,"c9bd97")
	# 알루미늄 문
	b(8.42,18.95,.09,.94,2.02,.05,"a9aca8")
	b(8.42,19.35,.125,.70,1.02,.02,"b7b59c")
	b(8.42,18.35,.125,.70,.62,.02,"8f9490")
	b(8.10,18.92,.16,.10,.05,.06,"d5d6d2")
	hang("vent_round",2.4,19.9,.08)
	hang("ac_slat",1.6,18.0,.30)
	# 문 옆 움푹한 칸
	b(10.4,19.2,-.75,1.1,2.5,.06,"w#6f6e69")
	b(9.93,19.2,-.35,.06,2.5,.85,"w#6f6e69")
	b(10.35,19.75,-.71,.24,.18,.03,"3a3833")
	b(10.25,18.45,-.45,.42,1.0,.45,"8a4a2c")
	tube(tubes,wall*Vector3(10.85,19.15,-.02),.075,2.6,"a7adb2")

# 아래층은 둥근 까치발과 타일 기둥, 위층은 주황 골벽과 초록 난간
func orange_house() -> void:
	const CEIL := 20.42
	# 위층
	prism([at(11.0,0.),at(17.95,0.),at(17.95,-7.2),at(11.0,-7.2)],CEIL,23.35,ORANGE)
	b(14.5,21.9,.03,6.95,2.9,.08,ORANGE_PLAIN)
	ridge_roof(10.6,18.35,.7,-7.9,23.35,25.05,TILE,"4a4f53")
	for x: float in [11.04,17.91]:
		for i in 10:
			var z := -.36-i*.72
			var high := 1.62*(1.-absf(z+3.6)/3.6)
			b(x,23.35+high*.5,z,.08,high,.74,ORANGE)
	pane(12.7,15.3,20.75,22.7,.08,3)
	pane(16.2,17.2,21.4,22.4,.08,2)
	# 처마 위의 난간. 이불(GymBalcony.gd)이 걸리는 자리다.
	b(13.98,20.32,.46,3.75,.10,.98,"6f7f78")
	for y: float in [20.72,21.42]:
		bar(Vector3(12.15,y,.91),Vector3(15.81,y,.91),.035,"3f7d68")
	for i in 19:
		b(12.15+i*.2033,20.9,.91,.02,1.05,.02,"3f7d68")
	for side: float in [12.15,15.81]:
		bar(Vector3(side,21.42,.0),Vector3(side,21.42,.91),.035,"3f7d68")
		bar(Vector3(side,20.4,.88),Vector3(side,22.75,.88),.05,"8b9a94")
	piece(wall*Vector3(13.98,22.85,.55),Vector3(4.1,.03,1.35),"6#5f8f7b",wall.basis*Basis(Vector3.RIGHT,.16))
	# 아래층 천장과 물받이
	b(14.5,CEIL-.06,.18,7.1,.12,1.0,"8f9290")
	b(14.5,CEIL-.02,.70,7.2,.16,.14,GUTTER)
	for x: float in [11.08,18.0]:
		b(x,CEIL-.10,.70,.20,.34,.20,"5a4940")
	pipe_at([Vector3(11.08,20.2,.70),Vector3(11.1,19.95,.45),Vector3(11.12,19.8,.16),Vector3(11.12,17.98,.16)],.045,"6a574c")
	pipe_at([Vector3(18.0,20.2,.70),Vector3(18.02,19.75,.40),Vector3(18.05,19.55,.14),Vector3(18.05,17.8,.14)],.05,"b5ad96")
	# 뒤로 물린 벽과 나무 미닫이 현관
	b(12.75,19.15,-.42,3.3,2.5,.10,PLASTER_WHITE)
	b(12.6,19.02,-.34,2.6,2.16,.08,"5c3b22")
	for i in 4:
		var x := 11.64+i*.64
		b(x,18.75,-.29,.56,1.50,.02,["6b6a5c","7d7a69"][i%2])
		b(x,19.78,-.29,.56,.40,.02,"77786c")
		b(x+.31,19.02,-.27,.05,2.1,.05,"a5692f")
	for y: float in [18.05,18.55,19.54,20.02]:
		b(12.6,y,-.27,2.6,.05,.05,"a5692f")
	b(14.02,19.0,-.30,.22,.42,.12,"7b1f22")
	b(12.7,17.98,-.05,3.2,.10,.75,"s#8f8b80")
	# 까치발: 네모 기둥에서 처마로 휘어 나간다.
	for x: float in [11.25,14.42]:
		b(x,18.45,.02,.26,1.15,.40,"5#23252a")
		b(x,19.45,.02,.26,.95,.38,PLASTER_WHITE)
		for k in 7:
			var t := (k+.5)/7.
			b(x,19.80+t*.58,.02+.24*t*t,.26,.10,.38+.50*t*t,PLASTER_WHITE)
	hang("meter_box",14.72,19.62,.02)
	hang("meter_dial",14.72,19.05,.02)
	b(14.72,19.2,-.03,.42,2.4,.08,"b9b7ad")
	pipe_at([Vector3(14.55,20.3,.05),Vector3(14.55,17.95,.05)],.025,"b9b7ad")
	# 알루미늄 미닫이와 그 옆 흰 벽, 초록 타일 허리벽
	b(16.45,19.15,-.02,3.1,2.5,.10,PLASTER_WHITE)
	b(15.75,18.93,.05,1.86,1.98,.05,"a3a6a3")
	b(15.75,20.08,.052,1.86,.38,.05,"5a5650")
	for i in 2:
		b(15.31+i*.88,18.95,.085,.80,1.82,.02,"4a4f55")
		b(15.31+i*.88,18.55,.10,.80,.04,.02,"b5b8b5")
	for x: float in [14.84,15.75,16.66]:
		b(x,18.93,.095,.05,1.96,.04,"b5b8b5")
	b(15.75,20.33,.13,.44,.09,.12,"d9cf9d")
	b(16.86,19.55,.06,.10,.17,.05,"b9beba")
	b(17.38,18.38,.05,1.18,.92,.06,"5#4d5a4c")
	for i in 5:
		for row in 4:
			if (i*3+row*5)%4<2:
				b(16.95+i*.235+(.1 if row%2 else 0.),18.04+row*.22,.085,.21,.19,.01,["7d8a7b","39453a","9aa595"][(i+row)%3])
	pane(16.93,17.88,18.90,19.62,.05,2)
	b(17.18,19.28,.09,.42,.60,.01,"c9c3d2")
	b(17.2,18.98,.10,.36,.12,.01,"8a6a48")
	pipe_at([Vector3(11.4,20.22,.10),Vector3(14.6,20.17,.10),Vector3(17.9,20.13,.10)],.035,"d0c9b4")
	hang("meter_box",17.98,19.35,.03)
	# 옆면 아래는 푸른 골함석
	prism([at(17.9,.02),at(18.02,.02),at(18.02,-7.2),at(17.9,-7.2)],14.0,CEIL,BLUE_TIN)
	b(17.99,22.1,-3.4,.06,.75,.85,"d5d6d2")
	b(18.02,22.1,-3.4,.05,.62,.70,PANE)
	b(18.05,22.62,-3.4,.32,.05,1.15,"6d4a35")

# 골함석 담과 그 안쪽의 푸른 박공 헛간
func blue_fence() -> void:
	b(20.95,18.75,-.88,2.75,2.35,.05,BLUE_TIN)
	b(18.8,18.65,-.92,1.15,2.1,.05,"6#66737f")
	b(19.47,18.6,-.80,.10,2.1,.10,"6b4a34")
	b(20.2,19.93,-.86,4.3,.05,.09,"59646f")
	for i in 14:
		var z := -2.1
		var x := 18.15+i*.30
		var high := 20.15+.95*(1.-absf(x-20.2)/2.2)
		b(x,(17.5+high)*.5,z,.31,high-17.5,.05,"6#77858f")
	shed_roof(18.1,20.2,-2.05,-6.5,20.6,20.6,"6#7f8b93","6f7b83",.4)
	b(20.2,17.72,-.62,4.2,.18,.30,"6d5a42")

# 흰 널벽 별채: 함석지붕, 창살 창 둘, 붉은 문
func white_shed() -> void:
	const EAVE := 19.95
	b(24.3,18.75,-.18,3.8,EAVE-17.5,.10,"w#bfbfba")
	prism([at(22.4,-.2),at(26.2,-.2),at(26.2,-4.6),at(22.4,-4.6)],14.0,EAVE,"w#b5b5b0")
	shed_roof(22.1,26.5,.35,-2.2,EAVE+.02,21.15,"6#7c736b","6b625b",.12)
	shed_roof(22.1,26.5,-5.0,-2.2,EAVE+.02,21.15,"6#7c736b","6b625b",.12)
	b(24.3,21.2,-2.2,3.6,.10,.30,"5a3a2c")
	b(24.3,EAVE-.06,.36,4.5,.12,.07,"3f322b")
	for x: float in [22.48,26.18]:
		prism([at(x-.05,-.4),at(x+.05,-.4),at(x+.05,-4.4),at(x-.05,-4.4)],EAVE,20.5,"w#b5b5b0")
	for item: Array in [[23.05,1.0],[25.75,.78]]:
		b(item[0],19.45,-.11,item[1],.58,.04,"2e2b27")
		for i in 9:
			b(item[0]-item[1]*.5+item[1]*(i+.5)/9.,19.42,-.04,.035,.74,.035,"5b4632")
		for y: float in [19.12,19.70]:
			b(item[0],y,-.05,item[1]+.12,.05,.05,"5b4632")
	b(24.12,18.68,-.11,.86,2.02,.05,"6b1f22")
	b(24.12,18.68,-.085,.76,1.92,.02,"7b2a2a")
	b(24.12,18.55,-.07,.30,.09,.02,"b59a55")
	b(24.12,17.92,-.07,.46,.22,.02,"3f2323")
	b(23.80,18.62,-.05,.07,.07,.07,"c9c6ba")
	hang("meter_gas",22.75,17.75,-.12)
	hang("heater",23.36,18.05,-.12)
	pipe_at([Vector3(22.42,19.9,.0),Vector3(22.42,17.7,.0)],.04,"9fa3a2")
	hang("meter_box",24.98,19.12,-.12)
	b(24.72,18.95,-.12,.20,.11,.02,"a4622c")
	hang("vent_hood",25.25,19.72,-.12)

# 널빤지 담과 자전거, 골목보다 낮은 터에 선 갈색 2층집
func brown_end() -> void:
	bike_nook()
	# 갈색 2층집
	prism([at(28.9,-.62),at(34.0,-.95),at(33.8,-13.),at(28.9,-13.)],13.4,22.6,"4#5d3a28")
	ridge_roof(28.5,34.3,.0,-13.6,22.6,25.0,TILE,"4a4f53")
	for x: float in [28.95,33.85]:
		for i in 18:
			var z := -1.0-i*.68
			var high := 2.2*(1.-absf(z+6.8)/6.4)
			if high>0.:
				b(x,22.6+high*.5,z,.08,high,.70,"4#5d3a28")
	dark_porch()
	b(32.4,18.6,-.62,2.8,2.9,.14,"2#8f8e88")
	pane(32.0,33.0,18.6,19.5,-.55,2)
	# 위층 창과 흰 난간, 벽 모서리의 대나무 화분(N139)
	pane(31.2,33.0,20.75,22.05,-.62,2,"d5d6d2")
	for i in 14:
		b(31.1+i*.154,20.85,-.32,.02,.85,.02,"e0e0da")
	for y: float in [20.45,21.27]:
		b(32.1,y,-.32,2.1,.04,.04,"e0e0da")
	b(32.0,19.05,-.54,.34,.20,.02,"2f6b4a")
	pipe_at([Vector3(33.2,22.4,-.55),Vector3(33.2,17.2,-.55)],.06,"c9c6ba")

# 갈색 집 현관(N132 h135): 두꺼운 콘크리트 차양과 기둥, 어두운 무늬 유리를 끼운 갈색 알루미늄 미닫이
func dark_porch() -> void:
	const STONE := "2#857d6c"
	const BRONZE := "3e362d"
	# 차양은 골목 위로 나오고 밑면은 그늘에 때가 탔다.
	b(31.0,20.22,-.18,4.5,.24,1.34,"2#8b8371")
	b(31.0,20.09,-.18,4.4,.03,1.26,"2#565249")
	b(31.0,20.37,-.16,4.62,.06,1.42,"4b3a2d")
	b(31.0,20.33,.53,4.62,.09,.05,"5c4632")
	b(30.0,19.93,-.32,2.5,.30,.24,STONE)
	for x: float in [28.94,31.12]:
		b(x,18.72,-.36,.26,2.75,.30,STONE)
	b(30.03,17.52,-.40,1.95,.20,.42,"s#77736a")
	# 문틀과 두 짝, 위쪽 고정창 셋
	b(30.03,18.70,-.55,1.94,2.20,.04,"1b1d1d")
	for x: float in [29.09,30.97]:
		b(x,18.70,-.46,.06,2.20,.10,BRONZE)
	for y: float in [17.64,19.42,19.79]:
		b(30.03,y,-.46,1.94,.06,.10,BRONZE)
	for x: float in [29.72,30.02]:
		b(x,19.61,-.46,.035,.34,.06,BRONZE)
	wet_glass(29.12,30.94,19.45,19.77,-.47)
	for i in 2:
		var x := 29.57+i*.92
		var z := -.47+.05*i
		wet_glass(x-.44,x+.44,17.70,19.36,z-.01)
		for side: float in [-.44,.44]:
			b(x+side,18.52,z,.05,1.74,.035,"4b4136")
		for y: float in [17.70,18.42,19.36]:
			b(x,y,z,.90,.05 if y!=18.42 else .09,.035,"4b4136")
		# 바깥쪽 가장자리에만 세로 살이 몰려 있다.
		for k in 4:
			b(x+(-.34+k*.075 if i==0 else .34-k*.075),18.52,z+.022,.016,1.66,.014,"4b4136")
	# 젖은 듯 울퉁불퉁한 유리에 비친 안쪽 물건
	for item: Array in [[29.70,18.02,.16,.30,"2c4a5a"],[29.92,17.96,.20,.36,"5a201c"],[30.42,18.10,.22,.26,"3b3f42"],[30.62,18.85,.20,.42,"33302b"]]:
		b(item[0],item[1],-.4745 if item[0]<30.03 else -.4245,item[2],item[3],.003,item[4])
	b(29.62,18.55,-.445,.15,.035,.006,"d9d6cc")
	# 등 둘과 전선관, 물받이
	for x: float in [30.10,30.36]:
		b(x,19.90,-.17,.24,.10,.10,"d8b45a")
	b(30.23,19.97,-.17,.56,.04,.12,"7b7466")
	b(28.94,19.75,-.17,.09,.18,.09,"8b8168")
	b(28.94,19.72,-.12,.06,.11,.04,"d8c78e")
	pipe_at([Vector3(28.82,19.86,-.18),Vector3(29.6,19.98,-.18),Vector3(31.2,20.02,-.18),Vector3(31.30,19.9,-.16),Vector3(31.30,17.4,-.16)],.022,"8f8c82")
	pipe_at([Vector3(28.72,20.15,.30),Vector3(28.72,19.98,.02),Vector3(28.74,19.80,-.10),Vector3(28.74,17.3,-.10)],.036,"372f29")
	b(28.74,18.42,-.10,.11,.07,.11,"b5532f")

# 물결무늬가 든 어두운 유리. 안은 비치지 않고 바깥 빛만 흔들려 비친다.
func wet_glass(x0: float,x1: float,y0: float,y1: float,z: float) -> void:
	if ripple==null:
		var noise := FastNoiseLite.new()
		noise.seed = 135
		noise.frequency = .07
		var relief := noise.get_seamless_image(256,256)
		relief.convert(Image.FORMAT_RGBA8)
		relief.bump_map_to_normal_map(16.)
		relief.generate_mipmaps(true)
		ripple = StandardMaterial3D.new()
		ripple.albedo_color = Color("23272a")
		ripple.roughness = .16
		ripple.metallic_specular = .75
		ripple.normal_enabled = true
		ripple.normal_texture = ImageTexture.create_from_image(relief)
		ripple.uv1_scale = Vector3.ONE*3.4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [Vector2(x0,y0),Vector2(x1,y0),Vector2(x1,y1),Vector2(x0,y1)]
	for k: int in [0,2,1,0,3,2]:
		st.set_normal(wall.basis.z)
		st.set_uv(Vector2(pts[k].x,-pts[k].y))
		st.add_vertex(wall*Vector3(pts[k].x,pts[k].y,z))
	st.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = "WetGlass"
	node.mesh = st.commit()
	node.material_override = ripple
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

# 갈색 집 동쪽의 자전거 자리(N132 h090): 비치는 골판 차양, 군데군데 벗겨진 벽, 기댄 널빤지
func bike_nook() -> void:
	const RUST := "4a3528"
	# 기존 집의 널벽(-0.72) 바로 앞에 사진의 벗겨진 벽을 세운다.
	const BACK := -.70
	# 안쪽 낮은 집: 때 탄 크림색 벽과 푸른 기와
	b(27.6,18.35,BACK-.01,2.6,2.50,.08,"2#8d8a82")
	worn_wall(26.32,28.86,17.2,19.6,BACK+.035)
	shed_roof(26.35,28.88,BACK+.38,-3.6,19.66,20.55,"39424f","4a5563",.24)
	b(27.6,19.62,BACK+.40,2.5,.09,.08,GUTTER)
	b(28.30,18.85,BACK+.055,.86,.70,.03,"2a2622")
	# 갈대발을 댄 창 앞의 가는 나무 창살
	b(28.12,18.88,BACK+.066,.46,.62,.012,"7a6446")
	for i in 11:
		b(28.12,18.60+i*.056,BACK+.074,.46,.008,.006,"4d3d2a")
	for i in 9:
		b(27.93+i*.093,18.85,BACK+.10,.026,.80,.026,"46342a")
	for x: float in [27.86,28.74]:
		b(x,18.85,BACK+.09,.05,.86,.05,"4f3b2c")
	for y: float in [18.46,19.24]:
		b(28.30,y,BACK+.09,.94,.05,.05,"4f3b2c")
	for x: float in [27.55,28.8]:
		b(x,18.40,BACK+.06,.08,2.40,.05,"5a4433")
	# 흐린 유리를 끼운 알루미늄 문(N128 h135)
	b(26.86,18.45,BACK+.05,.78,1.98,.03,"a3a7a6")
	b(26.86,18.86,BACK+.07,.68,.98,.012,"b4bfba")
	b(26.86,17.94,BACK+.07,.68,.76,.012,"3a3f3e")
	# 창 밑을 지나는 회색 수도관과 꼭지, 계량기 함
	pipe_at([Vector3(27.42,18.12,BACK+.12),Vector3(27.42,18.30,BACK+.12),Vector3(28.78,18.36,BACK+.12),Vector3(28.78,17.5,BACK+.12)],.022,"7f8587")
	pipe_at([Vector3(27.58,18.31,BACK+.12),Vector3(27.58,18.05,BACK+.14)],.018,"7f8587")
	b(28.66,19.12,BACK+.12,.20,.30,.10,"9aa3a6")
	# 녹슨 각관 틀에 얹은 반투명 골판
	const LOW := 19.42
	const HIGH := 19.86
	for x: float in [26.62,28.62]:
		bar(Vector3(x,17.2,-.02),Vector3(x,LOW+.12,-.02),.05,RUST)
		bar(Vector3(x,LOW,.34),Vector3(x,HIGH,BACK+.08),.05,RUST)
		bar(Vector3(x,LOW-.42,-.02),Vector3(x,LOW+.06,.28),.032,RUST)
	for t: float in [.0,.5,.96]:
		bar(Vector3(26.4,lerpf(LOW,HIGH,t)+.04,lerpf(.34,BACK+.08,t)),Vector3(28.76,lerpf(LOW,HIGH,t)+.04,lerpf(.34,BACK+.08,t)),.045,RUST)
	clear_sheet(26.34,28.80,LOW+.08,HIGH+.08,.42,BACK+.04)
	# 길가에 기댄 널빤지와 널담
	for item: Array in [[26.46,.05,1.70,"4#6f5238"],[26.64,.02,1.62,"4#57483a"],[26.80,-.02,1.74,"4#7a6146"]]:
		b(item[0],17.42+item[2]*.5,item[1],.17,item[2],.035,item[3])
	bar(Vector3(26.95,17.45,.02),Vector3(26.62,19.05,-.50),.15,"4b3b2f")
	bar(Vector3(27.10,17.45,-.12),Vector3(26.78,18.90,-.60),.12,"3b3029")
	b(27.6,17.44,.17,2.4,.08,.16,"s#6f6b62")
	for i in 5:
		b(27.05+i*.36,17.50,-.35,.30,.04,.90,["5d5347","4f473d"][i%2])
	# 푸른 방수포를 씌운 작은 자전거
	BikeCover.drape(self,wall*Transform3D(Basis(Vector3.UP,.55).scaled(Vector3.ONE*.72),Vector3(27.22,17.53,-.18)),"2a3f63")
	gear.put("bike_city",wall*Transform3D(Basis(Vector3.UP,.30),Vector3(28.02,17.53,-.20)),"d8b63a")
	tube(tubes,wall*Vector3(28.45,17.66,-.08),.095,.22,"9da07c")

# 회벽이 군데군데 벗겨져 속이 드러난 벽(N128 h180). 위는 때 탄 크림색, 가운데는 회색 바탕과 황토, 아래는 시멘트다.
func worn_wall(x0: float,x1: float,low: float,high: float,z: float) -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
varying vec3 at;
uniform sampler2D grain: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
float dice(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float wash(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(dice(i),dice(i+vec2(1,0)),f.x),mix(dice(i+vec2(0,1)),dice(i+vec2(1,1)),f.x),f.y);
}
void vertex() { at = VERTEX; }
void fragment() {
	vec2 p = at.xy;
	float ragged = wash(p*5.)*.55+wash(p*13.)*.30+wash(p*37.)*.15;
	float h = p.y+(ragged-.5)*.55;
	float fine = texture(grain,p*.9).r;
	vec3 cream = mix(vec3(.44,.42,.35),vec3(.33,.30,.23),smoothstep(.45,.85,wash(p*vec2(3.,1.2))));
	vec3 base = mix(vec3(.105,.115,.125),vec3(.17,.175,.175),ragged);
	vec3 mud = vec3(.30,.215,.125)*(.75+.5*wash(p*21.));
	vec3 cement = mix(vec3(.20,.20,.19),vec3(.29,.285,.265),wash(p*2.3));
	vec3 col = mix(mud,base,smoothstep(18.38,18.41,h));
	col = mix(col,cream,smoothstep(18.62,18.64,h));
	col = mix(cement,col,smoothstep(18.20,18.22,p.y+(ragged-.5)*.12));
	col *= .78+.42*fine;
	ALBEDO = col*mix(.62,1.,smoothstep(17.3,17.9,p.y));
	ROUGHNESS = .95;
	SPECULAR = .2;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain",grain)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [Vector3(x0,low,z),Vector3(x0,high,z),Vector3(x1,high,z),Vector3(x0,low,z),Vector3(x1,high,z),Vector3(x1,low,z)]:
		st.set_normal(Vector3.BACK)
		st.add_vertex(v)
	var node := MeshInstance3D.new()
	node.name = "NookWall"
	node.mesh = st.commit()
	node.material_override = mat
	node.transform = wall
	add_child(node)

# 비치는 골판. 한 장으로 골을 만들고 그늘은 옅게 진다.
func clear_sheet(x0: float,x1: float,low: float,high: float,front: float,back: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int((x1-x0)/.018)
	for i in n:
		for k: Array in [[i,0],[i+1,1],[i+1,0],[i,0],[i,1],[i+1,1]]:
			var ridge := sin(k[0]*TAU/4.)*.011
			st.add_vertex(wall*Vector3(lerpf(x0,x1,float(k[0])/n),lerpf(low,high,k[1])+ridge,lerpf(front,back,k[1])))
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("cfd0c4b8")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = .35
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.name = "NookSheet"
	node.mesh = st.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 70.
	add_child(node)

# 골목 서쪽 끝(N139·N138). 크림색 박공집의 창살 창과 알루미늄 문, 그 옆 흰 벽 집의 나무 창살
func west_end() -> void:
	const CREAM_WALL2 := "2#b8ad92"
	const EAVE := 18.35
	const MID := 3.4
	b(4.1,(13.4+EAVE)*.5,.06,5.4,EAVE-13.4,.14,CREAM_WALL2)
	for i in 28:
		var x := -.1+i*.25
		var high := 21.0-2.45*absf(x+.125-MID)/3.6
		if high>EAVE:
			b(x+.125,(EAVE+high)*.5,.04,.252,high-EAVE,.12,"2#c4b07c")
	for side: float in [-1.,1.]:
		var turn := wall.basis*Basis(Vector3.BACK,-side*atan(2.45/3.6))
		piece(wall*Vector3(MID+side*1.92,19.88,.26),Vector3(4.65,.10,.62),"5c4a34",turn)
		piece(wall*Vector3(MID+side*1.92,19.84,.58),Vector3(4.65,.24,.05),"b59c62",turn)
	b(3.4,EAVE,.36,7.2,.10,.74,"9c8a5e")
	b(3.4,EAVE+.07,.74,7.3,.12,.10,"5a4a38")
	# 동쪽 모서리의 움푹한 자전거 칸. 덮개를 씌운 스쿠터가 서 있다.
	b(.05,16.4,-.5,.12,3.9,1.2,"4#4a3426")
	b(.72,16.6,-1.0,1.4,3.5,.06,"4#3f2e24")
	b(.72,17.9,.02,1.4,.9,.14,CREAM_WALL2)
	prism([at(-.1,.05),at(1.42,.05),at(1.42,-1.1),at(-.1,-1.1)],13.4,15.72,"s#6b6860")
	BikeCover.drape(self,wall*Transform3D(Basis(Vector3.UP,-1.05),Vector3(.60,15.74,-.08)))
	for p: Vector3 in [Vector3(.60,15.74,-.08),Vector3(.86,15.74,.36)]:
		feet.append(wall*p)
	fan_palm(Vector3(-.02,15.83,.86))
	apron()
	# 처마 옆으로 올라가는 배기통과 초록 갓(N138 h225)
	tube(tubes,wall*Vector3(11.12,18.15,.30),.075,2.3,"8f9391")
	tube(tubes,wall*Vector3(11.12,19.34,.30),.125,.22,"4c6a55")
	tube(tubes,wall*Vector3(11.12,19.47,.30),.095,.05,"8f9391")
	# 창살을 댄 작은 창, 문, 긴 창
	pane(2.02,3.12,16.95,17.75,.14,2,"a7abb0")
	pane(4.62,6.62,16.78,17.55,.14,3,"a7abb0")
	for i in 11:
		rod(Vector3(2.0+i*.116,16.72,.33),Vector3(2.0+i*.116,17.86,.33),.012)
	for i in 18:
		rod(Vector3(4.6+i*.121,16.55,.33),Vector3(4.6+i*.121,17.68,.33),.012)
	for item: Array in [[1.94,3.22,16.90,17.70],[4.54,6.72,16.72,17.50]]:
		for y: float in [item[2],item[3]]:
			rod(Vector3(item[0],y,.31),Vector3(item[1],y,.31),.010)
			for x: float in [item[0]+.02,item[1]-.02]:
				rod(Vector3(x,y,.31),Vector3(x,y,.10),.010)
	b(3.86,16.35,.15,.88,1.98,.05,"8f979f")
	b(3.86,16.78,.18,.66,.92,.02,"4a5250")
	for i in 12:
		b(3.86,16.36+i*.077,.195,.66,.012,.01,"6f7874")
	b(4.20,16.25,.20,.06,.06,.08,"d5d6d2")
	for i in 11:
		for row in 9:
			b(1.49+i*.158+(.079 if row%2 else 0.),15.51+row*.080,.142,.150,.072,.018,["s#6b3a24","s#8a5532","s#cdc6b6","s#5a3020","s#a47a4c","s#d6d0c2","s#7a4329"][(i*5+row*3+i*row)%7])
	b(5.7,16.55,.17,2.1,.05,.09,"b8a678")
	pipe_at([Vector3(3.25,18.2,.72),Vector3(3.28,17.95,.45),Vector3(3.3,17.7,.18),Vector3(3.3,15.3,.18)],.045,"b8b2a0")
	pipe_at([Vector3(.2,18.18,.18),Vector3(6.7,18.12,.18)],.028,"b8a678")
	hang("meter_gas",6.45,14.95,.13)
	b(3.62,17.95,.16,.14,.18,.08,"55534c")
	# 흰 벽 집: 나무 창살 창과 배기통. 붙어 있던 벽보는 빈 나무판으로 둔다.
	const LOW_EAVE := 17.45
	prism([at(6.9,.02),at(11.0,.02),at(11.0,-2.4),at(6.9,-2.4)],12.8,LOW_EAVE,PLASTER_WHITE)
	shed_roof(6.8,11.3,.62,-2.6,LOW_EAVE+.02,18.6,TILE,"4a4f53")
	b(9.0,LOW_EAVE-.05,.58,4.4,.12,.10,GUTTER)
	pane(7.2,10.6,16.35,16.95,.04,5,"6d5638")
	for i in 22:
		if i<8 or i>13:
			b(7.2+i*.163,16.62,.17,.035,.78,.04,"7d6240")
	for y: float in [16.30,16.98]:
		b(8.9,y,.15,3.6,.05,.05,"6d5638")
	b(8.95,16.55,.20,.92,.86,.03,"6a4b34")
	tube(tubes,wall*Vector3(8.05,15.75,.10),.11,.05,"a9adaf")
	pipe_at([Vector3(8.05,15.75,.10),Vector3(8.05,15.70,.22),Vector3(8.05,15.35,.24)],.055,"9ba0a2")
	pipe_at([Vector3(10.9,17.35,.5),Vector3(10.92,17.1,.2),Vector3(10.92,14.2,.12)],.05,"7f8790")
	pipe_at([Vector3(6.88,17.6,.2),Vector3(6.88,14.9,.2)],.05,"7f8790")

# 집 앞에 맨흙처럼 드러나던 띠를 덮는 시멘트 바닥. 골목 바닥의 높이를 따라간다.
func apron() -> void:
	const FALL := [Vector2(1.38,15.65),Vector2(2.,15.55),Vector2(3.,15.46),Vector2(4.,15.31),Vector2(5.,15.15),Vector2(6.,14.95),Vector2(7.,14.73),Vector2(8.,14.62),Vector2(9.,14.62),Vector2(11.05,14.62)]
	# 덮개 씌운 스쿠터가 선 칸 앞은 칸 바닥과 높이를 맞춘다.
	piece(wall*Vector3(.80,15.66,.47),Vector3(1.26,.16,.86),"s#77746c")
	for i in FALL.size()-1:
		var a: Vector2 = FALL[i]
		var c: Vector2 = FALL[i+1]
		var slope := atan2(c.y-a.y,c.x-a.x)
		piece(wall*Vector3((a.x+c.x)*.5,(a.y+c.y)*.5-.035,.47),Vector3(a.distance_to(c)+.01,.12,.86),["s#77746c","s#7d7a71"][i%2],wall.basis*Basis(Vector3.BACK,slope))

# 흰 화분에 심은 관음죽(N139 h090). 가는 줄기 끝마다 손바닥 모양 잎이 달린다.
func fan_palm(foot: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90
	tube(tubes,wall*(foot+Vector3.UP*.15),.17,.30,"d8d6cd")
	tube(tubes,wall*(foot+Vector3.UP*.30),.185,.04,"e2e0d8")
	tube(tubes,wall*(foot+Vector3.UP*.31),.155,.03,"3a3026")
	for i in 13:
		var turn := i*2.4
		var lean := Vector3(cos(turn),0,sin(turn))
		var root := foot+lean*rng.randf_range(.02,.11)+Vector3.UP*.30
		var top := root+lean*rng.randf_range(.03,.16)+Vector3.UP*rng.randf_range(.45,1.55)
		span(wall*root,wall*top,.014,.014,"5d5a34")
		for j in 3:
			var out := lean.rotated(Vector3.UP,j*2.1+rng.randf_range(-.4,.4))
			var from := root.lerp(top,1.-j*.17)
			var hub := from+out*rng.randf_range(.12,.22)+Vector3.UP*rng.randf_range(.04,.14)
			span(wall*from,wall*hub,.007,.007,"6d7f3c")
			for k in 7:
				var bend := (k-3)*.36
				var dir := (out.rotated(Vector3.UP,bend)+Vector3.UP*(.12-absf(bend)*.35)).normalized()
				span(wall*hub,wall*(hub+dir*rng.randf_range(.20,.30)),.030,.005,["4f7a34","5f8c3c","6f9a48","436a2f"][(i+j+k)%4])

# 옹벽 안쪽 마당에 선 종려나무
func tall_palm(foot: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 139
	for i in 14:
		tube(tubes,foot+Vector3(.03*sin(i*.7),.17+i*.33,.02*cos(i*.9)),.15-.003*i+(.03 if i%2 else 0.),.35,["6b5a45","5a4b3a","776650"][i%3])
	var crown := foot+Vector3.UP*4.85
	for i in 26:
		var turn := i*2.4
		var lift := rng.randf_range(-.75,.95)
		var out := Vector3(cos(turn),0,sin(turn))
		var tip := crown+out*rng.randf_range(.55,.8)+Vector3.UP*lift*.6
		span(crown,tip,.025,.025,"6f7d3f")
		for k in 11:
			var a := (k-5)*.24
			var dir := (out.rotated(Vector3.UP,a)+Vector3.UP*(lift*.6-absf(a)*.25)).normalized()
			span(tip,tip+dir*rng.randf_range(.42,.62),.035,.008,["3f5b2c","4d6b34","5f7a3d"][(i+k)%3])

# 체육관 남쪽 벽을 따라 도는 콘크리트 복도 바닥. 밑에 큰 창이 이어진다.
func gallery() -> void:
	frame(Vector3(246.3,0,-159.5),Vector3(.9651,0,-.2619))
	const DECK := 22.55
	b(15.0,DECK,.95,28.6,.18,1.7,"2#b9a98a")
	b(15.0,DECK-.02,1.78,28.6,.34,.12,"2#c4b492")
	for i in 11:
		var x := 1.4+i*2.75
		piece(wall*Vector3(x,DECK-.38,.85),Vector3(.26,.42,1.6),"2#a5946f",wall.basis*Basis(Vector3.RIGHT,.16))
		b(x,(18.4+DECK)*.5,.12,.42,DECK-18.4,.24,"2#c2bba8")
		if i<10:
			pane(x+.35,x+2.4,18.95,21.35,.10,3)
			for k in 3:
				b(x+.70+k*.68,20.1,.14,.56,2.1,.01,["c9c4bd","bfb8b4","cfc8c2"][(k+i)%3])
			if i%3==1:
				hang("ac_round",x+1.2,18.86,.45)
	for h: float in [.55,1.05]:
		bar(Vector3(.8,DECK+.1+h,1.78),Vector3(29.2,DECK+.1+h,1.78),.035,"4f4a44")
	for i in 143:
		b(.8+i*.2,DECK+.65,1.78,.016,1.05,.016,"4f4a44")
	prism([at(.4,.0),at(29.0,.0),at(29.0,1.9),at(.4,1.9)],16.6,18.86,"s#7b776d")
	prism([Vector2(243.4,157.),Vector2(243.5,155.2),Vector2(243.9,154.3),Vector2(244.6,153.95),Vector2(250.1,156.1),Vector2(254.5,158.1),Vector2(258.9,160.8),Vector2(262.,161.6),Vector2(262.,163.9),Vector2(246.2,159.6)],14.0,19.2,"s#7f7868")

# 옹벽 안쪽 모서리의 전봇대
func alley_pole() -> void:
	var foot := Transform3D(Basis(Vector3.UP,.55),Vector3(282.75,18.75,-169.4))
	gear.put("pole",foot)
	gear.put("pole_lamp",foot)
	gear.guy(foot*Vector3(0,7.2,0),Vector3(284.35,17.85,-170.4))
	var top := foot*Vector3(0,8.2,0)
	for item: Array in [[Vector3(275.75,28.6,-182.95),.5],[Vector3(270.9,23.2,-161.4),.35],[Vector3(290.95,26.2,-153.05),.6],[Vector3(285.4,23.6,-181.0),.3],[Vector3(256.0,22.6,-156.6),.8]]:
		gear.wire(top,item[0],item[1])
		gear.wire(top-Vector3.UP*.5,(item[0] as Vector3)-Vector3.UP*.45,item[1]*1.25)
