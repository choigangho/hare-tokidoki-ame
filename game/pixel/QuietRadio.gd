extends "res://pixel/QuietRow.gd"
# 라디오와 선풍기를 고쳐 주는 집(옛 B2364·B2365 자리, QuietLife.gd 가 부른다). 바다 쪽 비탈에 서서 길에서는 위층만 보인다.
# 길가 창을 통째로 열어 두고 그 안에서 고친다. 창턱의 한 대는 늘 켜 두고, 다 고친 것에는 이름표를 단다. 민트색 하나로 모았다. 그림은 own/shore.py.
# Kit 의 자리: u 는 길에서 볼 때 왼쪽(동)에서 오른쪽(서), d 는 안쪽(바다 쪽).
const R_ := Vector3(-88.7,0.,-70.42)
const TURN_R := PI+.113
const LONG_R := 13.8
const DEEP_R := 4.4
const EAVE_R := 22.30
const FOOT_R := 14.2
const FL_R := 18.75
const SHOP_R := Rect2(6.72,19.50,3.40,1.45)      # 열어 둔 창
const DOOR_R := Rect2(5.25,18.77,.92,1.95)
const HOME_R := Rect2(1.7,19.45,1.7,1.10)
const SMALL_R := Rect2(11.4,19.95,1.35,.95)
const DECK_R := Vector2(5.0,10.3)      # 길과 창 사이를 메운 널
const Lane_ := preload("res://pixel/Midway1.gd")

static func local(x: float,z: float) -> Vector2:
	var a := x-R_.x
	var b := z-R_.z
	return Vector2(a*cos(TURN_R)-b*sin(TURN_R),-a*sin(TURN_R)-b*cos(TURN_R))
static func walk_y(u: float,d: float,x: float) -> float:      # 길 밖에서 설 수 있는 높이
	if d>-.10 and d<DEEP_R: return -INF
	return Lane_.road(x)+.02 if u>DECK_R.x+.05 and u<DECK_R.y-.05 and d<=-.10 else -INF

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 2364
	start(life.village,R_,TURN_R)
	shell_r()
	deck_r()
	workshop()
	counter()
	roof_r()

func shell_r() -> void:
	kit.punched("wr_wall",0.,LONG_R,18.30,EAVE_R,.0,[SHOP_R,DOOR_R,HOME_R,SMALL_R],EAVE_R)
	kit.punched("kh_char",0.,LONG_R,FOOT_R,18.30,.0,[],18.30)
	kit.box("cf_beam",-.02,LONG_R+.02,18.22,18.36,-.05,.0)
	for u: float in [0.,4.45,10.65,LONG_R]: kit.box("sl_ivory",clampf(u-.06,0.,LONG_R-.12),clampf(u+.06,.12,LONG_R),18.36,EAVE_R,-.035,.0)
	for k: Array in [[0.,-1.],[LONG_R,1.]]:
		kit.flank("wr_wall",k[0],18.30,EAVE_R,0.,DEEP_R,k[1])
		kit.flank("kh_char",k[0],FOOT_R,18.30,0.,DEEP_R,k[1])
	# 살림집 창과 작은 창
	for h: Array in [[HOME_R,"wb_cur",.7],[SMALL_R,"of_drape1",.35]]:
		for s: float in [1.,-1.]: kit.flank("sl_ivory",h[0].position.x if s>0. else h[0].end.x,h[0].position.y,h[0].end.y,0.,.16,s)
		board(h[1],h[0],.13)
		kit.casing("sl_ivory",h[0],.03,Vector2i(2,1),.06,.09,.03)
		kit.box("sl_ivory",h[0].position.x-.08,h[0].end.x+.08,h[0].position.y-.07,h[0].position.y,-.09,.05)
		brow("wr_roof",h[0].position.x-.16,h[0].end.x+.16,h[0].end.y+.30,.36,.12)
		town.lamp(kit.p(h[0].get_center().x,h[0].get_center().y,-.4),"ffc070",h[2],1.9)
	kit.pipe("sl_grey",LONG_R-.2,-.07,FOOT_R,EAVE_R-.05,.040)
	# 바다 쪽 벽: 아래 골목에서 올려다보인다
	go(kit.p(LONG_R,0.,DEEP_R),-kit.right)
	var sea_ := [Rect2(1.4,19.5,1.5,1.1),Rect2(4.6,19.3,3.2,1.3),Rect2(10.2,19.5,1.5,1.1)]
	kit.punched("wr_wall",0.,LONG_R,18.30,EAVE_R,.0,sea_,EAVE_R)
	kit.punched("kh_char",0.,LONG_R,FOOT_R,18.30,.0,[],18.30)
	for h: Rect2 in sea_:
		board("wb_cur",h,.05)
		kit.casing("sl_ivory",h,.02,Vector2i(3 if h.size.x>2. else 2,1),.06,.09,.03)
	kit.stand(R_,TURN_R)

func deck_r() -> void:      # 널은 길의 기울기를 따라 한 장씩 조금 높아진다
	var u := DECK_R.x
	while u<DECK_R.y-.01:
		var x: float = kit.p(u+.09,0.,-.35).x
		var out: float = -(Lane_.sea(x)-kit.p(u+.09,0.,0.).z)/kit.deep.z      # 길 끝까지
		var y: float = Lane_.road(x)+.035+dice.randf()*.006
		kit.box("wr_deck",u+.006,u+.168,y-.05,y,-out-.06,-.005)
		u += .174
	for a: float in [DECK_R.x+.1,DECK_R.y-.1]: kit.beam("cf_beam",kit.p(a,18.3,-.02),kit.p(a,Lane_.road(kit.p(a,0.,-.4).x)-.04,-.55),.09,.09)

func set_r(k: int,u: float,y: float,d: float,big := 1.,tag := -1) -> void:      # 라디오 한 대. d 는 앞판의 자리
	var s: Vector2 = town.extent("wr_set%d"%k)*big
	board("wr_set%d"%k,Rect2(u-s.x*.5,y,s.x,s.y),d)
	kit.box(["wr_case","cf_red","sl_ivory","wb_board"][k],u-s.x*.5,u+s.x*.5,y,y+s.y,d+.004,d+.17*big)
	stick("cf_iron",kit.p(u+s.x*.36,y+s.y,d+.12*big),kit.p(u+s.x*.62,y+s.y+.26*big,d+.13*big),.010)
	if tag>=0:
		board("wr_tag%d"%tag,Rect2(u-s.x*.46,y+s.y*.10,.105,.147),d-.012)
		stick("cf_red",kit.p(u-s.x*.35,y+s.y*.10+.13,d-.010),kit.p(u-s.x*.28,y+s.y,d-.006),.008)

func fan(u: float,y: float,d: float,big := 1.,tag := -1) -> void:      # 선풍기: 둥근 받침, 대, 날개, 철망
	var o: Vector3 = kit.p(u,y,d)
	kit.turn("sl_ivory",o,[[.05*big,.0],[.05*big,.11*big],[.0,.13*big]],12)
	stick("sl_ivory",o,o+Vector3.UP*.24*big,.035*big)
	var c: Vector3 = o+Vector3.UP*.40*big
	var r := .175*big
	kit.beam("wr_wall",c+kit.deep*.02,c+kit.deep*.15*big,.085*big,.085*big)
	board("wr_blade",Rect2(u-r*.92,y+.40*big-r*.92,r*1.84,r*1.84),d-.015)
	for z: float in [-.055,.012]: wheel("sl_ivory",c+kit.deep*z*big,kit.right,Vector3.UP,r,.011,5 if z<0. else 3)
	if tag>=0: board("wr_tag%d"%tag,Rect2(u+.03,y+.10*big,.105,.147),d-.05)

func workshop() -> void:
	const TOP_R := 21.75
	const IN_ := Vector2(6.35,10.5)
	const BACK_R := 2.75
	for s: float in [1.,-1.]: kit.flank("sl_ivory",SHOP_R.position.x if s>0. else SHOP_R.end.x,SHOP_R.position.y,SHOP_R.end.y,0.,.14,s)
	kit.casing("sl_ivory",SHOP_R.grow(.05),.0,Vector2i.ONE,.07,.12)
	kit.punched("mn_rest",IN_.x,IN_.y,FL_R,TOP_R,.14,[SHOP_R],TOP_R)
	kit.flat("wb_pine",IN_.x,IN_.y,.14,BACK_R,FL_R)
	kit.flat("wb_pine",IN_.x,IN_.y,.14,BACK_R,TOP_R,true)
	kit.flank("mn_rest",IN_.x,FL_R,TOP_R,.14,BACK_R,1.)
	kit.flank("mn_rest",IN_.y,FL_R,TOP_R,.14,BACK_R,-1.)
	town.face("mn_rest",kit.p(IN_.x,TOP_R,BACK_R),kit.right,Vector3.DOWN,Vector2(IN_.y-IN_.x,TOP_R-FL_R))
	board("wr_back",Rect2(6.42,19.35,4.0,1.875),BACK_R-.01)
	# 창 밑의 작업대. 노인이 아닌 젊은 주인이 길을 보고 앉는다
	kit.box("wb_pine",6.72,10.12,FL_R+.60,FL_R+.655,.16,.92)
	kit.box("wr_wall",6.72,10.12,FL_R+.10,FL_R+.60,.20,.24)
	var y := FL_R+.655
	kit.box("wb_board",8.22,8.86,y,y+.008,.30,.78)
	crate("wr_open","wr_case",7.98,y+.008,.66,.17,"",.88)
	for k: Array in [[8.30,.44,.35,"cf_red"],[8.37,.40,.33,"cf_brass"],[8.78,.42,.30,"cf_iron"]]: stick(k[3],kit.p(k[0],y+.018,k[1]),kit.p(k[0]+.03,y+.018,k[1]+.15),.016)
	for i in 5: kit.turn(["cf_brass","ot_tin"][i%2],kit.p(8.94+.09*(i%3),y,.42+.10*floorf(i/3.)),[[.03,.0],[.03,.032],[.0,.032]],7)
	kit.box("ot_tin",9.0,9.24,y,y+.05,.62,.78)
	for i in 6: kit.beam("cf_brass",kit.p(9.04+i*.034,y+.052,.65),kit.p(9.05+i*.034,y+.052,.75),.012,.012)
	# 팔 달린 작업등
	stick("cf_iron",kit.p(7.55,y,.74),kit.p(7.42,y+.42,.70),.020)
	stick("cf_iron",kit.p(7.42,y+.42,.70),kit.p(7.84,y+.60,.62),.020)
	kit.turn("wr_wall",kit.p(7.90,y+.50,.60),[[.11,.0],[.10,.04],[.0,.10]],12)
	town.lamp(kit.p(7.95,y+.40,.50),"ffd08a",1.5,2.2)
	pendant(8.75,20.98,1.6,TOP_R,"ffbe70",1.5,3.6)
	life.later.append(["wr_fixer_solder",kit.p(8.50,FL_R+.05,1.20),TURN_R])
	kit.turn("wb_pine",kit.p(8.50,FL_R,1.26),[[.46,.0],[.46,.17],[.42,.17],[.42,.03],[.0,.03]],12)
	# 뒤 선반: 다 고친 것에 이름표
	for k: Array in [[0,6.95,.9,0],[3,7.42,1.,1],[1,9.55,1.,0],[2,10.02,.8,1]]: set_r(k[0],k[1],19.98 if k[0]!=2 else 19.98,2.50,k[2],k[3])
	kit.box("wb_pine",6.42,10.42,19.93,19.98,2.42,2.74)
	kit.box("wb_pine",6.42,10.42,19.30,19.35,2.36,2.74)
	for k: Array in [[3,6.85,1.1,-1],[0,7.40,1.,-1],[1,10.05,1.1,-1]]: set_r(k[0],k[1],19.35,2.46,k[2],k[3])
	fan(9.45,19.35,2.55,.95,2)

func counter() -> void:
	# 창턱: 소리 나는 라디오 한 대와 찾아갈 것 하나
	kit.box("wb_pine",SHOP_R.position.x-.14,SHOP_R.end.x+.14,SHOP_R.position.y-.055,SHOP_R.position.y+.005,-.24,.16)
	for u: float in [6.9,8.42,9.94]: kit.beam("sl_ivory",kit.p(u,19.18,-.01),kit.p(u,19.44,-.19),.04,.04)
	set_r(2,9.62,19.505,-.13,1.12)
	town.lamp(kit.p(9.75,19.75,-.34),"ffd68a",.55,1.1)
	fan(7.02,19.505,-.02,.92,0)
	kit.turn("ot_pot_glaze",kit.p(8.95,19.505,-.06),[[.10,.035],[.10,.05],[.0,.04]],10)
	for i in 3: stick("ot_leaf_hydra",kit.p(8.95,19.58,-.06),kit.p(8.90+i*.05,19.80+.03*(i%2),-.09+.03*i),.012)
	# 위로 들어 받친 덧창이 그대로 차양이 된다
	var a: Vector3 = kit.p(0.,0.,0.)
	for k in 7:
		var u := SHOP_R.position.x-.10+k*.515
		kit.beam("wr_wall",kit.p(u+.25,21.27,-.02),kit.p(u+.25,21.02,-.92),.50,.03)
	for u: float in [6.70,8.42,10.14]: kit.beam("sl_ivory",kit.p(u,21.24,-.03),kit.p(u,20.99,-.92),.05,.05)
	for y: Array in [[21.03,-.85],[21.23,-.10]]: kit.beam("sl_ivory",kit.p(6.62,y[0]-.035,y[1]),kit.p(10.24,y[0]-.035,y[1]),.05,.04)
	for u: float in [6.66,10.18]: stick("cf_iron",kit.p(u,20.35,-.02),kit.p(u,21.00,-.80),.022)
	board("wr_sign",Rect2(7.26,21.40,2.32,.345),-.06)
	kit.box("sl_ivory",7.23,9.61,21.375,21.77,-.055,-.005)
	# 문과 문등
	kit.box("sl_ivory",DOOR_R.position.x-.07,DOOR_R.end.x+.07,DOOR_R.end.y,DOOR_R.end.y+.08,-.05,.06)
	for u: float in [DOOR_R.position.x-.07,DOOR_R.end.x]: kit.box("sl_ivory",u,u+.07,DOOR_R.position.y,DOOR_R.end.y,-.05,.06)
	board("wv_door",DOOR_R,.05)
	brow("wr_roof",5.0,6.42,21.12,.52,.15)
	kit.turn("cf_bulb",kit.p(4.86,20.55,-.14),[[.13,.0],[.12,.06],[.02,.09],[.0,.0]],10)
	stick("cf_iron",kit.p(4.86,20.66,-.14),kit.p(4.86,20.70,.0),.02)
	town.lamp(kit.p(4.86,20.40,-.4),"ffcf9c",.55,2.6)
	# 맡기고 간 것: 상자 위의 선풍기 하나
	var g: float = Lane_.road(kit.p(10.02,0.,-.3).x)+.04
	kit.box("wv_grey",10.32,10.86,g-.1,g+.42,-.42,-.02)
	fan(10.58,g+.42,-.20,1.1,1)

func roof_r() -> void:
	gable("wr_roof",0.,LONG_R,DEEP_R,EAVE_R,23.35,.42,"wr_wall",.3)
	var y := 23.2
	# 손수 세운 안테나: 쪽대에 묶은 살, 빗자루 자루를 이은 장대, 고리 하나
	aerial(3.1,y,2.2,1.7)
	stick("wv_pole",kit.p(8.5,y,2.2),kit.p(8.46,y+3.0,2.2),.055)
	for i in 5:
		var w := .78-.12*i
		stick("cf_iron",kit.p(8.47-w,y+2.86-i*.05,1.75+i*.24),kit.p(8.47+w,y+2.90-i*.05,1.75+i*.24),.018)
	stick("wv_pole",kit.p(8.47,y+2.84,1.70),kit.p(8.47,y+2.68,2.78),.030)
	for s: float in [-1.,1.]: stick("cf_iron",kit.p(8.47,y+2.1,2.2),kit.p(8.47+s*1.5,y-.05,2.2),.012)
	for j in 3: kit.box("cf_red",8.445,8.52,y+.7+j*.6,y+.74+j*.6,2.16,2.24)
	stick("wv_pole",kit.p(12.3,y,2.2),kit.p(12.34,y+2.2,2.2),.045)
	for i in 14:
		var a := TAU*i/14.
		var b := TAU*(i+1)/14.
		stick("cf_brass",kit.p(12.33+cos(a)*.46,y+1.75+sin(a)*.46,2.2),kit.p(12.33+cos(b)*.46,y+1.75+sin(b)*.46,2.2),.022)
	stick("cf_iron",kit.p(8.46,y+2.95,2.2),kit.p(12.34,y+2.18,2.2),.010)
	for k: Array in [[8.55,2.4],[8.62,2.45]]: stick("cf_iron",kit.p(k[0],y+.6,2.15),kit.p(k[0]+.1,EAVE_R-.2,-.45),.012)
