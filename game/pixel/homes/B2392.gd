extends "res://pixel/homes/Front.gd"
# 철길 옆 흰 이층 찻집(본편의 風待ち茶房). 아래층은 셔터를 반쯤 올린 가게 입구, 위층은 파란 덧창이 달린 찻집, 동쪽에 낮은 별채.
# 치수는 본편의 뼈대(본편 RailGarden.gd, BendService.gd), 생김은 원본 사진 N285·N305·N307 을 따른다.
const ZERO := Vector3(-85.764,0.,-29.385)
const WAY := .2829
const LONG := 9.02
const TOP := 7.05
const LEDGE := 3.80
const LOW := -.6
const BACK := 4.6
const WIDES := [Rect2(1.04,4.63,2.96,1.50),Rect2(4.91,4.63,3.0,1.50)]
const DOOR := Rect2(3.95,1.44,.81,1.98)
const GATE := Rect2(5.33,1.50,1.42,1.68)
const SLOT := Rect2(1.45,2.45,.75,.32)

func build(village: RefCounted,_spec: Dictionary) -> void:
	start(village,ZERO,WAY)
	walls()
	gate()
	yard()
	verge()
	east()
	top()
	rooms()

func walls() -> void:
	kit.punched("fr_white",0.,LONG,LEDGE,TOP,0.,WIDES,TOP)
	kit.punched("fr_white",0.,LONG,LOW,LEDGE,0.,[DOOR,GATE,SLOT],TOP)
	kit.flank("fr_side",0.,LOW,TOP,0.,BACK,-1.)
	kit.quad("fr_side",[kit.p(LONG,TOP,BACK),kit.p(0.,TOP,BACK),kit.p(0.,LOW,BACK),kit.p(LONG,LOW,BACK)],[Vector2(0,0),Vector2(9,0),Vector2(9,7.6),Vector2(0,7.6)])
	for h: Rect2 in WIDES:
		window(h,0.,4,"cf_frame")
		for i in 2:      # 오른쪽 두 짝을 가린 푸른 덧창
			var x := h.end.x-1.48+i*.74
			board("fr_blue",Rect2(x,h.position.y-.03,.73,1.55),-.075)
			kit.box("fr_blue",x,x+.73,h.position.y-.03,h.position.y+1.52,-.072,-.02)
		kit.box("cf_frame",h.position.x-.12,h.end.x+.1,h.end.y,h.end.y+.06,-.16,0.)
	window(SLOT,0.,1,"cf_frame")
	# 층 사이의 턱과 그 위의 배관
	kit.box("sl_ivory",-.04,LONG+.04,LEDGE-.12,LEDGE,-.13,0.)
	kit.box("sl_grey",-.04,LONG+.04,LEDGE-.16,LEDGE-.12,-.10,0.)
	kit.beam("fr_tube",kit.p(.1,LEDGE+.05,-.05),kit.p(LONG-.1,LEDGE+.05,-.05),.045,.045)
	for i in 8: kit.box("cf_iron",.6+i*1.1,.63+i*1.1,LEDGE,LEDGE+.09,-.08,0.)
	kit.pipe("fr_tube",LONG-.13,-.06,.3,TOP,.04)
	kit.pipe("fr_tube",.12,-.06,.3,TOP,.04)
	for u: float in [5.0,7.25]:      # 글씨를 비추는 작은 등
		kit.beam("cf_iron",kit.p(u,4.42,0.),kit.p(u,4.52,-.34),.02,.02)
		kit.turn("cf_iron",kit.p(u,4.40,-.36),[[.14,.0],[.14,.04],[.0,.085],[.0,.0]],8)
	town.lamp(kit.p(6.1,4.5,-.7),"ffe0b0",1.1,2.4)

# 반쯤 올린 셔터와 맞배 차양, 그 옆의 나무문
func gate() -> void:
	for s: float in [1.,-1.]: kit.flank("cf_beam",GATE.position.x if s>0. else GATE.end.x,GATE.position.y,GATE.end.y,-.04,.3,s)
	board("fr_shut",Rect2(GATE.position.x+.03,2.66,GATE.size.x-.06,GATE.end.y-2.66),.06)
	kit.box("of_alu",GATE.position.x+.03,GATE.end.x-.03,2.60,2.67,.03,.09)
	kit.box("cf_beam",GATE.position.x-.07,GATE.position.x,.6,GATE.end.y+.06,-.07,.02)
	kit.box("cf_beam",GATE.end.x,GATE.end.x+.07,.6,GATE.end.y+.06,-.07,.02)
	kit.box("cf_beam",GATE.position.x-.07,GATE.end.x+.07,GATE.end.y,GATE.end.y+.08,-.07,.02)
	for r: Rect2 in [Rect2(4.86,.5,.40,1.6),Rect2(6.83,.5,1.0,1.6)]: kit.slab("fr_tile",[Vector2(r.position.x,r.end.y),r.end,Vector2(r.end.x,r.position.y),r.position],-.02,2.1)
	for u: float in [4.84,6.84]:
		board("fr_note",Rect2(u,2.12,.40,1.0),-.05)
		kit.box("fr_blue",u,u+.40,2.12,3.12,-.045,0.)
	# 맞배 차양: 갈색 널 두 장과 받침
	const M := 6.04
	for s: float in [-1.,1.]:
		var e := M+s*1.36
		var q := [kit.p(e,3.24,0.),kit.p(M,3.56,0.),kit.p(M,3.56,-.62),kit.p(e,3.24,-.62)]
		if s>0.: q = [q[1],q[0],q[3],q[2]]
		kit.quad("of_plank",q,[Vector2(0,0),Vector2(1.4,0),Vector2(1.4,.62),Vector2(0,.62)])
		kit.quad("cf_beam",[q[3]-Vector3.UP*.05,q[2]-Vector3.UP*.05,q[1]-Vector3.UP*.05,q[0]-Vector3.UP*.05],[Vector2(0,0),Vector2(1.4,0),Vector2(1.4,.62),Vector2(0,.62)])
		kit.beam("cf_beam",kit.p(e,3.20,-.62),kit.p(M,3.52,-.62),.05,.13)
		kit.beam("cf_beam",kit.p(e-s*.25,2.92,0.),kit.p(e-s*.25,3.24,-.5),.05,.05)
	board("fr_round",Rect2(M-.3125,3.16,.625,.625),-.70)
	# 손님 쪽의 나무문
	board("of_door",Rect2(DOOR.position.x+.05,DOOR.position.y,DOOR.size.x-.1,1.72),.05)
	kit.box("cf_frame",DOOR.position.x+.05,DOOR.end.x-.05,3.16,3.21,0.,.1)
	board("of_shop",Rect2(DOOR.position.x+.05,3.21,DOOR.size.x-.1,.17),.06)
	kit.casing("cf_frame",DOOR,.02,Vector2i(1,1),.05,.14)
	kit.quad("hu_seam",[kit.p(3.72,3.60,0.),kit.p(4.72,3.60,0.),kit.p(4.72,3.42,-.55),kit.p(3.72,3.42,-.55)],[Vector2(0,0),Vector2(1,0),Vector2(1,.58),Vector2(0,.58)])
	kit.box("cf_frame",3.72,4.72,3.38,3.43,-.56,-.52)
	kit.box("of_step",3.8,4.9,.2,1.44,-.62,0.)
	kit.box("of_step",3.9,4.8,.2,1.34,-.95,-.62)
	kit.box("of_step",GATE.position.x-.05,GATE.end.x+.05,.2,1.50,-.62,.34)
	kit.box("ot_box",3.45,3.70,2.0,2.36,-.12,0.)
	kit.pipe("cf_iron",3.58,-.04,2.36,LEDGE,.012)
	kit.turn("cf_bulb",kit.p(3.60,2.80,-.14),[[.16,.0],[.16,.06],[.02,.05],[.0,.0]],8)
	town.lamp(kit.p(3.7,2.7,-.5),"ffb45c",1.2,3.)

# 앞마당: 길의 기울기를 따라가는 시멘트 바닥, 널 울타리 뒤의 화분, 세워 둔 칠판
func foot(u: float) -> float: return 1.03+.055*u
func yard() -> void:
	apron(-.6,LONG+1.9,-1.7,foot)
	kit.box("of_base",-.02,LONG+.02,LOW,1.42,-.60,0.)      # 벽 밑의 시멘트 굽
	for i in 21:
		var u := .15+i*.158
		var y := foot(u)
		kit.box("of_plank",u,u+.135,y-.1,y+.78+.07*sin(i*2.7),-.86,-.83)
	for y: float in [.22,.60]: kit.beam("cf_beam",kit.p(.1,foot(.1)+y,-.81),kit.p(3.5,foot(3.5)+y,-.81),.04,.07)
	for i in 6: plant(.42+i*.55,1.42,-.30,.15+.03*(i%2),.36+.08*(i%3),i,1.9 if i%2 else 1.3)
	for k: Array in [[5.02,.17,.34,0],[7.15,.15,.3,1],[7.52,.19,.4,2]]: plant(k[0],1.42,-.30,k[1],k[2],k[3],1.5)
	var y := foot(7.2)
	board("of_chalk",Rect2(6.95,y+.04,.55,.8),-.98)
	kit.box("cf_beam",6.93,7.52,y,y+.86,-.975,-.94)
	for u: float in [6.96,7.46]: kit.beam("cf_beam",kit.p(u,y,-.6),kit.p(u,y+.84,-.95),.03,.03)

# 찻집 앞길과 낮은 철길 사이의 돌턱과 흰 난간(원본 N285·N305). 땅 모형이 이 턱을 비스듬한 세모로 메워 두어 그 위를 덮는다
func verge() -> void:
	var base: RefCounted = load("res://pixel/Kit.gd").new().on(town)
	var ps := [Vector3(-89.6,.55,-23.6),Vector3(-86.,.70,-23.7),Vector3(-84.,.80,-24.8),Vector3(-82.,.92,-25.0),Vector3(-80.,1.08,-25.5),Vector3(-78.,1.24,-26.2),Vector3(-76.,1.40,-26.8),Vector3(-74.,1.56,-27.3),Vector3(-72.,1.73,-27.8),Vector3(-70.,1.94,-28.3),Vector3(-67.4,2.23,-28.3)]
	for i in ps.size()-1:
		var a: Vector3 = ps[i]
		var b: Vector3 = ps[i+1]
		var x := (b-a).normalized()
		var z := x.cross(Vector3.UP).normalized()
		var long := a.distance_to(b)
		base.beam("hu_conc",a+z*.35+Vector3.DOWN*.72,b+z*.35+Vector3.DOWN*.72,1.75,1.5)
		town.face("hu_conc",a+z*1.27+Vector3.UP*.14,x,Vector3.DOWN,Vector2(long+.05,.14))
		town.face("hu_conc",a-z*.4+Vector3.UP*.14,x,z,Vector2(long+.05,1.67))
		town.face("hu_conc",b-z*.4+Vector3.UP*.14,-x,Vector3.DOWN,Vector2(long+.05,.2))
	base.fence("fr_tube",ps.map(func(q: Vector3) -> Vector3: return q+Vector3.UP*.13),.72,1.9)

# 동쪽 벽의 뒷문과 창, 실외기 두 대, 낮은 별채
func east() -> void:
	kit.flank("fr_side",LONG,LOW,TOP,0.,BACK,1.)
	var base := kit
	kit = turned(LONG)
	var h := Rect2(2.55,4.75,1.15,1.05)
	board("of_shop",h,-.012)
	kit.casing("of_alu",h,-.04,Vector2i(2,1),.05,.1)
	kit.box("of_alu",h.position.x-.06,h.end.x+.06,h.position.y-.05,h.position.y,-.12,0.)
	cooler(.95,4.48)
	cooler(.95,5.32)
	kit.pipe("fr_tube",.42,-.05,4.3,6.2,.03)
	kit.pipe("sl_grey",4.2,-.07,LOW,TOP,.045)
	kit = base
	# 별채: 바깥으로 비낀 앞벽과 외쪽지붕
	var a: Vector3 = kit.p(LONG,0.,-.02)
	var b: Vector3 = kit.p(LONG+1.55,0.,.62)
	var up := Vector3.UP
	kit.quad("fr_side",[a+up*4.22,b+up*3.92,b+up*LOW,a+up*LOW],[Vector2(0,0),Vector2(1.68,.3),Vector2(1.68,4.8),Vector2(0,4.8)])
	var c: Vector3 = kit.p(LONG+1.55,0.,3.6)
	kit.quad("fr_side",[b+up*3.92,c+up*3.92,c+up*LOW,b+up*LOW],[Vector2(0,0),Vector2(3,0),Vector2(3,4.5),Vector2(0,4.5)])
	kit.quad("hu_seam",[kit.p(LONG,4.40,3.7),kit.p(LONG+1.7,4.06,3.7),kit.p(LONG+1.7,4.06,.45),kit.p(LONG,4.40,-.2)],[Vector2(0,0),Vector2(1.75,0),Vector2(1.75,3.3),Vector2(0,3.9)])
	kit.beam("cf_beam",kit.p(LONG,4.34,-.18),kit.p(LONG+1.7,4.0,.47),.06,.12)
	var o: Vector3 = a.lerp(b,.5)
	var n := (b-a).normalized()
	town.face("of_shop",o-n*.36+up*2.7+kit.deep*-.03-kit.right*.0,n,Vector3.DOWN,Vector2(.72,.62))
	town.lamp(o+up*2.3-kit.deep*.7,"ffc27a",.7,2.2)

func top() -> void:
	kit.flat("hu_conc",0.,LONG,0.,BACK,TOP-.22)
	for q: Array in [[-.06,LONG+.06,-.09,.10],[-.06,LONG+.06,BACK-.1,BACK+.09]]: kit.box("fr_tube",q[0],q[1],TOP-.03,TOP+.07,q[2],q[3])
	for u: float in [0.,LONG]: kit.box("fr_tube",u-.09,u+.09,TOP-.03,TOP+.07,0.,BACK)
	aerial(1.5,TOP-.2,2.4,2.3)
	# 옥상의 물통과 빨래 장대
	kit.turn("sl_ivory",kit.p(6.6,TOP-.1,3.1),[[1.15,.0],[1.12,.35],[1.0,.46],[.0,.46]],14)
	for u: float in [2.6,5.4]: kit.box("rl_steel",u-.02,u+.02,TOP-.2,TOP+1.45,1.5,1.54)
	kit.box("of_alu",2.4,5.6,TOP+1.40,TOP+1.43,1.505,1.535)
	washing(2.8,TOP+1.41,1.52,[["sl_ivory",.7,.95],["of_lace",.5,.7],["fr_blue",.44,.55],["sl_ivory",.66,.9]])

func rooms() -> void:
	begin("B2392_rooms")
	# 위층 찻집. 두 창이 한 방을 본다
	room(.3,8.6,4.0,6.7,.21,3.4,WIDES,"fr_tea","fr_board")
	for u: float in [1.7,3.1,5.3,6.6]: pendant(u,5.66,1.5,6.7,"ffb45e",1.25,3.4)
	for u: float in [1.65,3.05,5.5]:      # 창가의 탁자와 등받이
		kit.box("cf_beam",u-.36,u+.36,4.70,4.75,.7,1.3)
		kit.box("cf_beam",u-.03,u+.03,4.0,4.7,.95,1.02)
		kit.box("cf_red",u+.44,u+.50,4.3,5.12,.75,1.25)
		kit.turn("sl_ivory",kit.p(u-.1,4.75,.9),[[.08,.0],[.08,.05],[.0,.03],[.0,.0]],8)
	drape("of_lace",1.08,1.42,WIDES[0],.17)
	drape("of_lace",4.95,5.2,WIDES[1],.17)
	# 셔터 안쪽의 볶은 콩 파는 곳
	room(4.9,7.6,1.50,3.5,.32,2.6,[GATE],"of_room","of_lap","of_step")
	kit.box("of_plank",5.1,6.9,1.44,2.06,.45,.95)
	kit.box("cf_beam",5.05,6.95,2.06,2.12,.42,1.)
	for i in 5: kit.turn(["ot_pot_glaze","cf_bulb","ot_pot_clay","sl_ivory","cf_bulb"][i],kit.p(5.35+i*.33,2.12,.65),[[.26,.0],[.26,.07],[.20,.09],[.0,.09]],8)
	pendant(5.75,2.72,.95,3.5,"ffa648",1.7,3.6)
	pendant(6.5,2.76,1.4,3.5,"ffa648",1.1,3.)
	room(1.2,2.6,2.0,3.2,.21,1.2,[SLOT],"of_lap")
	town.lamp(kit.p(1.9,2.8,.7),"ffd9a0",.8,1.8)
	finish()
