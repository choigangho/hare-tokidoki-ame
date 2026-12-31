extends "res://pixel/QuietRow.gd"
# 가정집 서쪽의 빈집(옛 B2363 자리, QuietLife.gd 가 부른다). 사람은 떠났지만 버려진 집이 아니다.
# 덧문을 모두 닫아 두었고 우편함은 누가 비운다. 마른 화분 사이의 수국 하나에만 물이 갔고, 풀밭에는 대문에서 거기까지 밟은 길이 나 있다.
# Kit 의 자리: u 는 앞담의 왼쪽(서)에서 오른쪽, d 는 담에서 안쪽. 집 앞벽은 BACK2_. 그림은 own/west.py.
const V_ := Vector3(-100.4,0.,-73.05)
const TURN_V := .085
const WIDE_V := 6.85
const LAND := 19.63
const FACE := 2.15       # 마당의 깊이이자 집 앞벽
const UP2 := 22.35
const EAVES := 24.75
const PORTAL := Vector2(1.80,3.10)      # 대문

static func local(x: float,z: float) -> Vector2:      # (u, d)
	var a := x-V_.x
	var b := z-V_.z
	return Vector2(a*cos(TURN_V)-b*sin(TURN_V),-a*sin(TURN_V)-b*cos(TURN_V))
static func land_(u: float,d: float) -> float:
	if u>PORTAL.x+.06 and u<PORTAL.y-.06 and d<.12: return lerpf(18.97,LAND,clampf((d+1.02)/.80,0.,1.))
	return LAND if d>-.36 and d<FACE and u>.12 and u<8.1 else -INF

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 2363
	start(life.village,V_,TURN_V)
	garden()
	fence_()
	portal()
	walls_()
	left_behind()

func spread(title: String,u0: float,u1: float,d0: float,d1: float,y: float) -> void:
	kit.quad(title,[kit.p(u0,y,d1),kit.p(u1,y,d1),kit.p(u1,y,d0),kit.p(u0,y,d0)],[Vector2(u0,0),Vector2(u1,0),Vector2(u1,d1-d0),Vector2(u0,d1-d0)])

func garden() -> void:
	spread("wv_soil",-.02,8.15,-.30,FACE,LAND)
	# 가정집 쪽 끝: 흙이 떠 보이지 않게 밑까지 막은 담과 낮은 윗돌
	kit.box("kh_stone",8.0,8.17,17.9,LAND+.02,-.30,FACE+1.6)
	kit.box("kh_stone",WIDE_V,8.17,17.9,LAND+.02,FACE,FACE+.14)
	kit.box("mw_cope",7.96,8.21,LAND+.01,LAND+.09,-.32,FACE+1.62)
	for i in 3: kit.box("mw_cope",1.80,3.12,18.6,LAND-.165*(i+1),-.34-.25*(i+1),-.34-.25*i)      # 길에서 오르는 세 단
	kit.box("mw_cope",1.80,3.12,18.8,LAND+.01,-.34,-.05)
	for k: Array in [[2.35,.45],[2.0,1.0],[1.55,1.50]]:      # 현관으로 놓인 디딤돌
		kit.turn("mw_cope",kit.p(k[0],LAND,k[1]),[[.035,.0],[.035,.23],[.0,.26]],7)
	# 두 집 사이 돌계단 쪽은 계단이 더 높다. 그 옆을 막는 담
	go(kit.p(-.14,0.,FACE),-kit.deep)
	kit.punched("kh_stone",0.,2.6,19.,20.95,.0,[],20.95)
	kit.box("mw_cope",-.02,2.62,20.93,21.02,-.05,.14)
	kit.stand(V_,TURN_V)
	# 풀: 대문에서 수국까지 밟은 데만 비어 있다
	for i in 120:
		var u := dice.randf_range(.15,7.9)
		var d := dice.randf_range(-.2,FACE-.1)
		var near := Geometry2D.get_closest_point_to_segment(Vector2(u,d),Vector2(2.3,.4),Vector2(5.0,.95)).distance_to(Vector2(u,d))
		if d<.9 and u>PORTAL.x-.35 and u<PORTAL.y+.1: continue
		if near<.42 or Vector2(u,d).distance_to(Vector2(1.7,1.4))<.5: continue
		var node: MeshInstance3D = town.loose(["mw_weed0","mw_weed1","mw_weed2","mw_weed3","qt_grass0","qt_grass1"][dice.randi()%6],kit.p(u,LAND,d))
		node.scale = Vector3.ONE*dice.randf_range(.5,1.05)*(1.15 if d>1.4 or d<.1 else .8)

func fence_() -> void:      # 낮은 대나무 울. 세월에 바랬고 한 칸은 노끈으로 다시 맸다
	for k: Array in [[.0,PORTAL.x-.12],[PORTAL.y+.12,WIDE_V+1.2]]:
		var n := roundi((k[1]-k[0])/.95)
		for i in n+1:
			var u := lerpf(k[0]+.04,k[1]-.04,float(i)/n)
			stick("wv_grey",kit.p(u,LAND-.05,-.14),kit.p(u+dice.randfn()*.012,LAND+.78,-.14),.065)
		for y: float in [.22,.62]: stick("wv_pole",kit.p(k[0],LAND+y,-.17),kit.p(k[1],LAND+y+dice.randfn()*.01,-.17),.036)
		var u := k[0]+.09 as float
		while u<k[1]-.05:
			if absf(fposmod(u,.95)-.5)<.44: stick("wv_pole",kit.p(u,LAND+.02,-.14),kit.p(u+dice.randfn()*.008,LAND+.72+dice.randf()*.05,-.14),.027)
			u += .118

func portal() -> void:      # 살짝 기운 대문. 한 짝은 닫히고 한 짝은 누가 드나들 만큼 열려 있다
	var lean := .055
	var a: float = PORTAL.x
	var b: float = PORTAL.y
	var top := LAND+1.98
	stick("cf_beam",kit.p(a-.05,LAND-.1,.0),kit.p(a-.05+lean,top,.0),.125)
	stick("cf_beam",kit.p(b+.05,LAND-.1,.0),kit.p(b+.05+lean,top-.03,.0),.125)
	kit.beam("cf_beam",kit.p(a-.32+lean,top+.02,.0),kit.p(b+.32+lean,top-.03,.0),.11,.14)
	kit.beam("cf_beam",kit.p(a-.05+lean*.8,top-.24,.0),kit.p(b+.05+lean*.8,top-.27,.0),.07,.05)
	for s: float in [-1.,1.]:      # 문 위의 작은 기와지붕
		var q := [kit.p(a-.42+lean,top+.36,0.),kit.p(b+.42+lean,top+.30,0.),kit.p(b+.42+lean,top+.08,s*.46),kit.p(a-.42+lean,top+.14,s*.46)]
		if s>0.: q = [q[1],q[0],q[3],q[2]]
		kit.quad("mw_tile",q,[Vector2(0,0),Vector2(1.96,0),Vector2(1.96,.52),Vector2(0,.52)])
		kit.quad("wb_pine",[q[3]-Vector3.UP*.04,q[2]-Vector3.UP*.04,q[1]-Vector3.UP*.04,q[0]-Vector3.UP*.04],[Vector2(0,0),Vector2(1.96,0),Vector2(1.96,.52),Vector2(0,.52)])
	kit.beam("hu_post",kit.p(a-.44+lean,top+.38,0.),kit.p(b+.44+lean,top+.32,0.),.09,.13)
	for i in 3: town.loose("mw_weed%d"%(i%2),kit.p(a+.1+i*.42,top+.24,-.14)).scale = Vector3.ONE*.45
	door_leaf(kit.p(b,LAND+.06,.02),-kit.right,.52)
	door_leaf(kit.p(a,LAND+.06,.02),(kit.deep-kit.right*.10).normalized(),.52)
	# 문기둥의 우편함과 문패를 뗀 자국
	board("wv_box",Rect2(b+.16,LAND+1.02,.33,.42),-.235)
	kit.box("pz_red",b+.16,b+.49,LAND+1.02,LAND+1.44,-.23,-.06)
	kit.beam("cf_red",kit.p(b+.14,LAND+1.46,-.15),kit.p(b+.51,LAND+1.46,-.15),.035,.24)
	stick("wv_grey",kit.p(b+.325,LAND-.05,-.12),kit.p(b+.325,LAND+1.04,-.12),.07)
	kit.box("sl_wood",a-.095+.03,a-.005+.03,LAND+1.36,LAND+1.60,-.070,-.05)

func door_leaf(o: Vector3,way: Vector3,wide: float) -> void:      # 널 문짝
	var was_kit := [kit.zero,kit.right,kit.deep]
	for flip in 2:
		go(o+(way*wide if flip else Vector3.ZERO),-way if flip else way)
		town.face("wv_shut",kit.p(0.,1.62,-.016),kit.right,Vector3.DOWN,Vector2(wide,1.62))
		for y: float in [.10,.80,1.50]: kit.box("cf_beam",0.,wide,y,y+.09,-.04,.0)
		for u: float in [0.,wide-.06]: kit.box("cf_beam",u,u+.06,0.,1.62,-.045,.0)
	kit.zero = was_kit[0]
	kit.right = was_kit[1]
	kit.deep = was_kit[2]

func walls_() -> void:
	var base: Vector3 = kit.p(0.,0.,FACE)
	kit.stand(base,TURN_V)
	const ENTRY := Rect2(.62,19.86,1.38,1.94)
	const OPEN := Rect2(2.55,20.06,3.80,1.84)
	const TOPS := [Rect2(.75,23.02,1.65,1.12),Rect2(4.35,23.02,1.65,1.12)]
	kit.punched("mn_rest",0.,WIDE_V,19.5,UP2,.0,[ENTRY,OPEN],UP2)
	kit.punched("mn_rest",0.,WIDE_V,UP2,EAVES,.0,TOPS,EAVES)
	kit.box("mw_cope",-.02,WIDE_V+.02,19.5,19.84,-.05,.0)
	for u: float in [.0,2.22,6.45,WIDE_V]: kit.box("cf_beam",clampf(u-.055,0.,WIDE_V-.11),clampf(u+.055,.11,WIDE_V),19.84,EAVES,-.03,.05)
	kit.box("cf_beam",0.,WIDE_V,UP2-.06,UP2+.07,-.035,.02)
	# 현관
	frame_(ENTRY)
	board("wv_door",ENTRY,.10)
	kit.box("mw_cope",.5,2.12,19.6,19.80,-.52,.0)
	# 덧문 넷과 두껍닫이, 쪽마루
	for i in 4: board("wv_shut",Rect2(OPEN.position.x+i*.95,OPEN.position.y,.95,OPEN.size.y),.03 if i%2 else .055)
	kit.flat("cf_beam",OPEN.position.x,OPEN.end.x,.0,.08,OPEN.end.y,true)
	kit.box("cf_beam",OPEN.position.x-.05,OPEN.end.x+.05,OPEN.end.y,OPEN.end.y+.09,-.05,.02)
	kit.box("wv_grey",OPEN.position.x-.1,OPEN.end.x+.1,20.0,20.05,-.62,.02)
	kit.box("cf_beam",OPEN.position.x-.1,OPEN.end.x+.1,19.92,20.0,-.61,-.56)
	for i in 4: kit.box("cf_beam",OPEN.position.x+i*1.22,OPEN.position.x+i*1.22+.08,19.62,19.94,-.58,-.50)
	kit.box("mw_cope",3.9,4.7,19.62,19.80,-1.02,-.68)      # 신 벗는 돌
	brow("mw_tile",-.12,WIDE_V+.12,UP2-.12,.86,.34)
	# 이층: 덧문을 닫은 창 둘
	for h: Rect2 in TOPS:
		frame_(h)
		for i in 2: board("wv_shut",Rect2(h.position.x+i*h.size.x*.5,h.position.y,h.size.x*.5,h.size.y),.03 if i else .055)
		kit.box("cf_beam",h.position.x-.06,h.end.x+.06,h.position.y+.34,h.position.y+.375,-.20,-.165)
		for i in 9: kit.box("cf_beam",h.position.x-.05+i*.214,h.position.x-.03+i*.214,h.position.y-.04,h.position.y+.34,-.19,-.17)
	kit.pipe("mw_pipe",WIDE_V-.12,-.08,19.7,EAVES-.1,.034)
	board("mn_drip",Rect2(WIDE_V-.42,20.1,.42,1.9),-.012)
	# 옆과 뒤. 동쪽은 가정집 길에서 보인다
	const DEEP_ := 5.5
	kit.flank("mn_rest",WIDE_V,19.4,EAVES,0.,DEEP_,1.)
	kit.flank("kh_char",WIDE_V+.02,19.84,21.0,0.,DEEP_,1.)
	kit.flank("mn_rest",0.,19.4,EAVES,0.,DEEP_,-1.)
	kit.flank("kh_char",-.02,19.84,21.0,0.,DEEP_,-1.)
	kit.quad("mn_rest",[kit.p(WIDE_V,EAVES,DEEP_),kit.p(0.,EAVES,DEEP_),kit.p(0.,19.,DEEP_),kit.p(WIDE_V,19.,DEEP_)],[Vector2(0,0),Vector2(WIDE_V,0),Vector2(WIDE_V,5.7),Vector2(0,5.7)])
	for s: float in [0.,1.]:      # 옆벽의 기둥과 덧문 닫은 창
		var side := turned(WIDE_V if s else 0.,s>0.)
		var o: float = 0. if s else -DEEP_
		for u: float in [0.,1.8,3.65,DEEP_-.11]: side.box("cf_beam",o+u,o+u+.11,19.84,EAVES,-.035,.0)
		for y: float in [21.0,UP2]: side.box("cf_beam",o,o+DEEP_,y,y+.07,-.045,.0)
		var h := Rect2(o+2.1,22.95,1.3,1.1)
		town.face("wv_shut",side.p(h.position.x,h.end.y,-.03),side.right,Vector3.DOWN,h.size)
		side.casing("cf_beam",h.grow(.05),-.03,Vector2i(2,1),.06,.07,.04)
	gable("mw_tile",0.,WIDE_V,DEEP_,EAVES,26.0,.60,"mn_rest")
	kit.stand(V_,TURN_V)

func left_behind() -> void:
	# 마른 화분들
	for k: Array in [[3.65,.55,.13,0],[4.05,.42,.10,2],[4.45,.46,.15,1],[5.95,.36,.14,2],[6.27,.50,.11,0],[6.55,.36,.12,1]]:
		var o: Vector3 = kit.p(k[0],LAND,k[1])
		kit.turn(["ot_pot_clay","ot_pot_glaze","ot_pot_conc"][k[3]],o,[[k[2]*1.5,k[2]*.86],[k[2]*1.5,k[2]],[k[2]*1.24,k[2]*.99],[k[2]*1.2,k[2]*.9],[.0,k[2]*.70]],12)
		kit.turn("wv_soil",o,[[k[2]*1.45,.0],[k[2]*1.45,k[2]*.87]],12)
		for i in 5:      # 말라 버린 가지
			var a := dice.randf()*TAU
			var t := o+Vector3(cos(a)*.10,k[2]*1.5+dice.randf_range(.12,.34),sin(a)*.10)
			stick("cf_beam",o+Vector3.UP*k[2]*1.3,t,.012)
			stick("cf_beam",o.lerp(t,.75),t+Vector3(cos(a+1.)*.06,.03,sin(a+1.)*.06),.008)
	# 그 가운데 하나만 살아 있다. 옆집 할머니의 물뿌리개와 젖은 흙
	spread("wv_wet",4.80,5.60,.12,.84,LAND+.012)
	var h: Vector3 = kit.p(5.15,LAND,.48)
	kit.turn("ot_pot_glaze",h,[[.30,.18],[.30,.21],[.255,.205],[.25,.19],[.0,.15]],14)
	kit.turn("wv_soil",h,[[.29,.0],[.29,.185]],14)
	hydra(h+Vector3.UP*.28,.30,.50,"ot_fl_blue",11)
	var w: Vector3 = kit.p(5.56,LAND,.24)
	kit.turn("ot_en_blue",w,[[.25,.0],[.25,.07],[.21,.105],[.0,.115]],12)
	kit.beam("ot_en_blue",w+Vector3.UP*.07,w-kit.right*.26+Vector3.UP*.29,.028,.028)
	kit.turn("ot_en_blue",w-kit.right*.27+Vector3.UP*.27,[[.05,.0],[.04,.045],[.0,.015]],8)
	for i in 5: stick("ot_en_blue",w+kit.right*(.07+.06*sin(i*PI/5.))+Vector3.UP*(.24-i*.04),w+kit.right*(.07+.06*sin((i+1)*PI/5.))+Vector3.UP*(.20-i*.04),.016)
	# 엎어 둔 양동이와 벽에 기댄 빗자루, 접어 세운 빨래 장대
	kit.turn("ot_tin",kit.p(6.75,LAND,1.75),[[.26,.0],[.26,.11],[.0,.15]],12)
	stick("wv_pole",kit.p(7.05,LAND,1.55),kit.p(6.98,LAND+1.35,2.10),.026)
	kit.beam("sl_dry",kit.p(7.05,LAND+.02,1.55),kit.p(7.03,LAND+.36,1.72),.13,.09)
	for i in 2: stick("wv_pole",kit.p(7.25+i*.09,LAND,1.9),kit.p(7.30+i*.05,LAND+2.5,2.13),.032)
