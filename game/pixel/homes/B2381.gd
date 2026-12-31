extends "res://pixel/homes/Lane.gd"
# 목욕탕 건물의 동쪽 끝(실험 2구간). 앞은 저 아래 큰길을 보고, 이 길에는 불 때는 뒤편과 주인 부부가 사는 방이 나와 있다.
# 금(x -68.16) 서쪽은 뼈대 그대로 두고, 금까지는 끝까지 짓는다. u 는 동쪽 끝에서 서쪽으로.
const CUT := -68.16
const LONG := 10.888
const WIDE := 4.87
const LOW := 11.4
const FLOOR := 15.02
const TOP := 18.12
const DOOR := Rect2(1.05,FLOOR,.92,1.95)
const ROOMS := [Rect2(2.75,16.0,1.65,1.2)]
const FIRE := Rect2(6.35,15.25,1.25,1.7)

func build(village: RefCounted,spec: Dictionary) -> void:
	var rest: Dictionary = spec.duplicate(true)      # 서쪽 나머지
	var line := PackedVector2Array(rest.blocks[0].line.map(func(k: Array) -> Vector2: return Vector2(k[0],k[1])))
	var west := Geometry2D.intersect_polygons(line,PackedVector2Array([Vector2(-200,-200),Vector2(CUT,-200),Vector2(CUT,200),Vector2(-200,200)]))
	rest.blocks[0].line = Array(west[0]).map(func(k: Vector2) -> Array: return [k.x,k.y])
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(spec.id)
	village.block(rest.blocks[0],rest,dice)
	start(village,Vector3(-57.97,0.,-65.53),atan2(.3524,-.9359))
	begin("b2381")
	wall()
	fire()
	east()
	top()
	finish()

func wall() -> void:
	kit.punched("sl_cream",0.,LONG,FLOOR+.55,TOP,0.,[DOOR]+ROOMS+[FIRE],TOP)
	kit.punched("hu_conc",0.,LONG,LOW,FLOOR+.55,-.03,[DOOR,FIRE],TOP)      # 물이 튀는 밑은 시멘트를 덧발랐다
	kit.flat("hu_conc",0.,LONG,-.03,0.,FLOOR+.55)
	kit.quad("sl_cream",[kit.p(LONG,TOP,WIDE),kit.p(0.,TOP,WIDE),kit.p(0.,LOW,WIDE),kit.p(LONG,LOW,WIDE)],[Vector2(0,0),Vector2(LONG,0),Vector2(LONG,6.7),Vector2(0,6.7)])
	# 주인집 뒷문
	for s: float in [1.,-1.]: kit.flank("of_side",DOOR.position.x if s>0. else DOOR.end.x,DOOR.position.y,DOOR.end.y,-.03,.2,s)
	kit.flat("of_side",DOOR.position.x,DOOR.end.x,-.03,.2,DOOR.end.y,true)
	kit.casing("cf_frame",DOOR,.05,Vector2i.ONE,.05,.14)
	pic("of_door",Rect2(DOOR.position.x+.05,DOOR.position.y,.82,1.90),.08)
	brow(.70,2.35,17.5,0.,.75,"hu_tinb",.22)
	kit.box("hu_conc",DOOR.position.x-.15,DOOR.end.x+.15,14.3,FLOOR-.02,-.45,0.)
	kit.box("hu_conc",DOOR.position.x-.05,DOOR.end.x+.05,14.3,FLOOR-.17,-.75,-.45)
	kit.turn("cf_bulb",kit.p(2.2,16.8,-.14),[[.16,.0],[.16,.06],[.02,.05],[.0,.0]],8)
	town.lamp(kit.p(2.1,16.7,-.5),"ffb45c",1.3,3.4)
	# 부부의 방
	curtained(ROOMS[0],0.,true)
	brow(ROOMS[0].position.x-.2,ROOMS[0].end.x+.2,ROOMS[0].end.y+.34,0.,.45,"hu_tinb")
	cooler(5.2,15.95)
	pic("hu_meter",Rect2(4.75,16.75,.28,.42),-.10)
	kit.box("sl_grey",4.75,5.03,16.75,17.17,-.09,0.)
	# 탕의 김을 빼는 비늘창 셋. 밑으로 물때
	for i in 3: slat(7.95+i*.98,8.70+i*.98,17.15,17.65,0.)
	kit.pipe("hu_tin",4.95,-.09,FLOOR-.3,TOP-.05,.05)
	kit.box("sl_grey",-.03,LONG,TOP-.04,TOP+.14,-.08,.18)      # 옥상 턱

func fire() -> void:      # 불 때는 방: 함석 문과 쌓아 둔 폐목, 굴뚝
	for s: float in [1.,-1.]: kit.flank("hu_conc",FIRE.position.x if s>0. else FIRE.end.x,FIRE.position.y,FIRE.end.y,-.03,.2,s)
	kit.flat("hu_conc",FIRE.position.x,FIRE.end.x,-.03,.2,FIRE.end.y,true)
	kit.flat("hu_conc",FIRE.position.x,FIRE.end.x,-.03,.2,FIRE.position.y)
	kit.slab("hu_tin",[Vector2(FIRE.position.x,FIRE.end.y),FIRE.end,Vector2(FIRE.end.x,FIRE.position.y),FIRE.position],.06,FIRE.end.y)
	kit.box("cf_iron",FIRE.position.x-.1,FIRE.end.x+.75,FIRE.end.y+.02,FIRE.end.y+.07,-.07,-.02)
	kit.box("cf_iron",FIRE.position.x+.08,FIRE.position.x+.12,15.95,16.25,-.01,.06)
	# 헐린 집에서 얻어 온 나무를 벽에 붙여 쌓는다. 길 폭을 먹지 않게 두 뼘만
	var r := RandomNumberGenerator.new()
	r.seed = 2381
	for i in 46:
		var row := i/8
		var u := 8.05+(i%8)*.30+r.randf_range(-.03,.03)
		if row>=5 and i%8>4: continue
		var y := 15.42+row*.135
		var s := r.randf_range(.045,.066)
		kit.box(["hu_post","bw_wood","fr_board","cf_beam"][r.randi()%4],u-.13,u+.13,y-s,y+s,-.40+r.randf_range(-.03,.03),-.04)
	for u: float in [7.85,10.42]: kit.box("cf_iron",u-.02,u+.02,15.25,16.35,-.38,-.34)
	kit.quad("hu_tinr",[kit.p(7.75,16.52,0.),kit.p(10.5,16.52,0.),kit.p(10.5,16.38,-.5),kit.p(7.75,16.38,-.5)],[Vector2(0,0),Vector2(2.75,0),Vector2(2.75,.52),Vector2(0,.52)])

func east() -> void:      # 샛길을 보는 동쪽 끝벽
	var was_kit := kit
	kit = turned(0.,false)
	kit.zero += -kit.right*WIDE
	var h := Rect2(1.5,16.0,1.65,1.2)
	var low := Rect2(1.7,13.1,1.65,1.1)
	kit.punched("sl_cream",0.,WIDE,LOW,TOP,0.,[h,low],TOP)
	curtained(h,0.,true)
	curtained(low,0.,false)
	brow(h.position.x-.2,h.end.x+.2,h.end.y+.34,0.,.45,"hu_tinb")
	kit.box("sl_grey",-.03,WIDE+.08,TOP-.04,TOP+.14,-.08,.18)
	kit = was_kit

func top() -> void:
	kit.quad("hu_conc",[kit.p(0,TOP-.02,WIDE),kit.p(LONG,TOP-.02,WIDE),kit.p(LONG,TOP-.02,0),kit.p(0,TOP-.02,0)],[Vector2(0,0),Vector2(LONG,0),Vector2(LONG,WIDE),Vector2(0,WIDE)])
	# 함석 굴뚝. 쇠줄 셋으로 잡아 맨다
	var o := Vector2(6.95,1.3)
	kit.pipe("hu_tin",o.x,o.y,TOP-.1,TOP+3.6,.17)
	kit.turn("hu_tinr",kit.p(o.x,TOP+3.75,o.y),[[.16,.0],[.0,.30],[-.03,.28]],10)
	for u: float in [-.13,.13]: kit.box("cf_iron",o.x+u-.01,o.x+u+.01,TOP+3.55,TOP+3.78,o.y-.01,o.y+.01)
	for k: Array in [[-2.2,-1.1],[2.4,-1.1],[.2,3.2]]: kit.beam("cf_iron",kit.p(o.x,TOP+2.7,o.y),kit.p(o.x+k[0],TOP+.1,o.y+k[1]),.012,.012)
	aerial(2.0,TOP,2.6,1.8)
