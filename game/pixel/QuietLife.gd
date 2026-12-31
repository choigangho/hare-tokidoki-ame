extends "res://pixel/homes/Lane.gd"
# 한적한 자리(Quiet.gd)를 채우는 것: 저녁 짓는 하숙집을 가운데 두고, 방금까지 누가 하던 일이 보이게 놓는다.
# 처마의 곶감, 마당의 이불과 바둑 두는 노인, 부엌에서 새는 김, 담 밑 화분에 물 주는 사람, 난간에 넌 이불, 아래 지붕 위 빨래 널대, 그 너머로 겹겹이 선 집과 숲.
const F := 18.02
var dice := RandomNumberGenerator.new()
var quiet: RefCounted
var midway: GDScript = load("res://pixel/Midway1.gd")
var village: RefCounted
var souls: Array = []      # [사람, 처음 x, 길을 가로지르는 자리, 빠르기, 도는 길이]
var stay: Array = []
var smoke: Array = []
var works: RefCounted      # 배수로, 전봇대, 마당의 배, 담 위의 전철(QuietYard.gd)
var puffs: Array = []

func build(quiet_in: RefCounted) -> void:
	quiet = quiet_in
	village = quiet.town.village
	dice.seed = 77
	start(village,Vector3(-91.03,0.,-74.25),.2)
	var node := Node3D.new()
	node.name = "quiet_life"
	town.street.add_child(node)
	var was_: Array = [town.stage,town.bins]
	town.stage = node
	town.bins = {}
	lodging()
	yard()
	alley()
	roofs()
	hillside()
	works = load("res://pixel/QuietYard.gd").new()
	works.build(self)
	town.pack()
	town.stage = was_[0]
	town.bins = was_[1]
	for part in node.find_children("*","MeshInstance3D",true,false): part.material_override = village.airy(part.material_override)
	folk()
	steam()

func spot(x: float,t: float) -> Vector3: return Vector3(x,midway.road(x),lerpf(midway.sea(x),midway.hill(x)+.3,t))
func front(x: float) -> float: return -74.25-(x+91.03)*tan(.2)      # 하숙집 앞벽의 z

# 양쪽에서 보이는 천 한 장
func cloth(title: String,o: Vector3,x: Vector3,down: Vector3,size_in: Vector2) -> void:
	var t := [Vector2(0,0),Vector2(size_in.x,0),size_in,Vector2(0,size_in.y)]
	var q := [o,o+x*size_in.x,o+x*size_in.x+down*size_in.y,o+down*size_in.y]
	kit.quad(title,q,t)
	kit.quad(title,[q[1],q[0],q[3],q[2]],[t[1],t[0],t[3],t[2]])

func pots(o: Vector3,wide: float,n: int,big := 1.) -> void:
	for i in n:
		var title: String = ["plant0","plant1","plant2","qt_fern","qt_grass0","bw_bush0","bw_bush1"][dice.randi()%7]
		var q := o+Vector3((float(i)/maxi(n-1,1)-.5)*wide+dice.randfn()*.04,0.,dice.randf()*.12)
		if not title.begins_with("plant"): kit.turn(["ot_pot_clay","ot_pot_glaze","ot_pot_conc"][dice.randi()%3],q,[[.20,.0],[.20,.14],[.17,.14],[.0,.10]],8)
		var node: MeshInstance3D = town.loose(title,q+Vector3.UP*(.14 if not title.begins_with("plant") else 0.))
		node.scale = Vector3.ONE*dice.randf_range(.75,1.1)*big*(.42 if title.begins_with("bw") else 1.)

func lodging() -> void:
	# 처마 밑 곶감: 감나무에서 딴 것을 줄줄이 매단다
	for g: Array in [[6.9,8.0],[10.5,11.8]]:
		kit.beam("of_step",kit.p(g[0]-.1,21.0,-.42),kit.p(g[1]+.1,21.0,-.42),.035,.035)
		var u: float = g[0]
		while u<g[1]:
			for turn_: float in [0.,PI*.5]:
				var s: Vector2 = town.extent("bs_kaki")
				var x: Vector3 = kit.right.rotated(Vector3.UP,turn_)
				cloth("bs_kaki",kit.p(u,20.98-dice.randf()*.06,-.42)-x*s.x*.5,x,Vector3.DOWN,s)
			u += .19
	for u: float in [1.15,3.65]:
		var o: Vector3 = kit.p(u,19.75,-.5)
		town.loose("lantern",o)
		town.lamp(o+Vector3(0,.2,.25),"ff7a3c",1.6,2.8)
	# 부엌: 창 안에서 끓는 냄비, 밖으로 뺀 연통
	town.lamp(kit.p(9.2,20.2,.7),"ffc070",2.6,3.2)
	for i in 5: kit.turn(["ot_tin","cf_brass","ot_pot_glaze"][i%3],kit.p(8.55+i*.32,18.98,.22),[[.20,.0],[.20,.09],[.0,.08]],8)
	kit.pipe("sl_grey",10.3,-.12,20.0,21.0,.07)
	kit.turn("ot_tin",kit.p(10.3,21.0,-.12),[[.12,.0],[.08,.14],[.0,.10]],8)
	# 문 곁: 우산꽂이, 자전거, 장화 곁의 술 상자
	town.loose("umbrellas",kit.p(3.6,F,-.35))
	bike("bike_b",kit.p(5.3,F,-.45),.2)
	bike("bike_r",kit.p(5.6,F,-.75),.15)
	town.crate("cl_cases","cl_cases",kit.p(10.9,F,-.3),.36,.2,true)
	town.crate("cl_cases","cl_cases",kit.p(11.45,F,-.32),.36,.12,true)
	town.crate("crate","crate",kit.p(11.2,F+.86,-.32),.36,.3,true)
	pots(kit.p(7.6,F,-.3),1.2,4)
	for i in 5: kit.beam("of_step",kit.p(12.1+i*.07,F,-.5),kit.p(12.5+i*.05,F+2.3+i*.1,-.06),.04,.04)

func bike(title: String,o: Vector3,way: float) -> void:
	var b: MeshInstance3D = town.loose(title,o,false)
	b.rotation.y = way
	var back: MeshInstance3D = town.loose(title,o-Vector3(0,0,.01),false)
	back.rotation.y = way+PI
	back.scale.x = -1.

func yard() -> void:
	# 볕 든 마당 끝에 넌 이불과 홑이불. 장대 두 벌
	for k: Array in [[-85.0,-82.3,-1.75,[["bw_wash0",1.25,1.35],["bw_wash1",.95,.8]]],[-80.4,-77.9,-3.0,[["bw_futon",1.55,1.15],["bw_wash2",.7,.8]]]]:
		var z: float = midway.hill((k[0]+k[1])*.5)+k[2]
		for x: float in [k[0],k[1]]:
			kit.beam("of_step",Vector3(x,F-.1,z-.25),Vector3(x,F+2.05,z),.055,.055)
			kit.beam("of_step",Vector3(x,F-.1,z+.25),Vector3(x,F+2.05,z),.055,.055)
		kit.beam("of_alu",Vector3(k[0]-.25,F+2.02,z),Vector3(k[1]+.25,F+2.02,z),.035,.035)
		var x: float = k[0]+.12
		for c: Array in k[3]:
			cloth(c[0],Vector3(x,F+2.05,z),Vector3.RIGHT,(Vector3.DOWN+Vector3(0,0,dice.randf_range(.04,.12))).normalized(),Vector2(c[1],c[2]))
			x += c[1]+.12
	# 바둑판을 사이에 둔 두 노인의 걸상과 찻잔
	var o: Vector3 = Vector3(-85.9,F,midway.hill(-85.9)-.95)
	kit.stand(o,.0)
	kit.box("of_plank",-.26,.26,.40,.52,-.24,.24)
	for u: float in [-.2,.2]: kit.box("cf_beam",u-.03,u+.03,0.,.40,-.18,.18)
	for i in 14: kit.box("cf_white" if i%2 else "cf_iron",-.2+(i*5%7)*.06,-.17+(i*5%7)*.06,.52,.535,-.18+(i*3%6)*.06,-.15+(i*3%6)*.06)
	for u: float in [-.72,.72]: kit.box("of_step",u-.22,u+.22,.0,.40,-.2,.2)
	kit.stand(Vector3(-91.03,0.,-74.25),.2)
	# 담 마감 위에 나란한 화분
	for g: Array in [[-88.7,1.5,5],[-86.3,.7,3],[-83.4,1.3,5],[-80.6,.8,3],[-78.6,1.0,4],[-76.1,.9,3]]: pots(Vector3(g[0],F+.02,midway.hill(g[0])-.50),g[1],g[2],.9)
	for g: Array in [[-110.4,1.6,4],[-106.6,1.8,5],[-103.4,1.2,4]]: pots(Vector3(g[0],20.84,midway.hill(g[0])-.24),g[1],g[2])
	for g: Array in [[-99.6,1.4,4],[-95.9,1.6,5],[-93.2,1.2,4]]: pots(Vector3(g[0],19.62,midway.hill(g[0])-.24),g[1],g[2])

func alley() -> void:
	# 마당 어귀의 자판기 두 대. 저녁이면 여기가 이 길에서 가장 밝다
	var o: Vector3 = Vector3(-90.95,midway.road(-90.95)-.03,midway.hill(-90.95)-.42)
	town.crate("vending","vending_side",o,.7)
	town.crate("vending_red","vending_red_side",o+Vector3(1.12,-.18,-.02),.7)
	town.lamp(o+Vector3(.5,1.2,1.0),"bfe4ff",2.2,4.2)
	town.crate("cl_cases","cl_cases",o+Vector3(-.86,.06,.05),.36,.1,true)
	# 담 밑: 화분 무더기, 자전거, 쓰레기 봉투, 비와 양동이
	for g: Array in [[-88.0,1.9,6],[-86.0,.7,3],[-80.9,.7,3],[-76.6,1.0,4],[-73.6,1.2,4],[-104.8,1.6,5],[-96.4,1.0,3]]:
		var q: Vector3 = Vector3(g[0],midway.road(g[0])-.02,midway.hill(g[0])+.40)
		pots(q+Vector3(.0,.0,.18),g[1],g[2])
		for i in 2:      # 뒷줄은 상자 위에
			var c := q+Vector3((i-.5)*g[1]*.55,0.,-.06)
			town.crate("crate_g" if i else "crate","crate",c,.30,dice.randfn()*.1,true)
			pots(c+Vector3.UP*town.extent("crate").y,.3,2,.85)
	bike("bw_moped",Vector3(-86.9,F,midway.hill(-86.9)-.62),.05)
	town.loose("cl_pail",spot(-82.5,.97))
	town.loose("bags",spot(-74.7,.93))
	# 바다 쪽 난간: 넌 이불과 수건, 매단 화분, 상자
	for k: Array in [["bw_futon",-83.6,1.35,.62],["bw_wash1",-82.0,.8,.5],["bw_wash2",-78.3,.7,.55],["bw_wash1",-91.9,.9,.6],["bw_futon",-73.4,1.3,.6]]:
		var a: Vector3 = Vector3(k[1],midway.road(k[1])+.95,midway.sea(k[1])+.10)
		var b: Vector3 = Vector3(k[1]+k[2],midway.road(k[1]+k[2])+.95,midway.sea(k[1]+k[2])+.10)
		var x := (b-a).normalized()
		for s: float in [-1.,1.]: cloth(k[0],a+Vector3(0,0,s*.035),x,(Vector3.DOWN+Vector3(0,0,s*.09)).normalized(),Vector2(k[2],k[3]*(1. if s<0. else .7)))
	for g: Array in [[-85.2,.7,3],[-80.6,1.2,4],[-76.2,1.6,5],[-70.8,1.3,4],[-90.2,1.3,4]]: pots(spot(g[0],0.)+Vector3(0,.10,.02),g[1],g[2],.8)
	town.crate("crate","crate",spot(-86.0,.05)+Vector3(0,.0,-.1),.34,.2,true)

func roofs() -> void:
	# 목욕탕 지붕 위의 빨래 널대. 해를 등지고 검은 그림자로 선다
	kit.stand(Vector3(-79.2,15.9,-64.6),0.)
	for u: float in [0.,1.9,3.8]:
		for d: float in [0.,1.8]: kit.beam("cf_beam",kit.p(u,-.6,d),kit.p(u,2.2 if d>0. else 1.9,d),.09,.09)
	for i in 9: kit.box("of_step",-.1,3.9,.78,.82,i*.2,.17+i*.2)
	for d: float in [0.,1.8]: kit.beam("cf_beam",kit.p(-.1,1.35,d),kit.p(3.9,1.35,d),.05,.05)
	kit.beam("of_alu",kit.p(-.3,2.1,.9),kit.p(4.1,2.1,.9),.035,.035)
	for u: float in [0.,3.8]: kit.beam("cf_beam",kit.p(u,.8,.9),kit.p(u,2.15,.9),.06,.06)
	var u := .15
	for c: Array in [["bw_wash0",1.0,1.1],["bw_wash1",.7,.7],["bw_futon",.95,.9],["bw_wash2",.6,.7]]:
		cloth(c[0],kit.p(u,2.12,.9),kit.right,Vector3.DOWN,Vector2(c[1],c[2]))
		u += c[1]+.08
	for k: Array in [[-84.6,16.4,-65.,2.0],[-73.,16.5,-64.8,2.4],[-69.8,16.5,-65.2,1.7]]:
		kit.stand(Vector3(k[0],k[1],k[2]),PI*.5+dice.randfn()*.5)
		aerial(0.,-.2,0.,k[3])
	kit.stand(Vector3(-71.6,16.1,-66.6),0.)      # 물통
	kit.turn("cf_slate",kit.p(0.,.7,0.),[[1.05,.0],[1.0,.42],[.95,.46],[.05,.46],[.0,.42]],12)
	for s: Array in [[-.3,-.3],[.3,-.3],[-.3,.3],[.3,.3]]: kit.beam("cf_iron",kit.p(s[0],-.5,s[1]),kit.p(s[0],.72,s[1]),.05,.05)
	town.frames[town.loose("cat4",Vector3(-81.2,16.45,-66.2))] = [["cat4","cat5","cat6","cat7","cat0","cat1"],4.]

# 멀리 겹친 집 한 채: 벽, 맞배지붕, 서쪽(길에서 보는 쪽)과 남쪽에 불 켜진 창
func hut(o: Vector3,way: float,wide: float,deep_: float,high: float,k: int) -> void:
	var wall: String = ["hu_cream","sl_white","mw_char","hu_clap","sl_sand","mw_moss","hu_grey","mw_tin"][k%8]
	kit.stand(o,way)
	kit.slab(wall,[Vector2(0,high),Vector2(wide,high),Vector2(wide,-3.),Vector2(0,-3.)],0.,high)
	for e: Array in [[0.,-1.],[wide,1.]]: kit.flank(wall,e[0],-3.,high,0.,deep_,e[1])
	gable(["mw_tile","mw_tileb","hu_tinr","sl_tilek","hu_tin"][k%5],0.,wide,deep_,high,high+deep_*.27,.45,wall,.4)
	var n := maxi(1,int(wide/2.4))
	for floor_ in (2 if high>4.5 else 1):
		for i in n:
			var h := Rect2(wide*(i+.5)/n-.7,high-1.75-floor_*2.7,1.4,1.)
			if dice.randf()<.72: board(["sl_wide","sl_pair","hu_winw","bw_win","bw_kitchen"][dice.randi()%5],h,-.03)
			else: board("ot_bankwin0",h,-.03)
		var side := turned(0.,false)
		if deep_>3.: town.face("sl_pair" if dice.randf()<.7 else "bw_bay",side.p(-deep_*.5-.6,high-.7-floor_*2.7,-.03),side.right,Vector3.DOWN,Vector2(1.2,1.),Vector2.ZERO,null,Vector2i.ONE,true)
	if k%2==0: aerial(wide*.6,high+deep_*.2,deep_*.5,1.8)

func hillside() -> void:
	# 바다 쪽: 지붕이 아래로 층층이 내려간다
	for r in 6:
		var z := -68.+r*7.
		var top := 19.4-r*1.1
		var x := (-52. if r==0 else -60. if r<3 else -84.)+dice.randf()*3.
		if x<-80.: top -= 1.5
		while x<-2.:
			var w := dice.randf_range(5.,8.5)
			hut(Vector3(x,top-3.1,z+dice.randfn()*.8),PI*0.+dice.randfn()*.10,w,dice.randf_range(4.5,6.),2.6+dice.randf()*.9,dice.randi())
			x += w+dice.randf_range(1.2,3.2)
	# 산 쪽: 하숙집 너머로 위로 쌓인다
	for r in 4:
		var x := -71.+r*2.
		while x<-14.:
			var w := dice.randf_range(5.5,8.)
			hut(Vector3(x,20.5+r*4.3+dice.randfn()*.4,-84.-r*8.5+dice.randfn()),dice.randfn()*.12,w,5.5,3.0+(2.6 if dice.randf()<.4 else 0.),dice.randi())
			x += w+dice.randf_range(1.6,4.5)
	var puff := [[],[],[],[],[]]
	for g: Array in [[-66.,20.,-79.,2.4,0],[-60.,21.5,-80.5,2.9,1],[-54.,20.,-79.,2.4,0],[-63.,27.,-91.,3.4,0],[-50.,28.,-92.,3.6,1],[-41.,25.5,-89.,3.2,0],[-57.,33.,-101.,3.8,0],[-37.,33.,-102.,4.2,0],[-70.,31.,-100.,3.8,0],[-46.,37.,-110.,4.6,0],[-30.,38.,-111.,5.,0],[-66.,12.2,-58.5,1.9,1],[-52.,12.,-57.,2.2,0],[-74.,11.,-51.,2.1,0],[-40.,12.,-60.,2.6,1],[-58.,9.5,-42.,2.4,0],[-34.,10.,-50.,2.7,0],[-86.,12.,-58.,1.8,0]]:
		var many := int(g[3]*g[3]*34.)
		for i in many:      # 구름처럼 뭉친 잎: 겉에만 달고 위쪽일수록 밝은 다발
			var n := Vector3(dice.randfn(),dice.randfn(),dice.randfn()).normalized()
			var lump := 1.+.22*sin(n.x*5.+g[0])*cos(n.z*4.+g[2])
			var face := (n+Vector3(dice.randfn(),dice.randfn(),dice.randfn())*.35).normalized()
			var x := face.cross(Vector3(dice.randfn(),dice.randfn(),dice.randfn())).normalized()
			var o: Vector3 = Vector3(g[0],g[1],g[2])+n*Vector3(1.1,.9,1.1)*g[3]*lump*dice.randf_range(.82,1.)
			var tone := clampi(int(1.3+n.y*1.4+dice.randfn()*.3),0,2)
			puff[tone if g[4]==0 else 3+mini(tone,1)].append(Transform3D(Basis(x,face.cross(x).normalized(),face)*2.1,o))
	for k in 3: quiet.scatter("qt_pine%d"%k,puff[k],false)
	for k in 2: quiet.scatter("qt_leaf%d"%k,puff[3+k],false)

func folk() -> void:
	town.stage = town.street
	kit.stand(Vector3(-91.03,0.,-74.25),.2)
	# 길을 가는 사람. 학생 둘은 앞서 걷고, 노인과 장 본 이는 마주 온다
	for k: Array in [["student_walk",-91.4,.40,.98,24.],["girl_walk",-91.0,.68,.98,24.],["grandpa_walk",-80.5,.25,.42,12.5],["aunt_walk",-69.0,.14,-.62,26.],["worker_walk",-72.5,.10,-.62,20.]]:
		souls.append([town.actor(k[0],spot(k[1],k[2]),PI*.5*signf(k[3]),dice.randf()),k[1],k[2],k[3],k[4]])
	# 하던 일을 하는 사람
	var o: Vector3 = Vector3(-85.9,F,midway.hill(-85.9)-.95)
	for k: Array in [["igo_a_black",o+Vector3(-.72,0,0),PI*.5],["igo_b_white",o+Vector3(.72,0,0),-PI*.5],["grandpa_listen",o+Vector3(-.1,0,-.95),0.],["worker_idle",Vector3(-81.0,F,midway.hill(-81.)-1.5),PI*.5],
		["okami_tend",kit.p(9.2,F,.55),.2],["worker_drink",kit.p(5.4,F+.35,.7),.2],["wife_trim",kit.p(14.6,21.47,-.65),.2],["leaner_browse",kit.p(1.9,21.2,.45),.2],
		["helper_water",spot(-87.2,.80),PI],["squatter_look",spot(-80.3,.70),PI*.8],["aunty_chat",kit.p(7.05,F,-.3),.2],
		["tot_pose",Vector3(-82.3,F,midway.hill(-82.3)-.75),.1]]:
		stay.append(town.actor(k[0],k[1],k[2],dice.randf()))
	town.loose("cat2",spot(-79.7,.84))

# 김과 연기: 부엌 연통, 목욕탕 굴뚝. 점으로 성기게 찍은 뭉치가 오르며 커지고 흩어진다
func steam() -> void:
	for k: Array in [[kit.p(10.3,21.1,-.2),12,1.9,.22,.75],[Vector3(-82.0,21.7,-62.3),26,5.6,.6,2.4],[Vector3(-76.5,17.6,-65.),18,3.2,.4,1.6],[kit.p(9.2,20.1,-.1),7,1.1,.16,.5],[Vector3(-55.,15.,-50.),12,4.,.4,1.6],[Vector3(-44.,27.,-86.),12,4.,.4,1.6]]:
		for i in k[1]: puffs.append([k[0],float(i)/k[1],k[2],k[3],k[4],dice.randf()*TAU])
	for n in 3:
		var list := []
		for i in puffs.size(): list.append(Transform3D())
		smoke.append(quiet.scatter("qt_puff%d"%n,list,false))

func tick(now: float) -> void:
	works.tick(now)
	for s: Array in souls:
		var x: float = s[1]+signf(s[3])*fposmod((now-20.)*absf(s[3]),s[4])
		s[0].position = spot(minf(x,-68.),s[2])
	for node: MeshInstance3D in souls.map(func(s: Array) -> MeshInstance3D: return s[0])+stay:
		if node.material_override and not node.has_meta("airy"):
			node.material_override = village.airy(node.material_override)
			node.set_meta("airy",true)
	var used := [0,0,0]
	for p: Array in puffs:
		var t := fposmod(now*.16+p[1],1.)
		var o: Vector3 = p[0]+Vector3(-t*t*p[2]*.55+sin(t*6.+p[5])*.12*p[4],t*p[2],sin(t*4.+p[5]*2.)*.10*p[4])
		var n := mini(2,int(t*3.))
		var to: Vector3 = town.eye.position-o
		smoke[n].set_instance_transform(used[n],Transform3D(Basis(Vector3.UP,atan2(to.x,to.z))*lerpf(p[3],p[4],t)*2.,o))
		used[n] += 1
	for n in 3: smoke[n].visible_instance_count = used[n]
