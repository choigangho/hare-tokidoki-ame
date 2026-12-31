extends "res://pixel/QuietClinic.gd"
# 계단 골목의 나무 격자문 집(QuietLife.gd 가 부른다). 부모와 아이가 산다. 두부 가게에 냄비를 들고 온 아이네다. 저녁을 짓는 중. 옛 B2394 자리.
# 골목에서 대문, 좁은 마당, 집의 차례로 든다. 마당까지 들어갈 수 있고 방 안은 창으로만 보인다.
# 물건은 쓰는 자리에만: 대문 옆(우유 상자, 문패), 부엌 앞(물통, 자전거), 마당 끝(나팔꽃, 빨래). 대문에서 현관까지는 비운다.
# 골목의 윗부분(의원 밑에서 이 집 끝까지)의 계단과 물길도 여기서 깐다.
# L 골목에서 본 담(u 는 남쪽, d 는 안쪽), H 집의 앞벽, U 위층의 앞벽, T 남쪽 벽, K 북쪽 벽.
const O_ := Vector3(-56.15,0.,-58.15)
const SOUTH_ := Vector3(.18561,0.,.98262)
const EAST_ := Vector3(.98262,0.,-.18561)
const LOT := 6.9           # 담의 길이
const YARD_ := 10.50
const FLR := 10.94
const BACK2 := 2.5         # 앞벽까지
const SET := .6            # 위층이 물러난 만큼
const EAVE1 := 13.45
const EAVE2 := 15.78
const GATE_ := Vector2(2.25,4.25)
const OPEN_ := Vector2(3.30,4.16)      # 열어 둔 쪽
const WAY_W := -58.5       # 골목의 서쪽 끝
const KIT := Rect2(.55,11.80,1.5,.97)
const ENT := Rect2(2.75,FLR,1.5,1.98)
const LIV := Rect2(4.80,11.30,1.62,1.62)
# 골목 바닥: [z, 높이, 다음까지의 단 수(0 이면 비탈)]
const WAY_ := [[-60.76,11.76,0],[-59.0,11.62,6],[-57.08,10.62,0],[-53.6,10.40,5],[-51.9,9.56,0],[-50.2,9.50,13],[-46.2,7.27,0],[-44.6,7.24,20],[-38.9,3.70,0],[-34.4,3.62,5],[-33.2,2.82,0]]

static func path_y(z: float) -> float:
	for i in range(WAY_.size()-2,-1,-1):
		var a: Array = WAY_[i]
		var b: Array = WAY_[i+1]
		if z<a[0] and i>0: continue
		var t := clampf((z-a[0])/(b[0]-a[0]),0.,1.)
		return lerpf(a[1],b[1],minf(floorf(t*a[2])+1.,a[2])/a[2] if a[2] else t)
	return 0.
const TURN := -50.2       # 여기서부터 큰길까지는 좁은 돌계단
static func mid_(z: float) -> float: return -58.03-.14*(z-TURN)
static func rim_(z: float) -> float: return O_.x+.1889*(z-O_.z)-.42 if z<TURN else mid_(z)+.82      # 골목의 동쪽 끝. 그 너머는 물길
static func lee_(z: float) -> float: return lerpf(WAY_W,mid_(TURN)-.78,clampf((z+51.9)/1.7,0.,1.)) if z<TURN else mid_(z)-.78      # 서쪽 끝
static func local(x: float,z: float) -> Vector2: return Vector2(Vector3(x-O_.x,0.,z-O_.z).dot(SOUTH_),Vector3(x-O_.x,0.,z-O_.z).dot(EAST_))

func go(o: Vector3,right: Vector3) -> void: kit.stand(o,atan2(-right.z,right.x))
func from_(u: float,d: float) -> Vector3: return O_+SOUTH_*u+EAST_*d
func view(k: String) -> void:
	match k:
		"L": go(O_,SOUTH_)
		"H": go(from_(0.,BACK2),SOUTH_)
		"U": go(from_(0.,BACK2+SET),SOUTH_)
		"T": go(from_(LOT-.1,BACK2),EAST_)
		"K": go(from_(.1,BACK2+7.7),-EAST_)
		"I": go(from_(LOT,.12),-SOUTH_)      # 담의 안쪽

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 2394
	start(life.village,O_,0.)
	path()
	brink()
	fence_()
	gate()
	yard_()
	lower()
	sides()
	second()
	doings()

# --- 골목의 바닥과 물길 -------------------------------------------------------------
func path() -> void:
	for i in WAY_.size()-1:
		var a: Array = WAY_[i]
		var b: Array = WAY_[i+1]
		var n: int = a[2] if a[2] else maxi(1,roundi((b[0]-a[0])/.6))
		for j in n:
			var z0 := lerpf(a[0],b[0],float(j)/n)
			var z1 := lerpf(a[0],b[0],float(j+1)/n)
			var y0: float = lerpf(a[1],b[1],float(j+1)/n) if a[2] else lerpf(a[1],b[1],float(j)/n)
			var y1: float = lerpf(a[1],b[1],float(j+1)/n)
			tread_(z0,z1,y0,y1,a[2]>0,maxf(0.,(a[1]-b[1])/n) if a[2] else 0.,j)

# 넓은 데가 끝나는 턱과 좁은 계단의 난간
func brink() -> void:
	var a := mid_(TURN)+1.08
	var b := rim_(TURN-.01)+.42
	go(Vector3(a,0.,TURN),Vector3.RIGHT)
	kit.punched("ot_granite",0.,b-a+.5,6.8,9.42,.0,[],9.42)
	kit.box("mw_cope",-.02,b-a+.5,9.42,9.56,-.04,.22)
	pipes([Vector3(a+.05,9.55,TURN-.12),Vector3((a+b)*.5,9.55,TURN-.12),Vector3(b+.1,9.55,TURN-.12)],.86)
	for k: Array in [[-50.0,-46.3,3],[-46.0,-44.7,2],[-44.4,-39.0,4]]:      # 서쪽 턱 위의 손잡이
		var ps := []
		for i in int(k[2]):
			var z := lerpf(k[0],k[1],float(i)/(k[2]-1))
			ps.append(Vector3(lee_(z)-.07,path_y(z)+.20,z))
		pipes(ps,.74,false)

func pipes(ps: Array,high: float,two := true) -> void:
	for p: Vector3 in ps:
		stick("mw_pipe",p,p+Vector3.UP*high,.045)
		stick("mw_rust",p,p+Vector3.UP*.06,.056)
	for i in ps.size()-1:
		for y: float in ([1.,.5] if two else [1.]): stick("mw_pipe",ps[i]+Vector3.UP*high*y,ps[i+1]+Vector3.UP*high*y,.042)

func tread_(z0: float,z1: float,y0: float,y1: float,step: bool,rise: float,j: int) -> void:
	var low := z0>TURN-.01
	var w := lee_(z0)
	var x := lee_(z1)
	var a := rim_(z0+.0005)
	var b := mid_(z1)+.82 if low else rim_(z1-.0005)
	var P := func(x: float,y: float,z: float) -> Vector3: return Vector3(x,y,z)
	kit.quad("hu_conc",[P.call(w,y0,z0),P.call(a,y0,z0),P.call(b,y1,z1),P.call(x,y1,z1)],[Vector2(w+70.,z0+70.),Vector2(a+70.,z0+70.),Vector2(b+70.,z1+70.),Vector2(x+70.,z1+70.)])
	if step:      # 닳은 돌로 댄 코와 앞면. 앞면은 윗단의 것이라 z0 에 선다
		kit.quad("hu_conc",[P.call(w,y0+rise,z0),P.call(a,y0+rise,z0),P.call(a,y0-.02,z0),P.call(w,y0-.02,z0)],[Vector2(0,0),Vector2(a-w,0),Vector2(a-w,rise),Vector2(0,rise)])
		kit.beam("mw_cope",P.call(w,y0+rise-.045,z0-.02),P.call(a,y0+rise-.045,z0-.02),.10,.075)
	# 물길: 골목보다 한 뼘 낮은 물. 담 밑을 따라 흐른다
	var e := .26 if low else .42
	kit.quad("kg_water0",[P.call(a,y0-.20,z0),P.call(a+e,y0-.20,z0),P.call(b+e,y1-.20,z1),P.call(b,y1-.20,z1)],[Vector2(0,z0+70.),Vector2(e,z0+70.),Vector2(e,z1+70.),Vector2(0,z1+70.)])
	kit.quad("hu_conc",[P.call(a,y0,z0),P.call(b,y1,z1),P.call(b,y1-.3,z1),P.call(a,y0-.3,z0)],[Vector2(0,0),Vector2(z1-z0,0),Vector2(z1-z0,.3),Vector2(0,.3)])
	kit.beam("mw_cope",P.call(a-.05,y0-.03,z0+.004),P.call(b-.05,y1-.03,z1-.004),.085,.11)
	if step: kit.quad("hu_conc",[P.call(a,y0+rise,z0),P.call(a+e,y0+rise-.2,z0),P.call(a+e,y0-.22,z0),P.call(a,y0-.22,z0)],[Vector2(0,0),Vector2(e,0),Vector2(e,.3),Vector2(0,.3)])
	# 서쪽의 낮은 턱
	kit.beam("hu_conc",P.call(w-.07,y0-.4+.07,z0),P.call(x-.07,y1-.4+.07,z1),1.,.14)
	kit.beam("mw_cope",P.call(w-.07,y0+.19,z0+.004),P.call(x-.07,y1+.19,z1-.004),.06,.17)
	if low: kit.beam("hu_conc",P.call(a+e+.06,y0-.42,z0),P.call(b+e+.06,y1-.42,z1),1.,.12)
	if j%2: town.loose("mw_weed%d"%(dice.randi()%4),P.call(w+.03,y0,(z0+z1)*.5)).scale = Vector3.ONE*dice.randf_range(.35,.7)
	if j%2==0: town.loose("qt_fern",P.call(b+e-.06,y1-.18,(z0+z1)*.5)).scale = Vector3.ONE*dice.randf_range(.3,.5)

# --- 소용돌이 무늬의 블록담 -----------------------------------------------------------
func fence_() -> void:
	for k: Array in [[-.35,GATE_.x-.14],[GATE_.y+.14,LOT]]:
		view("L")
		var top := 12.02
		kit.punched("ot_granite",k[0],k[1],8.,10.30,.0,[],10.30)
		kit.box("mw_cope",k[0],k[1],10.27,10.34,-.03,.06)
		kit.punched("kh_block",k[0],k[1],10.32,top,.0,[],top)
		kit.box("mw_cope",k[0]-.02,k[1]+.02,top,top+.07,-.05,.17)
		var n := int((k[1]-k[0]-.2)/.40)
		for i in n: board("kh_spiral",Rect2(k[0]+(k[1]-k[0]-n*.39)*.5+i*.39,top-.42,.375,.36),-.012)
		kit.box("kh_block",k[0],k[1],9.6,top,.11,.12)
		view("I")
		kit.punched("kh_block",LOT-k[1],LOT-k[0],YARD_-.1,top,.0,[],top)
		for i in n: board("kh_spiral",Rect2(LOT-k[1]+(k[1]-k[0]-n*.39)*.5+i*.39,top-.42,.375,.36),-.012)
	# 마당 끝의 담. 아랫집 쪽은 높은 축대가 된다
	go(from_(LOT,0.),EAST_)
	kit.punched("ot_granite",0.,BACK2+7.7,6.6,10.34,.0,[],10.34)
	kit.punched("kh_block",0.,BACK2,10.32,12.02,.0,[],12.02)
	kit.box("mw_cope",-.05,BACK2,12.02,12.09,-.05,.17)
	go(from_(LOT-.12,BACK2),-EAST_)
	kit.punched("kh_block",0.,BACK2,YARD_-.1,12.02,.0,[],12.02)
	view("L")
	for i in 5: town.loose("qt_fern",kit.p(4.6+i*.45,9.62+.02*i,-.05)).scale = Vector3.ONE*dice.randf_range(.3,.55)

# --- 대문: 작은 기와지붕, 나무 격자의 미닫이 두 짝. 한 짝은 열려 있다 --------------------------------
func gate() -> void:
	view("L")
	kit.box("ot_granite",GATE_.x-.05,GATE_.y+.05,9.6,YARD_,-.46,.16)      # 물길에 걸친 돌판
	kit.box("mw_cope",GATE_.x-.05,GATE_.y+.05,YARD_-.05,YARD_+.004,-.475,-.38)
	for u: float in [GATE_.x-.07,GATE_.y+.07]:
		kit.box("cf_beam",u-.075,u+.075,YARD_-.1,12.78,-.02,.13)
		kit.box("mw_cope",u-.11,u+.11,YARD_-.2,YARD_+.12,-.055,.165)
	kit.box("cf_beam",GATE_.x-.25,GATE_.y+.25,12.60,12.76,-.01,.12)
	kit.box("cf_beam",GATE_.x,GATE_.y,12.30,12.36,.0,.11)
	for i in 26: kit.box("cf_beam",GATE_.x+.03+i*.077,GATE_.x+.045+i*.077,12.36,12.60,.04,.06)
	kit.box("of_step",GATE_.x,GATE_.y,YARD_,YARD_+.035,.0,.11)
	lattice(GATE_.x+.0,.03)
	lattice(GATE_.x+.05,.075)
	go(from_(0.,-.24),SOUTH_)
	gable("mw_tileb",GATE_.x-.12,GATE_.y+.12,.62,12.80,13.10,.30,"of_plank",.26)
	view("L")
	kit.turn("cf_brass",kit.p(3.25,12.56,-.10),[[.08,.0],[.06,.06],[.0,.07]],8)
	kit.turn("cf_bulb",kit.p(3.25,12.46,-.10),[[.10,.05],[.05,.085],[.0,.09],[-.06,.065],[-.09,.0]],10)
	town.lamp(kit.p(3.25,12.2,-.5),"ffca86",.8,2.6)
	board("kh_name",Rect2(GATE_.x-.145,11.72,.15,.35),-.026)
	kit.box("cf_red",1.66,1.92,11.30,11.60,-.13,.0)      # 편지함
	kit.box("cf_iron",1.70,1.88,11.51,11.525,-.134,-.13)
	kit.box("of_plank",4.52,4.88,10.36,10.78,-.27,-.02)      # 우유 상자
	board("kh_milk",Rect2(4.52,10.36,.36,.42),-.276)
	kit.box("cf_beam",4.50,4.90,10.78,10.81,-.29,.0)

func lattice(u: float,d: float) -> void:
	const W := 1.02
	kit.box("of_plank",u+.03,u+W-.03,YARD_+.05,YARD_+.52,d+.008,d+.024)
	for x: float in [u,u+W-.06]: kit.box("cf_beam",x,x+.06,YARD_+.035,12.31,d-.004,d+.036)
	for y: float in [.035,.50,1.10,1.75]: kit.box("cf_beam",u,u+W,YARD_+y,YARD_+y+.055,d,d+.032)
	for i in 14: kit.box("cf_beam",u+.095+i*.0625,u+.115+i*.0625,YARD_+.55,12.31,d+.006,d+.026)

# --- 마당 -----------------------------------------------------------------------
func yard_() -> void:
	view("L")
	kit.flat("mw_yard",.0,LOT,.1,BACK2+.1,YARD_-.01)
	kit.box("hu_conc",-.6,.02,9.,10.62,.0,10.2)      # 의원과의 틈
	kit.box("ot_soil",LOT,LOT+.75,7.6,9.44,-.05,4.2)
	for k: Array in [[3.55,.42,.26],[3.42,.98,.24],[3.55,1.52,.27]]:      # 징검돌
		var ring := []
		for i in 8: ring.append(kit.p(k[0]+cos(TAU*i/8.)*k[2]*(1.2+.1*sin(i*2.7)),YARD_+.018,k[1]+sin(TAU*i/8.)*k[2]*(.85+.1*cos(i*3.1))))
		for i in range(1,7): kit._tri("mw_cope",[ring[0],ring[i+1],ring[i]] if (ring[i]-ring[0]).cross(ring[i+1]-ring[0]).y>0. else [ring[0],ring[i],ring[i+1]],[Vector2(.5,.2),Vector2(.7,.1*i),Vector2(.4,.1*i+.1)],Vector3.UP)
	kit.box("ot_granite",2.72,4.28,YARD_-.05,YARD_+.22,1.98,2.5)      # 현관 앞의 디딤돌
	kit.box("mw_cope",2.70,4.30,YARD_+.20,YARD_+.235,1.95,2.5)

# --- 집의 아래층 -------------------------------------------------------------------
func lower() -> void:
	view("H")
	kit.punched("mn_rest",0.1,LOT-.1,YARD_-.2,EAVE1,.0,[KIT,ENT,LIV],EAVE1)
	for k: Array in [[.1,ENT.position.x-.08,11.62],[ENT.end.x+.08,LOT-.1,11.20]]:      # 허리 밑의 널
		kit.punched("hu_char",k[0],k[1],YARD_+.12,k[2],-.03,[],k[2])
		kit.box("cf_beam",k[0],k[1],k[2],k[2]+.06,-.06,.0)
	kit.box("ot_granite",.08,LOT-.08,YARD_-.2,YARD_+.13,-.06,.02)
	for u: float in [.16,2.62,4.38,LOT-.16]: kit.box("cf_beam",u-.06,u+.06,YARD_+.12,EAVE1,-.045,.02)
	kit.box("cf_beam",.1,LOT-.1,13.02,13.14,-.05,.02)
	sliding(ENT,"cf_beam","mn_rest")
	town.lamp(kit.p(3.5,12.4,-.5),"ffce90",.55,2.4)
	# 부엌 창: 반쯤 열려 어머니의 등이 보인다
	frame_(KIT)
	board("kh_kitchen",KIT,.17)
	kit.casing("cf_beam",Rect2(KIT.position.x+.05,KIT.position.y+.05,.72,KIT.size.y-.10),.05,Vector2i(2,3),.035,.03,.018)
	board("of_lace",Rect2(KIT.position.x+.07,KIT.position.y+.07,.68,KIT.size.y-.14),.075)
	for i in 5: kit.box("cf_beam",KIT.position.x,KIT.end.x,KIT.position.y+.08+i*.055,KIT.position.y+.095+i*.055,-.06,-.045)
	town.lamp(kit.p(1.3,12.2,-.5),"ffc470",.75,2.4)
	life.vents.append([kit.p(1.75,12.9,-.35),8,1.2,.12,.46])
	kit.box("cf_iron",2.12,2.36,12.62,12.90,-.22,.0)      # 환기통
	# 방의 창
	frame_(LIV)
	board("kh_room",LIV,.20)
	kit.casing("cf_beam",LIV,.05,Vector2i(2,1),.05,.05)
	for s in 2:      # 미닫이의 가는 살. 아래 칸은 젖빛
		var o := LIV.position.x+.05+s*.76
		board("of_lace",Rect2(o,LIV.position.y+.05,.76,.46),.08)
		for i in 4: kit.box("cf_beam",o+.12+i*.16,o+.134+i*.16,LIV.position.y+.05,LIV.end.y-.05,.055,.07)
		kit.box("cf_beam",o,o+.76,LIV.position.y+.51,LIV.position.y+.54,.05,.075)
	town.lamp(kit.p(5.6,12.2,-.55),"ffc470",.7,2.5)
	kit.pipe("mw_pipe",LOT-.18,-.10,YARD_,EAVE1+.3,.032)

func frame_(h: Rect2) -> void:
	for s: float in [1.,-1.]: kit.flank("cf_beam",h.position.x if s>0. else h.end.x,h.position.y,h.end.y,.0,.2,s)
	kit.flat("cf_beam",h.position.x,h.end.x,.0,.2,h.end.y,true)
	kit.flat("cf_beam",h.position.x,h.end.x,.0,.2,h.position.y)
	kit.casing("cf_beam",h.grow(.03),-.03,Vector2i.ONE,.06,.08)
	kit.box("cf_beam",h.position.x-.1,h.end.x+.1,h.position.y-.08,h.position.y-.02,-.12,.03)

# --- 옆과 뒤: 골목 아래와 네거리에서 보인다 -------------------------------------------------
func sides() -> void:
	const D := 7.7
	for k: String in ["T","K"]:
		view(k)
		var bath := Rect2(2.2,12.0,.9,.62)
		var back := Rect2(4.7,11.7,1.4,1.1)
		var holes: Array = [bath,back] if k=="T" else []
		kit.punched("ot_granite",0.,D,7.4,YARD_+.12,.0,[],YARD_+.12)
		kit.punched("mn_rest",0.,D,YARD_+.12,EAVE1+.1,.0,holes,EAVE1+.1)
		kit.punched("hu_char",0.,D,YARD_+.12,11.62,-.03,[],11.62)
		kit.box("cf_beam",0.,D,11.62,11.68,-.06,.0)
		for u: float in [.06,1.9,3.8,5.7,D-.06]: kit.box("cf_beam",u-.055,u+.055,YARD_+.12,EAVE1+.1,-.04,.02)
		var a: float = SET if k=="T" else 0.
		var b: float = D if k=="T" else D-SET
		var top := [Rect2(1.5,14.25,1.4,1.0),Rect2(4.9,14.25,1.4,1.0)]
		kit.punched("mn_rest",a,b,EAVE1,EAVE2,.0,top if k=="T" else [],EAVE2)
		kit.punched("hu_clap",a,b,EAVE1,14.12,-.025,[],14.12)
		kit.box("cf_beam",a,b,14.12,14.18,-.05,.0)
		for u: float in [a+.06,(a+b)*.5,b-.06]: kit.box("cf_beam",u-.055,u+.055,EAVE1,EAVE2,-.04,.02)
		if k=="T":
			for h: Rect2 in [bath,back,top[0],top[1]]: frame_(h)
			board("of_lace",bath,.12)
			board("of_drape0",back,.14)
			board("of_drape1",top[0],.14)
			board("mn_night",top[1],.14)
			for h: Rect2 in [back,top[0],top[1]]: kit.casing("cf_beam",h,.05,Vector2i(2,2),.04,.05,.02)
			for i in 6: kit.box("cf_beam",bath.position.x+.06+i*.15,bath.position.x+.075+i*.15,bath.position.y,bath.end.y,-.05,-.035)
			town.lamp(kit.p(2.65,12.2,-.5),"ffd29a",.45,1.8)
			kit.pipe("mw_pipe",D-.25,-.10,8.,EAVE2-.1,.032)
			board("mn_drip",Rect2(D-.46,9.0,.42,1.4),-.012)
	go(from_(LOT-.1,BACK2+D),-SOUTH_)      # 뒤
	kit.punched("mn_rest",0.,LOT-.2,8.,EAVE2,.0,[],EAVE2)

func second() -> void:
	view("U")
	var list := [Rect2(.75,14.28,1.75,1.05),Rect2(4.25,14.28,1.75,1.05)]
	kit.punched("mn_rest",.1,LOT-.1,EAVE1,EAVE2,.0,list,EAVE2)
	for u: float in [.16,2.75,4.0,LOT-.16]: kit.box("cf_beam",u-.055,u+.055,EAVE1,EAVE2,-.04,.02)
	kit.box("cf_beam",.1,LOT-.1,15.50,15.60,-.045,.02)
	kit.punched("hu_clap",.1,LOT-.1,EAVE1,14.14,-.025,[],14.14)
	kit.box("cf_beam",.1,LOT-.1,14.14,14.20,-.055,.0)
	for i in 2:
		var h: Rect2 = list[i]
		frame_(h)
		board("of_drape0" if i==0 else "mn_night",h,.14)
		kit.casing("cf_beam",h,.05,Vector2i(3,2),.04,.05,.02)
		for y: float in [.08,.40]: kit.box("cf_beam",h.position.x-.08,h.end.x+.08,h.position.y+y,h.position.y+y+.035,-.26,-.225)      # 창 난간
		for n in 12: kit.box("cf_beam",h.position.x-.06+n*.17,h.position.x-.042+n*.17,h.position.y-.06,h.position.y+.42,-.25,-.235)
		for u: float in [h.position.x-.08,h.end.x+.045]: kit.box("cf_beam",u,u+.035,h.position.y+.38,h.position.y+.415,-.25,.0)
		kit.box("cf_beam",h.position.x-.08,h.end.x+.08,h.position.y-.08,h.position.y-.045,-.26,.0)
	town.lamp(kit.p(1.6,14.8,-.6),"ffbc68",.45,2.)
	brow("mw_tileb",-.32,LOT+.32,13.98,1.32,.60)
	kit.beam("ot_tin",kit.p(-.32,13.33,-1.38),kit.p(LOT+.32,13.30,-1.38),.09,.09)
	hip(-.45,LOT+.45,-.55,7.65,EAVE2+.02,17.25)

# --- 사는 흔적 --------------------------------------------------------------------
func doings() -> void:
	view("L")
	# 부엌 앞: 수도와 물통, 아이 자전거, 못에 건 줄넘기
	stick("mw_pipe",kit.p(.62,YARD_,2.30),kit.p(.62,YARD_+.72,2.30),.035)
	stick("cf_brass",kit.p(.62,YARD_+.68,2.30),kit.p(.62,YARD_+.66,2.14),.034)
	kit.box("hu_conc",.36,.92,YARD_-.02,YARD_+.07,1.78,2.36)
	tub("tk_blue",kit.p(.64,YARD_+.07,2.05),.15,.24,.8)
	var b: MeshInstance3D = town.loose("bike_b",kit.p(1.25,YARD_,.36),false)
	b.rotation.y = atan2(-SOUTH_.z,SOUTH_.x)+PI
	b.scale = Vector3.ONE*.62
	var c: MeshInstance3D = town.loose("bike_b",kit.p(1.25,YARD_,.37),false)
	c.rotation.y = b.rotation.y+PI
	c.scale = Vector3(-.62,.62,.62)
	var hook: Vector3 = kit.p(2.45,12.22,BACK2-.06)
	kit.box("cf_iron",2.43,2.47,12.20,12.24,BACK2-.09,BACK2)
	for k: Array in [[.16,.62],[.10,.50]]:      # 줄넘기
		var was := hook
		for i in 13:
			var t := i/12.
			var q: Vector3 = hook+kit.right*(t-.5)*k[0]*2.*sin(PI*clampf(t,.08,.92))*1.2+Vector3.DOWN*sin(PI*t)*k[1]
			if i: stick("rl_yellow",was,q,.016)
			was = q
	for s: float in [-.035,.035]: stick("of_plank",hook+kit.right*s,hook+kit.right*s*2.2+Vector3.DOWN*.16,.026)
	# 마당 끝: 물통에 심은 나팔꽃. 처마까지 맨 줄을 타고 오른다
	for n in 2:
		var o: Vector3 = kit.p(4.95+n*1.18,YARD_,1.98)
		tub("tk_blue" if n==0 else "sl_ivory",o,.17,.27,.82)
		kit.turn("ot_soil",o,[[.25,.0],[.245,.15]],10)
		for i in 3:
			var foot: Vector3 = o+kit.right*(i-1)*.10+Vector3.UP*.22
			var top: Vector3 = kit.p(4.72+n*1.18+i*.23,13.06,1.86)
			stick("of_plank",foot,top,.009)
			for j in 15:
				var t: float = (j+dice.randf())/15.*[.96,.82,.9][i]
				var q: Vector3 = foot.lerp(top,t)+Vector3(dice.randfn(),dice.randfn(),dice.randfn())*.03
				var r: float = dice.randf_range(.055,.095)*(1.15-t*.4)
				var face: Vector3 = (-kit.deep+kit.right*dice.randfn()*.5+Vector3.UP*.35).normalized()
				var x: Vector3 = Vector3.UP.cross(face).normalized().rotated(face,dice.randfn()*.5)
				var y: Vector3 = face.cross(x)
				var title := "kh_asagao" if j%7==4 else "kh_asaleaf"
				var e: Vector2 = town.extent(title)
				for s: float in [1.,-1.]: kit.quad(title,[q-x*r*s+y*r,q+x*r*s+y*r,q+x*r*s-y*r,q-x*r*s-y*r],[Vector2(0,0),Vector2(e.x,0),e,Vector2(0,e.y)])
	# 빨래: 처마 밑에서 담까지 걸친 장대. 거의 아이 옷이다
	for u: float in [4.62,6.66]: stick("mw_pipe",kit.p(u,YARD_-.05,.62),kit.p(u,12.42,.62),.04)
	stick("vg_bamboo",kit.p(4.5,12.36,.62),kit.p(6.76,12.38,.62),.035)
	var at_ := 4.74
	for k: Array in [["kh_tee0",.44],["kh_shorts",.34],["kh_tee1",.44],["kh_socks",.26],["kh_tee2",.40]]:
		var e: Vector2 = town.extent(k[0])
		life.cloth(k[0],kit.p(at_,12.34,.62),kit.right,Vector3.DOWN,Vector2(k[1],k[1]*e.y/e.x))
		at_ += k[1]*.82+.03
	life.pots(kit.p(2.40,YARD_,.30),.05,1,.8)
	life.pots(kit.p(4.62,YARD_,2.2),.05,1,.8)
	kit.box("of_plank",2.10,2.50,YARD_,YARD_+.30,2.10,2.42)      # 현관 옆의 나무 상자와 고무공
	kit.turn("cf_red",kit.p(2.3,YARD_+.40,2.24),[[.10,.0],[.07,.07],[.0,.10],[-.07,.07],[-.10,.0]],10)
