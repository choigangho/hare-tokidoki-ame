extends "res://world/districts/east/ShrineSteps.gd"
## 참배 돌계단 꼭대기에서 학교 쪽 계단까지의 길. N110·N107·N103 사진에서 읽었다.
## 동쪽 갈색 널벽 단층집, 서쪽 돌 옹벽과 철망·등나무 시렁, 둥근 지붕 체육관의 앞면, 화강암 계단과 돌기둥.
## 자리는 tools/world/school_front.py와 같다. 뒤쪽 모습과 체육관 지붕의 안쪽은 추정이다.
const HOUSE_AT := Vector3(285.14,0,-181.28)
const HOUSE_X := Vector3(.41472,0,.90995)
const SILL := 19.17
const SLAT_WALL := "4#452a1e"
const SLAT_LOW := "4#563722"
const EAVE_WOOD := "3b2a20"
const RUSTED := "6#6f3328"
const AMBER := "8a6038"
const GYM_AT := Vector3(274.6,0,-167.2)
const GYM_X := Vector3(-.2627,0,-.9649)
const GYM_LONG := 18.66
const GYM_EAVE := 28.5
const GYM_CROWN := 32.3
const CREAM_STEEL := "6#d8d3bd"
const CREAM_WALL := "2#cdc7b4"
const RAIL_BLACK := "2c2f33"
const PIPE_BLUE := "5f93b5"
const WALL_LINE := [Vector2(243.2,157.0),Vector2(243.35,155.2),Vector2(243.75,154.1),Vector2(244.5,153.75),Vector2(245.9,154.2),Vector2(247.8,155.0),Vector2(250.1,155.9),Vector2(252.4,156.9),Vector2(254.5,157.9),Vector2(256.75,159.2),Vector2(258.95,160.6),Vector2(261.35,161.35),Vector2(271.1,164.08),Vector2(276.0,165.5),Vector2(280.6,166.98),Vector2(283.0,167.95),Vector2(283.75,168.75),
	Vector2(283.3,170.6),Vector2(281.9,173.2),Vector2(280.35,175.4),Vector2(279.3,176.75)]
const REST_LINE := [Vector2(278.75,178.35),Vector2(277.1,181.3),Vector2(276.3,182.75)]
const Stones := preload("res://world/districts/east/StoneFace.gd")
# 묵은 잿빛에 갈색이 섞인 거친 돌(N139·N138·N128)
const SLATE := ["62615f","55544f","6b6661","5d5d5e","75706a","4c4c4b","666059","585856","706a63"]
var level_of: Callable
var ground_skin: Node3D
var rubble: Material

func part_material(tint: String) -> Material:
	if tint=="rubble" and rubble:
		return rubble
	return super.part_material("8a8172" if tint=="rubble" else tint)

func build_front(record: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	level_of = height
	ground_skin = village
	rubble = village.finish("Masonry")
	frame(HOUSE_AT,HOUSE_X)
	back_house()
	close("SchoolHouse_")
	frame(GYM_AT,GYM_X)
	gym_wall()
	gym_roof()
	gym_stairs()
	close("SchoolGym_")
	wall = Transform3D.IDENTITY
	school_wall()
	# 골목 바닥. 옹벽을 따라 갈색 집 앞(N128)까지 간다.
	HareAlleyFloor.build(self,WALL_LINE.slice(3,11),road_at)
	trellis()
	close("SchoolYard_")
	upper_house()
	wall = Transform3D.IDENTITY
	gate_top()
	pines()
	big_pole()
	finish_tubes(tubes,12)
	close("SchoolSteps_")

# 갈색 집 뒤에 붙은 두 층 집과 집터 바닥. 길에서는 지붕 끝만 보인다. 앞의 갈색 집은 GateHouse.gd가 짓는다.
func back_house() -> void:
	prism([at(.5,-.2),at(11.3,-.2),at(11.2,-18.0),at(1.5,-18.0),at(.5,-9.6)],15.5,19.05,"s#6b6860")
	prism([at(1.8,-10.6),at(8.6,-10.6),at(8.6,-17.2),at(1.8,-17.2)],18.6,23.3,"2#b3a994")
	gable_roof(5.2,3.4,24.8,23.3,-17.6,-10.3,TILE,FASCIA)
	prism([at(5.0,-10.6),at(5.4,-10.6),at(5.4,-17.2),at(5.0,-17.2)],23.3,24.75,"2#b3a994")
	for z: float in [-12.2,-15.2]:
		for y: float in [20.2,22.4]:
			b(1.77,y,z,.05,1.05,1.7,ALU)
			b(1.74,y,z,.04,.92,1.56,PANE)

# 붉은 갈색 세로 널의 박공집. 처마 끝은 검은 나무다.
func timber_house() -> void:
	const MID := 5.9
	const HALF := 5.8
	const PEAK := 24.35
	const EAVE := 21.45
	var n := 30
	for i in n:
		var x := MID-HALF+(i+.5)*HALF*2./n
		var high := PEAK-(PEAK-EAVE)*maxf(absf(x-MID)-HALF/n,0.)/HALF
		b(x,(18.9+high)*.5,-.02,HALF*2./n+.002,high-18.9,.10,SLAT_WALL)
	gable_roof(MID,HALF,PEAK,EAVE,-10.2,.62,"353638",EAVE_WOOD)
	for side: float in [-1.,1.]:
		bar(Vector3(MID,PEAK-.04,.07),Vector3(MID+side*HALF,EAVE-.04,.07),.16,EAVE_WOOD)
		for i in 5:
			var x := MID+side*(.55+i*1.18)
			b(x,PEAK-(PEAK-EAVE)*absf(x-MID)/HALF-.06,.33,.11,.15,.60,EAVE_WOOD)
	prism([at(.1,0.),at(11.7,0.),at(11.7,-10.),at(.1,-10.)],18.2,EAVE,SLAT_WALL)
	# 집터 바닥과 뒤쪽 두 층 집
	prism([at(-.2,.0),at(11.55,.0),at(11.2,-18.0),at(1.5,-18.0),at(-.3,-9.6)],15.5,19.05,"s#6b6860")
	prism([at(1.8,-10.6),at(8.6,-10.6),at(8.6,-17.2),at(1.8,-17.2)],18.6,24.1,"2#b3a994")
	gable_roof(5.2,3.4,25.6,24.1,-17.6,-10.2,TILE,FASCIA)
	prism([at(5.0,-10.6),at(5.4,-10.6),at(5.4,-17.2),at(5.0,-17.2)],24.1,25.55,"2#b3a994")
	for z: float in [-12.2,-15.2]:
		for y: float in [20.2,22.8]:
			b(1.77,y,z,.05,1.05,1.7,ALU)
			b(1.74,y,z,.04,.92,1.56,PANE)
	# 옥상 안테나
	var mast := Vector3(10.7,21.7,-.5)
	bar(mast,mast+Vector3(0,2.7,0),.04,"7b7d79")
	for k in 3:
		var y := 1.7+k*.42
		bar(mast+Vector3(-.55,y,0),mast+Vector3(.55,y+.08,0),.022,"8d8f8a")
		for i in 5:
			bar(mast+Vector3(-.5+i*.25,y,-.28+k*.05),mast+Vector3(-.5+i*.25,y+.02,.28-k*.05),.012,"8d8f8a")
	# 미닫이 현관
	b(5.45,20.18,.06,2.06,2.06,.06,"3c2b20")
	for x: float in [4.95,5.94]:
		b(x,20.14,.10,.94,1.96,.03,"262726")
		for y: float in [19.24,20.10,21.08]:
			b(x,y,.125,.96,.055,.035,AMBER)
		for off: float in [-.46,-.02,.46]:
			b(x+off,20.14,.125,.045,1.96,.035,AMBER if x<5.4 else "6b4028")
	b(6.0,20.45,.118,.36,1.2,.01,"cfccc0")
	b(6.62,20.32,.15,.26,.40,.20,"b8392f")
	b(6.62,20.38,.255,.18,.05,.01,"2b2b2b")
	b(6.60,20.95,.07,.10,.22,.05,"c9c6ba")
	# 현관 위 녹슨 함석 처마
	canopy_tin(3.9,7.5,21.50,1.35)
	for x: float in [4.05,7.3]:
		bar(Vector3(x,20.85,.05),Vector3(x,21.38,.95),.07,EAVE_WOOD)

func canopy_tin(x0: float,x1: float,y: float,deep: float) -> void:
	var turn := wall.basis*Basis(Vector3.RIGHT,.34)
	piece(wall*Vector3((x0+x1)*.5,y,deep*.5),Vector3(x1-x0,.035,deep+.06),RUSTED,turn)
	var n := int((x1-x0)/.115)
	for i in n:
		piece(wall*Vector3(x0+(i+.5)*(x1-x0)/n,y+.025,deep*.5),Vector3(.045,.03,deep+.06),["7a3a2c","6a3026","84452f","5d2c25"][(i*5)%4],turn)
	b((x0+x1)*.5,y-.17*deep-.10,deep-.10,x1-x0-.05,.08,.06,EAVE_WOOD)

# 길 쪽으로 내어 지은 부엌. 창이 띠처럼 이어지고 함석지붕을 얹었다.
func annex() -> void:
	const X0 := .5
	const X1 := 3.75
	const Z := 1.10
	b((X0+X1)*.5,19.68,Z*.5,X1-X0,1.02,Z,SLAT_LOW)
	b((X0+X1)*.5,21.18,Z*.5,X1-X0,.30,Z,SLAT_LOW)
	b((X0+X1)*.5,20.62,Z*.5-.06,X1-X0-.06,.90,Z-.10,"2b2a28")
	for i in 2:
		var x := X0+.10+i*1.58
		pane(x,x+1.46,20.22,20.98,Z-.04,2,"cfcbb8" if i else "b3ab92")
	b(X1-.03,20.6,Z*.5,.06,.95,Z,SLAT_LOW)
	b(X0+.03,20.6,Z*.5,.06,.95,Z,SLAT_LOW)
	b(X0+.05,20.6,Z-.03,.10,.95,.08,SLAT_LOW)
	b(X1-.05,20.6,Z-.03,.10,.95,.08,SLAT_LOW)
	# 북쪽 옆의 널문
	b(X0-.03,20.05,.55,.05,1.75,.80,"5a4534")
	b(X0-.06,20.1,.28,.03,.12,.04,"b9b6ac")
	canopy_tin(X0-.45,X1+.45,21.62,1.75)
	bar(Vector3(X0-.3,20.12,Z+.05),Vector3(X1,20.10,Z+.05),.035,"8c8f8c")
	for x: float in [1.75,3.15]:
		bar(Vector3(x,20.10,Z+.05),Vector3(x,19.2,Z+.05),.03,"8c8f8c")
	bar(Vector3(X0-.05,19.6,Z+.10),Vector3(X0-.05,18.9,Z+.12),.055,"d9d7ce")
	bar(Vector3(X0-.05,18.9,Z+.12),Vector3(X0+.05,18.72,Z+.32),.055,"d9d7ce")
	# 현관 옆 낡은 나무 궤와 파란 통
	b(4.08,19.55,.62,.50,.82,.75,"4#4b3a2e")
	b(4.05,20.06,.50,.30,.20,.24,"2f86a8")
	b(4.14,20.03,.80,.22,.14,.18,"5fa7bf")

# 큼직한 화강암을 쌓은 축대. 길이 낮아지는 남쪽으로 갈수록 높아진다.
func ledge() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 110
	for part: Array in [[-.05,4.2],[6.6,11.6]]:
		var x: float = part[0]
		while x<part[1]-.1:
			var w := minf(rng.randf_range(.55,1.0),part[1]-x)
			var mid := wall*Vector3(x+w*.5,0,1.7)
			var road: float = level_of.call(Vector2(mid.x,mid.z))
			if not is_finite(road):
				road = lerpf(18.8,17.6,x/11.6)
			var top := SILL-.09
			while top>road-.15:
				var h := rng.randf_range(.30,.42)
				b(x+w*.5,top-h*.5,1.19+rng.randf_range(-.02,.03),w-.02,h-.02,.24,STONE[rng.randi()%5])
				top -= h
			x += w
		b((part[0]+part[1])*.5,SILL-.03,.66,part[1]-part[0],.10,1.32,"s#7a776e")
	# 디딤돌 네 단의 앞면
	for i in 4:
		b(5.4,18.975-.195*i-.09,.55+.35*i+.17,2.42,.20,.37,STONE[(i*2)%5])
	for side: float in [4.14,6.66]:
		b(side,18.55,.95,.14,1.25,.85,CEMENT)
	# 흰 화분 상자, 의자, 양철통
	var gear := HareStreetProps.new()
	gear.name = "LedgePots"
	add_child(gear)
	for item: Array in [[7.40,"planter_flowers"],[8.12,"planter_flowers"],[9.35,"pot_geranium"],[9.75,"pot_jade"],[10.6,"pot_shrub"]]:
		gear.put(item[1],wall*Transform3D(Basis(Vector3.UP,.06*sin(item[0]*9.)),Vector3(item[0],SILL+.02,.86)))
	gear.finish()
	b(4.55,SILL+.17,.30,.26,.34,.26,"b8a8a0")
	b(4.55,SILL+.44,.32,.44,.04,.42,"8f9a96")
	b(4.55,SILL+.70,.12,.44,.42,.03,"c9ccc7")
	for sx: float in [-.2,.2]:
		for sz: float in [.14,.50]:
			b(4.55+sx,SILL+.22,sz,.022,.44,.022,"d5d6d0")
	# 길가의 파란 긴 의자
	# 쇠 다리 둘에 널 다섯 장을 얹었다. 앉는 자리는 칠이 닳아 나뭇결이 비친다.
	var seat := HareShopDisplay.new(wall)
	var base := -INF
	for k in 2:
		var x := 7.2+k*1.5
		var p := wall*Vector3(x,0,1.95)
		var y: float = level_of.call(Vector2(p.x,p.z))
		base = maxf(base,y)
		feet.append(Vector3(p.x,y,p.z))
	for k in 2:
		var x := 7.2+k*1.5
		for z: float in [1.80,2.12]:
			seat.rod(Vector3(x,base-.12,z+(.03 if z>2. else -.03)),Vector3(x,base+.44,z),.016,.016,"6d7475",7)
		seat.rod(Vector3(x,base+.43,1.78),Vector3(x,base+.43,2.14),.016,.016,"6d7475",7)
		seat.rod(Vector3(x,base+.16,1.80),Vector3(x,base+.16,2.12),.010,.010,"6d7475",6)
		seat.rod(Vector3(x,base+.42,1.80),Vector3(x,base+.92,1.71),.016,.016,"6d7475",7)
	seat.rod(Vector3(7.2,base+.16,1.96),Vector3(8.7,base+.16,1.96),.010,.010,"6d7475",6)
	for i in 4:
		seat.box(Vector3(7.95,base+.462,1.81+i*.098),Vector3(1.95,.030,.080),["7fa6bf","a9b7b8","b4bcb8","86a9c0"][i])
	for i in 2:
		seat.box(Vector3(7.95,base+.70+i*.145,1.765-i*.026),Vector3(1.95,.105,.026),"4f86b8" if i else "5a8cb9")
	for k in 2:
		for i in 6:
			var at := Vector3(7.2+k*1.5,base+.479,1.81+i*.098) if i<4 else Vector3(7.2+k*1.5,base+.70+(i-4)*.145,1.781-(i-4)*.026)
			seat.ball(at,Vector3(.010,.006,.010) if i<4 else Vector3(.010,.010,.006),"5c6263")
	seat.done("LedgeBench")
	seat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	seat.visibility_range_end = 110.
	add_child(seat)
	feet.append(wall*Vector3(7.95,base,1.95))

# --- 체육관 --------------------------------------------------------------

func arch(x: float) -> float:
	var t := clampf(absf(x-GYM_LONG*.5)/(GYM_LONG*.5),0.,1.)
	return GYM_EAVE+(GYM_CROWN-GYM_EAVE)*sqrt(maxf(0.,1.-pow(t,2.2)))

func gym_wall() -> void:
	var n := 48
	for i in n:
		var x := (i+.5)*GYM_LONG/n
		var high := minf(arch(x-GYM_LONG/n*.5),arch(x+GYM_LONG/n*.5))
		b(x,(24.2+high)*.5,.32,GYM_LONG/n+.002,high-24.2,.14,CREAM_STEEL)
		# 붉은 지붕 끝단
		bar(Vector3(x-GYM_LONG/n*.5,arch(x-GYM_LONG/n*.5)+.03,.42),Vector3(x+GYM_LONG/n*.5,arch(x+GYM_LONG/n*.5)+.03,.42),.16,"8d4a3a")
	b(GYM_LONG*.5,21.4,.30,GYM_LONG,5.7,.16,CREAM_WALL)
	b(GYM_LONG*.5,24.16,.42,GYM_LONG,.20,.30,"b9b4a4")
	# 꼭대기의 긴 환기창
	b(GYM_LONG*.5+.4,30.9,.41,4.4,.62,.04,"4b4e4e")
	for i in 5:
		b(GYM_LONG*.5-1.4+i*.9,30.9,.44,.05,.62,.03,"8c8b82")
	for x: float in [.12,GYM_LONG-.12]:
		b(x,24.0,.44,.26,9.4,.24,CREAM_WALL)
	# 발코니
	b(10.5,24.28,1.02,14.6,.16,1.35,"b3ae9e")
	b(10.5,24.12,1.60,14.6,.22,.14,"9d988a")
	for y: float in [24.75,25.35]:
		bar(Vector3(3.3,y,1.62),Vector3(17.8,y,1.62),.035,RAIL_BLACK)
	for i in 60:
		b(3.3+i*.2458,24.86,1.62,.018,.98,.018,RAIL_BLACK)
	bar(Vector3(3.3,25.9,.46),Vector3(9.0,25.9,.46),.03,"5b5a52")
	bar(Vector3(9.0,25.55,.46),Vector3(17.6,25.55,.46),.03,"5b5a52")
	# 아래층: 창, 붉은 두 짝 문, 낮은 단
	pane(5.9,8.1,20.75,22.3,.39,2)
	b(7.0,21.5,.42,2.0,1.35,.01,"8d9391")
	b(10.2,20.45,.40,2.35,3.0,.05,"9a9584")
	for x: float in [9.65,10.75]:
		b(x,20.32,.44,1.02,2.55,.05,"8f4a40")
		b(x,20.95,.475,.72,.62,.02,"39443f")
		b(x+(.36 if x<10. else -.36),20.05,.49,.05,.24,.05,"c4bfae")
	b(10.2,22.35,.70,2.9,.10,.75,"b3ae9e")
	for i in 3:
		b(9.2,18.95-.16*i,1.1+.4*i,7.0,.18,.8,"s#a39d8d")
	for x: float in [14.2,16.5]:
		pane(x-.9,x+.9,20.3,21.7,.39,2,"8d9490")
		for k in 5:
			b(x-.72+k*.36,21.0,.47,.03,1.3,.02,"dedbd0")
	for x: float in [8.75,12.4]:
		bar(Vector3(x,18.8,.45),Vector3(x,24.1,.45),.09,"c4bfae")
	b(12.9,19.3,1.0,.55,.9,.5,"7fa6c4")

func gym_roof() -> void:
	const DEEP := 25.7
	# 서쪽 벽은 남쪽 절반이 3.4 m 더 나와 있다.
	const LONG := 29.1
	var n := 22
	for i in n:
		var x0 := GYM_LONG*i/n
		var x1 := GYM_LONG*(i+1)/n
		var a := Vector3(x0,arch(x0)+.02,-DEEP*.5+.3)
		var c := Vector3(x1,arch(x1)+.02,-DEEP*.5+.3)
		var turn := wall.basis*Basis(Vector3.BACK,atan2(c.y-a.y,c.x-a.x))
		var deep := DEEP
		piece(wall*((a+c)*.5+Vector3(0,0,(DEEP-deep)*.5)),Vector3(a.distance_to(c)+.03,.12,deep+.5),"6#7b817d",turn)
	# 뒤쪽 마구리와 옆벽의 윗부분
	for i in 24:
		var x := (i+.5)*GYM_LONG/24.
		b(x,(26.4+arch(x))*.5-.05,-DEEP+.1,GYM_LONG/24.+.002,arch(x)-26.4,.14,CREAM_STEEL)
	for x: float in [.05,GYM_LONG-.05]:
		b(x,27.6,-DEEP*.5,.14,2.0,DEEP,CREAM_STEEL)
	# 서쪽 별채는 둥근 지붕이 덮지 않는 평지붕이다(N111·N102).
	b(5.35,27.06,-(LONG+DEEP)*.5,10.9,.14,LONG-DEEP+.1,"s#77746c")
	b(5.35,27.20,-LONG+.06,10.9,.34,.16,"2#8f8569")
	for x: float in [-.02,10.72]:
		b(x,27.20,-(LONG+DEEP)*.5,.16,.34,LONG-DEEP+.1,"2#8f8569")

# 남쪽 끝 참에서 마당으로 내려오는 바깥 계단
func gym_stairs() -> void:
	b(-.45,24.28,1.55,1.9,.16,2.0,"b3ae9e")
	for y: float in [24.8,25.35]:
		bar(Vector3(-1.4,y,2.5),Vector3(.5,y,2.5),.035,RAIL_BLACK)
		bar(Vector3(-1.4,y,.6),Vector3(-1.4,y,2.5),.035,RAIL_BLACK)
	for i in 8:
		b(-1.38+i*.25,24.86,2.5,.018,1.0,.018,RAIL_BLACK)
	const STEPS := 28
	for i in STEPS:
		var t := (i+.5)/STEPS
		var x := .5+t*6.0
		var y := 24.3-t*5.5
		b(x,y-.10,1.95,.24,.20,1.05,"a9a494")
	for z: float in [1.42,2.48]:
		bar(Vector3(.4,24.02,z),Vector3(6.5,18.45,z),.26,"b9b4a4")
		for h: float in [.55,1.05]:
			bar(Vector3(.5,24.3+h,z),Vector3(6.5,18.8+h,z),.035,RAIL_BLACK)
		for i in 25:
			var x := .5+i*.25
			b(x,24.3-(x-.5)*.917+.55,z,.018,1.0,.018,RAIL_BLACK)
	# 계단 밑을 막은 칠한 벽
	for i in 10:
		var x := .55+i*.36
		var high := 23.8-(x-.5)*.917
		b(x,(18.3+high)*.5,1.95,.37,high-18.3,.9,"2#b7bfc4")

# --- 학교 쪽 옹벽과 철망 --------------------------------------------------

func road_at(p: Vector2) -> float:
	var y: float = level_of.call(Vector2(p.x,-p.y))
	return y if is_finite(y) else NAN

func school_wall() -> void:
	# 마당 흙
	prism([Vector2(270.6,164.5),Vector2(276.,165.8),Vector2(280.5,167.1),Vector2(282.9,168.1),Vector2(283.55,168.8),Vector2(283.1,170.5),
		Vector2(281.7,173.1),Vector2(280.15,175.3),Vector2(279.1,176.7),Vector2(278.6,178.3),Vector2(276.9,181.4),Vector2(276.1,182.8),Vector2(275.3,183.0),Vector2(270.6,185.),Vector2(274.4,167.6)],17.0,18.78,"s#8d8470")
	prism([Vector2(270.6,164.5),Vector2(276.,165.8),Vector2(280.5,167.1),Vector2(282.9,168.1),Vector2(283.55,168.8),Vector2(283.1,170.5),Vector2(281.9,172.8),Vector2(273.3,172.6),Vector2(274.4,167.6)],17.0,19.28,"s#8d8470")
	run_wall(WALL_LINE,true)
	run_wall(REST_LINE,false)
	# 시멘트 문기둥과 붉은 쇠문
	for p: Vector2 in [Vector2(279.52,176.62),Vector2(278.80,177.95)]:
		var y := 18.45
		piece(Vector3(p.x,y+.72,-p.y),Vector3(.42,1.75,.42),"s#77746b",Basis(Vector3.UP,-.34))
		piece(Vector3(p.x,y+1.62,-p.y),Vector3(.47,.07,.47),"s#8a867b",Basis(Vector3.UP,-.34))
		feet.append(Vector3(p.x,y,-p.y))
	var a := Vector3(279.10,18.62,-177.16)
	var c := Vector3(278.80,18.62,-177.98)
	for h: float in [0.,.62,1.22]:
		span(a+Vector3.UP*h,c+Vector3.UP*h,.04,.05,"7c3a2c")
	for i in 6:
		var p := a.lerp(c,i/5.)
		piece(p+Vector3.UP*.61,Vector3(.028,1.24,.028),"7c3a2c")
	for i in 2:
		span(a.lerp(c,.1+i*.45)+Vector3.UP*.05,a.lerp(c,.35+i*.45)+Vector3.UP*1.2,.02,.02,"8a4634")
	feet.append(a.lerp(c,.5))

# 골목 쪽은 사람 키만큼 높고 문 쪽으로 갈수록 낮아진다(N117·N110·N107).
func wall_top(p: Vector2) -> float:
	return lerpf(19.55,18.92,smoothstep(168.5,176.2,p.y))

func run_wall(line: Array,rough: bool) -> void:
	var panels: Array[Transform3D] = []
	var rails := []
	# 길 높이를 못 읽는 곳은 바로 앞 칸의 높이를 쓴다. 첫 칸은 골목 서쪽 어귀다.
	var known := 14.5 if rough else 18.5
	var bases := []
	var tops := []
	# 골목 동쪽 구간(10~14번 칸)의 돌면은 AlleyEast.gd에서 쌓는다. 모퉁이를 돌아서는 다시 여기서 쌓는다.
	var corner_bases := []
	var corner_tops := []
	# 돌 위의 콘크리트 턱이 지나는 자리(AlleyWall.gd)
	var parapet := []
	for k in line.size()-1:
		var from: Vector2 = line[k]
		var to: Vector2 = line[k+1]
		var length := from.distance_to(to)
		var u := (to-from)/length
		# 길은 진행 방향의 오른쪽(동·남)이다.
		var out := Vector2(u.y,-u.x)
		var x_axis := Vector3(u.x,0,-u.y)
		var turn := Basis(x_axis,Vector3.UP,x_axis.cross(Vector3.UP))
		var count := maxi(1,roundi(length/1.7))
		for i in count:
			var a := from.lerp(to,float(i)/count)
			var c := from.lerp(to,float(i+1)/count)
			var mid := (a+c)*.5
			var road := road_at(mid+out*.75)
			if is_nan(road):
				road = known
			known = road
			var top := wall_top(mid) if rough else 18.98
			var step := a.distance_to(c)
			var center := Vector3(mid.x,0,-mid.y)
			# 위는 거푸집 콘크리트, 아래는 거친 돌
			# 서쪽 골목은 벽이 높아 콘크리트 띠도 넓게 보인다.
			var seam := clampf(road+3.05,maxf(road+.06,top-1.45),maxf(road+.06,top-.52)) if rough else road-.1
			if not rough or k<4:
				piece(center+Vector3.UP*(seam+top)*.5,Vector3(step+.02,top-seam,.24),"s#5b5a55",turn)
				piece(center+Vector3.UP*(top+.02),Vector3(step+.02,.05,.28),"s#858279",turn)
			if rough:
				# 벽 속. 앞면의 거친 돌은 아래에서 하나씩 쌓는다.
				var face := Vector3(out.x,0,-out.y)
				piece(center-face*.02+Vector3.UP*(road-.25+seam)*.5,Vector3(step+.05,seam-road+.25,.28),"rubble",turn)
				if k>3:
					piece(center-face*.05+Vector3.UP*(seam+top)*.5,Vector3(step+.02,top-seam-.06,.12),"s#5b5a55",turn)
					parapet.append([center,face,seam,top+.045])
				var last := k==line.size()-2 and i==count-1
				# 어귀 쪽 다섯 칸은 SchoolPass.gd의 석축이 덮는다. 그 뒤로 조금 물려 잇는다.
				for end: Vector2 in [] if k<5 or (k>=10 and k<15) else ([a,c] if last else ([a-u*.35,a] if bases.is_empty() else [a])):
					(bases if k<10 else corner_bases).append(Vector3(end.x,road-.08,-end.y)+face*.225)
					(tops if k<10 else corner_tops).append(Vector3(end.x,seam+.02,-end.y)+face*.175)
				if k==9 and i==count-1:
					bases.append(Vector3(c.x,road-.08,-c.y)+face*.225)
					tops.append(Vector3(c.x,seam+.02,-c.y)+face*.175)
			# 철망. 골목 쪽은 AlleyEastGoods.gd의 녹슨 틀을 쓴다.
			var g := Vector3(a.x,top,-a.y)
			var h := Vector3(c.x,top,-c.y)
			if rough:
				rails.append([g+Vector3.UP*.045,h+Vector3.UP*.045,k>12])
			else:
				var tint := "a9aca6"
				piece(Vector3(a.x,top+.68,-a.y),Vector3(.055,1.36,.055),tint)
				for lift: float in [.10,1.34]:
					span(g+Vector3.UP*lift,h+Vector3.UP*lift,.035,.035,tint)
				panels.append(Transform3D(Basis(h-g,Vector3.UP*1.24,(h-g).cross(Vector3.UP).normalized()),(g+h)*.5+Vector3.UP*.72))
			var points := ceili(step/.35)
			for j in points:
				var q := a.lerp(c,float(j)/points)
				feet.append(Vector3(q.x,road,-q.y))
	if rough:
		var tail: Vector2 = line[-1]
		var ends: Array = parapet[-1].duplicate()
		ends[0] = Vector3(tail.x,0,-tail.y)
		parapet.append(ends)
		HareAlleyWall.build(self,parapet,.86,1.)
		Stones.wall(self,ground_skin,bases,tops,1.,.30,SLATE,"SchoolStoneFace",139,1.,1.)
		Stones.wall(self,ground_skin,corner_bases,corner_tops,1.,.30,SLATE,"SchoolCornerStones",140,1.,1.)
		preload("res://world/districts/east/AlleyEastGoods.gd").fence(self,rails)
		return
	var end: Vector2 = line[-1]
	piece(Vector3(end.x,19.75,-end.y),Vector3(.055,1.4,.055),"a9aca6")
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/LineMesh.gdshader")
	mat.set_shader_parameter("paint",Vector3(.075,.185,.175))
	var quad_mesh := QuadMesh.new()
	quad_mesh.material = mat
	var batch := MultiMesh.new()
	batch.mesh = quad_mesh
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.instance_count = panels.size()
	for i in panels.size():
		batch.set_instance_transform(i,panels[i])
	var node := MultiMeshInstance3D.new()
	node.name = "RestMesh"
	node.multimesh = batch
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

# 하늘색 파이프 틀에 올린 등나무. 잎은 심은 식물 자료(school_front.py)가 채운다.
func trellis() -> void:
	var a: Vector2 = REST_LINE[0]
	var c: Vector2 = REST_LINE[1]
	var u := (c-a).normalized()
	var n := Vector2(-u.y,u.x)
	if n.x>0.:
		n = -n
	var spots := []
	for d: float in [.25,2.4]:
		for t: float in [.1,2.0,3.9]:
			var p := a+u*t+n*d
			spots.append(Vector3(p.x,0,-p.y))
			piece(Vector3(p.x,19.85,-p.y),Vector3(.055,2.3,.055),PIPE_BLUE)
	for i in 3:
		span(spots[i]+Vector3.UP*20.98,spots[i+3]+Vector3.UP*20.98,.045,.045,PIPE_BLUE)
	for i: int in [0,1,3,4]:
		span(spots[i]+Vector3.UP*20.98,spots[i+1]+Vector3.UP*20.98,.045,.045,PIPE_BLUE)
	var root := a+u*3.1+n*1.5
	var prev := Vector3(root.x,18.7,-root.y)
	for k in 6:
		var next := prev+Vector3(.16*sin(k*1.7),.42,.13*cos(k*2.1))
		span(prev,next,.13-.012*k,.13-.012*k,"4b3f33")
		prev = next

# --- 학교 쪽 계단 ---------------------------------------------------------

func stairs(lips: Array) -> void:
	treads(lips)
	var rail := []
	for i in range(3,lips.size()-1):
		var lip: Array = lips[i]
		# 가운데에서 오른쪽으로 35 cm
		var c := Vector2(lip[0]+lip[3],lip[1]+lip[4])*.5+Vector2(.9375,.3481)*.35
		rail.append([c.x,c.y,lip[2]])
	handrail([rail])
	# 새로 놓은 아랫단의 속
	for i in range(lips.size()-8,lips.size()):
		var lip: Array = lips[i]
		var p := Vector3(lip[0]+lip[3],0,-lip[1]-lip[4])*.5
		var x := Vector3(.9375,0,-.3481)
		piece(p+Vector3(-.3481,0,-.9375)*.21+Vector3.UP*(lip[2]-.72),Vector3(6.0,1.2,.42),CEMENT,Basis(x,Vector3.UP,x.cross(Vector3.UP)))
	# 계단 앞바닥. 부채꼴 단을 걷어 낸 자리다.
	var top_at := Vector3(278.5465,0,-184.1055)
	var down := Vector3(.3481,0,.9375)
	var from := top_at+down*2.95+Vector3.UP*18.76
	var to := top_at+down*5.65+Vector3.UP*18.50
	span(from,to,6.3,.2,"s#7f7b71")
	var right_axis := Vector3(.9375,0,-.3481)
	piece(top_at+down*3.68+right_axis*2.33+Vector3.UP*18.77,Vector3(1.44,.28,1.44),STONE[0],Basis(right_axis,Vector3.UP,right_axis.cross(Vector3.UP)))
	# 왼쪽은 넓은 시멘트 비탈, 오른쪽은 좁은 갓돌
	for side: float in [-1.,1.]:
		var prev := Vector3.ZERO
		for i in range(0,lips.size()-(6 if side<0. else 0),3):
			var lip: Array = lips[i]
			var a := Vector3(lip[0],lip[2],-lip[1])
			var c := Vector3(lip[3],lip[5],-lip[4])
			var left := a if a.x<c.x else c
			var right := c if a.x<c.x else a
			var out := (left-right).normalized()*(1. if side<0. else -1.)
			var p := (left if side<0. else right)+out*(.85 if side<0. else .16)
			if i>0:
				span(prev-Vector3.UP*.10,p-Vector3.UP*.10,1.7 if side<0. else .34,.40,"s#8b8778")
			prev = p
	# 돌기둥 둘. 새긴 글은 지어낸 말 대신 비워 둔다.
	for spot: Array in [[Vector2(282.15,183.45),.38],[Vector2(276.35,181.75),.40]]:
		var p: Vector2 = spot[0]
		var y := road_at(p+Vector2(.3,-.9))
		if is_nan(y):
			y = 18.86
		var w: float = spot[1]
		piece(Vector3(p.x,y+1.45,-p.y),Vector3(w,3.1,w),"s#8f8c84",Basis(Vector3.UP,.35))
		piece(Vector3(p.x,y+3.06,-p.y),Vector3(w*.72,.16,w*.72),"s#8f8c84",Basis(Vector3.UP,.35))
		piece(Vector3(p.x,y+.02,-p.y),Vector3(w+.35,.22,w+.35),"s#77746b",Basis(Vector3.UP,.35))
		feet.append(Vector3(p.x,y,-p.y))
	# 지붕 달린 게시판
	var board := Vector3(283.15,18.95,-183.15)
	var look := Basis(Vector3.UP,-.42)
	for x: float in [-.52,.52]:
		piece(board+look*Vector3(x,.95,0),Vector3(.08,2.1,.08),"4a3428",look)
	piece(board+look*Vector3(0,1.35,0),Vector3(1.0,.85,.06),"4a3428",look)
	piece(board+look*Vector3(0,1.35,.035),Vector3(.90,.75,.02),"2f5a4c",look)
	for item: Array in [[-.24,1.42,.24,.32],[.05,1.34,.22,.30],[.30,1.44,.18,.26]]:
		piece(board+look*Vector3(item[0],item[1],.05),Vector3(item[2],item[3],.004),"e4e1d6",look)
	piece(board+look*Vector3(0,2.02,.05),Vector3(1.35,.06,.50),TILE,look*Basis(Vector3.RIGHT,.18))
	piece(board+look*Vector3(0,2.08,-.02),Vector3(1.38,.08,.12),"2e3134",look)
	feet.append(board)

# 계단 오른쪽 위의 크림색 집. 몸체와 지붕은 기존 집을 쓴다.
func upper_house() -> void:
	frame(Vector3(281.1,0,-193.6),Vector3(3.3,0,8.5)/9.118)
	b(4.56,24.27,.06,9.2,5.44,.12,"2#c9bda0")
	b(4.56,24.0,.13,9.2,.06,.02,"9b907a")
	pane(1.1,2.9,24.6,25.5,.13,2)
	pane(5.7,7.5,24.6,25.5,.13,2)
	pane(5.9,7.3,22.3,23.2,.13,2)
	for i in 5:
		b(3.9+i*.10,25.2,.14,.04,.34,.03,"4a3f35")
	b(4.1,25.2,.13,.56,.40,.02,"6b6152")
	bar(Vector3(9.0,21.6,.18),Vector3(9.0,26.1,.18),.08,"4b3a30")

# 계단 꼭대기 길 건너의 돌문. 몸체는 ShrineYard.gd가 짓고 여기서는 막는 자리만 적는다.
func gate_top() -> void:
	var x := Vector3(.9375,0,-.3481)
	wall = Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),Vector3(274.55,0,-194.9))
	for side: float in [-1.,1.]:
		for z: float in [-.5,0.,.5]:
			feet.append(wall*Vector3(side*1.9,23.5,z))
	wall = Transform3D.IDENTITY

# 층층이 다듬은 소나무
func pines(trees := [[Vector3(283.3,20.2,-185.9),1.05],[Vector3(282.0,21.4,-188.6),.85]]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 103
	const BARK := ["54463a","5f5042","4a3e34"]
	const NEEDLES := ["3c5e2d","4a6e36","30502a","5f8040"]
	var shades: Array[Transform3D] = []
	var tufts := {}
	for tint in NEEDLES:
		tufts[tint] = []
	for tree: Array in trees:
		var foot: Vector3 = tree[0]
		var size: float = tree[1]
		var turn := rng.randf()*TAU
		# 굽은 줄기
		var spine := [foot-Vector3.UP*.4]
		for k in 5:
			spine.append(foot+(Vector3.UP*(.35+k*.52)+Vector3(cos(turn+k*2.1),0,sin(turn+k*2.1))*.17)*size)
		for k in spine.size()-1:
			var thick := lerpf(.17,.06,k/4.)*size
			span(spine[k],spine[k+1],thick,thick,BARK[k%3])
		# 가지마다 납작한 잎 뭉치 네댓 개를 단다. 위로 갈수록 짧다.
		for k in 11:
			var t := .48+k*.052
			var level := t*(spine.size()-1)
			var n := mini(int(level),spine.size()-2)
			var root: Vector3 = (spine[n] as Vector3).lerp(spine[n+1],minf(1.,level-n))
			var angle := turn+k*2.4
			var reach := lerpf(1.0,.30,smoothstep(.48,1.,t))*size*rng.randf_range(.85,1.1)
			if k==10:
				reach = .04
			var tip := root+Vector3(cos(angle)*reach,.12*size,sin(angle)*reach)
			span(root,tip,.05*size,.05*size,BARK[k%3])
			for m in 5:
				var off := Vector3(cos(m*1.57+k),0,sin(m*1.57+k))*(.25*size if m else 0.)
				var r := rng.randf_range(.22,.31)*size
				var center := tip+off+Vector3.UP*rng.randf_range(-.04,.06)*size
				shades.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(r*.95,r*.30,r*.95)),center))
				for q in 46:
					var a := rng.randf()*TAU
					var h := sqrt(rng.randf())
					var up := sqrt(maxf(0.,1.-h*h))*(1. if rng.randf()<.56 else -.8)
					var out := Vector3(cos(a)*(h+.15),up*.75+.12,sin(a)*(h+.15)).normalized()
					var side := out.cross(Vector3(sin(a*3.),.1,cos(a*3.))).normalized()
					var long := rng.randf_range(.12,.18)*size
					tufts[NEEDLES[rng.randi()%4]].append(Transform3D(Basis(side,out,side.cross(out)).scaled_local(Vector3.ONE*long),center+Vector3(cos(a)*h*r*.72,up*r*.20,sin(a)*h*r*.72)))
	needles(leaf_shade(34,.17),shades,"2b4322",true)
	for tint: String in tufts:
		needles(needle_tuft(),tufts[tint],tint,false)

# 부챗살로 벌어진 솔잎 한 다발. 뿌리는 원점이고 길이는 1이다.
func needle_tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var turn := Basis(Vector3.UP,TAU*i/7.+.4*sin(i*2.3))*Basis(Vector3.RIGHT,.30+.62*fmod(i*.618,1.))
		for q: Vector3 in [Vector3(-.055,0,0),Vector3(.055,0,0),Vector3(0,.8+.2*sin(i*1.7),0)]:
			st.set_normal((turn*Vector3.UP+Vector3.UP).normalized())
			st.add_vertex(turn*q)
	return st.commit()

# 잎 다발 속을 채우고 그림자를 드리우는 어두운 흩은 잎. 둥근 뭉치와 달리 바닥에 동그란 점이 지지 않는다.
func leaf_shade(count: int,size: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in count:
		var out := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()*pow(rng.randf(),.42)
		var turn := Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-.8,.8))
		var long := size*rng.randf_range(.9,1.7)
		for q: Vector3 in [Vector3(-size*.45,0,-long*.4),Vector3(size*.45,0,-long*.4),Vector3(0,0,long)]:
			st.add_vertex(out+turn*q)
	return st.commit()

func needles(mesh: Mesh,spots: Array,tint: String,shadow: bool) -> void:
	if spots.is_empty():
		return
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i,spots[i])
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.roughness = 1.
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MultiMeshInstance3D.new()
	node.name = "Needles"
	node.multimesh = many
	node.material_override = mat
	node.visibility_range_end = 160. if shadow else 90.
	# 그림자는 leaf_shade가 대신 드리운다.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

# 계단 왼쪽의 흰 콘크리트 전봇대
func big_pole() -> void:
	var foot := Vector3(275.75,18.4,-182.95)
	tube(tubes,foot+Vector3.UP*6.0,.17,12.4,"c9c7bf")
	for h: float in [3.1,6.4,7.2,9.6]:
		tube(tubes,foot+Vector3.UP*h,.182,.05,"8b8982")
	var across := Vector3(.95,0,.3).normalized()
	var turn := Basis(across,Vector3.UP,across.cross(Vector3.UP))
	for side: float in [-.42,.42]:
		tube(tubes,foot+across*side+Vector3.UP*7.6,.21,.75,"b9b8b0")
	piece(foot+Vector3.UP*8.1,Vector3(1.4,.08,.10),"74746d",turn)
	for h: float in [10.3,11.2]:
		piece(foot+Vector3.UP*h,Vector3(1.9,.08,.09),"74746d",turn)
		for s: float in [-.82,-.4,.4,.82]:
			piece(foot+across*s+Vector3.UP*(h+.12),Vector3(.07,.16,.07),"d8d5ca",turn)
			hang_wire(foot+across*s+Vector3.UP*(h+.2),Vector3(287.3,28.3+(h-10.3)*.6,-164.)+across*s*.8,.6)
	feet.append(foot)
