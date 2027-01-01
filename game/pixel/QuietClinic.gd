extends "res://pixel/QuietBath.gd"
# 네거리 모퉁이의 오래된 의원 みなせ医院(QuietLife.gd 가 부른다). 의사 하나, 간호사 하나. 저녁 진료가 끝나 가고 대기실에 불이 켜져 있다. 옛 B2393 자리.
# 모퉁이를 비스듬히 잘라 문을 냈다. 위(학교), 아래(큰길), 길 양쪽 어디서 와도 문과 둥근 등이 보인다. 위층이 그 위로 나와 비를 가린다.
# 비탈 쪽 땅이 낮아 골목에서는 한 층이 더 드러난다: 약 창고의 창과 의사네 살림집 문. 동쪽은 한 층 낮은 살림채.
# 면마다 자리를 새로 잡는다(face_). N 길 쪽(u 는 서쪽으로), W 골목 쪽(u 는 남쪽으로), C 모퉁이의 문, S 뒤, V 살림채의 앞.
const WIDE_ := 7.2         # 본채의 길 쪽 너비
const LONG_ := 6.884
const CUT := 1.7           # 모퉁이를 자른 길이
const PORCH := 14.87
const DO := 14.90          # 신 벗는 바닥
const FL := 15.06          # 마루
const BASE := 15.0
const TOP1 := 17.62
const BELT := 17.80
const ROOF := 20.02
const DOOR := Rect2(.452,DO,1.5,2.42)
const WAIT := Rect2(3.0,15.90,1.62,1.35)       # 대기실 창(N)
const CURE := Rect2(.75,15.90,1.05,1.35)       # 진찰실 앞쪽 창(N)
const SIDE := Rect2(2.36,15.90,1.12,1.35)      # 대기실 창(W)
const DRUG := Rect2(4.75,16.15,.80,1.00)       # 약국 창(W)
const CELL_ := Rect2(2.55,13.50,1.05,.62)      # 약 창고 창(W)
const HOME_ := Rect2(5.05,12.13,1.35,1.95)     # 살림집 문(W)
const MID := 4.1           # 대기실의 뒷벽(N 의 d)
const PART := 2.5          # 대기실의 동쪽 벽(N 의 u)
const HATCH := Rect2(4.75,FL+.95,1.10,.80)
const EXAM := Rect2(2.95,FL,1.20,1.88)
const STEP_IN := 1.25      # 문에서 마루 턱까지
const NZ := Vector3(-48.765,0.,-66.886)
const NR := Vector3(-.98262,0.,.18561)
const ND := Vector3(.18561,0.,.98262)
const LOW_ := 12.10        # 살림집 문 앞의 터
# 길 끝의 높이. 서쪽 모퉁이에서 동쪽으로 잰 거리마다
const FALL := [[-1.,14.56],[0.,14.55],[2.,14.53],[3.,14.49],[4.,14.42],[5.,14.20],[6.,13.98],[7.,13.73],[8.,13.48],[9.,13.24],[10.,13.0],[11.,12.75],[12.,12.5],[13.,12.28]]
var roof_ := "mw_tileb"      # 네모지붕의 기와
var facing := 0.           # 길 쪽을 보는 고개

func face_(k: String) -> void:
	match k:
		"N": kit.stand(NZ,atan2(-NR.z,NR.x))
		"W": kit.stand(NZ+NR*WIDE_,atan2(-ND.z,ND.x))
		"C":
			var way: Vector3 = (NR+ND).normalized()
			kit.stand(NZ+NR*(WIDE_-CUT),atan2(-way.z,way.x))
		"S": kit.stand(NZ+NR*WIDE_+ND*LONG_,atan2(NR.z,-NR.x))
		"V": kit.stand(NZ-NR*5.57+ND*.45,atan2(-NR.z,NR.x))
		"E": kit.stand(NZ-NR*5.57+ND*6.2,atan2(ND.z,-ND.x))

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 515
	start(life.village,NZ,atan2(-NR.z,NR.x))
	facing = atan2(-ND.x,-ND.z)
	lot()
	front()
	west()
	corner()
	back_()
	upper()
	wing()
	waiting()
	hatch_()
	exam()

func fall(u: float) -> float: return midway.along(FALL,WIDE_-u)      # N 의 u 에서 길의 높이

# 바닥이나 천장으로 까는 볼록한 판. ps 는 (u, d), 위에서 보아 도는 방향은 상관없다
func poly(title: String,ps: Array,y: float,down := false) -> void:
	for i in range(1,ps.size()-1):
		var q: Array = [ps[0],ps[i],ps[i+1]]
		var v := q.map(func(e: Vector2) -> Vector3: return kit.p(e.x,y,e.y))
		var up: Vector3 = Vector3.DOWN if down else Vector3.UP
		if ((v[1] as Vector3)-v[0]).cross((v[2] as Vector3)-v[0]).dot(up)>0.:      # 앞면은 시계 방향
			v = [v[0],v[2],v[1]]
			q = [q[0],q[2],q[1]]
		kit._tri(title,v,q,up)

# --- 터 ------------------------------------------------------------------------
func lot() -> void:
	face_("N")
	# 길과 집 사이의 시멘트 띠. 길의 기울기를 따라 내려간다
	for i in 13:
		var a := -5.6+i*.985
		var b := a+.985
		kit.quad("hu_conc",[kit.p(a,fall(a)+.012,.55),kit.p(b,fall(b)+.012,.55),kit.p(b,fall(b)+.012,-1.85),kit.p(a,fall(a)+.012,-1.85)],[Vector2(a,0),Vector2(b,0),Vector2(b,2.4),Vector2(a,2.4)])
	verge()
	# 창 밑의 화단. 내리막이라 돌 테를 세 번 낮춘다
	for k: Array in [[3.05,5.20,14.68],[1.62,3.05,14.34],[.10,1.62,14.02]]:
		kit.box("ot_granite",k[0],k[1],k[2]-.8,k[2],-.56,-.45)
		for u: float in [k[0],k[1]-.10]: kit.box("ot_granite",u,u+.10,k[2]-.8,k[2],-.45,.0)
		kit.flat("ot_soil",k[0]+.05,k[1]-.05,-.46,.0,k[2]-.05)
	for k: Array in [[4.75,14.63,.25,.46,"ot_fl_blue",5],[4.15,14.63,.20,.34,"ot_fl_violet",3],[2.55,14.29,.26,.52,"ot_fl_blue",6],[.55,13.97,.24,.44,"ot_fl_violet",4]]: hydra(kit.p(k[0],k[1],-.24),k[2],k[3],k[4],k[5])
	for k: Array in [[3.45,14.63],[2.0,14.29],[1.2,13.97]]:
		for i in 2: town.loose("qt_fern",kit.p(k[0]+i*.17,k[1],-.22+.05*i)).scale = Vector3.ONE*dice.randf_range(.5,.7)
	# 골목 쪽: 살림집 문 앞의 작은 터와 두 단
	face_("W")
	kit.box("hu_conc",4.62,6.95,10.6,LOW_,-1.45,.0)
	kit.box("mw_cope",4.60,6.97,LOW_-.06,LOW_+.01,-1.48,-1.30)
	kit.box("hu_conc",4.75,6.2,10.6,LOW_-.17,-1.82,-1.45)
	kit.box("mw_cope",4.73,6.22,LOW_-.22,LOW_-.16,-1.84,-1.66)
	kit.box("hu_conc",4.85,6.1,10.6,LOW_-.37,-2.16,-1.82)
	kit.box("mw_cope",4.83,6.12,LOW_-.42,LOW_-.36,-2.18,-2.0)
	life.pots(kit.p(4.86,LOW_,-.28),.10,1,.9)
	life.pots(kit.p(6.66,LOW_,-.35),.12,2,.8)
	kit.box("of_step",HOME_.position.x+.1,HOME_.end.x-.1,LOW_,LOW_+.06,-.42,-.06)

# 옛 흙을 걷어 낸 자리의 길가. 화단 끝에서 살림채까지 돌 테를 이어 낮은 풀을 심는다. 널문과 자전거 앞은 비운다
func verge() -> void:
	for k: Array in [[-1.15,.10],[-3.05,-2.75]]:
		var n := maxi(1,roundi((k[1]-k[0])/.62))
		for i in n:
			var a := lerpf(k[0],k[1],float(i)/n)
			var b := lerpf(k[0],k[1],float(i+1)/n)
			var y := fall(a)+.17
			kit.box("ot_granite",a,b-.01,y-.9,y,-.56,-.45)
			kit.box("ot_soil",a,b,y-.9,y-.05,-.45,.45)
			for j in 2:
				var o: Vector3 = kit.p(dice.randf_range(a+.08,b-.08),y-.06,dice.randf_range(-.36,.0))
				town.loose("qt_fern" if (i+j)%2 else "mw_weed%d"%(dice.randi()%4),o).scale = Vector3.ONE*dice.randf_range(.5,.8)
	hydra(kit.p(-.45,fall(-.45)+.12,-.12),.24,.44,"ot_fl_blue",4)
	for i in 26:      # 시멘트 띠와 길이 만나는 금의 풀
		var u := dice.randf_range(-5.4,6.6)
		if u>4.9 or (u>-4.9 and u<-3.3): continue
		var title := "mw_weed%d"%(dice.randi()%4)
		var o: Vector3 = kit.p(u,fall(u)+.005,-1.83+dice.randf()*.06)
		var big := dice.randf_range(.25,.5)
		if o.x<-54.4: town.loose(title,o).scale = Vector3.ONE*big      # 그 동쪽은 새 길바닥(QuietPlot)이 덮어 풀 끝만 삐죽 나온다

# --- 길 쪽 --------------------------------------------------------------------
func front() -> void:
	face_("N")
	var out := WIDE_-CUT
	kit.punched("hu_conc",0.,out,11.,BASE,.0,[],BASE)
	kit.box("ot_granite",0.,out,BASE-.06,BASE+.02,-.05,.02)
	kit.punched("mn_clap",0.,out,BASE,BELT,.0,[WAIT,CURE],BELT)
	tall_(WAIT,3)
	tall_(CURE,2)
	board("mn_curtain1",CURE,.15)
	town.lamp(kit.p(CURE.get_center().x,16.5,-.45),"fff0d4",.25,1.4)
	for u: float in [.0,out]: kit.box("mn_trim",u-.06,u+.06,BASE,BELT,-.03,.06)
	belt(0.,WIDE_)
	kit.box("cf_beam",4.83,5.36,15.72,16.40,-.03,.0)      # 진료 시간표
	board("mn_hours",Rect2(4.845,15.735,.50,.625),-.035)
	kit.pipe("mw_pipe",.16,-.075,13.8,ROOF-.1,.035)
	for y: float in [15.4,17.2,18.9]: kit.box("cf_iron",.11,.21,y,y+.03,-.115,.0)

func belt(a: float,b: float) -> void:      # 층 사이의 띠
	kit.box("mn_trim",a-.05,b+.05,BELT-.10,BELT+.08,-.055,.02)
	kit.box("mn_trim",a-.05,b+.05,BELT+.08,BELT+.11,-.085,.02)

# --- 골목 쪽: 위는 널벽, 아래는 회벽과 돌 ------------------------------------------------
func west() -> void:
	face_("W")
	kit.punched("mn_clap",CUT,LONG_,BASE,BELT,.0,[SIDE,DRUG],BELT)
	kit.punched("mn_rest",0.,LONG_,11.,BASE,.0,[CELL_,HOME_],BASE)
	for k: Array in [[4.45,1.7],[1.02,1.2]]: board("mn_drip",Rect2(k[0]-.2,BASE-.12-k[1],.42,k[1]),-.012)      # 물자국은 홈통 밑에만
	for i in 2: board("mn_foot",Rect2(2.52+i*1.26,[13.10,12.67][i],1.24,.34),-.013)
	kit.box("mn_trim",-.02,LONG_+.02,BASE-.10,BASE+.03,-.06,.02)
	for i in 4:      # 돌 밑동. 골목을 따라 낮아진다
		var a := i*1.26
		var y: float = [14.42,13.72,13.05,12.62][i]
		kit.box("ot_granite",a,a+1.26,10.8,y,-.07,.02)
		kit.box("mw_cope",a-.01,a+1.27,y,y+.05,-.085,.02)
	kit.box("ot_granite",HOME_.end.x+.08,LONG_,10.8,12.62,-.07,.02)
	tall_(SIDE,2)
	tall_(DRUG,2)
	board("mn_meds",DRUG,.15)
	for u: float in [CUT,LONG_]: kit.box("mn_trim",u-.06,u+.06,BASE,BELT,-.03,.06)
	belt(0.,LONG_)
	kit.box("cf_beam",1.86,2.16,15.45,16.92,-.03,.0)      # 골목에서 올라오는 이가 보는 간판
	board("mn_plate",Rect2(1.86,15.465,.30,1.44),-.035)
	# 약 창고: 살을 댄 낮은 창
	for s: float in [1.,-1.]: kit.flank("mn_trim",CELL_.position.x if s>0. else CELL_.end.x,CELL_.position.y,CELL_.end.y,.0,.14,s)
	kit.casing("cf_beam",CELL_.grow(.05),-.01,Vector2i.ONE,.06,.10)
	kit.box("mw_cope",CELL_.position.x-.1,CELL_.end.x+.1,CELL_.position.y-.10,CELL_.position.y-.04,-.11,.02)
	board("mn_meds",CELL_,.14)
	for i in 8: kit.box("cf_iron",CELL_.position.x+.07+i*.13,CELL_.position.x+.085+i*.13,CELL_.position.y,CELL_.end.y,-.035,-.02)
	# 살림집 문
	sliding(HOME_,"cf_beam","mn_rest")
	brow("hu_seam",HOME_.position.x-.22,HOME_.end.x+.22,14.50,.62,.16)
	kit.turn("cf_brass",kit.p(4.86,13.92,-.12),[[.10,.0],[.08,.05],[.0,.07]],8)
	kit.turn("cf_bulb",kit.p(4.86,13.80,-.12),[[.12,.05],[.07,.095],[.0,.10],[-.07,.07],[-.10,.0]],10)
	town.lamp(kit.p(5.2,13.6,-.6),"ffc884",.65,2.2)
	kit.box("cf_red",6.52,6.72,13.20,13.46,-.12,.0)
	board("fy_name",Rect2(6.55,13.56,.13,.30),-.02)
	# 빨래: 흰 가운과 수건. 벽에서 내민 장대에 넌다
	for u: float in [2.30,4.72]:
		stick("cf_iron",kit.p(u,14.62,.0),kit.p(u,14.62,-.62),.03)
		stick("cf_iron",kit.p(u,14.36,.0),kit.p(u,14.60,-.40),.02)
	stick("of_alu",kit.p(2.12,14.65,-.52),kit.p(4.90,14.65,-.52),.035)
	var at_ := 2.42
	for c: Array in [["mn_coat",.72,.86],["bw_wash1",.44,.44],["mn_coat",.72,.86]]:
		life.cloth(c[0],kit.p(at_,14.63,-.52),kit.right,Vector3.DOWN,Vector2(c[1],c[2]))
		at_ += c[1]+.07
	kit.pipe("mw_pipe",LONG_-.12,-.075,LOW_,ROOF-.1,.035)
	kit.pipe("mw_pipe",4.45,-.06,12.7,BASE,.03)

# --- 모퉁이: 비스듬한 문, 두 단, 위층 밑의 둥근 등 ---------------------------------------------
func corner() -> void:
	face_("N")
	var a := WIDE_-CUT
	poly("ot_granite",[Vector2(a,0.),Vector2(WIDE_,0.),Vector2(WIDE_,CUT)],PORCH)
	kit.box("ot_granite",a,WIDE_,13.,PORCH-.001,.0,.04)
	kit.box("mw_cope",a,WIDE_,PORCH-.05,PORCH+.006,-.015,.05)
	kit.box("ot_granite",a+.05,WIDE_-.02,14.,14.71,-.36,.0)
	kit.box("mw_cope",a+.04,WIDE_-.01,14.665,14.716,-.375,-.30)
	poly("of_plank",[Vector2(a,0.),Vector2(WIDE_,0.),Vector2(WIDE_,CUT)],TOP1-.005,true)
	kit.box("mn_trim",a-.06,WIDE_+.03,TOP1-.12,BELT,-.03,.10)      # 나온 위층을 받치는 들보
	stick("cf_iron",kit.p(5.42,17.52,.0),kit.p(5.42,17.52,-.50),.026)      # 문 옆에 내민 둥근 등. 이름을 가리지 않는다
	stick("cf_iron",kit.p(5.42,17.26,.0),kit.p(5.42,17.50,-.32),.018)
	kit.turn("cf_brass",kit.p(5.42,17.40,-.48),[[.09,.02],[.05,.08],[.0,.09]],10)
	town.loose("mn_globe",kit.p(5.42,16.95,-.48))
	town.lamp(kit.p(5.75,17.05,-.62),"ffe0b0",1.0,3.8)
	face_("W")
	kit.box("ot_granite",.0,CUT,12.4,PORCH-.001,.0,.04)
	kit.box("mw_cope",-.01,CUT,PORCH-.05,PORCH+.006,-.015,.05)
	kit.box("mn_trim",-.03,CUT+.06,TOP1-.12,BELT,-.03,.10)
	for u: float in [.10,.86,1.58]:      # 골목 쪽 난간
		stick("mw_pipe",kit.p(u,PORCH-.02,.09),kit.p(u,PORCH+.86,.09),.045)
	for y: float in [.46,.86]: stick("mw_pipe",kit.p(.08,PORCH+y,.09),kit.p(1.60,PORCH+y,.09),.042)
	face_("C")
	var w := CUT*sqrt(2.)
	kit.punched("mn_clap",0.,w,PORCH-.05,TOP1,.0,[DOOR],TOP1)
	for u: float in [.05,w-.05]: kit.box("mn_trim",u-.05,u+.05,PORCH,TOP1,-.03,.03)
	for s: float in [1.,-1.]: kit.flank("mn_trim",DOOR.position.x if s>0. else DOOR.end.x,DO,DOOR.end.y,.0,.14,s)
	kit.flat("mn_trim",DOOR.position.x,DOOR.end.x,.0,.14,DOOR.end.y,true)
	for u: float in [DOOR.position.x-.09,DOOR.end.x]: kit.box("mn_trim",u,u+.09,DO,DOOR.end.y+.02,-.045,.01)
	kit.box("mn_trim",DOOR.position.x-.12,DOOR.end.x+.12,DOOR.end.y,DOOR.end.y+.10,-.055,.01)
	kit.box("mw_cope",DOOR.position.x-.02,DOOR.end.x+.02,PORCH-.02,DO+.004,-.05,.16)
	kit.box("mn_green",DOOR.position.x,DOOR.end.x,DO+2.03,DO+2.09,.04,.12)
	board("mn_transom",Rect2(DOOR.position.x+.015,DO+2.09,1.47,.33),.07)
	leaf(kit.p(DOOR.position.x+.01,DO+.01,.085),kit.right,"mn_door0",false)
	var t := deg_to_rad(82.)
	leaf(kit.p(DOOR.end.x-.01,DO+.01,.085),-kit.right*cos(t)+kit.deep*sin(t),"mn_door1",true)
	kit.box("cf_red",w-.34,w-.12,15.85,16.10,-.12,.0)      # 우편함
	kit.box("cf_iron",w-.31,w-.15,16.03,16.045,-.124,-.12)

func tall_(h: Rect2,n: int) -> void:
	for s: float in [1.,-1.]: kit.flank("mn_trim",h.position.x if s>0. else h.end.x,h.position.y,h.end.y,.0,.16,s)
	kit.flat("mn_trim",h.position.x,h.end.x,.0,.16,h.end.y,true)
	kit.flat("mn_trim",h.position.x,h.end.x,.0,.16,h.position.y)
	for u: float in [h.position.x-.09,h.end.x]: kit.box("mn_trim",u,u+.09,h.position.y,h.end.y,-.035,.01)
	kit.box("mn_trim",h.position.x-.12,h.end.x+.12,h.end.y,h.end.y+.11,-.045,.01)
	kit.box("mn_trim",h.position.x-.15,h.end.x+.15,h.end.y+.11,h.end.y+.145,-.085,.01)
	kit.box("mn_trim",h.position.x-.13,h.end.x+.13,h.position.y-.055,h.position.y,-.10,.12)
	var half := h.size.y*.5
	kit.casing("mn_trim",Rect2(h.position.x,h.position.y+half-.02,h.size.x,half+.02),.05,Vector2i(n,1),.045,.035,.022)
	kit.casing("mn_trim",Rect2(h.position.x,h.position.y,h.size.x,half+.02),.09,Vector2i(n,1),.045,.035,.022)

func leaf(o: Vector3,way: Vector3,title: String,far: bool) -> void:
	const W := .735
	const H := 2.02
	var n := way.cross(Vector3.UP).normalized()*.018
	var up := Vector3.UP*H
	for s: float in [1.,-1.]:
		var from_: Vector3 = o+n*s*(1. if far else -1.)
		# 앞에서 볼 때 손잡이가 경첩의 반대쪽에 오도록
		var l: Vector3 = from_+way*W if (s>0.)==far else from_
		var r: Vector3 = from_ if (s>0.)==far else from_+way*W
		var t := [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]
		if ((s>0.)==far)!=far: t = [t[1],t[0],t[3],t[2]]      # 뒤에서 보면 글자도 뒤집혀 비친다
		var e: Vector2 = town.extent(title)
		var v := [l+up,r+up,r,l]
		if (v[1]-v[0]).cross(Vector3.UP).dot(n*s*(1. if far else -1.))<0.:
			v = [v[1],v[0],v[3],v[2]]
			t = [t[1],t[0],t[3],t[2]]
		kit.quad(title,v,t.map(func(q: Vector2) -> Vector2: return q*e))
	kit.beam("mn_green",o+way*W,o+way*W+up,.04,.04)
	kit.beam("mn_green",o,o+up,.04,.04)

# --- 뒤와 위층 -------------------------------------------------------------------
func back_() -> void:
	face_("S")
	var holes := [Rect2(1.2,18.5,1.05,1.1),Rect2(4.6,18.5,1.05,1.1)]
	kit.punched("mn_rest",0.,WIDE_,10.6,BASE,.0,[],BASE)
	kit.punched("mn_clap",0.,WIDE_,BASE,ROOF,.0,holes,ROOF)
	for i in 2:
		tall_(holes[i],2)
		board("mn_night",holes[i],.15)
	for u: float in [0.,WIDE_]: kit.box("mn_trim",u-.06,u+.06,BASE,ROOF,-.03,.06)
	belt(0.,WIDE_)

func upper() -> void:
	for k: Array in [["N",WIDE_,[Rect2(1.05,18.52,1.0,1.12),Rect2(4.95,18.52,1.0,1.12)],1],["W",LONG_,[Rect2(1.15,18.52,1.0,1.12),Rect2(4.55,18.52,1.0,1.12)],0]]:
		face_(k[0])
		var holes: Array = k[2]
		kit.punched("mn_clap",0.,k[1],BELT,ROOF,.0,holes,ROOF)
		for u: float in [0.,k[1]]: kit.box("mn_trim",u-.06,u+.06,BELT,ROOF,-.03,.06)
		for i in 2:
			var h: Rect2 = holes[i]
			tall_(h,2)
			board("bw_kitchen" if i==k[3] else "mn_night",h,.15)
			if i==k[3]:
				kit.box("mn_green",h.position.x-.02,h.end.x+.02,h.position.y-.25,h.position.y-.07,-.27,-.05)      # 화분 놓는 창턱
				for u: float in [h.position.x+.12,h.end.x-.12]: stick("cf_iron",kit.p(u,h.position.y-.42,.0),kit.p(u,h.position.y-.25,-.24),.022)
				for n in 4: leaves(kit.p(h.position.x+.14+n*.22,h.position.y-.09,-.16),.10,n+i,.85,9)
				town.lamp(kit.p(h.get_center().x,19.1,-.5),"ffbc68",.45,1.7)
	face_("N")
	kit.flank("mn_clap",0.,BASE,ROOF,.0,LONG_,-1.)
	hip(-.36,WIDE_+.36,-.42,LONG_+.36,ROOF+.02,21.75)

# 네모지붕. 앞뒤로 긴지 옆으로 긴지는 마루가 정한다
func hip(a: float,b: float,f: float,k: float,y: float,peak: float) -> void:
	var half := minf(b-a,k-f)*.5
	var e := [kit.p(a,y,f),kit.p(b,y,f),kit.p(b,y,k),kit.p(a,y,k)]
	var r := [kit.p(a+half,peak,f+half),kit.p(b-half,peak,k-half)]      # 마루는 u 를 따른다
	var long := Vector2(half,peak-y).length()
	var w := b-a
	kit.quad(roof_,[r[0],r[1],e[1],e[0]],[Vector2(half,0),Vector2(maxf(w-half,half+.01),0),Vector2(w,long),Vector2(0,long)])
	kit.quad(roof_,[r[1],r[0],e[3],e[2]],[Vector2(half,0),Vector2(maxf(w-half,half+.01),0),Vector2(w,long),Vector2(0,long)])
	kit._tri(roof_,[r[0],e[0],e[3]],[Vector2(half,0),Vector2(half*2.,long),Vector2(0,long)],(-kit.right*(peak-y)+Vector3.UP*half).normalized())
	kit._tri(roof_,[r[1],e[2],e[1]],[Vector2(half,0),Vector2(half*2.,long),Vector2(0,long)],(kit.right*(peak-y)+Vector3.UP*half).normalized())
	kit.flat("of_plank",a,b,f,k,y-.03,true)
	for i in 4:
		kit.beam("mn_trim",e[i]+Vector3.DOWN*.07,e[(i+1)%4]+Vector3.DOWN*.07,.13,.035)
		kit.beam("hu_post",r[0 if i in [0,3] else 1]+Vector3.UP*.03,e[i]+Vector3.UP*.03,.17,.11)
	kit.beam("ot_tin",kit.p(a,y-.05,f-.06),kit.p(b,y-.08,f-.06),.10,.10)
	kit.beam("ot_tin",kit.p(b+.06,y-.05,f),kit.p(b+.06,y-.08,k),.10,.10)
	kit.beam("hu_post",r[0]+Vector3.UP*.05,r[1]+Vector3.UP*.05+kit.right*.02,.22,.16)
	for q: Vector3 in r: kit.turn("hu_post",q,[[.30,.0],[.22,.08],[.0,.13]],8)

# --- 동쪽의 살림채: 흰 회벽 한 층과 그 밑의 돌벽, 연장 넣는 널문 ----------------------------------
func wing() -> void:
	const L := 5.57
	const D := 5.75
	const EAVE_ := 17.38
	face_("V")
	var win := Rect2(1.55,15.72,1.75,1.15)
	var gate := Rect2(.62,12.86,1.62,1.92)
	kit.punched("ot_granite",0.,L,11.,14.98,.0,[gate],14.98)
	kit.box("mw_cope",-.04,L,14.98,15.06,-.05,.03)
	kit.punched("mn_rest",0.,L,15.06,EAVE_,.0,[win],EAVE_)
	for u: float in [.06,3.9,L-.06]: kit.box("cf_beam",u-.06,u+.06,15.06,EAVE_,-.03,.05)
	kit.box("cf_beam",0.,L,17.16,17.28,-.035,.05)
	for s: float in [1.,-1.]: kit.flank("cf_beam",win.position.x if s>0. else win.end.x,win.position.y,win.end.y,.0,.14,s)
	kit.casing("cf_beam",win,.03,Vector2i(4,2),.06,.10)
	board("of_lace",win,.12)
	kit.box("cf_beam",win.position.x-.1,win.end.x+.1,win.position.y-.06,win.position.y,-.09,.03)
	town.lamp(kit.p(2.4,16.2,-.5),"ffca86",.4,1.8)
	for i in 2:      # 널문 두 짝
		var o := gate.position.x+i*.81
		kit.box("of_plank",o+.01,o+.80,gate.position.y,gate.end.y,.05,.09)
		for y: float in [.20,.95,1.70]: kit.box("cf_beam",o+.04,o+.77,gate.position.y+y,gate.position.y+y+.09,.02,.05)
	kit.box("cf_iron",gate.get_center().x-.10,gate.get_center().x+.10,gate.position.y+.98,gate.position.y+1.02,-.0,.02)
	kit.box("cf_beam",gate.position.x-.1,gate.end.x+.1,gate.end.y,gate.end.y+.14,-.05,.06)
	kit.box("hu_conc",gate.position.x-.1,gate.end.x+.1,12.2,gate.position.y,-.36,.06)
	life.bike("bike_b",kit.p(3.65,fall(-1.92)+.02,-.42),PI-facing+PI*.02)      # 왕진 가는 자전거
	face_("E")
	kit.punched("mn_rest",0.,D,15.06,EAVE_,.0,[],EAVE_)
	kit.punched("ot_granite",0.,D,9.4,15.06,.0,[],15.06)
	for u: float in [.06,2.9,D-.06]: kit.box("cf_beam",u-.06,u+.06,15.06,EAVE_,-.03,.05)
	board("sl_pair",Rect2(3.6,15.75,1.2,1.0),-.03)
	face_("V")
	kit.box("mn_rest",0.,L,9.4,EAVE_,D-.04,D)
	gable("mw_tileb",0.,L,D,EAVE_,18.75,.42,"mn_rest",.36)
	kit.pipe("mw_pipe",.12,-.075,12.5,EAVE_-.1,.035)

# --- 대기실 -----------------------------------------------------------------------
# 벽의 안쪽 면. 바깥을 볼 때와 u 가 거꾸로라 구멍도 뒤집는다
func inside_(k: String,a: float,b: float,holes: Array) -> void:
	face_(k)
	kit.stand(kit.p(0.,0.,.14),atan2(kit.right.z,-kit.right.x))
	var turned_ := holes.map(func(h: Rect2) -> Rect2: return Rect2(-h.end.x,h.position.y,h.size.x,h.size.y))
	kit.punched("mn_wain",-b,-a,DO,FL+1.05,.0,turned_,FL+1.05)
	kit.punched("ba_plaster",-b,-a,FL+1.05,TOP1,.0,turned_,TOP1)

func waiting() -> void:
	inside_("N",PART,WIDE_-CUT+.06,[WAIT])
	inside_("W",CUT-.06,MID,[SIDE])
	inside_("C",0.,CUT*sqrt(2.),[DOOR])
	face_("N")
	const B := WIDE_-.14
	var a := WIDE_-CUT
	var s := STEP_IN*sqrt(2.)      # 턱은 문과 나란하다
	kit.flank("mn_wain",PART,FL,FL+1.05,.1,MID,1.)
	kit.flank("ba_plaster",PART,FL+1.05,TOP1,.1,MID,1.)
	poly("ba_floor",[Vector2(a-s,0.),Vector2(a,0.),Vector2(WIDE_,CUT),Vector2(WIDE_,CUT+s)],DO)
	poly("mn_floor",[Vector2(PART,0.),Vector2(a-s,0.),Vector2(WIDE_,CUT+s),Vector2(WIDE_,MID),Vector2(PART,MID)],FL)
	kit.beam("cf_beam",kit.p(a-s,(DO+FL)*.5+.002,.0),kit.p(WIDE_,(DO+FL)*.5+.002,CUT+s),FL-DO+.01,.10)
	poly("bk_ceil",[Vector2(PART,.05),Vector2(a,.05),Vector2(WIDE_-.05,CUT),Vector2(WIDE_-.05,MID),Vector2(PART,MID)],TOP1-.01,true)
	for u: float in [3.6,5.2]: kit.box("mn_trim",u,u+.10,TOP1-.10,TOP1-.01,.1,MID)
	# 뒷벽: 약 내주는 창과 진찰실 문
	kit.punched("mn_wain",PART,B,FL,FL+1.05,MID,[HATCH,EXAM],FL+1.05)
	kit.punched("ba_plaster",PART,B,FL+1.05,TOP1,MID,[HATCH,EXAM],TOP1)
	for h: Rect2 in [HATCH,EXAM]: kit.casing("mn_green",h,MID,Vector2i.ONE,.06,.14)
	kit.box("of_step",HATCH.position.x-.08,HATCH.end.x+.08,HATCH.position.y-.04,HATCH.position.y+.01,MID-.30,MID+.24)
	for u: float in [HATCH.position.x+.08,HATCH.end.x-.12]: stick("cf_beam",kit.p(u,HATCH.position.y-.30,MID-.01),kit.p(u,HATCH.position.y-.05,MID-.26),.035)
	board("mn_sign0",Rect2(HATCH.position.x+.08,HATCH.end.y+.05,.94,.22),MID-.02)
	board("mn_sign1",Rect2(EXAM.get_center().x-.34,EXAM.end.y+.05,.68,.185),MID-.02)
	kit.casing("mn_green",Rect2(HATCH.end.x-.56,HATCH.position.y+.02,.52,HATCH.size.y-.07),MID+.03,Vector2i.ONE,.03,.02)      # 반쯤 밀어 둔 유리창
	board("mn_bags",Rect2(HATCH.position.x+.06,HATCH.position.y+.01,.40,.245),MID+.13)
	kit.turn("ot_pot_glaze",kit.p(HATCH.position.x+.62,HATCH.position.y+.01,MID-.16),[[.02,.0],[.03,.08],[.0,.06]],10)
	kit.turn("cf_brass",kit.p(HATCH.position.x+.82,HATCH.position.y+.01,MID-.18),[[.07,.0],[.06,.02],[.035,.045],[.0,.05]],10)
	board("mn_clock",Rect2(4.28,16.72,.33,.53),MID-.05)
	board("mn_thermo",Rect2(4.40,16.30,.095,.31),MID-.02)
	board("mn_sign2",Rect2(6.66,16.30,.24,.64),MID-.02)
	# 동쪽 벽의 긴 의자. 기다리는 할머니와 손주, 두부 가게의 냄비, 그 옆의 그림책 꽂이
	kit.box("mn_seat",PART+.03,PART+.46,FL+.36,FL+.44,.55,2.86)
	kit.beam("mn_seat",kit.p(PART+.05,FL+.62,.55),kit.p(PART+.05,FL+.62,2.86),.34,.05)
	for d: float in [.66,1.70,2.74]:
		for u: float in [PART+.08,PART+.42]: kit.box("cf_beam",u-.025,u+.025,FL,FL+.36,d-.025,d+.025)
	var west_ := atan2(NR.x,NR.z)
	stay_("mn_gran_wait",kit.p(PART+.25,FL,1.72),west_)
	stay_("mn_kid_book",kit.p(PART+.25,FL,2.42),west_)
	kit.turn("of_alu",kit.p(PART+.25,FL+.44,1.08),[[.155,.0],[.15,.02],[.125,.095],[.115,.10],[.0,.085]],12)
	kit.turn("cf_beam",kit.p(PART+.25,FL+.59,1.08),[[.03,.0],[.028,.018],[.0,.015]],6)
	side("ba_bill1",PART+.02,1.,1.18,16.45,.8)
	side("mn_poster",PART+.02,1.,2.25,16.45)
	kit.box("cf_beam",PART,PART+.12,FL+.12,FL+.12+.94,2.98,4.04)
	side("mn_books",PART+.125,1.,3.51,FL+.12)
	# 서쪽 창 밑: 슬리퍼장과 금붕어 어항
	var z: Vector2 = town.extent("mn_shoes")
	kit.box("cf_beam",B-.30,B,DO,DO+z.y*.95,2.42,2.42+z.x)
	side("mn_shoes",B-.305,-1.,2.42+z.x*.5,DO,.95)
	kit.box("of_plank",B-.34,B,DO+z.y*.95,DO+z.y*.95+.03,2.38,2.46+z.x)
	side("mn_tank",B-.27,-1.,2.86,DO+z.y*.95+.03,.72)
	kit.box("sl_grey",B-.26,B-.05,DO+z.y*.95+.03,DO+z.y*.95+.33,2.60,3.12)
	town.lamp(kit.p(B-.55,DO+z.y+.2,2.86),"a8dce8",.3,1.2)
	# 앞창 턱의 레몬 두 알. 올라가는 샛길에서 딴 것이다
	for k: Array in [[3.42,.0],[3.55,.4]]:
		var o: Vector3 = kit.p(k[0],WAIT.position.y+.045,.075)
		kit.turn("rl_yellow",o,[[.046,.0],[.036,.028],[.0,.043],[-.032,.030],[-.044,.0]],8)
	town.loose("rm_umbrellas",kit.p(5.02,DO,.34))
	fittings()
	for k: Array in [[5.15,1.70,"cf_red"],[5.72,2.22,"pz_green"]]:      # 벗어 둔 신
		for e: float in [0.,.11]: kit.box(k[2],k[0]+e,k[0]+e+.085,DO,DO+.05,k[1]-.12,k[1]+.12)
	pendant(4.55,17.02,2.2,TOP1,"ffc27a",1.5,5.)
	town.lamp(kit.p(4.3,16.5,1.9),"ffdcae",.5,2.6)      # 앉은 이들의 얼굴
	town.lamp(kit.p(5.3,16.5,3.5),"ffe6c4",.35,1.5)

# 쓰는 자리마다 모아 둔 것들. 문에서 접수 창까지는 비운다
func fittings() -> void:
	var way: Vector3 = (kit.right+kit.deep).normalized()      # 마루 턱의 방향
	var into: Vector3 = (kit.deep-kit.right).normalized()
	for i in 4:      # 턱에 가지런한 손님 슬리퍼
		var o: Vector3 = kit.p(4.16+i*.30,FL,.43+i*.30)+into*.10
		for e: float in [-.055,.055]:
			kit.beam("pz_green",o+way*e+Vector3.UP*.012,o+way*e+into*.25+Vector3.UP*.012,.024,.088)
			kit.beam("mn_green",o+way*e+into*.02+Vector3.UP*.042,o+way*e+into*.13+Vector3.UP*.042,.04,.092)
	# 의자 끝의 낮은 탁자와 잡지
	kit.box("of_plank",PART+.62,PART+1.02,FL+.33,FL+.36,.42,1.12)
	for u: float in [PART+.66,PART+.98]:
		for d: float in [.46,1.08]: kit.box("cf_beam",u-.018,u+.018,FL,FL+.33,d-.018,d+.018)
	for k: Array in [["mn_mag0",.98,.62,.361],["mn_mag1",.95,.98,.361],["mn_mag1",1.0,.60,.352]]:
		town.face(k[0],kit.p(PART+k[1],FL+k[3]+.004,k[2]-.12),kit.deep,-kit.right,town.extent(k[0])*.72,Vector2.ZERO,null,Vector2i.ONE,true)
	# 창 옆에서 도는 선풍기
	var f: Vector3 = kit.p(2.86,FL,.36)
	kit.turn("cf_white",f,[[.0,.06],[.10,.055],[.17,.03],[.18,.0]],14)
	stick("of_alu",f+Vector3.UP*.04,f+Vector3.UP*.98,.03)
	kit.turn("cf_white",f+Vector3.UP*.97,[[.0,.10],[.05,.09],[.06,.02],[.04,-.03]],10)
	var z: Vector2 = town.extent("ba_fan")*.95
	var look: Vector3 = (kit.right*.55+kit.deep).normalized()
	var across: Vector3 = Vector3.UP.cross(look).normalized()
	stick("cf_white",f+Vector3.UP*1.02-look*.07,f+Vector3.UP*1.02+look*.07,.09)
	for s: float in [1.,-1.]: town.face("ba_fan",f+Vector3.UP*(1.02+z.y*.5)+look*.085*s-across*z.x*.5*s,across*s,Vector3.DOWN,z,Vector2.ZERO,null,Vector2i.ONE,true)
	# 큰 잎 화분: 접수 창과 슬리퍼장 사이의 구석
	var g: Vector3 = kit.p(6.72,FL,3.74)
	kit.turn("ot_pot_glaze",g,[[.19,.34],[.21,.34],[.21,.30],[.17,.28],[.13,.0]],12)
	kit.turn("ot_soil",g,[[.0,.33],[.185,.32]],12)
	for i in 11:
		var a := i*2.4
		var out := Vector3(cos(a),0.,sin(a))
		if out.dot(kit.deep)>.35 or out.dot(kit.right)>.45: out = (out-kit.deep*.7-kit.right*.5).normalized()
		var high := .42+.075*i
		var lean := .40-.022*i
		var p0 := g+Vector3.UP*.32
		var p1 := p0+Vector3.UP*high*.8+out*lean*.35
		stick("mn_green",p0,p1,.014)
		var e: Vector2 = town.extent("mn_leaf")
		var r := out.cross(Vector3.UP).normalized()*(.095+.004*(11-i))
		var p2 := p1+out*lean*.55+Vector3.UP*.16
		var p3 := p1+out*lean*1.05+Vector3.UP*.05
		for s: float in [1.,-1.]:
			var rr := r*s
			kit.quad("mn_leaf",[p1-rr,p1+rr,p2+rr,p2-rr],[Vector2(0,0),Vector2(e.x,0),Vector2(e.x,e.y*.5),Vector2(0,e.y*.5)])
			kit.quad("mn_leaf",[p2-rr,p2+rr,p3+rr,p3-rr],[Vector2(0,e.y*.5),Vector2(e.x,e.y*.5),Vector2(e.x,e.y),Vector2(0,e.y)])
	# 키 재는 자와 체중계: 접수 창 옆 벽
	board("mn_rule",Rect2(6.12,FL+.10,.19,1.84),MID-.03)
	kit.box("cf_beam",6.10,6.33,FL+1.18,FL+1.21,MID-.24,MID-.02)
	kit.box("cf_white",6.02,6.40,FL,FL+.075,MID-.46,MID-.10)
	kit.box("cf_iron",6.06,6.36,FL+.075,FL+.08,MID-.42,MID-.24)
	kit.box("cf_white",6.10,6.32,FL+.075,FL+.12,MID-.21,MID-.12)
	# 벽 위: 액자걸이 띠와 붙인 것들
	kit.box("mn_trim",PART+.02,WIDE_-.14,17.36,17.40,MID-.03,MID)
	kit.box("mn_trim",PART,PART+.03,17.36,17.40,.14,MID)
	side("mn_week",WIDE_-.16,-1.,3.80,16.42,.95)
	board_in("mn_shot",4.98,16.12,1.)
	for i in 4: side("mn_kid%d"%i,PART+.02,1.,[3.22,3.66,3.30,3.74][i],[16.84,16.80,16.46,16.42][i])
	side("mn_kid1",PART+.02,1.,.62,16.92)

# 앞벽의 안쪽에 붙인 종이. 안에서 읽힌다
func board_in(title: String,u: float,y: float,big: float) -> void:
	var z: Vector2 = town.extent(title)*big
	town.face(title,kit.p(u+z.x*.5,y+z.y,.15),-kit.right,Vector3.DOWN,z,Vector2.ZERO,null,Vector2i.ONE,true)

# --- 약 짓는 데: 간호사가 약봉지를 내주며 이른다 ----------------------------------------------
func walls_in(a: float,b: float,d0: float,d1: float) -> void:
	for k: Array in [[a,1.],[b,-1.]]:
		kit.flank("mn_wain",k[0],FL,FL+1.05,d0,d1,k[1])
		kit.flank("ba_plaster",k[0],FL+1.05,TOP1,d0,d1,k[1])

func room_(a: float,b: float,d1: float) -> void:
	walls_in(a,b,MID+.02,d1)
	kit.flat("mn_lino",a,b,MID+.02,d1,FL)
	kit.flat("bk_ceil",a,b,MID+.02,d1,TOP1,true)
	kit.slab("ba_plaster",[Vector2(a,TOP1),Vector2(b,TOP1),Vector2(b,FL),Vector2(a,FL)],d1,TOP1)

func hatch_() -> void:
	face_("N")
	room_(4.45,WIDE_-.14,5.72)
	board("mn_meds",Rect2(4.6,FL+.62,1.74,1.43),5.68)
	stay_("mn_nurse_bag",kit.p(HATCH.position.x+.50,FL,MID+.52),facing)
	town.lamp(kit.p(5.3,17.25,4.85),"fff0d8",1.0,2.4)
	kit.box("cf_bulb",4.95,5.75,TOP1-.05,TOP1-.02,4.8,4.84)

# --- 진찰실: 반쯤 친 흰 커튼에 의사의 그림자 ----------------------------------------------------
func exam() -> void:
	room_(1.2,4.41,6.7)
	stick("cf_brass",kit.p(EXAM.position.x,EXAM.end.y-.08,MID+.10),kit.p(EXAM.end.x,EXAM.end.y-.08,MID+.10),.02)
	board("mn_curtain0",Rect2(EXAM.position.x+.06,FL+.03,.72,EXAM.size.y-.13),MID+.11)
	kit.box("cf_white",2.9,3.5,FL,FL+1.05,6.36,6.68)
	board("mn_case",Rect2(3.42,FL,.92,1.52),6.30)
	kit.flank("cf_white",3.42,FL,FL+1.52,6.30,6.68,-1.)
	board("mn_eyes",Rect2(2.95,16.35,.32,.576),6.68)
	kit.box("cf_white",1.25,1.9,FL+.46,FL+.56,4.7,6.5)      # 진찰대
	kit.box("cf_iron",1.27,1.88,FL+.40,FL+.46,4.7,6.5)
	kit.turn("cf_iron",kit.p(3.75,FL,5.15),[[.47,.0],[.47,.17],[.42,.17],[.40,.03],[.05,.03],[.03,.16],[.0,.16]],12)      # 도는 의자
	town.lamp(kit.p(3.2,17.2,5.2),"fff2dc",1.1,2.8)
