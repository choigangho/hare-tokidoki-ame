extends "res://pixel/QuietCamphor.gd"
# 학교 밑의 긴 축대(QuietLife.gd 가 부른다). 풀섬 동쪽으로 윗길과 아랫길 사이를 받친다.
# 돌담에 아이들이 그린 타일이 한 줄로 박혀 있고, 담 위 좁은 땅의 풀과 수국이 늘어진다. 동쪽은 낮은 담 뒤의 풀 둑에 벚나무 두 그루.
# 아랫길은 담 밑의 배수로와 흰 줄로 폭을 잡는다. 높이는 camphor.json(tools/pixel/camphor_ground.py)의 것을 함께 쓴다.
const FOOT_B := -58.9      # 담의 앞면
const WEST_B := -8.95
const SPLIT := 5.6         # 여기까지 높은 담, 그 동쪽은 낮은 담과 풀 둑
const EAST_B := 18.1
const LOW_Y := 7.72
static func lane_b() -> PackedVector2Array: return PackedVector2Array([Vector2(WEST_B,-59.0),Vector2(EAST_B,-59.0),Vector2(EAST_B,-52.9),Vector2(-10.22,-52.9),Vector2(-9.02,-55.9)])
static func holes() -> Array: return load("res://pixel/QuietDye.gd").pieces(lane_b())
static func covers(x: float,z: float) -> bool: return x>-9. and x<28. and z>-62.9 and z<-52.
static func edge_b(x: float) -> float: return remap(x,EAST_B,20.4,FOOT_B,-58.) if x<20.4 else remap(x,20.4,28.,-58.,-57.7)      # 시멘트 담 밑 낮은 담의 줄
static func step_g(x: float,z: float) -> float:
	if x>-8.95 and x<4. and z<-54. and z>-58.62: return land(x,z)+.012      # 옛 비탈이 막던 아랫길
	if x>18.1 and z>edge_b(x)+.3 or x<-8.9 or x>28. or x<=18.1 and z>-58.6 or z<-62.7: return NAN
	return NAN if z<-60.35 and x<SPLIT-.2 else -INF
var top_b: Array = []

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 1717
	start(life.village,Vector3.ZERO,0.)
	var node := Node3D.new()
	node.name = "bank"
	var was: Array = [town.stage,town.bins]
	was[0].add_child(node)
	town.stage = node
	town.bins = {}
	wall_b()
	tiles_b()
	ledge_b()
	slope_b()
	lane_()
	town.pack()
	town.stage = was[0]
	town.bins = was[1]
	for title: String in leaf_p: life.quiet.scatter(title,leaf_p[title],title.begins_with("cn_leaf"))

func wall_b() -> void:
	var mason: RefCounted = midway.new()
	mason.town = town
	mason.kit = kit
	mason.wound = true
	for part: Dictionary in midway.data().east.bank: mason.wall(part)
	top_b = midway.data().east.bank[0].line
	kit.stand(Vector3.ZERO,0.)
func cap(x: float) -> float:      # 높은 담의 위 끝
	for i in range(1,top_b.size()-2):
		if x<=top_b[i+1][0]: return lerpf(top_b[i][2],top_b[i+1][2],clampf((x-top_b[i][0])/(top_b[i+1][0]-top_b[i][0]),0.,1.))
	return top_b[-2][2]

# 졸업하는 아이들이 해마다 구워 붙인 타일. 가운데에 이름판
func tiles_b() -> void:
	kit.stand(Vector3.ZERO,0.)
	for i in 14:
		var u := -6.1+i*.78+(1.3 if i>6 else 0.)
		if u>5.2: break
		var y := 7.62+.05*(i%2)
		var s := .46
		kit.box("mw_cope",u-s*.5-.03,u+s*.5+.03,y-.03,y+s+.03,-FOOT_B-.075,-FOOT_B+.02)
		board("sbw_tile%d"%i,Rect2(u-s*.5,y,s,s),-FOOT_B-.082)
	kit.box("mw_cope",-.99,.19,7.63,8.10,-FOOT_B-.085,-FOOT_B+.02)
	board("sbw_name",Rect2(-.95,7.66,1.10,.41),-FOOT_B-.092)
	for u: float in [-3.5,2.9]:      # 담에 단 외등
		kit.beam("hu_post",kit.p(u,8.68,-FOOT_B),kit.p(u,8.74,-FOOT_B-.34),.035,.035)
		kit.turn("of_enamel" if town.sizes.has("of_enamel") else "pz_ivory",kit.p(u,8.75,-FOOT_B-.36),[[.0,.02],[-.05,.13],[-.07,.13]],10)
		kit.turn("cf_bulb",kit.p(u,8.68,-FOOT_B-.36),[[.02,.0],[.0,.035],[-.04,.042],[-.075,.0]],8)
		town.lamp(kit.p(u,8.50,-FOOT_B-.62),"ffc27a",1.0,4.6)

# 담 위의 좁은 땅: 윗길 난간까지
func ledge_b() -> void:
	for i in 29:
		var a := -8.7+i*.5
		var b := minf(a+.5,SPLIT-.1)
		var c := func(x: float,t: float) -> Vector3:
			var road: float = maxf(land(x,-61.9) if x<-4. else 9.0+minf(.3,(x+4.)*.075),cap(x))
			return Vector3(x,lerpf(cap(x)-.05,road+.05,t)+.12*sin(t*PI),lerpf(FOOT_B-.12,-60.42,t))
		for n in 3:
			var v := [c.call(a,(n+1)/3.),c.call(b,(n+1)/3.),c.call(b,n/3.),c.call(a,n/3.)]
			kit.quad("gk_turf",v,v.map(func(o: Vector3) -> Vector2: return Vector2(o.x+80.,o.z+110.)))
		for n in 13: blade_p(["qt_fern","qt_grass0","qt_grass1","mw_weed1","qt_fern"][n%5],c.call(lerpf(a,b,dice.randf()),dice.randf_range(.03,.9))-Vector3.UP*.03,dice.randf_range(.5,1.15))
		if i%4==1:
			var at: Vector3 = c.call(a,.42)+Vector3.UP*.20
			crown_([at],at.y-.3,.40,.52,180.,"qt_leaf")
			hydra(at+Vector3.UP*.06,.46,.60,["ot_fl_blue","ot_fl_violet","ot_fl_pink"][(i/4)%3],10)
	# 서쪽 끝의 구석: 윗길 굽이와 섬 사이
	lay_c("gk_turf",PackedVector2Array([Vector2(-9.25,-61.75),Vector2(-7.0,-61.95),Vector2(-5.2,-61.3),Vector2(-5.2,-60.3),Vector2(-9.0,-60.3)]),func(x: float,z: float) -> float: return land(x,-61.9)+.07+.26*sin(clampf((-60.2-z)/1.7,0.,1.)*PI))
	for i in 110:
		var x := dice.randf_range(-9.,-5.4)
		blade_p(["qt_fern","qt_grass0","qt_grass1"][i%3],Vector3(x,land(x,-61.9)+.06,dice.randf_range(-61.6,-60.3)),dice.randf_range(.45,.95))
	for k: Array in [[-7.0,-60.45,8.42],[-6.3,-60.35,8.5],[-7.7,-60.5,8.35]]: crown_([Vector3(k[0],k[2],k[1])],k[2]-.3,.42,.5,190.,"qt_leaf")
	# 담을 타고 늘어지는 잎
	for k: Array in [[-7.3,.7,1.0],[-4.7,.5,.55],[-1.9,.55,.6],[1.5,.6,.55],[4.6,.7,1.1]]:
		for i in int(150*k[1]):
			var off := dice.randfn()*.42
			var x: float = k[0]+off*k[1]
			var t := dice.randf()*(1.-minf(absf(off),.95))
			crown_([Vector3(x,cap(x)+.05-t*k[2],FOOT_B+.06)],0.,.07,.11,260.,"qt_leaf")

# 낮은 담 뒤의 풀 둑과 벚나무 둘
func hill(x: float,z: float) -> float:
	var t := clampf((FOOT_B-.2-z)/3.6,0.,1.)
	return lerpf(LOW_Y-.04,9.56,t)+.22*sin(t*PI)+.05*sin(x*1.3)*sin(t*PI)
func slope_b() -> void:
	lay_c("gk_turf",PackedVector2Array([Vector2(SPLIT,-62.72),Vector2(18.7,-62.72),Vector2(18.7,-60.3),Vector2(EAST_B,FOOT_B-.1),Vector2(SPLIT,FOOT_B-.1)]),hill)
	for i in 620:
		var x := dice.randf_range(SPLIT+.1,EAST_B-.1)
		var z := dice.randf_range(-62.6,FOOT_B-.25)
		blade_p(["qt_grass0","qt_grass1","qt_grass0","qt_fern","mw_weed1","mw_weed0"][i%6],Vector3(x,hill(x,z)-.03,z),dice.randf_range(.45,1.05))
	for k: Array in [[6.5,-59.7,.50,0],[7.7,-60.6,.46,1],[11.4,-59.8,.52,2],[12.3,-61.3,.48,0],[16.3,-59.8,.50,1],[17.2,-61.2,.46,0]]:
		var at := Vector3(k[0],hill(k[0],k[1])+.24,k[1])
		crown_([at],at.y-.3,k[2]*.9,k[2]*.9,190.,"qt_leaf")
		hydra(at+Vector3.UP*.06,k[2],k[2]*1.3,["ot_fl_blue","ot_fl_violet","ot_fl_pink"][k[3]],12)
	for k: Array in [[9.5,-60.7,1.],[14.3,-60.9,.9]]: cherry(Vector3(k[0],hill(k[0],k[1])-.08,k[1]),k[2])
	# 시멘트 담 밑의 좁은 자락
	var hem := func(x: float,z: float) -> float:
		var t := clampf((x-EAST_B)/9.9,0.,1.)
		return lerpf(lerpf(LOW_Y-.02,7.18,t),lerpf(8.9,8.1,t),clampf((edge_b(x)-.1-z)/1.5,0.,1.))
	lay_c("gk_turf",PackedVector2Array([Vector2(EAST_B,-60.7),Vector2(28.,-60.7),Vector2(28.,-57.8),Vector2(20.4,-58.1),Vector2(EAST_B,FOOT_B-.1)]),hem)
	for i in 300:
		var x := dice.randf_range(EAST_B+.1,27.9)
		var z := dice.randf_range(-60.5,edge_b(x)-.2)
		blade_p(["qt_grass0","qt_fern","qt_grass1","mw_weed1"][i%4],Vector3(x,hem.call(x,z)-.03,z),dice.randf_range(.5,1.1))
func cherry(o: Vector3,s: float) -> void:
	bark_ = SurfaceTool.new()
	bark_.begin(Mesh.PRIMITIVE_TRIANGLES)
	tips_ = []
	stem_([[o,.25*s],[o+Vector3(.02,.3,0),.19*s],[o+Vector3(-.08,1.1,.08)*s,.16*s],[o+Vector3(-.04,1.8,.20)*s,.15*s],[o+Vector3(.02,2.2,.22)*s,.10*s]],10,.05)
	for k: Array in [[Vector3(-.85,.65,.30),1.6,.12],[Vector3(.80,.70,.25),1.6,.12],[Vector3(.1,.9,.9),1.5,.10],[Vector3(-.1,1.2,-.5),1.3,.10]]: branch_(o+Vector3(0.,1.75,.2)*s,k[0],k[1]*s,k[2]*s,2)
	var node := MeshInstance3D.new()
	node.name = "sakura"
	node.mesh = bark_.commit()
	node.material_override = town.skin("al_bark")
	town.stage.add_child(node)
	crown_(tips_,o.y+2.*s,.55,.85,58.,"qt_leaf")

# --- 아랫길 ----------------------------------------------------------------
func lane_() -> void:
	lay_c("mw_road",lane_b(),func(x: float,z: float) -> float: return land(x,z)+.012)
	stripe_("pz_grate",[[WEST_B+.1,FOOT_B+.03],[EAST_B,FOOT_B+.03]],.06,.26,.020)
	stripe_("pz_ivory",[[WEST_B+.1,FOOT_B],[EAST_B,FOOT_B]],1.15,.10,.024)      # 걷는 길섶
	stripe_("pz_ivory",[[-10.1,-53.1],[EAST_B,-53.1]],-.10,.10,.024)
	for k: Array in [[2.4,-56.2],[12.6,-55.1]]:
		var o := Vector3(k[0],land(k[0],k[1])+.02,k[1])
		var s: Vector2 = town.extent("cn_hole")*.5
		kit.quad("cn_hole",[o+Vector3(-s.x,0,-s.y),o+Vector3(s.x,0,-s.y),o+Vector3(s.x,0,s.y),o+Vector3(-s.x,0,s.y)],[Vector2.ZERO,Vector2(s.x*2.,0),s*2.,Vector2(0,s.y*2.)])
	for i in 190:      # 담 밑의 풀
		var x := dice.randf_range(WEST_B+.2,EAST_B)
		var z := FOOT_B+.02+.06*dice.randf()
		blade_p(["qt_grass0","mw_weed2","qt_fern"][i%3],Vector3(x,land(x,z)-.02,z),dice.randf_range(.22,.5))
func tick(_now: float) -> void: pass
