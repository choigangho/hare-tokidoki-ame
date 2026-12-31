extends "res://pixel/QuietBath.gd"
# 목욕탕 옆 두부 가게 あさせ豆腐店(QuietLife.gd 가 부른다). 부부가 새벽에 두부를 만들고 저녁에는 유부를 튀겨 판다. 목욕 마친 사람과 저녁 짓는 집이 냄비를 들고 온다.
# 앞벽은 길과 나란하고(목욕탕보다 조금 틀어짐), 그 사이 세모난 틈에 두부 상자와 자전거를 둔다. 내리막이라 바닥은 서쪽에서 길과 만나고 동쪽 끝은 디딤돌로 내려선다.
const TURN := .2255
const LONG := 5.3
const FAR := 6.3
const FL := 15.50          # 가게 바닥. 늘 젖어 있다
const EDGE := -.76
const TOPS := 18.12
const UP2 := 18.34
const HIGH := 20.72
const MOUTH := Rect2(.35,FL,4.6,2.48)
const BACK := 5.5
const HOME := Rect2(2.15,FL+.22,1.05,1.9)
var ahead := PI-TURN      # 길 쪽을 보는 고개

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 312
	start(life.village,Vector3(-61.07,0.,-66.93),atan2(.2236,-.9747))
	ground_()
	walls_()
	face_()
	shop()
	upstairs()
	gap()
	yard_()

func low(u: float) -> float: return midway.road(kit.p(u,0.,EDGE).x)

# --- 터 -----------------------------------------------------------------
func ground_() -> void:
	kit.box("hu_conc",.0,LONG,12.4,FL-.02,.0,FAR)
	for i in 8:
		var a := float(i)*.9
		var b := a+.9
		kit.box("hu_conc",a,b-.01,FL-.7,FL-.03,EDGE+.16,.05)
		kit.quad("hu_conc",[kit.p(a,FL-.03,EDGE+.17),kit.p(b,FL-.03,EDGE+.17),kit.p(b,minf(low(b)+.004,FL-.03),EDGE-.02),kit.p(a,minf(low(a)+.004,FL-.03),EDGE-.02)] if low(a)>FL-.12 else [kit.p(a,FL-.03,EDGE+.17),kit.p(b,FL-.03,EDGE+.17),kit.p(b,FL-.05,EDGE),kit.p(a,FL-.05,EDGE)],[Vector2(a,0),Vector2(b,0),Vector2(b,.2),Vector2(a,.2)])
		kit.quad("mw_cope",[kit.p(a,FL-.05,EDGE),kit.p(b,FL-.05,EDGE),kit.p(b,low(b)-.1,EDGE),kit.p(a,low(a)-.1,EDGE)],[Vector2(a,.05),Vector2(b,.05),Vector2(b,.45),Vector2(a,.45)])
	kit.box("ot_granite",.35,1.55,FL-.6,low(.95)+.20,EDGE-.34,EDGE+.02)      # 동쪽의 디딤돌
	kit.box("hu_conc",-.12,.02,FL-1.2,FL+.02,EDGE,FAR)
	for i in 40: kit.box("cf_iron",.45+i*.115,.50+i*.115,FL-.03,FL-.018,-.34,-.20)      # 물이 넘쳐 흘러드는 쇠살

func walls_() -> void:
	kit.punched("ba_teal",0.,LONG,FL-.1,FL+.9,0.,[MOUTH],FL+.9)
	kit.punched("mw_creams",0.,LONG,FL+.9,TOPS,0.,[MOUTH],TOPS)
	for u: float in [.06,.35,LONG-.35,LONG-.06]: kit.box("cf_beam",u-.06,u+.06,FL-.02,TOPS,-.05,.10)
	kit.box("cf_beam",0.,LONG,FL+2.48,FL+2.60,-.06,.12)
	for k: Array in [[0.,-1.],[LONG,1.]]:
		kit.flank("hu_clap",k[0],FL-.02,HIGH,0.,FAR,k[1])
		kit.flank("hu_conc",k[0]+.004*k[1],12.4,FL+.25,0.,FAR,k[1])
		for d: float in [.05,3.1,FAR-.05]: kit.box("cf_beam",k[0]-.03,k[0]+.03,FL,HIGH,d-.05,d+.05)
	kit.box("hu_clap",0.,LONG,FL-.02,HIGH,FAR-.04,FAR)
	gable("mw_tile",0.,LONG,FAR,HIGH,21.95,.45,"hu_clap",.32)

# --- 앞: 양철 차양과 간판, 포렴, 진열장, 물통 ----------------------------------------
func face_() -> void:
	brow("hu_seam",-.15,LONG+.15,18.10,.98,.24)
	kit.box("cf_beam",.70,4.60,18.10,18.80,-.84,-.79)
	board("tf_board",Rect2(.775,18.13,3.75,.625),-.85)
	for u: float in [1.6,3.7]:
		kit.beam("cf_iron",kit.p(u,18.80,-.80),kit.p(u,18.98,-1.12),.016,.016)
		kit.turn("cf_iron",kit.p(u,18.88,-1.14),[[.10,.02],[.0,.10]],8)
		town.lamp(kit.p(u,18.75,-1.20),"ffdca0",.75,1.4)
	hang2("tf_noren",kit.p(2.35,17.94,-.09),.93,.05,.4)
	kit.beam("of_plank",kit.p(.6,17.95,-.09),kit.p(4.7,17.95,-.09),.028,.028)
	# 서쪽 모퉁이의 불 켜진 세로 간판
	kit.beam("cf_iron",kit.p(LONG-.05,18.72,-.02),kit.p(LONG-.05,18.72,-.98),.025,.025)
	town.loose("tf_tate",kit.p(LONG+.02,17.36,-1.12))
	town.lamp(kit.p(LONG+.1,17.9,-.7),"ffe2b0",.45,2.0)
	# 진열장
	var s: Vector2 = town.extent("tf_case")
	const C0 := .48
	kit.box("cf_beam",C0-.02,C0+s.x+.02,FL,FL+.06,.0,.60)
	board("tf_case",Rect2(C0,FL+.05,s.x,s.y),.0)
	for e: Array in [[C0,-1.],[C0+s.x,1.]]: kit.flank("sl_ivory",e[0],FL+.05,FL+.05+s.y,.0,.58,e[1])
	kit.box("sl_grey",C0-.03,C0+s.x+.03,FL+.05+s.y,FL+.09+s.y,-.04,.62)
	var top: float = FL+.09+s.y
	kit.flat("tf_net",.62,1.74,.02,.58,top+.03)
	kit.box("sl_grey",.60,1.76,top,top+.028,.0,.60)
	for i in 3: kit.box("sl_ivory",1.86+i*.02,2.08-i*.01,top+i*.018,top+.016+i*.018,.10,.36)      # 싸는 종이
	town.loose("tf_packs",kit.p(2.32,top,.44))
	town.loose("tf_soy",kit.p(1.92,top,.50))
	kit.turn("sl_ivory",kit.p(2.36,0.,.14),[[top+.07,.0],[top+.07,.10],[top+.02,.11],[top,.07]],14)      # 맛보라고 썰어 둔 두부
	for i in 4: kit.box("ba_white",2.30+(i%2)*.06,2.345+(i%2)*.06,top+.07,top+.105,.10+(i/2)*.06,.145+(i/2)*.06)
	kit.turn("cf_brass",kit.p(2.62,0.,.30),[[top+.16,.0],[top+.16,.12],[top+.13,.13],[top+.05,.02],[top,.08]],12)      # 접시저울
	kit.turn("ot_pot_glaze",kit.p(2.94,0.,.32),[[top+.10,.0],[top+.13,.07],[top,.05]],10)      # 잔돈 그릇
	town.lamp(kit.p(1.8,FL+.8,-.45),"ffe0b0",.35,1.7)
	# 물통. 지하수를 틀어 놓아 늘 넘친다
	const A := 3.52
	const B := 4.92
	kit.box("tf_tile",A,B,FL,FL+.80,.02,.96)
	kit.flat("tf_water",A+.07,B-.07,.09,.89,FL+.803)
	for q: Array in [[A,B,.02,.09],[A,B,.89,.96],[A,A+.07,.02,.96],[B-.07,B,.02,.96]]: kit.box("ba_white",q[0],q[1],FL+.80,FL+.845,q[2],q[3])
	kit.beam("cf_iron",kit.p(4.62,FL+.80,.94),kit.p(4.62,FL+1.18,.94),.035,.035)
	kit.beam("cf_iron",kit.p(4.62,FL+1.17,.95),kit.p(4.62,FL+1.15,.70),.03,.03)
	for t: float in [0.,1.4]:
		var x := Vector3(cos(t),0,sin(t))*.022
		life.cloth("kg_water1",kit.p(4.62,FL+1.14,.71)-x,x.normalized(),Vector3.DOWN,Vector2(.044,.34))
	for u: float in [3.75,4.3]: life.cloth("kg_water1",kit.p(u,FL+.80,.012),kit.right,Vector3.DOWN,Vector2(.07,.80))
	town.lamp(kit.p(4.2,FL+1.5,-.1),"e4f4ff",.6,1.9)
	for i in 5: hang2("tf_slip%d"%i,kit.p(3.60+i*.26,FL+2.44,.02),.92,.04,i*.9)

func hang2(title: String,o: Vector3,big: float,much: float,late: float) -> void:
	hang(title,o,big,much,late)


# --- 안: 기름 솥, 콩물 솥, 누름틀, 선반 -------------------------------------------
func shop() -> void:
	const A := .12
	const B := LONG-.12
	kit.flat("tf_wet",A,B,.0,BACK,FL)
	kit.flat("bk_ceil",A,B,.1,BACK,TOPS,true)
	for k: Array in [[A,1.],[B,-1.]]:
		kit.flank("ba_white",k[0],FL,FL+1.5,.1,BACK,k[1])
		kit.flank("sl_ivory",k[0],FL+1.5,TOPS,.1,BACK,k[1])
	kit.punched("ba_white",A,B,FL,FL+1.5,BACK,[HOME],FL+1.5)
	kit.punched("sl_ivory",A,B,FL+1.5,TOPS,BACK,[HOME],TOPS)
	for i in 2: kit.box("cf_beam",A,B,TOPS-.13,TOPS,1.6+i*1.9,1.72+i*1.9)
	# 형광등 둘과 알전구
	for d: float in [1.2,3.1]:
		kit.box("sl_ivory",1.7,3.1,TOPS-.10,TOPS-.05,d-.05,d+.05)
		kit.box("cf_bulb",1.75,3.05,TOPS-.13,TOPS-.10,d-.018,d+.018)
		town.lamp(kit.p(2.4,TOPS-.35,d),"ffbe6a",1.7,3.8)
	# 기름 솥: 불길이 보이는 아궁이 위. 연기는 후드로
	const X := 1.55
	const D := 2.75
	kit.box("sl_grey",X-.70,X+.70,FL,FL+.78,D,D+.92)
	board("tf_pot",Rect2(X-.68,FL,1.36,.78),D-.005)
	kit.flat("tf_oil",X-.60,X+.60,D+.06,D+.86,FL+.785)
	for q: Array in [[X-.70,X+.70,D,D+.06],[X-.70,X+.70,D+.86,D+.92],[X-.70,X-.60,D,D+.92],[X+.60,X+.70,D,D+.92]]: kit.box("cf_iron",q[0],q[1],FL+.78,FL+.85,q[2],q[3])
	town.lamp(kit.p(X,FL+1.15,D+.3),"ffb048",.9,1.8)
	kit.box("sl_grey",X+.78,X+1.75,FL+.70,FL+.74,D+.05,D+.85)      # 건져 놓는 철망
	kit.flat("tf_net",X+.80,X+1.73,D+.07,D+.83,FL+.765)
	for u: float in [X+.82,X+1.71]: kit.box("sl_grey",u-.02,u+.02,FL,FL+.70,D+.10,D+.14)
	kit.quad("sl_grey",[kit.p(X-.42,TOPS,D+.2),kit.p(X+.42,TOPS,D+.2),kit.p(X+.85,TOPS-.42,D-.05),kit.p(X-.85,TOPS-.42,D-.05)],[Vector2(0,0),Vector2(.9,0),Vector2(1.3,.6),Vector2(-.4,.6)])
	kit.box("sl_grey",X-.85,X+.85,TOPS-.48,TOPS-.42,D-.07,D+1.0)
	stay_("tf_owner_fry",kit.p(X-.02,FL,D+1.28),ahead)
	stay_("tf_wife_scoop",kit.p(4.18,FL,1.34),ahead)
	# 콩물 솥, 누름틀
	var s: Vector2 = town.extent("tf_pot")
	kit.box("sl_grey",3.60,3.60+s.x,FL,FL+s.y-.002,4.0,5.0)
	board("tf_pot",Rect2(3.60,FL,s.x,s.y),3.995)
	kit.turn("of_plank",kit.p(4.28,0.,4.5),[[FL+s.y+.05,.0],[FL+s.y+.05,.42],[FL+s.y,.44]],16)
	town.loose("tf_press",kit.p(.82,FL,4.75))
	board("tf_shelf",Rect2(3.30,FL+1.50,1.80,.96),BACK-.03)
	board("tf_cal",Rect2(.30,FL+1.45,.52,.73),BACK-.02)
	board("ba_clock",Rect2(1.20,FL+1.72,.46,.46),BACK-.03)
	# 서쪽 벽의 콩 자루
	for q: Array in [[4.80,2.45,1.,0.],[4.74,3.05,.94,.8],[4.22,2.98,.86,1.9],[4.78,3.66,.9,.3]]: sack(q[0],q[1],q[2],q[3])
	kit.turn("tf_burlap",kit.p(4.18,FL,2.42),[[.36,.20],[.41,.235],[.34,.25],[.20,.26],[.05,.24],[.0,.20]],14)      # 벌려 둔 자루
	kit.turn("tf_burlap",kit.p(4.18,FL,2.42),[[.36,.0],[.34,.20]],14)
	kit.flat("tf_beans",4.02,4.34,2.26,2.58,FL+.365)
	# 서쪽(보는 이의 왼쪽) 벽: 배달 칠판, 연장을 건 가로대, 비닐봉지, 돌아가는 선풍기
	for q: Array in [["tf_tools",-3.05,FL+1.42],["tf_ledger",-1.62,FL+1.60],["tf_bags",-.86,FL+1.30]]:
		var e: Vector2 = town.extent(q[0])
		town.face(q[0],kit.p(A+.02,q[2]+e.y,-q[1]-e.x),kit.deep,Vector3.DOWN,e)
	kit.box("sl_grey",A,A+.42,FL+.80,FL+.84,.75,2.35)      # 벽에 붙은 조리대와 그 위의 나무틀
	for d: float in [.85,2.25]: kit.box("sl_grey",A+.36,A+.40,FL,FL+.80,d-.02,d+.02)
	for i in 5: kit.box("of_plank",A+.05,A+.37,FL+.84+(i%3)*.10,FL+.93+(i%3)*.10,.85+(i/3)*.50,1.27+(i/3)*.50)
	kit.turn("tk_blue",kit.p(A+.22,FL+.84,2.08),[[.17,.13],[.0,.10]],12)
	kit.turn("tf_beans",kit.p(A+.22,FL+.84,2.08),[[.15,.0],[.14,.125]],12)
	# 안방으로 오르는 턱. 발 너머로 저녁상과 텔레비전 불빛
	kit.casing("cf_beam",HOME,BACK,Vector2i.ONE,.07,.14)
	kit.box("of_step",HOME.position.x-.1,HOME.end.x+.1,FL,FL+.22,BACK-.35,BACK+.05)
	kit.flat("of_plank",A,B,BACK+.02,FAR-.05,FL+.22)
	board("bw_kitchen",Rect2(HOME.position.x-.2,FL+.22,1.5,1.9),FAR-.08)
	town.lamp(kit.p(HOME.get_center().x,FL+1.7,BACK+.35),"ffb458",1.1,1.9)
	hang2("tf_blind",kit.p(HOME.get_center().x,HOME.end.y-.06,BACK-.08),.92,.03,2.)
	town.loose("cat4",kit.p(3.28,FL,.35))      # 유부를 기다리는 고양이

func upstairs() -> void:
	var holes := [Rect2(.75,UP2+.75,1.5,1.15),Rect2(3.05,UP2+.75,1.5,1.15)]
	kit.punched("hu_clap",0.,LONG,TOPS,HIGH,0.,holes,HIGH)
	for i in 2:
		window(holes[i],0.,2,"cf_beam","hu_clap",false)
		board("bw_kitchen" if i else "of_lace",holes[i],.16)
	town.lamp(kit.p(3.8,UP2+1.3,-.4),"ffbc68",.55,1.8)
	kit.box("cf_beam",.45,LONG-.45,UP2+.60,UP2+.66,-.62,-.56)      # 난간과 가게 앞치마 빨래
	kit.box("cf_beam",.45,LONG-.45,UP2+.98,UP2+1.03,-.62,-.56)
	for i in 14: kit.box("cf_beam",.47+i*.334,.50+i*.334,UP2+.62,UP2+1.0,-.605,-.575)
	for u: float in [.47,LONG-.47]:
		for y: float in [UP2+.62,UP2+1.0]: kit.box("cf_beam",u-.025,u+.025,y-.025,y+.025,-.6,.0)
	kit.beam("sl_ivory",kit.p(.4,UP2+1.98,-.50),kit.p(LONG-.4,UP2+1.98,-.50),.02,.02)
	var u := .75
	for c: Array in [["fy_kappo",.62,.72],["bw_wash1",.36,.62],["bw_wash1",.36,.60],["fy_kappo",.62,.70],["bw_wash2",.36,.62]]:
		life.cloth(c[0],kit.p(u,UP2+1.97,-.50),kit.right,(Vector3.DOWN+Vector3(0,0,dice.randf_range(-.05,.03))).normalized(),Vector2(c[1],c[2]))
		u += c[1]+.16

# --- 목욕탕과 사이의 세모난 틈 ----------------------------------------------------
func gap() -> void:
	kit.flat("hu_conc",LONG,LONG+1.75,-.05,5.,FL-.03)
	kit.box("hu_seam",LONG,LONG+1.4,FL,FL+1.9,3.3,3.34)
	var s: Vector2 = town.extent("tf_crate")
	for i in 7:
		var u := LONG+.12+(.06 if i%2 else 0.)
		kit.box("tk_blue",u,u+s.x,FL+i*.345,FL+i*.345+.33,.55,.98)
		board("tf_crate",Rect2(u,FL+i*.345,s.x,.335),.545)
	for i in 3:
		board("tf_crate",Rect2(LONG+.22,FL+i*.345,s.x,.335),.05)
		kit.box("tk_blue",LONG+.22,LONG+.22+s.x,FL+i*.345,FL+i*.345+.33,.055,.46)
	# 배달 자전거: 짐칸에 나무 상자, 손잡이에 나팔
	life.bike("bike_b",kit.p(LONG+.75,FL-.03,-.42),-TURN+.05)
	for d: float in [-.02]:
		kit.box("of_step",LONG+1.18,LONG+1.70,FL+.78,FL+1.12,-.62,-.24)
		board("tf_box",Rect2(LONG+1.18,FL+.78,.52,.35),-.625)
	kit.turn("cf_brass",kit.p(LONG+.30,FL+.98,-.55),[[.15,.055],[.10,.028],[.0,.012]],8)

func yard_() -> void:
	town.lamp(kit.p(2.6,17.5,-1.75),"ffb25c",1.0,4.4)      # 가게 불빛이 길 건너 돌담까지 번진다
	# 비지 통과 알림판, 물 뿌린 호스, 화분은 둘만

	kit.turn("sl_grey",kit.p(.15,0.,-.42),[[FL+.44,.0],[FL+.46,.17],[FL+.48,.19],[FL-.03,.15]],14)
	kit.turn("sl_ivory",kit.p(.15,0.,-.42),[[FL+.50,.0],[FL+.47,.12],[FL+.44,.16]],10)
	for e: float in [-1.,1.]: kit.beam("cf_beam",kit.p(.62+e*.20,FL-.03,-.62),kit.p(.62+e*.20,FL+.80,-.50),.028,.028)
	kit.quad("tf_okara",[kit.p(.42,FL+.80,-.525),kit.p(.82,FL+.80,-.525),kit.p(.82,FL+.25,-.605),kit.p(.42,FL+.25,-.605)],[Vector2(0,0),Vector2(.594,0),Vector2(.594,.8125),Vector2(0,.8125)])
	stay_("tf_kid_pot",kit.p(4.12,FL-.03,-.42),-TURN)
	# 동쪽 벽: 가스통과 후드 굴뚝
	for d: float in [1.2,1.62]:
		kit.turn("sl_grey",kit.p(-.24,FL,d),[[1.22,.0],[1.22,.10],[1.10,.11],[1.06,.15],[.98,.18],[.06,.18],[.0,.15]],12)
		kit.turn("cf_brass",kit.p(-.24,FL,d),[[1.32,.0],[1.32,.03],[1.2,.03]],8)
		for h: float in [.10,.98]: kit.turn("sl_tin",kit.p(-.24,FL+h,d),[[.035,.17],[.035,.186],[.0,.186]],12)      # 굽과 어깨의 테
		kit.turn("cf_red",kit.p(-.24,FL+.66,d),[[.13,.17],[.13,.184],[.0,.184]],12)      # 가스 띠
		stick("cf_iron",kit.p(-.24,FL+1.28,d),kit.p(-.05,FL+1.46,d),.018)
	stick("cf_iron",kit.p(-.05,FL+1.46,1.05),kit.p(-.05,FL+1.46,2.1),.026)
	stick("cf_iron",kit.p(-.43,FL+.86,1.05),kit.p(-.43,FL+.86,1.78),.016)      # 넘어지지 않게 두른 사슬
	for d: float in [1.05,1.78]: stick("cf_iron",kit.p(-.43,FL+.86,d),kit.p(-.0,FL+.90,d),.016)
	kit.box("sl_ivory",-.20,-.02,FL+1.26,FL+1.56,2.10,2.34)      # 계량기
	kit.pipe("sl_grey",-.16,3.0,FL+2.2,22.3,.12)
	kit.turn("sl_grey",kit.p(-.16,0.,3.0),[[22.55,.0],[22.42,.22],[22.38,.22]],10)
	life.vents.append([kit.p(-.16,22.5,3.0),16,2.6,.35,1.3])
	life.vents.append([kit.p(4.28,FL+1.2,4.4),6,.9,.16,.5])

func tick(now: float) -> void:
	super(now)
	for k: Array in hung: k[0].rotation.y -= TURN      # 앞벽이 틀어진 만큼

func sack(u: float,d: float,k: float,late: float) -> void:      # 목을 묶은 콩 자루. 앞뒤로 조금씩 다르게 주저앉는다
	var o: Vector3 = kit.p(u,FL,d)
	var rows := [[.74,.0],[.73,.085],[.67,.06],[.62,.035],[.57,.10],[.50,.19],[.36,.245],[.18,.265],[.05,.25],[.0,.19]]
	for j in rows.size()-1:
		for i in 18:
			var at := func(row: Array,n: int) -> Vector3:
				var t := TAU*n/18.
				var fold: float = 1.+.07*sin(t*5.+late+row[0]*3.)*clampf(row[0]*2.4,.3,1.)+.05*sin(t*2.+late*2.)
				return o+Vector3(sin(t)*1.08,0,cos(t)*.92)*row[1]*fold*k+Vector3(.05*sin(late),0,.04*cos(late))*row[0]+Vector3.UP*row[0]*k
			var v := [at.call(rows[j],i),at.call(rows[j],i+1),at.call(rows[j+1],i+1),at.call(rows[j+1],i)]
			var s := 1.6875/18.
			var w := late*.3
			var t := [Vector2(i*s+w,.80-rows[j][0]),Vector2((i+1)*s+w,.80-rows[j][0]),Vector2((i+1)*s+w,.80-rows[j+1][0]),Vector2(i*s+w,.80-rows[j+1][0])]
			var m := Vector3(sin(TAU*(i+.5)/18.),.15,cos(TAU*(i+.5)/18.)).normalized()
			kit._tri("tf_burlap",[v[0],v[1],v[2]],[t[0],t[1],t[2]],m)
			kit._tri("tf_burlap",[v[0],v[2],v[3]],[t[0],t[2],t[3]],m)
