extends "res://pixel/homes/Lane.gd"
# 한적한 자리의 가정집 마당(QuietLife.gd 가 부른다). 할머니, 부부, 고등학생 딸이 산다. 장마가 잠깐 갠 저녁.
# 물건은 쓰는 자리에만 모은다: 현관(드나들기), 부엌 앞(물 쓰는 일), 오른쪽 끝(쉬기, 말리기, 기르기). 사이의 바닥은 비워 둔다.
# 자리는 집 앞벽의 좌표(u 오른쪽, d 는 벽 안쪽이라 마당은 음수). 실제 가정집 마당 사진에서 자주 본 것만 넣었다.
const F := 18.02
var dice := RandomNumberGenerator.new()
var life: RefCounted
var midway: GDScript = load("res://pixel/Midway1.gd")
var bushes: Array = []    # 수국 포기: [밑동, 반너비]. 걸을 때 비켜 가게(QuietWalk.gd)
var hung: Array = []      # 바람에 흔들리는 것: [마디, 처음 기울기, 세기, 엇갈림]

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 624
	start(life.village,Vector3(-91.03,0.,-74.25),.2)
	ground()
	porch()
	water()
	store()
	veranda()
	laundry()
	patch()
	hedge()

# 마당 끝(담 위)까지의 d
func rim(u: float) -> float:
	var x := -91.03+u*cos(.2)
	return -(midway.hill(x)-(-74.25-u*sin(.2)))*cos(.2)

func stick(title: String,a: Vector3,b: Vector3,w := .05) -> void: kit.beam(title,a,b,w,w)
func crate(title: String,side: String,u: float,y: float,d: float,deep: float,top := "",big := 1.) -> void:
	var s: Vector2 = town.extent(title)*big
	board(title,Rect2(u-s.x*.5,y,s.x,s.y),d-deep)
	for e: float in [-1.,1.]: kit.flank(side,u+e*s.x*.5,y,y+s.y,d-deep,d,e)
	if top: town.face(top,kit.p(u-s.x*.5,y+s.y,d),kit.right,-kit.deep,Vector2(s.x,deep),Vector2.ZERO,null,Vector2i.ONE,true)

# 세워 두거나 매단 그림 한 장. 앞뒤에서 다 보인다. o 는 위 가운데
func sheet(title: String,o: Vector3,big := 1.,way := .2,lean := 0.) -> void:
	var s: Vector2 = town.extent(title)*big
	var x := Basis(Vector3.UP,way).x
	life.cloth(title,o-x*s.x*.5,x,(Vector3.DOWN+Basis(Vector3.UP,way).z*lean).normalized(),s)
func stand_(title: String,o: Vector3,big := 1.,turns := 2) -> void:      # 밑동이 o. 엇갈려 세워 어디서 봐도 부피가 있다
	for k in turns: sheet(title,o+Vector3.UP*town.extent(title).y*big,big,.2+PI*k/turns+.15)

# --- 바닥: 처마 밑의 시멘트, 현관까지의 디딤돌, 빨래와 텃밭으로 가는 돌 -----------------
func ground() -> void:
	var u := 3.45
	while u<14.0:
		var w := minf(1.32,14.0-u)
		kit.box("hu_conc",u,u+w-.02,F-.1,F+.05,-.92,.0)
		u += w
	for k: Array in [[.55,-.62,.46],[1.25,-.80,.42],[2.0,-.72,.50],[2.75,-.82,.44],[14.3,-1.35,.38],[13.7,-1.72,.42],[15.1,-1.55,.40],[15.8,-1.72,.44],[17.35,-1.62,.40]]:
		var ring := []
		for i in 7: ring.append(kit.p(k[0]+cos(TAU*i/7.+k[0])*k[2]*.52*(1.+.12*sin(i*2.3+k[0])),F+.035,k[1]+sin(TAU*i/7.+k[0])*k[2]*.42))
		for i in range(1,6): kit._tri("ot_granite",[ring[0],ring[i+1],ring[i]],[Vector2.ZERO,Vector2(.3,.1*i),Vector2(.3,.1*i+.1)],Vector3.UP)
		for i in 7: kit.quad("ot_granite",[ring[(i+1)%7],ring[i],ring[i]+Vector3.DOWN*.05,ring[(i+1)%7]+Vector3.DOWN*.05],[Vector2(0,0),Vector2(.2,0),Vector2(.2,.05),Vector2(0,.05)])

# --- 현관: 드나드는 자리 ------------------------------------------------------
func porch() -> void:
	board("fy_name",Rect2(1.30,19.45,.17,.33),-.05)
	crate("fy_post","cf_red",.98,19.12,0.,.16,"cf_red",1.)
	crate("fy_milk","fy_name",3.50,F+.05,-.02,.20,"cf_white")
	town.loose("rm_umbrellas",kit.p(3.62,F+.05,-.42))
	# 비 온 뒤 펴서 말리는 우산 하나
	var o: Vector3 = kit.p(.42,F+.30,-.42)
	var tilt := Basis(Vector3(.8,0,.6).normalized(),1.15)
	for i in 8:      # 살 여덟, 두 단으로 휜 천
		var rib := func(k: int,r: float,y: float) -> Vector3: return o+tilt*Vector3(cos(TAU*k/8.)*r,y,sin(TAU*k/8.)*r)
		var title := "tk_blue" if i%2 else "cf_white"
		var v := [rib.call(i,.28,.15),rib.call(i+1,.28,.15),rib.call(i+1,.47,.0),rib.call(i,.47,.0)]
		var t := [Vector2(0,0),Vector2(.2,0),Vector2(.35,.25),Vector2(0,.25)]
		var top: Vector3 = o+tilt*Vector3(0,.21,0)
		kit._tri(title,[top,v[1],v[0]],[Vector2(.1,0),Vector2(.2,.25),Vector2(0,.25)],tilt.y)
		kit._tri(title,[top,v[0],v[1]],[Vector2(.1,0),Vector2(0,.25),Vector2(.2,.25)],-tilt.y)
		kit.quad(title,v,t)
		kit.quad(title,[v[1],v[0],v[3],v[2]],[t[1],t[0],t[3],t[2]])
		stick("cf_iron",v[0],v[3],.010)
	stick("cf_iron",o+tilt*Vector3(0,.26,0),o+tilt*Vector3(0,-.50,0),.018)
	# 대비와 쓰레받기는 기둥 옆에
	sheet("fy_broom",kit.p(4.28,F+1.31,-.09),1.,.2,.16)
	kit.box("cf_red",4.42,4.66,F+.05,F+.08,-.32,-.08)
	kit.box("cf_red",4.42,4.66,F+.05,F+.20,-.10,-.07)
	stick("of_step",kit.p(4.54,F+.12,-.09),kit.p(4.54,F+.78,-.03),.022)
	# 창 밑의 화분 셋: 딸이 학교에서 가져온 나팔꽃, 할머니의 만년청
	stand_("fy_asagao",kit.p(5.0,F+.05,-.36),1.)
	stand_("fy_pot0",kit.p(5.42,F+.05,-.30),1.)
	stand_("fy_pot1",kit.p(5.80,F+.05,-.34),.95)
	# 딸의 자전거 한 대
	life.bike("bike_b",kit.p(4.55,F,-1.28),.26)

# --- 부엌 앞: 물 쓰는 자리 -----------------------------------------------------
func water() -> void:
	# 처마 밑의 두 칸짜리 세탁기와 호스
	crate("fy_washer","fy_washer_side",6.78,F+.05,-.06,.44,"fy_washer_top")
	stick("sl_grey",kit.p(7.10,F+.55,-.10),kit.p(7.62,F+.70,-.10),.03)
	kit.box("cf_red",6.5,6.78,F+.90,F+1.08,-.30,-.12)      # 가루비누 상자
	kit.box("cf_white",6.52,6.76,F+.95,F+1.02,-.305,-.30)
	# 시멘트 물받이와 수도: 기둥 하나에 놋꼭지
	var a := 7.45
	var b := 8.25
	kit.box("hu_conc",a,b,F+.02,F+.12,-.80,-.12)
	for w: Array in [[a,a+.08,-.80,-.12],[b-.08,b,-.80,-.12],[a,b,-.80,-.72],[a,b,-.20,-.12]]: kit.box("hu_conc",w[0],w[1],F+.1,F+.30,w[2],w[3])
	kit.flat("kg_water0",a+.08,b-.08,-.72,-.20,F+.16)
	kit.box("hu_conc",7.78,7.92,F+.1,F+.92,-.20,-.06)
	stick("cf_brass",kit.p(7.85,F+.80,-.18),kit.p(7.85,F+.80,-.34),.035)
	stick("cf_brass",kit.p(7.85,F+.80,-.33),kit.p(7.85,F+.70,-.34),.03)
	stick("cf_brass",kit.p(7.79,F+.87,-.27),kit.p(7.91,F+.87,-.27),.022)
	stick("cf_brass",kit.p(7.85,F+.80,-.27),kit.p(7.85,F+.87,-.27),.018)
	stick("pz_red",kit.p(7.85,F+.78,-.30),kit.p(7.87,F+.60,-.31),.014)      # 꼭지에 건 그물 속 비누
	kit.turn("cf_white",kit.p(7.87,F+.52,-.31),[[.09,.0],[.07,.03],[.02,.03],[.0,.0]],6)
	# 양은 대야와 양동이, 빨래판을 기댄 나무통, 솔
	kit.turn("ot_tin",kit.p(8.02,F+.17,-.48),[[.13,.22],[.0,.16]],12)
	kit.turn("kg_water0",kit.p(8.02,F+.17,-.48),[[.10,.0],[.10,.20]],12)
	pail(7.28,-.66,"tk_blue")
	kit.turn("sl_woodl",kit.p(8.62,F+.05,-.52),[[.26,.0],[.26,.02],[.10,.02]],4)
	kit.turn("of_plank",kit.p(8.62,F+.05,-.55),[[.27,.27],[.0,.23]],14)
	kit.turn("ot_soil",kit.p(8.62,F+.05,-.55),[[.10,.0],[.10,.24]],12)
	for y: float in [.06,.20]: kit.turn("ot_tin",kit.p(8.62,F+.05+y,-.55),[[.022,.265],[.0,.262]],14)
	kit.beam("fy_slat",kit.p(8.52,F+.12,-.66),kit.p(8.60,F+.62,-.20),.22,.02)
	# 벽에 건 파란 호스 한 타래. 끝은 물받이로
	var was_: Vector3 = Vector3.ZERO
	for i in 46:
		var t := TAU*i/14.
		var q: Vector3 = kit.p(8.14+cos(t)*(.17+i*.0012),F+1.12+sin(t)*(.19+i*.0010),-.05-i*.0016)
		if i: stick("tk_blue",was_,q,.026)
		was_ = q
	stick("tk_blue",was_,kit.p(8.18,F+.36,-.20),.026)
	# 해 드는 턱에 세워 말리는 흰 운동화
	sheet("fy_shoes",kit.p(7.66,F+.46,-.76),1.,.2,-.35)
	# 부엌 창턱의 냄비와 병, 연통
	for i in 4: kit.turn(["ot_tin","cf_brass","ot_pot_glaze"][i%3],kit.p(8.62+i*.34,18.98,.22),[[.20,.0],[.20,.09],[.0,.08]],8)
	town.lamp(kit.p(9.2,20.2,.7),"ffc070",2.6,3.2)
	kit.pipe("sl_grey",10.22,-.12,20.0,21.0,.07)
	kit.turn("ot_tin",kit.p(10.22,21.0,-.12),[[.12,.0],[.08,.14],[.0,.10]],8)
	# 가스통 둘: 사슬로 매고, 관이 벽으로 들어간다
	for i in 2:
		var q: Vector3 = kit.p(10.36+i*.40,F+.05,-.24)
		kit.turn("sl_grey",q,[[1.22,.0],[1.22,.10],[1.10,.11],[1.06,.15],[.98,.18],[.06,.18],[.0,.15]],12)
		kit.turn("cf_brass",q,[[1.32,.0],[1.32,.03],[1.2,.03]],8)
		kit.turn("cf_red",q,[[.80,.183],[.72,.183]],12)
		stick("cf_iron",q+Vector3.UP*1.27,kit.p(10.56,F+1.52,-.05),.02)
	kit.box("sl_grey",10.44,10.68,F+1.45,F+1.66,-.14,0.)
	for y: float in [.62,.95]: stick("cf_iron",kit.p(10.14,F+y,-.43),kit.p(10.94,F+y,-.43),.012)
	# 처마에 매단 양파. 유월에 캔 것을 여름내 먹는다
	stick("of_step",kit.p(6.45,20.86,-.40),kit.p(8.30,20.86,-.40),.035)
	for i in 6: 
		for k in 2: sheet("fy_onion",kit.p(6.6+i*.31,20.86-dice.randf()*.05,-.40),dice.randf_range(.88,1.05),.2+PI*.5*k+i*.4)

func pail(u: float,d: float,title: String) -> void:
	kit.turn(title,kit.p(u,F+.05,d),[[.26,.145],[.24,.15],[.0,.11]],12)
	kit.turn("kg_water0",kit.p(u,F+.05,d),[[.18,.0],[.18,.135]],12)
	var last: Vector3 = kit.p(u-.145,F+.30,d)
	for i in range(1,7):
		var q: Vector3 = kit.p(u-cos(PI*i/6.)*.145,F+.30-sin(PI*i/6.)*.03,d-sin(PI*i/6.)*.13)
		stick("cf_iron",last,q,.012)
		last = q

# --- 작은 함석 헛간과 기대 둔 연장 -----------------------------------------------
func store() -> void:
	var a := 11.02
	var b := 12.08
	kit.slab("hu_tin",[Vector2(a,F+1.62),Vector2(a+.42,F+1.62),Vector2(a+.42,F),Vector2(a,F)],-.78,F+1.62)
	for e: Array in [[a,-1.],[b,1.]]: kit.flank("hu_tin",e[0],F,F+1.62,-.78,0.,e[1])
	kit.box("k0" if town.sizes.has("k0") else "cf_iron",a+.42,b,F,F+1.62,-.70,-.68)      # 열린 문 안의 어둠
	kit.slab("hu_tinb",[Vector2(a+.62,F+1.56),Vector2(b-.02,F+1.56),Vector2(b-.02,F+.04),Vector2(a+.62,F+.04)],-.80,F+1.56)
	kit.box("cf_iron",a+.66,a+.70,F+.75,F+.90,-.83,-.80)
	var q := [kit.p(a-.10,F+1.90,.0),kit.p(b+.10,F+1.90,.0),kit.p(b+.10,F+1.62,-.98),kit.p(a-.10,F+1.62,-.98)]
	kit.quad("hu_tinr",q,[Vector2(0,0),Vector2(1.26,0),Vector2(1.26,1.0),Vector2(0,1.0)])
	kit.box("cf_beam",a-.10,b+.10,F+1.57,F+1.62,-.97,-.93)
	for k: Array in [[a+.12,.36,"ot_foam"],[a+.62,.30,"cf_beam"]]: kit.turn("ot_pot_clay",kit.p(k[0]+.1,F+1.80,-.38),[[.16,.0],[.16,.11],[.0,.08]],9)      # 지붕 위의 빈 화분
	# 괭이와 갈퀴, 말아 둔 그물
	stick("of_step",kit.p(b+.13,F+.0,-.66),kit.p(b+.10,F+1.45,-.06),.032)
	kit.box("cf_iron",b+.03,b+.21,F+1.36,F+1.50,-.10,-.06)
	stick("of_step",kit.p(b+.26,F+.0,-.60),kit.p(b+.22,F+1.52,-.05),.028)
	for i in 6: stick("ot_tin",kit.p(b+.22,F+1.50,-.06),kit.p(b+.08+i*.055,F+1.66,-.14),.012)

# --- 툇마루: 쉬는 자리 --------------------------------------------------------
func veranda() -> void:
	const A := 14.45
	const B := 18.45
	const Y := 18.44
	for i in 7: kit.box("of_plank",A,B,Y-.035,Y+(i%2)*.003,-.86+i*.123,-.86+i*.123+.117)
	kit.box("cf_beam",A,B,Y-.14,Y-.035,-.86,-.78)
	for i in 5:
		var u := lerpf(A+.08,B-.08,i/4.)
		kit.box("cf_beam",u-.05,u+.05,F+.05,Y-.1,-.84,-.75)
		kit.box("ot_granite",u-.11,u+.11,F-.05,F+.06,-.91,-.69)
	# 밑에 밀어 넣은 것: 빈 병 상자, 금 간 대야, 남은 기와와 널
	town.crate("cl_cases","cl_cases",kit.p(15.0,F,-.42),.36,.2,true,Vector2(.42,.29))
	kit.turn("tk_blue",kit.p(17.75,F,-.45),[[.0,.21],[.12,.17],[.12,.0]],12)
	for i in 5: kit.box("mw_tileb",16.95,17.30,F+i*.035,F+i*.035+.025,-.62+i*.01,-.30)
	for i in 3: kit.box("sl_wood",15.4,16.75,F+i*.04,F+i*.04+.03,-.36,-.20)
	# 디딤돌과 벗어 둔 슬리퍼
	kit.box("ot_granite",15.55,16.75,F-.05,F+.17,-1.32,-.92)
	for k: Array in [[15.72,-1.22,"cf_red"],[16.42,-1.20,"tk_blue"]]:
		for e: float in [0.,.125]:
			kit.box("of_plank" if k[2]=="tk_blue" else "sl_woodl",k[0]+e,k[0]+e+.095,F+.17,F+.195,k[1],k[1]+.24)
			kit.box(k[2],k[0]+e,k[0]+e+.095,F+.195,F+.225,k[1]+.07,k[1]+.11)
	# 방석, 쟁반의 수박과 보리차
	for u: float in [15.15,17.35]: kit.box("fy_cushion",u-.21,u+.21,Y,Y+.05,-.62,-.22)
	kit.turn("cf_red",kit.p(16.02,Y,-.40),[[.025,.0],[.025,.19],[.0,.17]],14)
	for k: Array in [[15.95,-.44,.3],[16.06,-.36,1.5]]: sheet("fy_melon",kit.p(k[0],Y+.24,k[1]),.8,k[2])
	kit.turn("o3" if town.sizes.has("o3") else "cf_brass",kit.p(16.42,Y,-.34),[[.24,.0],[.24,.045],[.17,.05],[.0,.06]],10)
	for u: float in [16.30,16.55]: kit.turn("rm_glass" if town.sizes.has("rm_glass") else "sl_ivory",kit.p(u,Y,-.52),[[.10,.032],[.0,.026]],8)
	# 돼지 모기향
	var p: Vector3 = kit.p(17.95,Y,-.52)
	kit.turn("pz_ivory",p,[[.17,.0],[.16,.06],[.10,.095],[.04,.09],[.0,.06]],10)
	kit.turn("cf_iron",p+(-kit.right)*.085+Vector3.UP*.06,[[.07,.0],[.07,.035],[.0,.035],[.0,.0]],8)
	for e: float in [-.04,.04]: kit.turn("pz_ivory",p+Vector3.UP*.15+kit.deep*e,[[.045,.0],[.0,.022]],4)
	life.puffs.append([p+Vector3.UP*.16,0.,.9,.05,.20,0.])
	life.puffs.append([p+Vector3.UP*.16,.5,.9,.05,.20,2.])
	# 처마의 발: 한쪽은 내리고 한쪽은 말아 올렸다. 풍경과 맑음 인형
	sheet("fy_sudare",kit.p(17.55,20.62,-.80),.98)
	stick("w5" if town.sizes.has("w5") else "sl_woodl",kit.p(14.5,20.55,-.80),kit.p(16.2,20.55,-.80),.13)
	for u: float in [14.7,16.0]: stick("cf_beam",kit.p(u,20.48,-.80),kit.p(u,20.72,-.80),.15)
	stick("cf_beam",kit.p(14.4,20.70,-.80),kit.p(18.5,20.70,-.80),.05)
	for e: float in [14.42,18.48]: stick("cf_beam",kit.p(e,20.70,-.82),kit.p(e,20.72,.0),.05)
	sway("fy_teru",kit.p(16.45,20.64,-.72),1.15,.10,0.)
	sway("fy_strip",kit.p(15.35,20.40,-.72),1.1,.45,1.3)
	kit.turn("rm_furin" if town.sizes.has("rm_furin") else "tk_blue",kit.p(15.35,20.40,-.72),[[.10,.0],[.095,.035],[.05,.055],[.0,.045]],10)

# 바람에 흔들리는 가벼운 것. 매단 점이 축이다
func sway(title: String,o: Vector3,big: float,much: float,late: float) -> void:
	var s: Vector2 = town.extent(title)*big
	var node := Node3D.new()
	town.stage.add_child(node)
	node.position = o
	for k in 2:
		var part: MeshInstance3D = town.loose(title,Vector3.ZERO,false)
		part.reparent(node,false)
		part.position = Vector3(0,-s.y,0)
		part.scale = Vector3.ONE*big
		part.rotation.y = .2+PI*k
	hung.append([node,much,late])

# --- 빨래: 담 쪽 볕 드는 데 장대 두 줄. 저녁이라 어머니가 걷는 참이다 ---------------------
func laundry() -> void:
	const A := 9.7
	const B := 14.15
	var far := func(u: float,k: float) -> float: return rim(u)+.62+k*.5
	for u: float in [A,B]:
		var o: Vector3 = kit.p(u,F,far.call(u,.5))
		kit.turn("hu_conc",o,[[.16,.0],[.16,.17],[.0,.22]],10)
		kit.turn("sl_grey",o,[[1.98,.0],[1.98,.026],[.14,.026]],8)
		kit.beam("sl_grey",kit.p(u,F+1.82,far.call(u,-.15)),kit.p(u,F+1.82,far.call(u,1.15)),.035,.035)
		for k in 2: kit.beam("sl_grey",kit.p(u,F+1.82,far.call(u,float(k))),kit.p(u,F+1.93,far.call(u,float(k))+.05*(1. if k else -1.)),.03,.03)
	for k in 2: kit.beam("of_alu",kit.p(A-.25,F+1.875,far.call(A-.25,float(k))),kit.p(B+.25,F+1.875,far.call(B+.25,float(k))),.034,.034)
	var tilt := atan2(far.call(B,0.)-far.call(A,0.),B-A)
	# 길 쪽은 옷, 집 쪽은 홑이불과 수건. 끝의 빈자리는 벌써 걷은 데
	var u := A+.10
	for c: Array in [["fy_shirt",1.,1],["fy_shirt",1.,1],["fy_skirt",1.,0],["fy_gym",1.,1],["fy_shorts",1.,0],["fy_tank",1.,1],["fy_socks",1.,2]]:
		var s: Vector2 = town.extent(c[0])*c[1]
		var o: Vector3 = kit.p(u+s.x*.5,F+(1.80 if c[2]==1 else 1.875),far.call(u+s.x*.5,0.))
		sheet(c[0],o,c[1],.2+tilt+dice.randfn()*.10,dice.randfn()*.06)
		if c[2]==1:      # 옷걸이
			stick("cf_iron",o+kit.right*-.20+Vector3.DOWN*.035,o+Vector3.UP*.02,.012)
			stick("cf_iron",o+kit.right*.20+Vector3.DOWN*.035,o+Vector3.UP*.02,.012)
			stick("cf_iron",o+Vector3.UP*.01,o+Vector3.UP*.085,.012)
		elif c[2]==0:
			for e: float in [-.17,.17]: kit.box("cf_red" if e>0. else "tk_blue",u+s.x*.5+e-.012,u+s.x*.5+e+.012,F+1.84,F+1.92,far.call(u+s.x*.5,0.)-.02,far.call(u+s.x*.5,0.)+.02)
		u += s.x+.035
	u = A+.12
	for c: Array in [["bw_wash0",1.25,1.30],["bw_wash1",.42,.72],["bw_wash2",.40,.70],["bw_wash1",.42,.66],["fy_kappo",.81,.94]]:
		life.cloth(c[0],kit.p(u,F+1.89,far.call(u,1.)),(kit.right+kit.deep*tan(tilt)).normalized(),(Vector3.DOWN+Vector3(0,0,dice.randf_range(.02,.08))).normalized(),Vector2(c[1],c[2]))
		u += c[1]+.05
	# 걷은 빨래를 담은 바구니
	var o: Vector3 = kit.p(13.35,F,far.call(13.35,1.)+.42)
	kit.turn("tk_blue",o,[[.24,.27],[.22,.28],[.0,.21]],12)
	kit.turn("sl_ivory",o,[[.30,.0],[.29,.12],[.22,.24]],9)
	kit.turn("bw_wash1",o+Vector3(.06,.03,.02),[[.31,.0],[.30,.07],[.22,.14]],7)

# --- 할머니의 텃밭 -----------------------------------------------------------
func patch() -> void:
	const A := 15.0
	const B := 18.7
	var front_ := func(u: float) -> float: return rim(u)+.42
	var back_ := func(u: float) -> float: return rim(u)+1.95
	for i in 9:      # 흙 두둑과, 엎어 박은 기와로 두른 가
		var a := lerpf(A,B,i/9.)
		var b := lerpf(A,B,(i+1)/9.)
		kit.quad("pz_soil",[kit.p(a,F+.10,back_.call(a)),kit.p(b,F+.10,back_.call(b)),kit.p(b,F+.10,front_.call(b)),kit.p(a,F+.10,front_.call(a))],[Vector2(a,0),Vector2(b,0),Vector2(b,1.5),Vector2(a,1.5)])
		for f: Callable in [front_,back_]: kit.box("mw_tileb",a+.02,b-.02,F-.05,F+.15,f.call(a)-.02,f.call(a)+.03)
	for i in 5:
		for u: float in [A,B]: kit.box("mw_tileb",u-.02,u+.03,F-.05,F+.15,lerpf(front_.call(u),back_.call(u),i/5.)+.02,lerpf(front_.call(u),back_.call(u),(i+1)/5.)-.02)
	# 뒷줄(담 쪽) 오이 그물, 가운데 토마토, 앞줄 가지
	for i in 3:
		var u := A+.35+i*1.30
		if i<2: sheet("fy_kyuri",kit.p(u+.65,F+.10+1.44,rim(u+.65)+.72),1.,.2)
		for e: float in [-.02,.02]: stick("of_step",kit.p(u,F,rim(u)+.72+e*9.),kit.p(u,F+1.62,rim(u)+.72-e),.028)
	stick("of_step",kit.p(A+.2,F+1.55,rim(A+.2)+.72),kit.p(A+3.1,F+1.55,rim(A+3.1)+.72),.028)
	for i in 6: stand_("fy_tomato%d"%(i%2),kit.p(A+.38+i*.52,F+.08,rim(A+.38+i*.52)+1.22),dice.randf_range(.88,1.05))
	for i in 5: stand_("fy_nasu",kit.p(A+.45+i*.66,F+.08,rim(A+.45+i*.66)+1.68),dice.randf_range(.85,1.1))
	for k: Array in [[A+.2,"cf_white"],[A+1.9,"cf_white"]]: kit.box(k[1],k[0],k[0]+.07,F+.08,F+.26,back_.call(k[0])-.12,back_.call(k[0])-.105)      # 이름표

# --- 담 위의 좁은 흙: 수국과 남천. 화분을 늘어놓지 않는다 ------------------------------
func hedge() -> void:
	var leaf := []
	var balls := [[],[]]
	for k: Array in [[2.5,.36,.50,0,7],[3.3,.30,.42,1,5],[7.1,.38,.54,0,8],[8.0,.30,.42,1,5]]: hydrangea(kit.p(k[0],F,rim(k[0])+.46),k[1],k[2],k[4],leaf,balls[k[3]])
	for k: Array in [[-92.2,.40,.62,0,8],[-78.6,.36,.55,1,7]]: hydrangea(Vector3(k[0],midway.road(k[0]),midway.hill(k[0])+.58),k[1],k[2],k[4],leaf,balls[k[3]])      # 길가 담 밑
	life.quiet.scatter("fy_hydraleaf",leaf)
	for k in 2: life.quiet.scatter("fy_hydra%d"%k,balls[k])
	# 남천 한 그루: 가는 줄기 여럿에 잔잎
	var o: Vector3 = kit.p(5.6,F,rim(5.6)+.42)
	for i in 6:
		var top := o+Vector3(dice.randfn()*.16,dice.randf_range(.8,1.25),dice.randfn()*.10)
		stick("cf_beam",o+Vector3((i-2.5)*.03,0,0),top,.018)
		for j in 16:
			var q := top+Vector3(dice.randfn()*.15,-dice.randf()*.35,dice.randfn()*.15)
			var x := Vector3(dice.randfn(),dice.randfn()*.4,dice.randfn()).normalized()*.05
			var y := x.cross(Vector3(dice.randfn(),1.,dice.randfn())).normalized()*.13
			kit.quad("ot_leaf_herb",[q-x,q+x,q+x*.6+y,q-x*.6+y],[Vector2(0,0),Vector2(.05,0),Vector2(.05,.07),Vector2(0,.07)])

# 수국 한 포기: 넓은 잎이 겹겹이 바깥으로 눕고 그 위에 둥근 꽃송이가 얹힌다
func hydrangea(o: Vector3,r: float,high: float,bloom: int,leaf: Array,balls: Array) -> void:
	bushes.append([o,r])
	for i in int(150*r/.35):
		var a := dice.randf()*TAU
		var t := sqrt(dice.randf())
		var out := Vector3(cos(a),0,sin(a))
		var n := (out*(.35+t*.9)+Vector3.UP*(1.1-t*.6)+Vector3(dice.randfn(),0,dice.randfn())*.22).normalized()
		var side := n.cross(out.rotated(Vector3.UP,dice.randfn()*.5)).normalized()
		leaf.append(Transform3D(Basis(side,side.cross(n)*-1.,n)*dice.randf_range(.8,1.25),o+out*r*t+Vector3.UP*high*(1.-.75*t*t)*dice.randf_range(.45,1.)))
	for i in bloom:
		var a := i*2.4
		var t := sqrt((i+.5)/bloom)*.85
		var q := o+Vector3(cos(a),0,sin(a))*r*t+Vector3.UP*(high*(1.-.55*t*t)+.05)
		for k in 3: balls.append(Transform3D(Basis(Vector3.UP,PI*k/3.+a)*Basis(Vector3.RIGHT,-.35)*dice.randf_range(.85,1.1),q))

func tick(now: float) -> void:
	for k: Array in hung: k[0].rotation = Vector3(sin(now*1.7+k[2])*k[1]*.5,sin(now*.6+k[2])*k[1],sin(now*2.3+k[2]*2.)*k[1]*.6)
