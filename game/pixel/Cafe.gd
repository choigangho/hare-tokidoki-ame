extends RefCounted
# 세모 창 카페(라멘집 옆). 원본의 집처럼 잿빛 틀 안에 황토, 흰색, 잿빛 면이 접힌 종이처럼 서로 다른 각도와 깊이로 포개진다.
# 자리는 원본 사진 N297_h180 을 정면으로 펴서 쟀다. 상호와 글자, 그림은 우리 것이다. 안으로 걸어 들어가는 것은 아직.
const WIDE := 5.625
const HIGH := 5.94
const L := .20          # 틀 안쪽
const R := 5.42
const TOP := 5.58
const HEAD := 2.50      # 널살의 아랫변이자 현관의 천장
const SLAT := .46       # 널살의 깊이
const WALL := .66       # 아래층 흰 벽의 깊이
const DEEP := 1.75      # 현관 안쪽 황토 벽
const HOLE := Rect2(2.62,1.27,.95,.58)
var town: Control
var plaza: RefCounted
var kit: RefCounted

func build(plaza_in: RefCounted,zero: Vector3) -> void:
	plaza = plaza_in
	town = plaza.town
	kit = load("res://pixel/Kit.gd").new().at(plaza,zero,Vector3.LEFT)
	frame()
	slats()
	folds()
	porch()
	signs()
	roof()

func frame() -> void:
	# 집 전체를 두른 잿빛 틀과 그 안쪽 옆면
	kit.prism("cf_grey",[Vector2(0,HIGH),Vector2(L,HIGH),Vector2(L,0),Vector2(0,0)],-.10,8.,HIGH)
	kit.prism("cf_grey",[Vector2(R,HIGH),Vector2(WIDE,HIGH),Vector2(WIDE,0),Vector2(R,0)],-.10,8.,HIGH)
	kit.prism("cf_grey",[Vector2(L,HIGH),Vector2(R,HIGH),Vector2(R,TOP),Vector2(L,TOP)],-.12,.5,HIGH)
	# 틀에서 널살 위로 비스듬히 내려가는 짙은 천장
	plaza.quad("cf_grey",[kit.p(L,5.22,WALL),kit.p(R,5.22,WALL),kit.p(R,TOP,-.02),kit.p(L,TOP,-.02)],[Vector2(0,0),Vector2(5.2,0),Vector2(5.2,.8),Vector2(0,.8)])
	# 오른쪽 안의 잿빛 벽
	kit.slab("cf_grey",[Vector2(3.6,TOP),Vector2(R,TOP),Vector2(R,0),Vector2(3.6,0)],.62,HIGH)

# 촘촘한 적갈색 세로 널. 한 덩어리로 앞에 나오고 틈으로 위층 불빛이 샌다
func slats() -> void:
	var u := L+.03
	var n := 0
	while u<4.1:
		var top := 5.30-absf(n%3-1)*.012
		kit.box("cf_red" if n%4 else "cf_slat",u-.021,u+.021,HEAD+.06,top,SLAT+.006*(n%2),SLAT+.075)
		u += .072
		n += 1
	for y: float in [2.75,3.6,4.45,5.15]: kit.box("cf_frame",L,4.1,y-.03,y+.03,SLAT+.075,SLAT+.12)
	kit.box("cf_white",L,4.3,HEAD-.05,HEAD+.055,SLAT-.03,WALL+.02)      # 밑을 받치는 흰 띠

func folds() -> void:
	# 왼쪽 위 황토 세모
	kit.prism("cf_ochre",[Vector2(L,TOP),Vector2(2.08,TOP),Vector2(L,4.36)],.02,SLAT-.02,HIGH)
	# 거꾸로 선 흰 세모: 끝이 가새의 등에 꽂힌다
	kit.prism("cf_white",[Vector2(3.12,TOP),Vector2(5.12,TOP),Vector2(5.12,4.5),Vector2(4.26,2.96)],.0,WALL,HIGH)
	# 바닥에서 오른쪽 위로 뻗은 황토 가새
	kit.prism("cf_ochre",[Vector2(4.22,3.01),Vector2(5.13,4.72),Vector2(5.05,2.70),Vector2(4.32,.86),Vector2(3.88,.03),Vector2(3.02,.03)],-.08,.46,HIGH)
	# 가새 뒤로 삐져나온 흰 조각
	kit.prism("cf_white",[Vector2(4.98,2.62),Vector2(5.03,2.62),Vector2(5.03,1.43),Vector2(4.50,1.43)],.16,.60,HIGH)
	# 왼쪽 아래 잿빛 세모 벽
	kit.prism("cf_grey",[Vector2(L,2.66),Vector2(.30,2.66),Vector2(1.66,.0),Vector2(L,.0)],-.04,.30,HIGH)
	# 오른쪽 아래 낮은 대나무 울과 세워 둔 널
	var u := 4.36
	while u<R:
		plaza.pole("cf_beam",kit.p(u,.0,.26),kit.p(u,.44,.26),.026,7)
		u += .058
	for y: float in [.13,.34]: kit.box("cf_frame",4.33,R,y-.012,y+.012,.215,.235)
	kit.beam("cf_red",kit.p(4.30,.0,.10),kit.p(4.42,.68,.22),.30,.03)

func porch() -> void:
	kit.flat("cf_slate",L,R,-.06,WALL,.03)
	kit.box("pz_step",L,R,-.02,.035,-.14,-.06)
	kit.box("cf_slate",1.52,2.62,.03,.09,.02,DEEP)
	kit.flat("cf_slate",L,2.4,.3,DEEP,.09)
	# 흰 벽과 깊은 창
	kit.punched("cf_white",2.37,4.4,0.,HEAD,WALL,[HOLE],HIGH)
	kit.flank("cf_grey",HOLE.position.x,HOLE.position.y,HOLE.end.y,WALL,WALL+.22,1.)
	kit.flank("cf_grey",HOLE.end.x,HOLE.position.y,HOLE.end.y,WALL,WALL+.22,-1.)
	kit.flat("cf_frame",HOLE.position.x,HOLE.end.x,WALL,WALL+.22,HOLE.position.y)
	kit.flat("cf_grey",HOLE.position.x,HOLE.end.x,WALL,WALL+.22,HOLE.end.y,true)
	kit.casing("cf_frame",HOLE,WALL+.20,Vector2i(3,1),.03,.05,.018)
	# 현관: 오른쪽 흰 벽이 비스듬히 꺾여 들어가고 안쪽은 황토
	plaza.quad("cf_white",[kit.p(1.98,HEAD,DEEP),kit.p(2.37,HEAD,WALL),kit.p(2.37,0,WALL),kit.p(1.98,0,DEEP)],[Vector2(0,0),Vector2(1.16,0),Vector2(1.16,HEAD),Vector2(0,HEAD)])
	kit.slab("cf_ochre",[Vector2(L,HEAD),Vector2(1.98,HEAD),Vector2(1.98,0),Vector2(L,0)],DEEP,HIGH)
	kit.flat("cf_white",L,2.4,SLAT,DEEP,HEAD,true)
	kit.box("cf_frame",L,1.98,.09,.17,DEEP-.03,DEEP+.01)
	# 왼쪽 옆벽의 불 켜진 살문
	plaza.quad("cf_bulb",[kit.p(L+.01,2.12,.55),kit.p(L+.01,2.12,1.55),kit.p(L+.01,.12,1.55),kit.p(L+.01,.12,.55)],[Vector2(0,0),Vector2(1,0),Vector2(1,2),Vector2(0,2)])
	for d: float in [.55,.75,.95,1.15,1.35,1.55]: kit.box("cf_frame",L,L+.05,.09,2.15,d-.018,d+.018)
	for y: float in [.12,.60,1.08,1.56,2.13]: kit.box("cf_frame",L,L+.045,y-.018,y+.018,.55,1.55)
	# 벽의 작은 그림과 가게 이름, 받침대 위의 꽃(꽃은 Outer.gd)
	var s: Vector2 = town.extent("cf_art")
	kit.box("cf_frame",1.-s.x*.5,1.+s.x*.5,1.84,1.84+s.y,DEEP-.035,DEEP)
	kit.card("cf_art",1.0,1.84,DEEP-.04)
	for i in 2: kit.card("cf_brush",1.08,1.36,DEEP-.012-i*.012)
	kit.turn("cf_white",kit.p(1.84,.09,1.30),[[1.09,.0],[1.09,.075],[1.03,.085],[.80,.06],[.06,.085],[.0,.10]],14)
	# 두 말뚝과 놋쇠 줄
	for u: float in [1.62,2.50]:
		kit.box("cf_red",u-.045,u+.045,.09,.92,.12,.21)
		kit.box("cf_frame",u-.055,u+.055,.92,.95,.11,.22)
	plaza.pole("cf_brass",kit.p(1.62,.70,.165),kit.p(2.50,.70,.165),.012,8)
	# 불빛: 현관 천장, 창, 바닥에서 흰 세모를 비추는 등
	kit.turn("cf_bulb",kit.p(1.25,HEAD-.012,1.25),[[.01,.07],[.0,.07],[-.004,.0]],12)
	town.lamp(kit.p(1.25,2.15,1.12),"ff9d3c",.77,3.0)
	town.lamp(kit.p(2.75,2.2,-.15),"ffa544",.37,2.7)
	for u: float in [2.72,4.75]: kit.turn("cf_iron",kit.p(u,.03,-.02),[[.09,.0],[.09,.05],[.0,.06]],10)
	town.lamp(kit.p(2.85,.35,-.30),"ff9f3e",.37,3.0)
	town.lamp(kit.p(4.55,3.1,-.95),"ffab4e",.33,3.2)

func signs() -> void:
	# 잿빛 세모 벽의 차림표 상자
	kit.box("cf_red",.36,.80,1.02,1.36,-.10,-.03)
	kit.box("cf_frame",.33,.83,1.36,1.385,-.15,-.02)
	var m: Vector2 = town.extent("cf_menu")
	town.face("cf_menu",kit.p(.39,1.33,-.104),kit.right,Vector3.DOWN,Vector2(.38,.28),Vector2.ZERO,null,Vector2i.ONE,true)
	# 틀 오른쪽 기둥에서 내민 세모 등 간판
	var s: Vector2 = town.extent("cf_mark")
	var u := 5.52
	var y := 2.72
	var o: Vector3 = kit.p(u,y,-.56)
	for f: float in [-1.,1.]:
		var r: Vector3 = -kit.deep*f
		town.face("cf_mark",o-r*s.x*.5+kit.right*.05*f+Vector3.UP*s.y,r,Vector3.DOWN,s)
	for q: Array in [[Vector2(-.375,.0),Vector2(.375,0)],[Vector2(-.375,0),Vector2(0,s.y)],[Vector2(.375,0),Vector2(0,s.y)]]:
		kit.beam("cf_frame",o+kit.deep*q[0].x+Vector3.UP*q[0].y,o+kit.deep*q[1].x+Vector3.UP*q[1].y,.125,.03)
	plaza.pole("cf_iron",kit.p(u,y+s.y+.05,-.08),kit.p(u,y+s.y+.05,-.64),.014,6)
	plaza.pole("cf_iron",kit.p(u,y+s.y+.05,-.56),kit.p(u,y+s.y-.03,-.56),.010,6)
	town.lamp(kit.p(u,y+.2,-.8),"ffc27c",.6,2.2)

# 얕은 골함석 지붕. 틀 위로 처마 끝만 살짝 보인다
func roof() -> void:
	const EAVE := 5.99
	const RIDGE := 6.95
	var a := -.08
	var b := WIDE+.10
	for s: float in [1.,-1.]:
		var lip := -.34 if s>0. else 8.34
		var x := a if s>0. else b
		var y := b if s>0. else a
		plaza.quad("hu_seam",[kit.p(x,RIDGE,4.),kit.p(y,RIDGE,4.),kit.p(y,EAVE,lip),kit.p(x,EAVE,lip)],[Vector2(0,0),Vector2(b-a,0),Vector2(b-a,4.5),Vector2(0,4.5)])
	kit.box("cf_iron",a,b,EAVE-.05,EAVE+.01,-.36,-.10)
	for q: float in [0.,WIDE]: plaza.quad("cf_grey",[kit.p(q,RIDGE-.03,4.),kit.p(q,RIDGE-.03,4.001),kit.p(q,HIGH,8.),kit.p(q,HIGH,0.)],[Vector2(4,0),Vector2(4,0),Vector2(8,1.),Vector2(0,1.)])

# ---- 안: 바깥 빛을 받지 않게 광장 묶음 밖에 따로 세운다
func room() -> void:
	var was: Array = [town.stage,town.bins]
	var home := Node3D.new()
	home.name = "CafeRoom"
	town.street.add_child(home)
	town.stage = home
	town.bins = {}
	# 널살 뒤 위층
	town.face("cf_lit",kit.p(L,5.36,SLAT+.26),kit.right,Vector3.DOWN,Vector2(3.75,2.86))
	# 창 안: 주방 쪽 선반과 사이펀
	const A := WALL+.24
	const B := 1.7
	kit.flat("cf_beam",2.45,3.8,A,B,1.24)
	kit.flat("cf_warm",2.45,3.8,A,B,2.0,true)
	kit.flank("cf_warm",2.45,1.24,2.,A,B,1.)
	kit.flank("cf_warm",3.8,1.24,2.,A,B,-1.)
	kit.slab("cf_warm",[Vector2(2.45,2.),Vector2(3.8,2.),Vector2(3.8,1.24),Vector2(2.45,1.24)],B,2.)
	kit.box("cf_slat",2.5,3.75,1.60,1.625,B-.2,B)
	for i in 6: kit.card("rb_bottle%d"%((i*3)%5) if i%2 else "kr_cup%d"%(i%4),2.62+i*.2,1.625,B-.1)
	for i in 2: kit.card("ut_siphon%d"%i,2.86+i*.46,1.24,1.2)
	town.lamp(kit.p(3.1,1.85,1.15),"ffb765",1.0,1.5)
	town.pack()
	kit.glass([Vector2(HOLE.position.x,HOLE.end.y),HOLE.end,Vector2(HOLE.end.x,HOLE.position.y),HOLE.position],WALL+.21,home)
	town.stage = was[0]
	town.bins = was[1]
