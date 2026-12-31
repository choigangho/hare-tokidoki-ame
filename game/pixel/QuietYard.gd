extends "res://pixel/homes/Lane.gd"
# 한적한 자리의 길가(QuietLife.gd 가 부른다). 배수로에는 물이 흐르고, 전봇대마다 변압기와 갓등, 계량기와 철판 간판이 달린다. 담 밑에 작은 사당.
const F := 18.02
var dice := RandomNumberGenerator.new()
var life: RefCounted
var quiet: RefCounted
var midway: GDScript = load("res://pixel/Midway1.gd")
var village: RefCounted
var glints: MultiMesh
var boats: MultiMesh
var flow: Array = []

func build(life_in: RefCounted) -> void:
	life = life_in
	quiet = life.quiet
	village = life.village
	dice.seed = 1207
	start(village,Vector3.ZERO,0.)
	gutter()
	posts()
	shrine()
	road()

func h(x: float,d: float,y := 0.) -> Vector3: return Vector3(x,midway.road(x)+y,midway.hill(x)+d)
func can(title: String,o: Vector3,r: float,high: float) -> void: kit.turn(title,o,[[high,.0],[high,r],[.0,r]],8)
func stick(title: String,a: Vector3,b: Vector3,w := .05) -> void: kit.beam(title,a,b,w,w)

# --- 배수로 ---------------------------------------------------------------
func gutter() -> void:
	var x := -112.
	while x<midway.E-.5:      # 물
		var a: Vector3 = h(x,.02,-.175)
		var b: Vector3 = h(x+.8,.02,-.175)
		kit.quad("kg_water0",[a,b,b+Vector3(0,0,.27),a+Vector3(0,0,.27)],[Vector2(0,0),Vector2(.8,0),Vector2(.8,.27),Vector2(0,.27)])
		x += .8
	# 쇠살 덮개와 시멘트 덮개. 덮인 데와 트인 데가 섞여 있다
	for g: Array in [[-108.,2],[-103.9,1],[-96.3,2],[-88.9,2],[-84.9,1],[-80.9,2],[-76.8,1],[-72.4,2]]:
		for i in g[1]:
			var a: Vector3 = h(g[0]+i*1.02,-.0,.03)
			var b: Vector3 = h(g[0]+i*1.02+1.,-.0,.03)
			var w := Vector3(0,0,.36)
			kit.quad("pz_grate",[a,b,b+w,a+w],[Vector2(0,0),Vector2(.98,0),Vector2(.98,.22),Vector2(0,.22)])
			kit.quad("pz_steel",[a+w,b+w,b+w+Vector3.DOWN*.04,a+w+Vector3.DOWN*.04],[Vector2(0,0),Vector2(1,0),Vector2(1,.04),Vector2(0,.04)])
	for g: Array in [[-106.,3],[-98.,2],[-87.1,2],[-78.7,3],[-74.4,2]]:
		for i in g[1]:
			kit.zero = Vector3.ZERO
			var c: Vector3 = h(g[0]+i*.52,.18,.0)
			kit.stand(c,atan2(-(midway.hill(c.x+.5)-midway.hill(c.x-.5)),1.))
			kit.box("hu_conc",-.25,.25,-.05,.045+dice.randf()*.02,-.19,.19)
			kit.box("cf_iron",-.05,.05,.05,.068,-.02,.02)
	kit.stand(Vector3.ZERO,0.)
	# 담에서 나오는 물관: 마당 물이 세로 관을 타고 내려와 배수로로 떨어진다
	for k: Array in [[-86.95,1],[-82.35,0],[-79.05,1],[-75.5,0],[-94.7,0],[-107.2,1]]:
		var line: Array = quiet.wall_at(k[0])
		if line.is_empty(): continue
		var rim: float = midway.along(line,k[0],2)
		var o: Vector3 = h(k[0],.09)
		if k[1]:
			kit.turn("sl_grey",Vector3(o.x,0.,o.z),[[rim-.05,.0],[rim-.05,.05],[o.y+.12,.05]],8)
			kit.turn("cf_iron",Vector3(o.x,0.,o.z),[[rim-.35,.062],[rim-.40,.062]],8)
			kit.turn("cf_iron",Vector3(o.x,0.,o.z),[[o.y+.5,.062],[o.y+.45,.062]],8)
			stick("sl_grey",Vector3(o.x,o.y+.14,o.z),Vector3(o.x,o.y+.06,o.z+.12),.085)
		else:
			for r: Array in [[.085,"hu_conc"],[.06,"cf_iron"]]:
				var ring := []
				for i in 10: ring.append(Vector3(o.x+cos(TAU*i/10.)*r[0],o.y+.62+sin(TAU*i/10.)*r[0],o.z+.09+(.004 if r[1]=="cf_iron" else 0.)))
				for i in range(1,9): kit._tri(r[1],[ring[0],ring[i+1],ring[i]],[Vector2(0,0),Vector2(.1,0),Vector2(.1,.1)],Vector3.BACK)
			for turn_: float in [0.,1.2]:
				var s := Vector3(cos(turn_),0,sin(turn_))*.03
				life.cloth("kg_water1",Vector3(o.x,o.y+.58,o.z+.12)-s,s.normalized(),Vector3.DOWN,Vector2(.06,.76))
	for i in 90: flow.append([dice.randf()*44.,dice.randf_range(.05,.25),dice.randf_range(.55,.85),dice.randf()*TAU])
	var none := []
	for f in flow: none.append(Transform3D())
	glints = quiet.scatter("qt_glint",none,false)
	boats = quiet.scatter("qt_fall2",none.slice(0,26),false)

# --- 전봇대와 가로등 --------------------------------------------------------
func posts() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://pixel/village_gear.json"))
	var n := 0
	for i: int in range(data.poles.size()).filter(func(k: int) -> bool: return k!=43)+[43]:      # 네거리의 것은 끝에. 앞의 것들의 간판이 바뀌지 않게
		var p := Vector3(data.poles[i][0],data.poles[i][1],data.poles[i][2])
		if not midway.inside(p): continue
		p = midway.pole(i,p)
		p.y = midway.road(p.x)
		dress(p,n)
		n += 1

func dress(o: Vector3,n: int) -> void:
	kit.stand(o,0.)
	# 눈높이: 철판 간판, 동네 이름, 노랗고 검은 띠, 전단
	for i in 6: kit.turn("cf_iron" if i%2 else "rl_yellow",o,[[.45+i*.12+.12,.168],[.45+i*.12,.170]],12)
	var sign_: Array = [["wd_enamel2","ot_en_street"],["wd_enamel0","ot_en_street"],["ot_en_blue","ot_en_street"]][n%3]
	for way: float in [-PI*.5,PI*.5,0.]:      # 오는 길, 가는 길, 바다 쪽
		kit.stand(o,way)
		var title: String = sign_[0] if way!=0. else sign_[1]
		var s: Vector2 = town.extent(title)
		town.face(title,kit.p(-s.x*.5,1.55+s.y,-.185),kit.right,Vector3.DOWN,s)
		for y: float in [1.62,1.48+s.y]: kit.turn("cf_iron",o+Vector3.UP*y,[[.03,.172],[.0,.172]],10)
	var corner := o.x>-56.      # 네거리의 것은 바다 쪽이 이웃집 지붕이라 등을 길 쪽으로 돌려 단다
	kit.stand(o,PI if corner else 0.)
	# 계량기 통과 굵은 관, 감아 둔 전선
	kit.box("hu_box",-.18,.18,2.75,3.25,-.34,-.12)
	kit.box("cf_iron",-.19,.19,3.25,3.28,-.36,-.10)
	kit.pipe("sl_grey",.12,-.16,0.,2.75,.032)
	kit.pipe("sl_grey",-.09,-.17,0.,6.6,.026)
	kit.pipe("cf_iron",-.02,-.17,3.28,7.2,.022)
	for r: float in [.17,.20,.23]:
		for i in 12:
			var a := TAU*i/12.
			var b := TAU*(i+1)/12.
			stick("cf_iron",kit.p(cos(a)*r+.02,3.95+sin(a)*r,-.19),kit.p(cos(b)*r+.02,3.95+sin(b)*r,-.19),.022)
	# 변압기 두 통과 받침, 완금 두 단과 사기 애자
	for u: float in [-.42,.42]:
		var c: Vector3 = kit.p(u,6.0,0.)
		kit.turn("sl_grey",c,[[.80,.0],[.78,.16],[.74,.22],[.05,.22],[.0,.18],[.0,.0]],12)
		for y: float in [.2,.55]: kit.turn("cf_iron",c+Vector3.UP*y,[[.03,.232],[.0,.232]],12)
		for k: float in [-.08,.08]: kit.turn("cf_white",c+Vector3(k,.80,0),[[.14,.0],[.12,.03],[.08,.045],[.04,.03],[.0,.04]],6)
	kit.box("cf_iron",-.72,.72,5.92,6.0,-.10,.10)
	for y: float in [7.1,7.65]:
		for e: float in [-.07,.07]: kit.box("sl_grey",-.95,.95,y,y+.09,e-.03,e+.03)
		for u: float in [-.85,-.5,.5,.85]: kit.turn("cf_white",kit.p(u,y+.09,0.),[[.17,.0],[.15,.035],[.10,.055],[.05,.035],[.0,.045]],6)
		stick("cf_iron",kit.p(-.6,y,0.),kit.p(0.,y-.45,0.),.035)
		stick("cf_iron",kit.p(.6,y,0.),kit.p(0.,y-.45,0.),.035)
	# 갓등: 굽은 팔 끝의 법랑 갓. 팔에는 걸이 화분과 작은 등이 함께 흔들린다
	var last: Vector3 = kit.p(0.,4.55,-.1)
	for i in range(1,9):
		var t := i/8.
		var q: Vector3 = kit.p(0.,4.55+sin(t*PI*.62)*.52,-.1-t*1.25)
		stick("pz_green",last,q,.045)
		last = q
	stick("cf_iron",kit.p(0.,4.2,-.12),kit.p(0.,4.95,-.62),.025)
	kit.turn("pz_green",last+Vector3.DOWN*.26,[[.26,.0],[.25,.06],[.17,.10],[.08,.24],[.0,.33]],14)
	kit.turn("cf_white",last+Vector3.DOWN*.265,[[.08,.225],[.0,.315],[.0,.0]],14)
	kit.turn("cf_bulb",last+Vector3.DOWN*.37,[[.12,.0],[.10,.055],[.03,.06],[.0,.0]],10)
	town.lamp(last+Vector3.DOWN*.5,"ffc774",4.2,6.5)
	for i in 5: kit.box("cf_iron",-.17,.17,2.1+i*.42,2.12+i*.42,-.02+(i%2)*.04,.0+(i%2)*.04)      # 디딤쇠
	# 당김줄과 노란 덮개, 밑동의 풀과 이끼
	if corner: return
	stick("cf_iron",kit.p(.0,5.4,0.),kit.p(1.5,.1,.35),.018)
	stick("rl_yellow",kit.p(1.12,1.4,.262),kit.p(1.44,.3,.337),.05)

# --- 담 밑의 작은 사당 --------------------------------------------------------
func shrine() -> void:
	var o: Vector3 = h(-74.0,.44)
	kit.stand(o,0.)
	kit.box("ot_granite",-.42,.42,-.05,.16,-.22,.22)
	kit.box("ot_granite",-.33,.33,.16,.30,-.16,.2)
	for i in 3:      # 붉은 턱받이를 한 돌부처 셋
		var q: Vector3 = kit.p(-.20+i*.20,.30,-.02)
		kit.turn("hu_conc",q,[[.25,.0],[.235,.045],[.18,.055],[.155,.035],[.13,.06],[.0,.065]],8)
		kit.turn("pz_red",q,[[.165,.045],[.09,.075]],8)
		kit.turn("pz_red",q,[[.262,.0],[.25,.04],[.215,.056]],8)
	for u: float in [-.36,.36]: stick("cf_beam",kit.p(u,.16,.14),kit.p(u,.86,.14),.05)
	life.cloth("mw_tile",kit.p(-.5,1.02,.16),Vector3.RIGHT,Vector3(0,-.30,.52).normalized(),Vector2(1.,.55))
	kit.box("sl_wood",-.36,.36,.30,.88,.16,.19)
	for u: float in [-.3,.3]:
		can("cf_white",kit.p(u,.16,-.14),.03,.10)
		town.lamp(kit.p(u,.40,-.24),"ff9a40",.8,1.2)
		kit.turn("cf_bulb",kit.p(u,.26,-.14),[[.05,.0],[.02,.014],[.0,.0]],6)
	for i in 3: kit.turn("om_house3",kit.p(-.06+i*.06,.16,-.17),[[.06,.0],[.03,.032],[.0,.0]],6)

# --- 길바닥 ----------------------------------------------------------------
func road() -> void:
	# 맨홀 둘, 길을 가로지르는 쇠살 배수구, 때운 자국
	for k: Array in [["fl_pit",-85.7,.55],["fl_pit_s",-79.2,.35],["fl_pit",-96.8,.5],["fl_pit_s",-73.9,.13]]:
		var s: Vector2 = town.extent(k[0])
		lay(k[0],life.spot(k[1],k[2]),s)
	for x: float in [-88.55,-77.6]:
		var a: Vector3 = h(x,.40,.012)
		var z1: float = midway.sea(x)-.02
		var n := ceili((z1-a.z)/.98)
		for i in n: kit.quad("pz_grate",[a+Vector3(.22,0,i*.98),a+Vector3(.22,0,minf((i+1)*.98,z1-a.z)),a+Vector3(0,0,minf((i+1)*.98,z1-a.z)),a+Vector3(0,0,i*.98)],[Vector2(0,0),Vector2(.98,0),Vector2(.98,.22),Vector2(0,.22)])

func lay(title: String,o: Vector3,s: Vector2) -> void:
	var y := func(x: float,z: float) -> Vector3: return Vector3(x,midway.road(x)+.010,z)
	kit.quad(title,[y.call(o.x-s.x*.5,o.z-s.y*.5),y.call(o.x+s.x*.5,o.z-s.y*.5),y.call(o.x+s.x*.5,o.z+s.y*.5),y.call(o.x-s.x*.5,o.z+s.y*.5)],[Vector2(0,0),Vector2(s.x,0),s,Vector2(0,s.y)])

func tick(now: float) -> void:
	for i in flow.size():
		var f: Array = flow[i]
		var x := -112.+fposmod(f[0]+now*f[2],44.)
		var o: Vector3 = Vector3(x,midway.road(x)-.165,midway.hill(x)+f[1]+sin(now*2.+f[3])*.02)
		glints.set_instance_transform(i,Transform3D(Basis(Vector3.RIGHT,-PI*.5)*(.7+.4*sin(now*5.+f[3])),o))
		if i<26: boats.set_instance_transform(i,Transform3D(Basis(Vector3.RIGHT,-PI*.5).rotated(Vector3.UP,now+f[3]),o+Vector3(.3,.006,0)))
