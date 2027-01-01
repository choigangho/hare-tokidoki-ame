extends "res://pixel/QuietWhite.gd"
# 시장과 비탈을 잇는 육교의 윗부분(QuietLife.gd 가 부른다). 가운데가 양쪽으로 둥글게 부풀어 쉬는 자리가 된다.
# 폭과 난간, 의자의 치수는 본편 육교(main 의 roads/Bridge.gd)가 거리 사진에서 잰 것이다. 계단은 그대로 Lanes.gd 가 짓는다.
# 시장에서 장을 본 사람이 비탈을 오르기 전에 한숨 돌리는 곳: 부채질하는 할머니, 고로케 먹는 퇴근길, 난간에 기대 철길을 보는 학생.
const TOP_ := 6.29
const MID_X := -13.275
const MID_Z := -24.2       # 부푼 데의 한가운데. 굵은 기둥 하나가 받친다
const HEAD_Z := -15.73     # 계단 머리
const END_Z := -41.9       # 비탈 쪽 끝
const HALF_ := 1.375
const SWELL := 2.2
const SEAT_ := [.61,.43,1.06]      # 등에서 의자 안쪽까지, 의자 폭, 의자 길이
var petals: Array = []

static func half_(z: float) -> float: return HALF_+SWELL*smoothstep(6.,1.6,absf(z-MID_Z))
static func edge_(z: float,side: float,y := 0.) -> Vector3: return Vector3(MID_X+side*half_(z),TOP_+y,z)
# 걸을 자리: [서, 동, 북, 남, 높이 둘]. 둥근 데는 얇게 저민다
static func ways_() -> Array:
	var out := [[MID_X-1.12,MID_X+1.12,END_Z-.2,HEAD_Z+.15,TOP_,TOP_]]
	for i in 48:
		var z := MID_Z-6.+i*.25
		var w := minf(half_(z),half_(z+.25))-.28
		out.append([MID_X-w,MID_X+w,z-.03,z+.28,TOP_,TOP_])
	return out
static func blocks_() -> Array:
	var far: float = SEAT_[0]+SEAT_[1]+.16
	var wide: float = SEAT_[2]*.5+.14
	return [[MID_X-far,MID_X+far,MID_Z-wide,MID_Z+wide,TOP_],[MID_X-wide,MID_X+wide,MID_Z-far,MID_Z+.5,TOP_],
		[MID_X-.38,MID_X+.50,MID_Z+.5,MID_Z+1.08+wide,TOP_]]

var thin_b := {}
func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 1717
	start(life.village,Vector3.ZERO,0.)
	deck_b()
	shell_b()
	for side: float in [-1.,1.]: rail_b(side)
	var was: Array = [town.stage,town.bins]
	var thin := Node3D.new()
	thin.name = "thin"
	was[0].add_child(thin)
	town.stage = thin
	town.bins = thin_b
	town.pack()
	for k: Node in thin.get_children(): (k as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	town.stage = was[0]
	town.bins = was[1]
	piers_b()
	lamp_b()
	seats_b()
	rest_b()
	for title: String in leaf_p: life.quiet.scatter(title,leaf_p[title],false)

func line_(a: float,b: float,step: float) -> Array:      # a 에서 b 까지 나눈 z
	var n := maxi(1,ceili(absf(b-a)/step))
	return range(n+1).map(func(i: int) -> float: return lerpf(a,b,float(i)/n))

# --- 바닥과 옆판, 밑면 --------------------------------------------------------
func deck_b() -> void:
	var zs := line_(HEAD_Z,END_Z,.25)
	for i in zs.size()-1:
		var v := [edge_(zs[i+1],-1.),edge_(zs[i+1],1.),edge_(zs[i],1.),edge_(zs[i],-1.)]
		kit.quad("br_tile",v,v.map(func(o: Vector3) -> Vector2: return Vector2(o.x-MID_X+20.,o.z+80.)))
	# 비탈 쪽 끝을 받치는 시멘트 벽
	kit.stand(Vector3(MID_X,0.,END_Z),0.)
	kit.box("hu_conc",-1.75,1.75,1.5,TOP_-.02,-1.2,.35)
	kit.box("br_step",-1.40,1.40,TOP_-.03,TOP_+.012,.0,.30)

func shell_b() -> void:
	var zs := line_(HEAD_Z+.02,END_Z+.5,.3)
	var cut := func(z: float,side: float) -> Array:      # 옆판은 곧게 내려와 안쪽으로 말려 든다
		var h := half_(z)
		return [Vector2(h+.06,.02),Vector2(h+.06,-.36),Vector2(h-.06,-.50),Vector2(h*.62,-.64),Vector2(0.,-.66)].map(func(q: Vector2) -> Vector3: return Vector3(MID_X+side*q.x,TOP_+q.y,z))
	for side: float in [-1.,1.]:
		var run := 0.
		for i in zs.size()-1:
			var a: Array = cut.call(zs[i],side)
			var b: Array = cut.call(zs[i+1],side)
			var long: float = a[0].distance_to(b[0])
			for k in 4:
				var v := [a[k],b[k],b[k+1],a[k+1]] if side>0. else [b[k],a[k],a[k+1],b[k+1]]
				var t: Array = [Vector2(run,.1+k*.2),Vector2(run+long,.1+k*.2),Vector2(run+long,.3+k*.3),Vector2(run,.3+k*.3)]
				if side<0.: t = [t[1],t[0],t[3],t[2]]
				kit.quad("br_side" if k<2 else "br_soffit",v,t)
			run += long

# --- 물결 난간: 살마다 한 번 꺾이고, 꺾이는 높이가 물결처럼 이어진다 -----------------------
func rail_b(side: float) -> void:
	var line := line_(HEAD_Z,END_Z+.3,.12).map(func(z: float) -> Vector3: return edge_(z,side))
	var total := 0.
	for i in line.size()-1: total += line[i].distance_to(line[i+1])
	for i in range(0,line.size()-1,3):
		var a: Vector3 = line[i]
		var b: Vector3 = line[mini(i+3,line.size()-1)]
		kit.stand(a,atan2(-(b-a).z,(b-a).x))
		kit.beam("br_side",a+Vector3.UP*.075,b+Vector3.UP*.075,.15,.15)
		kit.beam("br_rim",a+Vector3.UP*1.12,b+Vector3.UP*1.12,.055,.14)
		kit.beam("br_rail",a+Vector3.UP*1.08,b+Vector3.UP*1.08,.03,.07)
	var gap := total/roundi(total/.143)
	var walked := 0.
	var next := 0.
	var n := 0
	for i in line.size()-1:
		var step: float = line[i].distance_to(line[i+1])
		var u: Vector3 = line[i].direction_to(line[i+1])
		kit.stand(line[i],atan2(-u.z,u.x))
		while next<=walked+step+.0001:
			var p: Vector3 = line[i]+u*(next-walked)
			var keep: Dictionary = town.bins
			if p.z<-34.: town.bins = thin_b      # 이 살들의 그림자는 멀리 주차장에 떨어진다. 그만큼 멀면 실제로는 흐려져 안 보인다
			if n%11==0: kit.beam("br_rail",p+Vector3.UP*.13,p+Vector3.UP*1.1,.105,.075)
			else:
				var knee := .60+.31*cos(next*3.05*side)
				var s := u*side*.036
				kit.beam("br_rail",p-s+Vector3.UP*1.08,p-s+Vector3.UP*(knee+.03),.028,.032)
				kit.beam("br_rail",p+s+Vector3.UP*.14,p+s+Vector3.UP*(knee-.03),.028,.032)
				kit.beam("br_rail",p-s*1.25+Vector3.UP*(knee+.05),p+s*1.25+Vector3.UP*(knee-.05),.034,.034)
			town.bins = keep
			n += 1
			next += gap
		walked += step

func piers_b() -> void:
	var y := ground_b(MID_X,MID_Z)
	kit.turn("br_side",Vector3(MID_X,0.,MID_Z),[[TOP_-.60,.0],[TOP_-.60,1.15],[TOP_-.84,.74],[TOP_-1.14,.47],[TOP_-1.5,.37],[y-.4,.36]],18)
	kit.turn("hu_conc",Vector3(MID_X,0.,MID_Z),[[y+.22,.36],[y+.18,.58],[y-.4,.62]],14)
func ground_b(x: float,z: float) -> float:
	var y: float = life.village.height(Vector3(x,1.6,z))
	return y if is_finite(y) else .4

# --- 한가운데의 등과 의자 -------------------------------------------------------
func lamp_b() -> void:
	var o := Vector3(MID_X,TOP_,MID_Z)
	kit.turn("br_rail",o,[[3.55,.050],[1.18,.060],[1.15,.074],[1.12,.062],[1.01,.066],[.98,.078],[.95,.066],[.72,.08],[.67,.118],[.64,.118],[.62,.095],[.56,.105],[.36,.10],[.27,.095],[.23,.115],[.17,.165],[.09,.215],[.03,.23],[.0,.23]],14)
	for i in 30:      # 꼬인 윗대
		var a := i*.62
		kit.turn("br_rail",o+Vector3(cos(a),0.,sin(a))*.012,[[3.55+(i+1)*.017,.046],[3.55+i*.017,.052]],8)
	kit.turn("br_frame",o,[[4.345,.0],[4.345,.13],[4.30,.135],[4.245,.09],[4.22,.05],[3.98,.05]],12)
	var egg := []
	for i in 11:
		var t := lerpf(PI*.5,-1.1,i/10.)
		egg.append([4.55+sin(t)*(.27 if t<0. else .30),maxf(cos(t),0.)*.24])
	kit.turn("br_globe",o,egg,14)
	hoop_b("br_frame",o+Vector3.UP*4.49,.34,.012)
	for h: float in [.20,.47,.75]: hoop_b("br_steel",o+Vector3.UP*h,.46,.026)
	for i in 8:
		var w := Vector3(cos(TAU*(i+.5)/8),0,sin(TAU*(i+.5)/8))
		kit.stand(o,-TAU*(i+.5)/8)
		kit.beam("br_steel",o+w*.46,o+w*.46+Vector3.UP*.76,.022,.022)
		if i%2==0: kit.beam("br_rim",o+w*.09+Vector3.UP*.655,o+w*.46+Vector3.UP*.75,.016,.05)
	town.lamp(o+Vector3.UP*3.9,"ffd69a",3.,8.5)
func hoop_b(title: String,o: Vector3,r: float,thick: float) -> void:
	for i in 20:
		var a := o+Vector3(cos(TAU*i/20.),0,sin(TAU*i/20.))*r
		var b := o+Vector3(cos(TAU*(i+1)/20.),0,sin(TAU*(i+1)/20.))*r
		kit.stand(a,atan2(-(b-a).z,(b-a).x))
		kit.beam(title,a,b,thick,thick)

# 등받이 없는 나무 의자 넷. 셋은 등을 두르고 하나는 계단 쪽으로 뻗는다
func seats_b() -> void:
	var r: float = SEAT_[0]+SEAT_[1]*.5
	for k: Array in [[-r,0.,PI*.5],[r,0.,PI*.5],[0.,-r,0.],[.08,1.08,PI*.5]]:
		kit.stand(Vector3(MID_X+k[0],TOP_,MID_Z+k[1]),k[2])
		for i in 8:
			var d: float = -SEAT_[1]*.5+.03+i*(SEAT_[1]-.06)/7.
			kit.box("br_slat",-SEAT_[2]*.5+.06,SEAT_[2]*.5-.06,.39,.42,d-.020,d+.020)
		for s: float in [-1.,1.]:
			var u: float = s*(SEAT_[2]*.5-.04)
			kit.box("br_frame",u-.042,u+.042,.37,.445,-SEAT_[1]*.5-.01,SEAT_[1]*.5+.01)
			for g: float in [-1.,1.]: kit.box("br_frame",u-.035,u+.035,.0,.38,g*(SEAT_[1]*.5-.02)-.037,g*(SEAT_[1]*.5-.02)+.037)
		kit.box("br_frame",-SEAT_[2]*.5+.08,SEAT_[2]*.5-.08,.33,.38,-.025,.025)

# --- 쉬는 사람과 그 짐 ----------------------------------------------------------
func rest_b() -> void:
	var r: float = SEAT_[0]+SEAT_[1]*.5
	var at := func(x: float,y: float,z: float) -> Vector3: return Vector3(MID_X+x,TOP_+y,MID_Z+z)
	# 할머니: 서쪽 의자. 접는 장바구니 수레와 파가 나온 바구니
	life.later.append(["br_gran_fan",at.call(-r-.02,0.,.18),-PI*.5+.15])
	cart_b(at.call(-r-.42,0.,-.52),-.5)
	town.loose("br_bag",at.call(-r,.43,-.30))
	# 퇴근길: 계단 쪽으로 뻗은 의자
	life.later.append(["br_clerk_bite",at.call(.10,0.,1.28),PI*.5-.3])
	town.loose("br_sack",at.call(.10,.43,.84))
	# 학생: 동쪽 난간. 가방은 발치에
	var z := MID_Z-1.9
	var e := edge_(z,1.)
	life.later.append(["br_boy_lean",e+Vector3(-.50,0.,0.),PI*.5+.12])
	town.loose("br_school",edge_(z-.75,1.)+Vector3(-.22,0.,0.))
	# 난간 밑의 꽃 상자. 동네 사람들이 물을 준다
	for k: Array in [[-1.,MID_Z+4.3,0],[-1.,MID_Z+2.9,1],[1.,MID_Z+3.4,2],[-1.,MID_Z-3.6,2],[1.,MID_Z-4.4,0]]: trough_b(k[0],k[1],k[2])
	# 잊고 간 우산, 아이들이 그린 부탁 말, 다리 이름
	town.loose("br_brolly",edge_(MID_Z+1.6,1.,.28)+Vector3(-.10,0.,0.))
	on_rail("br_kids",HEAD_Z-.75,-1.,.50)
	on_rail("br_plate",HEAD_Z-.45,1.,.78)
	# 떨어진 빵가루를 줍는 비둘기
	for k: Array in [[.95,.95,1],[1.35,1.5,0],[1.6,.7,1]]: town.loose("br_dove%d"%k[2],at.call(k[0],0.,k[1]))

func on_rail(title: String,z: float,side: float,y: float) -> void:      # 난간 안쪽에 거는 판
	var s: Vector2 = town.extent(title)
	var a := edge_(z,side,y)+Vector3(-side*.07,0.,0.)
	kit.stand(a,side*-PI*.5)
	town.face(title,a-kit.right*s.x*.5+Vector3.UP*s.y,kit.right,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
	kit.box("br_frame",-s.x*.5,s.x*.5,0.,s.y,.008,.03)

func trough_b(side: float,z: float,k: int) -> void:
	var a := edge_(z-.55,side)
	var b := edge_(z+.55,side)
	var u := (b-a).normalized()
	var n := Vector3(-u.z,0.,u.x)*(1. if Vector3(-u.z,0.,u.x).x*side<0. else -1.)
	var o := (a+b)*.5+n*.27
	kit.stand(o,atan2(-u.z,u.x))
	kit.box("br_trough",-.5,.5,.03,.24,-.12,.12)
	kit.box("ot_soil",-.46,.46,.235,.25,-.09,.09)
	for i in 9:
		var p: Vector3 = o+u*(-.42+i*.105)+n*dice.randf_range(-.05,.05)
		var title := "br_flower%d"%(k if i%4 else (k+1)%3)
		if title not in leaf_p: leaf_p[title] = []
		var s := dice.randf_range(.85,1.15)
		for turn: float in [0.,PI*.5]: leaf_p[title].append(Transform3D(Basis(Vector3.UP,turn+dice.randf()).scaled(Vector3.ONE*s),p+Vector3.UP*(.22+.19*s)))

# 접는 장보기 수레: 체크무늬 천 주머니, 작은 바퀴 둘, 굽은 손잡이
func cart_b(o: Vector3,way: float) -> void:
	kit.stand(o,way)
	kit.box("br_plaid",-.17,.17,.13,.62,-.12,.12)
	kit.box("br_plaid",-.18,.18,.62,.66,-.13,.13)
	for s: float in [-1.,1.]:
		kit.beam("br_steel",kit.p(s*.15,.06,.13),kit.p(s*.15,.92,.20),.018,.018)
		kit.beam("br_steel",kit.p(s*.15,.05,-.10),kit.p(s*.15,.05,.14),.018,.018)
		for d: float in [.13]:
			for i in 8:
				var a := TAU*i/8.
				var b := TAU*(i+1)/8.
				kit.beam("br_frame",kit.p(s*.18,.07+sin(a)*.065,d+cos(a)*.065),kit.p(s*.18,.07+sin(b)*.065,d+cos(b)*.065),.03,.03)
	kit.beam("br_frame",kit.p(-.16,.92,.20),kit.p(.16,.92,.20),.035,.035)

func tick(_now: float) -> void: pass
