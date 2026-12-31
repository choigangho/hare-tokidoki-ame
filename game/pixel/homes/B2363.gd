extends "res://pixel/homes/Lane.gd"
# 꽃 기르는 할머니의 집. 크림색 회벽은 해마다 닦고, 문 앞 단과 담 위에 수국 화분을 늘어놓는다. 화분은 물 주기 좋은 문 곁에 많고 멀수록 적다.
# 뼈대는 본편 B2363. 문은 길에서 도랑 위 돌판을 건너 네 단.
const LONG := 6.85
const F := 19.67
const TOP := 25.84
const UPS := [Rect2(.75,23.84,1.65,1.2),Rect2(4.4,23.84,1.65,1.2)]
const LOWW := Rect2(4.1,20.84,1.65,1.2)
const DOOR := Rect2(1.78,19.74,1.5,1.95)

func build(village: RefCounted,_spec: Dictionary) -> void:
	start(village,Vector3(-100.4,0.,-73.05),.085)
	kit.punched("mw_cream",0.,LONG,F-.05,TOP,0.,UPS+[LOWW,DOOR],TOP)
	for k: Array in [[0.,-1.],[LONG,1.]]: kit.flank("mw_creams",k[0],F-.05,TOP,0.,5.6,k[1])
	kit.quad("mw_creams",[kit.p(LONG,TOP,5.6),kit.p(0.,TOP,5.6),kit.p(0.,F,5.6),kit.p(LONG,F,5.6)],[Vector2(0,0),Vector2(6.8,0),Vector2(6.8,6.2),Vector2(0,6.2)])
	kit.box("of_base",-.03,LONG+.03,F-.1,F+.26,-.035,0.)
	for u: float in [0.,LONG]: kit.box("cf_beam",u-.055,u+.055,F,TOP,-.02,.06)      # 회벽 사이로 드러난 기둥
	kit.box("cf_beam",0.,LONG,22.98,23.12,-.025,.02)
	for h: Rect2 in UPS:
		window(h,0.,2,"of_alu","fr_cream")
		kit.box("of_alu",h.position.x-.04,h.end.x+.04,h.position.y+.38,h.position.y+.405,-.20,-.18)      # 이층 창의 낮은 난간
		for i in 12: kit.box("of_alu",h.position.x-.02+i*.153,h.position.x-.006+i*.153,h.position.y-.03,h.position.y+.38,-.196,-.184)
		kit.box("of_alu",h.position.x-.04,h.end.x+.04,h.position.y-.05,h.position.y-.02,-.20,0.)
	window(LOWW,0.,2,"cf_frame","fr_cream")
	sliding(DOOR,"cf_beam","fr_cream")
	brow("mw_tile",-.15,LONG+.15,22.92,.75,.30)
	gable("mw_tile",0.,LONG,5.6,TOP,27.1,.60,"mw_creams")
	kit.pipe("sl_grey",LONG-.14,-.055,F,TOP-.1,.038)
	kit.turn("cf_bulb",kit.p(3.55,21.95,-.14),[[.16,.0],[.15,.05],[.13,.11],[.02,.13],[.0,.0]],10)
	kit.box("cf_iron",3.54,3.56,22.05,22.09,-.14,0.)
	town.lamp(kit.p(3.55,21.6,-.7),"ffc27a",1.0,3.8)
	kit.box("ot_box",3.42,3.66,20.95,21.25,-.09,0.)
	porch()
	begin("B2363_rooms")
	room(.4,2.9,22.9,25.6,.21,2.8,[UPS[0]],"of_room")
	drape("of_drape1",.8,1.35,UPS[0],.19)
	drape("of_drape1",1.95,2.36,UPS[0],.19)
	pendant(1.6,24.9,1.6,25.6,"ffb45c",1.3,2.8)
	room(3.9,6.5,22.9,25.6,.21,2.8,[UPS[1]],"of_room")
	drape("of_lace",4.44,6.0,UPS[1],.19)
	room(3.7,6.4,F,22.4,.21,3.,[LOWW],"of_room")
	pendant(4.9,21.65,1.5,22.4,"ffa850",1.6,3.2)
	for i in 3: plant(4.35+i*.5,20.86,.30,.07,.10,i,1.)
	finish()

func porch() -> void:
	# 문 앞 네 단. 길은 18.97, 문턱은 19.67
	for i in 3: kit.box("mw_cope",1.72,3.08,18.6,19.67-.175*(i+1),-.12-.27*(i+1),-.12-.27*i)
	kit.box("mw_cope",1.62,3.3,18.8,19.67,-.12,.05)
	var blue := "ot_fl_blue"
	var red := "ot_fl_pink"
	var purple := "ot_fl_violet"
	# 문 왼쪽 단: 큰 것 둘. 오른쪽: 문에서 멀어질수록 작고 뜸하다
	pot(1.28,19.62,-.27,.21,0,blue,7)
	pot(.72,19.62,-.24,.17,1,purple,5)
	pot(.28,19.62,-.27,.13,2,blue,2)
	pot(3.42,19.62,-.24,.19,1,red,6)
	pot(3.86,19.62,-.30,.16,3,blue,4)
	pot(4.35,19.62,-.22,.15,0,purple,3)
	pot(5.2,19.62,-.26,.13,2,blue,1)
	pot(3.2,19.15,-.52,.12,0,purple,3)
	# 물뿌리개와 수도
	kit.pipe("of_alu",6.35,-.08,19.6,20.35,.018)
	kit.beam("cf_brass",kit.p(6.35,20.30,-.08),kit.p(6.35,20.27,-.20),.028,.028)
	kit.turn("ot_en_blue",kit.p(6.05,19.62,-.26),[[.24,.0],[.24,.07],[.20,.10],[.0,.11]],12)
	kit.beam("ot_en_blue",kit.p(5.96,19.70,-.26),kit.p(5.72,19.90,-.26),.03,.03)
