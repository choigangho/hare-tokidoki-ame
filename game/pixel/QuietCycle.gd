extends "res://pixel/QuietPark.gd"
# 자전거 맡기는 집(QuietLife.gd 가 부른다). 주차장 서쪽, 노란 건물과 높은 축대 사이. 옛 비탈의 검은 흙덩이가 있던 자리다.
# 비탈은 자전거로 못 오르니 윗집 사람들이 저녁에 여기 맡기고 걸어 올라간다. 맡긴 자전거에는 나무 번호표가 달리고, 주인은 펑크도 때운다.
# 아래층은 앞이 트인 흙바닥이라 안까지 걸어 들어간다. 위층은 주인네 살림집.
const O_Y := Vector3(-38.55,0.,-43.55)
const FL_Y := 4.64
const U0 := -2.65
const U1 := 2.50
const DEEP_Y := 4.9
const MID_Y := 7.30
const RAMP := 1.55
static func flat_(u: float,d: float) -> Vector2:      # 집 자리를 세상 자리로
	return Vector2(O_Y.x,O_Y.z)+Vector2(cos(WAY),-sin(WAY))*u+Vector2(-sin(WAY),-cos(WAY))*d
static func holes() -> Array:      # 걷어 낼 옛 비탈
	return load("res://pixel/QuietDye.gd").pieces(PackedVector2Array([flat_(-3.9,-RAMP),flat_(3.35,-RAMP),flat_(3.35,5.0),flat_(-3.9,5.0)]))
static func step_y(x: float,z: float) -> float:
	var q := Vector2(x-O_Y.x,z-O_Y.z)
	var u := q.dot(Vector2(cos(WAY),-sin(WAY)))
	var d := q.dot(Vector2(-sin(WAY),-cos(WAY)))
	if u<-3.9 or u>3.35 or d>DEEP_Y+.2 or d<-RAMP: return NAN
	if d>-.02: return FL_Y if u>U0+.1 and u<U1-.1 and d<DEEP_Y-.1 else -INF
	return slope_(u,d)
# 땅은 서쪽이 낮다. 집 앞은 문턱까지 시멘트를 비스듬히 발랐다
static func foot_(u: float) -> float: return lerpf(4.27,4.74,clampf((u+3.9)/7.25,0.,1.))
static func slope_(u: float,d: float) -> float: return lerpf(foot_(u),FL_Y-.01,smoothstep(-RAMP,-.05,d))

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 2020
	start(life.village,Vector3.ZERO,0.)
	var node := Node3D.new()
	node.name = "cycle"
	var was: Array = [town.stage,town.bins]
	was[0].add_child(node)
	town.stage = node
	town.bins = {}
	home_()
	front_y()
	house_y()
	inside_y()
	yard_y()
	town.pack()
	home_()
	hung_y(node)
	for k: Node in node.get_children():
		if k.name=="hu_conc": (k as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	town.stage = was[0]
	town.bins = was[1]
	for title: String in leaf_p: life.quiet.scatter(title,leaf_p[title],false)
func home_() -> void: kit.stand(O_Y,WAY)

func front_y() -> void:
	for i in 15:
		var a := -3.9+i*.4835
		var b := a+.4835
		for j in 4:
			var d0 := lerpf(-RAMP,.02,j/4.)
			var d1 := lerpf(-RAMP,.02,(j+1)/4.)
			kit.quad("hu_conc",[kit.p(a,slope_(a,d1)+.012,d1),kit.p(b,slope_(b,d1)+.012,d1),kit.p(b,slope_(b,d0)+.012,d0),kit.p(a,slope_(a,d0)+.012,d0)],[Vector2(a+4.,d1+3.),Vector2(b+4.,d1+3.),Vector2(b+4.,d0+3.),Vector2(a+4.,d0+3.)])
		kit.quad("hu_conc",[kit.p(a,foot_(a)+.012,-RAMP),kit.p(b,foot_(b)+.012,-RAMP),kit.p(b,foot_(b)-.05,-RAMP-.45),kit.p(a,foot_(a)-.05,-RAMP-.45)],[Vector2(a+4.,1.45),Vector2(b+4.,1.45),Vector2(b+4.,1.),Vector2(a+4.,1.)])
	# 집과 이웃 벽 사이의 틈은 널로 막았다
	for g: Array in [[-3.9,U0,2.35],[U1,3.35,2.9]]:
		kit.box("cy_lap",g[0],g[1],3.9,FL_Y+g[2],.18,.24)
		kit.box("wb_pine",g[0],g[1],FL_Y+g[2],FL_Y+g[2]+.06,.14,.28)

# --- 집의 겉 --------------------------------------------------------------
# 터가 좁아 위로 쌓은 집이다. 굵은 기둥만 세우고 앞을 튼 3층 나무 탑. 층마다 맡은 자전거가 서 있고, 박공 끝의 도르래로 끌어 올린다.
const SHOW_Y := [-2.47,-1.24]      # 진열창
const BOOTH_Y := [1.02,2.32]       # 표를 내주는 창구
const DADO_Y := FL_Y+.86
const F2_Y := 7.52                 # 2층 마루
const F3_Y := 10.12                # 3층 마루. 한 걸음 안으로 물러나 있다
const IN_Y := .42
const TOP_Y := 12.62               # 3층 처마
const PEAK_Y := 15.35
func house_y() -> void:
	var mouth := Rect2(U0+.16,FL_Y,U1-U0-.32,2.34)
	kit.punched("kh_char",U0,U1,4.0,F2_Y+.1,.0,[mouth],F2_Y+.1)
	for k: Array in [[U0,-1.],[U1,1.]]:
		kit.flank("kh_char",k[0],3.6,F3_Y-.1,0.,DEEP_Y,k[1])
		kit.flank("of_plank",k[0]-k[1]*.10,FL_Y,MID_Y-.22,0.,DEEP_Y,-k[1])      # 안벽
		kit.flank("of_plank",k[0]-k[1]*.10,F2_Y,F3_Y-.25,0.,DEEP_Y,-k[1])
		kit.flank("kh_char",k[0]-k[1]*IN_Y,F3_Y-.1,TOP_Y+.1,0.,DEEP_Y,k[1])
		kit.flank("of_plank",k[0]-k[1]*(IN_Y+.10),F3_Y,TOP_Y,0.,DEEP_Y,-k[1])
	go(kit.p(U1,0.,DEEP_Y),-kit.right)
	kit.punched("kh_char",0.,U1-U0,MID_Y,F3_Y,.0,[],F3_Y)
	kit.punched("kh_char",IN_Y,U1-U0-IN_Y,F3_Y-.1,TOP_Y+.1,.0,[],TOP_Y+.1)
	home_()
	timber_y()
	west_y()
	store_y()
	crown_y()
	# 아래층 처마와 쇠 간판
	skirt_(U0,U1,0.,DEEP_Y,F2_Y+.46,1.12,.50,[1.12,.0,.0])
	kit.box("cf_iron",-2.24,2.09,7.24,7.98,-1.27,-1.21)
	board("cy_big",Rect2(-2.20,7.27,4.25,.6875),-1.275)
	for u: float in [-1.9,-.1,1.75]:
		stick("cf_iron",kit.p(u,7.96,-1.24),kit.p(u,8.16,-1.40),.022)
		stick("cf_iron",kit.p(u,8.16,-1.40),kit.p(u,8.12,-1.66),.022)
		kit.turn("gk_paint1",kit.p(u,8.00,-1.70),[[.13,.0],[.11,.05],[.03,.12],[.0,.13]],10)
		kit.turn("cf_bulb",kit.p(u,7.97,-1.70),[[.05,.0],[.04,.04],[.0,.0]],8)
	for u: float in [-1.2,1.1]: town.lamp(kit.p(u,7.84,-1.85),"ffd9a0",.9,2.0)
	# 처마 밑에 줄줄이 건 새 타이어
	stick("cf_iron",kit.p(U0+.05,7.40,-.62),kit.p(U1-.05,7.40,-.62),.03)
	for i in 7:
		var u: float = [-2.25,-1.80,-1.35,.98,1.38,1.78,2.18][i]
		var c: Vector3 = kit.p(u,7.03,-.62+.05*(i%2))
		wheel("pk_tire",c,(kit.right+kit.deep*[.35,.2,.5,-.3,.3,.1,-.4][i]).normalized(),Vector3.UP,.30,.055,0)
		stick("cf_iron",c+Vector3.UP*.27,c+Vector3.UP*.39,.016)
	for u: float in [-1.85,-.1,1.7]: town.lamp(kit.p(u,7.18,-.42),"ffcf92",.75,2.2)
	town.lamp(kit.p(-.3,6.7,-1.0),"ffcf92",.8,3.2)
	show_y()
	booth_y()
	kit.pipe("sl_grey",U1+.06,-.08,foot_(U1),F3_Y-.3,.038)

# 굵은 기둥과 들보, 가새. 앞면은 이 뼈대가 전부다
func timber_y() -> void:
	for u: float in [U0-.02,U1-.18]: kit.box("cf_beam",u,u+.20,FL_Y-.1,F3_Y,-.10,.10)
	for u: float in [SHOW_Y[1],BOOTH_Y[0]-.14]: kit.box("cf_beam",u,u+.14,FL_Y-.06,7.0,-.10,.06)
	kit.box("cf_beam",U0-.14,U1+.14,6.96,7.22,-.15,.10)
	kit.box("cf_beam",U0-.14,U1+.14,F2_Y-.02,F2_Y+.16,-.13,.10)
	kit.box("cf_beam",U0-.14,U1+.14,F3_Y-.44,F3_Y-.20,-.13,.10)
	kit.box("cf_beam",-.10,.08,F2_Y,F3_Y-.2,-.08,.10)
	for s: Array in [[U0+.16,.62],[-.08,-.62],[.06,.62],[U1-.16,-.62]]: stick("cf_beam",kit.p(s[0],F3_Y-1.02,.0),kit.p(s[0]+s[1],F3_Y-.42,.0),.11)
	# 3층
	var a := U0+IN_Y
	var b := U1-IN_Y
	for u: float in [a-.02,b-.18]: kit.box("cf_beam",u,u+.20,F3_Y-.2,TOP_Y+.1,-.10,.10)
	kit.box("cf_beam",a-.12,b+.12,F3_Y-.02,F3_Y+.16,-.13,.10)
	kit.box("cf_beam",a-.16,b+.16,TOP_Y-.16,TOP_Y+.10,-.14,.10)
	for s: Array in [[a+.16,.55],[b-.16,-.55]]: stick("cf_beam",kit.p(s[0],TOP_Y-.72,.0),kit.p(s[0]+s[1],TOP_Y-.16,.0),.10)
	# 층마다 난간
	for r: Array in [[U0+.18,U1-.18,F2_Y+.16],[a+.18,b-.18,F3_Y+.16]]:
		for y: float in [.20,.44]: stick("cf_iron",kit.p(r[0],r[2]+y,-.04),kit.p(r[1],r[2]+y,-.04),.030)
		for i in 9: stick("cf_iron",kit.p(lerpf(r[0],r[1],i/8.),r[2],-.04),kit.p(lerpf(r[0],r[1],i/8.),r[2]+.44,-.04),.022)

# 네 모서리를 접은 기와 치마. 위는 (u0..u1, d0..d1), 아래로 갈수록 앞(out[0])·서·동으로 벌어진다
func skirt_(u0: float,u1: float,d0: float,d1: float,y: float,_wide: float,fall: float,out: Array,tile := "mw_tileb") -> void:
	var a := u0-float(out[1])
	var b := u1+float(out[2])
	var f := d0-float(out[0])
	var z := y-fall
	kit.quad(tile,[kit.p(u0,y,d0),kit.p(u1,y,d0),kit.p(b,z,f),kit.p(a,z,f)],[Vector2(u0+9.,0),Vector2(u1+9.,0),Vector2(b+9.,out[0]),Vector2(a+9.,out[0])])
	kit.quad("of_plank",[kit.p(a,z-.05,f),kit.p(b,z-.05,f),kit.p(u1,y-.05,d0),kit.p(u0,y-.05,d0)],[Vector2(0,0),Vector2(b-a,0),Vector2(b-a,1),Vector2(0,1)])
	if out[1]>.01:
		kit.quad(tile,[kit.p(u0,y,d1),kit.p(u0,y,d0),kit.p(a,z,f),kit.p(a,z,d1)],[Vector2(0,0),Vector2(d1-d0,0),Vector2(d1-f,out[1]),Vector2(0,out[1])])
		stick("hu_post",kit.p(u0,y+.03,d0),kit.p(a,z+.03,f),.10)
		kit.box("cf_beam",a-.02,a+.02,z-.08,z+.01,f,d1)
	if out[2]>.01:
		kit.quad(tile,[kit.p(u1,y,d0),kit.p(u1,y,d1),kit.p(b,z,d1),kit.p(b,z,f)],[Vector2(0,0),Vector2(d1-d0,0),Vector2(d1-d0,out[2]),Vector2(d0-f,out[2])])
		stick("hu_post",kit.p(u1,y+.03,d0),kit.p(b,z+.03,f),.10)
		kit.box("cf_beam",b-.02,b+.02,z-.08,z+.01,f,d1)
	kit.box("cf_beam",a,b,z-.08,z+.01,f-.02,f+.02)
	var n := roundi((b-a)/.235)
	for i in n+1:      # 처마 끝의 둥근 막새
		var u := lerpf(a+.06,b-.06,float(i)/n)
		kit.beam("hu_post",kit.p(u,z+.03,f-.03),kit.p(u,z+.065,f+.10),.11,.09)
	for i in 5:
		var u := lerpf(u0+.1,u1-.1,i/4.)
		kit.beam("cf_beam",kit.p(u,z-.36,d0),kit.p(u,z-.05,f+.08),.07,.07)

# 서쪽 옆벽: 큰길에서 올 때 먼저 보이는 쪽
func west_y() -> void:
	go(kit.p(U0,0.,DEEP_Y),-kit.deep)
	for y: float in [7.50,F3_Y-.44]: kit.box("cf_beam",0.,DEEP_Y,y,y+.16,-.06,.0)
	for u: float in [0.,1.6,3.3]: kit.box("cf_beam",u,u+.14,7.6,F3_Y-.3,-.06,.0)
	pane(Rect2(1.92,8.05,1.2,1.05),true,-.02)
	brow("wr_roof",1.78,3.26,9.38,.42,.13)
	home_()
	# 두 층 높이의 세로 간판. 길과 직각으로 서서 양쪽에서 보인다
	var u := U0-.10
	kit.box("cf_iron",u-.045,u+.045,7.98+.35,11.36,-1.06,-.24)
	for y: float in [8.7,11.0]: stick("cf_iron",kit.p(u,y,-.26),kit.p(u,y,.02),.05)
	for s: float in [-1.,1.]: town.face("cy_vert",kit.p(u+.052*s,11.33,-.65-.39*s),kit.deep*s,Vector3.DOWN,Vector2(.78,2.96),Vector2.ZERO,null,Vector2i.ONE,true)
	for s: float in [-1.,1.]: town.lamp(kit.p(u+.75*s,10.6,-.8),"ffd9a0",.55,2.0)

# 2층은 옆으로 나란히, 3층은 앞바퀴를 들보에 걸어 세로로 매달았다
func store_y() -> void:
	kit.flat("of_plank",U0+.1,U1-.1,.0,DEEP_Y-.1,F2_Y+.02)
	kit.flat("of_plank",U0+.1,U1-.1,.0,DEEP_Y-.1,F3_Y-.22,true)
	kit.box("hu_cream",U0+.1,U1-.1,F2_Y,F3_Y-.2,2.30,2.36)      # 밝은 뒷벽. 자전거가 그림자처럼 떠 보인다
	for d: float in [.9,1.9]: kit.box("cf_beam",U0+.1,U1-.1,F3_Y-.42,F3_Y-.22,d-.07,d+.07)
	# 두 단 자전거 선반. 위 단이 길에서 보인다
	const UP_Y := F2_Y+1.10
	for j in 2:
		var d := .52+j*.86
		for e: float in [-.10,.10]: kit.box("cf_iron",U0+.14,U1-.14,UP_Y-.05,UP_Y,d+e-.025,d+e+.025)
		for u: float in [U0+.20,-.03,U1-.24]: kit.box("cf_iron",u,u+.05,F2_Y,F3_Y-.3,d+.16,d+.21)
		for i in 2:
			cycle_(kit.p([-1.40,1.24][i],UP_Y,d),(kit.right if (j+i)%2 else -kit.right)+kit.deep*.04,[1,0,3,4][j*2+i],true)
			if j==0: cycle_(kit.p([-1.34,1.16][i],F2_Y+.02,d),(-kit.right if i else kit.right)+kit.deep*.04,[2,3][i],true)
	for u: float in [-1.3,-.02,1.25]: shade_(u,F3_Y-.16,1.15+.5*absf(u),2.0)
	var a := U0+IN_Y
	var b := U1-IN_Y
	kit.flat("of_plank",a+.1,b-.1,.0,DEEP_Y-.1,F3_Y+.02)
	kit.flat("of_plank",a+.1,b-.1,.0,DEEP_Y-.1,TOP_Y+.02,true)
	kit.box("hu_cream",a+.1,b-.1,F3_Y,TOP_Y,2.05,2.10)
	kit.box("cf_beam",a+.1,b-.1,TOP_Y-.36,TOP_Y-.20,.62,.76)
	for u: float in [-1.1,.95]: shade_(u,TOP_Y-.02,1.35,2.6)
	stick("wb_pine",kit.p(b-.55,F3_Y,1.95),kit.p(b-.55,TOP_Y,1.5),.06)      # 다락 사다리
	stick("wb_pine",kit.p(b-.20,F3_Y,1.95),kit.p(b-.20,TOP_Y,1.5),.06)
	for i in 7: stick("wb_pine",kit.p(b-.55,lerpf(F3_Y,TOP_Y,(i+.5)/7.),lerpf(1.95,1.5,(i+.5)/7.)),kit.p(b-.20,lerpf(F3_Y,TOP_Y,(i+.5)/7.),lerpf(1.95,1.5,(i+.5)/7.)),.04)
	for i in 5:
		stick("cf_iron",kit.p(a+.50+i*.80,TOP_Y-.20,.69),kit.p(a+.50+i*.80,TOP_Y-.46,.66),.03)
func shade_(u: float,y: float,d: float,power: float) -> void:      # 천장에서 늘인 갓등
	stick("cf_iron",kit.p(u,y,d),kit.p(u,y-.22,d),.014)
	kit.turn("gk_paint1",kit.p(u,y-.36,d),[[.15,.0],[.13,.05],[.04,.16],[.02,.17]],12)
	kit.turn("br_globe",kit.p(u,y-.40,d),[[.06,.0],[.05,.03],[.0,.035],[-.03,.0]],8)
	town.lamp(kit.p(u,y-.62,d-.1),"ffc983",power,3.6)

# 가파른 박공과 도르래
func crown_y() -> void:
	skirt_(U0+IN_Y,U1-IN_Y,0.,DEEP_Y,F3_Y+.02,.8,.42,[.78,IN_Y+.34,IN_Y+.34])
	var w := U1-U0-IN_Y*2.
	go(kit.p(U1-IN_Y,0.,0.),kit.deep)
	gable("mw_tileb",0.,DEEP_Y,w,TOP_Y,PEAK_Y,.50,"kh_char",1.05)
	home_()
	var m := (U0+U1)*.5
	# 박공의 널과 짐 들이는 문. 안에 불이 켜져 있다
	var h := Rect2(m-.62,TOP_Y+.14,1.24,1.42)
	board("cy_loft",Rect2(h.position.x,h.position.y,1.24,1.42),-.03)
	kit.casing("cf_beam",h,-.13,Vector2i(1,1),.10,.24)
	for s: float in [-1.,1.]:      # 양옆으로 젖힌 널문
		var q: Vector3 = kit.p(m+s*.62,h.position.y+.05,-.20)
		var e: Vector3 = (kit.right*s*.86-kit.deep*.5).normalized()*.58
		var v := [q+Vector3.UP*1.32,q+e+Vector3.UP*1.32,q+e,q]
		if s<0.: v = [v[1],v[0],v[3],v[2]]
		kit.quad("bw_dark",v,[Vector2(0,0),Vector2(.58,0),Vector2(.58,1.32),Vector2(0,1.32)])
		kit.quad("cf_beam",[v[1],v[0],v[3],v[2]],[Vector2(0,0),Vector2(.58,0),Vector2(.58,1.32),Vector2(0,1.32)])
	town.lamp(kit.p(m,h.position.y+.9,-.35),"ffc983",1.3,1.8)
	# 들보 끝의 도르래와 밧줄
	kit.box("cf_beam",m-.09,m+.09,PEAK_Y-.98,PEAK_Y-.76,-1.95,.4)
	stick("cf_beam",kit.p(m,PEAK_Y-1.62,-.05),kit.p(m,PEAK_Y-.94,-1.0),.10)
	var c: Vector3 = kit.p(m,PEAK_Y-1.22,-1.76)
	stick("cf_iron",c,c+Vector3.UP*.26,.05)
	wheel("cf_iron",c,kit.deep,Vector3.UP,.17,.05,4)
	stick("wb_pine",c-kit.deep*.17,kit.p(m,13.72,-1.93),.032)
	stick("wb_pine",c+kit.deep*.17,kit.p(m+.05,F3_Y+.9,-.06),.026)
	for s: float in [-.52,.42]: stick("wb_pine",kit.p(m,13.72,-1.93),kit.p(m+s,13.18,-1.93),.022)

# 세로로 건 자전거와 도르래에 매달린 자전거. 한 대를 지어 돌려 쓴다
func hung_y(node: Node3D) -> void:
	var back := [town.stage,town.bins]
	for i in 6:
		var n := Node3D.new()
		node.add_child(n)
		town.stage = n
		town.bins = {}
		cycle_(Vector3.ZERO,Vector3.RIGHT,[1,0,3,2,4,1][i],i<5)
		town.pack()
		if i<5:
			n.basis = Basis(kit.right,Vector3.UP,-kit.deep)*Basis(Vector3.BACK,PI*.5)*Basis(Vector3.RIGHT,[.3,-.25,.2,.35,-.2][i])
			n.position = kit.p(U0+IN_Y+.50+i*.80+.34,TOP_Y-1.36,.66)
		else:
			n.basis = Basis(kit.right,Vector3.UP,-kit.deep)*Basis(Vector3.BACK,.10)
			n.position = kit.p((U0+U1)*.5-.02,12.36,-1.93)
	town.stage = back[0]
	town.bins = back[1]

# 콩알 타일 허리벽. 앞으로 조금 나오고 위에 나무 턱이 놓인다
func dado_(u0: float,u1: float,out: float) -> void:
	kit.slab("cy_dot",[Vector2(u0,DADO_Y),Vector2(u1,DADO_Y),Vector2(u1,FL_Y-.06),Vector2(u0,FL_Y-.06)],-out,DADO_Y)
	for e: Array in [[u0,-1.],[u1,1.]]: kit.flank("cy_dot",e[0],FL_Y-.06,DADO_Y,-out,.3,e[1])
	kit.box("hu_conc",u0-.02,u1+.02,FL_Y-.1,FL_Y+.07,-out-.03,.0)

func show_y() -> void:
	var a: float = SHOW_Y[0]
	var b: float = SHOW_Y[1]
	dado_(a,b,.08)
	kit.box("cf_beam",a,b,DADO_Y,DADO_Y+.07,-.17,.34)
	var h := Rect2(a,DADO_Y+.07,b-a,6.96-DADO_Y-.07)
	kit.casing("cf_beam",h,-.06,Vector2i(2,1),.055,.09,.03)
	board("cy_show",h,.34)
	kit.box("cf_beam",a,b,FL_Y,7.0,.35,.39)
	for s: Array in [[a,1.],[b,-1.]]: kit.flank("of_plank",s[0],DADO_Y,6.96,-.05,.35,s[1])
	# 안장 셋과 종 다섯. 아래 턱에 놓았다
	for i in 3:
		var o: Vector3 = kit.p(a+.24+i*.37,DADO_Y+.07,.06)
		stick("ot_tin",o,o+Vector3.UP*.17,.03)
		kit.beam(["bw_dark","of_brick","pk_tire"][i],o+Vector3.UP*.20-kit.deep*.11,o+Vector3.UP*.22+kit.deep*.13,.17,.07)
		kit.beam(["bw_dark","of_brick","pk_tire"][i],o+Vector3.UP*.20-kit.deep*.20,o+Vector3.UP*.20-kit.deep*.10,.07,.05)
	town.lamp(kit.p((a+b)*.5,6.72,-.02),"ffd498",.6,1.5)
	kit.box("cf_bulb",a+.25,b-.25,6.86,6.89,.0,.05)

# 표를 내주는 창구. 뒤의 계산대 칸막이가 그대로 들여다보인다
func booth_y() -> void:
	var a: float = BOOTH_Y[0]
	var b: float = BOOTH_Y[1]
	dado_(a,b,.16)
	kit.box("of_plank",a-.05,b+.04,DADO_Y,DADO_Y+.06,-.34,.40)
	var h := Rect2(a,DADO_Y+.06,b-a,6.96-DADO_Y-.06)
	kit.box("cf_beam",a,b,6.62,6.68,-.12,-.04)
	for i in 9: kit.box("cf_beam",a+(b-a)*(i+.5)/9.-.014,a+(b-a)*(i+.5)/9.+.014,6.66,6.97,-.10,-.06)
	kit.box("cf_beam",b-.06,b,h.position.y,h.end.y,-.12,-.04)
	# 가로대에 걸린 오늘의 번호표
	stick("cf_brass",kit.p(a,6.55,-.10),kit.p(b,6.55,-.10),.016)
	for i in 9:
		if i==5: continue
		town.face("cy_tag",kit.p(a+.10+i*.135,6.54,-.112+.008*(i%2)),kit.right,Vector3.DOWN,Vector2(.095,.145),Vector2.ZERO,null,Vector2i.ONE,true)
	# 손금고와 전화, 종
	kit.box("cy_paint3",a+.12,a+.40,DADO_Y+.06,DADO_Y+.19,-.02,.18)
	kit.box("bw_dark",b-.46,b-.20,DADO_Y+.06,DADO_Y+.15,-.05,.15)
	kit.beam("bw_dark",kit.p(b-.50,DADO_Y+.20,.05),kit.p(b-.16,DADO_Y+.20,.05),.05,.05)
	kit.turn("cf_brass",kit.p(a+.66,DADO_Y+.06,-.18),[[.075,.0],[.07,.012],[.05,.05],[.01,.06],[.0,.065]],10)
	town.lamp(kit.p((a+b)*.5,6.45,.12),"ffd498",1.2,1.6)
	board("cy_price",Rect2(b-.60,FL_Y+.10,.53,.70),-.175)
	board("cy_name",Rect2(a+.10,FL_Y+.60,.30,.17),-.175)

# --- 안 -------------------------------------------------------------------
func inside_y() -> void:
	kit.flat("dg_doma",U0+.1,U1-.1,0.,DEEP_Y-.1,FL_Y)
	kit.flat("of_plank",U0+.1,U1-.1,0.,DEEP_Y-.1,MID_Y-.20,true)
	kit.box("of_plank",U0+.1,U1-.1,FL_Y,MID_Y-.2,DEEP_Y-.14,DEEP_Y-.1)
	# 부품 서랍으로 메운 뒷벽, 왼쪽 벽 위에 건 차체들
	board("cy_draw",Rect2(-2.50,FL_Y+.55,1.50,1.42),DEEP_Y-.17)
	board("cy_draw",Rect2(-.92,FL_Y+.04,1.82,.94),DEEP_Y-.17)
	for i in 4: bare_(kit.p(U0+.24,FL_Y+1.62,.95+i*1.02),[1,3,2,0][i])
	for d: float in [1.2,2.5,3.8]: kit.box("wb_pine",U0+.1,U1-.1,MID_Y-.38,MID_Y-.20,d-.06,d+.06)
	# 뒷벽: 번호표 판과 연장판
	board("cy_tags",Rect2(-.92,FL_Y+1.02,1.82,.94),DEEP_Y-.17)
	board("cy_tools",Rect2(.98,FL_Y+1.10,1.42,.82),DEEP_Y-.17)
	board("gk_clock",Rect2(-.15,FL_Y+2.02,.30,.30),DEEP_Y-.17)
	kit.box("wb_pine",.95,2.38,FL_Y+.72,FL_Y+.78,DEEP_Y-.62,DEEP_Y-.14)
	for u: float in [1.0,2.3]: kit.box("wb_pine",u,u+.06,FL_Y,FL_Y+.72,DEEP_Y-.60,DEEP_Y-.54)
	kit.box("pk_case",1.1,1.6,FL_Y+.78,FL_Y+.98,DEEP_Y-.55,DEEP_Y-.2)
	# 계산대 칸막이
	board("cy_desk",Rect2(1.06,FL_Y,1.34,1.90),.40)
	kit.flank("cy_lap",1.06,FL_Y,FL_Y+1.90,.40,1.60,-1.)
	kit.box("cy_lap",1.06,2.40,FL_Y,FL_Y+1.90,1.60,1.64)
	kit.box("wb_pine",1.02,2.40,FL_Y+1.88,FL_Y+1.94,.36,1.66)
	kit.box("wb_pine",1.00,2.40,FL_Y+.90,FL_Y+.94,.24,.42)
	# 맡긴 자전거. 왼쪽은 벽에 머리를 대고 나란히, 오른쪽 안쪽에 셋
	for i in 7: cycle_(kit.p(-1.72+.05*(i%2),FL_Y,.62+i*.56),-kit.right+kit.deep*(.05*((i*3)%4)-.07),[0,2,1,4,3,0,2][i],true)
	for i in 3: cycle_(kit.p(1.62-.04*(i%2),FL_Y,2.05+i*.58),kit.right+kit.deep*(.04*i-.03),[3,1,4][i],true)
	# 들보에 건 바퀴와 타이어
	for k: Array in [[-1.9,1.35],[-1.2,1.35],[1.75,2.65],[-.2,3.95],[.45,3.95]]:
		var c: Vector3 = kit.p(k[0],MID_Y-.74,k[1])
		stick("cf_iron",c+Vector3.UP*.30,c+Vector3.UP*.40,.015)
		if int(k[1]*10.)%3: wheel("cf_iron",c,kit.right,Vector3.UP,.31,.022,6)
		else: for s: float in [0.,.05]: town.face("cy_tyre",kit.p(k[0]-.33,MID_Y-.41,k[1]+s),kit.right,Vector3.DOWN,Vector2(.66,.66),Vector2.ZERO,null,Vector2i.ONE,true)
	for k: Array in [[-.15,1.9],[-.15,3.6]]:
		stick("cf_iron",kit.p(k[0],MID_Y-.2,k[1]),kit.p(k[0],MID_Y-.52,k[1]),.012)
		kit.turn("gk_paint1",kit.p(k[0],MID_Y-.66,k[1]),[[.14,.0],[.12,.05],[.04,.15],[.02,.16]],12)
		kit.turn("br_globe",kit.p(k[0],MID_Y-.70,k[1]),[[.06,.0],[.05,.03],[.0,.035],[-.03,.0]],8)
	town.lamp(kit.p(-.15,MID_Y-.80,1.9),"ffcf92",1.5,4.)
	town.lamp(kit.p(-.15,MID_Y-.80,3.7),"ffcf92",1.5,4.)

# 바퀴를 뗀 차체 하나. 벽에 걸려 있다
func bare_(o: Vector3,k: int) -> void:
	var x: Vector3 = kit.deep
	var up := Vector3.UP
	var paint := "cy_paint%d"%k
	var seat: Vector3 = o+up*.46-x*.20
	var head: Vector3 = o+up*.46+x*.30
	for s: Array in [[seat,o],[o,head-up*.12],[seat-up*.10,head-up*.04],[o,o-x*.40+up*.02],[o-x*.40+up*.02,seat-up*.1],[head+up*.06,head-up*.16],[head-up*.16,head-up*.46+x*.16]]: stick(paint,s[0],s[1],.032)
	stick("cf_iron",o+up*.40-kit.right*.16,o+up*.40+kit.right*.05,.02)

# 어른 자전거. o 는 두 바퀴 가운데의 바닥. over 이면 뒤집어 세운 것(바퀴가 위)
func cycle_(o: Vector3,ahead_: Vector3,k: int,tag := false,over := false) -> void:
	var x := ahead_.normalized()
	var up: Vector3 = Vector3.DOWN if over else (Vector3.UP+x.cross(Vector3.UP)*.07).normalized()
	var across := x.cross(Vector3.UP)
	if over: o += Vector3.UP*1.02
	var paint := "cy_paint%d"%k
	const R := .315
	var back: Vector3 = o+up*R-x*.53
	var fore: Vector3 = o+up*R+x*.55
	for c: Vector3 in [back,fore]:
		if over and c==fore: continue      # 앞바퀴는 떼어 옆에 기대 두었다
		wheel("pk_tire",c,x,up,R,.034,0)
		wheel("ot_tin",c,x,up,R-.03,.012,6)
	var seat: Vector3 = o+up*.80-x*.22
	var head: Vector3 = o+up*.80+x*.36
	var crank: Vector3 = o+up*.30-x*.04
	for s: Array in [[seat,crank],[crank,head-up*.12],[crank+x*.02,head-up*.20],[crank,back],[back,seat-up*.12]]: stick(paint,s[0],s[1],.034)
	for s: float in [-.045,.045]: stick(paint,fore+across*s,head-up*.02+across*s*.5,.022)
	var grip: Vector3 = head+up*.20
	stick("ot_tin",head-up*.04,grip,.026)
	stick("ot_tin",grip-across*.26-x*.14,grip-across*.16,.022)
	stick("ot_tin",grip+across*.26-x*.14,grip+across*.16,.022)
	stick("ot_tin",grip-across*.16,grip+across*.16,.022)
	for s: float in [-1.,1.]: stick("pk_tire",grip+across*.26*s-x*.24,grip+across*.26*s-x*.12,.032)
	kit.beam("pk_tire",seat+up*.08-x*.13,seat+up*.09+x*.13,.14,.06)
	kit.beam(paint,crank-across*.045-x*.14,crank-across*.045+x*.12,.02,.13)      # 사슬 덮개
	stick("cf_iron",crank-across*.11-up*.15,crank+across*.11+up*.15,.022)
	stick("ot_tin",back+up*.34-x*.20,seat-up*.10,.02)      # 짐받이
	stick("ot_tin",back+up*.34-x*.20,back,.016)
	if not over:      # 앞 바구니
		var c: Vector3 = fore+up*.50+x*.10
		for y: float in [-.12,.0,.11]:
			for s: float in [-.17,.17]: stick("ot_tin",c+across*s+up*y-x*.12,c+across*s+up*y+x*.13,.012)
			for s: float in [-.12,.13]: stick("ot_tin",c-across*.17+up*y+x*s,c+across*.17+up*y+x*s,.012)
		for s: float in [-.17,-.06,.06,.17]:
			for e: float in [-.12,.13]: stick("ot_tin",c+across*s-up*.12+x*e,c+across*s+up*.11+x*e,.010)
		kit.beam("bw_dark",c-up*.12-across*.16,c-up*.12+across*.16,.24,.012)
	if tag: town.face("cy_tag",grip-across*.02-x*.20-up*.02,across if across.dot(kit.right)>0. else -across,Vector3.DOWN,Vector2(.08,.12),Vector2.ZERO,null,Vector2i.ONE,true)

# --- 집 앞: 펑크 때우는 자리 ---------------------------------------------------
func yard_y() -> void:
	var o: Vector3 = kit.p(-1.55,slope_(-1.55,-.72)+.01,-.72)
	cycle_(o+kit.deep*.28,kit.right*1.+kit.deep*.08,1,false,true)      # 뒤집어 놓은 자전거
	wheel("pk_tire",kit.p(-2.50,slope_(-2.5,-.2)+.30,-.20),kit.right,(Vector3.UP+kit.deep*.2).normalized(),.315,.034,0)
	wheel("ot_tin",kit.p(-2.50,slope_(-2.5,-.2)+.30,-.20),kit.right,(Vector3.UP+kit.deep*.2).normalized(),.285,.012,6)
	var w: Vector3 = kit.p(-.55,slope_(-.55,-1.0),-1.0)      # 물 담은 양은 대야
	kit.turn("ot_tin",w,[[.15,.25],[.14,.265],[.02,.20],[.0,.19]],16)
	town.face("cy_water",w+Vector3.UP*.125-kit.right*.245+kit.deep*.245,kit.right,-kit.deep,Vector2(.49,.49),Vector2.ZERO,null,Vector2i.ONE,true)
	var q: Vector3 = kit.p(-.55,slope_(-.55,-.50)+.01,-.50)
	kit.box("wb_pine",-.72,-.38,q.y,q.y+.19,-.50,-.22)
	life.later.append(["cy_owner_patch",q,WAY])
	life.later.append(["cy_girl_wait",kit.p(.62,slope_(.62,-.95)+.01,-.95),WAY-1.15])
	# 공기 넣는 펌프와 연장통
	var a: Vector3 = kit.p(.34,slope_(.34,-.35),-.35)
	kit.turn("gk_paint1",a,[[.52,.0],[.52,.032],[.02,.032],[.02,.09],[.0,.10]],10)
	stick("ot_tin",a+Vector3.UP*.52,a+Vector3.UP*.68,.016)
	stick("bw_dark",a+Vector3.UP*.68-kit.right*.13,a+Vector3.UP*.68+kit.right*.13,.03)
	kit.box("cy_paint0",-1.12,-.82,q.y-.02,q.y+.14,-.62,-.44)
	stick("ot_tin",kit.p(-1.08,q.y+.20,-.53),kit.p(-.86,q.y+.20,-.53),.016)
	# 찾으러 올 사람을 기다리는 자전거 한 대, 나팔꽃 화분
	cycle_(kit.p(1.95,slope_(1.95,-.62)+.01,-.62),kit.right*.35-kit.deep*.9,0,true)
	for u: float in [2.75,3.05]:
		var g: Vector3 = kit.p(u,slope_(u,-.12),-.12)
		kit.turn("gk_paint1",g,[[.20,.0],[.20,.11],[.0,.08]],10)
		blade_p("qt_fern",g+Vector3.UP*.16,.5)
