extends "res://pixel/QuietCycle.gd"
# 자전거집 옆 노란 건물(homes/B2397.gd)의 동쪽 벽(QuietLife.gd 가 부른다). 철계단 위 2층이 주산 교실이다.
# 학교가 끝난 아이들이 자전거를 계단 밑에 세우고 올라가고, 창 위에는 주판알이 진짜 주판처럼 꿰인 커다란 주판이 걸려 있다.
# 철계단과 2층 문은 옛 집의 것 그대로다. 여기 좌표는 u 가 벽을 따라 안쪽(북), d 가 벽 안쪽이고 y 는 그 집의 기준 높이에서 잰다.
const WALL_S := 6.17
const WIN_S := Rect2(.42,3.20,2.74,1.04)
const FLOOR_S := 3.24
const PANE_S := Rect2(2.55,.02,1.05,.86)
var home_s: Node3D

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 2397
	start(life.village,Vector3.ZERO,0.)
	home_s = Node3D.new()
	home_s.name = "soroban"
	var was: Array = [town.stage,town.bins]
	was[0].add_child(home_s)
	town.stage = home_s
	town.bins = {}
	face_s()
	brick_s()
	abacus_s()
	class_s()
	under_s()
	corner_s()
	face_s()
	town.pack()
	kit.glass([Vector2(WIN_S.position.x,WIN_S.end.y),WIN_S.end,Vector2(WIN_S.end.x,WIN_S.position.y),WIN_S.position],.05,home_s,.10)
	kids_s()
	town.stage = was[0]
	town.bins = was[1]
	for title: String in leaf_p: life.quiet.scatter(title,leaf_p[title],false)

func face_s() -> void:
	kit.stand(Vector3(-57.186,4.92,-33.105),.267)
	go(kit.p(15.5,0.,-.97),kit.deep)
func foot_s(u: float,d: float) -> float:      # 그 자리의 땅. 기준 높이에서 잰다
	return remap(kit.p(u,0.,d).z,-37.,-41.,4.11,4.26)-4.92

# 아래는 앞면에서 돌아 들어온 벽돌, 위는 회벽
func brick_s() -> void:
	kit.punched("of_brick",0.,WALL_S,-1.03,2.25,.0,[PANE_S],2.25)
	kit.punched("of_side",0.,WALL_S,2.25,5.10,.0,[WIN_S],5.10)
	kit.box("of_solid",-.02,WALL_S,2.05,2.27,-.05,.0)
	kit.box("of_base",0.,WALL_S,-1.06,-.86,-.06,.0)
	for i in 31:      # 세워 쌓은 벽돌 띠
		kit.box("of_solid",.02+i*.2,.17+i*.2,1.80,2.03,-.022,.0)
	for u: float in [-.01,WALL_S-.20]: kit.box("of_side",u,u+.20,2.27,5.10,-.05,.0)
	# 아래층 부엌 창
	for s: float in [1.,-1.]: kit.flank("of_solid",PANE_S.position.x if s>0. else PANE_S.end.x,PANE_S.position.y,PANE_S.end.y,.0,.12,s)
	board("wb_cur",PANE_S,.11)
	kit.casing("cf_frame",PANE_S,.05,Vector2i(3,2),.05,.09,.026)
	kit.box("of_step",PANE_S.position.x-.06,PANE_S.end.x+.06,PANE_S.position.y-.06,PANE_S.position.y,-.08,.06)
	kit.box("of_solid",PANE_S.position.x-.12,PANE_S.end.x+.12,PANE_S.end.y,PANE_S.end.y+.20,-.03,.0)
	# 교실 창
	for s: float in [1.,-1.]: kit.flank("gk_white",WIN_S.position.x if s>0. else WIN_S.end.x,WIN_S.position.y,WIN_S.end.y,.0,.20,s)
	kit.flat("gk_white",WIN_S.position.x,WIN_S.end.x,.0,.20,WIN_S.position.y)
	kit.casing("cf_frame",WIN_S,.05,Vector2i(1,1),.06,.14)
	var w := (WIN_S.size.x-.12)/4.
	for i in 4:
		var o := WIN_S.position.x+.06+i*w
		if i==2: o -= w*.62      # 한 짝은 열어 두었다
		kit.casing("cf_frame",Rect2(o-.01,WIN_S.position.y+.06,w+.02,WIN_S.size.y-.12),.04 if i%2 else .085,Vector2i(1,1),.036,.035)
	kit.box("cf_frame",WIN_S.position.x-.08,WIN_S.end.x+.08,WIN_S.position.y-.07,WIN_S.position.y,-.12,.05)
	for y: float in [.16,.34]: kit.box("cf_iron",WIN_S.position.x,WIN_S.end.x,WIN_S.position.y+y,WIN_S.position.y+y+.02,-.09,-.07)
	for i in 5: kit.box("cf_iron",WIN_S.position.x+.01+i*(WIN_S.size.x-.04)/4.,WIN_S.position.x+.03+i*(WIN_S.size.x-.04)/4.,WIN_S.position.y-.02,WIN_S.position.y+.36,-.09,-.07)
	# 문 옆의 세로 간판과 벽등
	kit.box("cf_iron",3.33,3.77,2.94,4.66,-.09,-.02)
	board("sb_vert",Rect2(3.35,2.96,.40,1.66),-.095)
	board("sb_paint",Rect2(.35,5.33,5.3,1.12),-.895)      # 지붕을 가린 윗벽에 쓴 글씨
	board("sb_shoe",Rect2(4.06,4.72,.62,.215),-.03)

# 커다란 주판. 위 한 알 아래 네 알, 수는 20270101
func abacus_s() -> void:
	const A := .30
	const B := 3.28
	const LOW := 4.37
	const TOP := 5.03
	kit.slab("pz_ivory",[Vector2(A,TOP),Vector2(B,TOP),Vector2(B,LOW),Vector2(A,LOW)],-.03,TOP)
	for y: float in [LOW,TOP-.075]: kit.box("sb_ebony",A-.04,B+.04,y,y+.075,-.25,-.02)
	for u: float in [A-.04,B-.035]: kit.box("sb_ebony",u,u+.075,LOW,TOP,-.25,-.02)
	var bar := TOP-.235
	kit.box("sb_ebony",A,B,bar,bar+.035,-.20,-.05)
	var show := "00202701010"
	for i in 11:
		var u := A+.165+i*.265
		stick("wb_pine",kit.p(u,LOW+.05,-.13),kit.p(u,TOP-.05,-.13),.022)
		if i%3==1: kit.box("pz_ivory",u-.014,u+.014,bar+.008,bar+.03,-.206,-.20)
		var n := int(show[i])
		var ys: Array[float] = [bar+.038 if n>=5 else TOP-.145]
		for k in 4: ys.append(bar-.066*(k+1)-.003 if k<n%5 else LOW+.078+.066*(3-k))
		for y: float in ys: kit.turn("sb_bead",kit.p(u,y,-.13),[[.058,.022],[.029,.108],[.0,.022]],10)
	for u: float in [.9,2.7]:      # 매단 쇠와 비추는 등
		stick("cf_iron",kit.p(u,TOP,-.10),kit.p(u,TOP+.05,-.02),.03)
	for u: float in [1.0,2.6]: town.lamp(kit.p(u,4.72,-.75),"ffd9a8",.55,1.5)

# 교실 안. 창가에 책상을 붙이고 세 아이가 앉아 있다
func class_s() -> void:
	const A := .12
	const B := 3.72
	const D := 2.75
	board("sb_wall",Rect2(A,FLOOR_S-.1,B-A,2.20),D-.02)
	kit.flat("of_plank",A,B,.16,D,FLOOR_S)
	kit.flat("bk_ceil",A,B,.16,D,5.03,true)
	for s: Array in [[A,1.],[B,-1.]]: kit.flank("of_room",s[0],FLOOR_S,5.03,.16,D,s[1])
	kit.box("of_plank",.34,3.34,FLOOR_S+.535,FLOOR_S+.565,.36,.72)
	for u: float in [.40,1.84,3.24]: kit.box("cf_iron",u,u+.04,FLOOR_S,FLOOR_S+.53,.40,.44)
	for u: float in [.95,2.45]:      # 형광등
		kit.box("cf_iron",u-.50,u+.50,4.90,4.94,1.18,1.30)
		kit.box("cf_bulb",u-.48,u+.48,4.86,4.90,1.21,1.27)
		town.lamp(kit.p(u,4.55,1.0),"fff0cf",1.7,3.0)
	var way := atan2(-kit.right.z,kit.right.x)
	for k: Array in [[.82,"sb_kid_flick"],[1.72,"sb_miss_raise"],[2.66,"sb_kid_flick"]]:
		life.later.append([k[1],kit.p(k[0],FLOOR_S,.94),way])
		kit.box("wb_pine",k[0]-.16,k[0]+.16,FLOOR_S+.28,FLOOR_S+.32,.84,1.12)
	life.later.append(["sb_sensei_read",kit.p(1.28,FLOOR_S,1.95),way+.2])

# 계단참과 계단 밑
func under_s() -> void:
	for i in 4:      # 벗어 둔 신
		for s: float in [-.055,.055]: kit.box(["cf_red","gk_white","cf_slate","gk_white"][i],3.66+i*.30+s-.04,3.66+i*.30+s+.04,2.70,2.765,-.72,-.52)
	kit.box("cf_iron",4.02,5.34,.24,1.22,-.05,-.005)
	board("sb_bill",Rect2(4.05,.27,1.25,.906),-.055)
	kit.box("cf_iron",4.62,4.66,1.34,1.38,-.34,.0)
	kit.turn("gk_paint1",kit.p(4.64,1.26,-.34),[[.13,.0],[.11,.05],[.03,.13],[.0,.14]],10)
	town.lamp(kit.p(4.64,1.10,-.95),"ffcf92",.22,2.3)
	# 두 집 사이의 흙덩이를 덮은 덤불과 넝쿨
	for i in 64:
		var b := Vector3(dice.randf_range(-44.3,-42.5),0.,dice.randf_range(-46.6,-42.6))
		var t := (b.x+44.3)/1.8
		var n: MeshInstance3D = town.loose(["bw_bush0","bw_bush1"][i%2],b+Vector3.UP*lerpf(8.9,6.5,t)+Vector3.UP*dice.randf_range(-.7,.25))
		n.scale = Vector3.ONE*dice.randf_range(.8,1.35)
	# 우산꽂이와 화분
	var y := foot_s(5.6,-.35)
	kit.turn("ot_tin",kit.p(5.62,y,-.34),[[.46,.0],[.46,.15],[.0,.13]],12)
	for i in 4: kit.beam(["cf_red","of_drape1","cf_brass","cf_slate"][i],kit.p(5.56+i*.04,y+.05,-.34),kit.p(5.50+i*.08,y+.82,-.38+i*.03),.035,.035)
	for u: float in [.35,.75]:
		var g: Vector3 = kit.p(u,foot_s(u,-1.25),-1.25)
		kit.turn("ot_pot_clay",g,[[.22,.0],[.22,.13],[.0,.09]],10)
		blade_p("qt_fern",g+Vector3.UP*.18,.55)

# 큰길에서 골목으로 꺾는 모퉁이. 민짜 벽에 안쪽 가게들이 달아 둔 쇠판과 벽보
func corner_s() -> void:
	kit.stand(Vector3(-57.186,4.92,-33.105),.267)
	const D := -.99
	kit.box("cf_iron",13.98,14.94,-.02,1.44,D-.035,D)
	board("cy_way",Rect2(13.99,-.01,.94,1.44),D-.04)
	kit.box("cf_iron",15.01,15.41,-.10,1.58,D-.05,D)
	board("sb_vert",Rect2(15.02,-.09,.38,1.66),D-.055)
	stick("cf_iron",kit.p(14.46,1.66,D),kit.p(14.46,1.66,D-.42),.022)
	kit.turn("gk_paint1",kit.p(14.46,1.55,D-.42),[[.13,.0],[.11,.05],[.03,.13],[.0,.14]],10)
	town.lamp(kit.p(14.46,1.42,D-.55),"ffcf92",.5,1.9)
	kit.box("wy_pink",13.95,15.35,-.62,-.57,D-.42,D-.06)      # 화분을 늘어놓은 널
	for u: float in [14.0,15.24]: kit.box("hu_conc",u,u+.10,-1.2,-.62,D-.38,D-.10)
	for i in 5:
		var g: Vector3 = kit.p(14.1+i*.28,-.57,D-.24)
		kit.turn(["ot_pot_clay","gk_paint1","ot_pot_glaze"][i%3],g,[[.17,.0],[.17,.10],[.0,.075]],10)
		blade_p("qt_fern",g+Vector3.UP*.14,.34+.05*(i%2))

# 아이들 자전거. 어른 것을 그대로 줄여 세운다
func kids_s() -> void:
	var spots := [[1.45,-1.18,1,.06],[2.75,-1.22,3,-.05],[4.35,-1.30,0,.04]]
	var at := []
	for k: Array in spots: at.append([kit.p(k[0],foot_s(k[0],k[1])+.01,k[1]),kit.right+kit.deep*float(k[3]),k[2]])
	for k: Array in at:
		var node := Node3D.new()
		node.position = k[0]
		node.scale = Vector3.ONE*.74
		home_s.add_child(node)
		town.stage = node
		town.bins = {}
		cycle_(Vector3.ZERO,k[1],k[2])
		town.pack()
