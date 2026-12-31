extends "res://pixel/homes/Front.gd"
# 찻집 왼쪽의 크림색 문구점(본편의 汐文堂). 세 기둥이 나온 이층 위에 뒤로 물러난 갈색 널집이 얹혔고, 문 위에 초록 차양이 있다.
# 치수는 본편의 뼈대(본편 NorthRow.gd, Corner.gd), 생김은 원본 사진 N305·N307 을 따른다.
const ZERO := Vector3(-94.94,0.,-29.61)
const WAY := .179
const LONG := 6.34
const TOP := 6.75
const LOW := -.6
const WALL := .22
const BACK := 5.6
const UPPERS := [Rect2(1.18,4.85,1.45,1.2),Rect2(3.90,4.85,1.45,1.2)]
const SHOP := Rect2(1.30,1.0,1.55,1.86)
const SHOW := Rect2(3.86,1.45,1.45,1.3)
const HIGH := [Rect2(.70,7.05,1.15,1.12),Rect2(1.90,7.05,1.15,1.12),Rect2(3.10,7.05,1.15,1.12),Rect2(4.30,7.05,1.15,1.12)]

func build(village: RefCounted,_spec: Dictionary) -> void:
	start(village,ZERO,WAY)
	kit.punched("fr_cream",0.,LONG,LOW,TOP,WALL,UPPERS+[SHOP,SHOW],TOP)
	kit.flank("fr_side",0.,LOW,TOP,WALL,BACK,-1.)
	kit.flank("fr_side",LONG,LOW,TOP,WALL,BACK,1.)
	for k: Array in [[-.02,1.08],[2.92,3.58],[5.60,LONG+.02]]:      # 앞으로 나온 기둥
		kit.slab("fr_cream",[Vector2(k[0],TOP),Vector2(k[1],TOP),Vector2(k[1],3.62),Vector2(k[0],3.62)],0.,TOP)
		kit.flank("fr_cream",k[0],3.62,TOP,0.,WALL,-1.)
		kit.flank("fr_cream",k[1],3.62,TOP,0.,WALL,1.)
		kit.flat("fr_cream",k[0],k[1],0.,WALL,3.62,true)
		kit.box("of_step",k[0]-.03,k[1]+.03,TOP,TOP+.08,-.04,WALL)
	kit.box("of_step",-.02,LONG+.02,3.56,3.64,-.03,WALL)
	for h: Rect2 in UPPERS: window(h,WALL,2,"of_alu","fr_cream")
	window(SHOP,WALL,2,"cf_frame","fr_cream")
	window(SHOW,WALL,3,"cf_frame","fr_cream")
	front()
	crown()
	side()
	rooms()

func foot(u: float) -> float: return .60+.055*u
func front() -> void:
	# 초록 차양: 천과 글자 든 앞단
	const A := 1.12
	const B := 3.52
	kit.quad("fr_awn",[kit.p(A,3.46,WALL),kit.p(B,3.46,WALL),kit.p(B,3.12,-.95),kit.p(A,3.12,-.95)],[Vector2(0,0),Vector2(2.4,0),Vector2(2.4,1.22),Vector2(0,1.22)])
	kit.quad("fr_awn",[kit.p(B,3.45,WALL),kit.p(A,3.45,WALL),kit.p(A,3.11,-.95),kit.p(B,3.11,-.95)],[Vector2(0,0),Vector2(2.4,0),Vector2(2.4,1.22),Vector2(0,1.22)])
	board("fr_brim",Rect2(A,2.90,B-A,.22),-.955)
	for u: float in [A,B]: kit.beam("cf_iron",kit.p(u,2.94,-.94),kit.p(u,3.05,WALL),.025,.025)
	# 세로 간판
	board("fr_sign",Rect2(5.86,4.35,.42,1.75),-.36)
	kit.box("sl_ivory",5.86,6.28,4.35,6.10,-.355,-.25)
	for y: float in [4.6,5.85]: kit.box("cf_iron",6.05,6.09,y,y+.04,-.25,0.)
	town.lamp(kit.p(6.0,5.2,-.8),"e8f0ff",.7,2.2)
	# 바닥과 앞에 내놓은 것: 공책 매대, 우산꽂이, 큰 나무 화분
	apron(-.3,LONG+2.2,-1.5,foot)
	kit.box("of_base",-.02,LONG+.02,LOW,.96,-.34,WALL)
	kit.box("of_step",1.2,3.0,.4,1.0,-.40,WALL)
	kit.box("of_step",1.35,2.85,.4,.83,-.75,-.40)
	kit.box("of_plank",3.9,5.3,.6,1.27,-.62,-.10)
	for i in 4:
		for j in 3+i%2: kit.box(["cf_red","bk_paper","of_drape1","ot_pot_glaze"][(i+j)%4],3.98+i*.33,4.24+i*.33,1.27+j*.035,1.302+j*.035,-.56,-.2)
	kit.turn("ot_tin",kit.p(3.22,.96,-.12),[[.5,.13],[.0,.12]],10)
	for i in 3: kit.beam(["of_drape1","cf_red","cf_slate"][i],kit.p(3.17+i*.05,1.0,-.12),kit.p(3.12+i*.09,1.78,-.08),.045,.045)
	kit.box("cf_beam",-.05,1.05,.5,1.05,-.95,-.35)
	leaves(kit.p(.30,1.07,-.65),.26,1,3.,70)
	leaves(kit.p(.72,1.07,-.65),.24,1,2.6,60)
	leaves(kit.p(.5,1.05,-.8),.4,0,1.,34)
	kit.pipe("sl_grey",LONG-.1,WALL-.06,.3,3.56,.045)
	cooler(5.85,3.75,WALL-.2)

# 뒤로 물러난 갈색 널집과 낮은 기와지붕
func crown() -> void:
	const D := .55
	const HI := 8.42
	kit.flat("hu_conc",0.,LONG,0.,D+.1,TOP)
	kit.punched("fr_board",.32,LONG,TOP-.1,HI,D,HIGH,HI)
	kit.flank("fr_board",.32,TOP-.6,HI,D,BACK,-1.)
	kit.flank("fr_board",LONG,TOP-.6,HI,D,BACK,1.)
	for h: Rect2 in HIGH: window(h,D,2,"cf_frame","fr_board")
	for u: float in [.32,LONG]: kit.box("cf_beam",u-.07,u+.07,TOP,HI,D-.04,D+.06)
	kit.box("cf_beam",.3,LONG,6.92,6.98,D-.05,D)
	# 처마가 깊은 맞배지붕. 서까래가 드러난다
	const A := -.10
	const B := 6.80
	const MID := 3.1
	const PEAK := 9.75
	for s: float in [-1.,1.]:
		var e := MID+s*3.35
		var long := Vector2(3.35,PEAK-HI).length()
		var q := [kit.p(A,PEAK,MID),kit.p(B,PEAK,MID),kit.p(B,HI,e),kit.p(A,HI,e)]
		if s>0.: q = [q[1],q[0],q[3],q[2]]
		kit.quad("hu_tile",q,[Vector2(0,0),Vector2(B-A,0),Vector2(B-A,long),Vector2(0,long)])
		var v := q.map(func(x: Vector3) -> Vector3: return x-Vector3.UP*.14)
		kit.quad("of_plank",[v[3],v[2],v[1],v[0]],[Vector2(0,0),Vector2(B-A,0),Vector2(B-A,long),Vector2(0,long)])
		kit.box("cf_frame",A,B,HI-.15,HI,e-.02,e+.02)
		kit.box("ot_tin",A,B,HI-.12,HI-.02,e+s*.05-.05,e+s*.05+.05)
		for g: float in [A,B]: kit.beam("cf_frame",kit.p(g,HI-.08,e),kit.p(g,PEAK-.08,MID),.05,.19)
	for i in 10: kit.beam("cf_beam",kit.p(.1+i*.7,HI-.13,-.2),kit.p(.1+i*.7,HI+.14,D),.07,.09)
	for g: float in [.32,LONG]:
		var f: float = -1. if g<1. else 1.
		var t := [kit.p(g,PEAK-.15,MID),kit.p(g,HI,D),kit.p(g,HI,BACK)]
		if f<0.: t = [t[0],t[2],t[1]]
		kit._tri("fr_board",t,[Vector2(2.5,0),Vector2(5. if f>0. else 0.,1.3),Vector2(0. if f>0. else 5.,1.3)],kit.right*f)
	kit.box("hu_post",A-.04,B+.04,PEAK-.05,PEAK+.16,MID-.15,MID+.15)
	# 난간에 넌 이불과 화분
	kit.box("cf_iron",.4,LONG,TOP+.46,TOP+.49,.10,.13)
	for i in 21: kit.box("cf_iron",.4+i*.297,.416+i*.297,TOP,TOP+.47,.105,.121)
	for k: Array in [[.8,1.0,"of_drape1"],[3.4,1.1,"sl_ivory"]]:
		kit.box(k[2],k[0],k[0]+k[1],TOP+.02,TOP+.52,.05,.18)
	for i in 3: plant(4.9+i*.42,TOP,.32,.12,.2,i,1.2)
	aerial(5.6,PEAK,MID,1.7)

func side() -> void:
	var base := kit
	kit = turned(LONG)
	for h: Rect2 in [Rect2(.9,4.9,1.1,1.1),Rect2(2.6,5.2,.8,.7)]:
		board("of_shop" if h.size.x>1. else "of_lace",h,-.012)
		kit.casing("of_alu",h,-.04,Vector2i(2 if h.size.x>1. else 1,1),.05,.1)
		kit.box("of_alu",h.position.x-.06,h.end.x+.06,h.position.y-.05,h.position.y,-.12,0.)
	kit = base

func rooms() -> void:
	begin("B2388_rooms")
	# 형광등을 켠 문구점
	room(.9,5.7,1.0,3.3,WALL+.21,3.2,[SHOP,SHOW],"fr_shelf","sl_ivory","of_step")
	for u: float in [2.0,4.4]:
		kit.box("sl_ivory",u-.6,u+.6,3.16,3.22,1.3,1.42)
		town.lamp(kit.p(u,2.9,1.4),"dff2ff",1.7,3.8)
	kit.box("of_plank",3.7,5.4,1.0,1.5,.62,1.1)
	for i in 5: kit.box(["cf_red","of_drape1","bk_paper","ot_pot_glaze","cf_slate"][i],3.86+i*.29,4.06+i*.29,1.5,1.6+.1*(i%3),.68,.98)
	# 이층: 왼쪽은 텔레비전 빛, 오른쪽은 커튼을 친 방
	room(.7,2.85,4.2,6.4,WALL+.21,2.4,[UPPERS[0]],"of_room")
	town.lamp(kit.p(1.5,5.0,1.4),"7fb0ff",1.5,2.8)
	drape("of_drape0",1.22,1.6,UPPERS[0],WALL+.18)
	room(3.5,5.7,4.2,6.4,WALL+.21,2.4,[UPPERS[1]],"of_room")
	drape("of_drape1",3.92,4.6,UPPERS[1],WALL+.18)
	drape("of_drape1",4.75,5.33,UPPERS[1],WALL+.18)
	town.lamp(kit.p(4.6,5.8,1.2),"ffcf98",.55,2.4)
	# 맨 위층: 두 칸만 켜짐
	room(.5,6.2,6.8,8.4,.76,3.2,HIGH,"of_room","fr_board")
	for i in 4:
		drape("of_lace" if i==1 or i==2 else "of_drape0",HIGH[i].position.x+.04,HIGH[i].end.x-(.5 if i==1 else .04),HIGH[i],.73)
	pendant(2.6,7.75,1.8,8.4,"ff9e4a",1.6,2.8)
	finish()
