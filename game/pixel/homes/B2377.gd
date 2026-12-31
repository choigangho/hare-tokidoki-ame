extends "res://pixel/homes/Lane.gd"
# 혼자 사는 할머니의 집. 아래층만 쓰고 위층은 덧문을 닫아 둔 지 오래다. 볕이 드는 남쪽 좁은 마당에 솔 한 그루와 화분을 줄 세워 키운다.
# 자리와 크기는 본편. u 는 서쪽 끝에서 동쪽으로, 앞면은 길을 보는 남쪽 박공벽.
const WIDE := 7.759
const LONG := 18.56
const LOW := 11.2
const F1 := 13.95
const F2 := 16.95
const EAVE := 19.62
const RIDGE := 21.75
const GLASS := Rect2(1.0,F1+.12,3.3,1.95)
const SIDE := Rect2(5.35,14.85,1.65,1.1)
const SHUT := Rect2(1.35,17.75,1.65,1.2)
const OPEN := Rect2(4.8,17.75,1.65,1.2)

func build(village: RefCounted,_spec: Dictionary) -> void:
	start(village,Vector3(-43.32,0.,-75.81),atan2(-.031,.9995))
	begin("b2377")
	# 앞면
	kit.punched("bw_wall",0.,WIDE,F2-.5,EAVE,0.,[SHUT,OPEN],EAVE)
	kit.punched("hu_char",0.,WIDE,F1,F2-.5,0.,[GLASS,SIDE],EAVE)
	kit.slab("hu_conc",[Vector2(-.05,F1+.1),Vector2(WIDE+.05,F1+.1),Vector2(WIDE+.05,LOW),Vector2(-.05,LOW)],-.05,F1)
	for u: float in [.06,WIDE*.5,WIDE-.06]: kit.box("hu_post",u-.06,u+.06,F1,EAVE,-.03,.03)
	for y: float in [F2-.5,EAVE-.12]: kit.box("hu_post",0.,WIDE,y-.07,y+.07,-.03,.03)
	curtained(GLASS,0.,true,4,"hu_post","hu_post")
	curtained(SIDE,0.,false,2,"hu_post","hu_post")
	curtained(OPEN,0.,false,2,"hu_post","hu_post")
	window(SHUT,0.,2,"hu_post","hu_post",false)
	for i in 2: pic("fr_board",Rect2(SHUT.position.x+i*.83,SHUT.position.y,.81,1.2),-.03-.02*i)      # 닫힌 덧문
	kit.box("hu_post",OPEN.end.x+.02,OPEN.end.x+.42,OPEN.position.y-.05,OPEN.end.y+.05,-.22,0.)      # 덧문을 밀어 넣는 집
	for h: Rect2 in [SHUT,OPEN]: brow(h.position.x-.2,h.end.x+.3,h.end.y+.32,0.,.42,"sl_tilek",.18)
	# 아래층 앞의 기와 처마와 툇마루
	brow(-.25,WIDE+.25,F2-.25,0.,1.05,"sl_tilek",.42)
	for i in 30: kit.beam("sl_tilek",kit.p(-.25+i*(WIDE+.5)/29.,F2-.22,0.),kit.p(-.25+i*(WIDE+.5)/29.,F2-.64,-1.05),.085,.06)
	kit.box("bw_wood",GLASS.position.x-.1,GLASS.end.x+.1,F1-.02,F1+.07,-.75,0.)
	for u: float in [GLASS.position.x,GLASS.position.x+1.65,GLASS.end.x]: kit.box("hu_post",u-.04,u+.04,F1-.5,F1-.02,-.70,-.62)
	kit.box("al_stone",GLASS.position.x+1.2,GLASS.position.x+2.1,F1-.6,F1-.26,-1.15,-.78)
	kit.pipe("sl_grey",WIDE-.18,-.07,LOW,F2-.6,.04)
	town.lamp(kit.p(2.6,F1+1.3,-.9),"ffc070",1.6,4.)
	# 옆벽: 골목 쪽은 널, 서쪽은 회벽
	var east := turned(WIDE)
	var main := kit
	kit = east
	var holes := [Rect2(2.2,17.75,1.65,1.1),Rect2(8.4,17.75,1.65,1.1),Rect2(4.4,14.8,1.65,1.1),Rect2(10.5,15.2,.9,.6)]
	kit.punched("bw_wall",0.,LONG,F2-.5,EAVE,0.,holes.slice(0,2),EAVE)
	kit.punched("hu_char",0.,LONG,F1,F2-.5,0.,holes.slice(2),EAVE)
	kit.slab("hu_conc",[Vector2(0,F1),Vector2(LONG,F1),Vector2(LONG,LOW),Vector2(0,LOW)],-.02,F1)
	kit.box("hu_post",0.,LONG,F2-.57,F2-.43,-.03,.03)
	for i in holes.size():
		curtained(holes[i],0.,i==2,2,"hu_post","hu_post")
		brow(holes[i].position.x-.2,holes[i].end.x+.2,holes[i].end.y+.32,0.,.42,"hu_seam")
	roof(kit,LONG,WIDE,EAVE,RIDGE,"sl_tilek","bw_wall")
	kit = main
	kit.flank("bw_wall",0.,F2-.5,EAVE,0.,LONG,-1.)
	kit.flank("hu_char",0.,LOW,F2-.5,0.,LONG,-1.)
	kit.quad("bw_wall",[kit.p(WIDE,EAVE,LONG),kit.p(0.,EAVE,LONG),kit.p(0.,LOW,LONG),kit.p(WIDE,LOW,LONG)],[Vector2(0,0),Vector2(WIDE,0),Vector2(WIDE,8),Vector2(0,8)])
	yard()
	finish()

func ground(x: float) -> float: return lerpf(13.25,12.55,clampf(inverse_lerp(-43.3,-34.6,x),0.,1.))
func yard() -> void:      # 담과 집 사이의 좁은 마당
	var pine: Vector2 = town.extent("bw_pine")
	for w: float in [.2,1.7]:
		var r := Vector3(cos(w),0,sin(w))
		town.face("bw_pine",Vector3(-36.6,12.6+2.9,-74.3)-r*1.0,r,Vector3.DOWN,Vector2(2.0,2.9),Vector2.ZERO,null,Vector2i.ONE,true)
	# 마당 끝, 담 위에 줄 세운 화분. 볕이 드는 데만
	for i in 7: plant(1.3+i*.52,ground(-42.+i*.52)-.12,-2.3+.05*(i%3),.13+.03*(i%2),.26+.05*(i%3),i,1.2+.4*(i%3))
	kit.box("bw_wood",1.0,5.0,12.82,12.88,-2.5,-2.1)
	for i in 5: weed(Vector3(-43.2+i*.55+(i%2)*.3,ground(-43.)-.15,-73.-.3*(i%3)),.5+.1*(i%2),"sl_lush" if i%2 else "sl_dry")
