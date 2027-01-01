extends "res://pixel/QuietPark.gd"
# 샘물 자리(QuietLife.gd 가 부른다). 큰길 돌담을 조금 파고들어 돌 물통 둘을 놓은 데. 계단 골목을 오르내리는 사람이 손을 씻고 목을 축인다.
# 위 통의 물은 마시고, 넘친 물이 떨어지는 아래 통에는 오이와 토마토를 담가 두고, 그 물이 다시 붓꽃 밭을 지나 도랑으로 간다.
# u 는 담을 따라 동쪽, d 는 담 속. 옆에는 작은 돌부처.
const O_SP := Vector3(-66.5,0.,-32.42)
const WAY_SP := .05
const A_SP := .75       # 파고든 데의 서쪽과 동쪽, 깊이
const B_SP := 3.15
const D_SP := 1.20
const TOP_SP := 5.36
static func in_sp(x: float,z: float) -> Vector2:
	var q := Vector2(x-O_SP.x,z-O_SP.z)
	return Vector2(q.dot(Vector2(cos(WAY_SP),-sin(WAY_SP))),q.dot(Vector2(-sin(WAY_SP),-cos(WAY_SP))))
static func at_sp(u: float,d: float) -> Vector2: return Vector2(O_SP.x+u*cos(WAY_SP)-d*sin(WAY_SP),O_SP.z-u*sin(WAY_SP)-d*cos(WAY_SP))
static func lie_sp(u: float) -> float: return 2.395+u*.092      # 큰길의 기울기를 그대로 따른다
static func covers(x: float,z: float) -> bool:
	var p := in_sp(x,z)
	return p.x>-.3 and p.x<4.6 and p.y>-1.1 and p.y<1.3
static func holes() -> Array: return load("res://pixel/QuietDye.gd").pieces(PackedVector2Array([at_sp(A_SP-.02,-.02),at_sp(B_SP+.02,-.02),at_sp(B_SP+.02,D_SP+.03),at_sp(A_SP-.02,D_SP+.03)]))+load("res://pixel/QuietDye.gd").pieces(PackedVector2Array([Vector2(-62.0,-32.35),Vector2(-61.46,-32.35),Vector2(-61.46,-36.4),Vector2(-62.0,-36.4)]))
static func step_sp(x: float,z: float) -> float:
	var p := in_sp(x,z)
	if p.x<A_SP or p.x>B_SP or p.y<-.75 or p.y>D_SP: return NAN      # 옛 자리표는 담 앞 40 cm 도 막아 두었다
	if p.y<-.36: return lie_sp(p.x)
	return lie_sp(p.x)+.03 if p.y<D_SP-.1 and p.x>A_SP+.1 and p.x<B_SP-.1 else -INF

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 2222
	start(life.village,Vector3.ZERO,0.)
	var node := Node3D.new()
	node.name = "spring"
	var was: Array = [town.stage,town.bins]
	was[0].add_child(node)
	town.stage = node
	town.bins = {}
	var mason: RefCounted = midway.new()
	mason.town = town
	mason.kit = kit
	mason.wound = true
	for part: Dictionary in midway.data().east.spring: mason.wall(part)
	home_sp()
	yard_sp()
	floor_sp()
	roof_sp()
	water_sp()
	use_sp()
	jizo_sp()
	green_sp()
	town.pack()
	town.stage = was[0]
	town.bins = was[1]
	for title: String in leaf_p: life.quiet.scatter(title,leaf_p[title],false)
func home_sp() -> void: kit.stand(O_SP,WAY_SP)
func w(u: float,y: float,d: float) -> Vector3: return kit.p(u,lie_sp(u)+y,d)      # 바닥에서 잰 높이

# 담 위의 흙. 파고든 데만 비운다
func yard_sp() -> void:
	for q: Array in [[-.02,A_SP,.02,3.95],[A_SP,B_SP,D_SP,3.9],[B_SP,4.84,.04,3.9]]:
		kit.quad("sl_earth",[kit.p(q[0],TOP_SP-.03,q[3]),kit.p(q[1],TOP_SP-.03,q[3]),kit.p(q[1],TOP_SP-.03,q[2]),kit.p(q[0],TOP_SP-.03,q[2])],[Vector2(q[0],0),Vector2(q[1],0),Vector2(q[1],q[3]-q[2]),Vector2(q[0],q[3]-q[2])])

func floor_sp() -> void:
	kit.quad("sp_floor",[w(A_SP-.05,.03,D_SP),w(B_SP+.05,.03,D_SP),w(B_SP+.05,.03,-.34),w(A_SP-.05,.03,-.34)],[Vector2(0,0),Vector2(2.5,0),Vector2(2.5,1.54),Vector2(0,1.54)])
	kit.beam("mw_cope",w(A_SP-.05,.0,-.36),w(B_SP+.05,.0,-.36),.08,.10)
	# 문간을 가로지르는 좁은 물길과 쇠살
	kit.quad("sp_water",[w(-.10,.036,-.14),w(B_SP,.036,-.14),w(B_SP,.036,-.27),w(-.10,.036,-.27)],[Vector2(0,.0),Vector2(3.25,.0),Vector2(3.25,.13),Vector2(0,.13)])
	for i in 9: kit.beam("rl_steel",w(B_SP-.08-i*.075,.05,-.28),w(B_SP-.08-i*.075,.05,-.13),.022,.02)

# 너와를 얹은 작은 지붕과 금줄
func roof_sp() -> void:
	var y := 4.62
	for u: float in [A_SP+.10,B_SP-.10]:
		kit.turn("mw_cope",w(u,.0,-.02),[[.16,.0],[.16,.10],[.0,.13]],8)
		kit.box("wb_pine",u-.05,u+.05,lie_sp(u)+.14,y,-.07,.03)
	kit.box("wb_pine",A_SP-.16,B_SP+.16,y-.06,y+.06,-.08,.04)
	kit.box("wb_pine",A_SP+.02,B_SP-.02,y+.34,y+.44,D_SP-.16,D_SP-.06)
	var a := A_SP-.24
	var b := B_SP+.24
	var front := -.52
	var fy := y-.05
	var by := y+.50
	for s: float in [1.,-1.]:
		var h := 0. if s>0. else -.05
		var v := [kit.p(a if s>0. else A_SP+.02,by+h,D_SP-.03),kit.p(b if s>0. else B_SP-.02,by+h,D_SP-.03),kit.p(b if s>0. else B_SP-.02,fy+h,front),kit.p(a if s>0. else A_SP+.02,fy+h,front)]
		# 담 밖으로 나온 앞쪽만 넓고, 안쪽은 담 사이에 끼인다
		var mid := lerpf(by,fy,(D_SP-.03-(-.06))/(D_SP-.03-front))+h
		if s>0.:
			kit.quad("sp_shake",[kit.p(A_SP+.02,by,D_SP-.03),kit.p(B_SP-.02,by,D_SP-.03),kit.p(B_SP-.02,mid,-.06),kit.p(A_SP+.02,mid,-.06)],[Vector2(.0,.0),Vector2(2.36,.0),Vector2(2.36,1.3),Vector2(.0,1.3)])
			kit.quad("sp_shake",[kit.p(a,mid,-.06),kit.p(b,mid,-.06),v[2],v[3]],[Vector2(.0,.3),Vector2(2.88,.3),Vector2(2.88,.8),Vector2(.0,.8)])
		else:
			kit.quad("wb_pine",[v[1],v[0],v[3],v[2]],[Vector2(0,0),Vector2(2.36,0),Vector2(2.36,1.8),Vector2(0,1.8)])
			kit.quad("wb_pine",[kit.p(b,mid,-.06),kit.p(a,mid,-.06),kit.p(a,fy+h,front),kit.p(b,fy+h,front)],[Vector2(0,0),Vector2(2.88,0),Vector2(2.88,.5),Vector2(0,.5)])
	kit.beam("sp_shake",kit.p(a,fy-.02,front),kit.p(b,fy-.02,front),.07,.03)
	for e: float in [a,b]: kit.beam("wb_pine",kit.p(e,fy-.03,front+.01),kit.p(e,lerpf(fy,by,.27)-.03,-.06),.03,.07)
	for i in 6:
		var u := lerpf(A_SP+.15,B_SP-.15,i/5.)
		kit.beam("wb_pine",kit.p(u,fy-.07,front+.04),kit.p(u,by-.09,D_SP-.05),.05,.05)
	# 금줄: 가운데가 처진다
	var n := 14
	var at := func(t: float) -> Vector3: return kit.p(lerpf(A_SP+.13,B_SP-.13,t),y-.12-.20*sin(PI*t),-.10)
	for i in n: stick("sp_rope",at.call(float(i)/n),at.call(float(i+1)/n),.045 if i in [0,1,n-2,n-1] else .06)
	for t: float in [.2,.5,.8]:
		var p: Vector3 = at.call(t)
		for s: float in [1.,-1.]: town.face("sp_shide",p-kit.right*.065*s+Vector3.DOWN*.02,kit.right*s,Vector3.DOWN,Vector2(.13,.28),Vector2.ZERO,null,Vector2i.ONE,true)
	# 들보에 매단 알전구. 해가 지면 누군가 켠다
	stick("bw_dark",kit.p(1.55,y+.10,.45),kit.p(1.55,y-.22,.45),.012)
	kit.turn("br_globe",kit.p(1.55,y-.30,.45),[[.09,.0],[.07,.03],[.0,.05],[-.05,.0]],9)
	town.lamp(kit.p(1.55,y-.42,.40),"ffcf92",1.5,3.4)

# 위 통은 마시는 물, 아래 통은 담가 두는 물
func trough(u0: float,u1: float,d0: float,d1: float,y0: float,y1: float,full: float,wall_ := .09) -> void:
	for q: Array in [[u0,u1,d0,d0+wall_],[u0,u1,d1-wall_,d1],[u0,u0+wall_,d0+wall_,d1-wall_],[u1-wall_,u1,d0+wall_,d1-wall_]]:
		kit.quad("sp_stone",[kit.p(q[0],y1,q[2]),kit.p(q[1],y1,q[2]),kit.p(q[1],y0,q[2]),kit.p(q[0],y0,q[2])],[Vector2(q[0]-u0,0),Vector2(q[1]-u0,0),Vector2(q[1]-u0,y1-y0),Vector2(q[0]-u0,y1-y0)])
		kit.quad("sp_stone",[kit.p(q[1],y1,q[3]),kit.p(q[0],y1,q[3]),kit.p(q[0],y0,q[3]),kit.p(q[1],y0,q[3])],[Vector2(0,0),Vector2(q[1]-q[0],0),Vector2(q[1]-q[0],y1-y0),Vector2(0,y1-y0)])
		for e: float in [-1.,1.]: kit.flank("sp_stone",q[0] if e<0. else q[1],y0,y1,q[2],q[3],e)
		kit.flat("hu_conc",q[0],q[1],q[2],q[3],y1)
	kit.quad("sp_water",[kit.p(u0+wall_,full,d1-wall_),kit.p(u1-wall_,full,d1-wall_),kit.p(u1-wall_,full,d0+wall_),kit.p(u0+wall_,full,d0+wall_)],[Vector2(0,0),Vector2(1.5,0),Vector2(1.5,.75),Vector2(0,.75)])
const HIGH_Y := 3.20
const LOW_Y := 2.86
func water_sp() -> void:
	trough(1.02,2.42,.56,1.13,2.45,HIGH_Y,HIGH_Y-.035)
	trough(.84,1.72,-.02,.50,2.40,LOW_Y,LOW_Y-.05)
	# 돌 틈에 박은 대나무 물받이
	var a: Vector3 = kit.p(1.72,3.86,D_SP+.05)
	var b: Vector3 = kit.p(1.72,3.70,.70)
	kit.beam("bs_bamboo",a,b,.085,.06)
	kit.beam("sp_water",a+Vector3.UP*.032,b+Vector3.UP*.032-kit.deep*.005,.045,.006)
	for s: float in [-.16,.16]: kit.beam("bs_bamboo",kit.p(1.72+s,HIGH_Y-.02,.86),kit.p(1.72-s*.22,3.86,.86),.03,.03)
	stick("yt_rope" if town.sizes.has("yt_rope") else "sp_rope",kit.p(1.66,3.715,.86),kit.p(1.78,3.715,.86),.05)
	pour_(kit.p(1.72,3.69,.695),kit.p(1.72,HIGH_Y-.03,.655),.040)
	# 위 통의 이 빠진 자리로 넘친 물
	kit.box("sp_water",1.24,1.36,HIGH_Y-.005,HIGH_Y+.004,.53,.66)
	pour_(kit.p(1.30,HIGH_Y,.535),kit.p(1.30,LOW_Y-.045,.44),.075)
	pour_(kit.p(.96,LOW_Y,-.03),kit.p(.96,lie_sp(.96)+.04,-.10),.060)
	# 젖어 번들거리는 바닥
	for k: Array in [[.74,1.15,-.14,-.04]]: kit.flat("sp_water",k[0],k[1],k[2],k[3],lie_sp(.95)+.05)
func pour_(a: Vector3,b: Vector3,wide: float) -> void:
	for k: Array in [[kit.right,1.],[kit.deep,.7]]:
		var s: Vector3 = k[0]*wide*.5*k[1]
		for e: float in [1.,-1.]: kit.quad("sp_fall",[a-s*e,a+s*e,b+s*e*1.15,b-s*e*1.15],[Vector2(0,0),Vector2(.09,0),Vector2(.09,a.y-b.y),Vector2(0,a.y-b.y)])

func ball(title: String,o: Vector3,r: float) -> void: kit.turn(title,o,[[r,.0],[r*.7,r*.72],[.0,r],[-r*.7,r*.72],[-r,.0]],9)
func use_sp() -> void:
	# 아래 통에 담가 둔 것
	for k: Array in [[1.44,.16,.055],[1.55,.24,.050],[1.42,.29,.052],[1.56,.13,.046]]:
		ball("pz_red",kit.p(k[0],LOW_Y-.035,k[1]),k[2])
		kit.turn("gd_green",kit.p(k[0],LOW_Y-.035+k[2]*.96,k[1]),[[.012,.0],[.0,.022]],5)
	for k: Array in [[1.02,.16,.3],[1.07,.24,.1],[1.14,.17,-.2]]:
		var o: Vector3 = kit.p(k[0],LOW_Y-.04,k[1])
		var l: Vector3 = (kit.right*cos(k[2])+kit.deep*sin(k[2]))*.11
		kit.beam("gd_cuke",o-l,o+l,.036,.036)
	for k: Array in [[.98,.36],[1.07,.38]]:      # 라무네 두 병
		kit.turn("gk_paint1",kit.p(k[0],LOW_Y-.16,k[1]),[[.27,.0],[.27,.017],[.22,.017],[.19,.014],[.15,.030],[.0,.030]],9)
	# 국자 걸이: 위 통을 가로지른 대와 엎어 둔 국자 둘
	for u: float in [2.06,2.34]: kit.box("bs_bamboo",u-.014,u+.014,HIGH_Y,HIGH_Y+.10,.66,.69)
	for d: float in [.68,1.02]: kit.beam("bs_bamboo",kit.p(1.94,HIGH_Y+.02,d),kit.p(2.44,HIGH_Y+.02,d),.03,.03)
	for u: float in [2.08,2.22]:
		kit.beam("wb_pine",kit.p(u,HIGH_Y+.045,.50),kit.p(u,HIGH_Y+.055,.98),.018,.018)
		kit.turn("ch_cup" if false else "rl_steel",kit.p(u,HIGH_Y+.04,1.00),[[.085,.0],[.085,.045],[.0,.050]],10)
	# 못에 건 손잡이 컵과 수건, 솔
	var l := A_SP+.045
	kit.beam("wb_pine",kit.p(l,4.05,.18),kit.p(l,4.05,.98),.07,.03)
	for k: Array in [[.30,"pz_ivory"],[.48,"gk_paint1"]]:
		stick("rl_steel",kit.p(l,4.04,k[0]),kit.p(l+.06,4.03,k[0]),.012)
		kit.turn(k[1],kit.p(l+.06,3.93,k[0]),[[.085,.037],[.0,.032],[.0,.0]],10)
		wheel("rl_steel",kit.p(l+.06,3.985,k[0]-.045),kit.deep,Vector3.UP,.022,.007,0)
	for s: float in [1.,-1.]: town.face("ba_towel",kit.p(l+.045,4.04,.68 if s>0. else .90),kit.deep*s,Vector3.DOWN,Vector2(.22,.50),Vector2.ZERO,null,Vector2i.ONE,true)
	# 이름판은 왼쪽 담에, 맡긴 사람의 쪽지는 기둥에
	kit.box("wb_pine",.13,.57,3.62,4.69,-.075,-.045)
	board("sp_sign",Rect2(.13,3.62,.44,1.07),-.08)
	board("sp_note",Rect2(A_SP+.005,3.28,.20,.169),-.078)
	# 물 길으러 온 주전자와 양동이
	var g: Vector3 = w(2.84,.03,.88)
	var pail: Node3D = town.loose("cl_pail",g)
	pail.scale = Vector3.ONE*.85
	kit.turn("gk_paint3",w(2.88,.03,.50),[[.215,.0],[.20,.02],[.185,.03],[.18,.075],[.12,.11],[.03,.115],[.0,.10]],12)      # 주전자
	stick("gk_paint3",w(2.80,.10,.47),w(2.71,.19,.44),.028)
	for k: Array in [[[-.08,.17],[-.06,.28]],[[-.06,.28],[.06,.28]],[[.06,.28],[.08,.17]]]: stick("bw_dark",w(2.88+k[0][0],.03+k[0][1],.50),w(2.88+k[1][0],.03+k[1][1],.50),.014)
	life.later.append(["sp_boy_drink",w(1.96,.03,.16),WAY_SP+PI*.94])
	for k: Array in [[1.80,.505],[2.52,-.10]]: town.face("sp_crab",w(k[0],.032,k[1])+Vector3.UP*.06,kit.right,Vector3.DOWN,Vector2(.085,.06),Vector2.ZERO,null,Vector2i.ONE,true)

# 작은 돌부처: 누가 떠 준 붉은 모자와 턱받이, 물 한 컵과 꽃
func jizo_sp() -> void:
	var u := 3.62
	var y := lie_sp(u)
	kit.box("mw_cope",u-.36,u+.36,y-.06,y+.20,-.58,-.04)
	kit.box("hu_conc",u-.24,u+.24,y+.20,y+.36,-.47,-.09)
	var o: Vector3 = kit.p(u,y+.36,-.27)
	kit.turn("sl_grey",o,[[.07,.0],[.07,.13],[.05,.17],[.0,.175]],14)      # 연꽃 받침
	kit.turn("ot_granite",o,[[.48,.0],[.48,.06],[.44,.105],[.34,.125],[.18,.125],[.07,.14]],14)
	var h: Vector3 = o+Vector3.UP*.56
	kit.turn("ot_granite",h,[[.105,.0],[.085,.065],[.03,.10],[-.03,.10],[-.08,.065],[-.10,.0]],14)
	board("sp_face",Rect2(u-.085,h.y-.095,.17,.17),-.27-.102)
	kit.turn("sp_bib",h,[[.145,.0],[.125,.055],[.075,.098],[.035,.112],[.03,.104]],14)
	ball("sl_ivory",h+Vector3.UP*.155,.025)
	# 턱받이: 앞을 두른 천
	for i in 6:
		var a := lerpf(-1.15,1.15,i/6.)
		var b := lerpf(-1.15,1.15,(i+1)/6.)
		var at := func(q: float,r: float,z: float) -> Vector3: return o+kit.right*sin(q)*r-kit.deep*cos(q)*r+Vector3.UP*z
		var low := .25+.10*absf(a)
		var lob := .25+.10*absf(b)
		kit.quad("sp_bib",[at.call(a,.095,.465),at.call(b,.095,.465),at.call(b,.150,lob),at.call(a,.150,low)],[Vector2(i*.06,0),Vector2(i*.06+.06,0),Vector2(i*.06+.06,.24),Vector2(i*.06,.24)])
	stick("sl_ivory",o+kit.right*-.10+Vector3.UP*.462-kit.deep*.05,o+kit.right*.10+Vector3.UP*.462-kit.deep*.05,.012)
	# 지붕 대신 세운 넓은 돌 하나
	# 앞에 놓은 것: 컵의 물, 밀감 하나, 대나무 통의 붓꽃
	kit.turn("pz_ivory",kit.p(u-.10,y+.20,-.52),[[.065,.030],[.0,.026]],9)
	ball("pk_mikan",kit.p(u+.02,y+.235,-.525),.036)
	for s: float in [-1.,1.]:
		kit.turn("bs_bamboo",kit.p(u+.30*s,y+.20,-.46),[[.17,.0],[.17,.033],[.0,.033]],9)
		for e: float in [.3,1.9]:
			var r := Vector3(cos(e),0.,sin(e))
			town.face("sp_iris%d"%(0 if s>0. else 1),kit.p(u+.30*s,y+.34+.36,-.46)-r*.12,r,Vector3.DOWN,Vector2(.24,.37),Vector2.ZERO,null,Vector2i.ONE,true)
	life.later.append(["sp_gran_pray",Vector3(kit.p(u+.02,0.,-1.20).x,lie_sp(u)+.0,kit.p(u+.02,0.,-1.20).z),WAY_SP+PI])

# 넘친 물이 지나는 좁은 붓꽃 밭, 축축한 담의 고사리와 이끼
func green_sp() -> void:
	for q: Array in [[-.34,.72,-.50,-.42],[-.34,-.26,-.42,-.0],[.66,.74,-.42,-.0]]: kit.box("mw_cope",q[0],q[1],2.25,lie_sp(.2)+.10,q[2],q[3])
	kit.flat("ot_soil",-.28,.68,-.44,.0,lie_sp(.2)+.05)
	kit.flat("sp_water",-.20,.62,-.30,-.16,lie_sp(.2)+.056)
	for i in 15:
		var o: Vector3 = kit.p(dice.randf_range(-.24,.62),lie_sp(.2)+.04,[-.38,-.09][i%2]+dice.randfn()*.02)
		var s: float = dice.randf_range(.72,1.0)
		for e: float in [.0,1.5]:
			var r := Vector3.RIGHT.rotated(Vector3.UP,e+dice.randf()*.8)
			town.face("sp_iris%d"%(i%3%2),o-r*.344*s+Vector3.UP*1.06*s,r,Vector3.DOWN,Vector2(.6875,1.0625)*s,Vector2.ZERO,null,Vector2i.ONE,true)
	# 물 나오는 돌 틈 둘레
	for i in 40:
		var u := 1.72+dice.randfn()*.42
		if u<A_SP+.1 or u>B_SP-.1: continue
		blade_p("qt_fern" if i%3 else "mw_weed2",kit.p(u,3.92+dice.randfn()*.13-absf(u-1.72)*.25,D_SP-.05),dice.randf_range(.3,.62))
	for i in 26:
		var t := dice.randf()
		var right_ := i%2==0
		blade_p(["qt_fern","qt_grass0","mw_weed1"][i%3],kit.p((B_SP-.06) if right_ else (A_SP+.05),lie_sp(2.)+.0,lerpf(.1,D_SP-.08,t)),dice.randf_range(.25,.5))
	for i in 34:      # 담 밑
		var u := dice.randf_range(B_SP+.05,4.85) if i%3 else dice.randf_range(-.02,.1)
		if absf(u-3.62)<.38: continue
		blade_p(["qt_fern","qt_grass0","mw_weed2","qt_grass1"][i%4],w(u,-.02,-.10-.12*absf(dice.randfn())),dice.randf_range(.3,.7))
	# 이끼 덩이: 통의 테와 물길 턱
	for k: Array in [[1.08,HIGH_Y,.58],[1.50,HIGH_Y,.57],[2.36,HIGH_Y,.60],[.88,LOW_Y,.02],[1.66,LOW_Y,.0],[1.25,LOW_Y,-.01],[2.40,2.66,.55],[3.34,lie_sp(3.3)+.19,-.5],[3.92,lie_sp(3.9)+.19,-.5]]:
		blade_p("qt_moss%d"%(dice.randi()%2),kit.p(k[0],k[1]-.05,k[2]),.42)
	# 담 위에서 늘어진 덩굴 두 덩이. 지붕 양옆만
	var ivy := [[],[],[]]
	for g: Array in [[.30,.30,.62],[3.62,.50,1.25]]:
		for i in int(g[1]*190.):
			var off := dice.randfn()*.5
			var u: float = g[0]+off*g[1]
			var y := TOP_SP+.05
			var low: float = y-g[2]*exp(-off*off*2.2)*dice.randf_range(.3,1.15)
			var drift := dice.randfn()*.35
			while y>low:
				y -= dice.randf_range(.03,.055)
				u = clampf(u+(drift+dice.randfn()*.5)*.035,-.02,.72) if g[0]<1. else clampf(u+(drift+dice.randfn()*.5)*.035,B_SP+.03,3.98)
				var n: Vector3 = -kit.deep
				var p := n.slerp(Vector3(dice.randfn(),dice.randfn(),dice.randfn()).normalized(),.28).normalized()
				p = (p+Vector3.UP*.4).normalized()
				var side := Vector3.UP.cross(p).rotated(p,dice.randfn()*.35).normalized()
				var late: float = (TOP_SP-y)/g[2]+dice.randfn()*.3
				ivy[0 if late<.6 else 1 if late<1.1 else 2].append(Transform3D(Basis(side,p.cross(side),p)*dice.randf_range(.7,1.2),kit.p(u,y,-.07-dice.randf()*.06)))
	for k in 3: life.quiet.scatter("qt_ivy%d"%k,ivy[k],false)
