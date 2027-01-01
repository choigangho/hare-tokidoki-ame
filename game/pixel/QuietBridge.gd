extends "res://pixel/QuietWhite.gd"
# 시장과 비탈을 잇는 육교(QuietLife.gd 가 부른다). 놓인 자리, 기둥, 계단의 방향과 참은 거리 사진을 따른다.
# 몸통: 얇은 상판이 계단 머리에서 벌어지고, 그 밑으로 계단의 옆판이 비스듬히 파고들어 한 덩어리가 된다. 둥근 기둥 둘이 그 자리를 받친다.
# 쉬는 자리: 철길 쪽 보도의 굵은 기둥 위에서 양쪽으로 세 단씩 내려앉은 나무 마루. 양쪽 다 나무 천장의 긴 지붕을 얹고, 돌 테두리로 마루를 두른다.
# 난간: 모서리를 깎은 굵은 돌 손잡이 밑에 짙은 밤색 쇠살. 칸 가운데마다 살이 비스듬히 엇갈린다.
# 밑: 실제 강철 육교의 차례를 따른다. 바닥판 → 가로보 → 세로로 긴 큰 보 → 받침 → 양쪽으로 팔을 뻗은 기둥머리 → 기둥.
#     쉬는 자리의 가로보는 큰 보에서 밖으로 내밀고, 그 끝을 기둥머리 위의 곁보가 한 번 더 받친다.
const TOP_ := 6.29
const MID_X := -13.275
const HEAD_Z := -15.44     # 계단 머리
const END_Z := -41.9       # 비탈 쪽 끝
const HALF_ := 1.375
const HEAD_ := 1.86        # 계단 머리의 반너비. 기둥을 덮는다
const SIT_ := TOP_-.51     # 쉬는 자리의 마루
const AXIS_ := -28.80      # 기둥, 쉬는 자리, 내려가는 단, 지붕이 모두 이 z 를 가운데로 마주 본다
const BAY := [3.98,HALF_,AXIS_-2.2,AXIS_+2.2]      # 쉬는 자리. 다리 가운데에서 바깥 끝과 안쪽 끝까지, 북, 남
const GATE := [AXIS_-.85,AXIS_+.85]      # 내려가는 단의 북, 남
const PIER_ := Vector2(MID_X,AXIS_)      # 굵은 기둥. 보도의 울타리 쪽에 붙는다
const LEGS := [Vector2(MID_X-1.58,-16.12),Vector2(MID_X+1.58,-16.12)]      # 계단 머리의 두 기둥
const LAMP_ := Vector2(MID_X+1.05,-31.9)
const FOOT_ := -5.0
const RUN_ := .264
const RISE_ := .17
const LOWER := 26          # 참까지의 단
const REST_ := 1.2         # 참의 길이
const STEPS_ := 37
# 계단 옆판의 윗선과 밑선 [z, 높이]
const SKIRT_ := [[-4.88,.25],[-11.6,4.57],[-12.55,4.57],[HEAD_Z,6.40]]
const BELLY_ := [[-6.3,.0],[-11.5,3.20],[-12.6,3.28],[-17.5,TOP_-.60]]
const SEAT_ := [.43,1.32]  # 의자의 폭과 길이
var petals: Array = []

static func half_(z: float) -> float: return lerpf(HALF_,HEAD_,smoothstep(-20.2,-16.3,z))
static func edge_(z: float,side: float,y := 0.) -> Vector3: return Vector3(MID_X+side*half_(z),TOP_+y,z)
static func along_(line: Array,z: float) -> float:      # z 가 줄어드는 꺾은선의 높이
	for i in line.size()-1:
		if z>=line[i+1][0]: return lerpf(line[i][1],line[i+1][1],clampf((z-line[i][0])/(line[i+1][0]-line[i][0]),0.,1.))
	return line[-1][1]
static func riser_(i: int) -> float: return FOOT_-RUN_*i if i<LOWER else FOOT_-RUN_*(i-1)-REST_
# 걸을 자리: [서, 동, 북, 남, 북쪽 높이, 남쪽 높이]
static func ways_() -> Array:
	var a := riser_(LOWER-1)
	var b := riser_(LOWER)
	return [[-14.4,-12.15,a,-4.7,RISE_*LOWER,0.],[-14.4,-12.15,b-.02,a+.02,RISE_*LOWER,RISE_*LOWER],[-14.4,-12.15,HEAD_Z-.02,b,TOP_,RISE_*LOWER],
		[MID_X-1.12,MID_X+1.12,END_Z-.2,HEAD_Z+.1,TOP_,TOP_]]+ways_bay(1.)+ways_bay(-1.)
static func ways_bay(side: float) -> Array:
	var out := []
	for k: Array in [[0.,HALF_+.07,TOP_],[HALF_+.05,HALF_+.39,TOP_-.17],[HALF_+.37,HALF_+.73,TOP_-.34]]: out.append([k[0],k[1],GATE[0]+.2,GATE[1]-.2,k[2],k[2]])
	out.append([HALF_+.71,BAY[0]-.28,BAY[2]+.28,BAY[3]-.28,SIT_,SIT_])
	return out.map(func(k: Array) -> Array: return [minf(MID_X+side*k[0],MID_X+side*k[1]),maxf(MID_X+side*k[0],MID_X+side*k[1]),k[2],k[3],k[4],k[5]])
static func blocks_() -> Array:
	return [[LAMP_.x-.40,LAMP_.x+.5,LAMP_.y-.40,LAMP_.y+.40,TOP_],[-11.35,-10.8,BAY[2],BAY[2]+.95,SIT_],[MID_X+BAY[0]-.62,MID_X+BAY[0],AXIS_-1.55,AXIS_-.65,SIT_],
		[MID_X-BAY[0],MID_X-BAY[0]+.72,AXIS_-1.35,AXIS_+1.35,SIT_],
		[-15.6,-7.95,-13.95,-12.55,.4]]      # 마지막은 계단 밑에 댄 자전거(QuietUnder.gd)

var thin_b := {}
func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 1717
	start(life.village,Vector3.ZERO,0.)
	deck_b()
	shell_b()
	stair_b()
	for side: float in [1.,-1.]: bay_b(side)
	for k: Array in [["br_deck",1.,Vector2(.242,.25)],["br_tread",.75,Vector2.ZERO],["br_cap",.85,Vector2(1.5,9.)],["br_stone",.6,Vector2.ZERO]]:
		town.skin(k[0]).set_shader_parameter("gloss",k[1])
		town.skin(k[0]).set_shader_parameter("slab",k[2])
	town.skin("br_deck").set_shader_parameter("hall",Vector4(MID_X,HALF_-.1,TOP_,1.))
	town.skin("br_deck").set_shader_parameter("hall_z",Vector4(GATE[0],GATE[1],BAY[2],BAY[3]))
	frame_b()
	piers_b()
	rails_b()
	lamp_b()
	rest_b()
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
	for title: String in leaf_p: life.quiet.scatter(title,leaf_p[title],false)

func line_(a: float,b: float,step: float) -> Array:      # a 에서 b 까지 나눈 z
	var n := maxi(1,ceili(absf(b-a)/step))
	return range(n+1).map(func(i: int) -> float: return lerpf(a,b,float(i)/n))
# out 쪽을 보는 네모. 그림 자리는 귀마다 준다
func skin_(title: String,v: Array,t: Array,out: Vector3) -> void:
	var r: Vector3 = v[1]-v[0]
	if r.cross(v[0]-v[3]).dot(out)<0.:
		v = [v[1],v[0],v[3],v[2]]
		t = [t[1],t[0],t[3],t[2]]
	kit.quad(title,v,t)

# --- 상판과 몸통 ---------------------------------------------------------------
func deck_b() -> void:
	var zs := line_(HEAD_Z,END_Z,.5)
	for i in zs.size()-1:
		var v := [edge_(zs[i+1],-1.),edge_(zs[i+1],1.),edge_(zs[i],1.),edge_(zs[i],-1.)]
		kit.quad("br_deck",v,v.map(func(o: Vector3) -> Vector2: return Vector2(o.x-MID_X+2.,o.z+80.)))
	# 비탈 쪽 끝을 받치는 시멘트 벽
	kit.stand(Vector3(MID_X,0.,END_Z),0.)
	kit.box("hu_conc",-1.75,1.75,1.5,TOP_-.02,-1.2,.35)
	kit.box("br_step",-1.40,1.40,TOP_-.03,TOP_+.012,.0,.30)

func shell_b() -> void:
	var zs := line_(HEAD_Z,END_Z+.3,.4)
	var cut := func(z: float,side: float) -> Array:      # 반듯한 앞판, 그 밑의 안으로 접힌 턱, 배
		var h := half_(z)
		return [Vector2(h+.05,.02),Vector2(h+.05,-.60),Vector2(h-.07,-.60),Vector2(h-.09,-.64),Vector2(h*.5,-.68),Vector2(0.,-.70)].map(func(q: Vector2) -> Vector3: return Vector3(MID_X+side*q.x,TOP_+q.y,z))
	for side: float in [-1.,1.]:
		for i in zs.size()-1:
			var a: Array = cut.call(zs[i],side)
			var b: Array = cut.call(zs[i+1],side)
			for k in 5:
				var title := "br_side" if k<1 else "br_soffit" if k<3 else "br_slab"
				var t: Array = [[zs[i],k*.45],[zs[i+1],k*.45],[zs[i+1],k*.45+.62],[zs[i],k*.45+.62]].map(func(q: Array) -> Vector2: return Vector2(-q[0],q[1]))
				skin_(title,[a[k],b[k],b[k+1],a[k+1]],t,Vector3(side,.0,.0) if k==0 else Vector3(side*.05,-1.,0.))
			# 앞판 밑을 두른 쇠 턱
			kit.stand(a[1],atan2(-(b[1]-a[1]).z,(b[1]-a[1]).x))
			kit.beam("br_side",a[1]+Vector3(side*.015,.035,0.),b[1]+Vector3(side*.015,.035,0.),.07,.055)
	# 계단 머리의 반듯한 마구리
	var w := HEAD_+.05
	for side: float in [-1.,1.]:
		var v := [Vector3(MID_X+side*HALF_,TOP_+.02,HEAD_Z),Vector3(MID_X+side*w,TOP_+.02,HEAD_Z),Vector3(MID_X+side*w,TOP_-.60,HEAD_Z),Vector3(MID_X+side*HALF_,TOP_-.60,HEAD_Z)]
		skin_("br_side",v,[Vector2(.1,0),Vector2(.1+w-HALF_,0),Vector2(.1+w-HALF_,.62),Vector2(.1,.62)],Vector3.BACK)

# --- 계단: 옆판이 상판 밑으로 파고든다 ---------------------------------------------------
func stair_b() -> void:
	var x0 := MID_X-HALF_
	var wide := HALF_*2.
	for i in STEPS_:
		var z := riser_(i)
		var y := RISE_*(i+1)
		var z1 := riser_(i+1) if i<STEPS_-1 else z-.02
		if i==LOWER-1: z1 = z-REST_
		var flip := i%2==1      # 단마다 그림의 다른 데를 쓴다
		var u := [0.,wide] if not flip else [wide,0.]
		var v0 := fmod(i*1.37,3.6)
		skin_("br_rise",[Vector3(x0,y,z),Vector3(x0+wide,y,z),Vector3(x0+wide,y-RISE_,z),Vector3(x0,y-RISE_,z)],[Vector2(u[0],i*.17),Vector2(u[1],i*.17),Vector2(u[1],i*.17+.17),Vector2(u[0],i*.17+.17)],Vector3.BACK)
		if i<STEPS_-1:
			skin_("br_tread",[Vector3(x0,y,z1),Vector3(x0+wide,y,z1),Vector3(x0+wide,y,z),Vector3(x0,y,z)],[Vector2(u[0],v0),Vector2(u[1],v0),Vector2(u[1],v0+z-z1),Vector2(u[0],v0+z-z1)],Vector3.UP)
		kit.stand(Vector3(MID_X,y,z),0.)
		kit.box("br_nose",-HALF_+.05,HALF_-.05,-.022,.006,-.012,.045)      # 미끄럼막이
	var zs := [-4.88,-6.3,-8.,-9.8,-11.5,-11.6,-12.55,-12.6,-14.,HEAD_Z,-16.5,-17.5]
	for side: float in [-1.,1.]:
		for i in zs.size()-1:
			var a: float = zs[i]
			var b: float = zs[i+1]
			var hi := func(z: float) -> float: return along_(SKIRT_,z) if z>HEAD_Z-.01 and b>=HEAD_Z-.01 else TOP_-.60
			var v := [Vector2(a,hi.call(a)),Vector2(b,hi.call(b)),Vector2(b,along_(BELLY_,b)),Vector2(a,along_(BELLY_,a))]
			var t := v.map(func(q: Vector2) -> Vector2: return Vector2(-q.x,7.5-q.y))
			for face: float in [1.,-1.]:      # 바깥면과 안면
				var x := MID_X+side*(HALF_+(.045 if face>0. else .0))
				skin_("br_side",v.map(func(q: Vector2) -> Vector3: return Vector3(x,q.y,q.x)),t,Vector3(side*face,0.,0.))
			var s := [Vector3(MID_X,0.,0.)+Vector3(side*HALF_*1.03,along_(BELLY_,a),a),Vector3(MID_X,along_(BELLY_,a),a),Vector3(MID_X,along_(BELLY_,b),b),Vector3(MID_X,0.,0.)+Vector3(side*HALF_*1.03,along_(BELLY_,b),b)]
			if i>0: skin_("br_soffit",s,s.map(func(q: Vector3) -> Vector2: return Vector2(-q.z,q.x-MID_X+1.5)),Vector3(0.,-1.,.01))
		# 윗선의 접은 턱, 밑선의 띠쇠, 판을 이은 자리의 덧판
		for line: Array in [SKIRT_,BELLY_]:
			for i in line.size()-1:
				var p := Vector3(MID_X+side*(HALF_+.022),line[i][1],line[i][0])
				var q := Vector3(p.x,line[i+1][1],line[i+1][0])
				kit.stand(p,PI*.5)
				kit.beam("br_side",p,q,.05,.085)
		kit.stand(Vector3(MID_X+side*(HALF_+.05),0.,0.),PI*.5)
		for z: float in [-8.6,-14.6]:
			var top := along_(SKIRT_,z)-.03
			kit.box("br_side",-z-.06,-z+.06,along_(BELLY_,z)+.04,top,-.012,.012)
		# 안을 들여다보는 네모난 구멍
		kit.box("br_side",16.78,17.02,TOP_-.96,TOP_-.72,-.012,.012)
		kit.box("bw_dark",16.82,16.98,TOP_-.92,TOP_-.76,-.016,.016)
	# 발치의 네모 돌기둥
	for side: float in [-1.,1.]: newel_(Vector3(MID_X+side*(HALF_+.02),-.05,-4.84),1.34)

# --- 세 단 내려앉은 쉬는 자리 -------------------------------------------------------
func bay_b(side: float) -> void:
	var at := func(u: float,y: float,z: float) -> Vector3: return Vector3(MID_X+side*u,y,z)
	var w: float = BAY[0]
	var e: float = BAY[1]
	var n: float = BAY[2]
	var s: float = BAY[3]
	var deep := func(_z: float) -> float: return SIT_-.16
	var out := Vector3(side,0.,0.)
	var box := func(title: String,u0: float,u1: float,y0: float,y1: float,z0: float,z1: float) -> void:
		kit.stand(Vector3.ZERO,0.)
		kit.box(title,minf(MID_X+side*u0,MID_X+side*u1),maxf(MID_X+side*u0,MID_X+side*u1),y0,y1,-z1,-z0)
	skin_("br_plank",[at.call(w,SIT_,n),at.call(e,SIT_,n),at.call(e,SIT_,s),at.call(w,SIT_,s)],[Vector2(n+40.,w),Vector2(n+40.,e),Vector2(s+40.,e),Vector2(s+40.,w)],Vector3.UP)
	# 바깥으로 갈수록 얇아지는 날개
	skin_("br_side",[at.call(w+.04,SIT_+.03,n),at.call(w+.04,SIT_+.03,s),at.call(w+.04,SIT_-.25,s),at.call(w+.04,SIT_-.25,n)],[Vector2(0,0),Vector2(s-n,0),Vector2(s-n,.28),Vector2(0,.28)],out)
	var zs := line_(s,n,.4)
	for i in zs.size()-1:
		var a: float = zs[i]
		var b: float = zs[i+1]
		skin_("br_slab",[at.call(w+.04,SIT_-.16,a),at.call(e-.3,deep.call(a),a),at.call(e-.3,deep.call(b),b),at.call(w+.04,SIT_-.16,b)],[Vector2(-a,0),Vector2(-a,2.9),Vector2(-b,2.9),Vector2(-b,0)],Vector3.DOWN)
	for k: Array in [[n,Vector3.FORWARD],[s,Vector3.BACK]]:
		skin_("br_side",[at.call(w+.04,SIT_+.03,k[0]),at.call(e,SIT_+.03,k[0]),at.call(e,deep.call(k[0]),k[0]),at.call(w+.04,SIT_-.25,k[0])],[Vector2(0,0),Vector2(2.64,0),Vector2(2.64,SIT_+.03-deep.call(k[0])),Vector2(0,.28)],k[1])
	# 마루를 두른 돌 테두리. 마루널은 그 안에 끼운 듯 조금 낮다
	box.call("br_stone",w-.24,w+.07,SIT_-.10,SIT_+.035,n-.03,s+.03)
	for z: Array in [[n-.03,n+.24],[s-.24,s+.03]]: box.call("br_stone",e+.05,w-.24,SIT_-.10,SIT_+.035,z[0],z[1])
	for z: Array in [[n+.24,GATE[0]],[GATE[1],s-.24]]: box.call("br_stone",e+.04,e+.10,SIT_-.02,SIT_+.16,z[0],z[1])
	# 다리 바닥과 같은 돌로 놓은 두 단. 디딤돌 끝이 조금 내민다
	for i in 2:
		var y := TOP_-.17*(i+1)
		var u := e+.05+.34*i
		box.call("br_side",u,u+.31,SIT_,y-.055,GATE[0]+.03,GATE[1]-.03)
		box.call("br_stone",u-.01,u+.345,y-.06,y+.003,GATE[0],GATE[1])
		box.call("br_brass",u+.285,u+.30,y-.01,y+.007,GATE[0]+.04,GATE[1]-.04)
	box.call("br_stone",e-.16,e+.06,TOP_-.06,TOP_+.006,GATE[0],GATE[1])
	box.call("br_brass",e+.0,e+.015,TOP_-.01,TOP_+.010,GATE[0]+.04,GATE[1]-.04)
	if side>0.:
		for c: float in [(GATE[0]+n)*.5+.03,(GATE[1]+s)*.5-.03]: seat_(at.call(e+.13+SEAT_[0]*.5,SIT_,c),1.04)
	else: seat_(at.call(w-.46,SIT_,AXIS_),2.4)      # 시장과 산을 보는 긴 의자
	canopy_(side)

# 돌 받침 둘에 두꺼운 나무를 얹은 의자
func seat_(o: Vector3,long: float) -> void:
	kit.stand(o,PI*.5)
	var l: float = long*.5
	var w: float = SEAT_[0]
	for i in 3: kit.box("br_bench",-l,l,.355,.43,-w*.5+i*w/3.+.008,-w*.5+(i+1)*w/3.-.008)
	for u: float in [-l+.24,l-.24]:
		kit.box("br_stone",u-.10,u+.10,.0,.325,-w*.5+.05,w*.5-.05)
		kit.box("br_iron",u-.08,u+.08,.325,.355,-w*.5+.03,w*.5-.03)

# 쉬는 자리를 통째로 덮는 지붕. 기둥 둘에서 팔을 벌려 도리 셋을 받치고, 그 위에 나무 서까래와 널 천장, 이은 쇠지붕을 얹는다.
# 다리 쪽이 낮고 바깥이 들려 하늘이 트인다. 빗물은 낮은 쪽 물받이로 모여 기둥을 타고 내려간다
static func lift_(u: float) -> float: return SIT_+2.84+.50*pow(clampf((u-1.0)/3.1,0.,1.),1.55)
func canopy_(side: float) -> void:
	var at := func(u: float,y: float,z: float) -> Vector3: return Vector3(MID_X+side*u,y,z)
	var n: float = BAY[2]-.22
	var s: float = BAY[3]+.22
	var us := line_(1.0,4.1,.31)
	for i in us.size()-1:
		var a: float = us[i]
		var b: float = us[i+1]
		for k: Array in [["br_roof",.15,Vector3.UP],["br_ceil",.045,Vector3.DOWN]]:
			skin_(k[0],[at.call(a,lift_(a)+k[1],n),at.call(b,lift_(b)+k[1],n),at.call(b,lift_(b)+k[1],s),at.call(a,lift_(a)+k[1],s)],[Vector2(0.,a),Vector2(0.,b),Vector2(s-n,b),Vector2(s-n,a)],k[2])
		for z: float in [n,s]:      # 옆 처마: 두께가 보이는 마구리
			kit.stand(at.call(a,0.,z),0.)
			kit.beam("br_iron",at.call(a,lift_(a)+.095,z),at.call(b,lift_(b)+.095,z),.15,.05)
			kit.beam("br_bench",at.call(a,lift_(a)+.035,z),at.call(b,lift_(b)+.035,z),.05,.12)
		for j in 9:      # 서까래
			var z := lerpf(n+.16,s-.16,j/8.)
			kit.stand(at.call(a,0.,z),0.)
			kit.beam("br_bench",at.call(a,lift_(a)+.005,z),at.call(b,lift_(b)+.005,z),.085,.05)
	kit.stand(at.call(0.,0.,0.),PI*.5)
	kit.beam("br_iron",at.call(4.1,lift_(4.1)+.095,n-.02),at.call(4.1,lift_(4.1)+.095,s+.02),.15,.05)
	kit.beam("br_iron",at.call(.97,lift_(1.)+.075,n-.05),at.call(.97,lift_(1.)+.075,s+.05),.13,.13)      # 물받이
	for u: float in [1.25,2.35,3.55]: kit.beam("br_iron",at.call(u,lift_(u)-.09,n+.10),at.call(u,lift_(u)-.09,s-.10),.11,.06)      # 도리
	for z: float in [GATE[0]-.17,GATE[1]+.17]:
		var foot: Vector3 = at.call(1.53,SIT_,z)
		kit.stand(foot,0.)
		kit.box("br_stone",-.13,.13,.0,.58,-.13,.13)
		kit.box("br_iron",-.085,.085,.58,.61,-.085,.085)
		for g: float in [-.045,.045]: kit.box("br_iron",-.055,.055,.60,2.62,g-.014,g+.014)      # 두 장을 맞댄 쇠기둥
		for y: float in [1.15,1.75,2.3]: kit.box("br_brass",-.022,.022,y-.022,y+.022,-.064,.064)
		kit.pipe("br_iron",-side*.10,.0,.58,2.90,.028)      # 빗물 홈통
		arm_("br_iron",at.call(1.53,SIT_+1.95,z),at.call(3.55,lift_(3.55)-.15,z),.15,.06,.045,Vector3.UP*-.17)
		arm_("br_iron",at.call(1.53,SIT_+2.25,z),at.call(1.22,lift_(1.2)-.14,z),.07,.05,.045,Vector3.ZERO)
		var far := n+.35 if z<AXIS_ else s-.35
		for u: float in [1.53]: arm_("br_iron",at.call(u,SIT_+1.95,z),at.call(u,lift_(u)-.14,far),.12,.05,.045,Vector3.UP*-.12)
		kit.turn("br_globe",at.call(2.35,lift_(2.35)-.34,z),[[.14,.0],[.14,.05],[.10,.085],[.02,.085],[-.02,.05],[-.03,.0]],12)
		kit.pipe("br_iron",side*(2.35-1.53),.0,lift_(2.35)-SIT_-.20,lift_(2.35)-SIT_-.10,.012)
	town.lamp(at.call(2.5,lift_(2.5)-.45,AXIS_),"ffcf90",1.1,4.6)

# 휘어 오르는 팔. 굵기는 a 쪽에서 b 쪽으로 준다
func arm_(title: String,a: Vector3,b: Vector3,thick0: float,thick1: float,wide: float,bow: Vector3,lip := 0.) -> void:
	var at := func(t: float) -> Vector3: return a.lerp(b,t)+bow*(-1.)*sin(t*PI)
	kit.stand(a,atan2(-(b-a).z,(b-a).x))
	var n := 9
	for i in n:
		var p: Vector3 = at.call(float(i)/n)
		var q: Vector3 = at.call((i+1.06)/n)
		var h := lerpf(thick0,thick1,(i+.5)/n)
		kit.beam(title,p,q,h,wide)
		if lip>0.:      # 위아래의 날개판
			var up: Vector3 = (q-p).normalized().cross(kit.deep).normalized()
			for g: float in [-.5,.5]: kit.beam(title,p+up*h*g,q+up*h*g,.03,lip)

func newel_(o: Vector3,high := 1.20) -> void:      # 모서리마다 서는 네모 돌기둥
	kit.stand(o,0.)
	kit.box("br_stone",-.135,.135,.0,high-.07,-.135,.135)
	kit.box("br_stone",-.155,.155,high-.07,high-.02,-.155,.155)
	kit.box("br_stone",-.12,.12,high-.02,high+.015,-.12,.12)

# --- 난간: 모서리를 깎은 굵은 돌과 그 밑의 쇠살 -------------------------------------------
func rails_b() -> void:
	var main := func(a: float,b: float,side: float) -> Array: return line_(a,b,.5).map(func(z: float) -> Vector3: return edge_(z,side))
	for side: float in [-1.,1.]:
		rail_(main.call(HEAD_Z-.03,GATE[1]+.03,side),side)
		rail_(main.call(GATE[0]-.03,END_Z+.3,side),side)
		rail_([Vector3(MID_X+side*HEAD_,TOP_,HEAD_Z-.05),Vector3(MID_X+side*(HALF_+.02),TOP_,HEAD_Z-.05)],-side)
		rail_(SKIRT_.map(func(k: Array) -> Vector3: return Vector3(MID_X+side*(HALF_+.022),k[1],k[0])),side,false)
		var w := MID_X+side*(BAY[0]-.05)
		var e := MID_X+side*(BAY[1]+.08)
		rail_([Vector3(e,SIT_,BAY[3]-.05),Vector3(w,SIT_,BAY[3]-.05)],side)
		rail_([Vector3(w,SIT_,BAY[3]-.05),Vector3(w,SIT_,BAY[2]+.05)],side)
		rail_([Vector3(w,SIT_,BAY[2]+.05),Vector3(e,SIT_,BAY[2]+.05)],side)
		for z: float in [BAY[2]+.05,BAY[3]-.05]: newel_(Vector3(w,SIT_,z))
		for z: float in GATE: newel_(Vector3(MID_X+side*HALF_,TOP_,z))
		newel_(Vector3(MID_X+side*HEAD_,TOP_,HEAD_Z-.05))
		newel_(Vector3(MID_X+side*(HALF_+.02),TOP_,HEAD_Z-.03))
		newel_(Vector3(MID_X+side*HALF_,TOP_,END_Z+.3))

# 손잡이 돌의 단면. 밖에서 안으로 [옆, 높이]
const CAP_ := [[.125,.985],[.125,1.045],[.060,1.115],[-.045,1.115],[-.125,1.035],[-.125,.985]]
func rail_(line: Array,side: float,sill := true) -> void:
	var gone := [0.]
	for i in line.size()-1: gone.append(gone[-1]+(line[i] as Vector3).distance_to(line[i+1]))
	var total: float = gone[-1]
	var at := func(t: float) -> Vector3:
		var i := 0
		while i<line.size()-2 and gone[i+1]<t: i += 1
		return (line[i] as Vector3).lerp(line[i+1],clampf((t-gone[i])/(gone[i+1]-gone[i]),0.,1.))
	var outs := []
	for i in line.size():
		var u: Vector3 = (line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)])
		outs.append(Vector3(-u.z,0.,u.x).normalized()*side)
	for i in line.size()-1:
		var a: Vector3 = line[i]
		var b: Vector3 = line[i+1]
		kit.stand(a,atan2(-(b-a).z,(b-a).x))
		if sill: kit.beam("br_side",a+Vector3.UP*.035,b+Vector3.UP*.035,.07,.15)
		for k: Array in [[.135,.045,.05],[.945,.045,.06],[.80,.022,.03]]: kit.beam("br_iron",a+Vector3.UP*k[0],b+Vector3.UP*k[0],k[1],k[2])
		var along := 0.
		for j in CAP_.size():
			var p: Array = CAP_[j]
			var q: Array = CAP_[(j+1)%CAP_.size()]
			var w := Vector2(q[0]-p[0],q[1]-p[1]).length()
			var face: Vector3 = (outs[i] as Vector3)*(p[0]+q[0])*.5+Vector3.UP*((p[1]+q[1])*.5-1.045)
			skin_("br_cap",[a+outs[i]*p[0]+Vector3.UP*p[1],b+outs[i+1]*p[0]+Vector3.UP*p[1],b+outs[i+1]*q[0]+Vector3.UP*q[1],a+outs[i]*q[0]+Vector3.UP*q[1]],
				[Vector2(gone[i],along),Vector2(gone[i+1],along),Vector2(gone[i+1],along+w),Vector2(gone[i],along+w)],face)
			along += w
	# 칸: 굵은 살 사이에 가는 살을 세우고, 가운데에는 위아래로 좁아지는 살을 엇갈린다
	var n := maxi(1,roundi(total/1.5))
	var long := total/n
	var bar := func(t0: float,y0: float,t1: float,y1: float,wide: float,deep: float) -> void:
		var a: Vector3 = at.call(t0)
		var b: Vector3 = at.call(t1)
		var d: Vector3 = at.call(minf(t0+.05,total))-at.call(maxf(t0-.05,0.))
		kit.stand(a,atan2(-d.z,d.x))
		kit.beam("br_iron",a+Vector3.UP*y0,b+Vector3.UP*y1,wide,deep)
	for k in n+1:
		var t := clampf(k*long,.03,total-.03)
		bar.call(t,.02,t,.97,.055,.075)
	var keep: Dictionary = town.bins
	if line[0].z<-34. and line[-1].z<-34.: town.bins = thin_b
	for k in n:
		var c := (k+.5)*long
		var half := minf(.19,long*.25)
		for g: float in [-1.,1.]:
			bar.call(c+g*.015,.15,c+g*half,.93,.020,.030)
			bar.call(c+g*half,.15,c+g*.015,.93,.020,.016)
			bar.call(c+g*(half+.035),.15,c+g*(half+.035),.93,.030,.034)
			var m := int((long*.5-half-.06)/.105)
			for j in m:
				var t := c+g*lerpf(half+.035,long*.5,(j+1.)/(m+1.))
				bar.call(t,.15,t,.93,.016,.030)
	town.bins = keep

# --- 기둥 -------------------------------------------------------------------
func piers_b() -> void:
	kit.stand(Vector3.ZERO,0.)
	for k: Vector2 in LEGS:      # 계단 머리. 앞판 밑에 곧바로 닿는다
		var o := Vector3(k.x,0.,k.y)
		kit.turn("br_side",o,[[TOP_-.58,.0],[TOP_-.58,.285],[-.2,.28]],18)
		kit.turn("br_side",o,[[TOP_-.60,.28],[TOP_-.60,.325],[TOP_-.66,.325],[TOP_-.66,.28]],18)
		kit.turn("br_side",o,[[3.02,.28],[3.02,.290],[2.98,.290],[2.98,.28]],18)
		kit.turn("hu_conc",o,[[.50,.28],[.49,.37],[-.2,.38]],14)
		kit.turn("br_stone",o,[[.98,.28],[.96,.36],[.88,.385],[-.2,.40]],14)      # 돌 신발
	# 두 기둥을 잇는 가로보. 계단의 상자가 받침 둘을 거쳐 그 위에 앉는다
	head_(Vector3(MID_X,4.93,LEGS[0].y),1.58,.42,.42,.36,[.85])
	# 철길 쪽 보도의 굵은 기둥과 그 머리보
	var p := Vector3(PIER_.x,0.,PIER_.y)
	kit.turn("br_side",p,[[4.05,.45],[.0,.45]],20)
	kit.turn("br_side",p,[[2.66,.45],[2.66,.462],[2.60,.462],[2.60,.45]],20)
	kit.turn("br_stone",p,[[1.34,.45],[1.31,.56],[1.20,.60],[.2,.64]],16)
	head_(p+Vector3.UP*4.93,3.38,.98,.36,.66,[GIRD_,SIDE_])
	# 바닥의 빗물을 모아 기둥 옆으로 곧게 내리는 홈통
	var q := p+Vector3(.22,0.,.52)
	kit.turn("br_iron",q,[[5.56,.0],[5.56,.10],[5.44,.10],[5.36,.045],[1.2,.045]],10)
	for y: float in [1.9,2.9,3.8,4.6]:
		kit.turn("br_iron",q,[[y+.03,.045],[y+.03,.062],[y-.03,.062],[y-.03,.045]],8)
		kit.stand(q,0.)
		kit.box("br_iron",-.015,.015,y-.02,y+.02,.05,.17)
	for side: float in [-1.,1.]:      # 머리보 밑의 등이 보도를 비춘다
		var o := p+Vector3(side*1.75,4.24,0.)
		kit.turn("br_iron",o,[[.16,.0],[.16,.13],[.0,.15]],12)
		kit.turn("br_globe",o,[[.0,.13],[-.05,.10],[-.08,.0]],12)
	town.lamp(Vector3(MID_X,3.3,PIER_.y+1.0),"ffcf90",1.1,5.5)
	# 비탈 쪽의 가는 기둥 둘
	for z: float in [-37.9,-39.2]:
		kit.turn("br_side",Vector3(MID_X,0.,z),[[5.1,.19],[-.2,.19]],12)
		head_(Vector3(MID_X,5.25,z),1.08,.32,.20,.30,[GIRD_])

# --- 밑의 뼈대 ----------------------------------------------------------------
const GIRD_ := .85      # 큰 보 둘. 다리 가운데에서
const SIDE_ := 2.95      # 쉬는 자리의 곁보
static func gird_(z: float) -> float:      # 큰 보의 높이. 굵은 기둥 위에서 깊고, 전철 줄이 지나는 데서는 얕다
	return lerpf(.27 if z<PIER_.y else .40,.57,smoothstep(2.3 if z<PIER_.y else 4.5,.55,absf(z-PIER_.y)))
# I 모양 보: 가운데 얇은 판과 위아래 날개. 위는 반듯하고 밑이 h0 에서 h1 로 바뀐다
func ibeam_(a: Vector3,b: Vector3,h0: float,h1: float,wide: float,web := .03) -> void:
	kit.stand(a,atan2(-(b-a).z,(b-a).x))
	var n: Vector3 = kit.deep
	var l := a.distance_to(b)
	var d := Vector3.DOWN
	for g: float in [-.5,.5]: skin_("br_side",[a+n*web*g,b+n*web*g,b+n*web*g+d*h1,a+n*web*g+d*h0],[Vector2(a.z,.3),Vector2(a.z+l,.3),Vector2(a.z+l,.3+h1),Vector2(a.z,.3+h0)],n*g)
	kit.beam("br_side",a+d*.015,b+d*.015,.03,wide)
	kit.beam("br_side",a+d*h0,b+d*h1,.032,wide)
func frame_b() -> void:
	var top := TOP_-.67
	var low := SIT_-.15
	var rib := func(u: float,z: float,h: float,y: float) -> void:      # 세로로 덧댄 판: 보의 옆이 우는 것을 막는다
		kit.stand(Vector3(MID_X+u,0.,z),0.)
		kit.box("br_side",-.085,.085,y-h,y,-.009,.009)
	for side: float in [-1.,1.]:
		var zs := line_(-17.3,END_Z+.9,.55)
		for i in zs.size()-1:
			var x: float = MID_X+side*GIRD_
			ibeam_(Vector3(x,top,zs[i]),Vector3(x,top,zs[i+1]),gird_(zs[i]),gird_(zs[i+1]),.20)
			if i%2==1: rib.call(side*GIRD_,zs[i],gird_(zs[i])-.02,top)
		# 공장에서 온 보를 현장에서 이은 자리: 덧판과 볼트
		for z: float in [-23.6,-34.4]:
			var h := gird_(z)-.07
			kit.stand(Vector3(MID_X+side*(GIRD_+.03),0.,z),side*PI*.5)
			board("br_bolt",Rect2(-.30,top-.035-h,.60,h),-.012)
		# 쉬는 자리의 곁보와 내민 가로보
		var n: float = BAY[2]
		var s: float = BAY[3]
		var far: float = MID_X+side*SIDE_
		var ys := line_(s-.10,n+.10,.5)
		for i in ys.size()-1: ibeam_(Vector3(far,low,ys[i]),Vector3(far,low,ys[i+1]),.34+(gird_(ys[i])-.40)*.95 if gird_(ys[i])>.40 else .34,.34+(gird_(ys[i+1])-.40)*.95 if gird_(ys[i+1])>.40 else .34,.18)
		for i in 5:
			var z := lerpf(s-.16,n+.16,i/4.)
			ibeam_(Vector3(MID_X+side*GIRD_,low,z),Vector3(far,low,z),.33,.33,.14)
			ibeam_(Vector3(far,low,z),Vector3(MID_X+side*(BAY[0]-.02),low,z),.33,.17,.14)
			rib.call(side*(SIDE_-.0),z,.32,low)
		# 끝을 모두 잇는 테두리보
		kit.stand(Vector3.ZERO,PI*.5)
		kit.beam("br_side",Vector3(MID_X+side*(BAY[0]-.02),low-.09,s-.02),Vector3(MID_X+side*(BAY[0]-.02),low-.09,n+.02),.18,.05)
	# 큰 보 둘 사이의 가로보
	for z: float in line_(-18.4,END_Z+1.6,1.9): ibeam_(Vector3(MID_X-GIRD_,top,z),Vector3(MID_X+GIRD_,top,z),.24,.24,.12)

# 기둥머리보. o 는 윗면의 가운데. 가운데가 h0 으로 깊고 끝은 h1 로 얕다. seats 는 받침이 놓이는 자리
func head_(o: Vector3,half: float,h0: float,h1: float,wide: float,seats: Array) -> void:
	var knee := minf(.50,half*.4)
	var low := [[-half,-h1],[-knee,-h0],[knee,-h0],[half,-h1]]
	for i in 3:
		var a: Array = low[i]
		var b: Array = low[i+1]
		for g: float in [-.5,.5]:
			var v := [o+Vector3(a[0],0.,wide*g),o+Vector3(b[0],0.,wide*g),o+Vector3(b[0],b[1],wide*g),o+Vector3(a[0],a[1],wide*g)]
			skin_("br_side",v,[Vector2(a[0]+4.,.2),Vector2(b[0]+4.,.2),Vector2(b[0]+4.,.2-b[1]),Vector2(a[0]+4.,.2-a[1])],Vector3(0.,0.,g))
		kit.stand(o,0.)
		kit.beam("br_side",o+Vector3(a[0],a[1],0.),o+Vector3(b[0],b[1],0.),.035,wide+.07)
	kit.stand(o,0.)
	kit.box("br_side",-half-.03,half+.03,-.035,.0,-wide*.5-.035,wide*.5+.035)
	for g: float in [-1.,1.]: kit.box("br_side",minf(g*half,g*(half-.03)),maxf(g*half,g*(half-.03)),-h1,0.,-wide*.5,wide*.5)
	for u: float in seats:
		for g: float in [-1.,1.]:
			# 받침: 밑판, 고무, 윗판
			kit.stand(o+Vector3(g*u,0.,0.),0.)
			var w := minf(.17,wide*.36)
			kit.box("br_side",-.19,.19,.0,.03,-w-.04,w+.04)
			kit.box("br_frame",-.13,.13,.03,.085,-w,w)
			kit.box("br_side",-.17,.17,.085,.125,-w-.02,w+.02)
			for e: float in [-1.,1.]:
				kit.box("br_side",-.011,.011,-lerpf(h0,h1,clampf((u-knee)/maxf(half-knee,.01),0.,1.))+.02,-.03,minf(e*wide*.5,e*(wide*.5+.032)),maxf(e*wide*.5,e*(wide*.5+.032)))

# --- 등 ---------------------------------------------------------------------
# --- 한가운데의 등과 의자 -------------------------------------------------------
func lamp_b() -> void:
	var o := Vector3(LAMP_.x,TOP_,LAMP_.y)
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
	town.lamp(o+Vector3.UP*3.9,"ffd69a",3.,8.5)

func hoop_b(title: String,o: Vector3,r: float,thick: float) -> void:
	for i in 20:
		var a := o+Vector3(cos(TAU*i/20.),0,sin(TAU*i/20.))*r
		var b := o+Vector3(cos(TAU*(i+1)/20.),0,sin(TAU*(i+1)/20.))*r
		kit.stand(a,atan2(-(b-a).z,(b-a).x))
		kit.beam(title,a,b,thick,thick)



# --- 쉬는 사람과 그 짐 ----------------------------------------------------------
func rest_b() -> void:
	var x := MID_X+BAY[1]+.10+SEAT_[0]*.5
	var far := MID_X+BAY[0]
	# 해 지는 쪽. 할머니: 북쪽 의자, 접는 장바구니 수레와 파가 나온 바구니
	life.later.append(["br_gran_fan",Vector3(x+.02,SIT_,AXIS_-1.50),PI*.5-.15])
	cart_b(Vector3(x+.66,SIT_,AXIS_-1.72),.5)
	town.loose("br_bag",Vector3(x,SIT_+.43,AXIS_-1.10))
	# 학생: 바깥 난간에 기대 철길을 본다
	life.later.append(["br_boy_lean",Vector3(far-.52,SIT_,AXIS_-1.10),PI*.5+.25])
	town.loose("br_school",Vector3(far-.28,SIT_,AXIS_-.35))
	# 시장 쪽. 퇴근길: 긴 의자에서 고로케를 먹는다. 빵가루를 줍는 비둘기
	var w := MID_X-BAY[0]
	life.later.append(["br_clerk_bite",Vector3(w+.44,SIT_,AXIS_-.45),PI*.5-.1])
	town.loose("br_sack",Vector3(w+.42,SIT_+.43,AXIS_+.15))
	for k: Array in [[1.35,AXIS_-1.25,1],[1.05,AXIS_-1.6,0]]: town.loose("br_dove%d"%k[2],Vector3(w+k[0],SIT_,k[1]))
	# 난간 밑의 꽃 상자 둘. 동네 사람들이 물을 준다
	trough_(Vector3(far-.30,SIT_,AXIS_+1.35),PI*.5,0)
	trough_(Vector3(w+.30,SIT_,AXIS_+1.68),PI*.5,2)
	on_rail("br_plate",HEAD_Z-1.6,1.,.60)

func trough_(o: Vector3,way: float,k: int) -> void:
	kit.stand(o,way)
	var u: Vector3 = kit.right
	var n: Vector3 = kit.deep
	kit.box("br_trough",-.5,.5,.03,.24,-.12,.12)
	kit.box("ot_soil",-.46,.46,.235,.25,-.09,.09)
	for i in 9:
		var p: Vector3 = o+u*(-.42+i*.105)+n*dice.randf_range(-.05,.05)
		var title := "br_flower%d"%k
		if title not in leaf_p: leaf_p[title] = []
		var s := dice.randf_range(.85,1.15)
		for turn: float in [0.,PI*.5]: leaf_p[title].append(Transform3D(Basis(Vector3.UP,turn+dice.randf()).scaled(Vector3.ONE*s),p+Vector3.UP*(.22+.19*s)))

func on_rail(title: String,z: float,side: float,y: float) -> void:      # 난간 안쪽에 거는 판
	var s: Vector2 = town.extent(title)
	var a := edge_(z,side,y)+Vector3(-side*.07,0.,0.)
	kit.stand(a,side*-PI*.5)
	town.face(title,a-kit.right*s.x*.5+Vector3.UP*s.y,kit.right,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
	kit.box("br_frame",-s.x*.5,s.x*.5,0.,s.y,.008,.03)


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
