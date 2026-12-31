extends "res://pixel/homes/Lane.gd"
# 한적한 자리의 마당과 길가(QuietLife.gd 가 부른다). 조선소에서 일하던 하숙생이 마당에서 제 배를 짓고, 담 위에는 장난감 전철이 다닌다.
# 배수로에는 물이 흐르고, 물레방아가 그 물로 돈다. 전봇대마다 변압기와 갓등, 계량기와 철판 간판이 달린다.
const F := 18.02
var dice := RandomNumberGenerator.new()
var life: RefCounted
var quiet: RefCounted
var midway: GDScript = load("res://pixel/Midway1.gd")
var village: RefCounted
var glints: MultiMesh
var boats: MultiMesh
var flow: Array = []
var trains: Array = []
var wheels: Array = []

func build(life_in: RefCounted) -> void:
	life = life_in
	quiet = life.quiet
	village = life.village
	dice.seed = 1207
	start(village,Vector3.ZERO,0.)
	gutter()
	posts()
	ship()
	shed()
	railway()
	shrine()
	road()

func h(x: float,d: float,y := 0.) -> Vector3: return Vector3(x,midway.road(x)+y,midway.hill(x)+d)
func can(title: String,o: Vector3,r: float,high: float) -> void: kit.turn(title,o,[[high,.0],[high,r],[.0,r]],8)
func stick(title: String,a: Vector3,b: Vector3,w := .05) -> void: kit.beam(title,a,b,w,w)

# 따로 움직이는 것: 지금까지 모은 것과 섞이지 않게 제 묶음으로 짓는다
func apart(make: Callable) -> Node3D:
	var was_: Array = [town.stage,town.bins]
	var node := Node3D.new()
	town.stage.add_child(node)
	town.stage = node
	town.bins = {}
	make.call()
	town.pack()
	town.stage = was_[0]
	town.bins = was_[1]
	return node

# --- 배수로 ---------------------------------------------------------------
func gutter() -> void:
	var x := -112.
	while x<-68.2:      # 물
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
	# 물레방아: 폭 25cm, 배수로 물에 발이 잠긴다. 축에서 나온 전선이 담 위 전철로 올라간다
	for wx: float in [-83.05]:
		var c: Vector3 = h(wx,.17,.20)
		var node := apart(func() -> void:
			for i in 10:
				var a := TAU*i/10.
				var d := Vector3(cos(a),sin(a),0)
				var e := Vector3(cos(a+TAU/10.),sin(a+TAU/10.),0)
				stick("of_plank",Vector3.ZERO,d*.36,.03)
				for z: float in [-.11,.11]: stick("cf_beam",d*.33+Vector3(0,0,z),e*.33+Vector3(0,0,z),.045)
				life.cloth("sl_woodl",d*.25+Vector3(0,0,-.11),Vector3.BACK,d,Vector2(.22,.15))
			can("cf_iron",Vector3(0,-.04,0),.05,.08))
		node.position = c
		wheels.append(node)
		for z: float in [-.16,.2]: stick("cf_beam",c+Vector3(-.0,-.42,z),c+Vector3(0,.10,z),.07)
		stick("cf_iron",c+Vector3(0,0,-.18),c+Vector3(0,0,.22),.03)
		kit.stand(c+Vector3(.32,.1,-.10),0.)
		kit.box("pz_green",-.10,.10,0.,.18,-.08,.08)
		town.lamp(c+Vector3(.3,.45,.15),"ffd27a",.5,1.2)
		stick("cf_iron",c+Vector3(.32,.28,-.1),Vector3(c.x+.35,F+.02,c.z-.12),.018)
	for i in 90: flow.append([dice.randf()*44.,dice.randf_range(.05,.25),dice.randf_range(.55,.85),dice.randf()*TAU])
	var none := []
	for f in flow: none.append(Transform3D())
	glints = quiet.scatter("qt_glint",none,false)
	boats = quiet.scatter("qt_fall2",none.slice(0,26),false)

# --- 전봇대와 가로등 --------------------------------------------------------
func posts() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://pixel/village_gear.json"))
	var n := 0
	for i in data.poles.size():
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
	kit.stand(o,0.)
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
	stick("cf_iron",kit.p(.0,5.4,0.),kit.p(1.5,.1,.35),.018)
	stick("rl_yellow",kit.p(1.12,1.4,.262),kit.p(1.44,.3,.337),.05)

# --- 마당의 배 -------------------------------------------------------------
func ship() -> void:
	var o: Vector3 = Vector3(-80.3,F+.62,midway.hill(-78.6)-1.55)
	const LONG := 3.9
	var rows := []
	for i in 15:
		var t := i/14.
		var b := .66*pow(sin(PI*clampf(t*.80+.20,0.,1.)),.6) if t<.99 else .02
		var sheer := .74+.34*pow(t,2.5)+.08*pow(1.-t,3.)
		var keel := .30*pow(t,5.)
		var x: float = o.x+t*LONG
		rows.append([Vector3(x,o.y+keel,o.z),Vector3(x,o.y+keel+.17,o.z+b*.62),Vector3(x,o.y+keel+(sheer-keel)*.62,o.z+b*.93),Vector3(x,o.y+sheer,o.z+b),b])
	for i in 14:
		var p: Array = rows[i]
		var q: Array = rows[i+1]
		for s: float in [1.,-1.]:
			var m := func(v: Vector3) -> Vector3: return Vector3(v.x,v.y,o.z+(v.z-o.z)*s)
			for k in 3:
				var title: String = ["cf_red","pz_red","sl_woodl"][k] if i>9 else ["cf_red","pz_red","pz_ivory"][k]      # 뱃머리는 아직 칠하기 전
				var v := [m.call(p[k+1]),m.call(q[k+1]),m.call(q[k]),m.call(p[k])]
				var t := [Vector2(i*.28,0),Vector2(i*.28+.28,0),Vector2(i*.28+.28,.3),Vector2(i*.28,.3)]
				kit.quad(title,v,t)
				kit.quad("sl_wood",[v[1],v[0],v[3],v[2]],[t[1],t[0],t[3],t[2]])
			stick("pz_green",m.call(p[3])+Vector3.UP*.02,m.call(q[3])+Vector3.UP*.02,.06)
			if i%2==0 and i<13: stick("of_plank",m.call(p[0])+Vector3.UP*.03,m.call(p[3]),.04)
	for i: int in [3,6,9]: kit.beam("sl_woodl",rows[i][3]+Vector3.DOWN*.12,rows[i][3]+Vector3(0,-.12,-rows[i][4]*2.),.04,.22)
	# 조타실 뼈대와 돛대: 아직 기둥뿐이다
	for x: float in [.75,1.55]:
		for z: float in [-.38,.38]: stick("sl_woodl",o+Vector3(x,.5,z),o+Vector3(x,1.75,z),.055)
	for z: float in [-.38,.38]: stick("sl_woodl",o+Vector3(.65,1.75,z),o+Vector3(1.65,1.80,z),.06)
	for x: float in [.75,1.55]: stick("sl_woodl",o+Vector3(x,1.76,-.42),o+Vector3(x,1.76,.42),.06)
	life.cloth("hn_canvas" if town.sizes.has("hn_canvas") else "pz_ivory",o+Vector3(.6,1.84,-.5),Vector3.RIGHT,Vector3.BACK,Vector2(.55,1.0))
	stick("cf_beam",o+Vector3(2.35,.2,0),o+Vector3(2.35,3.0,0),.075)
	stick("cf_iron",o+Vector3(2.35,2.95,0),o+Vector3(3.85,1.08,0),.016)
	stick("cf_iron",o+Vector3(2.35,2.95,0),o+Vector3(.1,.85,0),.016)
	for i in 9:      # 돛대에서 뱃머리까지 색 바랜 깃발
		var q := (o+Vector3(2.35,2.95,0)).lerp(o+Vector3(3.85,1.08,0),(i+.5)/9.)
		life.cloth(["pz_red","pz_ivory","tk_blue"][i%3],q,Vector3.RIGHT,Vector3.DOWN,Vector2(.11,.13))
	# 받침 나무와 버팀목
	for x: float in [.6,2.0,3.2]:
		for z: float in [-.45,.45]: stick("cf_beam",Vector3(o.x+x,F,o.z+z),Vector3(o.x+x,F+.6,o.z+z*.3),.09)
		stick("cf_beam",Vector3(o.x+x,F+.52,o.z-.5),Vector3(o.x+x,F+.52,o.z+.5),.11)
	for x: float in [1.2,2.7]: stick("of_step",Vector3(o.x+x,F,o.z+1.05),o+Vector3(x,.55,.62),.055)
	# 배 밑: 페인트 통, 톱밥, 연장통, 못 상자, 기대 둔 널
	for i in 9: can(["pz_red","pz_ivory","tk_blue","ot_tin","pz_green"][i%5],Vector3(o.x+.2+i*.33,F,o.z+.85+dice.randf()*.25),.07+.03*(i%2),.15+.05*(i%3))
	kit.stand(Vector3(o.x+3.3,F,o.z+.95),.2)
	kit.box("pz_red",-.25,.25,.0,.18,-.12,.12)
	kit.box("cf_iron",-.2,.2,.26,.285,-.012,.012)
	for u: float in [-.2,.2]: kit.box("cf_iron",u-.012,u+.012,.18,.28,-.012,.012)
	for i in 6: stick("sl_woodl",Vector3(o.x+1.0+i*.06,F+.03+i*.045,o.z-1.0),Vector3(o.x+3.5-i*.13,F+.03+i*.045,o.z-.96),.09)
	town.lamp(o+Vector3(1.15,1.45,0.),"ffb050",2.6,3.2)
	kit.turn("cf_bulb",o+Vector3(1.15,1.55,0.),[[.12,.0],[.09,.05],[.0,.03]],8)

# --- 마당 동쪽 끝의 작업장, 무와 생선 말리기, 펌프 -------------------------------
func shed() -> void:
	var x0 := -76.35
	var x1 := -74.95
	var z0: float = midway.hill(-75.6)-.45
	for x: float in [x0,x1]:
		stick("cf_beam",Vector3(x,F-.05,z0),Vector3(x,F+2.0,z0),.09)
		stick("cf_beam",Vector3(x,F-.05,z0-1.9),Vector3(x,F+2.35,z0-1.9),.09)
		stick("cf_beam",Vector3(x,F+2.0,z0+.1),Vector3(x,F+2.4,z0-2.0),.08)
	life.cloth("hu_tinr",Vector3(x0-.25,F+2.42,z0-2.1),Vector3.RIGHT,Vector3(0,-.42,2.35).normalized(),Vector2(1.95,2.39))
	kit.stand(Vector3(x0,F,z0-.25),0.)
	kit.box("of_plank",.05,1.35,.72,.79,0.,.6)
	for u: float in [.12,1.28]: kit.box("cf_beam",u-.04,u+.04,0.,.72,.05,.55)
	kit.box("pz_green",.15,.42,.79,.98,.1,.28)      # 바이스와 라디오
	kit.box("of_plank",.85,1.25,.79,1.02,.2,.38)
	kit.box("of_lace",.88,1.06,.82,.99,.194,.2)
	for i in 5: can(["ot_tin","pz_red","tk_blue"][i%3],kit.p(.5+i*.08,.79,.15+.08*(i%2)),.035,.11)
	for i in 8:      # 벽에 건 연장: 톱, 망치, 끌
		var u := .12+i*.165
		kit.box("cf_iron" if i%3 else "sl_grey",u-.02,u+.02+(.05 if i%3==0 else 0.),1.35-.09*(i%2),1.62,1.62,1.64)
		kit.box("sl_woodl",u-.018,u+.018,1.60,1.74,1.62,1.65)
	kit.box("sl_wood",0.,1.4,1.0,1.85,1.66,1.70)
	town.lamp(Vector3(x0+.7,F+1.75,z0-.5),"ffbe68",2.4,2.8)
	kit.turn("pz_green",Vector3(x0+.7,F+1.72,z0-.5),[[.14,.03],[.0,.17]],10)
	kit.turn("cf_bulb",Vector3(x0+.7,F+1.68,z0-.5),[[.06,.0],[.0,.05]],8)
	# 무 말리기: 감나무 옆 장대에 줄지은 흰 무와 푸른 무청
	var a: Vector3 = Vector3(-90.0,F+1.75,midway.hill(-89.)-.62)
	var b: Vector3 = Vector3(-87.5,F+1.75,midway.hill(-87.5)-.75)
	for q: Vector3 in [a,b]:
		for s: float in [-.35,.35]: stick("of_step",Vector3(q.x,F-.05,q.z+s),q+Vector3(0,.08,-s*.1),.055)
	for y: float in [0.,-.72]:
		stick("of_step",a+Vector3(0,y,0),b+Vector3(0,y,0),.05)
		for i in 13:
			var q := a.lerp(b,(i+.7)/13.6)+Vector3(dice.randfn()*.02,y,.03)
			kit.turn("cf_white",q+Vector3.DOWN*.50,[[.40,.0],[.38,.045],[.24,.05],[.08,.03],[.0,.004]],7)
			for k in 4: life.cloth("qt_ivy0",q+Vector3(-.05,.04-k*.02,.02),Vector3(cos(k*.9),0,sin(k*.9)),Vector3.DOWN,Vector2(.12,.14))
	# 손펌프와 대야
	var p: Vector3 = Vector3(-82.9,F,midway.hill(-83.)-1.2)
	can("hu_conc",p,.42,.12)
	kit.turn("cf_iron",p+Vector3.UP*.12,[[.80,.0],[.78,.05],[.70,.075],[.66,.05],[.0,.045]],10)
	stick("cf_iron",p+Vector3(0,.72,0),p+Vector3(.0,.66,.26),.06)
	stick("cf_iron",p+Vector3(0,.98,-.02),p+Vector3(.42,.72,-.2),.035)
	kit.turn("ot_tin",p+Vector3(0,.12,.30),[[.14,.20],[.0,.15]],12)
	kit.turn("kg_water0",p+Vector3(0,.12,.30),[[.11,.0],[.11,.18]],12)
	# 처마에서 전봇대로 늘인 알전구 줄
	var far: Vector3 = Vector3(-75.0,F+2.6,midway.hill(-75.)-.5)
	var near: Vector3 = Vector3(-88.3,F+2.75,midway.hill(-88.3)-.55)
	var was_: Vector3 = near
	for i in range(1,29):
		var t := i/28.
		var q: Vector3 = near.lerp(far,t)+Vector3.DOWN*(.30*absf(sin(t*PI*3.)))
		stick("cf_iron",was_,q,.016)
		if i%2: kit.turn("cf_bulb",q+Vector3.DOWN*.13,[[.11,.0],[.09,.03],[.04,.042],[.0,.0]],7)
		if i%7==3: town.lamp(q+Vector3.DOWN*.15,"ffb860",1.3,2.6)
		was_ = q
	# 셋방 간판과 처마 밑 우편함
	kit.stand(Vector3(-91.03,0.,-74.25),.2)
	var s: Vector2 = town.extent("ot_en_white")
	town.face("ot_en_white",kit.p(3.75,20.45,-.06),kit.right,Vector3.DOWN,s)
	for k: Array in [["wd_enamel1",7.0],["ot_en_red",11.0],["wd_enamel0",14.7]]: town.face(k[0],kit.p(k[1],20.55,-.05),kit.right,Vector3.DOWN,town.extent(k[0]))
	kit.stand(Vector3.ZERO,0.)

# --- 담 위의 장난감 전철과 미니 마을 --------------------------------------------
const WEST := -89.0
const EAST := -75.5
func rail(x: float) -> Vector3: return Vector3(x,F+.045,midway.hill(x)-.045)
func railway() -> void:
	var x := WEST
	while x<EAST:
		var a: Vector3 = rail(x)
		var b: Vector3 = rail(x+.3)
		for z: float in [-.035,.035]: stick("sl_grey",a+Vector3(0,.012,z),b+Vector3(0,.012,z),.013)
		for i in 5: stick("cf_beam",a.lerp(b,i/5.)+Vector3(0,0,-.06),a.lerp(b,i/5.)+Vector3(0,0,.06),.022)
		stick("cf_iron",a+Vector3(0,-.012,0),b+Vector3(0,-.012,0),.014)
		x += .3
	# 굴 어귀: 이끼 낀 돌 더미. 전철은 여기로 들어가 저쪽에서 나온다
	for e: float in [WEST+.15,EAST-.15]:
		var o: Vector3 = rail(e)-Vector3(0,.05,0)
		kit.turn("hu_conc",o,[[.34,.0],[.33,.10],[.24,.24],[.0,.32]],9)
		var list := []
		for i in 40:
			var n := Vector3(dice.randfn(),absf(dice.randfn()),dice.randfn()).normalized()
			list.append(Transform3D(Basis(Vector3.UP,atan2(n.x,n.z))*dice.randf_range(.4,.7),o+n*Vector3(.33,.34,.33)))
		quiet.scatter("qt_moss0",list)
	# 집들: 담 마감 위, 선로 뒤로 두 줄. 창에는 불이 들어와 있다
	x = WEST+.8
	var k := 0
	while x<EAST-.6:
		var o: Vector3 = rail(x)+Vector3(0,-.03,-.17-.13*(k%2))
		if k%6==4:      # 정거장
			kit.stand(o+Vector3(0,0,.06),0.)
			kit.box("hu_conc",-.28,.28,0.,.055,-.04,.05)
			kit.box("cf_red",-.24,.24,.20,.22,-.05,.05)
			for u: float in [-.2,0.,.2]: kit.box("pz_ivory",u-.008,u+.008,.05,.2,-.0,.016)
			kit.box("tk_blue",-.09,.09,.10,.15,-.03,-.024)
			town.lamp(o+Vector3(0,.17,.12),"ffd9a0",.7,.8)
			x += .22
		else: cottage(o,k,1.35+dice.randf()*.35,dice.randfn()*.12)
		if k%3==0:
			var t: MeshInstance3D = town.loose("om_tree%d"%(k/3%3),o+Vector3(.19,0,-.02))
			t.scale = Vector3.ONE*dice.randf_range(1.3,2.0)
		if k%4==1: town.lamp(o+Vector3(0,.12,.12),"ffbe60",.55,.7)
		if k%5==2:      # 꼬마 전봇대
			stick("cf_beam",rail(x+.14)+Vector3(0,0,-.09),rail(x+.14)+Vector3(0,.26,-.09),.012)
			stick("cf_beam",rail(x+.14)+Vector3(-.0,.24,-.13),rail(x+.14)+Vector3(0,.24,-.05),.01)
		x += dice.randf_range(.30,.46)
		k += 1
	for i in 3:      # 세 량
		var title := "om_car1"
		var s: Vector2 = town.extent(title)*1.25
		var car := apart(func() -> void:
			town.crate(title,"om_brass",Vector3(0,.03,0),.10,0.,true,s)
			kit.stand(Vector3.ZERO,0.)
			kit.box("sl_grey",-s.x*.5,s.x*.5,.03+s.y,.045+s.y,-.052,.052)
			kit.box("cf_iron",-s.x*.42,s.x*.42,.008,.03,-.035,.035)
			for u: float in [-.5,.5]: kit.box("pz_ivory",u*s.x-.004,u*s.x+.004,.03,.03+s.y,-.05,.05))
		trains.append([car,i*(s.x+.02)])
	headlight = town.lamp(rail(WEST),"fff0c0",.8,1.1)
var headlight: OmniLight3D

func cottage(o: Vector3,k: int,big: float,way: float) -> void:
	var title := "om_house%d"%(k%6)
	var s: Vector2 = town.extent(title)*big
	var deep_ := .13*big
	var r := Basis(Vector3.UP,way)
	town.face(title,o+r*Vector3(-s.x*.5,s.y,deep_*.5),r.x,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
	for e: float in [-1.,1.]: town.face(title,o+r*Vector3(e*s.x*.5,s.y,e*deep_*.5),r.z*-e,Vector3.DOWN,Vector2(deep_,s.y),Vector2.ZERO,null,Vector2i.ONE,true)
	var peak := s.y+deep_*.45
	for e: float in [-1.,1.]:
		var at := o+r*Vector3(-e*(s.x*.5+.015),peak,0)
		town.face(["om_roof","om_roof1"][int(k%4==1)],at,r.x*e,(r*Vector3(0,s.y-peak-.012,e*(deep_*.5+.02))).normalized(),Vector2(s.x+.03,Vector2(peak-s.y+.012,deep_*.5+.02).length()))
	for e: float in [-1.,1.]:
		var q := [o+r*Vector3(e*s.x*.5,peak,0),o+r*Vector3(e*s.x*.5,s.y,-e*deep_*.5),o+r*Vector3(e*s.x*.5,s.y,e*deep_*.5)]
		kit._tri("cf_white",[q[0],q[1],q[2]],[Vector2(0,0),Vector2(.1,0),Vector2(0,.1)],r.x*e)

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
	# 맨홀 둘, 길을 가로지르는 쇠살 배수구, 때운 자국, 분필로 그린 사방치기
	for k: Array in [["fl_pit",-85.7,.55],["fl_pit_s",-79.2,.35],["fl_pit",-96.8,.5],["fl_pit_s",-73.2,.55]]:
		var s: Vector2 = town.extent(k[0])
		lay(k[0],life.spot(k[1],k[2]),s)
	for x: float in [-88.55,-77.6]:
		var a: Vector3 = h(x,.40,.012)
		var z1: float = midway.sea(x)-.02
		var n := ceili((z1-a.z)/.98)
		for i in n: kit.quad("pz_grate",[a+Vector3(.22,0,i*.98),a+Vector3(.22,0,minf((i+1)*.98,z1-a.z)),a+Vector3(0,0,minf((i+1)*.98,z1-a.z)),a+Vector3(0,0,i*.98)],[Vector2(0,0),Vector2(.98,0),Vector2(.98,.22),Vector2(0,.22)])
	var c: Vector3 = life.spot(-81.9,.36)
	var cell := func(u: float,v: float) -> void:
		for e: Array in [[0.,0.,.40,.02],[0.,.38,.40,.02],[0.,0.,.02,.40],[.38,0.,.02,.40]]:
			var x: float = c.x+u+e[0]
			var p: Vector3 = Vector3(x,midway.road(x)+.012,c.z+v+e[1])
			var q := Vector3(x+e[2],midway.road(x+e[2])+.012,c.z+v+e[1])
			kit.quad("cf_white",[p,q,q+Vector3(0,0,e[3]),p+Vector3(0,0,e[3])],[Vector2(0,0),Vector2(e[2],0),Vector2(e[2],e[3]),Vector2(0,e[3])])
	for k: Array in [[0.,0.],[.4,0.],[.8,-.2],[.8,.2],[1.2,0.],[1.6,-.2],[1.6,.2],[2.0,0.]]: cell.call(k[0],k[1])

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
	for w: Node3D in wheels: w.rotation.z = -now*1.9
	var span := EAST-WEST-.3
	var head := WEST+.15+fposmod((now-26.5)*.8,span+1.6)
	for t: Array in trains:
		var x: float = head-t[1]
		t[0].visible = x>WEST+.2 and x<EAST-.2
		t[0].position = rail(clampf(x,WEST,EAST))
		t[0].rotation.y = atan2(-(rail(x+.2).z-rail(x-.2).z),.4)
	headlight.position = rail(clampf(head+.28,WEST,EAST))+Vector3(0,.06,.03)
	headlight.visible = head<EAST-.3
