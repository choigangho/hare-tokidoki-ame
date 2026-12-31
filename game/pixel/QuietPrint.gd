extends "res://pixel/QuietRadio.gd"
# 판화 작업실(옛 B2361 자리, QuietLife.gd 가 부른다). 바닥이 길보다 한 길 낮아서, 난간에 기대면 큰 창으로 일하는 데가 내려다보인다.
# 바다 쪽 창 앞 줄에 찍은 것을 널어 말린다. 그림은 모두 이 비탈의 풍경이다. 문으로 들어 나무 계단을 내려가면 압착기 앞이다. 쪽빛 하나로 모았다.
const P_ := Vector3(-103.0,0.,-68.5)
const TURN_P := PI+.12
const LONG_P := 8.8
const DEEP_P := 4.6
const FL_P := 18.05
const SILL := 19.72      # 문지방
const HIGH_P := 21.62      # 길 쪽 벽 꼭대기. 바다 쪽은 LOW_P
const LOW_P := 21.05
const BIG_P := Rect2(.65,19.50,5.75,1.72)
const DOOR_P := Rect2(7.33,SILL,1.0,1.74)
const SEA_P := [Rect2(.5,19.05,1.7,1.55),Rect2(2.45,19.05,1.7,1.55),Rect2(4.40,19.05,1.7,1.55)]
const STEP_P := Vector2(.62,2.30)      # 안쪽 계단이 차지한 d

static func local(x: float,z: float) -> Vector2:
	var a := x-P_.x
	var b := z-P_.z
	return Vector2(a*cos(TURN_P)-b*sin(TURN_P),-a*sin(TURN_P)-b*cos(TURN_P))
static func tread(d: float) -> float: return SILL-(SILL-FL_P)*minf(6.,floorf((d-STEP_P.x)/.28)+1.)/6. if d>STEP_P.x else SILL
static func walk_y(u: float,d: float,x: float) -> float:
	if u>7.42 and u<8.26:
		if d<.10: return lerpf(Lane_.road(x),SILL,clampf((d+.75)/.4,0.,1.))
		if d<DEEP_P-.25: return tread(d)
	if u>.22 and d>.24 and d<DEEP_P-.25 and (u<7.16 or d>2.40 and u<LONG_P-.2): return FL_P
	return -INF
func top_(d: float) -> float: return lerpf(HIGH_P,LOW_P,d/DEEP_P)

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 2361
	start(life.village,P_,TURN_P)
	shell_p()
	roof_p()
	entry()
	press_p()
	drying()
	corner_p()

func wedge(title: String,u: float,y0: float,face: float) -> void:      # 위가 비스듬한 옆벽
	var q := [kit.p(u,top_(0.),0.),kit.p(u,top_(DEEP_P),DEEP_P),kit.p(u,y0,DEEP_P),kit.p(u,y0,0.)]
	var t := [Vector2(0,-top_(0.)),Vector2(DEEP_P,-top_(DEEP_P)),Vector2(DEEP_P,-y0),Vector2(0,-y0)]
	if face<0.:
		q = [q[1],q[0],q[3],q[2]]
		t = [t[1],t[0],t[3],t[2]]
	kit.quad(title,q,t)

func shell_p() -> void:
	const IN := .10
	kit.punched("wp_wall",0.,LONG_P,18.6,HIGH_P,.0,[BIG_P,DOOR_P],HIGH_P)
	kit.punched("kh_char",0.,LONG_P,14.,18.6,.0,[],18.6)
	kit.punched("wp_wall",0.,LONG_P,FL_P,HIGH_P,IN,[BIG_P,DOOR_P],HIGH_P)
	for h: Rect2 in [BIG_P,DOOR_P]:
		for s: float in [1.,-1.]: kit.flank("wp_blue",h.position.x if s>0. else h.end.x,h.position.y,h.end.y,0.,IN,s)
		kit.flat("wp_blue",h.position.x,h.end.x,.0,IN,h.position.y)
	kit.box("wp_blue",-.02,LONG_P+.02,18.52,18.66,-.05,.0)
	for u: float in [0.,6.86,LONG_P]: kit.box("wp_blue",clampf(u-.065,0.,LONG_P-.13),clampf(u+.065,.13,LONG_P),18.66,HIGH_P,-.035,.0)
	for s: float in [-1.,1.]:
		var u := 0. if s<0. else LONG_P
		wedge("wp_wall",u,18.6,s)
		kit.flank("kh_char",u,14.,18.6,0.,DEEP_P,s)
		wedge("wp_wall",u-s*IN,FL_P,-s)
	kit.flat("wb_pine",0.,LONG_P,IN,DEEP_P,FL_P)
	# 바다 쪽: 안과 밖
	kit.punched("wp_wall",0.,LONG_P,FL_P,LOW_P+.1,DEEP_P-IN,SEA_P,LOW_P+.1)
	for h: Rect2 in SEA_P:
		kit.casing("wp_blue",h.grow(.03),DEEP_P-.06,Vector2i(3,2),.06,.12,.028)
		kit.box("wp_blue",h.position.x-.08,h.end.x+.08,h.position.y-.05,h.position.y,DEEP_P-.24,DEEP_P)
	go(kit.p(LONG_P,0.,DEEP_P),-kit.right)
	var out := SEA_P.map(func(h: Rect2) -> Rect2: return Rect2(LONG_P-h.end.x,h.position.y,h.size.x,h.size.y))
	kit.punched("wp_wall",0.,LONG_P,18.6,LOW_P,.0,out,LOW_P)
	kit.punched("kh_char",0.,LONG_P,14.,18.6,.0,[],18.6)
	kit.stand(P_,TURN_P)
	# 큰 창: 유리문은 양 끝으로 밀어 두었다
	kit.box("wp_blue",BIG_P.position.x-.07,BIG_P.end.x+.07,BIG_P.end.y,BIG_P.end.y+.09,-.05,.12)
	kit.box("wp_blue",BIG_P.position.x-.12,BIG_P.end.x+.12,BIG_P.position.y-.08,BIG_P.position.y,-.16,.14)
	for u: float in [BIG_P.position.x-.07,BIG_P.end.x]: kit.box("wp_blue",u,u+.07,BIG_P.position.y,BIG_P.end.y,-.05,.12)
	for k: Array in [[.66,.03],[.72,.07],[5.62,.03],[5.68,.07]]: kit.casing("wp_blue",Rect2(k[0],BIG_P.position.y,.72,BIG_P.size.y),k[1],Vector2i(1,3),.05,.035,.022)

func roof_p() -> void:      # 바다로 한쪽만 기운 지붕. 천장을 막지 않아 서까래가 보인다
	const A := -.35
	const Z := LONG_P+.35
	const F := -.62
	const B := DEEP_P+.45
	var hi := top_(F)
	var lo := top_(B)
	kit.quad("mw_tile",[kit.p(Z,hi+.13,F),kit.p(A,hi+.13,F),kit.p(A,lo+.13,B),kit.p(Z,lo+.13,B)],[Vector2(0,0),Vector2(Z-A,0),Vector2(Z-A,5.7),Vector2(0,5.7)])
	kit.quad("wb_pine",[kit.p(A,hi,F),kit.p(Z,hi,F),kit.p(Z,lo,B),kit.p(A,lo,B)],[Vector2(0,0),Vector2(Z-A,0),Vector2(Z-A,5.7),Vector2(0,5.7)])
	for s: Array in [[F,hi],[B,lo]]: kit.box("wp_blue",A,Z,s[1]-.03,s[1]+.15,s[0]-.02,s[0]+.02)
	for u: float in [A,Z]: kit.beam("wp_blue",kit.p(u,hi+.06,F),kit.p(u,lo+.06,B),.05,.18)
	for i in 14: kit.beam("cf_beam",kit.p(.05+i*(LONG_P-.1)/13.,hi-.045,F+.03),kit.p(.05+i*(LONG_P-.1)/13.,lo-.045,B-.03),.06,.09)
	for d: float in [1.45,3.0]: kit.beam("cf_beam",kit.p(0.1,top_(d)-.18,d),kit.p(LONG_P-.1,top_(d)-.18,d),.14,.12)

func entry() -> void:
	# 길에서 문까지 놓은 돌 하나
	kit.box("mw_cope",7.16,8.50,SILL-.55,SILL-.005,-.98,.02)
	for i in 6:      # 안쪽 나무 계단
		var y := tread(STEP_P.x+.28*i+.01)
		var d := STEP_P.x+.28*i
		if i<5: kit.box("wb_pine",7.33,8.34,y-.045,y,d-.02,d+.29)
		kit.box("cf_beam",7.33,8.34,y,y+.24,d-.01,d+.012)
	kit.box("wb_pine",7.33,8.34,SILL-.045,SILL,.02,STEP_P.x)
	for u: float in [7.29,8.38]: kit.beam("cf_beam",kit.p(u,SILL-.10,.45),kit.p(u,FL_P+.05,2.24),.05,.24)
	for k: Array in [[.55,SILL],[2.30,FL_P]]: stick("cf_beam",kit.p(7.25,k[1]-.2 if k[0]<1. else k[1],k[0]),kit.p(7.25,k[1]+.80,k[0]),.06)
	stick("cf_beam",kit.p(7.25,SILL+.78,.50),kit.p(7.25,FL_P+.78,2.34),.05)
	# 문: 옆으로 밀어 두고 쪽빛 천을 걸었다
	kit.box("wp_blue",DOOR_P.position.x-.08,DOOR_P.end.x+.08,DOOR_P.end.y,DOOR_P.end.y+.09,-.06,.12)
	for u: float in [DOOR_P.position.x-.08,DOOR_P.end.x]: kit.box("wp_blue",u,u+.08,SILL,DOOR_P.end.y,-.05,.12)
	stick("wv_pole",kit.p(7.30,21.43,-.10),kit.p(8.36,21.43,-.10),.028)
	hang_p("wp_noren",kit.p(7.83,21.445,-.10),1.,.05,.4)
	board("wp_sign",Rect2(5.05,21.29,1.10,.291),-.075)
	kit.box("wp_blue",5.02,6.18,21.27,21.60,-.07,-.005)
	# 문 옆에 내건 한 장
	board("wp_print1",Rect2(6.94+.0,20.30,.33,.424),-.055)
	kit.box("wp_blue",6.92,7.29,20.27,20.75,-.05,-.005)
	town.lamp(kit.p(7.4,21.25,-.75),"ffcf9c",.6,2.4)
	kit.turn("cf_bulb",kit.p(6.75,21.36,-.18),[[.12,.0],[.11,.05],[.02,.08],[.0,.0]],10)

func hang_p(title: String,o: Vector3,big: float,much: float,late: float) -> void:      # 위를 잡아 매단 종이나 천. 흔드는 것은 목욕탕의 tick 이 함께 한다
	var s: Vector2 = town.extent(title)*big
	var node := Node3D.new()
	town.stage.add_child(node)
	node.position = o
	node.rotation.y = TURN_P
	for k in 2:
		var part: MeshInstance3D = town.loose(title,Vector3.ZERO,false)
		part.reparent(node,false)
		part.position = Vector3(0,-s.y,-.004+.008*k)
		part.scale = Vector3.ONE*big
		part.rotation.y = PI*(1-k)
	life.bath.hung.append([node,much,late])

func roll_(title: String,a: Vector3,b: Vector3,r: float,n := 12) -> void:      # 옆으로 누운 원통
	var x := (b-a).normalized()
	var y := Vector3.UP
	var z := x.cross(y)
	for i in n:
		var p := (y*cos(TAU*i/n)+z*sin(TAU*i/n))*r
		var q := (y*cos(TAU*(i+1)/n)+z*sin(TAU*(i+1)/n))*r
		var w := a.distance_to(b)
		kit._tri(title,[a+p,b+p,b+q],[Vector2(0,i*.08),Vector2(w,i*.08),Vector2(w,i*.08+.08)],(p+q).normalized())
		kit._tri(title,[a+p,b+q,a+q],[Vector2(0,i*.08),Vector2(w,i*.08+.08),Vector2(0,i*.08+.08)],(p+q).normalized())
		for e: Array in [[a,p,q,-x],[b,p,q,x]]: kit._tri(title,[e[0],e[0]+p,e[0]+q],[Vector2(.1,.1),Vector2(.1,.0),Vector2(.2,.1)],e[3])

func press_p() -> void:
	const U0 := 3.05
	const U1 := 4.05
	const D := 2.15
	var y := FL_P
	for u: float in [U0,U1]:      # 무쇠 볼
		kit.box("wp_iron",u-.05,u+.05,y+.62,y+1.52,D-.17,D+.17)
		kit.box("wp_iron",u-.06,u+.06,y+1.50,y+1.60,D-.21,D+.21)
		for s: float in [-1.,1.]: kit.beam("wp_iron",kit.p(u,y+.66,D+s*.10),kit.p(u,y+.03,D+s*.52),.09,.09)
		kit.box("wp_iron",u-.06,u+.06,y,y+.06,D-.62,D+.62)
		kit.turn("cf_brass",kit.p(u,y+1.60,D),[[.16,.0],[.16,.035],[.03,.04],[.0,.07]],10)
	roll_("cf_iron",kit.p(U0+.05,y+1.16,D),kit.p(U1-.05,y+1.16,D),.155)
	roll_("cf_iron",kit.p(U0+.05,y+.75,D),kit.p(U1-.05,y+.75,D),.125)
	kit.box("cf_brass",U0+.05,U1-.05,y+1.40,y+1.46,D-.05,D+.05)
	# 판과 담요, 그 위의 막 나온 한 장
	kit.box("cf_iron",U0+.09,U1-.09,y+.885,y+.925,D-1.0,D+.78)
	kit.box("sl_ivory",U0+.12,U1-.12,y+.925,y+.965,D-.62,D+.60)
	town.face("wp_print0",kit.p(3.34,y+.969,D-.36),kit.right,-kit.deep,Vector2(.44,.56),Vector2.ZERO,null,Vector2i.ONE,true)
	for s: float in [-.85,.65]: roll_("cf_iron",kit.p(U0+.06,y+.84,D+s),kit.p(U1-.06,y+.84,D+s),.035,8)
	# 별 모양 손잡이
	var c: Vector3 = kit.p(U1+.17,y+1.10,D)
	stick("cf_iron",kit.p(U1,y+1.16,D),kit.p(U1+.22,y+1.10,D),.06)
	for i in 4:
		var a := PI*i/4.+.2
		var e: Vector3 = (kit.deep*cos(a)+Vector3.UP*sin(a))*.44
		stick("wp_iron",c-e,c+e,.032)
		for s: float in [-1.,1.]: stick("wb_pale",c+e*s*.80,c+e*s*1.02,.046)
	kit.turn("cf_brass",c+Vector3.DOWN*.04,[[.08,.0],[.08,.055],[.0,.055]],10)
	life.later.append(["wp_maker_wheel",kit.p(U1+.62,y,D),TURN_P-PI/2.])
	pendant(3.9,20.62,1.25,21.3,"ffcf8c",2.2,4.0)

func drying() -> void:
	var k := 0
	for w: Array in [[.35,6.55,3.95,20.78,9],[.35,2.75,1.05,21.02,4]]:      # 줄 하나는 바다 쪽 창 앞, 하나는 길 쪽
		stick("sl_ivory",kit.p(w[0]-.2,w[3],w[2]),kit.p(w[1]+.2,w[3],w[2]),.012)
		for i in w[4]:
			var u := lerpf(w[0]+.25,w[1]-.25,float(i)/(w[4]-1))+dice.randfn()*.03
			hang_p("wp_print%d"%((k*5+k/6)%6),kit.p(u,w[3]+.01,w[2]+.012),1.,.035,k*.7)
			for s: float in [-.13,.13]: kit.box("wb_pale",u+s-.012,u+s+.012,w[3]-.05,w[3]+.03,w[2]-.02,w[2]+.02)
			k += 1

func corner_p() -> void:
	var y := FL_P
	# 잉크를 개는 책상: 유리판, 고무 굴림대, 잉크 통
	kit.box("wb_pine",.35,2.15,y+.76,y+.82,1.75,2.55)
	for u: float in [.42,2.0]:
		for d: float in [1.82,2.42]: kit.box("wp_blue",u,u+.08,y,y+.76,d,d+.08)
	kit.box("wb_pine",.42,2.08,y+.24,y+.28,1.85,2.48)
	town.face("wp_slab",kit.p(.62,y+.828,2.36),kit.right,-kit.deep,Vector2(.86,.50),Vector2.ZERO,null,Vector2i.ONE,true)
	kit.box("sl_ivory",.60,1.50,y+.815,y+.826,1.84,2.38)
	roll_("wp_blue",kit.p(1.12,y+.875,1.98),kit.p(1.38,y+.875,2.02),.045,9)
	stick("wb_pale",kit.p(1.25,y+.88,2.0),kit.p(1.22,y+.94,1.80),.024)
	for i in 4: kit.turn("ot_tin",kit.p(1.68+.16*(i%3),y+.82,2.40-.17*floorf(i/3.)),[[.09,.0],[.09,.06],[.0,.06]],9)
	for i in 4: kit.turn(["wp_blue","cf_red","wp_iron","sl_ivory"][i],kit.p(1.68+.16*(i%3),y+.912,2.40-.17*floorf(i/3.)),[[.004,.0],[.004,.05]],9)
	for i in 5: kit.box("sl_ivory",.55+.01*(i%2),1.35+.012*(i%3),y+.285+i*.022,y+.304+i*.022,1.92,2.42)
	# 손 씻는 돌 수반: 바다 쪽 구석
	kit.box("kh_stone",6.42,7.12,y,y+.52,3.62,4.32)
	kit.box("kh_stone",6.36,7.18,y+.52,y+.70,3.56,3.66)
	kit.box("kh_stone",6.36,7.18,y+.52,y+.70,4.30,4.40)
	for u: float in [6.36,7.08]: kit.box("kh_stone",u,u+.10,y+.52,y+.70,3.66,4.30)
	kit.flat("wp_blue",6.46,7.08,3.66,4.30,y+.62)
	stick("cf_brass",kit.p(6.77,y+.95,4.48),kit.p(6.77,y+.95,4.18),.030)
	stick("cf_brass",kit.p(6.77,y+.95,4.19),kit.p(6.77,y+.86,4.19),.028)
	stick("cf_brass",kit.p(6.71,y+1.0,4.36),kit.p(6.83,y+1.0,4.36),.018)
	kit.box("sl_ivory",7.0,7.12,y+.70,y+.735,3.6,3.68)      # 비누
	# 앞치마와 수건
	kit.box("wp_blue",7.25,8.45,y+1.66,y+1.72,DEEP_P-.14,DEEP_P-.10)
	board("wp_apron",Rect2(7.35,y+.90,.47,.78),DEEP_P-.15)
	board("wp_apron",Rect2(7.93,y+.90,.47,.78),DEEP_P-.15)
	for u: float in [7.58,8.16]: stick("cf_brass",kit.p(u,y+1.67,DEEP_P-.10),kit.p(u,y+1.69,DEEP_P-.19),.018)
	# 창턱 아래의 판 서랍. 새긴 판을 모아 둔다
	kit.box("wp_blue",4.75,6.35,y,y+.80,.16,.72)
	for j in 4: kit.box("wb_pine",4.80,6.30,y+.06+j*.185,y+.215+j*.185,.715,.735)
	for j in 4:
		for u: float in [5.2,5.9]: kit.box("cf_brass",u-.04,u+.04,y+.13+j*.185,y+.145+j*.185,.735,.755)
	for i in 4: kit.box(["wb_pale","wb_pine"][i%2],4.95+.03*i,5.45+.02*i,y+.80+i*.03,y+.828+i*.03,.26,.62)
	town.face("wp_print3",kit.p(5.62,y+.803,.62),kit.right,-kit.deep,Vector2(.35,.45),Vector2.ZERO,null,Vector2i.ONE,true)
	pendant(1.3,20.45,2.1,21.25,"ffcf8c",.85,3.0)
