extends "res://pixel/QuietUnder.gd"
# 2027-01-01 멈춤: 사용자 말씀(너무 과하고 서양 분위기)으로 짓다 만 것. 아무 데서도 부르지 않는다.
# 육교 밑의 두 뒷벽(QuietLife.gd 가 부른다). 비탈에서 시장으로 내려오는 사람은 가게의 뒤를 먼저 본다. 그래서 뒤를 앞보다 크게 지었다.
# 오락실 流星 의 뒤는 벽만 한 핀볼 기계다. 주인이 못 쓰게 된 오락기의 부품으로 지었고, 손잡이를 당기면 쇠공이 정말로 부딪히며 내려온다(roll_p 가 미리 굴린 길).
# 붕어빵집의 뒤는 활짝 벌린 무쇠 틀이다. 젖혀 올린 윗짝이 부엌의 처마가 되고, 그 밑에서 할머니가 팥을 삶는다.
# 좌표: u 는 서쪽으로(-x), y 는 높이, d 는 벽 안쪽. 길은 d 가 음수인 쪽.
const WALL_P := Vector3(0.,0.,-9.93)
const MID_P := 7.0                 # 핀볼의 한가운데
const LOW_K := 2.35                # 놀이판의 아래 끝
const OUT_P := -1.36
const TALL_P := 3.3125
const MID_M := 18.35               # 붕어빵 틀의 한가운데
const OUT_M := -1.45
const FLOOR_K := .40
var up_p: Vector3
var nrm: Vector3
var home_p: Node3D

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 1010
	start(life.village,Vector3.ZERO,0.)
	if low_u.is_empty(): survey_u(life.village)
	home_p = Node3D.new()
	home_p.name = "backs"
	var was: Array = [town.stage,town.bins]
	was[0].add_child(home_p)
	town.stage = home_p
	town.bins = {}
	wall_p()
	case_p()
	field_p()
	head_p()
	shop_p()
	iron_m()
	fish_m()
	stove_m()
	yard_m()
	town.pack()
	wall_p()
	kit.glass([Vector2(MID_P-2.72,LOW_K+3.16),Vector2(MID_P+2.72,LOW_K+3.16),Vector2(MID_P+2.72,LOW_K),Vector2(MID_P-2.72,LOW_K)],OUT_P-.02,home_p,.05)
	roll_p()
	town.stage = was[0]
	town.bins = was[1]
	for title: String in leaf_p: life.quiet.scatter(title,leaf_p[title],false)
func wall_p() -> void: kit.stand(WALL_P,PI)

# 임의의 축(n)으로 돌린 것. rings 는 [n 쪽 높이, 반지름]
func spin_(title: String,o: Vector3,x: Vector3,n: Vector3,rings: Array,k := 12) -> void:
	var z := x.cross(n).normalized()
	for j in rings.size()-1:
		var hi: Array = rings[j]
		var lo: Array = rings[j+1]
		for i in k:
			var a := z*cos(TAU*i/k)+x*sin(TAU*i/k)
			var b := z*cos(TAU*(i+1)/k)+x*sin(TAU*(i+1)/k)
			var v := [o+a*hi[1]+n*hi[0],o+b*hi[1]+n*hi[0],o+b*lo[1]+n*lo[0],o+a*lo[1]+n*lo[0]]
			var t := [Vector2(i*.12,-hi[0]),Vector2(i*.12+.12,-hi[0]),Vector2(i*.12+.12,-lo[0]),Vector2(i*.12,-lo[0])]
			var m: Vector3 = ((a+b)*.5*(hi[0]-lo[0])+n*(lo[1]-hi[1])).normalized()
			if hi[1]>0.: kit._tri(title,[v[0],v[1],v[2]],[t[0],t[1],t[2]],m)
			if lo[1]>0.: kit._tri(title,[v[0],v[2],v[3]],[t[0],t[2],t[3]],m)

# --- 핀볼 ------------------------------------------------------------------
# 놀이판 위의 자리: a 는 가운데에서 서쪽으로, b 는 아래에서 위로, h 는 판에서 뜬 높이
func pf(a: float,b: float,h := 0.) -> Vector3: return kit.p(MID_P+a,LOW_K,OUT_P+.22)+up_p*b+nrm*h
func case_p() -> void:
	up_p = (Vector3.UP*.965+kit.deep*.262).normalized()
	nrm = (-kit.deep*.965+Vector3.UP*.262).normalized()
	var cut := [[OUT_P,-.4,0.,LOW_K-.1],[OUT_P,LOW_K-.1,0.,LOW_K+3.25]]
	for s: float in [-1.,1.]:
		var u := MID_P+s*2.98
		var at := func(d: float,y: float,w: float) -> Vector3: return kit.p(u+s*w,y,d)
		var line := [[OUT_P,-.4],[OUT_P,LOW_K+.30],[OUT_P+.80,LOW_K+3.3],[OUT_P+.80,7.62],[.02,7.62]]
		# 옆판: 세 토막의 네모로 나눠 붙인다
		for w: float in [.07,-.07]:
			var f := s*signf(w)
			for q: Array in [[[OUT_P,LOW_K+.30],[.02,LOW_K+.30],[.02,-.4],[OUT_P,-.4]],[[OUT_P+.80,LOW_K+3.3],[.02,LOW_K+3.3],[.02,LOW_K+.30],[OUT_P,LOW_K+.30]],[[OUT_P+.80,7.62],[.02,7.62],[.02,LOW_K+3.3],[OUT_P+.80,LOW_K+3.3]]]:
				var v := q.map(func(k: Array) -> Vector3: return at.call(k[0],k[1],w))
				var t := q.map(func(k: Array) -> Vector2: return Vector2(k[0]+2.,8.-k[1]))
				# 바깥을 보는 쪽에 맞춰 뒤집는다
				if f>0.:
					v = [v[1],v[0],v[3],v[2]]
					t = [t[1],t[0],t[3],t[2]]
				kit.quad("pb_side",v,t)
		for i in line.size()-1:      # 앞 모서리의 붉은 테
			var a: Vector3 = at.call(line[i][0],line[i][1],0.)
			var b: Vector3 = at.call(line[i+1][0],line[i+1][1],0.)
			if i<4: kit.beam("pb_red",a,b,.19,.10)
			if i>0 and i<3:
				var n := roundi(a.distance_to(b)/.34)
				for j in n: globe_p(a.lerp(b,(j+.5)/n)-kit.deep*.09,.058)
	kit.box("pb_red",MID_P-2.95,MID_P+2.95,LOW_K-.24,LOW_K+.02,OUT_P-.10,OUT_P+.3)
	kit.box("cf_brass",MID_P-2.95,MID_P+2.95,LOW_K-.02,LOW_K+.03,OUT_P-.12,OUT_P-.06)
	kit.box("bw_dark",MID_P-2.95,MID_P+2.95,7.5,7.66,OUT_P+.80,.02)
	for i in 17: globe_p(kit.p(MID_P-2.72+i*.34,LOW_K-.11,OUT_P-.12),.058)
func globe_p(o: Vector3,r: float) -> void:
	spin_("br_globe",o,kit.right,-kit.deep,[[r,.0],[r*.7,r*.7],[.0,r]],6)

const BUMP := [[-1.10,1.97,.37,"100"],[-.03,2.22,.37,"300"],[.97,1.72,.37,"100"]]
const PEG := [[-2.05,2.55],[-1.62,2.78],[1.85,2.62],[-2.15,1.60],[-1.75,1.30],[1.72,1.18],[-.62,1.42],[.46,1.36],[-.05,1.02],[2.02,2.05],[.9,2.9],[-.5,2.92]]
func field_p() -> void:
	town.face("pb_field",pf(-2.718,TALL_P),kit.right,-up_p,Vector2(5.4375,TALL_P),Vector2.ZERO,null,Vector2i.ONE,true)
	for k: Array in BUMP:      # 버섯 모양 과녁. 불이 들어온다
		var o := pf(k[0],k[1])
		spin_("pz_ivory",o,kit.right,nrm,[[.20,.26],[.02,.24],[.0,.37]],16)
		spin_("pb_red",o,kit.right,nrm,[[.26,.30],[.20,.37],[.15,.34]],16)
		town.face("pb_cap",pf(k[0]-.281,k[1]+.281,.265),kit.right,-up_p,Vector2(.5625,.5625),Vector2.ZERO,null,Vector2i.ONE,true)
		town.lamp(pf(k[0],k[1],.75),"ffb060",1.0,1.5)
	for k: Array in PEG:
		spin_("cf_brass",pf(k[0],k[1]),kit.right,nrm,[[.20,.0],[.19,.03],[.0,.03]],7)
		spin_("gk_paint3",pf(k[0],k[1]),kit.right,nrm,[[.14,.03],[.14,.055],[.07,.055],[.07,.03]],8)
	for s: float in [-1.,1.]:      # 아래의 세모 고무와 지느러미 채
		var tri := [pf(s*1.95-.18,1.06,.0),pf(s*1.95-.18,.62,.0),pf(s*1.34-.18,.44,.0)]
		for i in 3: kit.beam("pz_red",tri[i]+nrm*.11,tri[(i+1)%3]+nrm*.11,.07,.07)
		for i in 3: spin_("pz_ivory",tri[i],kit.right,nrm,[[.18,.0],[.18,.06],[.0,.06]],8)
		kit.beam("sl_grey",pf(s*2.32-.18,1.25,.08),pf(s*2.32-.18,.60,.08),.05,.10)
		kit.beam("sl_grey",pf(s*2.32-.18,.60,.08),pf(s*1.22-.18,.30,.08),.05,.10)
		var q := pf(s*1.14-.18,.28,.12)
		var e := pf(s*.34-.18,.10 if s<0. else .24,.12)
		kit.beam("pz_ivory",q,e,.15,.13)
		kit.beam("pz_red",q-nrm*.01,e-nrm*.01,.19,.07)
		spin_("pz_ivory",q-nrm*.07,kit.right,nrm,[[.16,.0],[.16,.11],[.0,.11]],10)
		spin_("pz_ivory",e-nrm*.07,kit.right,nrm,[[.15,.0],[.15,.075],[.0,.075]],10)
	# 오른쪽 발사 길과 둥근 천장 레일
	kit.beam("sl_grey",pf(2.30,.0,.09),pf(2.30,2.45,.09),.05,.16)
	var was := pf(2.66,2.35,.09)
	for i in range(1,9):
		var a := PI*.5*i/8.
		var q := pf(1.86+.80*cos(a),2.35+.86*sin(a),.09)
		kit.beam("sl_grey",was,q,.05,.16)
		was = q
	for i in 9: spin_("cf_iron",pf(2.49,.02+i*.045,.10),kit.right,up_p,[[.022,.07],[.022,.10],[.0,.10],[.0,.07]],10)      # 용수철
	for k: Array in [[-2.5,.17],[-2.5,.50],[-2.5,.83]]: ball_p(pf(k[0],k[1],.15))
	# 위에서 내리비추는 등
	for a: float in [-1.7,0.,1.7]: town.lamp(pf(a,2.9,1.1),"ffe2b0",.95,2.9)
	for a: float in [-1.4,1.2]: town.lamp(pf(a,.7,1.0),"ffc890",.8,2.5)
func ball_p(o: Vector3) -> void: spin_("sl_grey",o,kit.right,Vector3.UP,[[.15,.0],[.13,.075],[.075,.13],[.0,.15],[-.075,.13],[-.13,.075],[-.15,.0]],12)

# 공을 미리 굴려 길을 만든다. 손잡이에서 떠나 과녁과 못에 부딪히며 떨어지고, 채가 두어 번 쳐 올린 뒤 구멍으로 빠진다
func roll_p() -> void:
	up_p = (Vector3.UP*.965+kit.deep*.262).normalized()
	nrm = (-kit.deep*.965+Vector3.UP*.262).normalized()
	var path: Array[Vector2] = []
	for i in 66: path.append(Vector2(2.49,.52-.20*smoothstep(0.,46.,float(i))))      # 사람이 당기는 동안
	for i in 14: path.append(Vector2(2.49,lerpf(.32,2.35,1.-pow(1.-i/13.,1.6))))
	for i in range(1,7): path.append(Vector2(1.80+.69*cos(PI*.5*i/6.),2.35+.69*sin(PI*.5*i/6.)))
	var p := Vector2(1.72,3.02)
	var v := Vector2(-2.3,.1)
	var hits := 0
	for step in 30*240:
		v.y -= 2.3/240.
		p += v/240.
		for k: Array in BUMP:
			var e := p-Vector2(k[0],k[1])
			if e.length()<k[2]+.14 and v.dot(e)<0.:
				e = e.normalized()
				v = v-2.*v.dot(e)*e
				v = v.normalized()*clampf(v.length()*1.05+.5,1.4,2.7)
		for k: Array in PEG:
			var e := p-Vector2(k[0],k[1])
			if e.length()<.19 and v.dot(e)<0.: v -= 1.7*v.dot(e.normalized())*e.normalized()
		if p.x<-2.5 and v.x<0. or p.x>2.1 and v.x>0.: v.x *= -.75
		if p.y>3.1 and v.y>0.: v.y *= -.7
		if p.y<.95-absf(p.x+.18)*.10 and absf(p.x+.18)>1.05 and v.y<0.: v = Vector2(-signf(p.x+.18)*1.3,-.25)      # 비탈 레일
		if p.y<.34 and hits<4 and absf(p.x+.18)<1.35:
			hits += 1
			v = Vector2(-p.x*.55+.5*(hits%2)-.2,2.9+.18*(hits%3))
		if p.y<-.05: break
		if step%8==0: path.append(p)
	var ball := Node3D.new()
	home_p.add_child(ball)
	var was: Array = [town.stage,town.bins]
	town.stage = ball
	town.bins = {}
	ball_p(Vector3.ZERO)
	town.pack()
	town.stage = was[0]
	town.bins = was[1]
	var long := ceilf((path.size()/30.+.6)/3.)*3.
	var clip := Animation.new()
	clip.length = long
	clip.loop_mode = Animation.LOOP_LINEAR
	var at := clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(at,".")
	for i in path.size(): clip.position_track_insert_key(at,i/30.,pf(path[i].x,path[i].y,.15))
	clip.position_track_insert_key(at,path.size()/30.+.02,pf(0.,-.6,-.4))
	clip.position_track_insert_key(at,long-.02,pf(2.49,.52,-.4))
	var lib := AnimationLibrary.new()
	lib.add_animation("roll",clip)
	var player := AnimationPlayer.new()
	ball.add_child(player)
	player.root_node = NodePath("..")
	player.add_animation_library("",lib)
	player.play("roll")
	print("핀볼 한 바퀴 %.1f초, 채 %d번" % [long,hits])

# 머리판과 꼭대기의 별
func head_p() -> void:
	wall_p()
	const D := OUT_P+.72
	kit.box("pb_red",MID_P-2.95,MID_P+2.95,LOW_K+3.16,LOW_K+3.36,D-.05,D+.3)
	board("pb_head",Rect2(MID_P-2.84,5.66,5.6875,2.0),D)
	for i in 17:
		globe_p(kit.p(MID_P-2.72+i*.34,LOW_K+3.26,D-.06),.058)
		globe_p(kit.p(MID_P-2.72+i*.34,7.74,D-.03),.058)
	kit.box("pb_red",MID_P-3.06,MID_P+3.06,7.64,7.84,D-.02,.02)
	# 뒷면: 시장 지붕 쪽
	go(kit.p(MID_P+3.,0.,.02),-kit.right)
	kit.slab("pb_side",[Vector2(0.,7.8),Vector2(6.,7.8),Vector2(6.,5.7),Vector2(0.,5.7)],.0,8.)
	wall_p()
	for s: float in [1.,-1.]:      # 꼭대기의 쇠 별. 앞뒤로 도톰하다
		for i in 10:
			var a := PI*.5+TAU*i/10.
			var b := PI*.5+TAU*(i+1)/10.
			var at := func(q: float,r: float) -> Vector3: return kit.p(8.75-cos(q)*r,8.62+sin(q)*r,D+.2)
			var v := [at.call(a,.92 if i%2==0 else .40),at.call(b,.40 if i%2==0 else .92),kit.p(8.75,8.62,D+.2-.22*s)]
			if s<0.: v = [v[1],v[0],v[2]]
			kit._tri("pz_ivory" if i%2 else "sl_ivory",v,[Vector2(0,0),Vector2(.5,0),Vector2(.25,.5)],(-kit.deep*s+(at.call((a+b)*.5,1.)-kit.p(8.75,8.62,D+.2)).normalized()*.4).normalized())
			if s>0.: globe_p(at.call(a,.90 if i%2==0 else .40)-kit.deep*.05,.06)
	for j in 3:      # 별의 꼬리
		for i in 9:
			var at := func(t: float) -> Vector3: return kit.p(8.15-3.9*t,8.50+(j-1)*.24-.46*t*t-.04,D+.2)
			kit.beam(["pz_red","cf_ochre","pz_ivory"][j],at.call(i/9.),at.call((i+1)/9.),.16,.07)
			globe_p(at.call((i+.5)/9.)-kit.deep*.05,.045)
	for u: float in [5.2,6.6,8.75]: kit.beam("cf_iron",kit.p(u,7.8,D+.25),kit.p(u,8.2,D+.25),.05,.05)
	for u: float in [5.3,7.,8.7]: town.lamp(kit.p(u,6.7,D-1.1),"ffe0a8",.8,2.6)
	town.lamp(kit.p(8.6,8.6,D-.8),"ffd08a",1.5,2.4)
	for u: float in [5.,6.8]: town.lamp(kit.p(u,8.3,D-.7),"ffd08a",1.2,2.2)

# 아래층: 고치는 칸, 동전 문, 손잡이
func shop_p() -> void:
	const A := MID_P-2.72
	const B := MID_P+.15
	const C := MID_P+2.90
	kit.flat("of_plank",A-.2,C,OUT_P,.0,FLOOR_K)
	kit.box("hu_conc",A-.2,C,-.5,FLOOR_K,OUT_P-.02,OUT_P+.1)
	board("pb_parts",Rect2(A-.2,FLOOR_K-.02,3.5,1.94),-.42)
	kit.slab("bw_dark",[Vector2(A-.2,LOW_K),Vector2(B,LOW_K),Vector2(B,FLOOR_K),Vector2(A-.2,FLOOR_K)],-.40,3.)
	kit.flat("bk_ceil",A-.2,C,OUT_P,.0,LOW_K-.24,true)
	kit.flank("bw_dark",B,FLOOR_K,LOW_K,OUT_P,.0,-1.)
	# 앞판
	kit.slab("pb_side",[Vector2(B,LOW_K-.2),Vector2(C,LOW_K-.2),Vector2(C,-.4),Vector2(B,-.4)],OUT_P,4.)
	kit.box("pb_red",B-.06,B+.06,-.4,LOW_K-.2,OUT_P-.05,OUT_P+.06)
	kit.box("sl_grey",B+.26,B+1.44,.62,2.10,OUT_P-.05,OUT_P)
	board("pb_coin",Rect2(B+.28,.645,1.125,1.4375),OUT_P-.055)
	for y: float in [.42]: kit.box("cf_brass",B+.06,C,y-.02,y+.03,OUT_P-.03,OUT_P)
	for i in 2: kit.box("of_step",B+.3,C-.1,-.3,FLOOR_K-.06-.14*i,OUT_P-.34-.28*i,OUT_P)
	# 손잡이: 용수철과 빨간 공
	var o: Vector3 = kit.p(MID_P+2.36,FLOOR_K+1.02,OUT_P)
	spin_("cf_brass",o,kit.right,-kit.deep,[[.05,.0],[.05,.13],[.0,.15]],12)
	spin_("sl_grey",o,kit.right,-kit.deep,[[.36,.03],[.0,.03]],8)
	for i in 6: spin_("cf_iron",o-kit.deep*(.07+i*.035),kit.right,-kit.deep,[[.014,.05],[.014,.065],[.0,.065],[.0,.05]],9)
	spin_("pz_red",o-kit.deep*.42,kit.right,-kit.deep,[[.09,.0],[.07,.06],[.0,.09],[-.06,.06],[-.09,.0]],10)
	life.later.append(["pb_boy_pull",Vector3(-(MID_P+2.36),lie_u(-(MID_P+2.36),WALL_P.z+OUT_P-.78),WALL_P.z+OUT_P-.78),0.])
	# 작업대: 뚜껑 연 오락기 판
	kit.box("wb_pine",A+.1,B-.35,FLOOR_K+.74,FLOOR_K+.80,OUT_P+.12,OUT_P+.62)
	for u: float in [A+.14,B-.44]: for d: float in [OUT_P+.15,OUT_P+.55]: kit.box("wb_pine",u,u+.06,FLOOR_K,FLOOR_K+.74,d,d+.05)
	life.later.append(["pb_fixer_fix",kit.p(A+1.15,FLOOR_K,OUT_P+.86),PI])
	kit.box("wb_pine",A+.92,A+1.38,FLOOR_K,FLOOR_K+.40,OUT_P+.74,-.44)
	kit.box("bw_dark",A+1.75,A+2.44,FLOOR_K+.80,FLOOR_K+1.34,OUT_P+.16,OUT_P+.60)
	board("ub_guts",Rect2(A+1.752,FLOOR_K+.80,.686,.54),OUT_P+.15)
	for i in 5: kit.box(["pz_red","sl_ivory","gk_paint1","cf_ochre","sl_ivory"][i],A+.20+i*.10,A+.27+i*.10,FLOOR_K+.80,FLOOR_K+.84+.02*(i%3),OUT_P+.2+.05*(i%2),OUT_P+.30+.05*(i%2))
	stick("cf_iron",kit.p(A+.5,LOW_K-.24,OUT_P+.5),kit.p(A+.72,FLOOR_K+1.45,OUT_P+.42),.018)
	kit.turn("gk_paint1",kit.p(A+.72,FLOOR_K+1.30,OUT_P+.42),[[.16,.0],[.13,.05],[.0,.13]],10)
	town.lamp(kit.p(A+.9,FLOOR_K+1.25,OUT_P+.30),"ffd79a",1.4,2.2)
	town.lamp(kit.p(A+2.2,LOW_K-.5,-.6),"ffc98a",1.0,2.6)
	# 걷어 올린 셔터와 길에 내놓은 것
	spin_("ot_tin",kit.p(A-.05,LOW_K-.33,OUT_P+.10),Vector3.UP,kit.right,[[3.3,.0],[3.3,.11],[.0,.11],[.0,.0]],10)
	for j in 3:
		for i in (2 if j<2 else 1):
			var u := A+.05+i*.50+.02*(j%2)
			var y := lie_u(-u,WALL_P.z+OUT_P-.3)+j*.27
			kit.box(["gk_paint3","pz_red","gk_paint1"][(i+j)%3],u,u+.46,y,y+.25,OUT_P-.50,OUT_P-.12)
			for q in 4: kit.turn("gk_paint1",kit.p(u+.08+q*.10,y+.25,OUT_P-.38),[[.045,.0],[.045,.015],[-.02,.018]],7)

# --- 붕어빵 틀 ----------------------------------------------------------------
func iron_m() -> void:
	const A := MID_M-2.25
	const B := MID_M+2.25
	# 부엌 칸: 바닥, 옆벽, 지붕
	kit.flat("of_step",A,B,OUT_M,.0,FLOOR_K)
	kit.box("hu_conc",A-.02,B+.02,-.5,FLOOR_K,OUT_M-.02,OUT_M+.1)
	board("pb_kitchen",Rect2(A+.05,FLOOR_K,4.3125,2.0625),-.03)
	kit.slab("sl_ivory",[Vector2(A,2.9),Vector2(B,2.9),Vector2(B,2.4),Vector2(A,2.4)],-.025,3.)
	kit.flat("sl_ivory",A,B,OUT_M,.0,2.80,true)
	for s: float in [-1.,1.]:
		var u := A if s<0. else B
		kit.flank("pb_iron",u,-.4,2.95,OUT_M,.02,s)
		kit.flank("sl_ivory",u-s*.05,FLOOR_K,2.85,OUT_M,.0,-s)
		kit.box("pb_iron",u-.09,u+.09,-.4,3.0,OUT_M-.06,OUT_M+.10)
		for y: float in [.55,1.4,2.25,2.85]: spin_("sl_grey",kit.p(u,y,OUT_M-.06),kit.right,-kit.deep,[[.035,.0],[.02,.035],[.0,.04]],6)
	kit.flat("pb_iron",A,B,OUT_M,.02,2.97)
	# 경첩: 굵은 통 다섯
	for i in 5: spin_("cf_iron",kit.p(A+.1+i*.9,2.98,OUT_M-.06),Vector3.UP,kit.right,[[.70,.0],[.70,.12],[.0,.12],[.0,.0]],10)
	stick("sl_grey",kit.p(A-.14,2.98,OUT_M-.06),kit.p(B+.14,2.98,OUT_M-.06),.07)
	# 아랫짝: 앞으로 드러누운 무쇠 판. 골이 파였다
	kit.box("pb_iron",A-.08,B+.08,1.02,1.16,OUT_M-.52,OUT_M+.20)
	kit.box("cf_iron",A-.10,B+.10,1.12,1.20,OUT_M-.56,OUT_M-.48)
	kit.slab("pb_iron",[Vector2(A,1.04),Vector2(B,1.04),Vector2(B,-.4),Vector2(A,-.4)],OUT_M,4.)
	for i in 12: kit.box("cf_iron",A+.16+i*.38,A+.22+i*.38,FLOOR_K,1.0,OUT_M-.06,OUT_M)
	board("pb_sign",Rect2(MID_M-1.72,.45,2.0,.53),OUT_M-.07)
	# 윗짝의 틀: 경첩에서 젖혀져 길 쪽으로 기운다
	var base: Vector3 = kit.p(MID_M,3.06,OUT_M-.04)
	var long: Vector3 = (Vector3.UP*.975-kit.deep*.222).normalized()
	var face: Vector3 = (-kit.deep*.975-Vector3.UP*.222).normalized()
	var put := func(a: float,b: float,h: float) -> Vector3: return base+kit.right*a+long*b+face*h
	up_p = long
	nrm = face
	const W := 2.28
	const H := 2.95
	var skin := func(h: float,w: float,lo: float,hi: float,front: bool) -> void:
		var v := [put.call(-w,hi,h),put.call(w,hi,h),put.call(w,lo,h),put.call(-w,lo,h)]
		var t := [Vector2(0,0),Vector2(w*2.,0),Vector2(w*2.,hi-lo),Vector2(0,hi-lo)]
		kit.quad("pb_iron",v if front else [v[1],v[0],v[3],v[2]],t)
	skin.call(.0,W,.0,H,true)
	skin.call(-.20,W,.0,H,false)
	for q: Array in [[-W,0.,-W,H],[-W,H,W,H],[W,H,W,0.],[W,0.,-W,0.]]:      # 두툼한 테
		kit.beam("pb_iron",put.call(q[0],q[1],-.05),put.call(q[2],q[3],-.05),.30,.34) if absf(q[0]-q[2])<.01 else kit.beam("pb_iron",put.call(q[0],q[1],-.05),put.call(q[2],q[3],-.05),.34,.30)
	for s: float in [-1.,1.]:
		for i in 7: spin_("sl_grey",put.call(s*W,.24+i*.42,.12),kit.right,face,[[.05,.0],[.03,.045],[.0,.05]],6)
		# 나무 손잡이 둘
		kit.beam("cf_iron",put.call(s*.55,H,-.05),put.call(s*.62,H+.62,-.05),.10,.10)
		kit.beam("wb_pine",put.call(s*.62,H+.55,-.05),put.call(s*.74,H+1.55,-.05),.20,.20)
		for b: float in [.62,1.48]: kit.beam("cf_brass",put.call(s*(.62+(b-.55)*.12),H+b,-.05),put.call(s*(.62+(b-.47)*.12),H+b+.07,-.05),.23,.23)
		kit.beam("cf_iron",put.call(s*2.0,2.2,-.2),kit.p(MID_M+s*2.0,4.4,.0),.07,.07)      # 벽에 버틴 쇠막대
		kit.beam("cf_iron",put.call(s*2.0,.9,-.2),kit.p(MID_M+s*2.0,4.4,.0),.05,.05)
	for s: float in [-1.,1.]:      # 비추는 등
		var o: Vector3 = put.call(s*1.5,.12,.95)
		stick("cf_iron",put.call(s*1.5,.02,.1),o,.035)
		kit.turn("gk_paint1",o,[[.10,.13],[.02,.10],[-.06,.03],[-.07,.0]],10)
		town.lamp(put.call(s*1.3,.75,1.15),"ffc27a",1.5,2.9)
	town.lamp(put.call(0.,1.9,1.5),"ffcf92",1.1,3.0)

# 틀에서 갓 떨어져 나온 커다란 붕어빵
const SPINE := [[0.,.05,-.05,.06],[.12,.35,-.25,.20],[.4,.72,-.55,.36],[.8,.98,-.78,.48],[1.3,1.08,-.88,.55],[1.8,1.0,-.82,.53],[2.3,.78,-.62,.43],[2.7,.50,-.38,.30],[2.95,.33,-.26,.22],[3.15,.44,-.36,.18],[3.5,.86,-.76,.15],[3.9,1.12,-1.02,.08]]
func line_m(x: float) -> Array:
	for i in SPINE.size()-1:
		if x<=SPINE[i+1][0]:
			var t: float = (x-SPINE[i][0])/(SPINE[i+1][0]-SPINE[i][0])
			var q: Array = []
			for k in range(1,4): q.append(cubic_interpolate(SPINE[i][k],SPINE[i+1][k],SPINE[maxi(0,i-1)][k],SPINE[mini(SPINE.size()-1,i+2)][k],t))
			return q
	return [1.12,-1.02,.08]
func fish_m() -> void:
	var o: Vector3 = kit.p(MID_M,3.06,OUT_M-.04)+up_p*1.44-kit.right*1.95
	var at := func(x: float,j: int) -> Array:
		var k := line_m(x)
		var t := j/5.-1.
		var y: float = lerpf(k[1],k[0],(t+1.)*.5)
		return [o+kit.right*x+up_p*y+nrm*(.02+k[2]*pow(maxf(0.,1.-pow(absf(t),2.4)),.55)),Vector2(x/3.9*3.98,1.18-y)]
	for i in 52:
		for j in 10:
			var a: Array = at.call(i*.075,j+1)
			var b: Array = at.call((i+1)*.075,j+1)
			var c: Array = at.call((i+1)*.075,j)
			var d: Array = at.call(i*.075,j)
			var n: Vector3 = (b[0]-d[0]).cross(a[0]-c[0]).normalized()
			if n.dot(nrm)<0.: n = -n
			kit._tri("pb_tai",[a[0],b[0],c[0]],[a[1],b[1],c[1]],n)
			kit._tri("pb_tai",[a[0],c[0],d[0]],[a[1],c[1],d[1]],n)
	# 등지느러미와 배지느러미
	for f: Array in [[[.75,.92],[1.15,1.30],[2.05,1.20],[2.35,.72]],[[1.25,-.82],[1.45,-1.16],[1.95,-1.10],[2.05,-.70]]]:
		for h: float in [.14]:
			var v := f.map(func(k: Array) -> Vector3: return o+kit.right*k[0]+up_p*k[1]+nrm*h)
			if f[0][1]>0.: kit.quad("pb_fin",[v[1],v[2],v[3],v[0]],[Vector2(.3,0),Vector2(1.2,0),Vector2(1.5,.6),Vector2(0,.6)])
			else: kit.quad("pb_fin",[v[0],v[3],v[2],v[1]],[Vector2(0,0),Vector2(.8,0),Vector2(.7,.4),Vector2(.2,.4)])
		for i in 3: kit.beam("pb_fin",o+kit.right*f[i][0]+up_p*f[i][1]+nrm*.07,o+kit.right*f[i+1][0]+up_p*f[i+1][1]+nrm*.07,.10,.14)

# 팥 솥과 할머니
func stove_m() -> void:
	for k: Array in [[MID_M-.55,.40],[MID_M+.85,.34]]:
		var o: Vector3 = kit.p(k[0],FLOOR_K,OUT_M+.52)
		var r: float = k[1]
		kit.turn("cf_iron",o,[[.40,.0],[.40,r*.72],[.0,r*.9]],14)
		kit.turn("cf_brass",o,[[.80,r-.03],[.80,r+.03],[.76,r+.02],[.60,r*.97],[.46,r*.75],[.40,r*.4]],18)
		kit.turn("cf_brass",o,[[.80,r-.03],[.66,r-.05],[.66,.0]],18)
		town.face("pb_bean",o+Vector3.UP*.70-kit.right*.37+kit.deep*.37,kit.right,-kit.deep,Vector2(.74,.74),Vector2.ZERO,null,Vector2i.ONE,true)
		for s: float in [-1.,1.]: stick("cf_iron",o+kit.right*s*(r+.02)+Vector3.UP*.74,o+kit.right*s*(r+.13)+Vector3.UP*.70,.03)
		town.lamp(o+Vector3.UP*.30-kit.deep*.1,"ff8a3c",.7,1.2)
		life.vents.append([o+Vector3.UP*.86,6,1.1,.07,.26])
	life.later.append(["pb_gran_stir",kit.p(MID_M-.55,FLOOR_K,-.34),PI])
	for u: float in [MID_M-1.3,MID_M+.2,MID_M+1.5]:
		stick("cf_iron",kit.p(u,2.8,-.7),kit.p(u,2.52,-.7),.014)
		kit.turn("gk_white",kit.p(u,2.36,-.7),[[.17,.0],[.15,.04],[.03,.16],[.0,.17]],12)
		town.lamp(kit.p(u,2.12,-.75),"ffd596",.75,2.4)
	# 아랫짝 위에 늘어놓은 것: 식힘망의 붕어빵, 팥 깡통
	for i in 9:
		var o: Vector3 = kit.p(MID_M+.05+i*.20,1.20,OUT_M-.22)
		kit.beam("pb_fin",o+kit.deep*.13+Vector3.UP*.03,o-kit.deep*.09+Vector3.UP*.05,.11,.05)
		kit.beam("pb_fin",o-kit.deep*.08+Vector3.UP*.04,o-kit.deep*.16+Vector3.UP*.05,.15,.03)
	kit.box("cf_iron",MID_M-.08,MID_M+1.78,1.175,1.195,OUT_M-.44,OUT_M-.02)
	for i in 3: can_u(kit.p(MID_M-1.95+i*.36,1.17,OUT_M-.18),.155,.34)
	can_u(kit.p(MID_M-1.77,1.51,OUT_M-.17),.155,.34)

func yard_m() -> void:
	var g := func(u: float,d: float) -> float: return lie_u(-u,WALL_P.z+d)
	# 팥 자루를 수레에. 내일 삶을 것
	for j in 3:
		for i in (3 if j<2 else 2):
			var u := MID_M+.62+i*.52+.05*(j%2)
			var y: float = g.call(u,OUT_M-.5)+.12+j*.20
			kit.box("pb_sack",u,u+.50,y,y+.19,OUT_M-.98+.02*(j%2),OUT_M-.16)
			board("pb_sack",Rect2(u+.01,y+.005,.48,.18),OUT_M-.985+.02*(j%2))
	var y0: float = g.call(MID_M+1.4,OUT_M-.5)
	kit.box("wb_pine",MID_M+.55,MID_M+2.25,y0+.06,y0+.12,OUT_M-1.02,OUT_M-.14)
	for u: float in [MID_M+.7,MID_M+2.0]: kit.box("wb_pine",u,u+.1,y0-.05,y0+.06,OUT_M-1.,OUT_M-.16)
	pail_u(kit.p(MID_M-2.5,g.call(MID_M-1.9,OUT_M-.4),OUT_M-.35))
	pail_u(kit.p(MID_M-2.62,g.call(MID_M-1.5,OUT_M-.4),OUT_M-.02))
	for i in 7: blade_p("br_flower%d"%(i%3),kit.p(MID_M-2.0+.1*dice.randfn(),g.call(MID_M-2.,-1.7)+.1,OUT_M-.80),dice.randf_range(.8,1.1))
	can_u(kit.p(MID_M-2.0,g.call(MID_M-2.,-2.2),OUT_M-.80),.155,.34)
	stick("bs_bamboo",kit.p(MID_M+2.36,y0+.03,OUT_M-.1),kit.p(MID_M+2.34,y0+1.5,OUT_M+.0),.028)
	for i in 26:
		var u := dice.randf_range(3.95,10.1) if i%2 else dice.randf_range(16.0,20.7)
		blade_p(["qt_grass0","mw_weed2","qt_fern"][i%3],kit.p(u,g.call(u,(OUT_P if i%2 else OUT_M)-.05)-.03,(OUT_P if i%2 else OUT_M)-.04),dice.randf_range(.15,.35))
