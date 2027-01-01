extends "res://pixel/QuietWhite.gd"
# 시장과 비탈을 잇는 육교(QuietLife.gd 가 부른다). 놓인 자리, 기둥, 계단의 방향과 참은 거리 사진을 따른다.
# 몸통: 얇은 상판이 계단 머리에서 벌어지고, 그 밑으로 계단의 옆판이 비스듬히 파고들어 한 덩어리가 된다. 둥근 기둥 둘이 그 자리를 받친다.
# 쉬는 자리: 철길 쪽 보도의 굵은 기둥 위에서 해 지는 쪽(+x)으로 세 단 내려앉은 나무 마루. 노을과 선로를 보고 앉는다.
const TOP_ := 6.29
const MID_X := -13.275
const HEAD_Z := -15.44     # 계단 머리
const END_Z := -41.9       # 비탈 쪽 끝
const HALF_ := 1.375
const HEAD_ := 1.86        # 계단 머리의 반너비. 기둥을 덮는다
const SIT_ := TOP_-.51     # 쉬는 자리의 마루
const BAY := [-9.30,-11.90,-30.5,-25.9]      # 쉬는 자리의 바깥, 다리 쪽, 북, 남
const GATE := [-28.95,-27.45]      # 내려가는 단의 북, 남
const PIER_ := Vector2(-12.62,-29.20)      # 굵은 기둥. 보도의 울타리 쪽에 붙는다
const LEGS := [Vector2(MID_X-1.58,-16.12),Vector2(MID_X+1.58,-16.12)]      # 계단 머리의 두 기둥
const LAMP_ := Vector2(MID_X-1.05,-28.2)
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
		[MID_X-1.12,MID_X+1.12,END_Z-.2,HEAD_Z+.1,TOP_,TOP_],[MID_X,-11.83,GATE[0]+.2,GATE[1]-.2,TOP_,TOP_],
		[-11.85,-11.55,GATE[0]+.2,GATE[1]-.2,TOP_-.17,TOP_-.17],[-11.57,-11.25,GATE[0]+.2,GATE[1]-.2,TOP_-.34,TOP_-.34],[-11.27,BAY[0]-.28,BAY[2]+.28,BAY[3]-.28,SIT_,SIT_]]
static func blocks_() -> Array:
	return [[LAMP_.x-.5,LAMP_.x+.40,LAMP_.y-.40,LAMP_.y+.40,TOP_],[-11.35,-10.8,BAY[2],BAY[2]+.95,SIT_],[BAY[0]-.62,BAY[0],-29.8,-28.9,SIT_]]

var thin_b := {}
func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 1717
	start(life.village,Vector3.ZERO,0.)
	deck_b()
	shell_b()
	stair_b()
	bay_b()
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

func belly_(z: float) -> float: return .45*smoothstep(4.4,.5,absf(z-PIER_.y))      # 굵은 기둥 위에서 두꺼워진다
func shell_b() -> void:
	var zs := line_(HEAD_Z,END_Z+.3,.4)
	var cut := func(z: float,side: float) -> Array:      # 반듯한 앞판, 그 밑의 안으로 접힌 턱, 배
		var h := half_(z)
		return [Vector2(h+.05,.02),Vector2(h+.05,-.60),Vector2(h-.07,-.60),Vector2(h-.09,-.64),Vector2(h*.5,-.68-belly_(z)),Vector2(0.,-.70-belly_(z))].map(func(q: Vector2) -> Vector3: return Vector3(MID_X+side*q.x,TOP_+q.y,z))
	for side: float in [-1.,1.]:
		for i in zs.size()-1:
			var a: Array = cut.call(zs[i],side)
			var b: Array = cut.call(zs[i+1],side)
			for k in 5:
				var title := "br_side" if k<1 else "br_soffit"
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
	# 발치의 네모 기둥
	for side: float in [-1.,1.]:
		kit.stand(Vector3(MID_X+side*(HALF_+.02),0.,-4.84),0.)
		kit.box("br_side",-.085,.085,-.05,1.24,-.085,.085)
		kit.box("br_side",-.11,.11,1.24,1.28,-.11,.11)

# --- 세 단 내려앉은 쉬는 자리 -------------------------------------------------------
func bay_b() -> void:
	var w: float = BAY[0]
	var e: float = BAY[1]
	var n: float = BAY[2]
	var s: float = BAY[3]
	var deep := func(z: float) -> float: return TOP_-.69-belly_(z)
	var floor_ := [Vector3(w,SIT_,n),Vector3(e,SIT_,n),Vector3(e,SIT_,s),Vector3(w,SIT_,s)]
	kit.quad("br_plank",floor_,floor_.map(func(o: Vector3) -> Vector2: return Vector2(o.z+40.,o.x+20.)))
	# 바깥으로 갈수록 얇아지는 날개
	skin_("br_side",[Vector3(w+.04,SIT_+.03,n),Vector3(w+.04,SIT_+.03,s),Vector3(w+.04,SIT_-.25,s),Vector3(w+.04,SIT_-.25,n)],[Vector2(0,0),Vector2(s-n,0),Vector2(s-n,.28),Vector2(0,.28)],Vector3.RIGHT)
	var zs := line_(s,n,.4)
	for i in zs.size()-1:
		var a: float = zs[i]
		var b: float = zs[i+1]
		skin_("br_soffit",[Vector3(w+.04,SIT_-.25,a),Vector3(e-.3,deep.call(a),a),Vector3(e-.3,deep.call(b),b),Vector3(w+.04,SIT_-.25,b)],[Vector2(-a,0),Vector2(-a,2.9),Vector2(-b,2.9),Vector2(-b,0)],Vector3.DOWN)
	for k: Array in [[n,Vector3.FORWARD],[s,Vector3.BACK]]:
		skin_("br_side",[Vector3(w+.04,SIT_+.03,k[0]),Vector3(e,SIT_+.03,k[0]),Vector3(e,deep.call(k[0]),k[0]),Vector3(w+.04,SIT_-.25,k[0])],[Vector2(0,0),Vector2(2.64,0),Vector2(2.64,SIT_+.03-deep.call(k[0])),Vector2(0,.28)],k[1])
	for z: float in [n+.55,PIER_.y,PIER_.y+1.35,s-.55]:      # 날개를 받치는 갈비
		kit.stand(Vector3(w,0.,z),0.)
		kit.beam("br_side",Vector3(w-.15,SIT_-.28,z),Vector3(e-.45,deep.call(z)-.05,z),.13,.05)
	# 나무 단 둘
	kit.stand(Vector3.ZERO,0.)
	for i in 2:
		var y := TOP_-.17*(i+1)
		var x1 := e+.05+.30*i
		kit.box("br_wood",x1,x1+.32,SIT_,y,-GATE[1],-GATE[0])
		skin_("br_plank",[Vector3(x1+.32,y+.004,GATE[0]),Vector3(x1,y+.004,GATE[0]),Vector3(x1,y+.004,GATE[1]),Vector3(x1+.32,y+.004,GATE[1])],[Vector2(.3,x1+20.32),Vector2(.3,x1+20.),Vector2(1.8,x1+20.),Vector2(1.8,x1+20.32)],Vector3.UP)
		kit.box("br_nose",x1+.285,x1+.33,y-.02,y+.010,-GATE[1]+.02,-GATE[0]-.02)
	for c: float in [(GATE[0]+n)*.5,(GATE[1]+s)*.5]:
		seat_(Vector3(e+.10+SEAT_[0]*.5,SIT_,c))
		eave_(c)

# 등받이 없는 나무 의자. 다리 옆판이 등이 된다
func seat_(o: Vector3) -> void:
	kit.stand(o,PI*.5)
	var l: float = SEAT_[1]*.5
	var w: float = SEAT_[0]
	for i in 6: kit.box("br_slat",-l,l,.395,.43,-w*.5+i*w/6.+.006,-w*.5+(i+1)*w/6.-.006)
	for u: float in [-l+.16,l-.16]:
		for g: float in [-1.,1.]: kit.box("br_frame",u-.025,u+.025,.0,.39,g*(w*.5-.05)-.025,g*(w*.5-.05)+.025)
		kit.box("br_frame",u-.022,u+.022,.35,.395,-w*.5+.03,w*.5-.03)
		kit.box("br_frame",u-.016,u+.016,.10,.13,-w*.5+.05,w*.5-.05)
	kit.box("br_frame",-l+.16,l-.16,.345,.38,-.02,.02)

# 의자 위만 덮는 작은 지붕. 기둥 둘에서 앞으로 내민다
func eave_(c: float) -> void:
	var x := -11.77
	var y := SIT_+2.86
	for g: float in [-.60,.60]:
		kit.stand(Vector3(x,0.,c+g),0.)
		kit.box("br_rail",-.035,.035,SIT_,y-.02,-.035,.035)
		kit.box("br_rail",-.07,.07,SIT_,SIT_+.02,-.07,.07)
		kit.beam("br_rail",Vector3(x-.34,y+.03,c+g),Vector3(x+1.22,y-.24,c+g),.07,.045)
		kit.beam("br_rail",Vector3(x,y-.55,c+g),Vector3(x+.62,y-.15,c+g),.035,.035)
	kit.stand(Vector3(x,0.,c),PI*.5)
	for k: Array in [[-.30,.02],[.45,-.10],[1.18,-.23]]: kit.beam("br_rail",Vector3(x+k[0],y+k[1]+.045,c-.80),Vector3(x+k[0],y+k[1]+.045,c+.80),.04,.04)
	var v := [Vector3(x+1.30,y-.17,c-.86),Vector3(x+1.30,y-.17,c+.86),Vector3(x-.42,y+.13,c+.86),Vector3(x-.42,y+.13,c-.86)]
	var t := [Vector2(0,1.75),Vector2(1.72,1.75),Vector2(1.72,0),Vector2(0,0)]
	skin_("br_tin",v,t,Vector3.UP)
	skin_("br_tin",v.map(func(q: Vector3) -> Vector3: return q+Vector3.DOWN*.018),t,Vector3.DOWN)
	kit.beam("br_rail",v[0]+Vector3(.03,-.03,0.),v[1]+Vector3(.03,-.03,0.),.07,.06)      # 빗물받이

# --- 물결 난간: 살마다 한 번 꺾이고, 꺾이는 높이가 물결처럼 이어진다 -----------------------
func rails_b() -> void:
	var main := func(a: float,b: float,side: float) -> Array: return line_(a,b,.12).map(func(z: float) -> Vector3: return edge_(z,side))
	var run := func(ps: Array) -> Array:      # 꺾은선을 잘게 나눈다
		var out := [ps[0]]
		for i in ps.size()-1:
			var n := maxi(1,ceili(ps[i].distance_to(ps[i+1])/.12))
			for j in n: out.append((ps[i] as Vector3).lerp(ps[i+1],(j+1.)/n))
		return out
	wave_(main.call(HEAD_Z-.03,END_Z+.3,-1.),-1.)
	wave_(main.call(HEAD_Z-.03,GATE[1]+.02,1.),1.)
	wave_(main.call(GATE[0]-.02,END_Z+.3,1.),1.)
	for side: float in [-1.,1.]:
		wave_(run.call([Vector3(MID_X+side*HEAD_,TOP_,HEAD_Z-.05),Vector3(MID_X+side*(HALF_+.02),TOP_,HEAD_Z-.05)]),side)
		wave_(run.call(SKIRT_.map(func(k: Array) -> Vector3: return Vector3(MID_X+side*(HALF_+.022),k[1],k[0]))),side,false)
	var w: float = BAY[0]-.05
	var e: float = BAY[1]+.08
	for ps: Array in [[Vector3(e,SIT_,BAY[3]-.05),Vector3(w,SIT_,BAY[3]-.05)],[Vector3(w,SIT_,BAY[3]-.05),Vector3(w,SIT_,BAY[2]+.05)],[Vector3(w,SIT_,BAY[2]+.05),Vector3(e,SIT_,BAY[2]+.05)]]: wave_(run.call(ps),-1.)

func wave_(line: Array,side: float,sill := true) -> void:
	var total := 0.
	for i in line.size()-1: total += line[i].distance_to(line[i+1])
	for i in range(0,line.size()-1,3):
		var a: Vector3 = line[i]
		var b: Vector3 = line[mini(i+3,line.size()-1)]
		kit.stand(a,atan2(-(b-a).z,(b-a).x))
		if sill: kit.beam("br_side",a+Vector3.UP*.075,b+Vector3.UP*.075,.15,.13)
		kit.beam("br_rim",a+Vector3.UP*1.12,b+Vector3.UP*1.12,.055,.14)
		kit.beam("br_rail",a+Vector3.UP*1.08,b+Vector3.UP*1.08,.03,.07)
		if not sill: kit.beam("br_rail",a+Vector3.UP*.13,b+Vector3.UP*.13,.035,.04)
	var posts := maxi(1,roundi(total/1.5))
	var gap := total/(posts*11)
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
			if n%11==0: kit.beam("br_rail",p+Vector3.UP*(.13 if sill else .0),p+Vector3.UP*1.1,.085,.075)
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

# --- 기둥 -------------------------------------------------------------------
func piers_b() -> void:
	kit.stand(Vector3.ZERO,0.)
	for k: Vector2 in LEGS:      # 계단 머리. 앞판 밑에 곧바로 닿는다
		var o := Vector3(k.x,0.,k.y)
		kit.turn("br_side",o,[[TOP_-.58,.0],[TOP_-.58,.285],[-.2,.28]],18)
		kit.turn("br_side",o,[[TOP_-.60,.28],[TOP_-.60,.325],[TOP_-.66,.325],[TOP_-.66,.28]],18)
		kit.turn("br_side",o,[[3.02,.28],[3.02,.290],[2.98,.290],[2.98,.28]],18)
		kit.turn("hu_conc",o,[[.50,.28],[.49,.37],[-.2,.38]],14)
	# 철길 쪽 보도의 굵은 기둥
	var p := Vector3(PIER_.x,0.,PIER_.y)
	kit.turn("br_side",p,[[TOP_-1.08,.0],[TOP_-1.08,.78],[TOP_-1.18,.74],[TOP_-1.32,.50],[TOP_-1.55,.385],[TOP_-1.8,.36],[.0,.36]],20)
	kit.turn("br_side",p,[[2.72,.36],[2.72,.372],[2.67,.372],[2.67,.36]],20)
	kit.turn("hu_conc",p,[[.64,.36],[.62,.45],[.2,.46]],16)
	# 비탈 쪽의 가는 기둥 둘
	for z: float in [-37.9,-39.2]: kit.turn("br_side",Vector3(MID_X,0.,z),[[TOP_-.66,.0],[TOP_-.66,.26],[TOP_-.72,.26],[TOP_-.78,.19],[-.2,.19]],12)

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
	var x: float = BAY[1]+.10+SEAT_[0]*.5
	# 할머니: 북쪽 의자. 접는 장바구니 수레와 파가 나온 바구니
	life.later.append(["br_gran_fan",Vector3(x+.02,SIT_,-29.92),PI*.5-.15])
	cart_b(Vector3(x+.66,SIT_,-30.15),.5)
	town.loose("br_bag",Vector3(x,SIT_+.43,-29.34))
	# 퇴근길: 남쪽 의자에서 고로케를 먹는다
	life.later.append(["br_clerk_bite",Vector3(x+.02,SIT_,-26.82),PI*.5-.12])
	town.loose("br_sack",Vector3(x,SIT_+.43,-26.26))
	# 학생: 바깥 난간에 기대 철길을 본다
	life.later.append(["br_boy_lean",Vector3(BAY[0]-.52,SIT_,-29.35),PI*.5+.25])
	town.loose("br_school",Vector3(BAY[0]-.28,SIT_,-28.45))
	# 난간 밑의 꽃 상자 둘. 동네 사람들이 물을 준다
	trough_(Vector3(BAY[0]-.30,SIT_,-26.7),PI*.5,0)
	trough_(edge_(-22.6,-1.)+Vector3(.27,0.,0.),PI*.5,2)
	on_rail("br_kids",HEAD_Z-2.2,-1.,.50)
	on_rail("br_plate",HEAD_Z-1.6,1.,.78)
	for k: Array in [[-10.45,-27.5,1],[-10.1,-27.95,0]]: town.loose("br_dove%d"%k[2],Vector3(k[0],SIT_,k[1]))      # 빵가루를 줍는 비둘기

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
