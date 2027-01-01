extends RefCounted
# 큰길 건너 비탈의 흰 이층집. 아래층 왼쪽은 붉은 벽돌과 아치문, 오른쪽은 안으로 들어간 현관, 동쪽 벽에 갈색 철계단.
# 벽 꺾임과 창·문·난간·계단의 자리는 본편의 뼈대(Bones.gd, 본편 Trackside.gd 와 RailOffice.gd)에서 재 왔고, 겉의 모든 면은 도트로 새로 지었다.
# 자리는 Kit 의 좌표다: u 는 앞벽의 왼쪽 끝에서 오른쪽으로, y 는 본편의 기준 높이에서 위로, d 는 벽 안쪽으로(앞벽은 -.97, 벽돌은 -1.04).
const ZERO := Vector3(-57.186,4.92,-33.105)
const WAY := .267
const LONG := 15.5
const WALL := -.97
const BRICK := -1.04
const BACK := 5.2
const WIDES := [Rect2(2.095,3.425,3.69,1.59),Rect2(7.605,3.425,3.69,1.59)]
const SLIM := Rect2(12.606,3.425,.468,1.59)
const ARCHES := [4.23,5.65,7.31]
const HALL := .34      # 현관 뒷벽
const FLOOR := -.80
var town: Control
var kit: RefCounted

func build(village: RefCounted,_spec: Dictionary) -> void:
	town = village.town
	kit = load("res://pixel/Kit.gd").new()
	kit.town = town
	kit.stand(ZERO,WAY)
	upper()
	band()
	brick()
	entry()
	porch()
	sides()
	stair()
	clutter()
	rooms(village)

# ---- 위층
func upper() -> void:
	kit.punched("of_front",0.,LONG,2.25,5.72,WALL,WIDES+[SLIM],5.72)
	kit.flat("of_side",8.95,LONG,WALL,HALL,2.25,true)
	for h: Rect2 in WIDES+[SLIM]: window(h,4 if h.size.x>1. else 1)

# 벽 두께만큼 들어간 알루미늄 창. 짝마다 앞뒤로 어긋난다
func window(h: Rect2,n: int) -> void:
	for s: float in [1.,-1.]: kit.flank("of_side",h.position.x if s>0. else h.end.x,h.position.y,h.end.y,WALL,WALL+.24,s)
	kit.flat("of_side",h.position.x,h.end.x,WALL,WALL+.24,h.end.y,true)
	kit.flat("of_side",h.position.x,h.end.x,WALL,WALL+.24,h.position.y)
	kit.casing("of_alu",h,WALL+.07,Vector2i(1,1),.055,.16)
	var w := (h.size.x-.11)/n
	for i in n: kit.casing("of_alu",Rect2(h.position.x+.055+i*w-.012,h.position.y+.055,w+.024,h.size.y-.11),WALL+(.10 if i%3 else .055),Vector2i(1,1),.036,.034)
	kit.box("of_alu",h.position.x-.06,h.end.x+.06,h.position.y-.055,h.position.y,WALL-.10,WALL+.05)
	kit.box("of_alu",h.position.x-.05,h.end.x+.05,h.end.y+.005,h.end.y+.045,WALL-.13,WALL)
	if n>1:      # 창 밑의 낙하 방지 살
		for y: float in [.30,.46]: kit.box("of_alu",h.position.x+.02,h.end.x-.02,h.position.y+y,h.position.y+y+.022,WALL-.05,WALL-.03)
		for i in 5: kit.box("of_alu",h.position.x+.02+i*(h.size.x-.06)/4.,h.position.x+.04+i*(h.size.x-.06)/4.,h.position.y,h.position.y+.48,WALL-.055,WALL-.02)

# 지붕을 가린 윗띠와 납작한 지붕
func band() -> void:
	const A := -.22
	const B := 16.38
	kit.slab("of_band",[Vector2(A,6.84),Vector2(B,6.84),Vector2(B,5.08),Vector2(A,5.08)],-1.07,6.84)
	kit.flat("of_side",A,B,-1.07,WALL,5.08,true)
	kit.flat("of_side",A,0.,WALL,BACK,5.08,true)
	kit.flat("of_side",LONG,B,WALL,BACK,5.08,true)
	kit.flank("of_side",A,5.08,6.84,-1.07,BACK,-1.)
	kit.flank("of_side",B,5.08,6.84,-1.07,BACK,1.)
	kit.flat("hu_conc",A,B,-1.07,BACK,6.70)
	kit.box("of_alu",A-.05,B+.05,6.82,6.90,-1.13,-.98)
	kit.box("of_alu",A-.05,A+.06,6.82,6.90,-1.0,BACK)
	kit.box("of_alu",B-.06,B+.05,6.82,6.90,-1.0,BACK)
	# 옥상의 물탱크와 안테나, 환기통
	kit.turn("sl_grey",kit.p(12.6,6.7,2.6),[[1.45,.0],[1.40,.45],[1.30,.55],[.40,.55],[.40,.0]],14)
	for q: Vector2 in [Vector2(-.4,-.4),Vector2(.4,-.4),Vector2(.4,.4),Vector2(-.4,.4)]: kit.box("cf_iron",12.6+q.x-.03,12.6+q.x+.03,6.7,7.12,2.6+q.y-.03,2.6+q.y+.03)
	kit.box("cf_iron",3.38,3.42,6.7,9.3,1.98,2.02)
	for i in 7: kit.box("cf_iron",3.4-.55+i*.05,3.4+.55-i*.05,8.2+i*.15,8.216+i*.15,1.992,2.008)
	for u: float in [6.2,9.1]: kit.turn("ot_tin",kit.p(u,6.7,.6),[[.62,.0],[.55,.17],[.50,.17],[.50,.08],[.0,.08]],10)

# ---- 벽돌
func arched(u: float,y0: float,w: float,h: float,grow := 0.) -> Array:
	var ring := []
	var r := w*.5+grow
	for i in 11: ring.append(Vector2(u-cos(PI*i/10.)*r,y0+h-w*.5+sin(PI*i/10.)*r))
	ring.append(Vector2(u+r,y0-grow))
	ring.append(Vector2(u-r,y0-grow))
	return ring

func brick() -> void:
	const TOP := 2.25
	var holes := []
	for u: float in ARCHES: holes.append(Rect2(u-.26,-.52,.52,2.33))
	kit.punched("of_brick",0.,.54,-1.03,TOP,BRICK,[],TOP)
	kit.punched("of_brick",2.12,8.95,-1.03,TOP,BRICK,holes,TOP)
	for h: Rect2 in holes:
		var u := h.get_center().x
		# 네모 구멍의 위쪽 귀를 벽돌로 메워 아치로 만든다
		var arc := arched(u,h.position.y,h.size.x,h.size.y)
		for s in 2:
			var tip := Vector2(h.position.x if s==0 else h.end.x,h.end.y)
			for i in range(0,5): tri_("of_brick",tip,arc[i if s==0 else 10-i],arc[i+1 if s==0 else 9-i],BRICK,TOP)
		for i in 10:      # 세워 쌓은 벽돌 테
			var a: float = PI*(i+.5)/10.
			var o := Vector2(u,h.end.y-.26)
			var n := Vector2(-cos(a),sin(a))
			kit.beam("of_solid",kit.p(o.x+n.x*.265,o.y+n.y*.265,BRICK-.012),kit.p(o.x+n.x*.40,o.y+n.y*.40,BRICK-.012),.078,.05)
		kit.flank("of_solid",h.position.x,h.position.y,h.end.y-.2,BRICK,BRICK+.20,1.)
		kit.flank("of_solid",h.end.x,h.position.y,h.end.y-.2,BRICK,BRICK+.20,-1.)
		for i in 10: kit.quad("of_solid",[kit.p(arc[i].x,arc[i].y,BRICK+.2),kit.p(arc[i+1].x,arc[i+1].y,BRICK+.2),kit.p(arc[i+1].x,arc[i+1].y,BRICK),kit.p(arc[i].x,arc[i].y,BRICK)],[Vector2(0,0),Vector2(.08,0),Vector2(.08,.2),Vector2(0,.2)])
		kit.box("of_step",u-.34,u+.34,h.position.y-.06,h.position.y,BRICK-.09,BRICK+.18)
		# 납선으로 나눈 붙박이창
		for i in 10: kit.beam("cf_iron",kit.p(arc[i].x,arc[i].y,BRICK+.15),kit.p(arc[i+1].x,arc[i+1].y,BRICK+.15),.05,.04)
		for x: float in [h.position.x+.02,h.end.x-.02]: kit.box("cf_iron",x-.02,x+.02,h.position.y,h.end.y-.26,BRICK+.13,BRICK+.17)
		for y: float in [h.position.y+.02,.10,.72,1.34]: kit.box("cf_iron",h.position.x,h.end.x,y-.014,y+.014,BRICK+.135,BRICK+.165)
		kit.box("cf_iron",u-.010,u+.010,h.position.y,h.end.y-.02,BRICK+.14,BRICK+.16)
	# 벽돌 위의 띠와 굽
	kit.box("of_solid",0.,.54,2.03,2.25,BRICK-.035,BRICK)
	kit.box("of_solid",2.12,8.98,2.03,2.25,BRICK-.035,BRICK)
	kit.slab("of_base",[Vector2(0,-1.03),Vector2(.54,-1.03),Vector2(.54,-2.3),Vector2(0,-2.3)],BRICK-.05,-1.03)
	kit.slab("of_base",[Vector2(2.12,-1.03),Vector2(8.95,-1.03),Vector2(8.95,-2.3),Vector2(2.12,-2.3)],BRICK-.05,-1.03)
	kit.flat("of_step",2.12,8.95,BRICK-.05,BRICK,-1.03)
	kit.flank("of_brick",8.95,-1.03,2.25,BRICK,HALL,1.)

func tri_(title: String,a: Vector2,b: Vector2,c: Vector2,d: float,high: float) -> void:
	if (b-a).cross(c-a)>0.: kit.slab(title,[a,c,b],d,high)
	else: kit.slab(title,[a,b,c],d,high)

# ---- 아치문. 벽돌 안으로 들어가 널문과 좁은 유리문이 나란하다
func entry() -> void:
	const IN := -.20
	kit.flank("of_brick",.54,-1.1,1.95,BRICK,IN,1.)
	kit.flank("of_brick",2.12,-1.1,1.95,BRICK,IN,-1.)
	for i in 12:      # 완만한 아치
		var a := (i-5.5)/6.
		kit.beam("of_solid",kit.p(1.33+a*.79,1.50-.14*a*a,BRICK-.03),kit.p(1.33+a*.86,1.75-.14*a*a,BRICK-.03),.135,.10)
	kit.slab("of_brick",[Vector2(.54,2.25),Vector2(2.12,2.25),Vector2(2.12,1.60),Vector2(.54,1.60)],BRICK,2.25)
	kit.flat("of_solid",.54,2.12,BRICK,IN,1.52,true)
	kit.slab("cf_frame",[Vector2(.54,1.6),Vector2(2.12,1.6),Vector2(2.12,-1.1),Vector2(.54,-1.1)],IN,1.6)
	kit.slab("of_plank",[Vector2(.60,1.44),Vector2(1.27,1.44),Vector2(1.27,-1.05),Vector2(.60,-1.05)],IN-.05,1.44)
	kit.casing("cf_frame",Rect2(.56,-1.08,.75,2.56),IN-.05,Vector2i(1,1),.05,.08)
	kit.casing("cf_frame",Rect2(1.33,-1.08,.75,2.56),IN-.05,Vector2i(1,3),.055,.08)
	kit.slab("cf_warm",[Vector2(1.38,1.43),Vector2(2.03,1.43),Vector2(2.03,-1.03),Vector2(1.38,-1.03)],IN-.02,1.43)
	for u: float in [1.21,1.41]: kit.box("cf_brass",u-.012,u+.012,-.15,.35,IN-.13,IN-.10)
	kit.box("cf_brass",.72,1.02,.62,.66,IN-.08,IN-.05)      # 우편 구멍
	# 네 단
	for j in 4:
		var y := -1.57+.16*j
		var d := -1.29+j*.235
		kit.box("of_step",.54,2.12,y-.5,y,d,-.2)
		kit.box("of_solid",.54,2.12,y-.03,y+.006,d-.018,d+.02)
	kit.box("cf_iron",.80,1.86,-1.085,-1.065,-.50,-.24)
	# 양옆의 벽등
	for u: float in [.27,2.36]:
		kit.box("cf_iron",u-.04,u+.04,1.20,1.50,BRICK-.03,BRICK)
		kit.box("cf_iron",u-.012,u+.012,1.45,1.47,BRICK-.18,BRICK)
		kit.turn("cf_iron",kit.p(u,1.40,BRICK-.17),[[.12,.0],[.07,.09],[.05,.095],[.05,.0]],8)
		kit.turn("cf_bulb",kit.p(u,1.18,BRICK-.17),[[.26,.0],[.26,.055],[.02,.045],[.0,.0]],8)
		kit.turn("cf_iron",kit.p(u,1.15,BRICK-.17),[[.05,.0],[.05,.06],[.0,.03],[.0,.0]],8)
		town.lamp(kit.p(u,1.25,BRICK-.42),"ffb466",1.1,2.9)

# ---- 안으로 들어간 현관
func porch() -> void:
	kit.slab("of_side",[Vector2(8.95,2.25),Vector2(LONG,2.25),Vector2(LONG,FLOOR),Vector2(8.95,FLOOR)],HALL,2.25)
	kit.flat("of_step",8.95,13.8,-.72,HALL,FLOOR)
	kit.box("of_step",8.95,LONG,-1.75,FLOOR,-.72,-.5)
	kit.box("of_base",8.95,LONG,-2.3,-.99,-.92,-.6)
	# 유리문 둘, 나무문, 높은 창 둘
	for u: float in [9.12,10.25]:
		var h := Rect2(u,FLOOR+.10,1.1,2.14)
		kit.casing("of_alu",h,HALL-.05,Vector2i(1,1),.05,.12)
		kit.casing("of_alu",Rect2(u+.05,h.position.y+.05,1.,2.04),HALL-.06,Vector2i(2,1),.035,.05,.05)
		kit.box("of_alu",u,u+1.1,1.06,1.11,HALL-.10,HALL)
		kit.slab("of_shop",[Vector2(u+.05,1.39),Vector2(u+1.05,1.39),Vector2(u+1.05,h.position.y+.05),Vector2(u+.05,h.position.y+.05)],HALL-.022,1.4)
		for q: float in [.05,.74]: kit.slab("of_lace",[Vector2(u+q,1.39),Vector2(u+q+.31,1.39),Vector2(u+q+.26,h.position.y+.05),Vector2(u+q+.03,h.position.y+.05)],HALL-.030,1.39)
	kit.casing("cf_frame",Rect2(11.48,FLOOR+.02,.76,2.02),HALL-.05,Vector2i(1,1),.055,.12)
	kit.slab("of_plank",[Vector2(11.53,1.17),Vector2(12.19,1.17),Vector2(12.19,FLOOR),Vector2(11.53,FLOOR)],HALL-.04,1.17)
	kit.box("cf_brass",12.08,12.13,.10,.24,HALL-.10,HALL-.04)
	for u: float in [12.64,13.16]:
		kit.slab("cf_warm",[Vector2(u+.04,.95),Vector2(u+.48,.95),Vector2(u+.48,.59),Vector2(u+.04,.59)],HALL-.02,1.)
		kit.casing("of_alu",Rect2(u,.555,.52,.43),HALL-.04,Vector2i(1,1),.036,.07)
		for i in 5: kit.box("cf_iron",u+.06+i*.095,u+.075+i*.095,.57,.97,HALL-.09,HALL-.075)
	# 흰 기둥, 벽돌 기둥, 오른쪽 끝의 벽
	kit.box("of_side",11.05,11.39,-1.0,2.25,-1.10,-.66)
	kit.box("of_alu",11.02,11.42,2.12,2.25,-1.13,-.63)
	kit.box("of_alu",11.02,11.42,-1.0,-.86,-1.13,-.63)
	for f: Array in [[13.52,13.84]]:
		kit.slab("of_brick",[Vector2(f[0],2.12),Vector2(f[1],2.12),Vector2(f[1],-.94),Vector2(f[0],-.94)],-1.11,2.12)
		kit.flank("of_brick",f[0],-.94,2.12,-1.11,-.80,-1.)
		kit.box("of_alu",f[0]-.02,f[1]+.02,2.07,2.15,-1.13,-.80)
	kit.slab("of_side",[Vector2(13.84,2.25),Vector2(LONG,2.25),Vector2(LONG,-1.0),Vector2(13.84,-1.0)],WALL-.02,2.25)
	kit.flank("of_side",13.80,-1.0,2.25,WALL,HALL,-1.)
	kit.box("of_base",13.84,LONG,-1.05,-.62,WALL-.06,WALL-.02)
	# 난간: 위아래 가로대와 엇댄 살
	for bay: Vector2 in [Vector2(8.95,11.05),Vector2(11.39,13.52)]:
		var w := (bay.y-bay.x)/3.
		for j in 3:
			var x := bay.x+w*j
			kit.beam("pz_ivory",kit.p(x,-.14,-.87),kit.p(x+w*.5,-.68,-.87),.05,.05)
			kit.beam("pz_ivory",kit.p(x+w*.5,-.68,-.87),kit.p(x+w,-.14,-.87),.05,.05)
			if j: kit.box("pz_ivory",x-.03,x+.03,-.74,-.05,-.92,-.82)
		kit.box("pz_ivory",bay.x,bay.y,-.12,-.045,-.94,-.80)
		kit.box("pz_ivory",bay.x,bay.y,-.76,-.70,-.92,-.82)
	# 천장의 둥근 등 둘
	for u: float in [10.1,12.5]:
		kit.turn("cf_bulb",kit.p(u,2.12,-.25),[[.13,.0],[.13,.13],[.04,.12],[.0,.0]],10)
		town.lamp(kit.p(u,1.75,-.35),"ffc88a",1.25,3.6)
	# 안의 물건: 칠판, 우산꽂이, 화분
	kit.beam("cf_frame",kit.p(13.10,FLOOR,-.34),kit.p(13.10,.05,-.10),.03,.03)
	kit.quad("of_chalk",[kit.p(12.80,.10,-.18),kit.p(13.40,.10,-.18),kit.p(13.40,-.74,-.42),kit.p(12.80,-.74,-.42)],[Vector2(0,0),Vector2(.62,0),Vector2(.62,.87),Vector2(0,.87)])
	kit.turn("ot_tin",kit.p(11.0,FLOOR,.10),[[.52,.0],[.52,.13],[.0,.11],[.0,.0]],10)
	for i in 3: kit.beam(["cf_red","cf_slate","of_lace"][i],kit.p(10.96+i*.04,FLOOR+.05,.10),kit.p(10.92+i*.08,FLOOR+.92,.08-i*.03),.035,.035)
	for k: Array in [[9.05,.17,.30],[11.62,.14,.24],[12.45,.15,.26]]: plant(k[0],FLOOR,-.45,k[1],k[2])

func plant(u: float,y: float,d: float,r: float,high: float) -> void:
	kit.turn("ot_pot_clay",kit.p(u,y,d),[[high,.0],[high,r*.86],[high,r],[high-.05,r],[high-.05,r*.9],[.0,r*.66],[.0,.0]],12)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(u)
	for i in 26:      # 잎을 한 장씩
		var a := dice.randf()*TAU
		var out: Vector3 = kit.right*cos(a)+kit.deep*sin(a)
		var o: Vector3 = kit.p(u,y+high,d)+out*r*dice.randf()*.6
		var tip := o+out*dice.randf_range(.08,.24)+Vector3.UP*dice.randf_range(.10,.42)
		var side := out.cross(Vector3.UP)*dice.randf_range(.05,.09)
		kit.quad("ot_leaf_camellia",[tip-side,tip+side,o+side*.7,o-side*.7],[Vector2(0,0),Vector2(.068,0),Vector2(.068,.11),Vector2(0,.11)])

# ---- 옆벽과 뒷벽
func sides() -> void:
	kit.flank("of_side",0.,2.25,5.10,WALL,BACK,-1.)
	kit.flank("of_brick",0.,-1.03,2.25,BRICK,BACK,-1.)
	kit.flank("of_base",0.,-2.6,-1.03,BRICK,BACK,-1.)
	if not town.quiet: kit.flank("of_side",LONG,-1.0,5.10,WALL,BACK,1.)      # --quiet 에서는 QuietSoroban.gd 가 주산 교실의 벽을 짓는다
	kit.flank("of_base",LONG,-2.6,-1.0,WALL-.02,BACK,1.)
	for e: Array in [[0.,-1.],[LONG,1.]]: kit.flat("hu_conc",e[0]-.01,e[0]+.01,WALL,BACK,2.25)
	kit.quad("of_side",[kit.p(LONG,6.8,BACK),kit.p(0,6.8,BACK),kit.p(0,-2.4,BACK),kit.p(LONG,-2.4,BACK)],[Vector2(0,0),Vector2(LONG,0),Vector2(LONG,9.2),Vector2(0,9.2)])
	# 빗물 홈통
	for u: float in [.16,LONG-.16]:
		kit.pipe("sl_grey",u,WALL-.07,-1.4,5.08,.045)
		for y: float in [-.6,.9,2.5,4.1]: kit.box("cf_iron",u-.07,u+.07,y,y+.03,WALL-.13,WALL)

# ---- 동쪽 벽의 갈색 철계단. 열일곱 단을 올라 위층 문 앞의 참에 닿는다
func stair() -> void:
	const N := 17
	const LOW := -.48
	const TOP := 2.70
	const D0 := -.70
	const D1 := 2.55
	const A := LONG+.06
	const B := LONG+.88
	for u: float in [A,B]:
		kit.beam("rl_steel",kit.p(u,LOW-.02,D0),kit.p(u,TOP-.13,D1),.05,.20)
		if u==B:
			for h: float in [.52,.97]: kit.beam("rl_steel",kit.p(u,LOW+h,D0),kit.p(u,TOP+h,D1),.04,.04)
	for i in N:
		var t := (i+.5)/N
		var y := lerpf(LOW,TOP,t)
		var d := lerpf(D0,D1,t)
		kit.box("rl_steel",A,B,y,y+.03,d-.13,d+.13)
		if i%2==0: kit.box("rl_steel",B-.012,B+.012,y,y+.97,d-.012,d+.012)
	kit.box("rl_steel",A,B+.06,TOP-.10,TOP,D1,4.05)
	for i in 13: kit.box("pz_ivory",B-.01,B+.01,TOP,TOP+1.02,D1+.05+i*.117,D1+.07+i*.117)
	kit.box("pz_ivory",B-.03,B+.03,TOP+1.0,TOP+1.05,D1,4.05)
	for d: float in [D1+.05,4.0]: kit.box("rl_steel",B-.04,B+.04,-2.3,TOP,d-.04,d+.04)
	kit.box("of_plank",LONG,LONG+.05,TOP,TOP+1.95,2.90,3.72)
	kit.box("of_alu",LONG,LONG+.62,TOP+2.12,TOP+2.17,2.7,3.92)
	town.lamp(kit.p(LONG+.5,TOP+1.85,3.3),"ffcf96",1.,3.2)
	kit.box("cf_bulb",LONG+.02,LONG+.14,TOP+1.98,TOP+2.09,3.2,3.42)
	kit.box("hu_conc",A,B+.05,-2.3,LOW,-1.15,-.70)

# ---- 벽에 붙은 것
func clutter() -> void:
	ac(14.55,2.62)
	ac(6.72,2.52)
	# 계량기와 전선관
	var m := 1.38 if town.quiet else .0      # --quiet 에서는 그 밑에 골목 안 가게들의 쇠판이 걸린다
	kit.box("ot_box",14.72,15.02,.35+m,.80+m,WALL-.16,WALL)
	kit.pipe("cf_iron",14.87,WALL-.05,.80+m,2.25,.014)
	kit.box("ot_meter",14.32,14.56,.42+m,.76+m,WALL-.12,WALL)
	# 전선이 들어오는 애자와 관
	kit.box("cf_iron",.52,.56,4.9,5.6,WALL-.16,WALL-.12)
	for y: float in [5.0,5.25,5.5]: kit.turn("pz_ivory",kit.p(.54,y,WALL-.18),[[.07,.0],[.07,.03],[.0,.035],[.0,.0]],7)
	for i in 5: plant(3.0+i*.92+(i%2)*.1,-2.18,BRICK-.34,.15+.03*(i%3),.24+.05*(i%2))

# 실외기. 받침, 둥근 살망, 배관
func ac(u: float,y: float) -> void:
	kit.box("pz_ivory",u-.39,u+.39,y,y+.54,WALL-.36,WALL-.06)
	kit.turn_flat("cf_iron",u-.09,y+.27,WALL-.365,.215)
	for i in 7:
		var q := -.18+i*.06
		var w := sqrt(maxf(.0,.21*.21-q*q))
		kit.box("of_alu",u-.09-w,u-.09+w,y+.27+q-.006,y+.27+q+.006,WALL-.385,WALL-.372)
	for x: float in [-.30,.30]: kit.box("cf_iron",u+x-.02,u+x+.02,y-.05,y,WALL-.38,WALL)
	kit.pipe("of_lace",u+.33,WALL-.03,y+.1,y+.95,.03)

# ---- 창 안. 불 켜진 방은 집 묶음 밖에 따로 세운다
func rooms(village: RefCounted) -> void:
	var was: Array = [town.stage,town.bins]
	var home := Node3D.new()
	home.name = "B2397_rooms"
	town.street.add_child(home)
	town.stage = home
	town.bins = {}
	kit.stand(ZERO,WAY)
	const A := WALL+.25
	const B := 1.7
	for k in 2:
		var h: Rect2 = WIDES[k]
		var u0 := h.position.x-.5
		var u1 := h.end.x+.5
		kit.punched("of_room",u0,u1,2.7,5.3,A,[h],5.3)
		town.face("of_room",kit.p(u0,5.3,B),kit.right,Vector3.DOWN,Vector2(u1-u0,2.6))
		kit.flat("bk_ceil",u0,u1,A,B,5.28,true)
		kit.flat("of_plank",u0,u1,A,B,2.7)
		kit.flank("of_side",u0,2.7,5.3,A,B,1.)
		kit.flank("of_side",u1,2.7,5.3,A,B,-1.)
		if k==0:
			town.lamp(kit.p(3.4,4.7,.3),"ffc27a",2.0,4.2)
			kit.turn("cf_bulb",kit.p(3.4,4.72,.4),[[.20,.0],[.18,.15],[.03,.22],[.0,.0]],12)
			kit.box("cf_iron",3.39,3.41,4.92,5.28,.39,.41)
			kit.box("cf_beam",2.7,4.7,3.5,3.56,.3,1.0)
			for u: float in [2.9,3.7,4.4]: kit.box(["of_drape1","cf_red","bk_paper"][int(u*2.)%3],u,u+.22,3.56,3.56+.12+.06*int(u),.5,.7)
		else:
			town.lamp(kit.p(9.9,4.6,.6),"9fb6d8",.55,3.6)
			kit.box("cf_bulb",10.55,10.75,3.75,3.95,1.2,1.4)
			town.lamp(kit.p(10.6,3.95,1.0),"ffb060",.8,2.2)
		drapes(h,k)
	kit.punched("of_side",SLIM.position.x-.1,SLIM.end.x+.1,3.3,5.2,A,[SLIM],5.2)
	kit.slab("cf_warm",[Vector2(12.5,5.2),Vector2(13.2,5.2),Vector2(13.2,3.3),Vector2(12.5,3.3)],A+.3,5.2)
	# 벽돌 안쪽: 아치창 뒤의 은은한 가게
	for u: float in ARCHES:
		town.face("of_shop",kit.p(u-.5,2.1,.35),kit.right,Vector3.DOWN,Vector2(1.,2.9))
		kit.slab("of_lace",[Vector2(u-.28,1.85),Vector2(u-.05,1.85),Vector2(u-.17,-.52),Vector2(u-.28,-.52)],BRICK+.24,1.85)
		kit.slab("of_lace",[Vector2(u+.05,1.85),Vector2(u+.28,1.85),Vector2(u+.28,-.52),Vector2(u+.17,-.52)],BRICK+.24,1.85)
		kit.turn("ot_pot_glaze",kit.p(u,-.50,BRICK+.27),[[.22,.0],[.22,.04],[.16,.03],[.08,.08],[.0,.06],[.0,.0]],10)
		kit.flank("cf_ochre",u-.5,-.8,2.1,BRICK+.22,.35,1.)
		kit.flank("cf_ochre",u+.5,-.8,2.1,BRICK+.22,.35,-1.)
	town.pack()
	for h: Rect2 in WIDES+[SLIM]: kit.glass([Vector2(h.position.x,h.end.y),h.end,Vector2(h.end.x,h.position.y),h.position],WALL+.08,home,.16)
	for u: float in ARCHES: kit.glass(arched(u,-.52,.52,2.33),BRICK+.15,home,.14)
	town.stage = was[0]
	town.bins = was[1]

# 양옆으로 걷은 커튼과 레이스
func drapes(h: Rect2,k: int) -> void:
	var top := h.end.y+.05
	var low := h.position.y-.05
	kit.box("cf_beam",h.position.x-.1,h.end.x+.1,top,top+.04,WALL+.28,WALL+.32)
	var cloth := "of_drape%d"%k
	for f: Array in ([[.0,.52,.40],[3.15,3.69,3.28]] if k==0 else [[.0,.9,.9],[2.75,3.69,2.75]]):
		var a: float = h.position.x+f[0]
		var b: float = h.position.x+f[1]
		var c: float = h.position.x+f[2]
		if k==0 and f[0]<1.: kit.slab(cloth,[Vector2(a,top),Vector2(b,top),Vector2(c,low+.6),Vector2(b-.08,low),Vector2(a,low)],WALL+.30,top)
		else: kit.slab(cloth,[Vector2(a,top),Vector2(b,top),Vector2(b,low),Vector2(a,low)],WALL+.30,top)
	for i in 2:
		var a := h.position.x+(.55 if i==0 else 2.35)+k*.35
		kit.slab("of_lace",[Vector2(a,top),Vector2(a+.75,top),Vector2(a+.75,low),Vector2(a,low)],WALL+.34,top)
