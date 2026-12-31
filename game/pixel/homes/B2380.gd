extends "res://pixel/homes/Lane.gd"
# 할머니, 부부, 고등학생 딸이 사는 집. 아래층은 그을린 널, 위층은 빛바랜 옥빛 회벽. 아래층은 밥 먹는 방, 부엌, 욕실, 마당으로 트인 거실.
# 위층은 부부 방, 딸 방(책상 등), 쓰지 않는 방. 이층 앞에 나무 빨래 널대. 마당 살림은 QuietHome.gd. 뼈대는 본편 B2380.
const LONG := 18.96
const F := 18.02
const MID := 21.12
const TOP := 24.32
const DOOR := Rect2(1.55,18.1,1.7,1.95)
var ups: Array = []
var lows: Array = [Rect2(4.6,18.95,1.65,1.2),Rect2(8.4,18.95,1.65,1.2),Rect2(12.2,18.95,1.65,1.2)]
const OPEN := Rect2(14.7,18.44,3.5,1.90)      # 툇마루로 트인 거실

func build(village: RefCounted,_spec: Dictionary) -> void:
	start(village,Vector3(-91.03,0.,-74.25),.2)
	for i in 5: ups.append(Rect2(1.0+i*3.79,22.0,1.65,1.25))
	kit.punched("mw_char",0.,LONG,F-.1,MID,0.,lows+[DOOR,OPEN],MID)
	kit.punched("mw_moss",0.,LONG,MID,TOP,0.,ups,TOP)
	for k: Array in [[0.,-1.],[LONG,1.]]:
		kit.flank("mw_char",k[0],F-.1,MID,0.,7.48,k[1])
		kit.flank("mw_moss",k[0],MID,TOP,0.,7.48,k[1])
	kit.box("cf_beam",-.05,LONG+.05,MID-.10,MID+.06,-.07,.02)
	kit.box("of_base",-.03,LONG+.03,F-.2,F+.2,-.05,.02)
	for i in 6: kit.box("cf_beam",i*LONG/5.-.05,i*LONG/5.+.05,MID,TOP,-.025,.02)
	for h: Rect2 in lows: window(h,0.,2,"cf_frame","cf_beam")
	for h: Rect2 in ups:
		window(h,0.,2,"of_alu","fr_side")
	sliding(DOOR,"cf_beam","cf_beam")
	parlor()
	gable("mw_tileb",0.,LONG,7.48,TOP,25.85,.55,"mw_moss")
	brow("hu_seam",1.15,3.65,20.72,.85,.25)
	outside()
	deck()
	rooms()

func outside() -> void:
	kit.turn("cf_bulb",kit.p(2.4,20.28,-.42),[[.15,.0],[.13,.07],[.02,.10],[.0,.0]],10)
	town.lamp(kit.p(2.4,20.1,-.6),"ffb45c",1.7,4.2)
	# 실외기는 두 방만. 관은 창 옆으로 올라간다
	for i: int in [0,2]:
		var u: float = ups[i].end.x+.62
		cooler(u,21.26)
		kit.beam("sl_ivory",kit.p(u+.2,21.7,-.05),kit.p(u-.25,23.4,-.05),.05,.05)
	for u: float in [3.95,11.55,18.8]: kit.pipe("sl_grey",u,-.06,F,TOP-.1,.042)
	kit.pipe("of_alu",11.75,-.05,F+.3,MID+1.5,.022)
	kit.box("ot_meter",10.95,11.20,20.05,20.39,-.12,0.)
	# 창 밖의 짧은 장대와 빨래
	for k: Array in [[4,[["of_drape1",.9,.75],["sl_ivory",.5,.6]]]]:
		var h: Rect2 = ups[k[0]]
		for u: float in [h.position.x-.1,h.end.x+.1]: kit.beam("cf_iron",kit.p(u,h.end.y+.02,0.),kit.p(u,h.end.y+.06,-.55),.02,.02)
		kit.beam("of_alu",kit.p(h.position.x-.25,h.end.y+.06,-.5),kit.p(h.end.x+.25,h.end.y+.06,-.5),.025,.025)
		washing(h.position.x-.05,h.end.y+.05,-.5,k[1])

func deck() -> void:      # 넷째 창으로 나가는 나무 빨래 널대. 뒤늦게 덧지은 것이라 나무 색이 다르다
	const A := 12.15
	const B := 14.30
	const Y := 21.45
	for u: float in [A+.06,B-.06]:
		kit.box("sl_wood",u-.05,u+.05,F-.1,Y+.95,-1.15,-1.05)
		kit.beam("sl_wood",kit.p(u,Y-.75,-1.1),kit.p(u,Y-.05,-.35),.06,.06)
	kit.box("sl_wood",A,B,Y-.14,Y-.02,-1.16,-1.06)
	for i in 8: kit.box("of_plank",A,B,Y-.02,Y+.015,-1.15+i*.145,-1.02+i*.145)
	for y: float in [.45,.90]: kit.box("sl_wood",A,B,Y+y,Y+y+.06,-1.14,-1.08)
	for i in 7: kit.box("sl_wood",A+.15+i*.275,A+.18+i*.275,Y,Y+.9,-1.125,-1.095)
	for u: float in [A+.06,B-.06]: kit.box("sl_wood",u-.03,u+.03,Y+.9,Y+1.75,-1.13,-1.07)
	kit.box("of_alu",A-.3,B+.3,Y+1.66,Y+1.69,-1.115,-1.085)
	washing(A+.2,Y+1.67,-1.1,[["bw_futon",1.4,1.0]])

func rooms() -> void:
	begin("B2380_rooms")
	# 아래층: 밥 먹는 방 둘은 이어지고, 셋째는 불 꺼진 욕실 앞, 툇마루 쪽은 거실(parlor)
	room(4.2,10.5,F,20.95,.21,3.4,[lows[0],lows[1]],"of_room")
	kit.box("of_plank",5.0,9.8,18.7,18.76,1.3,2.1)
	pendant(17.0,20.35,1.7,20.95,"ffb050",2.2,4.4)
	for u: float in [5.6,8.9]: pendant(u,20.25,1.7,20.95,"ffb050",1.9,3.8)
	for i in 5: kit.turn("ot_tin" if i%2 else "cf_white",kit.p(5.3+i*.9,18.76,1.5),[[.11,.05],[.0,.04]],8)
	room(11.9,14.2,F,20.95,.21,2.4,[lows[2]],"of_room")
	drape("of_lace",12.24,13.8,lows[2],.19)
	for i in 5:
		var h: Rect2 = ups[i]
		room(h.position.x-.6,h.end.x+.9,MID+.05,24.1,.21,3.,[h],"of_room")
		if i==0: drape("of_drape0",h.position.x+.04,h.end.x-.04,h,.19)
		if i==0: town.lamp(kit.p(h.position.x+.8,23.3,1.),"ffb45c",.9,2.4)
		if i==1: desk(h)
		if i==2: drape("of_lace",h.position.x+.04,h.position.x+.7,h,.19)
		if i==4:
			drape("of_drape1",h.position.x+.04,h.position.x+.4,h,.19)
			town.lamp(kit.p(h.position.x+.9,23.6,1.4),"dff2ff",1.5,3.)
	finish()

# 딸의 방: 창가의 책상과 스탠드, 꽂아 둔 교과서
func desk(h: Rect2) -> void:
	kit.box("of_plank",h.position.x+.1,h.end.x-.1,h.position.y-.12,h.position.y-.08,.26,.8)
	for i in 9: kit.box(["cf_red","tk_blue","pz_ivory","pz_green"][i%4],h.position.x+.18+i*.05,h.position.x+.22+i*.05,h.position.y-.08,h.position.y+.13+.03*(i%3),.34,.50)
	kit.turn("pz_green",kit.p(h.end.x-.42,h.position.y+.22,.42),[[.12,.02],[.0,.12]],10)
	kit.beam("cf_iron",kit.p(h.end.x-.30,h.position.y-.08,.46),kit.p(h.end.x-.40,h.position.y+.33,.42),.02,.02)
	town.lamp(kit.p(h.end.x-.42,h.position.y+.18,.42),"ffd9a0",1.5,2.4)

# 마당으로 트인 거실: 유리문은 양쪽으로 밀어 두었다. 다다미, 낮은 상, 장롱, 켜 둔 텔레비전
func parlor() -> void:
	for s: float in [1.,-1.]: kit.flank("cf_beam",OPEN.position.x if s>0. else OPEN.end.x,OPEN.position.y,OPEN.end.y,0.,.2,s)
	kit.flat("cf_beam",OPEN.position.x,OPEN.end.x,0.,.2,OPEN.end.y,true)
	kit.box("cf_beam",OPEN.position.x-.08,OPEN.end.x+.08,OPEN.end.y,OPEN.end.y+.10,-.04,.1)
	kit.box("of_plank",OPEN.position.x-.02,OPEN.end.x+.02,OPEN.position.y-.04,OPEN.position.y+.02,-.02,.2)
	var w := .90
	for k: Array in [[OPEN.position.x,.05],[OPEN.position.x+.07,.11],[OPEN.end.x-w,.05],[OPEN.end.x-w-.07,.11]]:
		var h := Rect2(k[0],OPEN.position.y+.02,w,OPEN.size.y-.03)
		kit.casing("cf_beam",h,k[1],Vector2i(1,3),.055,.03,.022)
		kit.box("of_plank",h.position.x+.05,h.end.x-.05,h.position.y+.05,h.position.y+.42,k[1]-.005,k[1]+.01)
	kit.box("of_plank",13.98,14.64,18.40,20.42,-.12,.0)      # 덧문 두는 두껍닫이
	for i in 5: kit.box("cf_beam",13.98+i*.155,14.0+i*.155,18.40,20.42,-.135,-.12)
	const Y := 18.46
	const D := 3.3
	kit.flat("rm_tatami",14.3,18.7,.2,D,Y)
	kit.flat("bk_ceil",14.3,18.7,.2,D,20.95,true)
	town.face("bw_room",kit.p(14.3,20.95,D),kit.right,Vector3.DOWN,Vector2(4.4,20.95-Y),Vector2.ZERO,null,Vector2i.ONE,true)
	for e: float in [1.,-1.]: kit.flank("bw_sand",14.3 if e>0. else 18.7,Y,20.95,.2,D,e)
	kit.punched("bw_sand",14.3,18.7,Y,20.95,.21,[OPEN],20.95)
	for i in 2: board("bw_fusuma%d"%i,Rect2(14.6+i*.90,Y,.90,1.80),D-.04)
	kit.box("cf_beam",14.55,16.45,Y+1.80,Y+1.87,D-.06,D-.02)
	var s: Vector2 = town.extent("bw_tansu")
	board("bw_tansu",Rect2(16.7,Y,s.x,s.y),D-.45)
	for e: float in [-1.,1.]: kit.flank("bw_dark",16.7+(s.x if e>0. else 0.),Y,Y+s.y,D-.45,D,e)
	kit.flat("bw_dark",16.7,16.7+s.x,D-.45,D,Y+s.y)
	board("bw_clock",Rect2(17.95,Y+1.35,town.extent("bw_clock").x,town.extent("bw_clock").y),D-.05)
	s = town.extent("bw_tv")
	kit.box("bw_dark",14.42,14.42+s.x+.1,Y,Y+.38,1.9,2.4)
	board("bw_tv",Rect2(14.47,Y+.38,s.x,s.y),1.92)
	kit.box("bw_dark",14.47,14.47+s.x,Y+.38,Y+.38+s.y,1.93,2.35)
	town.lamp(kit.p(15.0,Y+.8,1.5),"8fb8ff",.9,1.8)
	kit.box("bw_table",16.0,17.3,Y+.30,Y+.34,1.25,2.05)
	for u: float in [16.08,17.18]:
		for d: float in [1.32,1.94]: kit.box("bw_dark",u,u+.05,Y,Y+.30,d,d+.05)
	for i in 4: kit.turn("cf_white" if i%2 else "bw_bowl",kit.p(16.2+i*.28,Y+.34,1.5+.25*(i%2)),[[.055,.06],[.0,.03]],9)
	for u: float in [16.3,17.0]: kit.box("fy_cushion",u-.21,u+.21,Y,Y+.05,.72,1.12)
