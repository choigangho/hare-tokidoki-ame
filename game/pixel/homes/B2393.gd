extends "res://pixel/homes/Lane.gd"
# 배를 타다 그만둔 할아버지 부부의 집. 배에 칠하고 남은 초록 페인트를 널벽에 해마다 덧칠하고, 그물 대신 빨래를 바다 쪽 난간에 넌다.
# 자리·크기·창의 높이는 본편의 뼈대. 비탈에 물려 있어 길에서는 이층 반, 아랫길에서는 삼층으로 보인다. u 는 동쪽 끝(내리막)에서 서쪽으로.
const LONG := 12.767
const WIDE := 6.884
const LOW := 9.2
const F1 := 12.15
const F2 := 15.20
const EAVE := 18.25
const RIDGE := 20.35
const DOOR := Rect2(9.55,15.20,1.65,1.95)
const UP := [Rect2(1.15,16.05,1.65,1.25),Rect2(4.55,16.05,1.65,1.25),Rect2(7.55,16.75,.62,.50)]
const DOWN := [Rect2(1.05,13.28,1.65,1.15),Rect2(4.25,13.95,1.0,.62)]

func build(village: RefCounted,_spec: Dictionary) -> void:
	start(village,Vector3(-43.296,0.,-67.92),atan2(-.186,-.9826))
	begin("b2393")
	road_side()
	entry()
	east()
	kit.flank("hu_clapg",LONG,F1,EAVE,0.,WIDE,1.)
	kit.flank("hu_grey",LONG+.04,LOW,F1+.4,-.04,WIDE,1.)
	kit.quad("hu_clapg",[kit.p(LONG,EAVE,WIDE),kit.p(0.,EAVE,WIDE),kit.p(0.,LOW,WIDE),kit.p(LONG,LOW,WIDE)],[Vector2(0,0),Vector2(LONG,0),Vector2(LONG,9),Vector2(0,9)])
	roof(kit,LONG,WIDE,EAVE,RIDGE,"sl_tileb","hu_clapg")
	aerial(3.2,RIDGE+.1,WIDE*.5,1.7)
	finish()

func road_side() -> void:
	kit.punched("hu_clapg",0.,LONG,F2-.1,EAVE,0.,UP+[DOOR],EAVE)
	kit.punched("hu_cream",0.,LONG,F1,F2-.1,0.,DOWN,EAVE)      # 아래층은 회벽
	kit.slab("hu_grey",[Vector2(-.04,F1+.55),Vector2(LONG+.04,F1+.55),Vector2(LONG+.04,LOW),Vector2(-.04,LOW)],-.04,F1+.55)
	kit.flat("hu_conc",-.04,LONG+.04,-.04,.0,F1+.55)
	kit.box("fr_white",-.05,LONG+.05,F2-.20,F2-.06,-.06,0.)      # 층 사이의 띠
	for u: float in [0.,LONG]: kit.box("fr_white",u-.07,u+.07,F2-.06,EAVE,-.035,.05)      # 흰 귀틀. 뱃전처럼 따로 칠했다
	curtained(UP[0],0.,true,2,"fr_white")
	curtained(UP[1],0.,false,2,"fr_white")
	curtained(UP[2],0.,true,1,"fr_white")
	curtained(DOWN[0],0.,true)
	curtained(DOWN[1],0.,false)
	for h: Rect2 in [UP[0],UP[1]]:
		for u: float in [h.position.x-.10,h.end.x]: kit.box("fr_white",u,u+.10,h.position.y-.10,h.end.y+.10,-.03,.01)
		for y: float in [h.position.y-.10,h.end.y]: kit.box("fr_white",h.position.x-.10,h.end.x+.10,y,y+.10,-.03,.01)
		brow(h.position.x-.25,h.end.x+.25,h.end.y+.42,0.,.5)
	brow(DOWN[0].position.x-.2,DOWN[0].end.x+.2,DOWN[0].end.y+.30,0.,.42,"hu_tin")
	# 목욕물 데우는 기계와 관, 가스통 둘: 부엌과 욕실이 내리막 쪽에 있다
	cooler(3.45,16.0)
	kit.box("sl_grey",3.05,3.55,13.05,13.75,-.26,0.)
	kit.pipe("sl_grey",3.3,-.13,13.75,14.05,.05)
	kit.pipe("sl_grey",8.75,-.07,F1,EAVE-.15,.045)
	kit.pipe("sl_grey",.25,-.07,LOW,EAVE-.15,.045)

func entry() -> void:
	for s: float in [1.,-1.]: kit.flank("hu_post",DOOR.position.x if s>0. else DOOR.end.x,DOOR.position.y,DOOR.end.y,0.,.24,s)
	kit.flat("hu_post",DOOR.position.x,DOOR.end.x,0.,.24,DOOR.end.y,true)
	kit.casing("hu_post",DOOR,.05,Vector2i.ONE,.05,.16)
	for i in 2: pic("bw_door",Rect2(DOOR.position.x+.05+i*.775,DOOR.position.y+.02,.775,DOOR.size.y-.07),.10+.04*i)
	brow(DOOR.position.x-.35,DOOR.end.x+.35,DOOR.end.y+.62,0.,.95,"sl_tileb",.34)
	kit.turn("cf_bulb",kit.p(DOOR.end.x+.22,DOOR.end.y-.12,-.12),[[.16,.0],[.16,.06],[.02,.05],[.0,.0]],8)
	town.lamp(kit.p(DOOR.end.x+.2,DOOR.end.y-.2,-.4),"ffb45c",1.2,3.2)
	pic("bw_post",Rect2(DOOR.end.x+.12,16.0,.30,.34),-.09)
	# 길에서 오르는 시멘트 디딤 셋
	for i in 3: kit.box("hu_conc",DOOR.position.x-.15+i*.03,DOOR.end.x+.15-i*.03,13.9,DOOR.position.y-.04-i*.20,-.55-i*.32,-.0 if i==0 else -.55-(i-1)*.32)
	for k: Array in [[DOOR.position.x-.32,.15,.30,0],[DOOR.position.x-.70,.13,.26,1],[DOOR.end.x+.42,.17,.34,2]]: plant(k[0],14.52,-.36,k[1],k[2],k[3],1.5)
	# 낚싯대 셋과 뜰채: 처마 밑에 뉘어 둔다
	for i in 3: kit.beam("fr_board",kit.p(5.0,15.46+i*.07,-.10-i*.02),kit.p(8.4,15.50+i*.07,-.10-i*.02),.022,.022)
	for u: float in [5.3,8.0]: kit.box("cf_iron",u-.012,u+.012,15.42,15.68,-.18,0.)

func east() -> void:      # 내리막에서 올려다보이는 박공벽. 위층에 빨래 난간
	var was_kit := kit
	kit = turned(0.,false)
	kit.zero += -kit.right*WIDE      # u 0 이 바다 쪽 끝
	var up := Rect2(2.0,F2+.05,2.4,1.95)
	var mid := Rect2(2.6,13.1,1.65,1.15)
	kit.punched("hu_clapg",0.,WIDE,F2-.1,EAVE,0.,[up],EAVE)
	kit.punched("hu_cream",0.,WIDE,F1,F2-.1,0.,[mid],EAVE)
	kit.punched("hu_grey",0.,WIDE,LOW,F1,-.04,[],F1)
	kit.flat("hu_conc",0.,WIDE,-.04,0.,F1)
	kit.box("fr_white",-.05,WIDE+.05,F2-.20,F2-.06,-.06,0.)
	curtained(up,0.,true,2,"fr_white")
	curtained(mid,0.,true)
	brow(mid.position.x-.2,mid.end.x+.2,mid.end.y+.32,0.,.42,"hu_tin")
	# 난간마루
	const A := .7
	const B := 5.7
	kit.box("cf_beam",A,B,F2-.16,F2-.04,-1.0,0.)
	for u: float in [A+.1,(A+B)*.5,B-.1]: kit.beam("cf_beam",kit.p(u,F2-1.0,0.),kit.p(u,F2-.16,-.9),.09,.09)
	for i in 22: kit.box("fr_white",A+i*(B-A-.04)/21.,A+.04+i*(B-A-.04)/21.,F2-.04,F2+.86,-.98,-.95)
	for y: float in [.06,.86]: kit.box("fr_white",A,B,F2+y-.03,F2+y+.03,-1.0,-.93)
	for u: float in [A,B]: for y: float in [.06,.86]: kit.box("fr_white",u-.03,u+.03,F2+y-.03,F2+y+.03,-.96,0.)
	kit.beam("of_alu",kit.p(A,F2+1.75,-.78),kit.p(B,F2+1.75,-.78),.035,.035)
	for u: float in [A+.15,B-.15]: kit.beam("cf_iron",kit.p(u,F2+2.15,0.),kit.p(u,F2+1.74,-.80),.03,.03)
	washing(A+.25,F2+1.72,-.78,[["bw_wash0",1.0,1.05],["bw_wash1",.8,.72],["bw_wash2",.6,.7],["bw_wash1",.8,.72]])
	kit.pipe("sl_grey",WIDE-.2,-.07,LOW,EAVE-.1,.045)
	kit = was_kit
