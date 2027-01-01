extends "res://pixel/QuietPark.gd"
# 전철 보는 자리(QuietLife.gd 가 부른다). 벽돌집 앞길의 흰 난간을 선로 쪽으로 2 m 내밀어 헌 침목을 깐 작은 마루.
# 역에서 일하던 할아버지가 물러난 역 이름판과 신호등을 얻어다 놓았고, 저녁마다 손자와 나와 전철을 센다.
# u 는 난간을 따라 동쪽, d 는 집 쪽. 선로는 앞(-d)으로 7 m, 3 m 아래.
const O_E := Vector3(-54.48,0.,-30.28)
const WAY_E := .2632
const LONG_E := 6.0
const OUT_E := 1.90
const FL_E := 3.50
static func covers(x: float,z: float) -> bool:      # 마루를 뚫고 올라오던 풀
	var q := Vector2(x-O_E.x,z-O_E.z)
	var u := q.dot(Vector2(cos(WAY_E),-sin(WAY_E)))
	var d := q.dot(Vector2(-sin(WAY_E),-cos(WAY_E)))
	return u>-.3 and u<LONG_E+.3 and d<.5 and d>-OUT_E-.3
static func step_e(x: float,z: float) -> float:
	var q := Vector2(x-O_E.x,z-O_E.z)
	var u := q.dot(Vector2(cos(WAY_E),-sin(WAY_E)))
	var d := q.dot(Vector2(-sin(WAY_E),-cos(WAY_E)))
	if u<-.05 or u>LONG_E+.05 or d>.14 or d<-OUT_E-.3: return NAN
	return FL_E if d>-OUT_E+.06 and u>.08 and u<LONG_E-.08 else -INF

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 2121
	start(life.village,Vector3.ZERO,0.)
	var node := Node3D.new()
	node.name = "seat"
	var was: Array = [town.stage,town.bins]
	was[0].add_child(node)
	town.stage = node
	town.bins = {}
	home_e()
	deck_e()
	rail_e()
	relics_e()
	rest_e()
	town.pack()
	town.stage = was[0]
	town.bins = was[1]
	for title: String in leaf_p: life.quiet.scatter(title,leaf_p[title],false)
func home_e() -> void: kit.stand(O_E,WAY_E)

func deck_e() -> void:
	var n := 2
	for i in n:
		var a := LONG_E*i/n
		var b := LONG_E*(i+1)/n
		for s: float in [1.,-1.]:
			var v := [kit.p(a,FL_E,.14),kit.p(b,FL_E,.14),kit.p(b,FL_E,-OUT_E-.08),kit.p(a,FL_E,-OUT_E-.08)]
			if s<0.: v = [kit.p(b,FL_E-.14,.14),kit.p(a,FL_E-.14,.14),kit.p(a,FL_E-.14,-OUT_E-.08),kit.p(b,FL_E-.14,-OUT_E-.08)]
			kit.quad("rt_deck",v,[Vector2(0,0),Vector2(b-a,0),Vector2(b-a,2.12),Vector2(0,2.12)])
	kit.box("wb_pine",-.04,LONG_E+.04,FL_E-.16,FL_E-.01,-OUT_E-.13,-OUT_E-.07)
	kit.box("wb_pine",-.04,LONG_E+.04,FL_E-.34,FL_E+.004,.13,.17)
	for u: float in [-.05,LONG_E]: kit.box("wb_pine",u,u+.05,FL_E-.16,FL_E-.005,-OUT_E-.1,.15)
	# 헌 레일로 받친 다리
	for u: float in [.35,LONG_E*.5,LONG_E-.35]:
		kit.box("rl_steel",u-.05,u+.05,.4,FL_E-.16,-OUT_E+.10,-OUT_E+.20)
		kit.beam("rl_steel",kit.p(u,1.9,.3),kit.p(u,FL_E-.22,-OUT_E+.15),.07,.07)
	kit.box("rl_steel",.1,LONG_E-.1,FL_E-.28,FL_E-.15,-OUT_E+.08,-OUT_E+.22)

# 흰 난간은 그대로 이어져 밖으로 돌아 나간다. 아이가 있으니 사이에 철망을 쳤고, 위에는 팔을 걸 널을 얹었다
func rail_e() -> void:
	var ps := [[0.,.0],[0.,-OUT_E],[LONG_E*.5,-OUT_E],[LONG_E,-OUT_E],[LONG_E,.0]]
	var w := ps.map(func(k: Array) -> Vector3: return kit.p(k[0],FL_E,k[1]))
	load("res://pixel/Kit.gd").new().on(town).fence("fr_tube",w,1.05,1.5)
	for i in w.size()-1:
		var a: Vector3 = w[i]
		var b: Vector3 = w[i+1]
		var long := a.distance_to(b)
		for s: float in [1.,-1.]:
			var p: Vector3 = a if s>0. else b
			town.face("rt_net",p+Vector3.UP*.90,(b-a).normalized()*s,Vector3.DOWN,Vector2(long,.80),Vector2.ZERO,null,Vector2i.ONE)
	kit.box("wb_pine",.02,LONG_E-.02,FL_E+1.04,FL_E+1.08,-OUT_E-.11,-OUT_E+.13)

# 역에서 물러난 것들
func relics_e() -> void:
	# 이름판: 서쪽 끝에 길 쪽을 보고 선다. 작은 지붕 밑에 승강장 등
	go(kit.p(.16,0.,-.18),-kit.deep)
	var y := FL_E
	for s: float in [.06,1.60]: kit.box("rl_steel",s-.035,s+.035,y-.1,y+2.25,-.0,.07)
	for k: float in [1.,-1.]:
		if k>0.: go(kit.p(0.,0.,.0),kit.right)
		else: go(kit.p(1.66,0.,.07),-kit.right)
		board("rt_name",Rect2(.08,y+.98,1.50,.94),-.012)
	home_e()
	go(kit.p(.16,0.,-.18),-kit.deep)
	kit.box("bw_dark",.06,1.60,y+.96,y+1.94,.0,.07)
	for s: float in [1.,-1.]:
		var v := [kit.p(-.12,y+2.38,.035),kit.p(1.78,y+2.38,.035),kit.p(1.78,y+2.22,.035-.34*s),kit.p(-.12,y+2.22,.035-.34*s)]
		if s<0.: v = [v[1],v[0],v[3],v[2]]
		kit.quad("pk_tin",v,[Vector2(0,0),Vector2(1.9,0),Vector2(1.9,.38),Vector2(0,.38)])
		kit.quad("wb_pine",[v[1]+Vector3.DOWN*.02,v[0]+Vector3.DOWN*.02,v[3]+Vector3.DOWN*.02,v[2]+Vector3.DOWN*.02],[Vector2(0,0),Vector2(1.9,0),Vector2(1.9,.38),Vector2(0,.38)])
	kit.turn("gk_paint1",kit.p(.83,y+2.10,-.20),[[.12,.0],[.10,.05],[.03,.12],[.0,.13]],10)
	kit.turn("br_globe",kit.p(.83,y+2.06,-.20),[[.05,.0],[.04,.03],[.0,.04],[-.03,.0]],8)
	town.lamp(kit.p(.83,y+1.95,-.34),"ffd29a",1.5,3.6)
	home_e()
	# 동쪽 모퉁이의 낡은 신호등. 아직 불이 들어온다
	var o: Vector3 = kit.p(LONG_E-.24,FL_E,-OUT_E+.26)
	kit.turn("hu_conc",o,[[.12,.0],[.12,.15],[.0,.18]],10)
	kit.turn("rl_steel",o,[[2.0,.0],[2.0,.045],[.1,.05]],9)
	go(Vector3(o.x,0.,o.z),(kit.right-kit.deep*.9).normalized())
	signal_(FL_E+1.96)
	home_e()
func signal_(y: float) -> void:
	kit.box("bw_dark",-.15,.15,y,y+.66,-.10,.10)
	for k: Array in [["rt_red",.46],["rt_green",.18]]:
		for side: float in [1.,-1.]:
			for i in 8:      # 둥근 유리와 그 위의 챙
				var a := TAU*i/8.
				var b := TAU*(i+1)/8.
				var c := Vector2(0.,y+k[1])
				var v := [kit.p(c.x+sin(a)*.0,c.y,-.108*side),kit.p(sin(a)*.085*side,c.y+cos(a)*.085,-.108*side),kit.p(sin(b)*.085*side,c.y+cos(b)*.085,-.108*side)]
				kit._tri(k[0],v,[Vector2(.125,.125),Vector2(.125+sin(a)*.1,.125-cos(a)*.1),Vector2(.125+sin(b)*.1,.125-cos(b)*.1)],-kit.deep*side)
			kit.beam("bw_dark",kit.p(-.10,y+k[1]+.10,-.16*side),kit.p(.10,y+k[1]+.10,-.16*side),.015,.12)

func rest_e() -> void:
	var y := FL_E
	# 긴 의자: 할아버지 자리. 옆에 보온병과 주먹밥
	kit.box("wb_pine",1.35,3.05,y+.40,y+.45,-1.18,-.80)
	for u: float in [1.48,2.88]: kit.box("wb_pine",u-.04,u+.04,y,y+.40,-1.14,-.84)
	kit.box("wb_pine",1.50,2.86,y+.14,y+.19,-1.01,-.97)
	kit.box("br_plaid",1.62,2.10,y+.45,y+.475,-1.16,-.82)
	var b: Vector3 = kit.p(2.62,y+.45,-.98)
	kit.turn("rt_flask",b,[[.30,.0],[.30,.03],[.25,.045],[.24,.05],[.0,.05]],12)
	kit.turn("pz_ivory",kit.p(2.45,y+.45,-1.06),[[.06,.035],[.0,.028]],10)
	kit.box("rt_rice",2.74,2.98,y+.45,y+.462,-1.12,-.86)
	for k: Array in [[2.82,-1.03],[2.90,-.93]]: kit.turn("pz_ivory",kit.p(k[0],y+.46,k[1]),[[.075,.0],[.055,.03],[.0,.045]],7)
	life.later.append(["rt_gramp_point",kit.p(1.86,y,-.98),WAY_E])
	# 발판과 손자. 난간 널 위에는 나무 전철
	kit.box("wb_pine",3.42,4.06,y+.18,y+.22,-1.78,-1.40)
	for u: float in [3.46,3.98]: kit.box("wb_pine",u,u+.05,y,y+.18,-1.76,-1.42)
	life.later.append(["rt_boy_wave",kit.p(3.74,y+.22,-1.58),WAY_E])
	for i in 3:
		var a := 4.28+i*.43
		for s: float in [1.,-1.]:
			if s>0.: board("rt_toy",Rect2(a,y+1.105,.40,.135),-OUT_E-.05)
			else: town.face("rt_toy",kit.p(a+.40,y+1.24,-OUT_E+.05),-kit.right,Vector3.DOWN,Vector2(.40,.135),Vector2.ZERO,null,Vector2i.ONE,true)
		kit.box("pz_ivory",a,a+.40,y+1.235,y+1.25,-OUT_E-.05,-OUT_E+.05)
		for e: float in [a,a+.40]: kit.flank("rt_toy",e,y+1.11,y+1.24,-OUT_E-.05,-OUT_E+.05,-1. if e==a else 1.)
		for u: float in [.08,.32]: kit.beam("pk_tire",kit.p(a+u,y+1.10,-OUT_E-.055),kit.p(a+u,y+1.10,-OUT_E+.055),.045,.045)
	# 손자가 센 전철, 시간표. 난간 안쪽을 본다
	go(kit.p(5.62,0.,-OUT_E+.16),-kit.right)
	board("rt_tally",Rect2(.0,y+.12,.62,.763),-.02)
	kit.box("bw_dark",.0,.62,y+.12,y+.883,-.015,.01)
	board("rt_times",Rect2(2.62,y+.34,.62,.40),-.02)
	kit.box("bw_dark",2.62,3.24,y+.34,y+.74,-.015,.01)
	home_e()
	# 동쪽 끝: 타고 온 세발자전거 크기의 작은 자전거, 가꾸는 꽃
	bike(kit.p(5.15,y,-.62),kit.right*.3-kit.deep,3)
	for k: Array in [[.38,-OUT_E+.25,0],[.72,-OUT_E+.22,2],[1.05,-OUT_E+.25,1],[5.72,-.22,0],[5.70,-.56,2]]:
		var g: Vector3 = kit.p(k[0],y,k[1])
		kit.turn("ot_pot_clay",g,[[.19,.10],[.19,.125],[.15,.125],[.14,.11],[.0,.08]],10)
		for s: float in [.0,PI*.5]:
			var m: MeshInstance3D = town.loose("br_flower%d"%k[2],g+Vector3.UP*.15,false)
			m.rotation.y = s+dice.randf()
