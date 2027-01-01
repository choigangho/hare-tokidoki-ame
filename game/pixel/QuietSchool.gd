extends "res://pixel/QuietPrint.gd"
# 학교 앞 구멍가게(옛 B2376 자리)와 교문까지 오르는 길(QuietLife.gd 가 부른다). 문구와 빵과 과자를 같이 팔고, 하굣길 아이들이 들른다.
# 시장의 과자 가게(own/dagashi.py)와 겹치지 않게 하늘색 널, 노란 간판, 노랑과 흰 줄 천막으로 간다. 그림과 사람은 own/school.py.
# 가게의 자리: u 는 북쪽 끝에서 남쪽으로, d 는 골목에서 안쪽(동)으로. 길과 교문은 u 가 x, d 가 -z.
const O_S := Vector3(-51.1,0.,-96.4)
const WIDE_S := 15.6
const DEEP_S := 6.4
const FL_S := 16.92
const EAVE_S := 22.55
const OPEN_S := Rect2(6.1,16.92,6.4,2.25)
const HOME_S := Rect2(13.95,16.66,.95,1.98)
const IN_S := 4.2
const APRON_S := Vector2(5.9,13.35)
const STAIR_S := Vector2(-58.2,-55.8)
const FOOT_S := 99.0
const RUN_S := .473
const RISE_S := 11
const LOW_S := 18.36
const TOP_S := 20.13

# 골목의 땅 높이. 북(-100)에서 남으로 1 m, 서(-63)에서 동으로 1 m 마다
const SOIL_X := -63.
const SOIL_Z := -100.
const SOIL := [
	[18.10,18.14,18.21,18.28,18.34,18.49,18.59,18.64,18.60,18.53,18.37,18.19,18.02],
	[18.25,18.06,18.12,18.18,18.24,18.33,18.40,18.45,18.44,18.35,18.22,18.03,17.77],
	[18.15,18.19,18.23,18.12,18.19,18.26,18.32,18.34,18.31,18.22,18.10,17.95,17.39],
	[18.05,18.09,18.13,18.17,18.12,18.19,18.23,18.23,18.17,18.10,17.97,17.82,16.96],
	[17.95,17.99,18.03,18.07,18.11,18.04,18.08,18.05,17.99,17.93,17.82,17.68,16.89],
	[17.85,17.89,17.93,17.97,18.00,17.80,17.81,17.79,17.77,17.73,17.63,17.52,16.85],
	[17.75,17.79,17.83,17.87,17.78,17.55,17.54,17.53,17.52,17.48,17.42,17.34,16.82],
	[17.65,17.69,17.73,17.77,17.52,17.32,17.31,17.32,17.30,17.25,17.22,16.83,16.73],
	[17.55,17.59,17.63,17.55,17.14,17.11,17.12,17.14,17.12,17.07,17.04,16.82,16.74],
	[17.45,17.49,17.53,17.24,17.02,16.99,17.00,17.02,16.99,16.94,16.92,16.77,16.73],
	[17.35,17.39,17.40,16.93,16.93,16.92,16.91,16.90,16.88,16.85,16.85,16.77,16.73],
	[17.25,17.29,17.10,16.85,16.84,16.83,16.82,16.81,16.79,16.77,16.77,16.77,16.73],
	[17.15,17.19,16.86,16.77,16.75,16.75,16.74,16.71,16.72,16.69,16.72,16.77,16.73],
	[17.05,17.00,16.71,16.69,16.68,16.67,16.65,16.64,16.63,16.62,16.64,16.77,16.73],
	[16.95,16.82,16.65,16.62,16.60,16.59,16.59,16.59,16.57,16.57,16.59,16.77,16.73],
	[16.64,16.61,16.59,16.57,16.55,16.53,16.52,16.51,16.51,16.53,16.56,16.77,16.73],
	[16.59,16.56,16.54,16.51,16.49,16.47,16.45,16.45,16.45,16.46,16.47,16.77,16.73],
	[16.53,16.51,16.48,16.45,16.43,16.41,16.40,16.41,16.42,16.41,16.41,16.77,16.73],
	[16.48,16.44,16.42,16.40,16.38,16.36,16.36,16.36,16.36,16.35,16.35,16.77,16.73],
	[16.44,16.40,16.36,16.33,16.32,16.31,16.31,16.30,16.29,16.29,16.34,16.77,16.73],
	[16.38,16.35,16.32,16.29,16.27,16.26,16.25,16.23,16.24,16.25,16.25,16.40,16.62],
	[16.34,16.31,16.28,16.25,16.23,16.21,16.20,16.18,16.18,16.20,16.22,16.24,16.32],
	[16.31,16.28,16.24,16.21,16.18,16.17,16.16,16.16,16.17,16.18,16.19,16.20,16.15],
	[16.27,16.24,16.21,16.17,16.14,16.13,16.12,16.11,16.12,16.12,16.10,16.11,16.00],
	[16.23,16.20,16.18,16.15,16.12,16.10,16.09,16.08,16.07,16.07,16.06,16.05,15.87],
	[16.20,16.17,16.14,16.12,16.10,16.07,16.06,16.05,16.05,16.04,16.04,16.03,15.77],
	[16.17,16.14,16.12,16.09,16.05,16.02,16.02,16.05,16.04,16.02,16.02,16.02,15.68],
	[16.12,16.10,16.09,16.05,16.01,15.98,15.97,15.99,16.00,16.01,16.01,16.01,15.57],
	[16.09,16.07,16.06,16.04,16.04,15.94,15.93,15.96,15.99,16.00,16.01,16.01,15.41],
]

static func holes() -> Array:      # 계단과 그 위 마당 자리의 옛 비탈
	var dye: GDScript = load("res://pixel/QuietDye.gd")
	var end := -FOOT_S-RISE_S*RUN_S
	return dye.pieces(PackedVector2Array([Vector2(STAIR_S.x-.05,-FOOT_S-.12),Vector2(STAIR_S.y+.05,-FOOT_S-.12),Vector2(STAIR_S.y+.05,end-.02),Vector2(-54.35,end-.02),Vector2(-54.35,-106.85),Vector2(-59.75,-106.85),Vector2(-59.75,end-.02),Vector2(STAIR_S.x-.05,end-.02)]))

static func step_g(x: float,z: float) -> float:      # 상관없는 자리는 NAN
	var u := z-O_S.z
	var d := x-O_S.x
	if u>-.05 and u<WIDE_S+.05 and d>-1.80 and d<DEEP_S+.1:
		if d>.0:
			if u>OPEN_S.position.x+.1 and u<OPEN_S.end.x-.1 and d<IN_S-.1: return FL_S
			return -INF
		if u>APRON_S.x and u<APRON_S.y:
			if d>-1.40: return FL_S-.06
			return FL_S-.24 if u>8. else NAN
		return NAN if d<-.12 else -INF
	var g := -z
	if x>STAIR_S.x-.16 and x<STAIR_S.y+.16 and g>FOOT_S and g<FOOT_S+RISE_S*RUN_S:
		return LOW_S+(TOP_S-LOW_S)*ceilf((g-FOOT_S)/RUN_S)/RISE_S if x>STAIR_S.x+.05 and x<STAIR_S.y-.05 else -INF
	if x>-59.8 and x<-54.3 and g>=FOOT_S+RISE_S*RUN_S and g<106.9: return TOP_S
	if x>-52.2 and x<-44.5 and z<O_S.z-.02 and z>O_S.z-2.9: return 18.03      # 자전거 대는 자리
	return NAN

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 2376
	shop_()
	shell_s()
	front_s()
	goods_s()
	north_s()

func board(title: String,h: Rect2,d: float) -> void: town.face(title,kit.p(h.position.x,h.end.y,d),kit.right,Vector3.DOWN,h.size,Vector2.ZERO,null,Vector2i.ONE,true)      # 그림을 늘여 네모에 꼭 맞춘다
func shop_() -> void: start(life.village,O_S,-PI*.5)
func soil(x: float,z: float) -> float:
	var i := clampf(x-SOIL_X,0.,SOIL[0].size()-1.001)
	var j := clampf(z-SOIL_Z,0.,SOIL.size()-1.001)
	var a: Array = SOIL[int(j)]
	var b: Array = SOIL[int(j)+1]
	return lerpf(lerpf(a[int(i)],a[int(i)+1],i-int(i)),lerpf(b[int(i)],b[int(i)+1],i-int(i)),j-int(j))
func ground_(u: float,d: float) -> float:
	var p: Vector3 = kit.p(u,0.,d)
	return soil(minf(p.x,-52.05),p.z)

# --- 집의 겉 --------------------------------------------------------------
func shell_s() -> void:
	const MID := 19.75
	kit.punched("gk_lap",0.,WIDE_S,16.2,MID,.0,[OPEN_S,HOME_S],MID)
	var ups := [Rect2(1.2,20.55,1.6,1.15),Rect2(4.2,20.55,1.6,1.15),Rect2(8.6,20.75,1.6,1.05),Rect2(12.9,20.55,1.6,1.15)]
	kit.punched("hu_cream",0.,WIDE_S,MID,EAVE_S,.0,ups,EAVE_S)
	kit.box("gk_white",-.03,WIDE_S+.03,MID-.07,MID+.07,-.05,.0)
	for u: float in [.0,5.75,13.3,WIDE_S-.12]: kit.box("gk_white",u,u+.12,16.2,EAVE_S,-.04,.0)
	for i in ups.size(): pane(ups[i],i%2==0)
	# 양 끝과 뒤. 뒤쪽 땅은 3 m 가까이 낮다
	for k: Array in [[0.,-1.],[WIDE_S,1.]]:
		kit.flank("hu_cream",k[0],MID,EAVE_S,0.,DEEP_S,k[1])
		kit.flank("gk_lap",k[0],16.8,MID,0.,DEEP_S,k[1])
		kit.flank("hu_conc",k[0],13.,16.8,0.,DEEP_S,k[1])
	go(kit.p(WIDE_S,0.,0.),kit.deep)      # 남쪽 옆벽의 창: 길을 올라오며 먼저 보인다
	for h: Rect2 in [Rect2(1.1,20.55,1.5,1.15),Rect2(3.9,20.55,1.3,1.15),Rect2(3.7,17.75,1.5,1.0)]:
		pane(h,true,-.02)
		brow("wr_roof",h.position.x-.16,h.end.x+.16,h.end.y+.28,.42,.13)
	board("gk_paper0",Rect2(1.0,17.55,.62,.87),-.03)
	board("gk_paper2",Rect2(1.78,17.5,.62,.87),-.03)
	kit.pipe("sl_grey",.25,-.07,15.6,EAVE_S-.05,.040)
	shop_()
	go(kit.p(WIDE_S,0.,DEEP_S),-kit.right)
	kit.punched("hu_cream",0.,WIDE_S,MID,EAVE_S,.0,[],EAVE_S)
	kit.punched("gk_lap",0.,WIDE_S,16.8,MID,.0,[],MID)
	kit.punched("hu_conc",0.,WIDE_S,13.,16.8,.0,[],16.8)
	for u: float in [1.6,6.2,11.2]: pane(Rect2(u,20.55,1.6,1.15),true,-.02)
	shop_()
	gable("mw_tileb",0.,WIDE_S,DEEP_S,EAVE_S,24.15,.55,"hu_cream",.45)
	aerial(3.4,23.7,3.2,1.9)

func pane(h: Rect2,lit: bool,d := .10) -> void:      # 커튼 친 창과 창턱
	if d>0.:
		for s: float in [1.,-1.]: kit.flank("gk_white",h.position.x if s>0. else h.end.x,h.position.y,h.end.y,0.,d+.02,s)
	board("wb_cur" if lit else "of_drape1",h,d)
	kit.casing("gk_white",h,d-.07,Vector2i(2,1),.06,.09,.03)
	kit.box("gk_white",h.position.x-.07,h.end.x+.07,h.position.y-.07,h.position.y,d-.18,d-.04)

# 북쪽 옆벽: 교문에서 내려올 때 가장 크게 보인다. 양철 차양 밑이 아이들 자전거를 대는 자리다
func north_s() -> void:
	go(kit.p(0.,0.,DEEP_S),-kit.deep)
	for h: Rect2 in [Rect2(.75,20.55,1.5,1.15),Rect2(3.9,20.55,1.5,1.15)]:
		pane(h,h.position.x>2.,-.02)
		brow("wr_roof",h.position.x-.16,h.end.x+.16,h.end.y+.28,.42,.13)
	pane(Rect2(.95,18.15,1.2,.95),true,-.02)
	brow("wr_roof",.75,2.35,19.38,.42,.13)
	kit.pipe("sl_grey",2.62,-.07,15.6,EAVE_S-.05,.040)
	board("gk_paper0",Rect2(5.72,18.55,.50,.70),-.03)
	const Y := 18.03
	kit.box("vg_conc",-.3,7.35,16.2,Y,-2.9,.0)
	kit.quad("wr_roof",[kit.p(2.8,19.72,-.02),kit.p(5.55,19.72,-.02),kit.p(5.55,19.42,-1.75),kit.p(2.8,19.42,-1.75)],[Vector2(0,0),Vector2(2.75,0),Vector2(2.75,1.75),Vector2(0,1.75)])
	kit.quad("of_plank",[kit.p(2.8,19.38,-1.75),kit.p(5.55,19.38,-1.75),kit.p(5.55,19.68,-.02),kit.p(2.8,19.68,-.02)],[Vector2(0,0),Vector2(2.75,0),Vector2(2.75,1.75),Vector2(0,1.75)])
	for u: float in [2.92,5.43]:
		stick("wb_pine",kit.p(u,Y,-1.62),kit.p(u,19.42,-1.62),.075)
		stick("wb_pine",kit.p(u,19.36,-1.70),kit.p(u,19.66,-.0),.06)
	stick("wb_pine",kit.p(2.8,19.36,-1.62),kit.p(5.55,19.36,-1.62),.07)
	for i in 3: bike(kit.p(3.42+i*.68,Y,-.86-.06*(i%2)),kit.deep+kit.right*(.05*i-.05),i)
	stick("ot_tin",kit.p(3.05,Y+.32,-.30),kit.p(5.3,Y+.32,-.30),.035)      # 앞바퀴를 받치는 쇠막대
	for u: float in [3.05,4.2,5.3]: stick("ot_tin",kit.p(u,Y,-.30),kit.p(u,Y+.32,-.30),.035)
	for i in 3: kit.box("gd_crate",.35+.02*i,.95+.02*i,Y+i*.30,Y+.28+i*.30,-.48,-.06)      # 빈 빵 상자
	shop_()

# --- 가게 앞: 간판, 천막, 문 --------------------------------------------------
func front_s() -> void:
	# 벽 앞으로 세운 넓은 간판
	kit.box("gk_white",5.95,12.75,19.33,20.42,-.24,.0)
	board("gk_sign",Rect2(6.02,19.37,6.66,1.02),-.255)
	for u: float in [7.4,9.35,11.3]:      # 간판을 비추는 갓등
		stick("cf_iron",kit.p(u,20.40,-.10),kit.p(u,20.62,-.52),.022)
		kit.turn("gk_paint1",kit.p(u,20.50,-.56),[[.12,.0],[.10,.05],[.03,.12],[.0,.13]],10)
	town.lamp(kit.p(9.35,20.15,-1.0),"ffd9a0",.8,3.4)
	# 줄무늬 천막. 앞자락은 물결로 드리운다
	var a := 5.98
	var b := 12.72
	var up := [kit.p(a,19.30,-.06),kit.p(b,19.30,-.06),kit.p(b,18.86,-1.32),kit.p(a,18.86,-1.32)]
	kit.quad("gk_awn",up,[Vector2(0,0),Vector2(b-a,0),Vector2(b-a,.825),Vector2(0,.825)])
	kit.quad("gk_awn",[up[3]+Vector3.DOWN*.015,up[2]+Vector3.DOWN*.015,up[1]+Vector3.DOWN*.015,up[0]+Vector3.DOWN*.015],[Vector2(0,.8),Vector2(b-a,.8),Vector2(b-a,0),Vector2(0,0)])
	var n := 4
	for i in n:
		var u := lerpf(a,b,float(i)/n)
		town.face("gk_awn",kit.p(u,18.87,-1.325),kit.right,Vector3.DOWN,Vector2((b-a)/n,.175),Vector2(u-a,.825))
	for u: float in [a,b]: stick("cf_iron",kit.p(u,18.9,-.02),kit.p(u,18.88,-1.30),.028)
	stick("cf_iron",kit.p(a,18.87,-1.31),kit.p(b,18.87,-1.31),.030)
	# 벽에 내단 세로 간판
	for s: float in [-1.,1.]:
		var o: Vector3 = kit.p(13.02+s*.035,21.95,-.72 if s>0. else -.12)
		town.face("gk_side",o,kit.deep*s,Vector3.DOWN,Vector2(.60,1.89),Vector2.ZERO,null,Vector2i.ONE,true)
	kit.box("cf_iron",12.99,13.05,20.06,21.95,-.72,-.12)
	for y: float in [20.3,21.7]: stick("cf_iron",kit.p(13.02,y,-.14),kit.p(13.02,y,.02),.03)
	# 활짝 밀어 둔 유리문 두 짝씩
	kit.box("gk_white",OPEN_S.position.x-.02,OPEN_S.end.x+.02,OPEN_S.end.y,OPEN_S.end.y+.09,-.03,.16)
	kit.box("hu_conc",OPEN_S.position.x,OPEN_S.end.x,FL_S-.2,FL_S+.01,-.05,.16)
	for k: Array in [[12.02,.10],[12.06,.15]]: kit.box("gk_white",k[0],k[0]+.05,FL_S,OPEN_S.end.y,k[1],k[1]+.03)
	for s: float in [1.,-1.]: kit.flank("gk_white",OPEN_S.position.x if s>0. else OPEN_S.end.x,FL_S,OPEN_S.end.y,.0,.16,s)
	# 살림집 문
	for s: float in [1.,-1.]: kit.flank("gk_white",HOME_S.position.x if s>0. else HOME_S.end.x,HOME_S.position.y,HOME_S.end.y,0.,.12,s)
	board("bw_door",HOME_S,.08)
	kit.box("hu_conc",13.75,15.1,16.2,16.64,-.50,.0)
	brow("wr_roof",13.6,15.25,19.05,.62,.16)

# --- 가게 안 ---------------------------------------------------------------
func onside(title: String,u: float,d: float,y: float,s: Vector2,face: float) -> void:      # 옆벽에 붙이는 그림
	town.face(title,kit.p(u,y+s.y,d if face>0. else d+s.x),kit.deep*face,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)

func goods_s() -> void:
	const A := 6.02
	const B := 12.58
	const TOP := 19.72
	room(A,B,FL_S,TOP,.14,IN_S,[OPEN_S],"gk_cream","gk_cream","of_plank")
	# 뒷벽의 문구 선반과 옆벽의 실내화
	board("gk_shelf",Rect2(8.75,FL_S+.12,3.55,2.35),IN_S-.02)
	kit.box("wb_pine",8.72,12.33,FL_S+.02,FL_S+.12,IN_S-.30,IN_S)
	onside("gk_hang",B-.02,1.95,FL_S+.35,Vector2(1.62,2.10),-1.)
	onside("gk_paper1",A+.02,1.2,FL_S+1.45,Vector2(.62,.87),1.)
	onside("gk_paper2",A+.02,2.0,FL_S+1.45,Vector2(.62,.87),1.)
	board("gk_paper0",Rect2(7.7,FL_S+1.35,.62,.87),IN_S-.02)
	# 빵 진열장
	kit.box("gk_white",6.40,8.36,FL_S,FL_S+.16,.42,1.02)
	board("gk_bread",Rect2(6.40,FL_S+.16,1.96,1.18),.42)
	kit.flank("gk_white",8.36,FL_S+.16,FL_S+1.34,.43,1.02,1.)
	kit.flank("gk_white",6.40,FL_S+.16,FL_S+1.34,.43,1.02,-1.)
	kit.box("gk_white",6.36,8.40,FL_S+1.34,FL_S+1.39,.38,1.04)
	kit.flat("wb_pine",6.40,8.36,.43,1.02,FL_S+.17)
	for i in 3: crate("gk_paint%d"%[2,0,1][i],"gk_paint%d"%[2,0,1][i],6.75+i*.55,FL_S+1.39,.60,.22,"",.7)
	# 과자 단지: 두 층으로 놓은 대
	kit.box("wb_pine",9.62,11.42,FL_S,FL_S+.52,.46,1.20)
	kit.box("gk_paint1",9.60,11.44,FL_S+.50,FL_S+.54,.42,1.22)
	kit.box("wb_pine",9.62,11.42,FL_S+.54,FL_S+.76,.86,1.20)
	for i in 5: jar(9.82+i*.35,FL_S+.54,.63,i%6,.128)
	for i in 5: jar(9.80+i*.355,FL_S+.76,1.03,(i+3)%6,.118)
	# 공책과 지우개를 늘어놓은 비스듬한 대
	kit.box("wb_pine",11.52,12.42,FL_S,FL_S+.58,.46,1.42)
	kit.quad("gk_top",[kit.p(11.50,FL_S+.80,1.42),kit.p(12.44,FL_S+.80,1.42),kit.p(12.44,FL_S+.60,.44),kit.p(11.50,FL_S+.60,.44)],[Vector2(0,0),Vector2(.94,0),Vector2(.94,.3125),Vector2(0,.3125)])
	# 계산대와 주인
	kit.box("gk_lap",6.22,8.15,FL_S,FL_S+.86,2.35,2.42)
	kit.flank("gk_lap",8.15,FL_S,FL_S+.86,2.35,2.90,1.)
	kit.box("wb_pine",6.18,8.20,FL_S+.86,FL_S+.91,2.28,2.92)
	kit.box("sl_grey",7.68,8.10,FL_S+.91,FL_S+1.10,2.46,2.80)      # 금전 등록기
	kit.box("ot_tin",7.72,8.06,FL_S+1.10,FL_S+1.24,2.62,2.80)
	jar(6.42,FL_S+.91,2.58,4,.09)
	jar(6.64,FL_S+.91,2.60,0,.09)
	life.later.append(["gk_owner_pack",kit.p(7.02,FL_S,3.32),-PI*.5])
	# 천장에서 늘어뜨린 비닐 공과 등
	for i in 6:
		var o: Vector3 = kit.p(8.9+i*.32,FL_S+2.12+.10*(i%2),1.7+.24*(i%3))
		stick("cf_iron",o,Vector3(o.x,TOP,o.z),.008)
		ball("gk_paint%d"%(i%3),o,.115)
	for u: float in [7.6,10.9]:
		kit.box("ot_tin",u-.62,u+.62,TOP-.16,TOP-.10,1.5,1.66)
		kit.box("cf_bulb",u-.58,u+.58,TOP-.20,TOP-.16,1.55,1.61)
	town.lamp(kit.p(9.3,FL_S+2.15,1.4),"ffe6b8",2.1,5.0)
	town.lamp(kit.p(7.4,FL_S+1.2,-.15),"ffd9a0",.7,1.9)
	town.lamp(kit.p(10.6,FL_S+1.5,.1),"ffdca8",.8,2.0)

func jar(u: float,y: float,d: float,k: int,r: float) -> void:      # 유리 단지. 뚜껑은 붉은 양철
	kit.turn("gk_jar%d"%k,kit.p(u,y,d),[[r*2.0,r*.80],[r*1.75,r],[.012,r],[.0,r*.9]],12)
	kit.turn("gk_paint0",kit.p(u,y+r*2.0,d),[[r*.42,.0],[r*.40,r*.30],[r*.30,r*.84],[.0,r*.86]],12)

func ball(title: String,o: Vector3,r: float) -> void:
	kit.turn(title,o+Vector3.DOWN*r,[[r*2.,.0],[r*1.71,r*.71],[r,r],[r*.29,r*.71],[.0,.0]],10)

# --- 문 앞에 내놓은 것 ----------------------------------------------------------
func outside_s() -> void:
	var y := FL_S-.06
	kit.box("vg_conc",APRON_S.x,APRON_S.y,15.9,y,-1.40,.0)
	kit.box("vg_conc",8.,APRON_S.y,15.9,FL_S-.24,-1.75,-1.38)
	# 얼음과자 통
	kit.box("gk_white",6.35,7.75,y+.04,y+.80,-1.00,-.36)
	board("gk_ice",Rect2(6.35,y+.05,1.40,.80),-1.012)
	kit.quad("gk_icetop",[kit.p(6.35,y+.90,-.36),kit.p(7.75,y+.90,-.36),kit.p(7.75,y+.82,-1.0),kit.p(6.35,y+.82,-1.0)],[Vector2(0,0),Vector2(1.375,0),Vector2(1.375,.625),Vector2(0,.625)])
	for u: float in [6.33,7.73]: kit.beam("gk_white",kit.p(u+.02,y+.90,-.34),kit.p(u+.02,y+.82,-1.02),.05,.05)
	# 돌려 뽑는 기계 둘과 뽑기판
	for i in 2:
		var u := 12.52+i*.44
		kit.box("gk_white",u-.17,u+.17,y,y+.34,-.42,-.10)
		kit.box("gk_paint%d"%i,u-.19,u+.19,y+.34,y+.90,-.42,-.10)
		board("gk_gacha%d"%i,Rect2(u-.19,y+.34,.38,.57),-.43)
		kit.turn("gk_paint%d"%i,kit.p(u,y+.90,-.26),[[.06,.0],[.05,.10],[.0,.17]],10)
	board("gk_lots",Rect2(12.62,y+1.12,.62,.81),-.035)
	board("gk_paper1",Rect2(5.12,y+1.05,.56,.78),-.035)
	# 긴 의자와 아이들
	var g := ground_(4.1,-.7)
	for u: float in [3.35,5.05]:
		for d: float in [-.78,-.44]: kit.box("wb_pine",u,u+.07,g-.15,g+.38,d,d+.07)
	for i in 3: kit.box("gk_paint1",3.15,5.32,g+.38,g+.42,-.84+i*.165,-.69+i*.165)
	life.later.append(["gk_boy_ice",kit.p(4.62,g,-.60),-PI*.5])
	for k: Array in [["kb_randoseru2",3.42,.24],["kb_randoseru",3.80,.24]]: crate(k[0],k[0]+"_side",k[1],g+.42,-.76,.17,"",1.05)
	life.later.append(["gk_girl_pick",kit.p(10.25,y,-.05),PI*.5])
	life.later.append(["gk_small_turn",kit.p(12.60,y,-1.02),PI*.5])
	crate("gk_bag","gk_paint2",11.92,y,-.30,.12,"",.95)
	# 세워 둔 아이들 자전거
	bike(kit.p(2.35,ground_(2.35,-.75),-.75),kit.right+kit.deep*.10,0)
	for k: Array in [[15.32,-.30],[13.60,-.32],[13.60,-.70]]: glory(kit.p(k[0],ground_(k[0],k[1]),k[1]),int(-k[1]*3.))

func bike(o: Vector3,ahead_: Vector3,k: int) -> void:      # 아이들 자전거. o 는 두 바퀴 가운데의 바닥
	var x := ahead_.normalized()
	var across := x.cross(Vector3.UP)
	var up: Vector3 = (Vector3.UP+x.cross(Vector3.UP)*.10).normalized()
	var paint := "gk_paint%d"%k
	const R := .235
	var back: Vector3 = o+up*R-x*.40
	var fore: Vector3 = o+up*R+x*.42
	for c: Vector3 in [back,fore]: wheel("cf_iron",c,x,up,R,.026,4)
	var seat: Vector3 = o+up*.60-x*.16
	var head: Vector3 = o+up*.62+x*.28
	var crank: Vector3 = o+up*.25
	for s: Array in [[seat,crank],[crank,head-up*.06],[crank,back],[back,seat-up*.08],[seat-up*.12,head]]: stick(paint,s[0],s[1],.032)
	stick(paint,fore,head+up*.10,.030)
	var grip: Vector3 = head+up*.17
	stick("ot_tin",head+up*.08,grip,.026)
	stick("cf_iron",grip-across*.20-x*.05,grip+across*.20-x*.05,.028)
	kit.beam("cf_iron",seat+up*.04-x*.10,seat+up*.05+x*.10,.11,.05)
	stick("ot_tin",back,o-across*.12-x*.42,.020)
	# 앞 바구니
	var c: Vector3 = fore+up*.32+x*.05
	kit.beam("ot_tin",c-across*.13,c+across*.13,.20,.17)
	if k!=1: kit.beam("gk_paint%d"%((k+2)%3),c+up*.10-across*.09,c+up*.10+across*.09,.13,.12)

func glory(o: Vector3,k: int) -> void:      # 이름표를 붙인 나팔꽃 화분
	kit.turn("gk_tub%d"%(k%4),o,[[.21,.0],[.21,.135],[.25,.14],[.23,.15],[.0,.115]],10)
	for i in 2:
		var part: MeshInstance3D = town.loose("gk_vine",o+Vector3.UP*.20,false)
		part.rotation.y = PI*.5*i+.4*k
		part.scale = Vector3.ONE*(.62+.06*(k%3))

# --- 학교로 오르는 길 -----------------------------------------------------------
func paint_(title: String,x0: float,x1: float,z0: float,z1: float) -> void:      # 비탈을 따라 붙는 길바닥 칠. z0 이 먼 쪽
	var s: Vector2 = town.extent(title)
	var n := maxi(1,ceili((z1-z0)/.5))
	for i in n:
		var a := lerpf(z0,z1,float(i)/n)
		var b := lerpf(z0,z1,float(i+1)/n)
		var v := []
		for q: Vector2 in [Vector2(x0,a),Vector2(x1,a),Vector2(x1,b),Vector2(x0,b)]: v.append(Vector3(q.x,soil(q.x,q.y)+.03,q.y))
		var p := s.y*float(i)/n
		var r := s.y*float(i+1)/n
		kit.quad(title,v,[Vector2(0,p),Vector2(s.x,p),Vector2(s.x,r),Vector2(0,r)])

# --- 교문으로 오르는 돌계단 --------------------------------------------------------
func stairs_s() -> void:
	var rise := (TOP_S-LOW_S)/RISE_S
	for i in RISE_S:
		var y := LOW_S+rise*(i+1)
		kit.box("mw_cope",STAIR_S.x,STAIR_S.y,y-.7,y,FOOT_S+i*RUN_S,FOOT_S+(i+1)*RUN_S+.03)
	var end := FOOT_S+RISE_S*RUN_S
	for s: float in [-1.,1.]:      # 양옆의 낮은 돌 난간
		var x: float = STAIR_S.x-.09 if s<0. else STAIR_S.y+.09
		var a: Vector3 = kit.p(x,LOW_S+.18,FOOT_S-.05)
		var b: Vector3 = kit.p(x,TOP_S+.18,end)
		kit.beam("mw_cope",a,b,.20,.12)
		for f: float in [-1.,1.]:
			var q := x+f*.08
			var v := [kit.p(q,a.y,FOOT_S-.03),kit.p(q,b.y,end),kit.p(q,17.4,end),kit.p(q,17.4,FOOT_S-.03)]
			if f>0.: v = [v[1],v[0],v[3],v[2]]
			var t := v.map(func(o: Vector3) -> Vector2: return Vector2(-o.z,24.-o.y))
			kit.quad("kh_stone",v,t)
		var line := []
		for k: float in [0.,.5,1.]: line.append(a.lerp(b,k)+Vector3.UP*.02)
		for o: Vector3 in line: stick("mw_pipe",o,o+Vector3.UP*.70,.045)
		stick("mw_pipe",line[0]+Vector3.UP*.70,line[2]+Vector3.UP*.70,.045)
	# 계단 위의 마당
	kit.flat("vg_conc",-59.8,-54.3,end,106.9,TOP_S)
	for k: Array in [[-59.8,STAIR_S.x],[STAIR_S.y,-54.3]]:
		kit.punched("kh_stone",k[0],k[1],17.6,TOP_S,end,[],TOP_S)
		kit.box("mw_cope",k[0],k[1],TOP_S-.04,TOP_S+.10,end-.04,end+.22)
	kit.flank("kh_stone",-54.3,17.6,TOP_S,end,106.9,1.)
	kit.flank("kh_stone",-59.8,19.,TOP_S,end,106.9,-1.)

func wall_s(a: Vector2,b: Vector2,low: float,high: float) -> void:
	var l := a.distance_to(b)
	kit.stand(Vector3(a.x,0.,a.y),atan2(a.y-b.y,b.x-a.x))
	kit.punched("gk_wall",0.,l,low,high,-.09,[],high)
	kit.flank("gk_wall",0.,low,high,-.09,.09,-1.)
	kit.flank("gk_wall",l,low,high,-.09,.09,1.)
	kit.box("mw_cope",-.03,l+.03,high-.02,high+.08,-.14,.14)
	kit.stand(Vector3(b.x,0.,b.y),atan2(b.y-a.y,a.x-b.x))
	kit.punched("gk_wall",0.,l,low,high,-.09,[],high)
	kit.stand(Vector3.ZERO,0.)

func gate_s() -> void:
	const G := 105.15
	for x: float in [-58.62,-55.38]:
		kit.box("gk_wall",x-.24,x+.24,TOP_S-.1,TOP_S+1.95,G-.24,G+.24)
		kit.box("mw_cope",x-.29,x+.29,TOP_S+1.95,TOP_S+2.06,G-.29,G+.29)
	board("gk_plate",Rect2(-58.80,TOP_S+.52,.345,1.38),G-.255)
	ball("cf_bulb",kit.p(-58.62,TOP_S+2.22,G),.15)
	ball("cf_bulb",kit.p(-55.38,TOP_S+2.22,G),.15)
	town.lamp(kit.p(-57.0,TOP_S+2.3,G-.6),"ffe0b0",.8,4.2)
	# 열어 둔 쇠문. 바퀴로 레일을 따라 동쪽 담 뒤로 밀려나 있다
	kit.box("cf_iron",-58.3,-52.2,TOP_S+.002,TOP_S+.02,G+.33,G+.37)
	for y: float in [.14,.62,1.30]: kit.box("gk_white",-55.6,-52.4,TOP_S+y,TOP_S+y+.05,G+.32,G+.38)
	for i in 17: kit.box("gk_white",-55.6+i*.198,-55.6+i*.198+.028,TOP_S+.14,TOP_S+1.32,G+.335,G+.365)
	for x: float in [-55.2,-52.8]: wheel("cf_iron",kit.p(x,TOP_S+.09,G+.35),Vector3.RIGHT,Vector3.UP,.07,.03,2)
	# 담: 서쪽은 짧게 꺾이고 동쪽은 그물 울타리 안쪽을 따른다
	wall_s(Vector2(-61.4,-105.3),Vector2(-58.86,-105.15),19.3,TOP_S+1.05)
	wall_s(Vector2(-55.14,-105.15),Vector2(-52.3,-104.35),19.3,TOP_S+1.05)
	wall_s(Vector2(-52.3,-104.35),Vector2(-44.6,-101.95),19.3,TOP_S+1.05)
	# 운동장 너머 교사의 벽: 큰 시계와 드나드는 문의 차양
	board("gk_clock",Rect2(-22.6,30.2,2.6,2.6),141.0)
	kit.box("gk_white",-24.6,-18.0,23.25,23.55,138.9,141.6)
	for x: float in [-24.3,-18.5]: kit.box("gk_white",x,x+.2,19.9,23.25,139.1,139.3)
	town.lamp(Vector3(-21.3,22.8,-140.2),"ffe0b0",1.2,6.)
