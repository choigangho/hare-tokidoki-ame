extends RefCounted
# 세모 창 카페(라멘집 옆). 회칠 벽을 비스듬히 가른 큰 나무가 앞을 가로지르고, 세모 창과 현관은 벽 안으로 물러나 앉는다.
# 겉은 광장과 함께 바깥 빛을 받고(shell), 안은 따로 불을 켠다(room). 안으로 걸어 들어가는 것은 아직.
const WIDE := 5.625
const HIGH := 5.94
const SILL := 2.46        # 세모 창의 아랫변
const HEAD := 5.375       # 세모 창의 윗변
const BACK := .72         # 현관이 물러난 깊이
const DOOR := Rect2(1.16,.05,.98,2.02)
const PANE := Rect2(2.52,.96,1.72,1.06)
var town: Control
var plaza: RefCounted
var kit: RefCounted

func build(plaza_in: RefCounted,zero: Vector3) -> void:
	plaza = plaza_in
	town = plaza.town
	kit = load("res://pixel/Kit.gd").new().at(plaza,zero,Vector3.LEFT)
	wall()
	high_window()
	porch()
	signs()
	roof()

func left_at(y: float) -> float: return lerpf(1.125,.8125,(y-2.25)/3.125)
func right_at(y: float) -> float: return lerpf(3.34,4.906,(y-2.25)/3.125)

func wall() -> void:
	var a := Vector2(left_at(SILL),SILL)
	var b := Vector2(left_at(HEAD),HEAD)
	var c := Vector2(right_at(HEAD),HEAD)
	var e := Vector2(right_at(SILL),SILL)
	kit.slab("cf_plaster",[Vector2(0,HIGH),Vector2(WIDE,HIGH),Vector2(WIDE,HEAD),Vector2(0,HEAD)],0.,HIGH)
	kit.slab("cf_plaster",[Vector2(0,HEAD),b,a,Vector2(0,SILL)],0.,HIGH)
	kit.slab("cf_plaster",[c,Vector2(WIDE,HEAD),Vector2(WIDE,SILL),e],0.,HIGH)
	kit.punched("cf_plaster",0.,WIDE,0.,SILL,0.,[Rect2(.94,0.,3.5,SILL-.2)],HIGH)
	# 벽 두께: 세모 창의 네 옆면
	for s: Array in [[a,b],[b,c],[c,e],[e,a]]:
		var q := [kit.p(s[0].x,s[0].y,0.),kit.p(s[1].x,s[1].y,0.),kit.p(s[1].x,s[1].y,.34),kit.p(s[0].x,s[0].y,.34)]
		plaza.quad("cf_plaster",q,[Vector2(0,.3),Vector2(s[0].distance_to(s[1]),.3),Vector2(s[0].distance_to(s[1]),.64),Vector2(0,.64)])
	kit.flank("pz_plaster",0.,0.,HIGH,0.,8.,-1.)
	kit.flank("pz_plaster",WIDE,0.,HIGH,0.,8.,1.)
	# 밑단의 돌
	for s: Array in [[-.02,.94],[4.44,WIDE+.02]]: kit.box("pz_step",s[0],s[1],0.,.24,-.05,.04)

func high_window() -> void:
	# 창을 두른 틀, 앞을 가로지르는 큰 나무, 문 위의 인방
	kit.beam("cf_frame",kit.p(left_at(SILL)+.04,SILL,.02),kit.p(left_at(HEAD)+.04,HEAD,.02),.11,.16)
	kit.box("cf_frame",.72,5.05,HEAD-.05,HEAD+.08,-.07,.12)
	kit.beam("cf_beam",kit.p(2.30,.02,-.07),kit.p(5.24,5.92,-.07),.40,.24)
	kit.box("cf_beam",.80,4.58,SILL-.24,SILL+.02,-.10,.16)
	# 널살: 가로대 셋 앞에 세로로 선다
	for y: float in [3.12,3.92,4.72]: kit.box("cf_slat",left_at(y)-.02,right_at(y)+.1,y-.035,y+.035,.115,.165)
	var u := .93
	while u<4.95:
		var low := SILL
		if u<left_at(SILL): low = 2.25+(1.125-u)/.3125*3.125
		if u>right_at(SILL): low = 2.25+(u-3.34)/1.566*3.125
		if HEAD-low>.12: kit.box("cf_slat",u-.026,u+.026,low,HEAD,.01,.115)
		u += .162

func porch() -> void:
	kit.flat("cf_hex",.94,4.44,-.02,BACK,.02)
	kit.box("pz_step",.90,4.48,-.02,.035,-.10,-.02)
	kit.flat("cf_slat",.94,4.44,0.,BACK,SILL-.22,true)
	kit.flank("cf_board",.94,0.,SILL-.2,0.,BACK,1.)
	kit.flank("cf_board",4.44,0.,SILL-.2,0.,BACK,-1.)
	kit.punched("cf_board",.94,4.44,0.,SILL-.2,BACK,[DOOR,PANE],2.5)
	for u: float in [.97,4.41]: kit.box("cf_frame",u-.06,u+.06,0.,SILL-.22,-.03,.09)
	kit.box("cf_frame",.94,4.44,.02,.16,BACK-.03,BACK+.01)
	# 창: 두 짝 미닫이와 두꺼운 창턱
	kit.casing("cf_frame",PANE,BACK,Vector2i(1,1),.075,.15)
	for i in 2: kit.casing("cf_slat",Rect2(PANE.position.x+.07+i*.775,PANE.position.y+.07,.805,PANE.size.y-.14),BACK+.012+i*.03,Vector2i(1,1) if i else Vector2i(1,1),.045,.03)
	kit.box("cf_slat",PANE.position.x-.1,PANE.end.x+.1,PANE.position.y-.05,PANE.position.y+.01,BACK-.20,BACK+.05)
	for u: float in [PANE.position.x+.1,PANE.end.x-.1]: kit.beam("cf_frame",kit.p(u,PANE.position.y-.24,BACK-.02),kit.p(u,PANE.position.y-.05,BACK-.16),.045,.05)
	# 문: 문틀, 아홉 칸 유리, 아래는 널을 파낸 판, 놋쇠 손잡이
	kit.casing("cf_frame",DOOR,BACK,Vector2i(1,1),.07,.18)
	var leaf := Rect2(DOOR.position.x+.07,DOOR.position.y+.02,DOOR.size.x-.14,DOOR.size.y-.09)
	kit.casing("cf_red",Rect2(leaf.position+Vector2(0,.62),leaf.size-Vector2(0,.62)),BACK+.03,Vector2i(3,3),.095,.05)
	kit.box("cf_red",leaf.position.x,leaf.end.x,leaf.position.y,leaf.position.y+.64,BACK+.02,BACK+.05)
	for r: Array in [[.06,.10,.10,.54],[.74,.78,.10,.54],[.06,.78,.10,.14],[.06,.78,.50,.54]]: kit.box("cf_red",leaf.position.x+r[0],leaf.position.x+r[1],leaf.position.y+r[2],leaf.position.y+r[3],BACK-.005,BACK+.025)
	kit.box("cf_brass",leaf.position.x,leaf.end.x,leaf.position.y,leaf.position.y+.075,BACK-.004,BACK+.02)
	var h: float = leaf.end.x-.05
	plaza.pole("cf_brass",kit.p(h,.86,BACK-.075),kit.p(h,1.24,BACK-.075),.013,8)
	for y: float in [.9,1.2]: plaza.pole("cf_brass",kit.p(h,y,BACK-.075),kit.p(h,y,BACK+.02),.009,6)
	kit.card("cf_open",leaf.position.x+.42,1.33,BACK-.022)
	# 현관 등
	lamp(kit.p(2.32,SILL-.22,.36),.14)
	town.lamp(kit.p(2.32,1.95,.12),"ffb45e",3.2,4.6)
	town.lamp(kit.p(2.5,2.0,-.75),"ffb866",1.7,4.4)

# 놋쇠 줄에 매단 젖빛 알전구
func lamp(q: Vector3,drop: float) -> void:
	plaza.pole("cf_iron",q,q+Vector3.DOWN*drop,.006,5)
	kit.turn("cf_brass",q+Vector3.DOWN*drop,[[0.,.02],[-.03,.05]],12)
	kit.turn("cf_bulb",q+Vector3.DOWN*drop,[[-.02,.05],[-.06,.085],[-.11,.09],[-.16,.06],[-.18,.0]],12)

func signs() -> void:
	# 처마 밑 판에 돋을새김한 이름
	kit.box("cf_frame",1.0,3.06,2.09,2.50,-.17,-.11)
	for y: float in [2.09,2.50]: kit.box("cf_brass",.98,3.08,y-.012,y+.012,-.185,-.105)
	for i in 5: kit.card("cf_name" if i==4 else "cf_name_side",2.03,2.123,-.174-i*.005)
	# 오른쪽 벽에서 내민 세모 등 간판
	var s: Vector2 = town.extent("cf_mark")
	var o: Vector3 = kit.p(4.98,2.62,-.42)
	for f: float in [-1.,1.]:
		var r: Vector3 = -kit.deep*f
		town.face("cf_mark",o-r*s.x*.5+kit.right*.05*f+Vector3.UP*s.y,r,Vector3.DOWN,s)
	for q: Array in [[Vector2(-.375,.0),Vector2(.375,0)],[Vector2(-.375,0),Vector2(0,s.y)],[Vector2(.375,0),Vector2(0,s.y)]]:
		kit.beam("cf_frame",o+kit.deep*q[0].x+Vector3.UP*q[0].y,o+kit.deep*q[1].x+Vector3.UP*q[1].y,.125,.03)
	plaza.pole("cf_iron",kit.p(4.98,2.62+s.y+.05,.0),kit.p(4.98,2.62+s.y+.05,-.50),.014,6)
	plaza.pole("cf_iron",kit.p(4.98,2.62+s.y+.05,-.42),kit.p(4.98,2.62+s.y-.03,-.42),.010,6)
	plaza.pole("cf_iron",kit.p(4.98,2.95,.0),kit.p(4.98,2.62+s.y+.05,-.30),.010,6)
	town.lamp(kit.p(4.98,2.8,-.62),"ffc27c",.8,2.6)
	# 차림표: 틀이 있는 판을 벽에 걸고 위에 작은 갓
	kit.box("cf_frame",4.70,5.30,1.16,1.95,-.05,.0)
	kit.card("cf_menu",5.0,1.18,-.054)
	kit.beam("cf_slat",kit.p(4.64,1.99,-.07),kit.p(5.36,1.99,-.07),.03,.18)

func roof() -> void:
	const RIDGE := 7.5
	const LIP := -.62
	const EAVE := 5.86
	var x0 := -.16
	var x1 := WIDE+.22
	var rise := (RIDGE-EAVE)/(4.-LIP)
	for s: float in [1.,-1.]:
		var lip := LIP if s>0. else 8.-LIP
		var a: float = x0 if s>0. else x1
		var b: float = x1 if s>0. else x0
		var long := Vector2(4.-LIP,RIDGE-EAVE).length()
		plaza.quad("rm_tile",[kit.p(a,RIDGE,4.),kit.p(b,RIDGE,4.),kit.p(b,EAVE,lip),kit.p(a,EAVE,lip)],[Vector2(0,0),Vector2(absf(x1-x0),0),Vector2(absf(x1-x0),long),Vector2(0,long)])
	var w := x1-x0
	town.face("rm_tile_end",kit.p(x0,EAVE+.05,LIP-.012),kit.right,Vector3.DOWN,Vector2(w,.156))
	kit.box("cf_slat",x0,x1,EAVE-.17,EAVE-.05,LIP,LIP+.035)
	plaza.quad("rm_eave",[kit.p(x0,EAVE-.07,LIP),kit.p(x1,EAVE-.07,LIP),kit.p(x1,EAVE-.07+rise*.75,LIP+.75),kit.p(x0,EAVE-.07+rise*.75,LIP+.75)],[Vector2(0,0),Vector2(w,0),Vector2(w,.8),Vector2(0,.8)])
	var u := x0+.12
	while u<x1:      # 서까래
		kit.beam("cf_slat",kit.p(u,EAVE-.12,LIP+.05),kit.p(u,EAVE-.12+rise*.72,LIP+.77),.055,.075)
		u += .30
	for q: float in [x0,x1]: kit.beam("cf_frame",kit.p(q,EAVE-.02,LIP),kit.p(q,RIDGE-.02,4.),.045,.20)
	for i in 3: kit.box("rm_tile",x0-.03,x1+.03,RIDGE-.02+i*.07,RIDGE+.05+i*.07,3.86+i*.03,4.14-i*.03)
	for q: float in [0.,WIDE]: plaza.quad("pz_plaster",[kit.p(q,RIDGE-.05,4.),kit.p(q,RIDGE-.05,4.001),kit.p(q,HIGH,8.),kit.p(q,HIGH,0.)],[Vector2(4,0),Vector2(4,0),Vector2(8,1.5),Vector2(0,1.5)])

# ---- 안: 바깥 빛을 받지 않게 광장 묶음 밖에 따로 세운다
func room() -> void:
	var was: Array = [town.stage,town.bins]
	var home := Node3D.new()
	home.name = "CafeRoom"
	town.street.add_child(home)
	town.stage = home
	town.bins = {}
	down()
	up()
	town.pack()
	kit.glass([Vector2(left_at(HEAD),HEAD),Vector2(right_at(HEAD),HEAD),Vector2(right_at(SILL),SILL),Vector2(left_at(SILL),SILL)],.24,home)
	kit.glass([Vector2(PANE.position.x,PANE.end.y),PANE.end,Vector2(PANE.end.x,PANE.position.y),PANE.position],BACK+.028,home)
	kit.glass([Vector2(DOOR.position.x,DOOR.end.y),DOOR.end,Vector2(DOOR.end.x,.7),Vector2(DOOR.position.x,.7)],BACK+.034,home)
	town.stage = was[0]
	town.bins = was[1]

func down() -> void:
	const A := BACK+.06
	const B := 4.1
	kit.flat("cf_check",.3,5.3,A,B,.03)
	kit.flat("cf_warm",.3,5.3,A,B,2.28,true)
	for d: float in [1.5,2.5,3.5]: kit.box("cf_frame",.3,5.3,2.16,2.28,d-.06,d+.06)
	kit.flank("cf_warm",.3,.03,2.28,A,B,1.)
	kit.flank("cf_warm",5.3,.03,2.28,A,B,-1.)
	kit.punched("cf_board",.3,5.3,.03,2.28,A,[DOOR,PANE],2.5)
	town.face("cf_back",kit.p(.3,2.28,B),kit.right,Vector3.DOWN,Vector2(5.,2.25))
	# 뒤 선반 두 줄: 병과 잔
	for y: float in [1.30,1.66]:
		kit.box("cf_slat",1.35,4.05,y-.03,y,B-.24,B)
		for i in 15:
			if (i*7+int(y*10))%5==0: continue
			if y<1.5: kit.card("kr_cup%d"%((i*3)%4),1.5+i*.172,y,B-.14)
			else: kit.card("rb_bottle%d"%((i*3+i/4)%5),1.5+i*.172,y,B-.14)
	# 카운터: 널을 댄 앞판, 두꺼운 상판, 놋쇠 발걸이, 붉은 의자
	kit.box("cf_red",.9,4.5,.03,.98,2.62,3.05)
	var u := .98
	while u<4.5:
		kit.box("cf_frame",u-.02,u+.02,.12,.94,2.59,2.63)
		u += .30
	kit.box("cf_beam",.82,4.58,.98,1.04,2.48,3.12)
	plaza.pole("cf_brass",kit.p(.9,.22,2.46),kit.p(4.5,.22,2.46),.018,8)
	for x: float in [1.35,2.05,2.75,3.45,4.15]:
		kit.turn("cf_velvet",kit.p(x,.70,2.18),[[.07,0.],[.065,.13],[.04,.17],[0.,.165],[-.01,.0]],14)
		kit.turn("cf_brass",kit.p(x,.03,2.18),[[.66,.022],[.05,.022],[.03,.15],[0.,.16]],10)
	for i in 3: kit.card("ut_siphon%d"%(i%2),2.55+i*.62,1.04,2.80)
	for x: float in [1.7,2.35,3.95]: kit.card("kr_cup1",x,1.04,2.66)
	# 창가 자리: 둥근 탁자와 의자 둘
	kit.turn("cf_beam",kit.p(3.42,.70,1.38),[[.035,0.],[.034,.32],[0.,.32],[0.,.0]],18)
	kit.turn("cf_iron",kit.p(3.42,.03,1.38),[[.67,.03],[.05,.03],[.0,.22]],10)
	kit.card("kr_cup0",3.33,.735,1.34)
	kit.card("kr_cup2",3.58,.735,1.44)
	for s: float in [-1.,1.]: chair(3.42+s*.58,.03,1.42,s)
	for x: float in [1.62,2.62,3.62]: shade(kit.p(x,2.28,2.72),.42,.15)
	shade(kit.p(3.42,2.28,1.38),.40,.15)
	town.lamp(kit.p(2.1,1.72,2.35),"ffb765",2.4,3.6)
	town.lamp(kit.p(3.6,1.70,2.35),"ffb765",2.2,3.4)
	town.lamp(kit.p(3.42,1.62,1.36),"ffbd70",1.3,2.4)

func chair(u: float,y: float,d: float,s: float) -> void:
	for q: Vector2 in [Vector2(-.17,-.17),Vector2(.17,-.17),Vector2(-.17,.17),Vector2(.17,.17)]:
		var tall := .92 if q.x*s>0. else .44
		kit.box("cf_frame",u+q.x-.018,u+q.x+.018,y,y+tall,d+q.y-.018,d+q.y+.018)
	kit.box("cf_velvet",u-.2,u+.2,y+.42,y+.48,d-.2,d+.2)
	kit.box("cf_velvet",u+s*.17-.022,u+s*.17+.022,y+.60,y+.90,d-.17,d+.17)

# 초록 갓등
func shade(q: Vector3,drop: float,wide: float) -> void:
	plaza.pole("cf_iron",q,q+Vector3.DOWN*drop,.005,5)
	kit.turn("cf_shade",q+Vector3.DOWN*drop,[[.03,.02],[.0,.05],[-.05,wide*.8],[-.09,wide]],14)
	kit.turn("cf_bulb",q+Vector3.DOWN*(drop+.05),[[.0,.045],[-.05,.05],[-.08,.0]],10)

func up() -> void:
	const A := .30
	const B := 3.3
	const F := 2.42
	kit.flat("cf_beam",.4,5.3,A,B,F)
	kit.flat("cf_warm",.4,5.3,A,B,5.42,true)
	for u: float in [1.1,2.1,3.1,4.1,5.1]: kit.box("cf_frame",u-.06,u+.06,5.26,5.42,A,B)
	kit.flank("cf_warm",.4,F,5.42,A,B,1.)
	kit.flank("cf_warm",5.3,F,5.42,A,B,-1.)
	town.face("cf_loft",kit.p(.4,5.42,B),kit.right,Vector3.DOWN,Vector2(4.9,3.))
	# 창가 난간과 마주 앉는 자리
	kit.box("cf_beam",.8,4.4,F+.82,F+.87,.50,.62)
	for u: float in [1.2,1.8,2.4,3.0,3.6,4.2]: kit.box("cf_frame",u-.02,u+.02,F,F+.82,.54,.58)
	for u: float in [1.7,3.5]:
		kit.box("cf_beam",u-.34,u+.34,F+.68,F+.72,1.1,1.75)
		kit.turn("cf_iron",kit.p(u,F,1.42),[[.68,.03],[.05,.03],[0.,.2]],10)
		chair(u-.6,F,1.42,-1.)
		chair(u+.6,F,1.42,1.)
		shade(kit.p(u,5.26,1.35),.72,.20)
		town.lamp(kit.p(u,4.05,1.5),"ffb765",3.6,4.2)
	kit.turn("ot_pot_glaze",kit.p(2.62,F,1.0),[[.34,.17],[.32,.17],[0.,.12]],14)
