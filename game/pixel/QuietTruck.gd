extends "res://pixel/QuietCycle.gd"
# 포장마차 트럭(QuietLife.gd 가 부른다). 자리는 상점가 입구 앞, 큰길 난간이 끝나고 턱 없이 이어진 빈 터(사진에는 흰 승합차가 서 있다).
# 저녁마다 상점가가 내주는 칸에 뒷걸음쳐 들어와 머리를 큰길로 두고 선다. 뒷벽에 출점 허가증이 붙어 있다.
# 낡은 민트색 작은 짐차의 짐칸에 나무집을 얹은 라멘집 夕凪軒.
# 옆벽은 위아래로 갈라진다: 위쪽은 들어 올려 처마가 되고 아래쪽은 밖으로 눕혀 상이 된다. 둘을 접으면 벽이 꼭 닫힌다.
# 짐칸이 곧 부뚜막이라 주인은 반대편 땅에 디딤판을 놓고 서서 삶는다. 바퀴에는 굄목을, 뒤 귀퉁이에는 받침 다리를 댔다.
# 좌표: u 는 차의 길이(머리가 -), d 는 폭(손님 쪽이 -), y 는 땅에서. 그림은 tools/pixel/own/truck.py
const HEAD_T := [[.26,1.62,.66,.60,.10],[.36,1.70,.66,.655,.14],[.62,1.74,.66,.675,.17],[.92,1.72,.66,.675,.17],[1.02,1.67,.66,.665,.16],[1.50,1.45,.67,.615,.15],[1.60,1.38,.69,.59,.15],[1.69,1.24,.75,.52,.15],[1.735,1.06,.85,.40,.12]]
const BOX_T := [-.64,1.66,.70]      # 나무집의 앞, 뒤, 폭 절반
const BED_T := .66                  # 짐칸 바닥
const PLATE_T := 2.28               # 도리
const HINGE_T := 2.10               # 들어 올린 벽의 돌쩌귀
const FLAP_T := [Vector2(1.035,.11),Vector2(.74,.08)]  # 손님 쪽과 주인 쪽의 벽이 나간 길이와 들린 높이. 주인 쪽은 표지 기둥에 닿지 않게 짧다
const STOVE_T := .88
const COUNTER_T := .985
const COOK_T := .50
const AT_T := Vector3(-33.68,.008,-5.90)
const WAY_T := -PI*.5+.18      # 머리는 북쪽 큰길, 손님은 서쪽. 난간과 나란히 조금 튼다
func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 1027
	start(life.village,Vector3.ZERO,0.)
	var node := Node3D.new()
	node.name = "truck"
	var was: Array = [town.stage,town.bins]
	was[0].add_child(node)
	town.stage = node
	town.bins = {}
	truck_t(AT_T,WAY_T)
	lot_t()
	town.pack()
	town.stage = was[0]
	town.bins = was[1]
	for i in 15:      # 비스듬히 선 몸을 작은 네모로 나누어 막는다
		for d: float in [-1.0,-.6,-.2,.2,.6,1.0]:
			if d<-.9 and (i<4 or i>12): continue      # 상이 없는 머리와 꽁무니 곁은 비운다
			shut_t(-1.75+i*.26,d,.20)
	for u: float in STOOLS_T: shut_t(u,-1.34,.20)
func shut_t(u: float,d: float,r: float) -> void:
	kit.stand(AT_T,WAY_T)
	var q: Vector3 = kit.p(u,0.,d)
	town.solid.append(Rect2(q.x-r,q.z-r,r*2.,r*2.))
const STOOLS_T := [-.52,.02,.62]
func truck_t(o: Vector3,way: float) -> void:
	kit.stand(o,way)
	car_at = Transform3D(Basis(kit.deep,Vector3.UP,kit.right),o)
	cab_t()
	frame_t()
	room_t()
	roof_t()
	for side: float in [-1.,1.]: flap_t(side)
	stove_t()
	shelf_t()
	back_t()
	front_t()
	folk_t()
	yard_t()

# 양쪽에서 보이는 네모
func two_t(title: String,v: Array,t: Array) -> void:
	kit.quad(title,v,t)
	kit.quad(title,[v[1],v[0],v[3],v[2]],[t[1],t[0],t[3],t[2]])
# 위를 보는 둥근 면
func disc_t(title: String,o: Vector3,r: float,n := 16) -> void:
	for i in n:
		var a := Vector2.from_angle(TAU*i/n)*r
		var b := Vector2.from_angle(TAU*(i+1)/n)*r
		var c := Vector2.ONE*.2
		kit._tri(title,[o,o+Vector3(a.x,0.,a.y),o+Vector3(b.x,0.,b.y)],[c,c+a,c+b],Vector3.UP)
# 앞뒤(±u)를 보는 그림. h 는 (d, y, 폭, 높이)
func end_t(title: String,u: float,face: float,h: Rect2) -> void:
	town.face(title,kit.p(u,h.end.y,h.position.x if face>0. else h.end.x),kit.deep*face,Vector3.DOWN,h.size,Vector2.ZERO,null,Vector2i.ONE,true)

# --- 차 --------------------------------------------------------------------
func cab_t() -> void:
	hull_(HEAD_T,-1.,["yr_side","yr_front","yr_back","yr_cream"],1.75,1.76,22.5/32.)
	wheels([-1.28,1.05],.60,.26)
	# 튀어나온 둥근 전조등
	for d: float in [-.45,.45]:
		for i in 18:
			var a := TAU*i/18.
			var b := TAU*(i+1)/18.
			var at := func(q: float,u: float,r: float) -> Vector3: return kit.p(u,.76+sin(q)*r,d+cos(q)*r)
			two_t("yr_steel",[at.call(a,-1.775,.135),at.call(b,-1.775,.135),at.call(b,-1.66,.15),at.call(a,-1.66,.15)],[Vector2(i*.05,0),Vector2(i*.05+.05,0),Vector2(i*.05+.05,.11),Vector2(i*.05,.11)])
		end_t("yr_eye",-1.776,-1.,Rect2(d-.14,.62,.28,.28))
	# 범퍼: 끝이 뒤로 꺾인 크림색 철판과 받침 쇠
	kit.box("yr_cream",-1.845,-1.795,.37,.475,-.56,.56)
	for e: float in [-1.,1.]:
		kit.beam("yr_cream",kit.p(-1.822,.4225,e*.555),kit.p(-1.66,.4225,e*.70),.05,.105)
		kit.box("bw_dark",-1.80,-1.60,.40,.45,e*.34-.02,e*.34+.02)
	end_t("yr_plate",-1.847,-1.,Rect2(-.165,.345,.33,.165))
	for e: float in [-1.,1.]:      # 팔이 긴 옆거울과 지붕의 빗물 홈
		stick("bw_dark",kit.p(-1.56,1.06,e*.655),kit.p(-1.66,1.20,e*.82),.016)
		stick("bw_dark",kit.p(-1.52,1.30,e*.635),kit.p(-1.66,1.24,e*.82),.016)
		kit.box("bw_dark",-1.685,-1.655,1.13,1.31,e*.83-.055,e*.83+.055)
		end_t("yr_steel",-1.654,1.,Rect2(e*.83-.045,1.14,.09,.16))
		stick("yr_cream",kit.p(-1.33,1.575,e*.607),kit.p(-.70,1.575,e*.607),.02)
		kit.box("yr_mint",-.70,-.655,.30,1.50,e*.63-.02,e*.63+.02)

# 사다리꼴 차대, 짐칸 판, 흙받기, 등과 번호판
func frame_t() -> void:
	for e: float in [-1.,1.]: kit.box("bw_dark",-1.5,1.60,.37,.49,e*.34-.035,e*.34+.035)
	for u: float in [-.5,.25,.80,1.30,1.57]: kit.box("bw_dark",u-.03,u+.03,.40,.47,-.34,.34)
	stick("bw_dark",kit.p(1.05,.26,-.6),kit.p(1.05,.26,.6),.07)
	kit.turn("bw_dark",kit.p(1.05,.18,.0),[[.18,.0],[.16,.10],[.0,.10],[-.02,.0]],10)
	kit.box("bw_dark",.05,.55,.22,.42,.36,.60)      # 연료통
	stick("ot_tin",kit.p(-.3,.30,-.42),kit.p(1.72,.28,-.42),.045)      # 배기관
	var w: float = BOX_T[2]
	kit.box("yr_mint",BOX_T[0]-.02,BOX_T[1]+.02,.50,BED_T,-w+.02,w-.02)
	for e: float in [-1.,1.]:
		kit.box("yr_mint",BOX_T[0]-.02,BOX_T[1]+.02,.635,.672,e*w-.012,e*w+.012)
		kit.box("yr_mint",BOX_T[0]-.02,BOX_T[1]+.02,.495,.518,e*w-.012,e*w+.012)
		kit.box("bw_dark",1.36,1.375,.16,.50,e*.60-.10,e*.60+.10)      # 흙받기
		for u: float in [-.56,1.56]: kit.box("pz_red",u-.03,u+.03,.55,.59,e*(w+.012)-.008,e*(w+.012)+.008)
	board("yr_name",Rect2(-.49,.505,2.0,.146),-w+.014)
	end_t("yr_mint",BOX_T[1]+.022,1.,Rect2(-w+.02,.50,2.*w-.04,.16))
	for e: float in [-1.,1.]: end_t("yr_tail",BOX_T[1]+.03,1.,Rect2(e*.58-.055,.49,.11,.17))
	end_t("yr_plate",BOX_T[1]+.03,1.,Rect2(-.44,.50,.30,.15))

# --- 나무집 -----------------------------------------------------------------
func room_t() -> void:
	var a: float = BOX_T[0]
	var b: float = BOX_T[1]
	var w: float = BOX_T[2]
	for e: float in [-1.,1.]:
		kit.box("yr_post",a,b,BED_T,BED_T+.06,e*(w-.035)-.035,e*(w-.035)+.035)      # 토대
		kit.box("yr_post",a-.10,b+.10,PLATE_T-.09,PLATE_T,e*(w-.035)-.035,e*(w-.035)+.035)      # 도리. 끝이 밖으로 나온다
		kit.box("yr_post",a+.04,b-.04,HINGE_T,HINGE_T+.07,e*(w-.03)-.03,e*(w-.03)+.03)      # 돌쩌귀를 단 인방
		for u: float in [a+.04,b-.04]:
			kit.box("yr_post",u-.04,u+.04,BED_T+.06,PLATE_T-.09,e*(w-.04)-.04,e*(w-.04)+.04)
			kit.beam("yr_post",kit.p(u+(.04 if u<0. else -.04),1.88,e*(w-.03)),kit.p(u+(.25 if u<0. else -.25),HINGE_T+.01,e*(w-.03)),.05,.045)      # 버팀대
	for k: Array in [[a,-1.],[b,1.]]:      # 앞뒤 벽과 박공
		var u: float = k[0]
		kit.flank("yr_plank",u+.012*k[1],BED_T+.05,PLATE_T-.08,-w+.05,w-.05,k[1])
		kit.flank("yr_pale",u-.03*k[1],BED_T+.05,PLATE_T-.08,-w+.05,w-.05,-k[1])
		kit.box("yr_post",u-.04,u+.04,PLATE_T-.09,PLATE_T,-w,w)
		for s_: float in [1.,-1.]:
			var v := [kit.p(u+.012*s_*k[1],PLATE_T+.42,.0),kit.p(u+.012*s_*k[1],PLATE_T,w),kit.p(u+.012*s_*k[1],PLATE_T,-w)]
			if s_*k[1]<0.: v = [v[0],v[2],v[1]]
			kit._tri("yr_lap",v,[Vector2(.7,0),Vector2(1.4,.42),Vector2(0,.42)] if s_*k[1]>0. else [Vector2(.7,0),Vector2(0,.42),Vector2(1.4,.42)],kit.right*s_*k[1])
		kit.box("yr_post",u+.01*k[1]-.03,u+.01*k[1]+.03,PLATE_T,PLATE_T+.36,-.035,.035)      # 동자기둥
	kit.box("yr_post",a-.20,b+.20,PLATE_T+.33,PLATE_T+.41,-.035,.035)      # 마룻대

# 기와막대 지붕: 서까래, 지붕널, 칠한 쇠판, 막대, 용마루, 박공널
func roof_t() -> void:
	var a: float = BOX_T[0]-.22
	var b: float = BOX_T[1]+.22
	var top := PLATE_T+.455
	var low := top-.55
	for e: float in [-1.,1.]:
		var d := e*.92
		var v := [kit.p(a,top,.0),kit.p(b,top,.0),kit.p(b,low,d),kit.p(a,low,d)]
		var long := Vector2(.92,.55).length()
		var t := [Vector2(0,0),Vector2(b-a,0),Vector2(b-a,long),Vector2(0,long)]
		kit.quad("yr_roof",v if e<0. else [v[1],v[0],v[3],v[2]],t if e<0. else [t[1],t[0],t[3],t[2]])
		var u := v.map(func(p: Vector3) -> Vector3: return p+Vector3.DOWN*.035)
		kit.quad("yr_pale",u if e>0. else [u[1],u[0],u[3],u[2]],t if e>0. else [t[1],t[0],t[3],t[2]])
		var n := 9
		for i in n+1:      # 막대
			var x := lerpf(a+.015,b-.015,float(i)/n)
			kit.beam("yr_roof",kit.p(x,top+.012,e*.02),kit.p(x,low+.012,d),.032,.034)
			kit.box("yr_roof",x-.021,x+.021,low-.012,low+.034,d-.012,d+.012)
		for i in 7:      # 서까래
			var x := lerpf(a+.10,b-.10,i/6.)
			kit.beam("yr_post",kit.p(x,top-.065,.0),kit.p(x,low-.062,d*.985),.04,.045)
		kit.box("yr_roof",a,b,low-.045,low+.008,d-.014,d+.014)      # 처마 끝의 물끊기
		for x: float in [a+.01,b-.01]: kit.beam("yr_post",kit.p(x,top-.045,.0),kit.p(x,low-.05,d*1.01),.032,.115)      # 박공널
	kit.beam("yr_roof",kit.p(a-.02,top+.03,.0),kit.p(b+.02,top+.03,.0),.06,.11)
	# 연통: 국물 솥 위의 갓에서 지붕을 뚫고 나간다
	var o: Vector3 = kit.p(1.18,.0,.22)
	kit.turn("yr_steel",o,[[2.20,.065],[1.96,.25],[1.91,.25]],14)
	kit.turn("yr_steel",o,[[1.91,.245],[1.96,.245],[2.19,.06]],14)
	kit.turn("ot_tin",o,[[3.02,.065],[2.20,.065]],12)
	for y: float in [2.66,2.90]: kit.turn("yr_steel",o,[[y+.02,.0],[y+.02,.073],[y-.02,.073]],12)
	kit.turn("yr_roof",o,[[2.66,.07],[2.56,.13],[2.50,.15]],12)
	for i in 3: stick("bw_dark",o+Vector3(cos(i*TAU/3.)*.055,3.0,sin(i*TAU/3.)*.055),o+Vector3(cos(i*TAU/3.)*.055,3.10,sin(i*TAU/3.)*.055),.012)
	kit.turn("ot_tin",o,[[3.15,.0],[3.09,.13],[3.08,.13],[3.10,.0]],12)

# 들어 올린 옆벽: 안쪽의 띠장과 돌쩌귀, 받치는 쇠막대
func flap_t(e: float) -> void:
	var a: float = BOX_T[0]+.085
	var b: float = BOX_T[1]-.085
	var w: float = BOX_T[2]
	var reach: Vector2 = FLAP_T[0 if e<0. else 1]
	var at := func(u: float,k: float,h: float) -> Vector3: return kit.p(u,HINGE_T-.012+reach.y*k+h,e*(w+.012+reach.x*k))
	var t := [Vector2(0,0),Vector2(b-a,0),Vector2(b-a,reach.x),Vector2(0,reach.x)]
	for h: float in [.012,-.012]:
		var v := [at.call(a,0.,h),at.call(b,0.,h),at.call(b,1.,h),at.call(a,1.,h)]
		var up := (h>0.)==(e<0.)
		kit.quad("yr_lap",v if up else [v[1],v[0],v[3],v[2]],t if up else [t[1],t[0],t[3],t[2]])
	kit.beam("yr_post",at.call(a,1.,-.012),at.call(b,1.,-.012),.055,.035)
	kit.beam("yr_post",at.call(a,.03,-.028),at.call(b,.03,-.028),.035,.05)
	for u: float in [a+.022,.10,.92,b-.022]: kit.beam("yr_post",at.call(u,.0,-.030),at.call(u,.985,-.030),.05,.035)
	for u: float in [a+.25,(a+b)*.5,b-.25]: kit.box("bw_dark",u-.05,u+.05,HINGE_T-.03,HINGE_T+.05,e*(w+.004)-.008,e*(w+.004)+.008)
	for u: float in [a-.045,b+.045]:
		stick("ot_tin",kit.p(u,1.42,e*(w+.012)),at.call(u+(.05 if u<0. else -.05),.72,-.04),.018)
		kit.box("bw_dark",u-.022,u+.022,1.38,1.46,e*(w+.006)-.01,e*(w+.006)+.01)

# --- 부엌 -------------------------------------------------------------------
func stove_t() -> void:
	var a: float = BOX_T[0]+.085
	var b: float = BOX_T[1]-.085
	var w: float = BOX_T[2]
	kit.box("yr_steel",a,b,STOVE_T-.03,STOVE_T,-w+.05,w+.02)
	board("yr_lap",Rect2(a,BED_T+.06,b-a,COUNTER_T-.04-BED_T-.06),-w+.012)      # 손님 쪽의 아래 벽
	kit.box("yr_post",a,b,COUNTER_T-.085,COUNTER_T-.035,-w+.01,-w+.05)
	kit.flat("yr_pale",a,b,-w+.05,w-.02,BED_T+.01)
	# 주인 쪽: 열린 칸에 그릇 상자와 물통
	kit.box("yr_steel",a,b,STOVE_T-.10,STOVE_T-.03,w-.01,w+.012)
	for u: float in [.44,.66,1.10,1.30]: kit.turn("bw_dark",kit.p(u,STOVE_T-.085,w+.03),[[.035,.0],[.035,.022],[.0,.022]],8)
	for k: Array in [[-.44,"gd_crate"],[-.10,"yr_case"],[1.05,"gk_paint3"]]: kit.box(k[1],k[0]-.06,k[0]+.25,BED_T+.012,BED_T+.11,.28,w-.04)
	town.face("yr_lap",kit.p(b,STOVE_T-.10,w+.036),-kit.right,Vector3.DOWN,Vector2(b-a,.20))      # 내려 접은 아래 벽
	kit.box("yr_post",a,b,STOVE_T-.31,STOVE_T-.285,w+.012,w+.036)
	# 상: 아래 벽을 눕힌 두꺼운 널과 버팀쇠
	kit.box("yr_pale",a-.04,b+.04,COUNTER_T-.035,COUNTER_T,-w-.36,-w+.05)
	kit.box("yr_post",a-.04,b+.04,COUNTER_T-.045,COUNTER_T+.004,-w-.385,-w-.358)
	for u: float in [a+.15,(a+b)*.5,b-.15]:
		kit.beam("bw_dark",kit.p(u,BED_T+.06,-w),kit.p(u,COUNTER_T-.045,-w-.30),.03,.022)
		kit.box("bw_dark",u-.015,u+.015,COUNTER_T-.055,COUNTER_T-.035,-w-.33,-w)
	# 솥 셋: 면 삶는 솥, 국물 솥, 오뎅 냄비
	for k: Array in [[COOK_T+.07,.44,.20,.22,"kg_water0"],[1.18,.22,.235,.40,"ub_soup"]]:
		var o: Vector3 = kit.p(k[0],STOVE_T,k[1])
		kit.turn("bw_dark",o,[[.03,k[2]+.02],[.0,k[2]+.03]],14)
		kit.turn("yr_steel",o,[[k[3],k[2]-.012],[k[3]+.012,k[2]+.012],[k[3]-.02,k[2]],[.025,k[2]]],20)
		disc_t(k[4],o+Vector3.UP*(k[3]-.05),k[2]-.008,20)
		kit.turn("yr_steel",o,[[k[3]-.05,k[2]-.008],[k[3],k[2]-.012]],20)
		for e: float in [-1.,1.]: kit.box("bw_dark",k[0]+e*(k[2]+.025)-.02,k[0]+e*(k[2]+.025)+.02,STOVE_T+k[3]-.09,STOVE_T+k[3]-.065,k[1]-.06,k[1]+.06)
	stick("yr_steel",kit.p(1.22,STOVE_T+.30,.20),kit.p(1.06,STOVE_T+.66,.02),.014)      # 국자
	kit.box("yr_steel",-.34,.24,STOVE_T,STOVE_T+.13,.14,.52)
	town.face("ub_oden",kit.p(-.33,STOVE_T+.132,.51),kit.right,-kit.deep,Vector2(.56,.36),Vector2.ZERO,null,Vector2i.ONE,true)
	# 고명 통과 도마, 엎어 둔 그릇
	kit.box("yr_steel",.02,.79,STOVE_T,STOVE_T+.07,-.46,-.16)
	town.face("yr_pans",kit.p(.03,STOVE_T+.072,-.17),kit.right,-kit.deep,Vector2(.75,.28),Vector2.ZERO,null,Vector2i.ONE,true)
	kit.box("yr_pale",.86,1.24,STOVE_T,STOVE_T+.03,-.50,-.20)
	kit.box("yr_steel",.94,1.14,STOVE_T+.032,STOVE_T+.036,-.36,-.31)
	kit.box("wb_pine",1.14,1.24,STOVE_T+.032,STOVE_T+.052,-.35,-.32)
	for k: Array in [[-.43,-.42,6],[-.43,-.18,4],[-.20,-.34,5],[1.42,-.36,5]]:
		for i: int in k[2]: kit.turn("pz_ivory",kit.p(k[0],STOVE_T+i*.042,k[1]),[[.065,.095],[.055,.097],[.0,.05]],14)
		kit.turn("pz_red",kit.p(k[0],STOVE_T+k[2]*.042+.024,k[1]),[[.004,.0],[.004,.094],[-.006,.097]],14)
	# 상 위: 그릇, 젓가락 통, 양념, 물 주전자
	bowl_t(.66,-.90,true)
	bowl_t(1.20,-.86,false)
	for u: float in [-.30,.92]:
		var o: Vector3 = kit.p(u,COUNTER_T,-.74)
		kit.turn("bs_bamboo",o,[[.11,.0],[.11,.035],[.0,.035]],10)
		for i in 7: stick("wb_pine",o+Vector3(.008*(i%3)-.008,.08,.008*(i%2)),o+Vector3(.022*(i%3)-.022,.215+.01*(i%2),.03*(i%2)-.015),.006)
	for i in 4: kit.turn(["pz_red","bw_dark","gk_paint3","pz_ivory"][i],kit.p(.30+i*.062,COUNTER_T,-.72),[[.125,.0],[.125,.011],[.085,.022],[.0,.024]],9)
	kit.turn("gk_paint1",kit.p(1.06,COUNTER_T,-.74),[[.30,.0],[.30,.016],[.22,.02],[.17,.042],[.0,.042]],11)
	kit.turn("yr_steel",kit.p(-.44,COUNTER_T,-.80),[[.19,.0],[.18,.03],[.15,.055],[.02,.075],[.0,.07]],12)
func bowl_t(u: float,d: float,full: bool) -> void:
	var o: Vector3 = kit.p(u,COUNTER_T,d)
	kit.turn("pz_ivory",o,[[.075,.105],[.03,.075],[.0,.045]],14)
	kit.turn("pz_red",o,[[.078,.106],[.066,.1035]],14)
	if full: town.face("ub_soup",o+Vector3.UP*.062-kit.right*.09+kit.deep*.09,kit.right,-kit.deep,Vector2(.18,.18),Vector2.ZERO,null,Vector2i.ONE,true)
	else: disc_t("ub_soup",o+Vector3.UP*.03,.07)

# 앞벽 안쪽의 선반 두 줄, 값 적은 종이, 전구
func shelf_t() -> void:
	var a: float = BOX_T[0]+.04
	for y: float in [1.34,1.66]:
		kit.box("yr_pale",a,a+.20,y,y+.022,-.56,.56)
		for d: float in [-.46,.46]: kit.beam("yr_post",kit.p(a,y-.11,d),kit.p(a+.17,y,d),.022,.022)
	for i in 5: kit.turn(["gk_paint1","gk_paint3","bw_dark"][i%3],kit.p(a+.10,1.362,-.44+i*.11),[[.25,.0],[.25,.014],[.18,.018],[.14,.036],[.0,.036]],9)
	for i in 3: kit.box("yr_case",a+.02,a+.19,1.682,1.80,-.50+i*.30,-.24+i*.30)
	# 라디오: 저녁 야구 중계를 듣는다
	kit.box("pz_red",a+.05,a+.17,1.362,1.50,.18,.42)
	end_t("yr_steel",a+.172,1.,Rect2(.20,1.385,.11,.09))
	stick("yr_steel",kit.p(a+.10,1.50,.40),kit.p(a+.14,1.64,.50),.008)
	for k: Array in [[-.34,0],[-.14,1],[1.10,2],[1.30,3]]:
		board("ub_menu%d"%k[1],Rect2(k[0],1.60,.155,.465),.615)
	end_t("yr_note",BOX_T[1]-.05,-1.,Rect2(-.40,1.45,.28,.405))
	for u: float in [.04,1.0]:
		stick("bw_dark",kit.p(u,PLATE_T+.10,-.20),kit.p(u,2.03,-.20),.01)
		kit.turn("yr_cream",kit.p(u,1.92,-.20),[[.11,.02],[.09,.035],[.03,.13],[.025,.13]],14)
		kit.turn("br_globe",kit.p(u,1.90,-.20),[[.06,.0],[.045,.03],[.0,.045],[-.035,.0]],10)
	kit.box("yr_post",-.60,1.62,PLATE_T-.06,PLATE_T-.01,-.23,-.17)
	town.lamp(kit.p(.50,1.84,-.10),"ffd08c",2.3,5.2)
	town.lamp(kit.p(.50,1.62,-1.02),"ffc07a",.7,2.6)

# 뒤: 불 켜진 창, 발판과 국수 상자, 받침 다리
func back_t() -> void:
	var b: float = BOX_T[1]
	end_t("yr_win",b+.03,1.,Rect2(-.28,1.28,.56,.56))
	for k: Array in [[-.32,-.28,1.24,1.88],[.28,.32,1.24,1.88]]: kit.box("yr_post",b+.01,b+.05,k[2],k[3],k[0],k[1])
	kit.box("yr_post",b+.01,b+.05,1.84,1.88,-.34,.34)
	kit.box("yr_post",b+.01,b+.09,1.23,1.27,-.36,.36)
	two_t("yr_roof",[kit.p(b+.01,2.00,-.38),kit.p(b+.01,2.00,.38),kit.p(b+.20,1.91,.38),kit.p(b+.20,1.91,-.38)],[Vector2(0,0),Vector2(.76,0),Vector2(.76,.21),Vector2(0,.21)])
	for d: float in [-.35,.35]: stick("yr_post",kit.p(b+.02,1.88,d),kit.p(b+.17,1.91,d),.02)
	for y: float in [.86,1.06]: kit.box("yr_post",b+.01,b+.035,y-.03,y+.03,-.62,.62)      # 띠장
	kit.box("yr_pale",b+.03,b+.29,.42,.45,-.50,.50)
	for d: float in [-.44,.44]:
		kit.box("bw_dark",b-.10,b+.29,.385,.42,d-.02,d+.02)
		stick("bw_dark",kit.p(b+.27,.42,d),kit.p(b+.03,.72,d),.014)
	for k: Array in [[-.45,.45],[.03,.45],[-.20,.825]]:
		kit.box("yr_case",b+.05,b+.27,k[1],k[1]+.37,k[0],k[0]+.42)
		end_t("yr_case",b+.273,1.,Rect2(k[0],k[1],.42,.37))
	for e: float in [-1.,1.]:      # 받침 다리
		stick("ot_tin",kit.p(1.50,.02,e*.60),kit.p(1.50,.50,e*.60),.04)
		kit.box("wb_pine",1.40,1.60,-.02,.03,e*.60-.10,e*.60+.10)

# 포렴과 초롱
func front_t() -> void:
	var w: float = BOX_T[2]
	stick("bs_bamboo",kit.p(-.50,2.075,-w-.05),kit.p(1.52,2.075,-w-.05),.022)
	for i in 4:
		var u := -.44+i*.475
		var lean := (dice.randf()-.5)*.09
		two_t("yr_noren",[kit.p(u,2.07,-w-.055),kit.p(u+.465,2.07,-w-.055),kit.p(u+.463,1.77,-w-.06-lean),kit.p(u+.002,1.77,-w-.06-lean*.5)],[Vector2(i*.4219,0),Vector2(i*.4219+.4219,0),Vector2(i*.4219+.4219,.3125),Vector2(i*.4219,.3125)])
	var c: Vector3 = kit.p(1.47,1.84,-w-.80)
	stick("bw_dark",c+Vector3.UP*.24,c+Vector3.UP*.34,.012)
	lantern_u(c)
	town.lamp(c-kit.deep*.10+Vector3.DOWN*.42,"ff8a5a",.8,2.6)

func folk_t() -> void:
	var way := atan2(kit.deep.x,kit.deep.z)
	for u: float in STOOLS_T: stool_t(u,-1.32)
	life.later.append(["ub_man_slurp",kit.p(.02,.185,-1.26),way])
	life.later.append(["ub_uncle_sake",kit.p(.62,.185,-1.26),way])
	for i in 3: kit.box("wb_pine",COOK_T-.50,COOK_T+.50,.165,.20,.76+i*.125,.87+i*.125)
	for u: float in [-.42,.42]: kit.box("wb_pine",COOK_T+u-.03,COOK_T+u+.03,.0,.165,.76,1.12)
	life.later.append(["ub_cook_boil",kit.p(COOK_T,.20,.93),way+PI])
	life.vents.append([kit.p(COOK_T+.07,STOVE_T+.24,.44),12,1.5,.16,.55])
	life.vents.append([kit.p(1.18,3.12,.22),8,1.7,.10,.40])
func stool_t(u: float,d: float) -> void:      # 발걸이가 있는 높은 의자
	kit.turn("yr_vinyl",kit.p(u,.0,d),[[.69,.145],[.67,.16],[.63,.155],[.63,.0]],16)
	disc_t("yr_vinyl",kit.p(u,.69,d),.146)
	kit.turn("yr_steel",kit.p(u,.0,d),[[.655,.163],[.635,.163]],16)
	for i in 4:
		var w: Vector3 = kit.right*cos(PI*.25+PI*.5*i)+kit.deep*sin(PI*.25+PI*.5*i)
		stick("ot_tin",kit.p(u,.64,d)+w*.10,kit.p(u,.0,d)+w*.20,.022)
	for i in 12: stick("ot_tin",kit.p(u+cos(TAU*i/12.)*.155,.29,d+sin(TAU*i/12.)*.155),kit.p(u+cos(TAU*(i+1)/12.)*.155,.29,d+sin(TAU*(i+1)/12.)*.155),.016)

# 땅에 내려 둔 것: 굄목, 가스통, 물통, 빈 병 상자, 손님 가방
func yard_t() -> void:
	for k: Array in [[-1.60,-1.],[-.96,1.]]:
		for e: float in [-.60,.60]:
			kit.beam("wb_pine",kit.p(k[0],.0,e),kit.p(k[0]-k[1]*.07,.10,e),.10,.13)
	kit.turn("yr_steel",kit.p(1.34,.0,.92),[[1.02,.0],[1.02,.05],[.96,.06],[.92,.15],[.08,.155],[.0,.12]],14)
	kit.turn("cf_iron",kit.p(1.34,.0,.92),[[1.10,.0],[1.10,.07],[1.02,.07]],8)
	stick("pz_red",kit.p(1.30,1.0,.88),kit.p(1.18,.84,.72),.020)
	pail_u(kit.p(-.26,.0,.98))
	for j in 2: kit.box("pk_mikan" if j else "gd_crate",-1.02,-.60,j*.28,.02+j*.28+.24,.78,1.12)
	for i in 6: kit.turn("gk_paint1" if i%3 else "gk_paint3",kit.p(-.96+.10*(i%4),.50,.87+.14*(i/4)),[[.22,.0],[.22,.014],[.16,.016],[.11,.034],[.0,.034]],8)
	town.loose("br_bag",kit.p(1.02,.0,-1.02))

# 상점가가 내주는 칸: 흰 모서리 금, 뒷벽의 허가증, 저녁 장사를 알리는 세움판
func lot_t() -> void:
	for a: float in [-2.02,2.10]:
		for e: float in [-1.,1.]:
			var q := signf(a)
			var x := .96*e
			kit.flat("vg_line",minf(a,a-q*.55),maxf(a,a-q*.55),x-.04,x+.04,.016)
			kit.flat("vg_line",a-.04,a+.04,minf(x,x-e*.40),maxf(x,x-e*.40),.018)
	end_t("yr_permit",BOX_T[1]+.022,1.,Rect2(.34,1.36,.27,.36))
	end_t("yr_post",BOX_T[1]+.018,1.,Rect2(.325,1.345,.30,.39))
	var was: Array = [kit.zero,kit.right,kit.deep]
	kit.stand(Vector3(-32.75,.01,-3.35),.25)      # 세움판은 상점가에서 나오는 사람을 본다
	for side: float in [1.,-1.]:
		for e: float in [-.21,.21]: kit.beam("yr_post",kit.p(e,.0,side*.16),kit.p(e,.86,side*.02),.03,.025)
	var v := [kit.p(-.21,.84,-.035),kit.p(.21,.84,-.035),kit.p(.21,.16,-.148),kit.p(-.21,.16,-.148)]
	kit.quad("yr_stand",v,[Vector2(0,0),Vector2(.42,0),Vector2(.42,.69),Vector2(0,.69)])
	kit.quad("yr_pale",[v[1],v[0],v[3],v[2]].map(func(p: Vector3) -> Vector3: return p+kit.deep*.012),[Vector2(0,0),Vector2(.42,0),Vector2(.42,.69),Vector2(0,.69)])
	kit.zero = was[0]
	kit.right = was[1]
	kit.deep = was[2]

func lantern_u(c: Vector3) -> void:
	var r := [[.22,.07],[.18,.12],[.10,.155],[.0,.165],[-.10,.155],[-.18,.12],[-.22,.07]]
	var n := 16
	for j in r.size()-1:
		for i in n:
			var a := TAU*i/n
			var b := TAU*(i+1)/n
			var at := func(q: float,k: Array) -> Vector3: return c+(kit.right*-cos(q)-kit.deep*sin(q))*k[1]+Vector3.UP*k[0]
			var t := func(q: int,k: Array) -> Vector2: return Vector2(fposmod(q*2./n,1.0001)*.6875 if q%8 or q==0 else (.6875 if q==i+1 else 0.),(.22-k[0])/.44*.625)
			kit.quad("ub_lamp",[at.call(a,r[j]),at.call(b,r[j]),at.call(b,r[j+1]),at.call(a,r[j+1])],[t.call(i,r[j]),t.call(i+1,r[j]),t.call(i+1,r[j+1]),t.call(i,r[j+1])])
	for k: float in [.22,-.25]: kit.turn("bw_dark",c+Vector3.UP*k,[[.03,.0],[.03,.075],[.0,.075],[.0,.0]],12)

func pail_u(o: Vector3) -> void:
	kit.turn("gk_paint3",o,[[.05,.0],[.05,.12],[.30,.15],[.30,.16],[.0,.12]],12)
	disc_t("kg_water0",o+Vector3.UP*.24,.143,12)
