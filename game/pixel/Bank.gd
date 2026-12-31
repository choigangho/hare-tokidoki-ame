extends RefCounted
# 신용금고의 창과 현관. 벽을 뚫어 두꺼운 창틀을 끼우고 그 뒤에 불 켜진 창구를 둔다. Outer.gd 의 bank() 가 부른다.
# 자리는 Kit 의 좌표다: u 는 현관 쪽 벽 모서리(x -37.4)에서 오른쪽(서쪽)으로.
const EAST := -37.4
const FACE := 5.47       # 물러난 벽의 z
const LONG := 13.1
var town: Control
var plaza: RefCounted
var kit: RefCounted
var lows: Array[Rect2] = []
var highs: Array[Rect2] = []
const DOOR := Rect2(1.10,.46,3.20,2.56)

func build(plaza_in: RefCounted) -> void:
	plaza = plaza_in
	town = plaza.town
	kit = load("res://pixel/Kit.gd").new().at(plaza,Vector3(EAST,0,FACE),Vector3.LEFT)
	for i in 3: lows.append(Rect2(5.08+i*2.35,1.0,1.94,2.31))
	for i in 6: highs.append(Rect2(.15+i*2.1,3.95,1.60,1.35))
	kit.punched("ot_tile",0.,LONG,.46,5.58,0.,lows+highs+[DOOR],5.58)
	for h: Rect2 in lows+highs+[DOOR]: reveal(h)
	for h: Rect2 in lows: window(h,true)
	for h: Rect2 in highs: window(h,false)
	entrance()

# 벽 두께
func reveal(h: Rect2) -> void:
	kit.flank("ot_tile",h.position.x,h.position.y,h.end.y,0.,.26,1.)
	kit.flank("ot_tile",h.end.x,h.position.y,h.end.y,0.,.26,-1.)
	kit.flat("ot_tile",h.position.x,h.end.x,0.,.26,h.end.y,true)
	kit.flat("ot_tile",h.position.x,h.end.x,0.,.26,h.position.y)

func window(h: Rect2,low: bool) -> void:
	kit.casing("ot_bronze",h,.12,Vector2i(1,1),.07,.12)
	var half := (h.size.x-.14)*.5
	for i in 2: kit.casing("ot_bronze",Rect2(h.position.x+.07+i*(half-.015),h.position.y+.07,half+.03,h.size.y-.14),.13+i*.035,Vector2i(1,1),.042,.032)
	if low: kit.box("ot_bronze",h.position.x+.07,h.end.x-.07,h.position.y+.62,h.position.y+.665,.09,.15)
	kit.box("ot_granite",h.position.x-.10,h.end.x+.10,h.position.y-.10,h.position.y,-.13,.26)
	kit.box("ot_bronze",h.position.x-.06,h.end.x+.06,h.end.y,h.end.y+.05,-.12,.02)

# 유리문 두 짝과 양옆의 붙박이 유리
func entrance() -> void:
	kit.casing("ot_bronze",DOOR,.12,Vector2i(1,1),.08,.16)
	kit.box("ot_bronze",DOOR.position.x,DOOR.end.x,2.52,2.60,.04,.20)
	for i in 4:
		var w := (DOOR.size.x-.16)/4.
		var u := DOOR.position.x+.08+i*w
		kit.casing("ot_bronze",Rect2(u,.48,w,2.04),.12 if i in [0,3] else .17,Vector2i(1,1),.045,.045)
	for s: float in [-1.,1.]:
		var u := DOOR.get_center().x+s*.11
		plaza.pole("cf_brass",kit.p(u,1.05,.09),kit.p(u,1.75,.09),.014,8)
		for y: float in [1.1,1.7]: plaza.pole("cf_brass",kit.p(u,y,.09),kit.p(u,y,.17),.009,6)
	kit.box("cf_iron",DOOR.position.x+.5,DOOR.end.x-.5,.455,.475,-.62,-.06)

# ---- 안
func room() -> void:
	var was: Array = [town.stage,town.bins]
	var home := Node3D.new()
	home.name = "BankRoom"
	town.street.add_child(home)
	town.stage = home
	town.bins = {}
	const A := .28
	const B := 3.6
	# 1층: 대기석, 창구, 번호등
	kit.flat("bk_floor",0.,LONG,A,B,.46)
	kit.flat("bk_ceil",0.,LONG,A,B,3.6,true)
	kit.flank("bk_wall",0.,.46,3.6,A,B,1.)
	kit.flank("bk_wall",LONG,.46,3.6,A,B,-1.)
	kit.punched("bk_wall",0.,LONG,.46,3.6,A,lows+[DOOR],3.6)
	town.face("bk_back",kit.p(0.,3.6,B),kit.right,Vector3.DOWN,Vector2(LONG,3.14))
	kit.box("cf_slat",.6,LONG-.4,.46,1.42,2.3,2.7)
	kit.box("cf_beam",.5,LONG-.3,1.42,1.48,2.14,2.76)
	for i in 6:
		var u := 1.6+i*2.
		kit.box("cf_frame",u-.92,u-.88,1.48,2.05,2.2,2.6)
		kit.box("cf_iron",u-.30,u+.30,2.56,2.80,2.28,2.34)
		kit.card("bk_no%d"%i,u,2.585,2.27)
		for x: float in [-.2,.2]: plaza.pole("cf_iron",kit.p(u+x,2.8,2.31),kit.p(u+x,3.6,2.31),.008,5)
		kit.box("bk_paper",u-.42,u-.14,1.48,1.53,2.3,2.5)
		kit.box("cf_iron",u+.12,u+.46,1.52,1.78,2.42,2.46)
	for u: float in [5.9,8.3,10.6]:      # 대기석
		kit.box("cf_velvet",u-.75,u+.75,.84,.94,.85,1.30)
		kit.box("cf_velvet",u-.75,u+.75,.98,1.30,.78,.86)
		for q: float in [-.65,.65]: kit.box("cf_iron",u+q-.02,u+q+.02,.46,.84,.9,1.25)
	for i in 5: kit.box("cf_bulb",1.0+i*2.5,2.4+i*2.5,3.55,3.59,1.3,1.42)
	for u: float in [1.3,4.7,8.1,11.5]: town.lamp(kit.p(u,2.9,1.5),"ffd9a0",1.7,4.2)
	for h: Rect2 in lows: blind(h,.95,int(h.position.x*3.)%2)
	# 2층: 사무실. 발과 책장, 천장등
	kit.flat("bk_floor",0.,LONG,A,2.6,3.68)
	kit.flat("bk_ceil",0.,LONG,A,2.6,5.55,true)
	kit.punched("bk_wall",0.,LONG,3.68,5.55,A,highs,5.55)
	town.face("bk_files",kit.p(0.,5.55,2.6),kit.right,Vector3.DOWN,Vector2(LONG,1.87))
	for i in 6:
		kit.box("cf_bulb",.45+i*2.1,1.55+i*2.1,5.50,5.54,1.0,1.10)
		if i%3!=1: town.lamp(kit.p(1.0+i*2.1,5.0,1.2),"ffd296",1.1,2.7)
	for i in 6: blind(highs[i],[.35,.62,.25,.5,.2,.7][i],i%2)
	town.pack()
	for h: Rect2 in lows+highs+[DOOR]: kit.glass([Vector2(h.position.x,h.end.y),h.end,Vector2(h.end.x,h.position.y),h.position],.14,home)
	town.stage = was[0]
	town.bins = was[1]

# 세로 발. 창 절반만 가리고 날마다 조금씩 돌아가 있다
func blind(h: Rect2,long: float,side: int) -> void:
	var u0 := h.position.x+.08+side*h.size.x*.5
	var top := h.end.y-.07
	kit.box("ot_bronze",h.position.x+.05,h.end.x-.05,top-.04,top,.30,.36)
	for i in 8:
		var u := u0+(i+.5)*(h.size.x*.5-.10)/8.
		var low := top-long*(h.size.y-.2)
		plaza.quad("bk_blind",[kit.p(u-.04,top-.04,.30),kit.p(u+.04,top-.04,.36),kit.p(u+.04,low,.36),kit.p(u-.04,low,.30)],[Vector2(i*.1,0),Vector2(i*.1+.09,0),Vector2(i*.1+.09,top-low),Vector2(i*.1,top-low)])
