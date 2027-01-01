extends "res://pixel/QuietBread.gd"
# 자전거집 마당의 모퉁이에 선 주산 교실(QuietLife.gd 가 부른다). 옛 벽돌집(homes/B2397.gd)을 걷어 낸 터의 동쪽 반.
# 백 년쯤 전의 나무 학교를 닮았다: 아이보리 비늘판벽, 돌기와 지붕, 종탑. 2층을 두른 툇마루의 난간이 통째로 주판이라 알을 손으로 밀 수 있다.
# 학교가 끝난 아이들이 자전거를 회랑에 세우고 신발장에 신을 벗고 올라간다. 좌표는 빵집과 같다(QuietBread.gd).
const WEST_S := 9.30
const EAST_S := 15.20
const FRONT_S := .15
const EDGE_S := 16.32              # 회랑의 바깥
const YARD_S := -.66               # 회랑 바닥
const F2_S := 2.45
const DESK_S := 3.72               # 교실 마루. 길에서 얼굴이 보이게 높였다
const LINE_S := 5.50
const ROWS_E := Rect2(.62,3.34,4.10,1.66)
const ROWS_F := Rect2(9.85,3.34,4.85,1.66)
const DOOR_S := Rect2(2.10,-.50,1.70,2.20)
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
	shell_w()
	cloister_s()
	bead_rail()
	belfry_s()
	class_s()
	hall_s()
	corner_s()
	town.pack()
	side_e()
	kit.glass([Vector2(ROWS_E.position.x,ROWS_E.end.y),ROWS_E.end,Vector2(ROWS_E.end.x,ROWS_E.position.y),ROWS_E.position],.07,home_s,.10)
	side_f()
	kit.glass([Vector2(ROWS_F.position.x,ROWS_F.end.y),ROWS_F.end,Vector2(ROWS_F.end.x,ROWS_F.position.y),ROWS_F.position],.07,home_s,.10)
	for u: float in [9.85,11.75,13.45]: kit.glass([Vector2(u,1.62),Vector2(u+1.35,1.62),Vector2(u+1.35,.12),Vector2(u,.12)],.07,home_s,.10)
	kids_s()
	town.stage = was[0]
	town.bins = was[1]
	for title: String in leaf_p: life.quiet.scatter(title,leaf_p[title],false)
func side_f() -> void:      # 큰길 쪽 벽. u 는 그대로
	face_b()
	go(kit.p(0.,0.,FRONT_S),kit.right)
func side_e(u := EAST_S) -> void:      # 마당 쪽 벽. u 는 안쪽으로
	face_b()
	go(kit.p(u,0.,0.),kit.deep)

# 비늘판벽과 창
func shell_w() -> void:
	side_f()
	var low := [Rect2(9.85,.12,1.35,1.50),Rect2(11.75,.12,1.35,1.50),Rect2(13.45,.12,1.35,1.50)]
	skin_s(WEST_S,EAST_S,low,[ROWS_F])
	for h: Rect2 in low: sash_s(h,true,true)
	rows_s(ROWS_F,7)
	side_e()
	low = [Rect2(.62,.12,1.10,1.50),Rect2(4.10,.12,.80,1.50)]
	skin_s(FRONT_S,BACK_B,low+[DOOR_S],[ROWS_E])
	for h: Rect2 in low: sash_s(h,true)
	rows_s(ROWS_E,6)
	face_b()
	go(kit.p(EAST_S,0.,BACK_B),-kit.right)
	low = [Rect2(.9,3.4,1.2,1.3),Rect2(3.6,3.4,1.2,1.3)]
	skin_s(0.,EAST_S-WEST_S,[],low)
	for h: Rect2 in low: sash_s(h,h.position.x<2.)
	face_b()
	go(kit.p(WEST_S,0.,BACK_B),-kit.deep)
	skin_s(0.,BACK_B-FRONT_S,[],[Rect2(1.9,3.4,1.2,1.3)])
	sash_s(Rect2(1.9,3.4,1.2,1.3),true)
func skin_s(a: float,b: float,low: Array,top: Array) -> void:
	kit.punched("sb_clap",a,b,YARD_S,F2_S,.0,low,F2_S)
	kit.punched("sb_clap",a,b,F2_S,LINE_S+.1,.0,top,LINE_S)
	kit.box("hu_conc",a-.02,b+.02,-2.4,YARD_S+.16,-.05,.05)
	kit.box("cf_red",a,b,F2_S+.02,F2_S+.16,-.05,.0)
	kit.box("cf_red",a,b,LINE_S-.24,LINE_S-.06,-.06,.0)
	for u: float in [a-.02,b-.14]: kit.box("gk_white",u,u+.16,YARD_S,LINE_S,-.05,.02)
func sash_s(h: Rect2,lit: bool,open := false) -> void:      # 오르내리창. 붉은 테와 세모 눈썹
	for s: float in [1.,-1.]: kit.flank("gk_white",h.position.x if s>0. else h.end.x,h.position.y,h.end.y,.0,.14,s)
	if not open: board("wb_cur" if lit else "mn_night",h,.13)
	kit.casing("gk_white",h,.05,Vector2i(3,4),.06,.08,.026)
	kit.casing("cf_red",h.grow(.085),-.02,Vector2i(1,1),.085,.05,.0)
	kit.box("cf_red",h.position.x-.14,h.end.x+.14,h.position.y-.13,h.position.y-.06,-.12,.0)
	kit.prism("cf_red",[Vector2(h.get_center().x-.02,h.end.y+.32),Vector2(h.get_center().x+.02,h.end.y+.32),Vector2(h.end.x+.16,h.end.y+.08),Vector2(h.position.x-.16,h.end.y+.08)],-.09,.0,h.end.y+.4)
func rows_s(h: Rect2,n: int) -> void:      # 교실의 긴 창
	for s: float in [1.,-1.]: kit.flank("gk_white",h.position.x if s>0. else h.end.x,h.position.y,h.end.y,.0,.16,s)
	kit.flat("gk_white",h.position.x,h.end.x,.0,.16,h.position.y)
	kit.casing("cf_red",h.grow(.09),-.01,Vector2i(1,1),.09,.08,.0)
	kit.casing("gk_white",h,.05,Vector2i(1,1),.05,.10)
	var w := h.size.x/n
	for i in n: kit.casing("gk_white",Rect2(h.position.x+i*w,h.position.y+.03,w+.03,h.size.y-.06),.04+.03*(i%2),Vector2i(1,3),.040,.035,.022)

# 회랑과 2층 툇마루, 지붕
func cloister_s() -> void:
	face_b()
	for k: Array in [[WEST_S,EDGE_S,-1.02,FRONT_S],[EAST_S,EDGE_S,FRONT_S,BACK_B]]:
		kit.flat("of_step",k[0],k[1],k[2],k[3],YARD_S)
		kit.flat("of_plank",k[0],k[1],k[2],k[3],F2_S)
		kit.flat("sb_clap",k[0],k[1],k[2],k[3],F2_S-.20,true)
	kit.box("of_base",WEST_S,EDGE_S,-2.4,YARD_S-.06,-1.02,-.9)
	kit.box("of_step",WEST_S,EDGE_S+.03,YARD_S-.10,YARD_S+.01,-1.06,-.9)
	kit.box("cf_red",WEST_S,EDGE_S+.02,F2_S-.22,F2_S+.03,-1.04,-.94)
	side_e(EDGE_S)
	kit.box("of_base",-1.02,BACK_B,-2.4,YARD_S-.06,.0,.12)
	kit.box("of_step",-1.04,BACK_B,YARD_S-.10,YARD_S+.01,-.03,.12)
	kit.box("cf_red",-1.02,BACK_B,F2_S-.22,F2_S+.03,-.02,.08)
	face_b()
	# 기둥: 아래는 굵게, 위는 가늘게. 머리마다 둥근 까치발
	var spots: Array[Vector2] = []
	for u: float in [WEST_S+.08,11.05,12.80,14.55,EDGE_S-.10]: spots.append(Vector2(u,-.94))
	for d: float in [.72,2.02,3.92,BACK_B-.08]: spots.append(Vector2(EDGE_S-.10,d))
	for i in spots.size():
		var q := spots[i]
		kit.box("of_step",q.x-.14,q.x+.14,YARD_S,YARD_S+.14,q.y-.14,q.y+.14)
		kit.box("gk_white",q.x-.075,q.x+.075,YARD_S+.14,F2_S-.2,q.y-.075,q.y+.075)
		kit.box("gk_white",q.x-.055,q.x+.055,F2_S,5.12,q.y-.055,q.y+.055)
		for y: float in [F2_S-.34,4.86]: kit.box("cf_red",q.x-.105,q.x+.105,y,y+.07,q.y-.105,q.y+.105)
		var along: Vector3 = kit.right if i<5 else kit.deep
		for s: float in [-1.,1.]:
			for y: float in [F2_S-.24,5.08]:
				var o: Vector3 = kit.p(q.x,y,q.y)
				for j in 4:
					var a := PI*.5*j/4.
					var b := PI*.5*(j+1)/4.
					stick("gk_white",o+along*s*(.50-.50*cos(a)+.06)-Vector3.UP*(.50-.50*sin(a)),o+along*s*(.50-.50*cos(b)+.06)-Vector3.UP*(.50-.50*sin(b)),.045)
	skirt_(WEST_S,EAST_S,FRONT_S,BACK_B,LINE_S+.08,1.,.42,[1.30,.0,1.26],"sb_slate")
	# 네모지붕
	var a := [kit.p(WEST_S-.35,LINE_S+.02,FRONT_S-.35),kit.p(EAST_S+.35,LINE_S+.02,FRONT_S-.35),kit.p(EAST_S+.35,LINE_S+.02,BACK_B+.35),kit.p(WEST_S-.35,LINE_S+.02,BACK_B+.35)]
	var r := [kit.p(11.35,7.25,2.67),kit.p(13.15,7.25,2.67)]
	kit.quad("sb_slate",[r[0],r[1],a[1],a[0]],[Vector2(2.4,0),Vector2(4.2,0),Vector2(6.6,3.4),Vector2(0,3.4)])
	kit.quad("sb_slate",[r[1],r[0],a[3],a[2]],[Vector2(2.4,0),Vector2(4.2,0),Vector2(6.6,3.4),Vector2(0,3.4)])
	kit._tri("sb_slate",[r[1],a[2],a[1]],[Vector2(2.9,0),Vector2(5.8,3.0),Vector2(0,3.0)],(kit.right+Vector3.UP).normalized())
	kit._tri("sb_slate",[r[0],a[0],a[3]],[Vector2(2.9,0),Vector2(5.8,3.0),Vector2(0,3.0)],(-kit.right+Vector3.UP).normalized())
	for e: Array in [[r[0],a[0]],[r[1],a[1]],[r[1],a[2]],[r[0],a[3]],[r[0],r[1]]]: stick("hu_post",e[0]+Vector3.UP*.03,e[1]+Vector3.UP*.03,.13)
	for i in 4: stick("cf_red",a[i]-Vector3.UP*.04,a[(i+1)%4]-Vector3.UP*.04,.14)

# 주판 난간. 두 면을 돈다. 알을 민 자리는 날짜와 구구단
func bead_rail() -> void:
	face_b()
	go(kit.p(0.,0.,-.94),kit.right)
	abacus_s(WEST_S+.16,EDGE_S-.16,"2027010100314159265358979323846")
	side_e(EDGE_S-.10)
	abacus_s(-.86,BACK_B-.14,"1234567890112358132134558914427")
func abacus_s(a: float,b: float,show: String) -> void:
	const LOW := F2_S+.10
	const TOP := F2_S+.88
	const BAR := F2_S+.61
	for y: float in [LOW-.05,TOP-.04]: kit.box("sb_ebony",a,b,y,y+.09,-.075,.075)
	kit.box("sb_ebony",a,b,BAR-.02,BAR+.02,-.06,.06)
	var n := roundi((b-a)/.245)
	for i in n:
		var u := lerpf(a,b,(i+.5)/n)
		stick("wb_pine",kit.p(u,LOW,0.),kit.p(u,TOP,0.),.022)
		if i%3==1: kit.box("pz_ivory",u-.016,u+.016,BAR-.008,BAR+.008,-.068,-.06)
		var k := int(show[i%show.length()])
		var ys: Array[float] = [BAR+.024 if k>=5 else TOP-.125]
		for j in 4: ys.append(BAR-.024-.080*(j+1) if j<k%5 else LOW+.045+.080*(3-j))
		for y: float in ys: kit.turn("sb_bead",kit.p(u,y,0.),[[.076,.030],[.038,.104],[.0,.030]],8)

# 종탑. 수업을 마치면 선생님이 줄을 당긴다
func belfry_s() -> void:
	face_b()
	var o: Vector3 = kit.p(12.25,0.,2.67)
	kit.turn("sb_clap",o,[[8.05,.92],[6.4,.92]],8)
	kit.turn("cf_red",o,[[8.20,.0],[8.20,1.06],[8.06,1.06],[8.04,.92]],8)
	kit.turn("cf_red",o,[[7.16,.93],[7.16,1.0],[7.02,1.0],[7.02,.93]],8)
	for i in 8:
		var q := Vector3(sin(TAU*i/8.),0.,cos(TAU*i/8.))*.84
		stick("gk_white",o+q+Vector3.UP*8.2,o+q+Vector3.UP*9.22,.13)
		var q2 := Vector3(sin(TAU*(i+1)/8.),0.,cos(TAU*(i+1)/8.))*.84
		for y: float in [8.34,8.52]: stick("gk_white",o+q+Vector3.UP*y,o+q2+Vector3.UP*y,.045)
		stick("gk_white",o+q.lerp(q2,.12)+Vector3.UP*9.0,o+q.lerp(q2,.5)+Vector3.UP*9.2,.05)
		stick("gk_white",o+q2.lerp(q,.12)+Vector3.UP*9.0,o+q.lerp(q2,.5)+Vector3.UP*9.2,.05)
	kit.turn("sb_clap",o,[[9.30,1.06],[9.20,1.06],[9.20,.0]],8)
	kit.turn("sb_slate",o,[[10.95,.03],[10.3,.32],[9.72,.72],[9.28,1.22]],8)
	kit.turn("cf_red",o,[[9.32,1.24],[9.22,1.24],[9.20,1.0]],8)
	kit.turn("cf_brass",o,[[11.42,.0],[11.30,.03],[11.16,.09],[11.04,.05],[10.92,.06]],8)
	kit.turn("cf_brass",o,[[9.06,.0],[9.05,.06],[8.96,.15],[8.74,.20],[8.62,.29],[8.60,.24],[8.60,.0]],12)      # 종
	stick("cf_iron",o+Vector3.UP*9.05,o+Vector3.UP*9.22,.04)
	stick("wb_pine",o+Vector3.UP*8.62,o+Vector3.UP*8.25,.024)
	town.lamp(o+Vector3.UP*8.8,"ffcf8c",1.6,2.2)
	for w: float in [0.,PI*.5]:      # 시계 두 개: 큰길과 마당 쪽
		var n := Vector3(sin(WAY_B+w),0.,cos(WAY_B+w))
		var x := Vector3(n.z,0.,-n.x)
		for i in 12: stick("cf_red",o+Vector3.UP*7.62+n*.95+(x*cos(TAU*i/12.)+Vector3.UP*sin(TAU*i/12.))*.34,o+Vector3.UP*7.62+n*.95+(x*cos(TAU*(i+1)/12.)+Vector3.UP*sin(TAU*(i+1)/12.))*.34,.06)
		town.face("gk_clock",o+Vector3.UP*7.95+n*.96-x*.33,x,Vector3.DOWN,Vector2(.66,.66),Vector2.ZERO,null,Vector2i.ONE,true)

# 2층 교실
func class_s() -> void:
	face_b()
	const A := WEST_S+.12
	const B := EAST_S-.17
	const C := FRONT_S+.17
	const D := BACK_B-.12
	kit.flat("of_plank",A,B,C,D,DESK_S)
	kit.flat("of_plank",A,B,C,D,5.50,true)
	kit.flank("of_room",A,DESK_S,5.2,C,D,1.)
	kit.slab("of_room",[Vector2(A,5.2),Vector2(B,5.2),Vector2(B,DESK_S),Vector2(A,DESK_S)],D,5.2)
	board("sb_wall",Rect2(10.6,DESK_S-.06,3.05,1.93),D-.02)
	go(kit.p(A+.02,0.,C),kit.deep)      # 서쪽 벽의 칠판. 마당에서 마주 보인다
	board("sb_wall",Rect2(.85,DESK_S-.06,3.05,1.93),.0)
	face_b()
	for k: Array in [[10.9,1.5],[13.4,1.5],[13.4,3.7],[10.9,3.7]]:
		kit.box("cf_iron",k[0]-.52,k[0]+.52,5.34,5.39,k[1]-.06,k[1]+.06)
		kit.box("cf_bulb",k[0]-.50,k[0]+.50,5.30,5.34,k[1]-.03,k[1]+.03)
		town.lamp(kit.p(k[0],4.85,k[1]),"ffdf9f",1.15,3.2)
	var way := WAY_B+PI*.5
	kit.box("of_plank",14.45,14.80,DESK_S+.535,DESK_S+.565,.75,4.65)
	for k: Array in [[1.20,"sb_kid_flick"],[2.20,"sb_miss_raise"],[3.20,"sb_kid_flick"]]: life.later.append([k[1],kit.p(14.20,DESK_S,k[0]),way])
	life.later.append(["sb_sensei_read",kit.p(13.1,DESK_S,2.75),way-.35])
	kit.box("of_plank",10.1,13.9,DESK_S+.535,DESK_S+.565,.52,.86)
	for k: Array in [[10.7,"sb_miss_raise"],[11.9,"sb_kid_flick"],[13.1,"sb_miss_raise"]]: life.later.append([k[1],kit.p(k[0],DESK_S,1.10),WAY_B])

	# 툇마루의 아이들: 알을 미는 아이 둘, 전철에 손을 흔드는 아이
	life.later.append(["sb_kid_rail",kit.p(EDGE_S-.52,F2_S+.20,2.9),WAY_B+PI*.5])
	life.later.append(["sb_kid_rail",kit.p(13.7,F2_S+.20,-.50),WAY_B])
	life.later.append(["sb_miss_wave",kit.p(11.9,F2_S+.20,-.50),WAY_B])
	kit.box("of_plank",EDGE_S-.78,EDGE_S-.24,F2_S,F2_S+.20,2.1,3.7)      # 작은 아이를 위한 디딤판
	kit.box("of_plank",11.3,14.3,F2_S,F2_S+.20,-.78,-.24)
	# 1층 앞방: 상장과 트로피
	board("sb_prize",Rect2(9.5,-.28,5.5,2.19),1.25)
	kit.flat("of_plank",9.5,15.,FRONT_S,1.25,-.3)
	kit.flat("sb_clap",9.5,15.,FRONT_S,1.25,2.0,true)
	for e: Array in [[9.5,1.],[15.,-1.]]: kit.flank("sb_clap",e[0],-.3,2.,FRONT_S,1.25,e[1])
	for u: float in [10.5,12.4,14.1]: town.lamp(kit.p(u,1.75,.62),"ffd08a",.95,1.9)

# 현관: 활짝 연 문 안에 신발장
func hall_s() -> void:
	side_e()
	var h := DOOR_S
	kit.box("of_room",h.position.x-.3,h.end.x+.3,h.position.y,2.3,1.50,1.54)
	board("sb_geta",Rect2(h.position.x-.08,-.42,1.86,1.62),1.48)
	board("sb_shoe",Rect2(h.get_center().x-.36,1.28,.72,.25),1.48)
	kit.flat("of_plank",h.position.x-.3,h.end.x+.3,.55,1.5,-.34)
	kit.flat("of_step",h.position.x-.3,h.end.x+.3,.0,.56,h.position.y)
	kit.box("of_plank",h.position.x-.3,h.end.x+.3,-.5,-.34,.54,.58)
	kit.flat("sb_clap",h.position.x-.3,h.end.x+.3,.0,1.5,2.2,true)
	for e: Array in [[h.position.x-.05,1.],[h.end.x+.05,-1.]]: kit.flank("sb_clap",e[0],-.5,2.2,.0,1.5,e[1])
	town.lamp(kit.p(h.get_center().x,1.70,.75),"ffd498",.75,2.6)
	kit.turn("br_globe",kit.p(h.get_center().x,1.95,.75),[[.22,.0],[.19,.10],[.08,.13],[.0,.06],[.0,.0]],12)
	kit.casing("cf_red",h.grow(.10),-.01,Vector2i(1,1),.10,.10,.0)
	for s: float in [-1.,1.]:      # 밖으로 젖힌 문
		var c := h.position.x if s<0. else h.end.x
		kit.casing("cf_red",Rect2(c-.80 if s<0. else c,h.position.y+.02,.80,2.0),-.08,Vector2i(2,1),.07,.05,.04)
		board("of_lace",Rect2((c-.80 if s<0. else c)+.07,.55,.66,.90),-.07)
		kit.box("cf_red",(c-.80 if s<0. else c)+.05,(c-.80 if s<0. else c)+.75,-.45,.50,-.085,-.06)
	for i in 5:      # 지금 벗어 둔 신
		for s: float in [-.055,.055]: kit.box(["cf_red","gk_white","cf_slate","gk_white","cf_ochre"][i],2.34+i*.29+s-.04,2.34+i*.29+s+.04,-.5,-.43,.20+.06*(i%2),.42+.06*(i%2))
	# 문 옆 세로 간판과 벽보, 등
	side_e(EDGE_S-.02)
	kit.box("cf_iron",1.43,1.93,.10,2.04,-.06,.02)
	board("sb_vert",Rect2(1.45,.12,.46,1.90),-.07)
	kit.box("cf_iron",4.02,5.06,.42,1.24,-.04,.0)
	board("sb_bill",Rect2(4.04,.44,1.0,.78),-.05)
	for u: float in [1.68,4.54]:
		stick("cf_iron",kit.p(u,2.16,.0),kit.p(u,2.18,-.34),.022)
		kit.turn("gk_paint1",kit.p(u,2.07,-.36),[[.13,.0],[.11,.05],[.03,.13],[.0,.14]],10)
	town.lamp(kit.p(1.68,1.85,-.75),"ffcf92",.6,2.2)
	# 디딤돌과 우산꽂이
	for i in 2: kit.box("of_step",2.02,3.92,-2.0,YARD_S-.10-.14*i,-.34-.30*i,.1)
	kit.turn("ot_tin",kit.p(1.80,YARD_S,.55),[[.46,.0],[.46,.15],[.0,.13]],12)
	for i in 4: kit.beam(["cf_red","of_drape1","cf_brass","cf_slate"][i],kit.p(1.74+i*.04,YARD_S+.05,.55),kit.p(1.68+i*.08,YARD_S+.82,.52+i*.03),.035,.035)

# 큰길 모퉁이: 골목 안 가게들의 쇠판, 화분, 빵집과의 틈
func corner_s() -> void:
	face_b()
	const D := -1.0
	kit.box("cf_iron",14.92,15.90,-.42,1.05,D-.03,D+.02)
	board("cy_way",Rect2(14.94,-.41,.94,1.44),D-.035)
	stick("cf_iron",kit.p(15.41,1.30,D),kit.p(15.41,1.30,D-.40),.022)
	kit.turn("gk_paint1",kit.p(15.41,1.18,D-.40),[[.13,.0],[.11,.05],[.03,.13],[.0,.14]],10)
	town.lamp(kit.p(15.41,1.05,D-.65),"ffcf92",.5,1.9)
	for k: Array in [[9.5,10.85],[11.25,12.6],[13.0,14.35]]:      # 기둥 사이의 꽃 상자
		kit.box("cf_red",k[0],k[1],YARD_S,YARD_S+.34,-.96,-.68)
		kit.box("gk_white",k[0]-.02,k[1]+.02,YARD_S+.30,YARD_S+.36,-.98,-.66)
		for i in 7:
			var g: Vector3 = kit.p(lerpf(k[0]+.1,k[1]-.1,i/6.),YARD_S+.30,-.82)
			blade_p(["qt_fern","qt_grass0"][i%2],g,.40+.08*(i%3))
			kit.turn(["cf_red","of_drape1","pz_ivory"][i%3],g+Vector3.UP*(.20+.05*(i%2)),[[.09,.0],[.06,.06],[.02,.05],[.0,.0]],7)
	kit.box("wb_pine",8.50,9.34,-2.0,1.25,-.62,-.57)
	for i in 4: kit.box("cf_beam",8.50+i*.27,8.56+i*.27,-2.0,1.33,-.66,-.55)
	for y: float in [-.9,.9]: kit.box("cf_beam",8.48,9.34,y,y+.09,-.67,-.55)
	town.lamp(kit.p(12.8,1.9,-.45),"ffcf92",.45,3.0)
	town.lamp(kit.p(10.4,1.9,-.45),"ffcf92",.45,2.8)
	for u: float in [10.4,12.8]: kit.turn("br_globe",kit.p(u,2.02,-.45),[[.20,.0],[.17,.09],[.07,.12],[.0,.05],[.0,.0]],12)
	# 두 집 사이 흙덩이를 덮은 덤불
	for i in 64:
		var b := Vector3(dice.randf_range(-44.3,-42.5),0.,dice.randf_range(-46.6,-42.6))
		var t := (b.x+44.3)/1.8
		var n: MeshInstance3D = town.loose(["bw_bush0","bw_bush1"][i%2],b+Vector3.UP*lerpf(8.9,6.5,t)+Vector3.UP*dice.randf_range(-.7,.25))
		n.scale = Vector3.ONE*dice.randf_range(.8,1.35)

# 아이들 자전거. 어른 것을 그대로 줄여 회랑에 세운다
func kids_s() -> void:
	side_e(EDGE_S)
	var at := []
	for k: Array in [[1.25,.52,1,.05],[-.25,.50,3,-.06],[4.55,.56,0,.04]]: at.append([kit.p(k[0],YARD_S+.005,k[1]),kit.right+kit.deep*float(k[3]),k[2]])
	for k: Array in at:
		var node := Node3D.new()
		node.position = k[0]
		node.scale = Vector3.ONE*.70
		home_s.add_child(node)
		town.stage = node
		town.bins = {}
		cycle_(Vector3.ZERO,k[1],k[2])
		town.pack()
