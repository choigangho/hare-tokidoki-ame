extends "res://pixel/QuietHome.gd"
# 가정집 옆의 동네 목욕탕 朝霧湯(QuietLife.gd 가 부른다). 늙은 부부가 한다. 아내는 番台 에 앉고 남편은 아래 마당에서 헐린 집의 나무를 땐다.
# 비탈 위에 집을 얹지 않는다. 평평한 터(COURT)와 그 밑의 옹벽, 문턱, 마루를 먼저 놓고, 길이 가장 평평한 자리(x -77 ~ -68)에서 길 끝을 터에 잇는다.
# 자리는 앞벽의 좌표(u 서쪽으로, d 는 안쪽이 양수라 앞마당과 길은 음수). 탈의실과 탕에는 사람을 두지 않는다.
const EAST := -67.79
const COURT := 15.50
const DOMA := 15.60      # 신을 벗는 바닥
const UP := 15.78        # 마루
const CEIL := 18.05
const EAVE := 18.30
const WIDE := 9.4
const DEPTH := 6.4
const OPEN := Rect2(2.5,DOMA,4.4,2.23)
const LEFT := Rect2(.55,16.62,1.30,1.05)
const RIGHT := Rect2(7.50,16.62,1.30,1.05)
const WOMEN := Rect2(1.75,UP,1.35,1.95)
const MEN := Rect2(6.30,UP,1.35,1.95)

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 1126
	start(life.village,Vector3(EAST,0.,-67.95),PI)
	court()
	shell()
	porch()
	lobby()
	beyond()
	outside()
	neighbor()
	stoke()

func edge(u: float) -> float: return midway.sea(EAST-u)+67.95      # 길 끝의 d
func level(u: float) -> float: return midway.road(EAST-u)

# --- 터: 옹벽 위의 평평한 앞마당. 길과 만나는 데는 한 뼘 너비로 비스듬히 잇는다 ----------------
func court() -> void:
	for i in 9:
		var a := float(i)
		var b := a+1.
		kit.box("hu_conc",a,b-.012,COURT-.35,COURT,edge(b)+.34,.05)
		kit.quad("hu_conc",[kit.p(a,COURT,edge(a)+.36),kit.p(b,COURT,edge(b)+.36),kit.p(b,level(b)+.004,edge(b)-.03),kit.p(a,level(a)+.004,edge(a)-.03)],[Vector2(a,0),Vector2(b,0),Vector2(b,.4),Vector2(a,.4)])
	# 터의 서쪽 끝. 길이 높아지므로 낮은 담으로 막고 그 위를 화단으로 쓴다
	kit.box("mw_cope",9.0,9.22,13.2,16.06,edge(9.)-.02,.05)
	kit.box("hu_conc",9.22,WIDE+.1,12.9,15.95,edge(9.)+.1,.2)
	# 문 앞의 둥근 타일과 물 빠지는 쇠살
	kit.box("ot_granite",2.35,7.05,COURT,COURT+.045,-.82,.02)
	kit.flat("ba_floor",2.42,6.98,-.75,.02,COURT+.047)
	for i in 38: kit.box("cf_iron",2.4+i*.12,2.45+i*.12,COURT+.0,COURT+.008,-.98,-.86)

func shell() -> void:
	kit.punched("ba_teal",0.,WIDE,15.2,16.50,0.,[OPEN],16.50)
	kit.punched("mw_creams",0.,WIDE,16.50,EAVE,0.,[OPEN,LEFT,RIGHT],EAVE)
	kit.box("ot_granite",0.,WIDE,16.47,16.53,-.05,.02)
	for u: float in [.06,WIDE-.06]: kit.box("cf_beam",u-.07,u+.07,16.53,EAVE,-.04,.02)
	kit.box("cf_beam",0.,WIDE,17.86,17.96,-.035,.02)
	for s: float in [1.,-1.]: kit.flank("ba_teal",OPEN.position.x if s>0. else OPEN.end.x,OPEN.position.y,OPEN.end.y,0.,.22,s)
	kit.flat("cf_beam",OPEN.position.x,OPEN.end.x,0.,.22,OPEN.end.y,true)
	kit.box("ot_granite",OPEN.position.x-.05,OPEN.end.x+.05,DOMA-.10,DOMA+.02,-.10,.16)
	for u: float in [OPEN.position.x-.10,OPEN.end.x+.10]:      # 문 양쪽을 감싸는 둥근 타일 기둥
		kit.turn("ba_teal",kit.p(u,0.,-.05),[[17.86,.0],[17.86,.23],[COURT,.23]],16)
		kit.turn("ot_granite",kit.p(u,0.,-.05),[[COURT+.10,.25],[COURT,.25]],16)
	# 하늘색 문은 양쪽으로 밀어 두었다
	for x: float in [2.04,6.42]:
		board("ba_door",Rect2(x,DOMA+.02,.94,2.06),.10)
		board("ba_door",Rect2(x+(.10 if x<4. else -.10),DOMA+.02,.94,2.06),.16)
	kit.box("cf_beam",OPEN.position.x,OPEN.end.x,OPEN.end.y-.12,OPEN.end.y,.06,.2)
	for h: Rect2 in [LEFT,RIGHT]:
		board("ba_frost",h,.13)
		window(h,0.,2,"cf_beam","mw_creams",false)
		town.lamp(kit.p(h.get_center().x,17.0,-.35),"ffc070",.55,1.7)
	for k: Array in [[0.,-1.],[WIDE,1.]]:
		kit.flank("mw_creams",k[0],12.8,EAVE,0.,DEPTH,k[1])
		kit.flank("mw_creams",k[0],12.8,17.6,DEPTH,11.,k[1])
	gable("mw_tileb",.02,WIDE,DEPTH,EAVE,19.72,.50,"mw_creams",.30)
	kit.quad("mw_tile",[kit.p(WIDE+.3,EAVE+.05,DEPTH-.1),kit.p(-.0,EAVE+.05,DEPTH-.1),kit.p(-.0,17.2,11.5),kit.p(WIDE+.3,17.2,11.5)],[Vector2(0,0),Vector2(WIDE,0),Vector2(WIDE,5.2),Vector2(0,5.2)])

# --- 현관 지붕, 간판, 포렴, 등 ----------------------------------------------
func porch() -> void:
	brow("mw_tile",2.0,7.4,18.12,1.02,.26)
	for u: float in [2.12,7.28]:
		kit.box("cf_beam",u-.05,u+.05,COURT+.12,17.82,-1.0,-.90)
		kit.box("ot_granite",u-.10,u+.10,COURT,COURT+.13,-1.05,-.85)
	kit.box("cf_beam",2.0,7.4,17.72,17.82,-1.0,-.90)
	kit.box("cf_beam",3.42,5.98,17.93,18.62,-.99,-.94)
	board("ba_sign",Rect2(3.5,17.98,2.4,.58),-1.0)
	for u: float in [3.7,5.7]:      # 간판을 비추는 갓등
		kit.beam("cf_iron",kit.p(u,18.62,-.96),kit.p(u,18.78,-1.26),.018,.018)
		kit.turn("cf_iron",kit.p(u,18.68,-1.28),[[.10,.02],[.0,.10]],8)
		town.lamp(kit.p(u,18.58,-1.32),"ffd9a0",.9,1.5)
	for i in 3: hang("ba_noren",kit.p(3.07+i*1.42+.68-.05,17.78,-.93),1.0,.05,i*1.3)
	kit.beam("of_plank",kit.p(2.2,17.79,-.93),kit.p(7.2,17.79,-.93),.03,.03)
	for u: float in [3.3,6.1]:
		kit.turn("cf_bulb",kit.p(u,17.70,-.45),[[.13,.0],[.11,.06],[.02,.09],[.0,.0]],10)
		town.lamp(kit.p(u,17.55,-.5),"ffb860",1.35,3.6)
	# 쇠 팔 끝의 둥근 유리등. 멀리서도 여기가 목욕탕인 줄 안다
	kit.beam("cf_iron",kit.p(8.95,17.98,0.),kit.p(8.95,18.02,-.95),.025,.025)
	kit.beam("cf_iron",kit.p(8.95,17.98,-.95),kit.p(8.95,17.80,-.95),.016,.016)
	town.loose("ba_globe",kit.p(8.95,17.25,-.95))
	town.lamp(kit.p(8.75,17.0,-.35),"ffdca8",.6,2.6)

func hang(title: String,o: Vector3,big: float,much: float,late: float) -> void:      # 위를 잡아 매단 천. 바람에 흔들린다
	var s: Vector2 = town.extent(title)*big
	var node := Node3D.new()
	town.stage.add_child(node)
	node.position = o
	for k in 2:
		var part: MeshInstance3D = town.loose(title,Vector3.ZERO,false)
		part.reparent(node,false)
		part.position = Vector3(0,-s.y,-.004+.008*k)
		part.scale = Vector3.ONE*big
		part.rotation.y = PI*(1-k)
	hung.append([node,much,late])

# --- 안: 신을 벗는 바닥, 番台, 우유 냉장고 ------------------------------------------
func lobby() -> void:
	const A := .3
	const B := 9.1
	const BACK := 5.0
	kit.flat("ba_floor",A,B,.0,1.40,DOMA)
	kit.box("cf_beam",A,B,DOMA,UP,1.38,1.46)
	kit.flat("of_plank",A,B,1.44,BACK,UP)
	kit.flat("bk_ceil",A,B,.1,BACK,CEIL,true)
	for k: Array in [[A,1.],[B,-1.]]:
		kit.flank("ba_white",k[0],DOMA,17.0,.1,BACK,k[1])
		kit.flank("sl_ivory",k[0],17.0,CEIL,.1,BACK,k[1])
	kit.punched("ba_white",A,B,DOMA,17.0,BACK,[WOMEN,MEN],17.0)
	kit.punched("sl_ivory",A,B,17.0,CEIL,BACK,[WOMEN,MEN],CEIL)
	kit.box("cf_beam",A,B,16.98,17.05,BACK-.03,BACK)
	for u: float in [A+.05,3.3,6.1,B-.05]: kit.box("cf_beam",u-.05,u+.05,UP,CEIL,BACK-.05,BACK)
	for i in 3: kit.box("cf_beam",A,B,CEIL-.12,CEIL,.9+i*1.5,1.0+i*1.5)
	for i in 7: kit.box("of_step",3.3,6.1,DOMA,DOMA+.035,.62+i*.10,.69+i*.10)      # 발판
	# 신발장 둘
	for u: float in [2.30,7.12]:
		var s: Vector2 = town.extent("ba_shoes")
		board("ba_shoes",Rect2(u-s.x*.5,UP,s.x,s.y),1.60)
		for e: float in [-1.,1.]: kit.flank("cf_beam",u+e*s.x*.5,UP,UP+s.y,1.60,1.95,e)
		kit.box("cf_beam",u-s.x*.5-.03,u+s.x*.5+.03,UP+s.y,UP+s.y+.04,1.57,1.97)
	life.pots(kit.p(2.30,UP+1.66,1.78),.5,2,.7)
	town.loose("rm_umbrellas",kit.p(3.02,DOMA,.62))
	for k: Array in [[3.75,1.12,"r"],[4.05,1.15,"b"],[5.2,1.10,"r"],[5.62,1.18,"b"]]:      # 벗어 둔 슬리퍼
		for e: float in [0.,.12]: kit.box("cf_red" if k[2]=="r" else "tk_blue",k[0]+e,k[0]+e+.085,DOMA+.036,DOMA+.075,k[1]-.02,k[1]+.20)
	# 番台
	var w := 1.625
	board("ba_desk",Rect2(3.89,UP,w,1.09),3.20)
	for e: Array in [[3.89,-1.],[3.89+w,1.]]: kit.flank("cf_beam",e[0],UP,UP+1.09,3.20,3.85,e[1])
	kit.box("of_plank",3.84,3.94+w,UP+1.09,UP+1.13,3.15,3.62)
	board("ba_goods",Rect2(4.42,UP+1.13,1.08,.25),3.34)
	board("ba_goods",Rect2(3.90,UP+1.13,.42,.10),3.24)
	kit.box("of_plank",3.95,5.45,UP,UP+.34,3.6,4.6)      # 番台 는 한 단 높다
	stay_("ba_host_tend",kit.p(4.62,UP+.34,4.0),PI)
	# 뒷벽: 시계, 심득, 거울, 달력
	kit.box("cf_beam",3.9,5.5,17.15,17.18,BACK-.22,BACK)
	for i in 9: board("ba_tub",Rect2(3.95+(i%4)*.38+(.19 if i>3 else 0.),17.18+(i/4)*.17,.375,.17),BACK-.12)
	board("ba_clock",Rect2(4.42,17.52,.50,.50),BACK-.04)
	board("ba_rules",Rect2(3.42,16.15,.58,.74),BACK-.02)
	board("ba_mirror",Rect2(4.9,16.12,1.15,.75),BACK-.02)
	board("ba_bill0",Rect2(8.0,16.95,.42,.59),BACK-.02)
	board("ba_bill1",Rect2(8.5,16.90,.42,.59),BACK-.02)
	for k: Array in [["ba_women",WOMEN],["ba_men",MEN]]:
		var h: Rect2 = k[1]
		kit.casing("cf_beam",h,BACK,Vector2i.ONE,.07,.14)
		hang(k[0],kit.p(h.get_center().x,h.end.y-.10,BACK-.08),1.12,.03,h.position.x)
	# 우유 냉장고
	var m: Vector2 = town.extent("ba_milk")
	board("ba_milk",Rect2(5.72,UP,m.x*.0+.62,1.42),4.35)
	for e: Array in [[5.72,-1.],[6.34,1.]]: kit.flank("cf_white",e[0],UP,UP+1.42,4.35,4.9,e[1])
	kit.flat("cf_white",5.72,6.34,4.35,4.9,UP+1.42)
	town.lamp(kit.p(6.03,UP+.9,4.05),"d8f0ff",.5,1.6)
	board("ba_tv",Rect2(5.70,UP+1.44,.62,.52),4.45)
	town.loose("ba_scale",kit.p(3.52,UP,4.55))
	# 마루의 긴 의자
	kit.box("of_plank",7.0,8.8,UP+.38,UP+.43,3.5,3.95)
	for u: float in [7.15,8.65]: kit.box("cf_beam",u-.04,u+.04,UP,UP+.38,3.55,3.9)
	stay_("ba_gulp_milk",kit.p(6.15,UP,2.75),PI-.35)
	for k: Array in [[2.4,2.6],[4.7,2.35],[7.0,2.6]]: pendant(k[0],17.45,k[1],CEIL,"ffb45c",1.05,4.2)

func stay_(clip: String,o: Vector3,way: float) -> void: life.later.append([clip,o,way])

# --- 커튼 너머: 사람 없는 탈의실과 탕. 문은 열려 김이 샌다 --------------------------------
func beyond() -> void:
	for k: Array in [[.3,4.6,1.7],[4.8,9.1,6.3]]:
		var a: float = k[0]
		var b: float = k[1]
		var g := Rect2(k[2]-.05,UP,1.45,2.0)
		kit.flat("of_plank",a,b,5.1,7.8,UP)
		kit.flat("bk_ceil",a,b,5.1,7.8,17.98,true)
		for e: Array in [[a,1.],[b,-1.]]:
			kit.flank("ba_white",e[0],UP,17.98,5.1,7.8,e[1])
			kit.flank("ba_white",e[0],UP-.1,17.98,7.8,10.8,e[1])
		kit.punched("sl_ivory",a,b,UP,17.98,7.8,[g],17.98)
		kit.casing("cf_beam",g,7.8,Vector2i.ONE,.07,.12)
		var side := -1. if a<1. else 1.
		var s: Vector2 = town.extent("ba_lockers")
		var x := g.end.x+.1 if a<1. else g.position.x-.1-1.4
		board("ba_lockers",Rect2(x,UP,1.4,1.4*s.y/s.x),7.5)
		for j in 4: town.loose("ba_basket",kit.p(k[2]+.35+(j%2)*.55,UP+(j/2)*.2,6.9))
		town.lamp(kit.p((a+b)*.5,17.6,6.3),"ffc070",1.2,3.6)
		# 탕: 타일 바닥, 물이 넘치는 둥근 턱, 섬 그림
		kit.flat("ba_floor",a,b,7.8,10.8,UP-.06)
		kit.box("ba_teal",maxf(a,g.position.x-1.),minf(b,g.end.x+1.),UP-.06,UP+.42,9.1,9.25)
		kit.box("ba_white",a,b,UP-.06,17.9,10.76,10.9)
		kit.quad("sl_ivory",[kit.p(a,17.86,7.8),kit.p(b,17.86,7.8),kit.p(b,17.28,10.8),kit.p(a,17.28,10.8)],[Vector2(0,0),Vector2(b-a,0),Vector2(b-a,3),Vector2(0,3)])
		for e: Array in [[a,g.position.x-1.],[g.end.x+1.,b]]:
			if e[1]>e[0]: kit.box("ba_teal",e[0],e[1],UP-.06,UP+.42,9.1,10.8)
		kit.flat("kg_water0",maxf(a,g.position.x-1.),minf(b,g.end.x+1.),9.25,10.8,UP+.36)
		board("ba_mural",Rect2(clampf(g.get_center().x-1.3,a,b-2.6),UP+.42,2.6,1.41),10.74)
		for j in 5: town.loose("ba_tub",kit.p(g.position.x+.25+(j%3)*.4,UP-.05+(j/3)*.15,8.6))
		town.lamp(kit.p(g.get_center().x,17.6,9.2),"c8f0ea",1.5,3.6)

# --- 앞마당: 평상, 화분, 자전거, 알림판 ---------------------------------------------
func outside() -> void:
	kit.box("of_plank",7.62,8.92,COURT+.40,COURT+.45,-.72,-.18)      # 평상
	for u: float in [7.74,8.80]:
		for d: float in [-.66,-.24]: kit.box("cf_beam",u-.03,u+.03,COURT,COURT+.40,d-.03,d+.03)
	kit.box("pz_ivory",8.15,8.32,COURT+.45,COURT+.47,-.42,-.27)
	stay_("ba_fan_sit",kit.p(7.95,COURT,-.60),PI-.10)
	stay_("ba_boy_swing",kit.p(8.58,COURT,-.60),PI+.12)

	# 화분. 오래 모은 것이라 크기가 제각각이다
	life.pots(kit.p(1.05,COURT,-.30),1.5,5,1.)
	life.pots(kit.p(1.15,COURT+.0,-.62),1.1,4,.8)
	kit.box("of_plank",.35,1.95,COURT+.42,COURT+.46,-.24,-.02)
	for u: float in [.45,1.85]: kit.box("ot_granite",u-.07,u+.07,COURT,COURT+.42,-.22,-.04)
	life.pots(kit.p(1.15,COURT+.46,-.14),1.3,5,.75)
	hydra(kit.p(.55,COURT+.18,-.95),.34,.52,"ot_fl_blue",6)
	pot(.55,COURT,-.95,.17,2,"ot_fl_blue",0)
	life.pots(kit.p(9.1,16.06,-.75),.2,1,.9)
	life.pots(kit.p(9.12,16.06,-1.25),.2,1,.7)
	life.bike("bike_b",kit.p(1.55,COURT,-1.30),.06)
	# 문 옆에 세운 알림판
	for e: float in [-1.,1.]: kit.beam("cf_beam",kit.p(7.0+e*.19,COURT,-1.22),kit.p(7.0+e*.19,COURT+.95,-1.10),.03,.03)
	kit.quad("ba_hours",[kit.p(6.79,COURT+.94,-1.125),kit.p(7.21,COURT+.94,-1.125),kit.p(7.21,COURT+.34,-1.205),kit.p(6.79,COURT+.34,-1.205)],[Vector2(0,0),Vector2(.53,0),Vector2(.53,.75),Vector2(0,.75)])

# --- 터 동쪽의 주인집: 전의 잿빛 덩어리에 벽과 창을 입힌다 ------------------------------
func neighbor() -> void:
	kit.flank("mw_creams",-.0,16.5,18.15,-1.36,.2,1.)
	kit.flank("ba_teal",-.0,15.2,16.5,-1.36,.2,1.)
	kit.box("ot_granite",-.02,.03,16.47,16.53,-1.36,0.)
	for i in 3:
		var q := turned(.02,true)
		town.face("ba_bill%d"%i,q.p(-1.12+i*.36,17.35-.05*(i%2),0.),q.right,Vector3.DOWN,Vector2(.30,.42),Vector2.ZERO,null,Vector2i.ONE,true)
	var was_kit := kit
	start(life.village,Vector3(-57.97,0.,-65.56),atan2(.3524,-.9359))
	const LONG := 10.50
	var holes := [Rect2(1.4,16.6,1.5,1.05),Rect2(4.3,16.6,1.5,1.05),Rect2(7.6,16.6,1.5,1.05)]
	kit.punched("mw_creams",0.,LONG,16.2,18.15,-.02,holes,18.15)
	kit.slab("hu_conc",[Vector2(0,16.2),Vector2(LONG,16.2),Vector2(LONG,12.),Vector2(0,12.)],-.04,16.2)
	for i in 3:
		window(holes[i],-.02,2,"of_alu","mw_creams",false)
		board("of_lace" if i else "bw_kitchen",holes[i],.15)
		brow("hu_seam",holes[i].position.x-.15,holes[i].end.x+.15,17.92,.42,.14)
	town.lamp(kit.p(8.35,17.0,-.5),"ffc070",.7,2.)
	cooler(6.6,15.75)
	kit.box("mw_tile",-.05,LONG+.05,18.12,18.26,-.24,.1)
	kit.pipe("sl_grey",3.6,-.08,15.4,18.1,.04)
	kit = was_kit

# --- 불 때는 마당: 길의 샛문에서 내려가는 계단, 헐린 집의 나무 더미, 함석 차양 밑의 아궁이 -----------------
# 여기서는 u 가 서쪽(x = -u), d 가 바다 쪽(z = d). 길에서 내려다보면 계단 끝에 불빛이 보인다.
const LOW := 14.30
const WEST := 88.35
const NEAR := 86.02
func stoke() -> void:
	var was_kit := kit
	start(life.village,Vector3.ZERO,PI)
	var top: float = midway.road(-87.)
	var z0: float = midway.sea(-87.)-.03
	const STEPS := 17
	var rise := (top-LOW)/STEPS
	const RUN := .245
	for i in STEPS:      # 디딤면은 시멘트, 가장자리는 닳은 돌
		var y := top-rise*(i+1)
		var z := z0+.22+i*RUN
		kit.box("hu_conc",86.45,87.55,y-.5,y,z,z+RUN+.02)
		kit.box("mw_cope",86.45,87.55,y-.055,y+.003,z+RUN-.055,z+RUN+.022)
	kit.box("hu_conc",86.45,87.55,top-.4,top-.004,z0-.02,z0+.23)
	var foot := z0+.22+STEPS*RUN
	for k: Array in [[NEAR,86.45],[87.55,WEST]]:      # 계단 양옆의 화단. 계단을 따라 낮아진다
		for i in 6:
			var a := lerpf(z0,foot,i/6.)
			var b := lerpf(z0,foot,(i+1)/6.)
			var y := lerpf(top,LOW,i/6.)+.12
			kit.box("hu_conc",k[0],k[1],12.8,y,a,b)
			if i<5 and (k[0]==NEAR or i in [0,4]): life.pots(kit.p((k[0]+k[1])*.5,y,(a+b)*.5),.2,1,.8+dice.randf()*.35)
	for i in 5:      # 손잡이
		var z := z0+.3+i*(foot-z0-.5)/4.
		var y := lerpf(top,LOW,(z-z0)/(foot-z0))
		kit.beam("cf_iron",kit.p(87.50,y-.1,z),kit.p(87.50,y+.88,z),.022,.022)
	kit.beam("cf_iron",kit.p(87.50,top+.80,z0+.3),kit.p(87.50,LOW+.98,foot-.2),.02,.02)
	kit.flat("hu_conc",NEAR,WEST,foot-.02,-61.5,LOW)
	for i in 6: kit.box("hu_conc",NEAR,WEST,LOW-.3,LOW+.205*(i+1),-61.7+i*.24,-60.35)
	kit.flank("hu_conc",WEST,LOW-.2,17.3,foot-.2,-60.3,-1.)      # 서쪽 옹벽
	kit.box("mw_cope",WEST-.06,WEST+.14,17.28,17.36,foot-.2,-60.3)
	# 목욕탕 박공벽: 밑은 그을렸다
	kit.flank("hu_conc",NEAR,LOW,LOW+.95,-68.9,-60.6,1.)
	# 아궁이. 벽에서 조금 나와 있고 굴뚝으로 이어지는 관이 위로 올라간다
	var m: Vector2 = town.extent("ba_boiler")
	const FIRE := -64.75
	kit.box("cf_iron",NEAR,NEAR+.30,LOW,LOW+m.y,FIRE-m.x*.5,FIRE+m.x*.5)
	town.face("ba_boiler",Vector3(-NEAR-.312,LOW+m.y,FIRE-m.x*.5),Vector3.BACK,Vector3.DOWN,m,Vector2.ZERO,null,Vector2i.ONE,true)
	kit.box("hu_brick",NEAR,NEAR+.42,LOW,LOW+.16,FIRE-m.x*.5-.12,FIRE+m.x*.5+.12)
	kit.pipe("cf_iron",NEAR+.14,FIRE,LOW+m.y,18.2,.085)
	town.lamp(Vector3(-NEAR-.75,LOW+.55,FIRE),"ff7a28",2.6,3.4)
	town.lamp(Vector3(-NEAR-1.3,LOW+1.95,FIRE-1.),"ffc070",1.1,3.2)
	# 함석 차양과 기둥, 그 밑의 알전구
	kit.quad("hu_seam",[kit.p(NEAR,LOW+2.55,-66.3),kit.p(NEAR,LOW+2.55,-62.6),kit.p(NEAR+1.75,LOW+2.12,-62.6),kit.p(NEAR+1.75,LOW+2.12,-66.3)],[Vector2(0,0),Vector2(3.7,0),Vector2(3.7,1.8),Vector2(0,1.8)])
	kit.quad("hu_seam",[kit.p(NEAR,LOW+2.53,-62.6),kit.p(NEAR,LOW+2.53,-66.3),kit.p(NEAR+1.75,LOW+2.10,-66.3),kit.p(NEAR+1.75,LOW+2.10,-62.6)],[Vector2(0,0),Vector2(3.7,0),Vector2(3.7,1.8),Vector2(0,1.8)])
	for z: float in [-66.2,-62.7]: kit.box("cf_beam",NEAR+1.66,NEAR+1.74,LOW,LOW+2.12,z-.04,z+.04)
	kit.turn("cf_bulb",Vector3(-NEAR-1.3,0.,FIRE-1.),[[LOW+2.03,.0],[LOW+2.02,.022],[LOW+1.99,.036],[LOW+1.955,.040],[LOW+1.925,.030],[LOW+1.91,.0]],14)
	kit.turn("cf_iron",Vector3(-NEAR-1.3,0.,FIRE-1.),[[LOW+2.09,.0],[LOW+2.09,.024],[LOW+2.02,.026]],10)
	kit.beam("cf_iron",Vector3(-NEAR-1.3,LOW+2.08,FIRE-1.),Vector3(-NEAR-1.3,LOW+2.24,FIRE-1.),.01,.01)
	# 나무: 서쪽 담에 길게 쌓은 것과 아궁이 옆의 것
	var l: Vector2 = town.extent("ba_logs")
	for i in 3:
		var a := -65.6+i*1.1
		var high := l.y*(1. if i<2 else .7)
		kit.box("of_plank",WEST-.55,WEST-.02,LOW,LOW+high,a,a+l.x)
		town.face("ba_logs",Vector3(-WEST+.56,LOW+high,a+l.x),Vector3.FORWARD,Vector3.DOWN,Vector2(l.x,high),Vector2.ZERO,null,Vector2i.ONE,true)
		town.face("ba_logs",Vector3(-WEST+.55,LOW+high,a-.004),Vector3.LEFT,Vector3.DOWN,Vector2(.53,high),Vector2.ZERO,null,Vector2i.ONE,true)
	town.face("ba_logs",Vector3(-WEST+.02,LOW+l.y*.7,-65.6+2.2+l.x+.006),Vector3.RIGHT,Vector3.DOWN,Vector2(.53,l.y*.7),Vector2.ZERO,null,Vector2i.ONE,true)
	for i in 5: kit.beam("of_plank",kit.p(NEAR+.25+i*.09,LOW,-66.55-i*.02),kit.p(NEAR+.06+i*.05,LOW+1.5+i*.11,-66.75),.07,.05)      # 헐린 집의 기둥과 널
	kit.turn("tk_blue",kit.p(NEAR+.55,0.,-63.4),[[LOW+.30,.0],[LOW+.02,.12],[LOW+.02,.14],[LOW+.31,.17],[LOW+.31,.175],[LOW,.13]],12)
	town.loose("cat4",kit.p(NEAR+1.45,LOW,-63.5))
	stay_("ba_stoker_feed",Vector3(-NEAR-1.05,LOW,FIRE+.05),PI*.5)
	kit = was_kit
