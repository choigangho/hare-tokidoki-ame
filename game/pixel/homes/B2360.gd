extends "res://pixel/homes/Lane.gd"
# 은퇴한 배 목수의 집. 배에 칠하고 남은 청회색으로 널벽을 직접 덧칠했고, 갈아 댄 널은 그때그때 남은 칠이라 색이 다르다.
# 처마 밑에 못 버린 나무와 노 한 짝. 문은 길이 아니라 옆 돌계단으로 난다. 뼈대는 본편 B2360(본편의 이층을 단층으로 낮춤: 담 위라 이층이면 길이 어두워진다)
const LONG := 9.35
const F := 20.88
const TOP := 23.9
const LOW := 20.6
const WIDES := [Rect2(1.15,21.72,1.65,1.2),Rect2(5.9,21.72,1.65,1.2)]
const SLIT := Rect2(3.75,22.15,.85,.62)
const GATE := Rect2(2.75,20.95,1.5,1.95)

func build(village: RefCounted,_spec: Dictionary) -> void:
	start(village,Vector3(-111.62,0.,-71.22),.131)
	kit.punched("mw_ship",0.,LONG,LOW,TOP,0.,WIDES+[SLIT],TOP)
	kit.flank("mw_shipe",0.,LOW,TOP,0.,6.,-1.)
	kit.quad("mw_shipe",[kit.p(LONG,TOP,6.),kit.p(0.,TOP,6.),kit.p(0.,LOW,6.),kit.p(LONG,LOW,6.)],[Vector2(0,0),Vector2(9.3,0),Vector2(9.3,3.3),Vector2(0,3.3)])
	for u: float in [0.,LONG]: kit.box("cf_beam",u-.06,u+.06,LOW,TOP,-.03,.05)
	kit.box("of_base",-.05,LONG+.05,LOW-.2,F+.02,-.06,.1)
	for h: Rect2 in WIDES:
		window(h,0.,2,"cf_frame","cf_beam")
		kit.box("cf_beam",h.position.x-.10,h.end.x+.10,h.end.y+.02,h.end.y+.12,-.10,0.)
	window(SLIT,0.,1,"cf_frame","cf_beam")
	gable("mw_tile",0.,LONG,6.,TOP,25.55,.62,"mw_shipe")
	yard()
	east()
	begin("B2360_rooms")
	# 작업방: 벽에 걸린 연장, 낮은 작업등
	room(.7,3.3,F,23.6,.21,3.2,[WIDES[0]],"of_solid","of_lap")
	kit.box("of_plank",.9,3.1,21.5,21.58,1.2,1.9)
	for i in 6: kit.box(["cf_iron","of_plank"][i%2],1.2+i*.27,1.23+i*.27,22.3-.05*(i%3),22.75,3.1,3.14)
	kit.beam("of_plank",kit.p(1.1,21.64,1.35),kit.p(2.6,21.64,1.75),.10,.07)
	pendant(2.0,22.55,1.5,23.6,"ffb45c",1.5,3.2)
	room(5.4,8.2,F,23.6,.21,3.,[WIDES[1]],"of_room")
	drape("of_lace",5.95,7.5,WIDES[1],.19)
	town.lamp(kit.p(6.7,22.7,1.2),"ffcf98",.8,2.6)
	room(3.4,5.,F,23.6,.21,1.6,[SLIT],"of_room")
	finish()

func yard() -> void:      # 담 위의 좁은 자리에 기대어 둔 것
	for i in 7:      # 처마 밑에 눕혀 쌓은 나무. 굵기가 다르다
		var r := .05+.012*((i*5)%3)
		kit.beam(["of_plank","cf_beam","of_step"][i%3],kit.p(3.05+.1*(i%3),F+.10+.13*(i/3),-.075),kit.p(5.55-.13*(i%2),F+.10+.13*(i/3),-.075),r*2.,.10)
	# 벽에 건 노
	kit.beam("of_plank",kit.p(3.2,23.05,-.07),kit.p(5.35,23.12,-.07),.05,.05)
	kit.beam("of_plank",kit.p(5.3,23.12,-.07),kit.p(5.75,23.135,-.07),.03,.15)
	for u: float in [3.7,4.9]: kit.box("cf_iron",u,u+.03,22.98,23.10,-.10,0.)
	# 칠 깡통 셋: 벽 색이 여기서 나왔다
	for i in 3:
		kit.turn("ot_tin",kit.p(8.05+i*.24,F,-.085),[[.17,.0],[.17,.075],[.0,.075]],10)
		kit.turn(["mw_ship","sl_ivory","cf_red"][i],kit.p(8.05+i*.24,F,-.085),[[.172,.0],[.171,.066],[.165,.077],[.10,.077]],10)
	kit.pipe("sl_grey",LONG-.18,-.05,F,TOP-.1,.04)
	kit.pipe("sl_grey",.16,-.05,F,TOP-.1,.04)

func east() -> void:
	var base := kit
	kit = turned(LONG)
	kit.punched("mw_shipe",0.,6.,LOW,TOP,0.,[GATE],TOP)
	sliding(GATE,"cf_beam","cf_beam")
	brow("hu_seam",2.55,4.45,23.25,.55)
	board("ot_box",Rect2(4.42,21.95,.28,.34),-.09)
	kit.box("ot_box",4.42,4.70,21.95,22.29,-.088,0.)
	kit.turn("cf_bulb",kit.p(2.45,22.72,-.12),[[.14,.0],[.12,.07],[.02,.09],[.0,.0]],10)
	kit.box("cf_iron",2.44,2.46,22.84,22.88,-.12,0.)
	town.lamp(kit.p(2.45,22.5,-.75),"ffb45c",.9,3.4)
	kit.beam("of_plank",kit.p(.5,F,-.28),kit.p(.62,F+2.35,-.04),.16,.03)
	kit.beam("of_step",kit.p(.72,F,-.24),kit.p(.80,F+2.0,-.04),.12,.03)
	kit = base
