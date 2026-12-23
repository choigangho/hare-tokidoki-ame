extends "res://world/districts/east/SeaLot.gd"
## 동쪽 골목 건너편(N346·N327). 기둥 위에 뜬 나무 외벽 집과 그 아래 카페, 검은 외벽과 흰 발코니, 크림색 3층 가게.
## s, q는 SeaLot.gd와 같은 좌표다. 걷는 자리는 tools/world/sea_tower.py의 LOFT와 같다.
## 골목 쪽 세탁소 건물(B2580)은 남기고 그 동쪽 빈터에 지었다. 뒤에 집이 있어 깊이는 6 m로 사진보다 얕다(추정).
const YARD_LEFT := 38.75
const BOX_LEFT := 42.5
const BOX_RIGHT := 46.5
const TALL_RIGHT := 51.9
const SHOP_RIGHT := 55.6
const LINE_FRONT := 1.65
const LINE_BACK := -4.25
const UNDER := 2.62
const BOX_TOP := 5.55
const DARK_TOP := 8.35
const WHITE_TOP := 11.2
const CEDAR := "cedar"
const NIGHT := "night_siding"
const WHITE_COAT := "white_plaster"
const CREAM_WALL := "cream_wall"
const HONEY := "honey_board"
const GREY_RIB := "grey_rib"
const LEG := "7f898c"
const TRIM_GREY := "4b4d50"

func source(skin: String) -> Array:
	match skin:
		CEDAR:
			return ["p_wood_fade",2.1,"b9a090"]
		HONEY:
			return ["p_wood_fade",1.6,"e8a560"]
		NIGHT:
			return ["p_siding_wood",1.7,"4a3d3a"]
		GREY_RIB:
			return ["p_siding_rib",1.5,"74797c"]
		WHITE_COAT:
			return ["p_mortar_spray",2.8,"eceae4"]
		CREAM_WALL:
			return ["p_mortar_spray",2.4,"e3d6b8"]
	return super.source(skin)

func build(_world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	yard(height)
	cedar_box()
	porch(height)
	tall_house(height)
	cream_shop(height)
	skins()

# 세로 판자. 가로 판자 그림을 90도 돌려 쓴다.
func upright(x0: float,x1: float,y0: float,y1: float,z: float,skin: String) -> void:
	quad([Vector3(x0,y0,z),Vector3(x1,y0,z),Vector3(x1,y1,z),Vector3(x0,y1,z)],[Vector2(y0,x0),Vector2(y0,x1),Vector2(y1,x1),Vector2(y1,x0)],skin)

# 모서리에서 벽의 음영이 둥글게 번지지 않게 면마다 나눈다.
func quad(points: Array,uv: Array,skin: String) -> void:
	if not sheets.has(skin):
		var fresh := SurfaceTool.new()
		fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
		fresh.set_smooth_group(-1)
		sheets[skin] = fresh
	super.quad(points,uv,skin)

func side(s0: float,q0: float,s1: float,q1: float) -> float:
	return line(spot_at(s0,q0),spot_at(s1,q1),STREET)

func floor_plate(s0: float,s1: float,q0: float,q1: float,y: float,skin: String) -> void:
	quad([Vector3(s0,y,q1),Vector3(s1,y,q1),Vector3(s1,y,q0),Vector3(s0,y,q0)],[Vector2(s0,q1),Vector2(s1,q1),Vector2(s1,q0),Vector2(s0,q0)],skin)

func ceiling(s0: float,s1: float,q0: float,q1: float,y: float,skin: String) -> void:
	quad([Vector3(s0,y,q0),Vector3(s1,y,q0),Vector3(s1,y,q1),Vector3(s0,y,q1)],[Vector2(s0,q0),Vector2(s1,q0),Vector2(s1,q1),Vector2(s0,q1)],skin)

# 창틀 색을 고를 수 있는 넓은 창
func light(x: float,y: float,w: float,h: float,count: int,z: float,frame: String,cloth:="") -> void:
	b(x,y,z+.02,w+.14,h+.14,.08,frame)
	b(x,y,z+.055,w,h,.02,"39464a")
	if cloth:
		b(x,y,z+.064,w-.05,h-.06,.008,Color(cloth).darkened(.10).to_html(false))
		for i in roundi(w/.11):
			b(x-w*.5+.055+i*.11,y,z+.070,.07,h-.07,.008,cloth)
	for i in range(1,count):
		b(x-w*.5+w*i/count,y,z+.078,.05,h,.04,frame)
	b(x,y-h*.5-.09,z+.07,w+.18,.04,.14,frame)

# --- 주차 칸 -------------------------------------------------------------

func yard(height: Callable) -> void:
	line(FRONT_WEST,FRONT_EAST,STREET)
	floor_plate(YARD_LEFT,BOX_LEFT+.1,LINE_BACK,LINE_FRONT+.08,.028,TARMAC)
	b((YARD_LEFT+BOX_LEFT)*.5,.015,LINE_FRONT+.10,BOX_LEFT-YARD_LEFT,.045,.10,"a5a197")
	stripe(39.15,-3.9,39.15,1.1)
	stripe(41.75,-3.9,41.75,1.1)
	stripe(39.15,-3.9,41.75,-3.9)
	bay(YARD_LEFT,BOX_LEFT,-.3,.85,LINE_BACK-.12,LINE_BACK+.10,CMU)
	b((YARD_LEFT+BOX_LEFT)*.5,.87,LINE_BACK,BOX_LEFT-YARD_LEFT,.05,.28,"b9b6ac")
	# 카페 쪽 울타리. 칠이 벗겨져 녹슨 말뚝에 네모 철망을 걸었다.
	for i in 5:
		var q := -3.6+i*1.2
		rod(Vector3(42.15,0,q),Vector3(42.15,1.62,q),.027,"7a4a35")
		for item: Array in [[.18,.34],[.62,.71],[1.02,1.30]]:
			rod(Vector3(42.15,item[0]+.04*(i%3),q),Vector3(42.15,item[1]+.04*(i%2),q),.029,"b9b1a2")
	for i in 14:
		bar(Vector3(42.17,.10+i*.11,-3.6),Vector3(42.17,.10+i*.11,1.2),.005,"8b8a83")
	for i in 44:
		bar(Vector3(42.17,.06,-3.55+i*.11),Vector3(42.17,1.55,-3.55+i*.11),.005,"8b8a83")
	for item: Array in [[39.0,1.45,.62],[42.15,1.50,2.05]]:
		rod(Vector3(item[0],0,item[1]),Vector3(item[0],item[2],item[1]),.045,"d9722f")
		stand(item[0],item[1],height)
	# 주차장에서 나오는 차를 비추는 볼록거울
	disc(Vector3(42.15,2.02,1.52),.27,.05,"d9722f")
	disc(Vector3(42.15,2.02,1.56),.22,.03,"aebfc6")
	close("LoftYard_")
	var van := preload("res://world/roads/KeiVan.gd").new()
	van.name = "LoftVan"
	add_child(van)
	van.build(Color("e6e6e2"))
	van.transform = wall*Transform3D(Basis.IDENTITY,Vector3(40.45,.03,-1.75))

# --- 나무 외벽 집 --------------------------------------------------------

func cedar_box() -> void:
	# 서쪽: 네 칸 긴 창
	var w := side(BOX_LEFT,LINE_BACK,BOX_LEFT,LINE_FRONT)
	upright(0.,w,UNDER,BOX_TOP,0.,CEDAR)
	light(3.05,4.22,3.5,1.18,4,.0,"cdb48c","c9c8bf")
	b(w*.5,BOX_TOP+.03,.02,w+.10,.10,.16,"5b544d")
	b(w*.5,UNDER-.02,.0,w+.02,.12,.08,"5a5048")
	pipe([Vector3(.35,UNDER,.06),Vector3(.35,BOX_TOP,.06)],.035,"6c5d50")
	close("LoftCedarWest_")
	# 바다 쪽: 흰 세로 가리개를 친 창
	w = side(BOX_LEFT,LINE_FRONT,BOX_RIGHT,LINE_FRONT)
	upright(0.,w,UNDER,BOX_TOP,0.,CEDAR)
	light(2.55,4.25,1.95,1.62,2,.0,"e4ddcb","e8e8e2")
	b(w*.5,BOX_TOP+.03,.02,w+.10,.10,.16,"5b544d")
	b(w*.5,UNDER-.02,.0,w+.02,.12,.08,"5a5048")
	for x: float in [.02,w-.02]:
		b(x,(UNDER+BOX_TOP)*.5,.012,.07,BOX_TOP-UNDER,.07,"7c604b")
	b(.62,3.35,.05,.16,.22,.08,"3a3a39")
	close("LoftCedarFront_")
	w = side(BOX_RIGHT,LINE_FRONT,BOX_RIGHT,LINE_BACK)
	upright(0.,w,UNDER,BOX_TOP,0.,CEDAR)
	close("LoftCedarEast_")
	line(FRONT_WEST,FRONT_EAST,STREET)
	ceiling(BOX_LEFT,BOX_RIGHT,LINE_BACK,LINE_FRONT,UNDER,WHITE_COAT)
	floor_plate(BOX_LEFT-.05,BOX_RIGHT+.05,LINE_BACK,LINE_FRONT+.05,BOX_TOP+.05,KERB)
	close("LoftCedarRoof_")

# 떠 있는 집 아래. 쇠기둥, 카페 입구와 차림판, 낮은 콘크리트 담과 흰 자갈(N327).
func porch(height: Callable) -> void:
	line(FRONT_WEST,FRONT_EAST,STREET)
	floor_plate(BOX_LEFT-.3,TALL_RIGHT,LINE_BACK,LINE_FRONT+.08,.024,KERB)
	for at: Array in [[42.75,1.35],[46.2,1.35],[42.75,-1.55]]:
		rod(Vector3(at[0],0,at[1]),Vector3(at[0],UNDER,at[1]),.105,LEG)
		rod(Vector3(at[0],.02,at[1]),Vector3(at[0],.07,at[1]),.17,"6a7174")
		rod(Vector3(at[0],UNDER-.10,at[1]),Vector3(at[0],UNDER,at[1]),.17,"6a7174")
		stand(at[0],at[1],height)
	# 지붕 밑 가로보와 비스듬한 버팀대
	for q: float in [1.35,-1.55]:
		b((BOX_LEFT+BOX_RIGHT)*.5,UNDER-.09,q,BOX_RIGHT-BOX_LEFT-.1,.18,.12,LEG)
	bar(Vector3(42.75,2.48,1.3),Vector3(42.75,1.75,-1.5),.06,"8b7a62")
	# 뒤쪽 낮은 담과 꿀색 판자
	bay(BOX_LEFT,45.0,-.2,1.02,-2.15,-1.98,CMU)
	b(43.75,1.05,-2.06,2.54,.06,.24,"b3b0a7")
	upright(BOX_LEFT,45.0,1.08,2.05,-2.02,HONEY)
	b(43.75,2.08,-2.02,2.54,.08,.10,"3b332c")
	clad(BOX_LEFT,BOX_RIGHT,-.2,UNDER,-2.6,WHITE_COAT)
	b(43.7,.05,-1.72,2.1,.05,.42,"e2e0d8")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3271
	for i in 130:
		var r := rng.randf_range(.035,.065)
		piece(wall*Vector3(rng.randf_range(42.72,44.70),.085,rng.randf_range(-1.91,-1.53)),Vector3(r*1.4,r*.8,r),["eceae3","d9d6cd","f4f2ec"][rng.randi()%3],Basis(Vector3.UP,rng.randf()*TAU))
	# 유리문과 옆 유리벽
	b(45.75,1.18,-2.02,1.42,2.36,.08,"2f3a3b")
	b(45.42,1.20,-1.97,.60,2.12,.02,"70796f")
	b(46.10,1.20,-1.97,.60,2.12,.02,"5e6a65")
	b(45.76,1.05,-1.94,.03,.62,.05,"c9b27a")
	b(45.75,2.50,-2.0,1.42,.20,.06,"2f3a3b")
	block("桟橋珈琲",45.75,2.50,-1.96,.15,"efe6cf",4)
	b(45.75,.05,-1.55,1.3,.05,.72,"6b6259")
	for x: float in [43.4,45.0]:
		rod(Vector3(x,UNDER-.16,-.3),Vector3(x,UNDER-.02,-.3),.075,"2d2f30")
		rod(Vector3(x,UNDER-.175,-.3),Vector3(x,UNDER-.155,-.3),.06,"fff0cf")
	# 남색 차림판. 그림은 지어낸 등대 표시다.
	line(spot_at(42.95,-2.85),spot_at(42.95,-1.68),STREET)
	b(.55,.68,.0,1.18,1.36,.05,"223142")
	b(.55,1.38,.0,1.24,.05,.08,"6d4a2c")
	b(.24,.62,.03,.10,.44,.006,"dfe4e2")
	b(.24,.90,.03,.16,.05,.006,"dfe4e2")
	b(.24,.98,.03,.07,.10,.006,"dfe4e2")
	for k in 3:
		b(.24,.32-k*.05,.03,.30-.06*k,.016,.006,"dfe4e2")
	paint("SANBASHI",.27,1.18,.032,.10,"dfe4e2")
	b(.80,.78,.035,.52,.86,.03,"7a4f2c")
	b(.80,.78,.052,.44,.78,.006,"22282a")
	for item: Array in [[.98,"e2d9c2","9b5b35"],[.66,"d9cfb4","5f6f3a"]]:
		b(.80,item[0],.058,.34,.24,.004,item[1])
		disc(Vector3(.80,item[0],.062),.08,.004,item[2])
	stand(.2,.0,height)
	stand(.95,.0,height)
	# 울타리 앞의 긴 토분과 문 옆 우산꽂이
	line(FRONT_WEST,FRONT_EAST,STREET)
	for i in 4:
		put(["planter_flowers","planter_empty","planter_flowers","planter_flowers"][i],42.72,.02,.92-i*.70,["b9694a","c27a58","a85c40","b9694a"][i],PI*.5+[.03,-.05,.02,-.02][i])
	# 울타리 밑에 깔린 흰 자갈
	var white := RandomNumberGenerator.new()
	white.seed = 3272
	for i in 320:
		var r := white.randf_range(.030,.058)
		piece(wall*Vector3(42.38+white.randfn(0.,.085),.040+r*.25,white.randf_range(-2.4,1.15)),Vector3(r*1.4,r*.8,r),["eceae3","d9d6cd","f4f2ec","c9c6bd"][white.randi()%4],Basis(Vector3.UP,white.randf()*TAU))
	put("umbrella_stand",46.30,.02,-1.72)
	# 문 양옆 화분
	line(FRONT_WEST,FRONT_EAST,STREET)
	for item: Array in [[44.75,-1.45,.19],[46.12,-.9,.16]]:
		rod(Vector3(item[0],.02,item[1]),Vector3(item[0],.40,item[1]),item[2],"4a4f50")
		for k in 16:
			var turn := k*2.4
			var root := Vector3(item[0],.38,item[1])
			bar(root,root+Vector3(cos(turn)*.20,.34+.05*(k%4),sin(turn)*.20),.030,["4d6b3f","5e7d49","3f5a36"][k%3])
		stand(item[0],item[1],height)
	close("LoftPorch_")

# --- 검은 외벽과 흰 발코니 -------------------------------------------------

func tall_house(height: Callable) -> void:
	const WEST_WALL := 43.6
	const DARK_FRONT := -.75
	const TOWER := 50.35
	# 서쪽: 검은 외벽 위에 흰 상자가 얹힌다.
	var w := side(WEST_WALL,LINE_BACK,WEST_WALL,DARK_FRONT)
	clad(0.,w,BOX_TOP,DARK_TOP,0.,NIGHT)
	light(1.35,7.15,1.15,.72,2,.0,"b8b6ae")
	b(w*.5,DARK_TOP+.03,.02,w+.10,.10,.14,TRIM_GREY)
	close("LoftDarkWest_")
	w = side(45.0,LINE_BACK,45.0,DARK_FRONT-.15)
	clad(0.,w,DARK_TOP,WHITE_TOP,0.,WHITE_COAT)
	light(1.2,9.95,.80,.62,1,.0,"b8b6ae")
	pipe([Vector3(2.75,DARK_TOP,.06),Vector3(2.75,WHITE_TOP-.1,.06)],.035,"d9d8d2")
	b(w*.5,WHITE_TOP+.03,.02,w+.10,.10,.14,TRIM_GREY)
	close("LoftWhiteWest_")
	# 바다 쪽
	w = side(WEST_WALL,DARK_FRONT,TOWER,DARK_FRONT)
	clad(0.,w,BOX_TOP,DARK_TOP,0.,NIGHT)
	clad(BOX_RIGHT-WEST_WALL,w,UNDER,BOX_TOP,0.,WHITE_COAT)
	light(1.45,7.05,1.3,1.15,2,.0,"b8b6ae","b9b6a8")
	for y: float in [4.35,7.25]:
		light(4.95,y,2.5,1.75,3,.0,"8d9293","c6c3b6" if y>5. else "")
	b(w*.5-.6,DARK_TOP+.03,.02,w,.10,.14,TRIM_GREY)
	close("LoftDarkFront_")
	w = side(45.0,DARK_FRONT-.15,TOWER,DARK_FRONT-.15)
	clad(0.,w,DARK_TOP,WHITE_TOP,0.,WHITE_COAT)
	light(1.7,9.8,1.8,1.3,3,.0,"8d9293","d5d3c9")
	light(4.2,9.95,.8,.9,1,.0,"8d9293")
	b(w*.5,WHITE_TOP+.03,.02,w+.10,.10,.14,TRIM_GREY)
	close("LoftWhiteFront_")
	# 허공에 내민 흰 발코니 두 개. 작은 네모 구멍이 있다.
	for item: Array in [[46.75,50.2,2.62,3.95],[46.95,50.2,5.62,6.95]]:
		var out := 1.45
		w = side(item[0],out,item[1],out)
		clad(0.,w,item[2],item[3],0.,WHITE_COAT)
		for k in 3:
			b(w-.42-k*.42,item[3]-.42,.004,.13,.13,.012,"3d4447")
		b(w*.5,item[3]+.02,-.08,w+.04,.05,.22,"c9c8c1")
		close("LoftBalcony_")
		w = side(item[0],DARK_FRONT,item[0],out)
		clad(0.,w,item[2],item[3],0.,WHITE_COAT)
		b(w*.5,item[3]+.02,-.08,w+.04,.05,.22,"c9c8c1")
		w = side(item[1],out,item[1],DARK_FRONT)
		clad(0.,w,item[2],item[3],0.,WHITE_COAT)
		b(w*.5,item[3]+.02,-.08,w+.04,.05,.22,"c9c8c1")
		line(FRONT_WEST,FRONT_EAST,STREET)
		ceiling(item[0],item[1],DARK_FRONT,out,item[2],WHITE_COAT)
		floor_plate(item[0],item[1],DARK_FRONT,out,item[2]+.18,KERB)
		close("LoftBalconySide_")
	# 1층: 짙은 녹색 벽과 문, 자전거
	line(FRONT_WEST,FRONT_EAST,STREET)
	clad(BOX_RIGHT,TOWER,-.3,UNDER,-1.35,WHITE_COAT)
	upright(BOX_RIGHT,TOWER,.0,UNDER,-1.33,NIGHT)
	b(47.6,1.08,-1.30,.92,2.12,.06,"3f5d52")
	b(47.6,1.45,-1.26,.55,.95,.02,"8fa09a")
	rod(Vector3(47.95,1.05,-1.24),Vector3(47.95,1.25,-1.24),.018,"c9b27a")
	b(49.15,1.35,-1.30,1.5,1.25,.05,"3b4142")
	b(49.15,1.35,-1.27,1.36,1.11,.02,"57645f")
	b(48.35,1.45,-1.25,.22,.34,.10,"9aa09c")
	b(BOX_RIGHT+.06,UNDER*.5,-1.95,.12,UNDER,1.3,"dcdad2")
	outdoor(49.6,.03,-.98,.74,.56)
	rod(Vector3(46.9,0,1.2),Vector3(46.9,2.62,1.2),.07,LEG)
	rod(Vector3(50.05,0,1.2),Vector3(50.05,2.62,1.2),.07,LEG)
	stand(46.9,1.2,height)
	stand(50.05,1.2,height)
	close("LoftEntry_")
	# 짙은 회색 계단실
	w = side(TOWER,.55,TALL_RIGHT,.55)
	clad(0.,w,-.3,WHITE_TOP-.35,0.,GREY_RIB)
	for y: float in [3.6,6.4,9.2]:
		b(w*.5,y,.02,.42,1.35,.05,"b8b6ae")
		b(w*.5,y,.05,.32,1.25,.02,"39464a")
	b(w*.5,1.1,.02,.95,2.2,.05,"2f3335")
	b(w*.5,1.1,.05,.80,2.05,.02,"4c5557")
	b(w*.5,2.55,.25,1.3,.08,.5,"55595b")
	b(w*.5,WHITE_TOP-.32,.02,w+.08,.10,.14,TRIM_GREY)
	close("LoftTower_")
	for ends: Array in [[TOWER,LINE_BACK,TOWER,.55],[TALL_RIGHT,.55,TALL_RIGHT,LINE_BACK]]:
		w = side(ends[0],ends[1],ends[2],ends[3])
		clad(0.,w,-.3,WHITE_TOP-.35,0.,GREY_RIB)
		b(w*.5,WHITE_TOP-.32,.02,w+.08,.10,.14,TRIM_GREY)
	close("LoftTowerSide_")
	# 뒤쪽과 지붕
	w = side(TALL_RIGHT,LINE_BACK,WEST_WALL,LINE_BACK)
	clad(0.,w,-.3,DARK_TOP,0.,NIGHT)
	for y: float in [1.6,4.4,7.1]:
		light(2.6,y,1.4,.9,2,.0,"b8b6ae")
		light(5.9,y,1.0,.8,1,.0,"b8b6ae")
	close("LoftRear_")
	w = side(TALL_RIGHT,LINE_BACK,45.0,LINE_BACK)
	clad(0.,w,DARK_TOP,WHITE_TOP,0.,WHITE_COAT)
	light(3.4,9.9,1.5,.9,2,.0,"b8b6ae")
	w = side(WEST_WALL,LINE_BACK,BOX_LEFT,LINE_BACK)
	clad(0.,w,-.3,BOX_TOP,0.,WHITE_COAT)
	line(FRONT_WEST,FRONT_EAST,STREET)
	floor_plate(WEST_WALL,45.05,LINE_BACK,DARK_FRONT,DARK_TOP+.04,KERB)
	floor_plate(45.,TOWER,DARK_FRONT-.15,DARK_FRONT,DARK_TOP+.04,KERB)
	floor_plate(45.,TOWER+.05,LINE_BACK,DARK_FRONT-.15,WHITE_TOP+.04,KERB)
	floor_plate(TOWER,TALL_RIGHT,LINE_BACK,.55,WHITE_TOP-.31,KERB)
	outdoor(47.2,WHITE_TOP+.05,-2.6,.8,.62)
	close("LoftRoofs_")

# --- 크림색 3층 가게 -------------------------------------------------------

func cream_shop(height: Callable) -> void:
	const TOP := 8.75
	var w := side(TALL_RIGHT+.02,1.15,SHOP_RIGHT,1.15)
	clad(0.,w,2.62,TOP,0.,CREAM_WALL)
	for y: float in [4.35,7.1]:
		light(1.0,y,1.15,1.25,2,.0,"8a7a62","d8d2c0")
		light(2.72,y,1.15,1.25,2,.0,"8a7a62","d8d2c0" if y>5. else "a9b0a4")
		b(w*.5,y-1.0,.03,w,.07,.08,"b7a582")
	b(w*.5,TOP+.04,.04,w+.16,.14,.24,"a89671")
	# 천막과 유리문. 실과 천을 파는 가게다.
	clad(0.,.22,-.3,2.62,0.,CREAM_WALL)
	clad(w-.22,w,-.3,2.62,0.,CREAM_WALL)
	b(w*.5,1.28,-.35,w-.4,2.6,.05,"3a3029")
	for i in 4:
		var x := .62+i*.81
		b(x,1.22,-.30,.76,2.26,.05,"6b4f38")
		b(x,1.38,-.27,.62,1.72,.02,["66705f","77765f","5e6961","6f7363"][i])
	for k in 9:
		b(.45+k*.12,.86+.07*(k%3),-.25,.09,.20,.02,["b5533c","d8a13b","4f7f8a","8c5a86","d9d0b8"][k%5])
	quad_plate(Vector3(.05,2.98,.02),Vector3(w-.05,2.98,.02),.72,-.36,"8c3f38")
	b(w*.5,2.53,.73,w-.1,.17,.02,"8c3f38")
	paint("糸と布　ことり屋",w*.5,2.535,.745,.12,"f0e6d2")
	b(w+.02,5.6,.42,.10,2.5,.66,"efe6cf")
	b(w+.02,5.6,.42,.12,2.58,.05,"7a5b3a")
	close("LoftShopFront_")
	for face_side: float in [-1.,1.]:
		flag("糸と布",w+.02,5.65,.42,face_side*.06,.40,"5b3427",5)
	close("LoftShopSign_")
	for ends: Array in [[SHOP_RIGHT,1.15,SHOP_RIGHT,LINE_BACK],[SHOP_RIGHT,LINE_BACK,TALL_RIGHT,LINE_BACK],[TALL_RIGHT+.02,LINE_BACK,TALL_RIGHT+.02,1.15]]:
		w = side(ends[0],ends[1],ends[2],ends[3])
		clad(0.,w,-.3,TOP,0.,CREAM_WALL)
		b(w*.5,TOP+.04,.03,w+.1,.14,.2,"a89671")
		if ends[0]==SHOP_RIGHT:
			for y: float in [1.7,4.4,7.1]:
				light(w*.38,y,1.0,.8,2,.0,"8a7a62")
			pipe([Vector3(w-.4,.0,.07),Vector3(w-.4,TOP-.1,.07)],.04,"b7a582")
	line(FRONT_WEST,FRONT_EAST,STREET)
	floor_plate(TALL_RIGHT,SHOP_RIGHT,LINE_BACK,1.15,TOP+.02,KERB)
	# 문 앞 화분과 자전거
	for x: float in [52.35,55.15]:
		rod(Vector3(x,.01,1.42),Vector3(x,.32,1.42),.15,"9a5a3e")
		for k in 14:
			var turn := k*2.4
			bar(Vector3(x,.30,1.42),Vector3(x+cos(turn)*.17,.52+.04*(k%4),1.42+sin(turn)*.17),.030,["4d6b3f","6b8a4e","3f5a36"][k%3])
		stand(x,1.42,height)
	close("LoftShopSide_")
	bicycle(48.75,.35,.12,"3f6a78",height)
	close("LoftBike_")
