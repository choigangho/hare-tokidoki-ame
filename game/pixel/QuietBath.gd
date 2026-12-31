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
const BATH := 7.8        # 탕이 시작하는 d. 여기서부터 지붕이 한 층 높다
const END := 11.0
const TALL := 18.75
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
	front_()
	hall_()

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
	for k: Array in [[0.,OPEN.position.x],[OPEN.end.x,WIDE]]: kit.box("ot_granite",k[0],k[1],16.47,16.53,-.05,.02)      # 문 앞은 비운다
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
		kit.flank("mw_creams",k[0],12.8,18.06,DEPTH,BATH,k[1])
		kit.flank("mw_creams",k[0],12.8,TALL,BATH,END,k[1])
	gable("mw_tileb",.02,WIDE,DEPTH,EAVE,19.72,.50,"mw_creams",.30)
	kit.quad("mw_tile",[kit.p(WIDE+.3,EAVE+.05,DEPTH-.1),kit.p(-.0,EAVE+.05,DEPTH-.1),kit.p(-.0,18.02,BATH+.1),kit.p(WIDE+.3,18.02,BATH+.1)],[Vector2(0,0),Vector2(WIDE,0),Vector2(WIDE,1.5),Vector2(0,1.5)])
	tower()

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
		kit.flank("ba_plaster",k[0],17.0,CEIL,.1,BACK,k[1])
	kit.punched("ba_white",A,B,DOMA,17.0,BACK,[WOMEN,MEN],17.0)
	kit.punched("ba_plaster",A,B,17.0,CEIL,BACK,[WOMEN,MEN],CEIL)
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
		kit.box("of_plank",u-s.x*.5,u+s.x*.5,UP,UP+s.y,1.925,1.945)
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

# --- 자주 쓰는 연장 --------------------------------------------------------------
func pic(title: String,u: float,y: float,d: float,big := 1.) -> void:      # 앞을 보는 그림. (u, y) 는 밑변의 가운데
	var s: Vector2 = town.extent(title)*big
	town.face(title,kit.p(u-s.x*.5,y+s.y,d),kit.right,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
func side(title: String,u: float,f: float,d: float,y: float,big := 1.) -> void:      # 옆벽에 붙은 그림. f 는 벽이 보는 쪽
	var s: Vector2 = town.extent(title)*big
	town.face(title,kit.p(u+.006*f,y+s.y,d-f*s.x*.5),kit.deep*f,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
func from(title: String,u: float,f: float,a: float,b: float,y0: float,y1: float,d0: float,d1: float) -> void:      # 옆벽에서 a~b 만큼 떨어진 상자
	kit.box(title,minf(u+f*a,u+f*b),maxf(u+f*a,u+f*b),y0,y1,d0,d1)
func tub(title: String,o: Vector3,r: float,high: float,flare := .8,long := 1.) -> void:      # 대야, 바구니. long 은 벽 방향으로 늘인 정도
	var n := 12
	for i in n:
		var a: Vector3 = kit.right*cos(TAU*i/n)*long+kit.deep*sin(TAU*i/n)
		var b: Vector3 = kit.right*cos(TAU*(i+1)/n)*long+kit.deep*sin(TAU*(i+1)/n)
		var up := Vector3.UP*high
		var w := r*.52
		kit.quad(title,[o+a*r+up,o+b*r+up,o+b*r*flare,o+a*r*flare],[Vector2(i*w,0),Vector2(i*w+w,0),Vector2(i*w+w,high),Vector2(i*w,high)])
		kit._tri(title,[o+Vector3.UP*.012,o+a*r*flare+Vector3.UP*.012,o+b*r*flare+Vector3.UP*.012],[Vector2(.1,.1),Vector2(.2,.1),Vector2(.2,.2)],Vector3.UP)
func wheel(title: String,o: Vector3,x: Vector3,y: Vector3,r: float,w := .014,spokes := 3) -> void:      # 손잡이나 바퀴
	for i in 14: stick(title,o+(x*cos(TAU*i/14.)+y*sin(TAU*i/14.))*r,o+(x*cos(TAU*(i+1)/14.)+y*sin(TAU*(i+1)/14.))*r,w)
	for i in spokes: stick(title,o+(x*cos(PI*i/spokes)+y*sin(PI*i/spokes))*r,o-(x*cos(PI*i/spokes)+y*sin(PI*i/spokes))*r,w*.8)
func film_(title: String,h: Rect2,d: float) -> void:      # 벽 위에 얇게 덮는 때. 그림의 어느 데를 쓸지는 자리가 정한다
	town.face(title,kit.p(h.position.x,h.end.y,d),kit.right,Vector3.DOWN,h.size,Vector2(h.position.x,0.))
func folded_(u: float,y: float,d: float,n: int,w := .20) -> void:      # 개어 쌓은 수건
	for i in n: kit.box("ba_cloth",u-w*.5+dice.randf()*.012,u+w*.5+dice.randf()*.012,y+i*.036,y+i*.036+.033,d-.11,d+.11)

# --- 커튼 너머: 사람 없는 탈의실과 탕. 문은 열려 김이 샌다 --------------------------------
# t 는 바깥벽에서 두 방을 가르는 벽 쪽으로 잰 거리. 남탕과 여탕은 서로 거울처럼 놓인다.
const ROOM := 4.3
func beyond() -> void:
	for men in 2:
		var out := 9.1 if men else .3      # 바깥벽
		var f := -1. if men else 1.        # 바깥벽이 보는 쪽
		dressing(out,f,men)
		bathing(out,f,men)
	kit.box("ba_white",4.6,4.8,UP-.1,17.72,BATH,10.9)      # 두 탕을 가르는 벽. 위는 트여 말소리가 넘어간다
	kit.box("ot_granite",4.56,4.84,17.72,17.77,BATH,10.9)

func dressing(out: float,f: float,men: int) -> void:
	var inn := out+f*ROOM
	var a := minf(out,inn)
	var b := maxf(out,inn)
	var g := Rect2(minf(out+f*1.38,out+f*2.83),UP,1.45,2.0)
	kit.flat("ba_rush",a,b,5.1,BATH,UP)
	kit.flat("bk_ceil",a,b,5.1,BATH,17.98,true)
	for i in 5: kit.box("cf_beam",a,b,17.93,17.98,5.35+i*.55,5.40+i*.55)
	for i in 7: kit.box("cf_beam",a+.3+i*.62,a+.34+i*.62,17.95,17.98,5.1,BATH)
	for e: Array in [[a,1.],[b,-1.]]:
		kit.flank("of_plank",e[0],UP,UP+.92,5.1,BATH,e[1])
		kit.flank("ba_plaster",e[0],UP+.92,17.98,5.1,BATH,e[1])
		from("cf_beam",e[0],e[1],0.,.03,UP+.90,UP+.95,5.1,BATH)
	kit.punched("ba_plaster",a,b,UP,17.98,BATH,[g],17.98)
	kit.casing("cf_beam",g,BATH,Vector2i.ONE,.07,.12)
	kit.casing("cf_beam",Rect2(g.position.x+(.02 if men else .68),UP+.03,.75,1.90),BATH-.09,Vector2i(1,1),.05,.035)      # 밀어 둔 유리문. 위는 젖빛, 아래는 널
	var leaf := g.position.x+(.07 if men else .73)
	board("ba_frost",Rect2(leaf,UP+.80,.65,1.08),BATH-.085)
	kit.box("of_plank",leaf,leaf+.65,UP+.08,UP+.80,BATH-.10,BATH-.07)
	# 옷 바구니를 얹는 등나무 선반. 바깥벽을 따라 석 단
	for y: float in [.14,.60,1.06]: from("of_plank",out,f,.0,.44,UP+y,UP+y+.03,5.55,7.15)
	for d: float in [5.55,6.35,7.12]: from("cf_beam",out,f,.0,.44,UP,UP+1.09,d,d+.03)
	for j in 3:
		for i in 4:
			if dice.randf()<.12: continue
			var o: Vector3 = kit.p(out+f*(.22+dice.randf()*.02),UP+.17+j*.46,5.76+i*.39)
			tub("ba_wick",o,.175,.20,.86,1.08)
			if dice.randf()<.45: folded_((o-kit.zero).dot(kit.right),o.y+.06,(o-kit.zero).dot(kit.deep),2+dice.randi()%3,.19)
	for i in 3: tub("ba_wick",kit.p(out+f*.22,UP+1.10+i*.055,5.80),.175,.20,.86,1.08)
	folded_(out+f*.22,UP+1.09,6.30,6,.24)
	folded_(out+f*.22,UP+1.09,6.60,4,.24)
	life.pots(kit.p(out+f*.22,UP+1.09,6.95),.1,1,.62)
	# 안쪽 벽의 세면대와 거울
	var s0 := minf(out+f*.08,out+f*1.26)
	kit.box("of_plank",s0,s0+1.18,UP,UP+.70,7.40,7.72)
	for i in 3: kit.box("cf_beam",s0+i*.39,s0+.02+i*.39,UP+.05,UP+.66,7.385,7.40)
	kit.box("ba_white",s0-.02,s0+1.20,UP+.70,UP+.78,7.34,7.74)
	for i in 2:
		var u := s0+.32+i*.54
		kit.turn("ot_granite",kit.p(u,UP+.785,7.52),[[.012,.0],[.012,.13],[.022,.15],[.0,.16]],14)
		stick("cf_brass",kit.p(u,UP+.80,7.70),kit.p(u,UP+.98,7.70),.022)
		stick("cf_brass",kit.p(u,UP+.98,7.71),kit.p(u,UP+.94,7.58),.020)
		stick("cf_red" if i else "tk_blue",kit.p(u-.03,UP+1.01,7.70),kit.p(u+.03,UP+1.01,7.70),.022)
		pic("ba_glass",u,UP+1.04,BATH-.02,1.34)
	kit.turn("cf_white",kit.p(s0+.60,UP+.78,7.66),[[.09,.036],[.0,.030]],8)
	for i in 3: stick(["cf_red","tk_blue","ba_yellow"][i],kit.p(s0+.60,UP+.80,7.66),kit.p(s0+.585+i*.018,UP+.96,7.64+i*.02),.010)
	tub("ba_yellow",kit.p(s0+1.07,UP+.78,7.55),.075,.05)
	pic("ba_note1",s0+.59,UP+1.76,BATH-.015)
	# 열쇠 달린 옷장. 앞판만이 아니라 두께와 받침이 있다
	var s: Vector2 = town.extent("ba_lockers")
	var x := minf(out+f*2.98,out+f*4.26)
	kit.box("cf_beam",x,x+1.28,UP,UP+.20,7.44,7.74)
	board("ba_lockers",Rect2(x,UP+.20,1.28,1.24),7.42)
	kit.box("of_plank",x-.02,x+1.30,UP+1.44,UP+1.48,7.40,7.76)
	for e: float in [x,x+1.28]: kit.flank("cf_beam",e,UP+.2,UP+1.44,7.42,7.76,-1. if e==x else 1.)
	for i in 9: stick(["cf_red","tk_blue"][i%2],kit.p(x+.05+(i*3%8)*.16,UP+.40+(i*2%5)*.23,7.405),kit.p(x+.05+(i*3%8)*.16,UP+.34+(i*2%5)*.23,7.40),.012)
	tub("ba_wick",kit.p(x+.28,UP+1.48,7.58),.15,.14,.86,1.1)
	kit.turn("ot_tin",kit.p(x+.72,UP+1.48,7.58),[[.13,.02],[.10,.10],[.0,.12]],10)
	pic("ba_note0",x+.95,UP+1.66,BATH-.015)
	pic("ba_cal",x+.38,UP+1.70-.12,BATH-.016,.62)
	# 가운데 벽의 큰 거울 앞: 체중계와 의자
	side("ba_big",inn,-f,6.62,UP+.62)
	town.loose("ba_scale",kit.p(inn-f*.36,UP,6.72))
	kit.box("cf_iron",minf(inn-f*.10,inn-f*.60),maxf(inn-f*.10,inn-f*.60),UP,UP+.05,6.50,6.94)
	chair(inn,-f,5.62,men)
	side("ba_note2",inn,-f,5.30,UP+1.22)
	side("ba_note3",out,f,7.42,UP+1.36)
	for k: Array in [[5.62,1.52],[6.70,1.52]]:      # 바깥벽 높은 데의 젖빛 창
		side("ba_high",out,f,k[0]+.1,UP+k[1],.62)
	side("ba_fan",inn,-f,7.30,UP+1.50,.95)
	from("cf_iron",inn,-f,.0,.10,UP+1.70,UP+1.74,7.28,7.32)
	kit.flat("ba_mat",g.get_center().x-.45,g.get_center().x+.45,7.18,7.66,UP+.014)
	for i in 2: hang("ba_towel",kit.p(out+f*(.16+i*.0),UP+1.98-.02*i,7.30-i*.42),.62,.02,i*2.+men)
	town.lamp(kit.p((a+b)*.5,17.6,6.3),"ffc070",1.2,3.6)
	pendant(out+f*2.15,17.52,6.35,17.95,"ffc884",.55,2.6)

# 여탕에는 머리 말리는 의자, 남탕에는 동전 넣는 안마 의자
func chair(u: float,f: float,d: float,men: int) -> void:
	for e: float in [-1.,1.]:
		from("cf_beam",u,f,.12,.66,UP,UP+.08,d+e*.24-.03,d+e*.24+.03)
		from("ba_vinyl",u,f,.14,.64,UP+.44,UP+.54,d+e*.27-.045,d+e*.27+.045)
		stick("cf_iron",kit.p(u+f*.58,UP+.06,d+e*.26),kit.p(u+f*.58,UP+.46,d+e*.26),.03)
	from("ba_vinyl",u,f,.14,.66,UP+.26,UP+.40,d-.22,d+.22)
	kit.beam("ba_vinyl",kit.p(u+f*.20,UP+.36,d),kit.p(u+f*.10,UP+1.12,d),.13,.44)
	if men:
		kit.beam("ba_vinyl",kit.p(u+f*.12,UP+1.02,d),kit.p(u+f*.10,UP+1.22,d),.17,.30)
		from("cf_iron",u,f,.44,.56,UP+.54,UP+.72,d+.24,d+.33)
		from("cf_red",u,f,.45,.55,UP+.62,UP+.68,d+.225,d+.24)
		for e: float in [-.11,.11]: stick("cf_beam",kit.p(u+f*.22,UP+.60,d+e),kit.p(u+f*.18,UP+.92,d+e),.06)
	else:      # 머리 위로 내려오는 둥근 덮개
		stick("of_alu",kit.p(u+f*.06,UP,d),kit.p(u+f*.06,UP+1.52,d),.035)
		stick("of_alu",kit.p(u+f*.06,UP+1.50,d),kit.p(u+f*.30,UP+1.50,d),.03)
		kit.turn("cf_white",kit.p(u+f*.32,UP+1.16,d),[[.34,.0],[.33,.08],[.27,.16],[.16,.20],[.0,.205]],14)
		kit.turn("ba_mosaic",kit.p(u+f*.32,UP+1.16,d),[[.05,.208],[.02,.208]],14)

func bathing(out: float,f: float,men: int) -> void:
	var inn := out+f*ROOM
	var a := minf(out,inn)
	var b := maxf(out,inn)
	var g := Rect2(minf(out+f*1.38,out+f*2.83),UP,1.45,2.0)
	const LO := UP-.06
	kit.flat("ba_floor",a,b,BATH,10.8,LO)
	kit.punched("ba_white",a,b,LO,17.72,BATH+.07,[g],17.72)
	kit.slab("ba_plaster",[Vector2(a,TALL),Vector2(b,TALL),Vector2(b,17.72),Vector2(a,17.72)],BATH+.07,TALL)
	kit.flank("ba_white",out,LO,17.72,BATH,10.8,f)
	kit.flank("ba_plaster",out,17.72,TALL,BATH,10.8,f)
	from("ba_mosaic",out,f,0.,.014,17.66,17.73,BATH,10.8)
	for i in 2: side("ba_high",out,f,8.75+i*1.25,17.90,.72)
	# 안쪽 벽: 벽화, 그 밑의 동네 가게 광고판
	kit.slab("ba_plaster",[Vector2(a-.2,19.1),Vector2(b+.2,19.1),Vector2(b+.2,LO),Vector2(a-.2,LO)],10.80,19.1)
	board("ba_white",Rect2(a,LO,ROOM,.75),10.785)
	pic("ba_mural_b" if men else "ba_mural_a",(a+b)*.5,16.70,10.78)
	pic("ba_ads",(a+b)*.5,16.44,10.775)
	kit.box("ba_mosaic",a,b,18.325,18.38,10.74,10.8)
	kit.box("cf_beam",a,b,16.41,16.445,10.75,10.8)
	# 천장: 널을 댄 비스듬한 천장이 가운데의 김 빼는 창으로 모인다
	for q: Array in [[BATH,TALL-.10,8.75,19.02],[8.75+1.1,19.02,10.82,TALL-.10]]:
		kit.quad("ba_boards",[kit.p(b,q[1],q[0]),kit.p(a-.2*men,q[1],q[0]),kit.p(a-.2*men,q[3],q[2]),kit.p(b,q[3],q[2])],[Vector2(b,0),Vector2(a,0),Vector2(a,1.1),Vector2(b,1.1)])
		for i in 6: kit.beam("ba_plaster",kit.p(a+.05+i*.84,q[1]-.02,q[0]),kit.p(a+.05+i*.84,q[3]-.02,q[2]),.05,.06)
	for d: float in [8.75,9.85]:
		for i in 3: pic("ba_high",a+.72+i*1.44,19.02,d,.96)
		kit.box("cf_beam",a,b,18.98,19.03,d-.03,d+.03)
	kit.flat("ba_boards",a-.2*men,b,8.75,9.85,19.5,true)
	# 씻는 자리: 양쪽 벽을 따라 턱, 낮은 거울, 뜨거운 물과 찬물 꼭지, 샤워
	for k: Array in [[out,f],[inn,-f]]:
		var u: float = k[0]
		var e: float = k[1]
		from("ba_mosaic",u,e,0.,.20,LO,LO+.40,8.10,10.62)
		from("ot_granite",u,e,0.,.22,LO+.40,LO+.425,8.08,10.64)
		for i in 3:
			var d := 8.46+i*.84
			side("ba_glass",u,e,d,LO+.62,1.12)
			from("ot_granite",u,e,0.,.06,LO+.585,LO+.61,d-.26,d+.26)
			for w: Array in [[-.09,"cf_red"],[.09,"tk_blue"]]:      # 눌러 쓰는 꼭지 둘
				stick("cf_brass",kit.p(u+e*.19,LO+.27,d+w[0]),kit.p(u+e*.29,LO+.27,d+w[0]),.032)
				stick("cf_brass",kit.p(u+e*.275,LO+.27,d+w[0]),kit.p(u+e*.285,LO+.19,d+w[0]),.026)
				stick(w[1],kit.p(u+e*.25,LO+.28,d+w[0]),kit.p(u+e*.25,LO+.335,d+w[0]),.036)
			stick("of_alu",kit.p(u+e*.02,LO+.44,d+.30),kit.p(u+e*.02,LO+1.52,d+.30),.018)
			stick("of_alu",kit.p(u+e*.02,LO+1.52,d+.30),kit.p(u+e*.17,LO+1.56,d+.24),.018)
			kit.turn("of_alu",kit.p(u+e*.18,LO+1.49,d+.235),[[.06,.012],[.02,.045],[.0,.045]],10)
			from("cf_white",u,e,.05,.14,LO+.425,LO+.44,d-.32,d-.20)
			from(["ba_vinyl","cf_white","cf_red"][i],u,e,.07,.12,LO+.44,LO+.465,d-.30,d-.23)
			# 의자와 바가지. 하나씩은 쓰고 난 채로 비뚤다
			var o: Vector3 = kit.p(u+e*(.56+dice.randf()*.08),LO,d+dice.randfn()*.05)
			kit.turn("ba_yellow",o,[[.20,.05],[.215,.10],[.205,.135],[.0,.115]],12)
			kit.turn("cf_beam",o,[[.203,.0],[.203,.05]],10)
			tub("ba_yellow",kit.p(u+e*.10,LO+.425,d+.02) if i!=1 else o+kit.deep*.27,.10,.085)
	# 쌓아 둔 바가지
	for i in 5: tub("ba_yellow",kit.p(out+f*.35,LO+i*.045,BATH+.24),.105,.085)
	for i in 3: tub("ba_yellow",kit.p(out+f*.60,LO+i*.045,BATH+.23),.105,.085)
	# 탕: 얕은 데와 깊은 데. 물이 턱까지 차서 넘친다
	var t0 := minf(out+f*1.12,out+f*3.18)
	var t1 := t0+2.06
	var mid := t0+(.74 if not men else 1.32)
	const RIM := LO+.46
	for w: Array in [[t0,t1,9.10,9.26],[t0,t0+.14,9.26,10.8],[t1-.14,t1,9.26,10.8],[mid-.06,mid+.06,9.26,10.8]]:
		kit.box("ba_mosaic",w[0],w[1],LO,RIM,w[2],w[3])
		kit.box("ot_granite",w[0]-.012,w[1]+.012,RIM,RIM+.02,w[2]-.012,w[3])
	kit.flat("ba_water",t0+.13,t1-.13,9.25,10.79,RIM+.012)
	kit.box("ba_mosaic",t0+.35,t1-.35,LO,LO+.20,8.88,9.10)      # 디딤턱
	kit.box("ot_granite",t0+.34,t1-.34,LO+.20,LO+.216,8.87,9.10)
	kit.flat("ba_damp",t0-.4,t1+.4,8.22,9.10,LO+.004)
	kit.flat("cf_iron",a+.3,b-.3,8.115,8.185,LO+.003)      # 바닥의 물 홈과 쇠살
	for i in 40: kit.box("of_alu",a+.32+i*.092,a+.35+i*.092,LO+.002,LO+.010,8.11,8.19)
	for w: Array in [[t0+.14,mid-.06,"ba_low"],[mid+.06,t1-.14,"ba_deep"]] if not men else [[t0+.14,mid-.06,"ba_deep"],[mid+.06,t1-.14,"ba_low"]]: pic(w[2],(w[0]+w[1])*.5,RIM+.07,10.77,.55)
	# 물 나오는 돌 주둥이
	var c := mid+(.45 if not men else -.45)
	kit.box("fr_rock",c-.15,c+.15,RIM-.05,RIM+.24,10.52,10.79)
	kit.box("ot_granite",c-.19,c+.19,RIM+.24,RIM+.30,10.46,10.79)
	kit.box("ot_granite",c-.06,c+.06,RIM+.15,RIM+.19,10.36,10.55)
	kit.quad("ba_water",[kit.p(c-.045,RIM+.185,10.36),kit.p(c+.045,RIM+.185,10.36),kit.p(c+.055,RIM+.01,10.29),kit.p(c-.055,RIM+.01,10.29)],[Vector2(1.0,.3),Vector2(1.09,.3),Vector2(1.1,.48),Vector2(.99,.48)])
	pic("ba_therm",c+.36,RIM+.10,10.77,.8)
	for e: float in [0.,.42]:      # 탕에 드나드는 쇠 손잡이
		stick("of_alu",kit.p(mid+.30+e-(.0 if not men else 1.02),LO+.02,9.02),kit.p(mid+.30+e-(.0 if not men else 1.02),RIM+.42,9.06),.026)
		stick("of_alu",kit.p(mid+.30+e-(.0 if not men else 1.02),RIM+.42,9.06),kit.p(mid+.30+e-(.0 if not men else 1.02),RIM+.02,9.38),.026)
	town.lamp(kit.p(g.get_center().x,18.1,9.0),"d8f0e6",1.6,4.0)
	kit.turn("cf_bulb",kit.p(g.get_center().x,18.46,8.62),[[.16,.0],[.14,.09],[.02,.12],[.0,.0]],12)
	kit.box("cf_iron",g.get_center().x-.008,g.get_center().x+.008,18.6,19.0,8.61,8.63)

# --- 탕의 높은 지붕과 그 위의 김 빼는 창. 계단에서 내려다보인다 --------------------------
func tower() -> void:
	var z: Vector3 = kit.zero
	kit.slab("mw_creams",[Vector2(0,TALL),Vector2(WIDE,TALL),Vector2(WIDE,17.9),Vector2(0,17.9)],BATH,TALL)
	kit.slab("mw_creams",[Vector2(0,TALL),Vector2(WIDE,TALL),Vector2(WIDE,13.5),Vector2(0,13.5)],END,TALL)
	for i in 4: pic("ba_high",1.4+i*2.2,17.95,END+.008,.9)
	kit.zero = z+kit.deep*BATH
	gable("mw_tileb",.02,WIDE,END-BATH,TALL,19.62,.30,"mw_creams",.30)
	# 지붕 위의 작은 지붕. 살창으로 김이 샌다
	kit.zero = z+kit.deep*8.95
	for d: float in [0.,.9]:
		kit.box("cf_beam",2.6,6.8,19.35,19.45,d-.03,d+.03)
		for i in 3: pic("ba_high",3.32+i*1.38,19.45,d,.92)
	for u: float in [2.6,6.8]: kit.flank("mw_creams",u,19.2,19.95,0.,.9,-1. if u<3. else 1.)
	gable("mw_tile",2.6,6.8,.9,19.90,20.14,.22,"mw_creams",.22)
	kit.zero = z
	for i in 3: life.vents.append([kit.p(3.3+i*1.4,19.75,8.8),7,1.9,.16,.80])

# --- 현관 둘레: 우물천장, 유리장, 번호표, 쉬는 자리 ------------------------------------
func hall_() -> void:
	for i in 15: kit.box("of_step",.3+i*.62,.335+i*.62,CEIL-.035,CEIL,.1,5.0)
	for i in 8: kit.box("of_step",.3,9.1,CEIL-.03,CEIL,.3+i*.62,.335+i*.62)
	for e: Array in [[.3,1.],[9.1,-1.]]:
		from("cf_beam",e[0],e[1],0.,.035,16.98,17.05,.1,5.0)
		from("cf_beam",e[0],e[1],0.,.03,UP,UP+.09,1.46,5.0)
		from("ba_mosaic",e[0],e[1],0.,.012,16.86,16.93,.1,5.0)
		for d: float in [1.46,3.2,4.95]: from("cf_beam",e[0],e[1],0.,.05,UP,CEIL,d-.04,d+.04)
	# 왼벽: 나무패, 단골 번호표, 수건과 비누를 넣은 유리장, 전화
	side("ba_tags",.3,1.,.82,17.12)
	side("ba_rank",.35,1.,2.42,17.08,.60)
	var s: Vector2 = town.extent("ba_case")
	town.face("ba_case",kit.p(.72,UP+.12+s.y,2.42-s.x*.5),kit.deep,Vector3.DOWN,s)
	for d: float in [2.42-s.x*.5,2.42+s.x*.5]: kit.box("cf_beam",.3,.72,UP,UP+.12+s.y,d-.015,d+.015)
	kit.box("of_plank",.3,.75,UP+.12+s.y,UP+.15+s.y,2.40-s.x*.5,2.44+s.x*.5)
	kit.box("cf_beam",.3,.71,UP,UP+.12,2.42-s.x*.5,2.42+s.x*.5)
	folded_(.5,UP+1.21,2.05,5,.26)
	folded_(.5,UP+1.21,2.34,3,.26)
	kit.turn("ot_pot_glaze",kit.p(.5,UP+1.21,2.80),[[.16,.03],[.12,.07],[.0,.05]],10)
	for i in 5: stick("ot_leaf_herb",kit.p(.5,UP+1.35,2.80),kit.p(.5+cos(i*1.3)*.12,UP+1.62+.05*(i%2),2.80+sin(i*1.3)*.12),.018)
	for i in 3: kit.turn("ot_fl_blue",kit.p(.5+cos(i*2.1)*.10,UP+1.60+i*.03,2.80+sin(i*2.1)*.10),[[.06,.0],[.03,.045],[.0,.0]],7)
	for i in 3: side("ba_kid%d"%i,.3,1.,3.52+i*.46,17.24-.03*(i%2),.98)
	kit.box("of_plank",.34,.72,UP+.70,UP+.73,3.86,4.24)
	for k: Array in [[.38,3.90],[.68,3.90],[.38,4.20],[.68,4.20]]: stick("cf_beam",kit.p(k[0],UP,k[1]),kit.p(k[0],UP+.70,k[1]),.035)
	kit.box("pz_red",.40,.66,UP+.73,UP+.99,3.92,4.18)
	town.face("ba_dial",kit.p(.664,UP+1.0,3.91),kit.deep,Vector3.DOWN,Vector2(.28,.28),Vector2.ZERO,null,Vector2i.ONE,true)
	stick("cf_red",kit.p(.53,UP+1.04,3.93),kit.p(.53,UP+1.04,4.17),.045)
	for d: float in [3.94,4.16]: stick("cf_red",kit.p(.53,UP+.99,d),kit.p(.53,UP+1.04,d),.05)
	kit.box("cf_white",.40,.66,UP+.30,UP+.38,3.92,4.18)
	kit.box("of_plank",.36,.70,UP+.26,UP+.29,3.88,4.22)
	# 오른벽: 쉬는 자리. 방석, 낮은 상과 신문, 색지, 불꽃 그림, 선풍기
	for i in 3:
		kit.box("cf_velvet" if i%2==0 else "tk_blue",7.10+i*.58,7.50+i*.58,UP+.43,UP+.475,3.54,3.91)
		side("ba_shiki%d"%i,9.1,-1.,2.62+i*.36,17.42)
	side("ba_fire",9.1,-1.,2.10,17.02)
	side("ba_fan",9.05,-1.,4.35,17.36,1.05)
	from("cf_iron",9.1,-1.,.0,.09,17.55,17.59,4.33,4.37)
	kit.box("of_plank",7.35,8.35,UP+.32,UP+.35,2.55,3.0)
	for u: float in [7.42,8.28]:
		for d: float in [2.61,2.94]: kit.box("cf_beam",u-.025,u+.025,UP,UP+.32,d-.025,d+.025)
	town.face("ba_news",kit.p(7.48,UP+.356,2.92),kit.right,-kit.deep,town.extent("ba_news"),Vector2.ZERO,null,Vector2i.ONE,true)
	kit.box("ba_cloth",7.50,7.98,UP+.05,UP+.10,2.62,2.94)
	kit.turn("cf_iron",kit.p(8.16,UP+.35,2.76),[[.13,.012],[.12,.03],[.10,.075],[.03,.085],[.0,.06]],12)      # 주전자와 찻잔 둘
	stick("cf_iron",kit.p(8.16,UP+.42,2.76),kit.p(8.05,UP+.47,2.76),.022)
	for i in 2: kit.turn("ot_pot_glaze",kit.p(8.02+i*.09,UP+.35,2.63),[[.055,.032],[.0,.022]],8)
	plant(8.80,UP,4.62,.17,.30,1,2.2)
	for i in 2: plant(8.82-i*.0,DOMA,.50+i*.42,.13,.22,i,1.5)
	# 우산꽂이와 알림
	for e: float in [2.84,3.20]:
		for d: float in [.50,.76]: stick("cf_iron",kit.p(e,DOMA,d),kit.p(e,DOMA+.50,d),.016)
	for y: float in [.06,.30,.50]:
		for d: float in [.50,.76]: stick("cf_iron",kit.p(2.84,DOMA+y,d),kit.p(3.20,DOMA+y,d),.014)
		for e: float in [2.84,3.20]: stick("cf_iron",kit.p(e,DOMA+y,.50),kit.p(e,DOMA+y,.76),.014)
	# 番台 위: 잔돈 접시, 종, 라디오, 먼지떨이. 옆에는 수건을 걸었다
	tub("ot_tin",kit.p(4.20,UP+1.13,3.44),.085,.02)
	kit.turn("cf_brass",kit.p(5.42,UP+1.13,3.50),[[.07,.0],[.055,.03],[.0,.045]],10)
	kit.box("ba_vinyl",3.90,4.12,UP+1.13,UP+1.27,3.50,3.60)
	kit.turn_flat("ba_wick",3.96,UP+1.20,3.495,.045)
	kit.turn_flat("cf_brass",4.07,UP+1.22,3.495,.022)
	stick("cf_iron",kit.p(4.10,UP+1.27,3.56),kit.p(4.28,UP+1.55,3.60),.006)
	for i in 2: hang("ba_towel",kit.p(3.74,UP+1.02,3.30+i*.18),.50,.012,i*1.7)
	stick("of_step",kit.p(3.80,UP+1.03,3.22),kit.p(3.80,UP+1.03,3.80),.018)

# --- 바깥벽의 살림: 살창, 물받이, 계량기, 튄 물자국 --------------------------------------
func front_() -> void:
	for h: Rect2 in [LEFT,RIGHT]:
		for i in 9: kit.box("cf_beam",h.position.x+.04+i*(h.size.x-.10)/8.,h.position.x+.062+i*(h.size.x-.10)/8.,h.position.y-.02,h.end.y+.02,-.115,-.092)
		for y: float in [h.position.y+.22,h.end.y-.22]: kit.box("cf_beam",h.position.x-.03,h.end.x+.03,y,y+.03,-.096,-.072)
		kit.box("ot_granite",h.position.x-.10,h.end.x+.10,h.position.y-.11,h.position.y-.05,-.17,.02)
		kit.box("cf_beam",h.position.x-.10,h.end.x+.10,h.end.y+.05,h.end.y+.09,-.22,.0)      # 창 위의 눈썹
		kit.quad("mw_tile",[kit.p(h.position.x-.12,h.end.y+.17,0.),kit.p(h.end.x+.12,h.end.y+.17,0.),kit.p(h.end.x+.12,h.end.y+.09,-.26),kit.p(h.position.x-.12,h.end.y+.09,-.26)],[Vector2(0,0),Vector2(1.5,0),Vector2(1.5,.28),Vector2(0,.28)])
	# 튄 물자국과 이끼, 처마 밑의 물때
	for k: Array in [[0.,2.14],[7.24,WIDE]]:
		film_("ba_splash",Rect2(k[0],COURT-.01,k[1]-k[0],.62),-.008)
		film_("ba_moss",Rect2(k[0],COURT-.005,k[1]-k[0],.19),-.010)
	film_("ba_drip",Rect2(0.,17.98,WIDE,.32),-.008)
	for k: Array in [[0.,.40],[1.98,2.16],[7.26,7.38],[8.95,WIDE]]: film_("ba_drip",Rect2(k[0],16.55,k[1]-k[0],1.28),-.008)
	# 이 빠진 타일 자리: 밑의 시멘트가 드러난다
	for k: Array in [[.62,16.10,.13,.12],[1.72,15.86,.065,.25],[7.94,16.22,.19,.12],[9.06,15.98,.13,.125]]: board("hu_conc",Rect2(k[0],k[1],k[2],k[3]),-.006)
	# 기와 끝의 둥근 막새
	for i in 20:
		var u := 2.10+i*.272
		if u<3.36 or u>6.04: kit.turn_flat("ba_tomoe",u,17.872,-1.04,.044)
	# 홈통 둘. 처마의 물받이에서 벽을 타고 내려와 돌 위로 빠진다
	for u: float in [.10,9.30]:
		var low := COURT+.10 if u<5. else 16.12
		stick("ot_tin",kit.p(u,18.00,-.57),kit.p(u,17.78,-.10),.065)
		kit.pipe("ot_tin",u,-.10,low,17.80,.036)
		for y: float in [17.5,16.75,16.2]: kit.box("cf_iron",u-.05,u+.05,y,y+.022,-.145,0.)
		if u<5.:
			stick("ot_tin",kit.p(u,low+.03,-.10),kit.p(u+.02,low-.03,-.24),.07)
			kit.box("ot_granite",u-.10,u+.16,COURT,COURT+.035,-.46,-.16)
	# 전기 계량기와 환기구, 전깃줄
	crate("hu_meter","sl_grey",9.03,17.02,-.002,.12,"sl_grey",.62)
	stick("sl_grey",kit.p(9.03,17.36,-.05),kit.p(9.03,18.05,-.05),.022)
	stick("sl_grey",kit.p(9.03,17.02,-.05),kit.p(9.03,16.55,-.05),.022)
	crate("ot_meter","sl_grey",.30,15.98,-.002,.14,"sl_grey",.80)      # 가스
	stick("cf_iron",kit.p(.24,15.98,-.07),kit.p(.24,15.56,-.07),.03)
	stick("cf_iron",kit.p(.36,16.28,-.07),kit.p(.36,16.56,-.07),.03)
	for u: float in [.32,7.32+1.72]: pic("hu_vent",u,17.60,-.012,.56)
	# 물 뿌린 앞마당, 물통과 바가지, 대비
	kit.flat("ba_wet",3.0,6.0,-1.62,-.98,COURT+.004)
	kit.flat("ba_wet",7.3,9.0,-1.35,-.75,COURT+.004)
	var o: Vector3 = kit.p(2.42,COURT,-1.18)
	tub("of_plank",o,.155,.24,.84)
	for y: float in [.05,.17]: kit.turn("cf_brass",o+Vector3.UP*y,[[.016,.147+y*.05],[.0,.145+y*.05]],12)
	kit.turn("ba_water",o,[[.19,.0],[.19,.148]],12)
	stick("of_step",o+Vector3(.05,.20,.0),o+Vector3(-.20,.44,.10),.018)
	kit.turn("of_plank",o+Vector3(.06,.17,.0),[[.07,.045],[.0,.04]],8)
	sheet("fy_broom",kit.p(7.40,COURT+1.27,-.16),1.,PI,.10)
	pic("ba_today",2.12,16.42,-1.012,.62)
	pic("ba_kasa",2.40,16.62,-.292,.8)

# --- 불 때는 마당의 살림 ----------------------------------------------------------
func woodpile(d0: float,d1: float,high: float) -> void:
	kit.box("cf_iron",WEST-.42,WEST-.02,LOW,LOW+high-.10,d0+.05,d1-.05)
	for e: float in [d0-.03,d1+.03]: stick("cf_beam",kit.p(WEST-.50,LOW,e),kit.p(WEST-.48,LOW+high+.16,e),.045)
	var y := LOW+.055
	var j := 0
	while y<LOW+high-.03:
		var d := d0+.05+(j%2)*.055
		while d<d1-.03:
			var r := dice.randf_range(.052,.066)
			log_(kit.p(WEST-.02,y+dice.randfn()*.006,d+r),-kit.right,dice.randf_range(.44,.55),r,dice.randi())
			d += r*1.78
		y += .098
		j += 1

# 장작 한 개비. 통나무, 반으로 쪼갠 것, 네모난 헌 재목이 섞인다. o 는 뒤 끝, way 는 앞을 보는 쪽
func log_(o: Vector3,way: Vector3,long: float,r: float,k: int) -> void:
	var x := way.cross(Vector3.UP).normalized()
	var y := x.cross(way).normalized()
	var n: int = [7,7,4,5][k%4]
	var turn_ := fmod(k*.137,TAU)
	var ring := []
	for i in n:
		var a := turn_+TAU*i/n
		var s := r*(1.+.14*sin(k*1.7+i*2.9))
		if k%4==3 and i>2: s *= .8
		ring.append((x*cos(a)+y*sin(a))*s)
	var tip := o+way*long
	var mid := Vector2((k%6)*.25+.125,.125)
	var slip := fmod(k*.31,1.)
	for i in n:
		var p: Vector3 = ring[i]
		var q: Vector3 = ring[(i+1)%n]
		var w := p.distance_to(q)
		kit.quad("ba_bark",[o+p,tip+p,tip+q,o+q],[Vector2(slip,i*.05),Vector2(slip+long,i*.05),Vector2(slip+long,i*.05+w),Vector2(slip,i*.05+w)])
		kit._tri("ba_end",[tip,tip+p,tip+q],[mid,mid+Vector2(p.dot(x),p.dot(y)),mid+Vector2(q.dot(x),q.dot(y))],way)

func stokeyard() -> void:
	const FIRE := -64.75
	# 동쪽 벽은 물때 낀 세로 널. 관과 밸브가 지나간다
	for i in 3:
		var a := -66.86+i*2.09
		town.face("ba_board",kit.p(NEAR+.035,LOW+2.5,a),kit.deep,Vector3.DOWN,Vector2(2.09,2.5),Vector2(i*2.09,0.))
	kit.box("cf_beam",NEAR,NEAR+.06,LOW+2.46,LOW+2.54,-66.86,-60.6)
	kit.box("of_step",NEAR+.03,NEAR+.055,LOW+1.22,LOW+1.30,-66.86,-60.6)
	for k: Array in [[1.86,-65.6,-61.9,.055],[2.02,-64.2,-61.9,.04],[.62,-63.9,-61.7,.05]]:
		stick("cf_iron",kit.p(NEAR+.11,LOW+k[0],k[1]),kit.p(NEAR+.11,LOW+k[0],k[2]),k[3])
		for i in 3: kit.box("sl_grey",NEAR+.03,NEAR+.15,LOW+k[0]-.045,LOW+k[0]+.045,lerpf(k[1],k[2],.12+i*.38),lerpf(k[1],k[2],.12+i*.38)+.03)
	stick("cf_iron",kit.p(NEAR+.11,LOW+1.86,-65.6),kit.p(NEAR+.11,LOW,-65.6),.055)
	stick("cf_iron",kit.p(NEAR+.11,LOW+2.02,-64.2),kit.p(NEAR+.11,LOW+1.40,-64.2),.04)
	for k: Array in [[1.86,-63.55,.075],[2.02,-62.95,.06],[1.05,-65.6,.07]]:
		kit.box("cf_brass",NEAR+.07,NEAR+.16,LOW+k[0]-.05,LOW+k[0]+.05,k[1]-.05,k[1]+.05)
		stick("cf_brass",kit.p(NEAR+.15,LOW+k[0],k[1]),kit.p(NEAR+.24,LOW+k[0],k[1]),.02)
		wheel("cf_red",kit.p(NEAR+.24,LOW+k[0],k[1]),kit.deep,Vector3.UP,k[2])
	for d: float in [-64.98,-64.52]: side("ba_gauge",NEAR+.16,1.,d,LOW+1.58,.75)
	for d: float in [-64.98,-64.52]: stick("cf_brass",kit.p(NEAR+.15,LOW+1.60,d),kit.p(NEAR+.15,LOW+1.44,d),.016)
	# 아연 물통
	for k: Array in [[.22,-62.72],[.78,-62.72],[.22,-62.16],[.78,-62.16]]: kit.box("hu_conc",NEAR+k[0]-.06,NEAR+k[0]+.06,LOW,LOW+.36,k[1]-.06,k[1]+.06)
	kit.turn("ba_tank",kit.p(NEAR+.50,LOW+.36,-62.44),[[1.30,.0],[1.26,.36],[1.22,.42],[.0,.42]],18)
	kit.turn("cf_iron",kit.p(NEAR+.50,LOW+.36,-62.44),[[1.36,.05],[1.27,.05]],8)
	stick("cf_brass",kit.p(NEAR+.92,LOW+.50,-62.44),kit.p(NEAR+1.02,LOW+.50,-62.44),.03)
	stick("cf_brass",kit.p(NEAR+1.0,LOW+.51,-62.44),kit.p(NEAR+1.01,LOW+.44,-62.44),.026)
	# 못에 건 것: 작업복, 장갑, 톱. 기대 둔 것: 부지깽이, 재 삽
	side("ba_coat",NEAR+.06,1.,-66.12,LOW+.98)
	side("ba_glove",NEAR+.06,1.,-65.78+.02,LOW+1.42,.8)
	side("ba_saw",NEAR+.06,1.,-63.40,LOW+1.34)
	for k: Array in [[-63.86,1.30],[-63.72,1.12]]: stick("cf_iron",kit.p(NEAR+.34,LOW,k[0]),kit.p(NEAR+.07,LOW+k[1],k[0]),.018)
	stick("of_step",kit.p(NEAR+.32,LOW+.26,-63.16),kit.p(NEAR+.08,LOW+1.16,-63.16),.03)
	kit.quad("ot_tin",[kit.p(NEAR+.33,LOW+.28,-63.28),kit.p(NEAR+.33,LOW+.28,-63.04),kit.p(NEAR+.40,LOW+.0,-63.06),kit.p(NEAR+.40,LOW+.0,-63.26)],[Vector2(0,0),Vector2(.24,0),Vector2(.24,.28),Vector2(0,.28)])
	# 아궁이 위의 주전자, 재 담은 양철통
	var t: float = LOW+town.extent("ba_boiler").y
	kit.turn("ot_tin",kit.p(NEAR+.18,t,-64.40),[[.20,.0],[.19,.03],[.16,.07],[.08,.12],[.0,.11]],12)
	stick("ot_tin",kit.p(NEAR+.26,t+.08,-64.40),kit.p(NEAR+.38,t+.16,-64.40),.028)
	for i in 7: stick("cf_iron",kit.p(NEAR+.18,t+.15+sin(PI*i/7.)*.14,-64.40+cos(PI*i/7.)*.10),kit.p(NEAR+.18,t+.15+sin(PI*(i+1)/7.)*.14,-64.40+cos(PI*(i+1)/7.)*.10),.012)
	tub("ot_tin",kit.p(NEAR+.62,LOW,-65.72),.15,.30,.82)
	kit.turn("sl_grey",kit.p(NEAR+.62,LOW,-65.72),[[.26,.0],[.22,.14]],12)
	# 앉는 통나무와 찻잔
	log_(kit.p(NEAR+.62,LOW,-66.22),Vector3.UP,.36,.16,8)
	kit.turn("cf_white",kit.p(NEAR+.62,LOW+.36,-66.22),[[.07,.036],[.0,.034]],8)
	# 손수레: 나무를 나르고 세워 둔 것
	var c := WEST-.42
	kit.quad("hu_tinb",[kit.p(c-.26,LOW+.34,-66.56),kit.p(c+.26,LOW+.34,-66.56),kit.p(c+.20,LOW+.26,-65.96),kit.p(c-.20,LOW+.26,-65.96)],[Vector2(0,0),Vector2(.5,0),Vector2(.5,.6),Vector2(0,.6)])
	for e: float in [-1.,1.]:
		kit.quad("hu_tinb",[kit.p(c+e*.32,LOW+.56,-66.66),kit.p(c+e*.28,LOW+.54,-65.82),kit.p(c+e*.20,LOW+.26,-65.96),kit.p(c+e*.26,LOW+.34,-66.56)],[Vector2(0,0),Vector2(.8,0),Vector2(.7,.28),Vector2(.1,.28)])
		stick("of_step",kit.p(c+e*.16,LOW+.24,-65.74),kit.p(c+e*.27,LOW+.50,-67.02),.035)
		stick("cf_iron",kit.p(c+e*.22,LOW+.32,-66.50),kit.p(c+e*.24,LOW,-66.56),.025)
	kit.quad("hu_tinb",[kit.p(c-.32,LOW+.56,-66.66),kit.p(c+.32,LOW+.56,-66.66),kit.p(c+.26,LOW+.34,-66.56),kit.p(c-.26,LOW+.34,-66.56)],[Vector2(0,0),Vector2(.6,0),Vector2(.6,.2),Vector2(0,.2)])
	kit.quad("hu_tinb",[kit.p(c-.28,LOW+.54,-65.82),kit.p(c+.28,LOW+.54,-65.82),kit.p(c+.20,LOW+.26,-65.96),kit.p(c-.20,LOW+.26,-65.96)],[Vector2(0,0),Vector2(.6,0),Vector2(.6,.2),Vector2(0,.2)])
	wheel("cf_iron",kit.p(c,LOW+.17,-65.74),kit.deep,Vector3.UP,.155,.045)
	for i in 7: log_(kit.p(c-.26+dice.randf()*.06,LOW+.40+(i/4)*.09,-66.44+(i%4)*.14+(i/4)*.06),kit.right,.46,.05,dice.randi())
	# 바닥의 톱밥과 부스러기, 서쪽 옹벽의 물때와 이끼
	kit.flat("ba_dust",NEAR+.35,WEST-.05,-66.3,-62.0,LOW+.004)
	for i in 4: log_(kit.p(WEST-.62-dice.randf()*.12,LOW+.05,-65.2+i*.68),kit.deep.rotated(Vector3.UP,dice.randfn()*.7),.42,.046,dice.randi())
	var w := WEST-.012
	town.face("ba_drip",kit.p(w,17.28,-60.4),-kit.deep,Vector3.DOWN,Vector2(6.4,1.375))
	town.face("ba_moss",kit.p(w,LOW+.18,-60.4),-kit.deep,Vector3.DOWN,Vector2(6.4,.19))
	town.face("ba_splash",kit.p(w,LOW+.62,-60.4),-kit.deep,Vector3.DOWN,Vector2(6.4,.625))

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

# --- 두부 가게와 맞닿는 동쪽 벽. 동네 알림이 붙는다 ------------------------------
func neighbor() -> void:
	for i in 3:
		var q := turned(-.012,false)
		town.face("ba_bill%d"%i,q.p(-.55-i*.36,17.35-.05*(i%2),0.),q.right,Vector3.DOWN,Vector2(.30,.42),Vector2.ZERO,null,Vector2i.ONE,true)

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
	# 나무: 서쪽 담에 길게 쌓은 것. 한 개비씩 쌓아 끝이 들쭉날쭉하다
	woodpile(-65.6,-63.42,1.25)
	woodpile(-63.38,-62.32,.86)
	stokeyard()
	for i in 5: kit.beam("of_plank",kit.p(NEAR+.25+i*.09,LOW,-66.55-i*.02),kit.p(NEAR+.06+i*.05,LOW+1.5+i*.11,-66.75),.07,.05)      # 헐린 집의 기둥과 널
	kit.turn("tk_blue",kit.p(NEAR+.55,0.,-63.4),[[LOW+.30,.0],[LOW+.02,.12],[LOW+.02,.14],[LOW+.31,.17],[LOW+.31,.175],[LOW,.13]],12)
	town.loose("cat4",kit.p(WEST-.26,LOW+.86,-62.85))      # 따뜻한 나무 더미 위
	stay_("ba_stoker_feed",Vector3(-NEAR-.98,LOW,FIRE+.05),PI*.5)
	kit = was_kit
