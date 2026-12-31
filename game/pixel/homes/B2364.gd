extends "res://pixel/homes/Lane.gd"
# 라디오 고치는 이의 집. 바닷바람에 벽이 삭을 때마다 남은 함석을 한 장씩 덧대어 색이 제각각이고, 지붕에는 직접 만든 안테나가 숲을 이룬다.
# 바다 쪽 비탈에 서서 길에서는 위층만 보인다. 문은 난간을 끊고 널다리로. 뼈대는 본편 B2364 와 B2365 를 한 채로 이은 것.
const LONG := 13.8
const TOP := 22.36
const LOW := 14.2
const DOOR := Rect2(5.30,18.75,.9,1.95)
const WINS := [Rect2(1.5,19.35,1.65,1.15),Rect2(7.2,19.55,1.65,1.15),Rect2(10.7,20.0,1.65,1.0)]

func build(village: RefCounted,_spec: Dictionary) -> void:
	start(village,Vector3(-88.7,0.,-70.42),PI+.113)
	kit.punched("mw_tin",0.,LONG,LOW,TOP,0.,WINS+[DOOR],TOP)
	for k: Array in [[0.,-1.],[LONG,1.]]: kit.flank("mw_tin",k[0],LOW,TOP,0.,4.4,k[1])
	kit.quad("mw_tin",[kit.p(LONG,TOP,4.4),kit.p(0.,TOP,4.4),kit.p(0.,LOW,4.4),kit.p(LONG,LOW,4.4)],[Vector2(0,0),Vector2(13.8,0),Vector2(13.8,8.1),Vector2(0,8.1)])
	for h: Rect2 in WINS:
		window(h,0.,2,"cf_frame","cf_beam")
		brow("hu_tinr",h.position.x-.12,h.end.x+.12,h.end.y+.28,.34,.12)
	door()
	gable("hu_tin",0.,LONG,4.4,TOP,23.3,.40,"mw_tin",.3)
	masts()
	begin("B2364_rooms")
	# 작업대 창: 라디오 더미와 낮은 등
	room(6.7,9.9,18.75,22.1,.21,2.6,[WINS[1]],"of_solid","of_lap")
	kit.box("of_plank",6.9,9.6,19.40,19.46,.35,1.1)
	kit.box("of_plank",6.9,9.6,20.30,20.34,2.1,2.5)
	for i in 5: set_(7.05+i*.50,19.46,.55+.12*(i%2),i)
	for i in 5: set_(7.05+i*.52,20.34,2.2,i+2)
	pendant(8.1,20.28,.8,22.1,"ffb45c",2.,3.4)
	room(1.1,3.7,18.75,22.1,.21,2.6,[WINS[0]],"of_room")
	drape("of_drape1",1.54,2.0,WINS[0],.19)
	drape("of_drape1",2.7,3.11,WINS[0],.19)
	town.lamp(kit.p(2.3,20.6,1.2),"ffcf98",1.,2.6)
	room(10.2,13.,18.75,22.1,.21,2.2,[WINS[2]],"of_room")
	drape("of_lace",10.74,12.3,WINS[2],.19)
	finish()

func set_(u: float,y: float,d: float,k: int) -> void:      # 라디오 한 대: 통, 스피커 천, 눈금판
	var w := .30+.05*(k%3)
	var h := .19+.04*((k*2)%3)
	kit.box(["of_plank","cf_red","sl_ivory","cf_slate"][k%4],u,u+w,y,y+h,d,d+.16)
	kit.box("of_lace",u+.02,u+w*.55,y+.03,y+h-.03,d-.006,d)
	kit.box("cf_brass",u+w*.62,u+w-.02,y+h*.55,y+h-.03,d-.006,d)
	kit.turn_flat("cf_iron",u+w*.8,y+h*.28,d-.008,.022)

func door() -> void:
	# 널다리와 여닫이문, 문 위의 등과 확성기
	var y := 18.66
	for i in 6: kit.box("of_plank",5.20+i*.17,5.355+i*.17,y+.02,y+.07,-.66,.05)
	kit.casing("cf_beam",DOOR,.0,Vector2i(1,1),.06,.14)
	board("of_door",Rect2(DOOR.position.x+.06,DOOR.position.y+.02,DOOR.size.x-.12,DOOR.size.y-.08),.06)
	for s: float in [1.,-1.]: kit.flank("cf_beam",DOOR.position.x if s>0. else DOOR.end.x,DOOR.position.y,DOOR.end.y,0.,.1,s)
	brow("hu_tinr",5.05,6.45,21.05,.55,.16)
	kit.turn("cf_bulb",kit.p(6.42,20.62,-.13),[[.13,.0],[.12,.06],[.02,.09],[.0,.0]],10)
	kit.box("cf_iron",6.41,6.43,20.72,20.76,-.13,0.)
	town.lamp(kit.p(6.42,20.45,-.4),"ffb45c",1.4,3.2)
	# 바람을 막으려 세워 둔 고장 난 텔레비전 껍데기 둘
	for k: Array in [[6.75,18.70,.50,.42],[6.80,19.12,.42,.36]]:
		kit.box("of_plank",k[0],k[0]+k[2],k[1],k[1]+k[3],-.36,-.02)
		kit.box("cf_iron",k[0]+.03,k[0]+k[2]*.72,k[1]+.05,k[1]+k[3]-.05,-.366,-.36)
		for j in 2: kit.turn_flat("of_alu",k[0]+k[2]*.86,k[1]+k[3]*(.4+.3*j),-.368,.025)
	kit.box("sl_grey",6.65,7.35,18.45,18.70,-.38,.0)
	kit.pipe("sl_grey",13.55,-.06,LOW,TOP-.05,.042)
	kit.pipe("sl_grey",4.4,-.06,LOW,TOP-.05,.042)
	# 벽을 타고 올라가는 검은 전선 세 가닥
	for i in 3: kit.beam("cf_iron",kit.p(9.15+i*.05,19.5,-.02),kit.p(9.3+i*.22,TOP-.1,-.02),.012,.012)

func masts() -> void:
	aerial(3.2,23.1,2.2,1.9)
	aerial(8.6,23.1,2.2,2.9)
	aerial(9.7,23.0,1.6,1.4)
	# 손으로 감은 고리 안테나와 긴 장대, 둘 사이의 구리줄
	for k: Array in [[6.6,3.9],[12.6,3.2]]:
		kit.box("cf_iron",k[0]-.025,k[0]+.025,22.9,22.9+k[1],2.17,2.22)
		for s: float in [-1.,1.]: kit.beam("cf_iron",kit.p(k[0],22.9+k[1]*.75,2.2),kit.p(k[0]+s*1.2,23.15,2.2),.010,.010)
	kit.beam("cf_brass",kit.p(6.6,26.7,2.2),kit.p(12.6,26.0,2.2),.012,.012)
	for i in 12:
		var a := TAU*i/12.
		var b := TAU*(i+1)/12.
		kit.beam("cf_brass",kit.p(12.6+cos(a)*.55,25.2+sin(a)*.55,2.2),kit.p(12.6+cos(b)*.55,25.2+sin(b)*.55,2.2),.018,.018)
