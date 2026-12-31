extends "res://pixel/QuietVacant.gd"
# 은퇴한 배 목수네(옛 B2360 자리, QuietLife.gd 가 부른다). 배에 칠하고 남은 청회색으로 덧칠한 단층집을 담에서 물려 짓고, 그 앞을 일터로 쓴다.
# 노인은 지금도 나무를 깎는다. 짧은 토막은 묶어 목욕탕에 땔감으로 보낸다. 두 집 사이 돌계단을 올라 왼쪽으로 든다.
const B_ := Vector3(-111.62,0.,-71.22)
const TURN_B := .131
const LONG_B := 9.35
const YARD := 20.86
const WALL_ := 2.90
const HEAD := 23.75
const SHOP_ := Rect2(3.65,20.95,2.95,1.92)      # 열어 둔 작업실

static func local(x: float,z: float) -> Vector2:
	var a := x-B_.x
	var b := z-B_.z
	return Vector2(a*cos(TURN_B)-b*sin(TURN_B),-a*sin(TURN_B)-b*cos(TURN_B))
static func deck_(u: float,d: float) -> float:
	return YARD if u>.1 and d>-.12 and d<WALL_ and (u<LONG_B-.1 or d>1.86) else -INF
static func climb(z: float) -> float:      # 두 집 사이의 돌계단(Midway1.gd 의 banks 가 놓은 일곱 단)
	var i := floorf((-72.31-z)/.40)
	return 19.10 if i<0. else 19.33+.235*minf(i,6.)

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 2360
	start(life.village,B_,TURN_B)
	floor__()
	house__()
	shed()
	bench()
	upturned()
	timber()

func floor__() -> void:
	spread("wb_floor",-.05,LONG_B+.32,-.20,WALL_,YARD)
	# 계단 쪽 끝을 막는 돌과 나지막한 난간. 들머리만 비어 있다
	go(kit.p(LONG_B+.30,0.,-.18),kit.deep)
	kit.punched("kh_stone",0.,WALL_+.2,18.9,YARD,.0,[],YARD)
	kit.stand(B_,TURN_B)
	for d: float in [-.08,.86,1.72]: stick("cf_beam",kit.p(LONG_B+.2,YARD-.05,d),kit.p(LONG_B+.2,YARD+.82,d),.07)
	for y: float in [.42,.78]: stick("cf_beam",kit.p(LONG_B+.2,YARD+y,-.10),kit.p(LONG_B+.2,YARD+y,1.75),.05)

func house__() -> void:
	const DEEP_ := 5.2
	const PANE := Rect2(7.25,21.72,1.65,1.12)
	const PANE2 := Rect2(.85,21.72,1.65,1.12)
	kit.stand(kit.p(0.,0.,WALL_),TURN_B)
	kit.punched("wb_board",0.,LONG_B,20.6,HEAD,.0,[SHOP_,PANE,PANE2],HEAD)
	kit.box("mw_cope",-.03,LONG_B+.03,20.5,20.93,-.05,.0)
	for u: float in [0.,3.55,6.70,LONG_B]: kit.box("cf_beam",clampf(u-.06,0.,LONG_B-.12),clampf(u+.06,.12,LONG_B),20.9,HEAD,-.035,.05)
	for h: Array in [[PANE,"wb_cur"],[PANE2,"of_drape1"]]:
		frame_(h[0])
		board(h[1],h[0],.14)
		kit.casing("cf_frame",h[0],.05,Vector2i(2,2),.05,.06,.024)
		town.lamp(kit.p(h[0].get_center().x,h[0].get_center().y,-.4),"ffc070",.45,1.8)
	# 작업실: 문을 밀어 두어 안이 들여다보인다
	kit.box("cf_beam",SHOP_.position.x-.06,SHOP_.end.x+.06,SHOP_.end.y,SHOP_.end.y+.10,-.05,.1)
	room(3.2,7.0,20.93,23.4,.12,2.7,[SHOP_],"kh_char","kh_char","wb_pine")
	board("wb_tools",Rect2(3.55,21.35,2.9,1.76),2.66)
	kit.box("wb_pine",3.3,6.9,21.52,21.58,2.15,2.68)
	for i in 7: kit.box(["cf_beam","wb_pale","wb_pine"][i%3],3.5+i*.44,3.5+i*.44+dice.randf_range(.12,.34),21.58,21.64+dice.randf()*.16,2.25,2.55)
	for i in 5: stick(["wb_pale","wb_pine"][i%2],kit.p(6.55+i*.07,20.95,1.6+i*.1),kit.p(6.72+i*.05,22.9-i*.13,1.9+i*.1),.05)
	pendant(5.75,22.85,1.25,23.4,"ffb45c",2.2,3.6)
	for i in 2: board("wv_door",Rect2(SHOP_.position.x+.02+i*.03,SHOP_.position.y,.72,SHOP_.size.y),.04+i*.035)
	# 옆과 뒤
	kit.flank("wb_board",LONG_B,20.4,HEAD,0.,DEEP_,1.)
	kit.flank("wb_board",0.,20.4,HEAD,0.,DEEP_,-1.)
	kit.quad("wb_board",[kit.p(LONG_B,HEAD,DEEP_),kit.p(0.,HEAD,DEEP_),kit.p(0.,20.2,DEEP_),kit.p(LONG_B,20.2,DEEP_)],[Vector2(0,0),Vector2(LONG_B,0),Vector2(LONG_B,3.5),Vector2(0,3.5)])
	var side := turned(LONG_B)
	for u: float in [0.,2.5,DEEP_-.12]: side.box("cf_beam",u,u+.12,20.8,HEAD,-.035,.0)
	var home_door := Rect2(.75,20.92,1.3,1.88)      # 살림집 문은 돌계단 쪽
	town.face("wv_door",side.p(home_door.position.x,home_door.end.y,-.02),side.right,Vector3.DOWN,home_door.size)
	side.casing("cf_beam",home_door.grow(.06),-.03,Vector2i.ONE,.08,.10)
	town.lamp(side.p(1.4,22.6,-.6),"ffb45c",1.1,3.2)
	kit.turn("cf_bulb",side.p(2.25,22.75,-.13),[[.14,.0],[.12,.07],[.02,.09],[.0,.0]],10)
	gable("mw_tile",0.,LONG_B,DEEP_,HEAD,25.2,.55,"wb_board")
	kit.pipe("mw_pipe",LONG_B-.15,-.08,20.9,HEAD-.1,.034)
	kit.stand(B_,TURN_B)

func shed() -> void:      # 일터를 덮은 덧지붕. 함석 한 장에 서까래만 걸쳤다
	const A := 3.05
	const Z := 8.85
	const HI := 23.42
	const LO := 22.92
	const FROM := .42
	kit.quad("hu_tin",[kit.p(A,HI,WALL_),kit.p(Z,HI,WALL_),kit.p(Z,LO,FROM),kit.p(A,LO,FROM)],[Vector2(0,0),Vector2(Z-A,0),Vector2(Z-A,2.55),Vector2(0,2.55)])
	kit.quad("wb_pine",[kit.p(A,LO-.03,FROM),kit.p(Z,LO-.03,FROM),kit.p(Z,HI-.03,WALL_),kit.p(A,HI-.03,WALL_)],[Vector2(0,0),Vector2(Z-A,0),Vector2(Z-A,2.55),Vector2(0,2.55)])
	for i in 9: kit.beam("cf_beam",kit.p(A+.1+i*(Z-A-.2)/8.,LO-.09,FROM+.02),kit.p(A+.1+i*(Z-A-.2)/8.,HI-.09,WALL_),.09,.055)
	kit.beam("cf_beam",kit.p(A-.08,LO-.16,.70),kit.p(Z+.08,LO-.16,.70),.13,.10)
	for u: float in [A+.12,(A+Z)*.5,Z-.12]:
		stick("cf_beam",kit.p(u,YARD-.02,.70),kit.p(u,LO-.2,.70),.105)
		kit.box("mw_cope",u-.13,u+.13,YARD-.05,YARD+.07,.57,.83)
		for s: float in [-1.,1.]: kit.beam("cf_beam",kit.p(u,LO-.62,.70),kit.p(u+s*.36,LO-.20,.70),.055,.055)
	pendant(4.62,22.60,1.35,23.05,"ffb860",2.4,4.2)

func bench() -> void:
	const TOP_ := YARD+.74
	kit.box("wb_pine",4.35,6.60,TOP_-.09,TOP_,1.18,1.62)
	for u: float in [4.55,6.32]:
		for d: float in [1.24,1.50]: kit.box("cf_beam",u,u+.09,YARD,TOP_-.09,d,d+.08)
		kit.box("cf_beam",u,u+.09,YARD+.16,YARD+.23,1.24,1.58)
	kit.box("wb_pale",4.20,6.75,TOP_,TOP_+.045,1.27,1.50)      # 깎고 있는 널
	kit.box("cf_beam",4.42,4.50,TOP_,TOP_+.08,1.26,1.52)
	kit.box("wb_pale",6.05,6.27,TOP_,TOP_+.07,1.53,1.60)
	for i in 4: kit.box(["cf_iron","wb_pale"][i%2],4.62+i*.10,4.65+i*.10,TOP_,TOP_+.022,1.53,1.61)
	life.later.append(["wb_elder_plane",kit.p(5.45,YARD,1.80),TURN_B])
	# 대팻밥
	for k: Array in [[4.75,1.05,1.],[5.5,.98,.8],[6.15,1.10,.7],[5.1,1.7,.7]]: town.loose("wb_heap",kit.p(k[0],YARD,k[1])).scale = Vector3.ONE*k[2]*.62
	for i in 28: town.loose("wb_curl%d"%(i%2),kit.p(5.4+dice.randfn()*.85,YARD+.005,clampf(1.1+dice.randfn()*.45,.0,2.5))).scale = Vector3.ONE*dice.randf_range(.35,.7)
	for i in 5: town.loose("wb_curl%d"%(i%2),kit.p(4.6+dice.randf()*1.9,TOP_+.045,1.22)).scale = Vector3.ONE*.4
	# 톱질하는 받침 둘에 걸친 통나무
	for u: float in [7.35,8.25]:
		for s: float in [-1.,1.]: stick("cf_beam",kit.p(u,YARD,1.35+s*.24),kit.p(u,YARD+.62,1.35-s*.07),.055)
		stick("cf_beam",kit.p(u,YARD+.2,1.17),kit.p(u,YARD+.2,1.53),.04)
	kit.beam("wb_pine",kit.p(7.0,YARD+.62,1.35),kit.p(8.75,YARD+.62,1.35),.13,.13)

# 엎어 둔 작은 거룻배. 마지막으로 짓던 배라 바닥 널 두 장이 새 나무다
func upturned() -> void:
	const N := 9
	var rib := func(i: int,k: int) -> Vector3:      # i 는 고물에서 이물로, k 는 뱃전 0, 허리 1, 바닥 2
		var t := float(i)/N
		var w := .50*pow(sin(clampf(.30+t*.70,0.,1.)*PI),.55) if t<.995 else .03
		var rise := .16*pow(t,3.)
		return Vector3(.35+t*2.55,YARD+.42+[-.0,.26,.44][k]-rise*(1.-.35*k),w*[1.,.84,.52][k])
	for s: float in [-1.,1.]:
		for i in N:
			for k in 2:
				var a: Vector3 = rib.call(i,k)
				var b: Vector3 = rib.call(i+1,k)
				var e: Vector3 = rib.call(i+1,k+1)
				var f: Vector3 = rib.call(i,k+1)
				var q := [kit.p(f.x,f.y,1.02+s*f.z),kit.p(e.x,e.y,1.02+s*e.z),kit.p(b.x,b.y,1.02+s*b.z),kit.p(a.x,a.y,1.02+s*a.z)]
				if s>0.: q = [q[1],q[0],q[3],q[2]]
				kit.quad("wb_pine" if k else "wb_board",q,[Vector2(i*.28,k*.3),Vector2(i*.28+.28,k*.3),Vector2(i*.28+.28,k*.3+.28),Vector2(i*.28,k*.3+.28)])
			var p: Vector3 = rib.call(i,0)
			var g: Vector3 = rib.call(i+1,0)
			stick("cf_beam",kit.p(p.x,p.y,1.02+s*p.z),kit.p(g.x,g.y,1.02+s*g.z),.05)
	for i in N:
		var a: Vector3 = rib.call(i,2)
		var b: Vector3 = rib.call(i+1,2)
		kit.quad("wb_pale" if i in [3,4,5] else "wb_pine",[kit.p(a.x,a.y,1.02+a.z),kit.p(b.x,b.y,1.02+b.z),kit.p(b.x,b.y,1.02-b.z),kit.p(a.x,a.y,1.02-a.z)],[Vector2(i*.28,0),Vector2(i*.28+.28,0),Vector2(i*.28+.28,.5),Vector2(i*.28,.5)])
		stick("cf_beam",kit.p(a.x,a.y+.02,1.02),kit.p(b.x,b.y+.02,1.02),.045)
	var tail := [rib.call(0,2),rib.call(0,1),rib.call(0,0)]      # 네모진 고물
	for k in 2: kit.quad("wb_board",[kit.p(tail[k].x,tail[k].y,1.02+tail[k].z),kit.p(tail[k].x,tail[k].y,1.02-tail[k].z),kit.p(tail[k+1].x,tail[k+1].y,1.02-tail[k+1].z),kit.p(tail[k+1].x,tail[k+1].y,1.02+tail[k+1].z)],[Vector2(0,0),Vector2(.9,0),Vector2(.9,.3),Vector2(0,.3)])
	for u: float in [.8,2.2]:
		kit.beam("wb_pine",kit.p(u,YARD+.36,.42),kit.p(u,YARD+.36,1.62),.08,.08)
		for d: float in [.55,1.49]: stick("cf_beam",kit.p(u,YARD,d),kit.p(u,YARD+.34,d),.07)

func timber() -> void:
	# 처마 밑에 가지런히 쌓은 널. 켜마다 받침목을 끼웠다
	for j in 6:
		for i in 3: kit.box(["wb_pale","wb_pine","wb_pale"][(i+j)%3],.35+.05*((i*3+j)%3),2.75-.06*((i+j*2)%3),YARD+.10+j*.085,YARD+.155+j*.085,2.32+i*.17,2.47+i*.17)
		for u: float in [.6,1.5,2.4]: kit.box("cf_beam",u,u+.05,YARD+.07+j*.085,YARD+.10+j*.085,2.32,2.82)
	# 벽에 건 노 한 짝
	stick("wb_pale",kit.p(.55,23.12,WALL_-.08),kit.p(2.35,23.20,WALL_-.08),.05)
	kit.beam("wb_pale",kit.p(2.30,23.20,WALL_-.08),kit.p(3.05,23.235,WALL_-.08),.17,.03)
	for u: float in [.95,2.0]: kit.box("cf_iron",u,u+.03,23.04,23.20,WALL_-.13,WALL_)
	# 칠 깡통 셋
	for i in 3:
		var o: Vector3 = kit.p(3.05+i*.23,YARD,2.66)
		kit.turn("ot_tin",o,[[.17,.0],[.17,.08],[.0,.08]],10)
		kit.turn(["wb_board","sl_ivory","cf_red"][i],o,[[.173,.0],[.172,.07],[.165,.082],[.10,.082]],10)
	# 목욕탕에 보낼 땔감 묶음. 하나에는 꼬리표가 달렸다
	for k: Array in [[7.55,.02,0.],[8.18,.02,0.],[8.78,.02,0.],[7.86,.02,.44],[8.48,.02,.44]]:
		var h := Rect2(k[0]-.29,YARD+k[2],.58,.42)
		kit.box("wb_pine",h.position.x,h.end.x,h.position.y,h.end.y,k[1],k[1]+.40)
		board("wb_ends",h,k[1]-.012)
	board("wb_tag",Rect2(8.05,YARD+.16,.17,.245),-.03)
