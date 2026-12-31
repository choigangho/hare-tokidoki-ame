extends "res://pixel/homes/Lane.gd"
# 동네 목욕탕의 동쪽 끝(실험 2구간). 본편처럼 이 길로 입구를 낸다. 늙은 부부가 헐린 집의 나무를 얻어다 때고, 동쪽 끝 방에 산다.
# 금(x -68.16) 서쪽은 뼈대 그대로 두고, 금까지는 끝까지 짓는다. u 는 동쪽 끝에서 서쪽으로.
const CUT := -68.16
const LONG := 10.888
const WIDE := 4.87
const LOW := 11.4
const FLOOR := 15.02
const TOP := 18.12
const DOOR := Rect2(1.15,FLOOR,1.65,1.95)
const ROOMS := [Rect2(3.95,16.35,1.65,1.2),Rect2(5.95,16.35,1.65,1.2)]      # 김 서린 유리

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
	kit.punched("sl_cream",0.,LONG,FLOOR+.55,TOP,0.,[DOOR]+ROOMS,TOP)
	kit.punched("hu_conc",0.,LONG,LOW,FLOOR+.55,-.03,[DOOR],TOP)      # 물이 튀는 밑은 시멘트를 덧발랐다
	kit.flat("hu_conc",0.,LONG,-.03,0.,FLOOR+.55)
	kit.quad("sl_cream",[kit.p(LONG,TOP,WIDE),kit.p(0.,TOP,WIDE),kit.p(0.,LOW,WIDE),kit.p(LONG,LOW,WIDE)],[Vector2(0,0),Vector2(LONG,0),Vector2(LONG,6.7),Vector2(0,6.7)])
	entry()
	for h: Rect2 in ROOMS:
		curtained(h,0.,true,3,"hu_tinb")
		brow(h.position.x-.15,h.end.x+.15,h.end.y+.16,0.,.32,"hu_tinb",.12)
	pic("hu_meter",Rect2(3.42,15.85,.28,.42),-.10)
	kit.box("sl_grey",3.42,3.70,15.85,16.27,-.09,0.)
	# 탕의 김을 빼는 비늘창 셋. 밑으로 물때
	for i in 3: slat(7.95+i*.98,8.70+i*.98,17.15,17.65,0.)
	kit.pipe("hu_tin",7.75,-.09,FLOOR-.3,TOP-.05,.05)
	kit.box("sl_grey",-.03,LONG,TOP-.04,TOP+.14,-.08,.18)      # 옥상 턱

func entry() -> void:      # 붉은 널을 댄 입구. 기와 얹은 박공이 길로 조금 나온다
	kit.punched("sl_wood",.55,3.35,FLOOR,17.45,-.05,[DOOR],17.45)
	for s: float in [1.,-1.]: kit.flank("hu_post",DOOR.position.x if s>0. else DOOR.end.x,DOOR.position.y,DOOR.end.y,-.05,.2,s)
	kit.flat("hu_post",DOOR.position.x,DOOR.end.x,-.05,.2,DOOR.end.y,true)
	kit.casing("hu_post",DOOR,.02,Vector2i.ONE,.05,.16)
	for i in 2: pic("bw_door",Rect2(DOOR.position.x+.05+i*.775,DOOR.position.y+.02,.775,DOOR.size.y-.07),.08+.04*i)
	roof(turned(.65,false),.85,2.65,17.42,18.35,"sl_tilec","sl_wood",.22,.12)
	for u: float in [.72,3.23]:
		kit.box("hu_post",u-.05,u+.05,14.35,17.42,-.80,-.70)
		kit.box("hu_conc",u-.09,u+.09,14.3,14.95,-.84,-.66)
	kit.box("hu_post",.66,3.29,17.30,17.42,-.80,-.70)
	kit.beam("bw_wood",kit.p(.76,17.16,-.76),kit.p(3.19,17.16,-.76),.035,.035)
	pic("md_noren",Rect2(1.12,16.63,1.70,.53),-.78)
	kit.box("hu_conc",DOOR.position.x-.2,DOOR.end.x+.2,14.3,FLOOR-.02,-.42,0.)
	kit.box("hu_conc",DOOR.position.x-.1,DOOR.end.x+.1,14.3,FLOOR-.18,-.72,-.42)
	town.lamp(kit.p(1.97,17.0,-.45),"ffb45c",1.7,4.)
	# 벽에서 내민 불 켜는 간판. 길 양쪽에서 보인다
	kit.box("cf_iron",3.62,3.66,16.55,17.45,-.60,-.04)
	for s: float in [-1.,1.]:
		var side := turned(3.64+s*.07,s>0.)
		town.face("md_yu",side.p(-.60 if s>0. else .04,17.38,0.),side.right,Vector3.DOWN,Vector2(.56,.75))
	kit.box("hu_tinb",3.57,3.71,17.38,17.42,-.62,-.02)
	kit.box("hu_tinb",3.57,3.71,16.59,16.63,-.62,-.02)
	town.lamp(kit.p(3.64,17.0,-.9),"ffe0c0",.9,2.6)

func fire() -> void:      # 쌓아 둔 폐목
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
