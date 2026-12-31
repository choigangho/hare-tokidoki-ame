extends "res://pixel/homes/Lane.gd"
# 조선소 하숙집. 아래층은 그을린 널, 위층은 빛바랜 옥빛 회벽. 위층 방 다섯은 사는 사람이 달라 창마다 사정이 다르다(커튼, 텔레비전, 빈방, 빨래).
# 마당에 나무 빨래 널대, 문 곁에 우편함 다섯과 작업화. 뼈대는 본편 B2380.
const LONG := 18.96
const F := 18.02
const MID := 21.12
const TOP := 24.32
const DOOR := Rect2(1.55,18.1,1.7,1.95)
var ups: Array = []
var lows: Array = [Rect2(4.6,18.95,1.65,1.2),Rect2(8.4,18.95,1.65,1.2),Rect2(12.2,18.95,1.65,1.2),Rect2(16.2,18.95,1.65,1.2)]

func build(village: RefCounted,_spec: Dictionary) -> void:
	start(village,Vector3(-91.03,0.,-74.25),.2)
	for i in 5: ups.append(Rect2(1.0+i*3.79,22.0,1.65,1.25))
	kit.punched("mw_char",0.,LONG,F-.1,MID,0.,lows+[DOOR],MID)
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
	gable("mw_tileb",0.,LONG,7.48,TOP,25.85,.55,"mw_moss")
	brow("hu_seam",1.15,3.65,20.72,.85,.25)
	outside()
	deck()
	rooms()

func outside() -> void:
	# 문 둘레: 등, 우편함 다섯, 작업화, 긴 의자
	kit.turn("cf_bulb",kit.p(2.4,20.28,-.42),[[.15,.0],[.13,.07],[.02,.10],[.0,.0]],10)
	town.lamp(kit.p(2.4,20.1,-.6),"ffb45c",1.7,4.2)
	for i in 5:
		var u := 3.52+(i%3)*.29
		var y := 19.25-(i/3)*.24
		kit.box("ot_box" if i!=3 else "ot_en_blue",u,u+.26,y,y+.20,-.13,0.)
		kit.box("cf_iron",u+.04,u+.22,y+.135,y+.15,-.134,-.12)
	for i in 4:
		for j in 2:
			var u := .62+i*.21+j*.085
			kit.box("cf_iron" if i%2 else "of_plank",u,u+.07,F,F+.07,-.36,-.12)
			kit.box("cf_iron" if i%2 else "of_plank",u,u+.07,F+.07,F+.20,-.21,-.12)
	kit.box("of_plank",6.7,8.1,F+.38,F+.42,-.42,-.08)
	for u: float in [6.8,7.96]: kit.box("cf_beam",u,u+.05,F,F+.38,-.38,-.12)
	kit.turn("ot_tin",kit.p(7.8,F+.42,-.25),[[.09,.0],[.09,.055],[.0,.05]],10)      # 재떨이 깡통
	# 실외기는 세 방만. 관은 창 옆으로 올라간다
	for i: int in [0,2,3]:
		var u: float = ups[i].end.x+.62
		cooler(u,21.26)
		kit.beam("sl_ivory",kit.p(u+.2,21.7,-.05),kit.p(u-.25,23.4,-.05),.05,.05)
	for u: float in [3.95,11.55,18.8]: kit.pipe("sl_grey",u,-.06,F,TOP-.1,.042)
	kit.pipe("of_alu",11.75,-.05,F+.3,MID+1.5,.022)
	for i in 5: kit.box("ot_meter",10.35+(i%3)*.33,10.60+(i%3)*.33,19.75-(i/3)*.42,20.09-(i/3)*.42,-.12,0.)      # 방마다 하나씩 전기 계량기
	# 창 밖의 짧은 장대와 빨래: 조선소 작업복
	for k: Array in [[1,[["cf_slate",.55,.72],["sl_ivory",.42,.55],["cf_slate",.40,.80]]],[4,[["of_drape1",.9,.75],["sl_ivory",.5,.6]]]]:
		var h: Rect2 = ups[k[0]]
		for u: float in [h.position.x-.1,h.end.x+.1]: kit.beam("cf_iron",kit.p(u,h.end.y+.02,0.),kit.p(u,h.end.y+.06,-.55),.02,.02)
		kit.beam("of_alu",kit.p(h.position.x-.25,h.end.y+.06,-.5),kit.p(h.end.x+.25,h.end.y+.06,-.5),.025,.025)
		washing(h.position.x-.05,h.end.y+.05,-.5,k[1])

func deck() -> void:      # 이층 동쪽 앞의 나무 빨래 널대. 뒤늦게 덧지은 것이라 나무 색이 다르다
	const A := 13.55
	const B := 16.05
	const Y := 21.45
	for u: float in [A+.06,B-.06]:
		kit.box("of_step",u-.05,u+.05,F-.1,Y+.95,-1.15,-1.05)
		kit.beam("of_step",kit.p(u,Y-.75,-1.1),kit.p(u,Y-.05,-.35),.06,.06)
	kit.box("of_step",A,B,Y-.14,Y-.02,-1.16,-1.06)
	for i in 8: kit.box("of_plank",A,B,Y-.02,Y+.015,-1.15+i*.145,-1.02+i*.145)
	for y: float in [.45,.90]: kit.box("of_step",A,B,Y+y,Y+y+.06,-1.14,-1.08)
	for i in 9: kit.box("of_step",A+.15+i*.275,A+.18+i*.275,Y,Y+.9,-1.125,-1.095)
	for u: float in [A+.06,B-.06]: kit.box("of_step",u-.03,u+.03,Y+.9,Y+1.75,-1.13,-1.07)
	kit.box("of_alu",A-.3,B+.3,Y+1.66,Y+1.69,-1.115,-1.085)
	washing(A+.2,Y+1.67,-1.1,[["sl_ivory",.6,.85],["cf_slate",.5,.7],["ot_en_blue",.36,.5],["sl_ivory",.55,.8]])

func rooms() -> void:
	begin("B2380_rooms")
	# 아래층: 밥 먹는 방 둘은 이어지고, 셋째는 불 꺼진 욕실 앞, 넷째는 주인 방
	room(4.2,10.5,F,20.95,.21,3.4,[lows[0],lows[1]],"of_room")
	kit.box("of_plank",5.0,9.8,18.7,18.76,1.3,2.1)
	for u: float in [5.6,8.9]: pendant(u,20.25,1.7,20.95,"ffb050",1.9,3.8)
	for i in 5: kit.turn("ot_tin" if i%2 else "cf_white",kit.p(5.3+i*.9,18.76,1.5),[[.11,.05],[.0,.04]],8)
	room(11.9,14.2,F,20.95,.21,2.4,[lows[2]],"of_room")
	drape("of_lace",12.24,13.8,lows[2],.19)
	room(15.8,18.4,F,20.95,.21,2.8,[lows[3]],"of_room")
	drape("of_drape0",16.24,16.8,lows[3],.19)
	town.lamp(kit.p(17.2,20.4,1.4),"ffcf98",1.1,2.8)
	for i in 5:
		var h: Rect2 = ups[i]
		room(h.position.x-.6,h.end.x+.9,MID+.05,24.1,.21,3.,[h],"of_room")
		if i==0: drape("of_drape0",h.position.x+.04,h.end.x-.04,h,.19)
		if i==0: town.lamp(kit.p(h.position.x+.8,23.3,1.),"ffb45c",.9,2.4)
		if i==1: pendant(h.position.x+.9,23.0,1.5,24.1,"ffb45c",1.6,3.)
		if i==2: town.lamp(kit.p(h.position.x+.9,22.3,1.7),"7fb0ff",1.7,3.)      # 텔레비전
		if i==2: drape("of_lace",h.position.x+.04,h.position.x+.7,h,.19)
		if i==4:
			drape("of_drape1",h.position.x+.04,h.position.x+.4,h,.19)
			town.lamp(kit.p(h.position.x+.9,23.6,1.4),"dff2ff",1.5,3.)
	finish()
