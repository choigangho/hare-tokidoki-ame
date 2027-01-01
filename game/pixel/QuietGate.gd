extends "res://pixel/QuietCamphor.gd"
# 육교를 건너 비탈로 드는 어귀의 돌마당(QuietLife.gd 가 부른다). 차는 여기까지 오고, 사람은 여기서부터 걸어 오른다.
# 사진에 있는 것: 닳은 작은 돌바닥과 판돌 한 줄, 주황 빗금의 쇠판, 둥근 거울, 자전거를 막는 쇠고리, 붉은 호스 상자, 집 밑의 높은 돌축대.
# 날마다 여기를 쓰는 할아버지가 잎을 모으고 있다.
const PAVE := [[-14.8,-41.75],[-11.75,-41.75],[-11.5,-43.3],[-9.9,-44.9],[-8.2,-45.9],[-5.6,-46.7],[-5.6,-52.88],[-10.2,-52.88],[-12.35,-50.45],[-13.45,-50.75],[-13.2,-48.2],[-17.95,-48.5],[-19.0,-48.05],[-21.0,-47.3],[-20.6,-44.2],[-18.2,-42.1]]
const LINE := [[-13.3,-41.75],[-13.3,-44.6],[-15.2,-48.45]]      # 판돌이 지나는 길
var high := {}      # 1 m 칸마다 잰 땅의 높이

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 1818
	start(life.village,Vector3.ZERO,0.)
	survey()
	var node := Node3D.new()
	node.name = "gate"
	var was: Array = [town.stage,town.bins]
	was[0].add_child(node)
	town.stage = node
	town.bins = {}
	pave_g()
	wall_g()
	guard_g()
	mirror_g(Vector3(-10.0,0.,-45.35))
	corner_g()
	green_g()
	town.pack()
	town.stage = was[0]
	town.bins = was[1]
	for title: String in leaf_p: life.quiet.scatter(title,leaf_p[title],false)

func survey() -> void:
	for x in range(-23,-3):
		for z in range(-55,-39):
			var y: float = life.village.height(Vector3(x,1.6,z))
			if is_finite(y) and y<7.: high[Vector2i(x,z)] = y
	high[Vector2i(-13,-42)] = 6.29
	high[Vector2i(-14,-42)] = 6.29
	high[Vector2i(-12,-42)] = 6.29
	for turn in 8:      # 빈 칸은 이웃에서 잇는다
		var more := {}
		for x in range(-23,-3):
			for z in range(-55,-39):
				if Vector2i(x,z) in high: continue
				var sum := 0.
				var n := 0
				for d: Vector2i in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
					if Vector2i(x,z)+d in high:
						sum += high[Vector2i(x,z)+d]
						n += 1
				if n: more[Vector2i(x,z)] = sum/n
		high.merge(more)
func lie(x: float,z: float) -> float:
	var i := floori(x)
	var j := floori(z)
	var at := func(a: int,b: int) -> float: return high.get(Vector2i(a,b),6.3)
	return lerpf(lerpf(at.call(i,j),at.call(i+1,j),x-i),lerpf(at.call(i,j+1),at.call(i+1,j+1),x-i),z-j)
func on(x: float,z: float,y := 0.) -> Vector3: return Vector3(x,lie(x,z)+y,z)

func pave_g() -> void:
	var ring := PackedVector2Array()
	for k: Array in PAVE: ring.append(Vector2(k[0],k[1]))
	lay_c("br_cobble",ring,func(x: float,z: float) -> float: return lie(x,z)+.045)
	for i in LINE.size()-1:
		var a := Vector2(LINE[i][0],LINE[i][1])
		var b := Vector2(LINE[i+1][0],LINE[i+1][1])
		var n := ceili(a.distance_to(b)/.5)
		var side := (b-a).normalized().orthogonal()*.65
		for j in n:
			var p := a.lerp(b,float(j)/n)
			var q := a.lerp(b,float(j+1)/n)
			var v := [q+side,q-side,p-side,p+side]
			var w := v.map(func(o: Vector2) -> Vector3: return on(o.x,o.y,.058))
			if (w[1]-w[0]).cross(w[2]-w[0]).y>0.: w = [w[1],w[0],w[3],w[2]]
			kit.quad("br_flag",w,[Vector2(0,j*.5),Vector2(1.3,j*.5),Vector2(1.3,j*.5+.5),Vector2(0,j*.5+.5)])
	# 돌바닥과 찻길이 만나는 낮은 경계돌과 그 안의 쇠 물받이
	for k: Array in [[13,14],[12,13]]:
		var a: Array = PAVE[k[0]]
		var b: Array = PAVE[k[1]]
		kit.beam("mw_cope",on(a[0],a[1],.02),on(b[0],b[1],.02),.24,.12)

func wall_g() -> void:
	var mason: RefCounted = midway.new()
	mason.town = town
	mason.kit = kit
	mason.wound = true
	for part: Dictionary in midway.data().east.gate: mason.wall(part)
	kit.stand(Vector3.ZERO,0.)

# 다리 어귀의 양옆: 흰 바탕에 주황 빗금을 그은 쇠판
func guard_g() -> void:
	for k: Array in [[[-15.15,-42.05],[-18.3,-41.85]],[[-11.55,-42.35],[-11.2,-43.5]],[[-11.2,-43.5],[-9.75,-44.75]]]:
		var a := on(k[0][0],k[0][1])
		var b := on(k[1][0],k[1][1])
		kit.stand(a,atan2(-(b-a).z,(b-a).x))
		var long := Vector2(b.x-a.x,b.z-a.z).length()
		for s: float in [1.,-1.]:
			var p := [a+Vector3.UP*.86,b+Vector3.UP*.86,b+Vector3.UP*.60,a+Vector3.UP*.60].map(func(o: Vector3) -> Vector3: return o-kit.deep*.03*s)
			if s<0.: p = [p[1],p[0],p[3],p[2]]
			kit.quad("br_guard",p,[Vector2(0,0),Vector2(long,0),Vector2(long,.25),Vector2(0,.25)])
		kit.beam("br_steel",a+Vector3.UP*.73,b+Vector3.UP*.73,.24,.05)
		for i in maxi(2,ceili(long/1.5)+1):
			var o: Vector3 = a.lerp(b,(float(i)/maxi(1,ceili(long/1.5)))*.94+.03)+kit.deep*.06
			kit.turn("br_side",o,[[.94,.0],[.94,.05],[-.1,.055]],9)
	# 자전거는 내려서 지나도록 세운 쇠고리
	var c := on(-13.3,-43.1)
	kit.stand(c,0.)
	for s: float in [-.34,.34]: kit.beam("br_steel",kit.p(s,-.05,0.),kit.p(s,.74,0.),.05,.05)
	kit.beam("br_steel",kit.p(-.27,.82,0.),kit.p(.27,.82,0.),.05,.05)
	for s: float in [-1.,1.]: kit.beam("br_steel",kit.p(s*.34,.73,0.),kit.p(s*.26,.82,0.),.05,.05)
	kit.beam("br_guard",kit.p(-.33,.50,0.),kit.p(.33,.50,0.),.10,.03)
	# 차는 여기까지: 마을 사람들이 세운 판
	var o := on(-18.55,-42.25)
	kit.stand(o,-.75)
	for s: float in [-.30,.30]: kit.box("wb_pine",s-.03,s+.03,-.1,1.22,.01,.06)
	board("br_stop",Rect2(-.375,.78,.75,.375),-.012)
	kit.box("wb_pine",-.40,.40,1.155,1.185,-.03,.07)

func mirror_g(at: Vector3) -> void:
	var o := on(at.x,at.z)
	kit.turn("br_frame",o,[[3.0,.0],[3.0,.045],[.0,.05],[-.1,.05]],9)
	kit.turn("hu_conc",o,[[.10,.0],[.10,.12],[-.1,.16]],10)
	kit.stand(o,-1.35)      # 다리에서 나온 사람과 서쪽에서 올라온 차가 함께 본다
	var s := .36
	var c := [kit.p(-s,2.86,-.12),kit.p(s,2.86,-.12),kit.p(s,2.86-s*2.,-.20),kit.p(-s,2.86-s*2.,-.20)]
	kit.quad("br_mirror",c,[Vector2(0,0),Vector2(.625,0),Vector2(.625,.625),Vector2(0,.625)])
	kit.beam("br_steel",kit.p(-.24,2.845,-.19),kit.p(.24,2.845,-.19),.025,.20)      # 거울에 붙은 챙
	kit.beam("br_steel",kit.p(0.,2.52,-.14),kit.p(0.,2.52,.0),.06,.06)

# 축대 모퉁이: 붉은 호스 상자, 비질하는 할아버지와 모은 잎, 담 위의 고양이
func corner_g() -> void:
	var o := on(-18.95,-48.05,.06)
	kit.stand(o+Vector3(-.10,0.,.42),.325)
	kit.box("hu_conc",-.42,.36,-.1,.06,-.02,.34)
	kit.box("pz_red",-.36,.30,.06,.78,.0,.30)
	board("br_hose",Rect2(-.36,.06,.66,.72),-.006)
	kit.box("pz_red",-.40,.34,.78,.81,-.04,.33)
	life.later.append(["br_sweeper_sweep",on(-16.0,-45.0,.05),.75])
	for k: Array in [[-16.05,-44.3],[-15.8,-44.2]]: town.loose("br_heap",on(k[0],k[1],.04))
	kit.stand(Vector3.ZERO,0.)
	town.loose("cat2",Vector3(-22.3,9.66,-47.55))

func green_g() -> void:
	# 축대 밑과 난간 밑에만 풀이 모인다
	for i in 90:
		var t := dice.randf()
		var p := Vector2(-19.2,-48.2).lerp(Vector2(-30.,-44.5),t)+Vector2(.05,.16+.16*absf(dice.randfn()))
		var y: float = life.village.height(Vector3(p.x,1.6,p.y))
		if is_finite(y) and y<7.: blade_p(["qt_fern","qt_grass0","mw_weed1","qt_grass1","mw_weed2"][i%5],Vector3(p.x,y-.02,p.y),dice.randf_range(.35,.9))
	for i in 46:
		var k: Array = [[-15.1,-42.0,-18.3,-41.8],[-11.5,-42.3,-9.7,-44.8]][i%2]
		var p := Vector2(k[0],k[1]).lerp(Vector2(k[2],k[3]),dice.randf())+Vector2(dice.randfn(),dice.randfn())*.06
		blade_p(["qt_grass0","mw_weed2","qt_fern"][i%3],on(p.x,p.y,-.02),dice.randf_range(.3,.65))
	# 담 위에서 흘러내린 담쟁이. 세 군데에만 덩어리로 모은다
	var ivy := [[],[],[]]
	for g: Array in [[-33.2,1.5,2.5],[-28.4,1.7,2.1],[-25.9,.7,1.0],[-20.5,1.0,2.0]]: vine_g(g,ivy)
	for k in 3: life.quiet.scatter("qt_ivy%d"%k,ivy[k],false)
	town.lamp(Vector3(-14.6,7.9,-43.9),"ffd09c",2.4,5.5)      # 다리 쪽 등이 되비치는 빛
	# 담 위로 넘어온 감나무 가지의 그늘. 사진의 빈 나무 자리에 유월의 잎을 단다
	var o := Vector3(-21.6,9.5,-50.3)
	bark_ = SurfaceTool.new()
	bark_.begin(Mesh.PRIMITIVE_TRIANGLES)
	tips_ = []
	stem_([[o,.17],[o+Vector3(.05,.9,.05),.13],[o+Vector3(.15,1.7,.15),.11],[o+Vector3(.15,2.1,.2),.07]],9,.03)
	for k: Array in [[Vector3(.9,.7,.5),1.5,.09],[Vector3(-.5,.9,.7),1.3,.08],[Vector3(.3,1.1,-.6),1.3,.08]]: branch_(o+Vector3(.14,1.6,.14),k[0],k[1],k[2],2)
	kaki()
func kaki() -> void:
	var node := MeshInstance3D.new()
	node.name = "gate_kaki"
	node.mesh = bark_.commit()
	node.material_override = town.skin("cn_bark")
	town.stage.add_child(node)
	crown_(tips_,11.,.42,.66,80.,"qt_leaf")

const FACE := [[-35.3,-42.98],[-19.34,-48.42]]
func vine_g(g: Array,ivy: Array) -> void:      # [가운데 x, 반너비, 늘어지는 길이]
	var n := Vector3(5.44,0.,15.96).normalized()
	for i in int(g[1]*64.):
		var off := dice.randfn()*.5
		var x: float = g[0]+off*g[1]
		var y := 9.66
		var low: float = y-g[2]*exp(-off*off*2.2)*dice.randf_range(.3,1.15)
		var drift := dice.randfn()*.35
		while y>low:
			y -= dice.randf_range(.03,.055)
			x = minf(x+(drift+dice.randfn()*.5)*.035,-19.5)
			var p := n.slerp(Vector3(dice.randfn(),dice.randfn(),dice.randfn()).normalized(),.28).normalized()
			p = (p+Vector3.UP*.4).normalized()
			var side := Vector3.UP.cross(p).rotated(p,dice.randfn()*.35).normalized()
			var late: float = (9.66-y)/g[2]+dice.randfn()*.3
			ivy[0 if late<.6 else 1 if late<1.1 else 2].append(Transform3D(Basis(side,p.cross(side),p)*dice.randf_range(.7,1.3),
				Vector3(x,y,remap(x,FACE[0][0],FACE[1][0],FACE[0][1],FACE[1][1]))+n*(.06+dice.randf()*.06)))
