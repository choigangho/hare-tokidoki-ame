extends "res://pixel/QuietPath.gd"
# 흰 이층집(homes/B2396.gd)의 마당과 대문 앞, 그리고 텃밭 길 끝에서 이 집 앞의 큰길까지(QuietLife.gd 가 부른다).
# 浅海 부부는 축제에 나갈 금붕어를 기른다. 마당의 물그릇과 얕은 물통, 현관 옆의 유리 수조, 대문 위의 금붕어 깃발이 그 쓰임을 보인다.
# 마당의 자리는 집 좌표다: x 북쪽, y 0 이 마당, z 길 쪽.
const O_W := Vector3(-24.39,9.55,-52.5)
const TURN_W := 1.8992
# 텃밭 길 끝에서 큰길까지: x, 산 쪽 끝(z, 높이), 집 쪽 끝(z, 높이)
const LANE := [[-35.1,-71.55,10.84,-69.86,10.82],[-33.6,-71.3,10.32,-68.7,10.15],[-32.,-70.7,9.92,-67.7,9.55],[-30.,-69.9,9.82,-66.75,9.42],[-28.,-68.7,9.66,-66.15,9.12],[-26.,-67.9,9.42,-65.75,8.82],[-24.,-66.5,8.98,-65.0,8.56],[-22.2,-64.9,8.48,-63.4,8.14]]
var swim: Array = []      # [그림, 가운데, 반지름 둘, 빠르기, 처음 각, 수조인가]
var flags: Array = []
var bells: Array = []

static func holes() -> Array:
	var ring := PackedVector2Array()
	for k: Array in LANE: ring.append(Vector2(k[0],k[1]+.05))
	for i in range(LANE.size()-1,-1,-1): ring.append(Vector2(LANE[i][0],LANE[i][3]+.1))
	return load("res://pixel/QuietDye.gd").pieces(ring)
static func covers(x: float,z: float) -> bool:      # 길 위와 이 집 마당의 나무는 비킨다
	var q := Vector2(x-O_W.x,z-O_W.z)
	var u := q.x*cos(TURN_W)-q.y*sin(TURN_W)
	var w := q.x*sin(TURN_W)+q.y*cos(TURN_W)
	if u>-5.2 and u<7.4 and w>-2.4 and w<3.4: return true
	return x>LANE[0][0] and x<LANE[-1][0] and z>side_z(x,1)-.5 and z<side_z(x,3)+.4
static func lane_y(x: float,z: float) -> float:
	for i in LANE.size()-1:
		var a: Array = LANE[i]
		var b: Array = LANE[i+1]
		if x>b[0]: continue
		var t := clampf((x-a[0])/(b[0]-a[0]),0.,1.)
		var k := clampf((z-lerpf(a[1],b[1],t))/(lerpf(a[3],b[3],t)-lerpf(a[1],b[1],t)),0.,1.)
		return lerpf(lerpf(a[2],b[2],t),lerpf(a[4],b[4],t),k)
	return LANE[-1][2]
static func side_z(x: float,k: int) -> float:
	for i in LANE.size()-1:
		if x<=LANE[i+1][0]: return remap(x,LANE[i][0],LANE[i+1][0],LANE[i][k],LANE[i+1][k])
	return LANE[-1][k]
static func step_g(x: float,z: float) -> float:
	if x<LANE[0][0] or x>LANE[-1][0]: return NAN
	if z>side_z(x,1)-.05 and z<side_z(x,3)+.05: return lane_y(x,z)
	return -INF if z>side_z(x,1)-1.3 and z<side_z(x,1) else NAN

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 1515
	start(life.village,Vector3.ZERO,0.)
	lane_w()
	kit.stand(O_W,TURN_W)
	yard_w()
	porch_w()
	veranda_w()
	pine(Vector3(-4.1,0.,2.2),1.9,-.5)
	pine(Vector3(5.6,0.,2.75),1.6,.4)
	street_w()
	flags_w()
	for title: String in leaf_p: life.quiet.scatter(title,leaf_p[title])
	for k in 3: life.quiet.scatter("qt_pine%d"%k,needles[k])

func P(x: float,y: float,z: float) -> Vector3: return kit.p(x,y,-z)
func cube(title: String,x0: float,x1: float,y0: float,y1: float,z0: float,z1: float) -> void: kit.box(title,x0,x1,y0,y1,-z1,-z0)
func disc(title: String,o: Vector3,r: float) -> void:
	for i in 12:
		var a := Vector3(sin(TAU*i/12.),0.,cos(TAU*i/12.))*r
		var b := Vector3(sin(TAU*(i+1)/12.),0.,cos(TAU*(i+1)/12.))*r
		kit._tri(title,[o,o+a,o+b],[Vector2(1,1),Vector2(1.+a.x,1.+a.z),Vector2(1.+b.x,1.+b.z)],Vector3.UP)
func lying(title: String,o: Vector3,turn: float,big := 1.) -> void:      # 물 위에 누운 그림
	var s: Vector2 = town.extent(title)*.5*big
	var x := Vector3(cos(turn),0.,sin(turn))
	var z := Vector3(-x.z,0.,x.x)
	kit.quad(title,[o-x*s.x-z*s.y,o+x*s.x-z*s.y,o+x*s.x+z*s.y,o-x*s.x+z*s.y],[Vector2.ZERO,Vector2(s.x*2.,0)/big,s*2./big,Vector2(0,s.y*2.)/big])

# --- 물그릇과 금붕어 ----------------------------------------------------------
func school_(o: Vector3,rx: float,rz: float,many: int,kinds: Array) -> void:
	for i in many:
		var node := MeshInstance3D.new()
		var title: String = "gf_fish%d"%kinds[i%kinds.size()]
		node.mesh = life.quiet.card(title)
		node.material_override = town.skin(title)
		node.scale = Vector3.ONE*.7
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		town.stage.add_child(node)
		swim.append([node,o,rx*dice.randf_range(.35,.85),rz*dice.randf_range(.35,.85),dice.randf_range(.18,.42)*(1. if i%3 else -1.),dice.randf()*TAU,false])

func bowl(x: float,z: float,r: float,high: float,k: int,kinds: Array,pads: int,bloom: bool) -> void:
	var o := P(x,0.,z)
	kit.turn("gf_bowl%d"%k,o,[[high-.07,r-.06],[high,r-.05],[high,r],[high*.55,r*1.05],[.06,r*.80],[.0,r*.80]],14)
	disc("gf_water",o+Vector3.UP*(high-.045),r-.05)
	for i in pads:
		var a := i*2.4+x
		var q := o+Vector3(cos(a),0.,sin(a))*(r-.18)*(.55+.45*fmod(i*.37,1.))+Vector3.UP*(high-.036+.003*i)
		lying("gf_pad",q,a,dice.randf_range(.45,.72))
	if bloom: town.loose("gf_lily",o+Vector3(.08,high-.05,-.04)).scale = Vector3.ONE*.72
	school_(o+Vector3.UP*(high-.040),r-.08,r-.08,kinds.size()+1,kinds)

func yard_w() -> void:
	# 얕은 나무 물통. 반은 갈대발로 그늘을 지운다
	const X0_ := -3.15
	const X1_ := -.95
	const Z0_ := .15
	const Z1_ := 1.35
	for k: Array in [[X0_,X1_,Z0_,Z0_+.05],[X0_,X1_,Z1_-.05,Z1_],[X0_,X0_+.05,Z0_,Z1_],[X1_-.05,X1_,Z0_,Z1_]]: cube("gf_bowl2",k[0],k[1],.0,.36,k[2],k[3])
	for x: float in [X0_-.03,-2.05,X1_+.03]:
		for z: float in [Z0_-.03,Z1_+.03]: stick("wb_pine",P(x,0.,z),P(x,.40,z),.06)
	var v := [P(X0_+.05,.30,Z1_-.05),P(X1_-.05,.30,Z1_-.05),P(X1_-.05,.30,Z0_+.05),P(X0_+.05,.30,Z0_+.05)]
	kit.quad("gf_water",[v[0],v[3],v[2],v[1]],[Vector2(0,0),Vector2(0,1.1),Vector2(2.1,1.1),Vector2(2.1,0)])
	school_(P((X0_+X1_)*.5,.306,(Z0_+Z1_)*.5),.48,.95,11,[0,0,1,2,0])
	for i in 4: lying("gf_pad",P(-1.25-.16*(i%2),.309+.002*i,.38+.17*i),i*1.9,.55)
	for k: Array in [[X0_+.1,Z0_-.05],[X0_+.1,Z1_+.05],[-2.0,Z0_-.05],[-2.0,Z1_+.05]]: stick("wb_pine",P(k[0],0.,k[1]),P(k[0],1.12 if k[1]<.5 else .86,k[1]),.035)
	var s := [P(X0_-.05,1.14,Z0_-.15),P(-1.9,1.14,Z0_-.15),P(-1.9,.86,Z1_+.2),P(X0_-.05,.86,Z1_+.2)]
	kit.quad("fy_sudare",s,[Vector2(0,0),Vector2(1.3,0),Vector2(1.3,1.5),Vector2(0,1.5)])
	kit.quad("fy_sudare",[s[1],s[0],s[3],s[2]],[Vector2(0,0),Vector2(1.3,0),Vector2(1.3,1.5),Vector2(0,1.5)])
	bowl(-.25,1.35,.44,.46,0,[0,1],3,true)
	bowl(.05,2.45,.36,.38,1,[2,0],2,false)
	bowl(-1.15,2.35,.50,.42,0,[3,0,1],4,true)
	bowl(-2.35,2.5,.38,.44,1,[0,2],3,false)
	bowl(-4.45,-.55,.42,.46,0,[0,1],4,true)
	# 물 가는 호스와 양동이, 기대 세운 뜰채
	var from := P(.42,.02,.55)
	for i in 26:
		var a := i*.62
		var to := P(.30+cos(a)*(.22+.004*i),.025+.006*(i%5),.55+sin(a)*(.22+.004*i))
		stick("gk_paint1",from,to,.026)
		from = to
	town.loose("cl_pail",P(-3.5,0.,.95)).scale = Vector3.ONE*.8
	for i in 2:
		var a := P(-3.42-.16*i,.02,.30+.1*i)
		var b := P(-3.35-.16*i,1.45,-.35)
		stick("wb_pine",a+(b-a)*.22,b,.024)
		town.face("gf_net",a+kit.right*-.17+Vector3.UP*.34,kit.right,(a-b).normalized(),Vector2(.34,.34),Vector2.ZERO,null,Vector2i.ONE,true)
	# 먹이 통을 올려 둔 작은 걸상
	cube("of_plank",-.95,-.45,.30,.34,-.55,-.20)
	for x: float in [-.91,-.49]:
		for z: float in [-.51,-.24]: stick("wb_pine",P(x,0.,z),P(x,.30,z),.04)
	kit.turn("ot_tin",P(-.80,.34,-.38),[[.17,.0],[.17,.075],[.0,.075]],10)
	board_z("gf_food",-.66,.34,-.30,.14)
	# 담 안쪽의 철쭉과 수국
	for k: Array in [[-4.75,1.2,.45,"ot_fl_pink"],[-3.2,2.9,.34,"ot_fl_blue"],[3.3,2.7,.44,"ot_fl_violet"],[6.9,2.5,.40,"ot_fl_blue"],[3.2,.9,.34,"ot_fl_pink"],[-4.7,-8.4,.5,"ot_fl_blue"]]:
		hydra(P(k[0],.24,k[1]),k[2],k[2]*1.25,k[3],7)
	for i in 60:
		var q := Vector2(dice.randf_range(-5.,.6),dice.randf_range(2.6,3.15)) if i%3 else Vector2(dice.randf_range(3.,7.2),dice.randf_range(2.7,3.1))
		blade_p(["qt_fern","qt_grass0","qt_grass1"][i%3],P(q.x,-.02,q.y),dice.randf_range(.3,.65))

func board_z(title: String,x: float,y: float,z: float,w: float) -> void:      # 길 쪽을 보는 작은 그림. 너비에 맞춘다
	var s: Vector2 = town.extent(title)
	board(title,Rect2(x,y,w,w*s.y/s.x),-z)

# --- 현관 옆의 유리 수조와 상장 ----------------------------------------------------
func porch_w() -> void:
	var a := 3.72
	cube("of_plank",a,a+1.24,.0,.62,-1.60,-1.16)
	cube("bw_dark",a-.03,a+1.27,.62,.66,-1.63,-1.13)
	board("gf_tank",Rect2(a+.03,.68,1.18,.74),1.18)
	board("gf_tank",Rect2(a+.03,.68,1.18,.74),1.58)
	kit.flank("gf_tank",a+.02,.68,1.42,1.18,1.58,-1.)
	kit.flank("gf_tank",a+1.22,.68,1.42,1.18,1.58,1.)
	for x: float in [a+.01,a+1.23]:
		for z: float in [-1.59,-1.17]: stick("bw_dark",P(x,.66,z),P(x,1.45,z),.035)
	for y: float in [.67,1.44]:
		for z: float in [-1.59,-1.17]: stick("bw_dark",P(a,y,z),P(a+1.24,y,z),.035)
	cube("bw_dark",a,a+1.24,1.46,1.52,-1.60,-1.16)
	town.lamp(P(a+.62,1.15,-.85),"c9e8de",1.0,2.6)
	for i in 5:      # 수조 속의 금붕어
		var node := MeshInstance3D.new()
		var title: String = "gf_side%d"%(i%3)
		node.mesh = life.quiet.card(title)
		node.material_override = town.skin(title)
		node.scale = Vector3.ONE*.62
		town.stage.add_child(node)
		swim.append([node,P(a+.62,.86+.10*i,-1.165),.42,.0,dice.randf_range(.25,.5),dice.randf()*TAU,true])
	board_z("gf_note",3.42,1.30,-2.28,.34)
	board_z("gf_prize",3.40,1.84,-2.33,.36)
	# 축제에 보낼 물통: 겹쳐 둔 발포 상자와 비닐봉지의 금붕어
	for i in 3: cube("ot_foam",.02-.02*i,.56-.02*i,.22*i,.22*i+.20,-1.95,-1.55)

# --- 툇마루: 포이를 말리는 대, 풍경 ---------------------------------------------------
func veranda_w() -> void:
	for z: float in [-3.55,-4.75]:
		for x: float in [-4.62,-4.38]: stick("wb_pine",P(x,0.,z),P(-4.5,1.05,z),.035)
	for y: float in [.42,.66,.90]:
		var w := .5-.42*y
		stick("wb_pine",P(-4.5-w*.24,y,-3.5),P(-4.5-w*.24,y,-4.8),.022)
		for i in 9:
			var node: MeshInstance3D = town.loose("gf_poi%d"%((i+int(y*10.))%3),P(-4.5-w*.24,y+.015,-3.62-.13*i),false)
			node.rotation = Vector3(0.,TURN_W-PI*.5,PI)
			node.position += Vector3.UP*.29
	for i in 3:
		var bell := Node3D.new()
		bell.position = P(-4.12,2.20,-3.9-1.3*i)
		town.stage.add_child(bell)
		var part: MeshInstance3D = town.loose("rm_furin",Vector3.ZERO,false)
		part.reparent(bell,false)
		part.position = Vector3(0.,-town.extent("rm_furin").y,0.)
		bells.append([bell,i*1.7])

# 마당 소나무: 굽은 줄기에 바늘잎이 층층이 구름처럼 앉는다
var needles := [[],[],[]]
func pine(at: Vector3,high: float,lean: float) -> void:
	var o := P(at.x,at.y,at.z)
	var pads := []
	for i in 7:
		var t := (i+1)/7.
		var to := P(at.x+lean*sin(t*PI*1.15)*.9+lean*t*.3,high*t,at.z+.16*sin(t*5.))
		stick("cf_beam",o,to,.15*(1.-t*.65))
		if i>1 or i==1 and high>1.7:
			var s := 1. if i%2 else -1.
			var arm: Vector3 = to+kit.right*s*(.62-.34*t)+kit.deep*.18*sin(i*2.)
			stick("cf_beam",to,arm,.05)
			pads.append([arm+Vector3.UP*.08,.62-.30*t])
		o = to
	pads.append([o+Vector3.UP*.10,.34])
	for k: Array in pads:
		for i in int(k[1]*150.):
			var a := dice.randf()*TAU
			var t := sqrt(dice.randf())
			var q: Vector3 = k[0]+Vector3(cos(a)*t,0.,sin(a)*t)*k[1]+Vector3.UP*.17*(1.-t*t)*dice.randf_range(.3,1.)
			var n := (Vector3(cos(a)*t,.9,sin(a)*t)+Vector3(dice.randfn(),dice.randfn(),dice.randfn())*.45).normalized()
			var x := n.cross(Vector3(dice.randfn(),dice.randfn(),dice.randfn())).normalized()
			needles[clampi(int(1.1+(1.-t)*1.6+dice.randfn()*.3),0,2)].append(Transform3D(Basis(x,n.cross(x),n)*.42,q))

# --- 대문 앞과 석축 밑 -----------------------------------------------------------
func base(x: float) -> float: return -2.2+.099*(x-1.75)
func street_w() -> void:
	board("gf_sign",Rect2(.10,-1.34,.36,.72),-3.56)
	cube("bw_dark",.08,.48,-.60,-.56,3.47,3.60)
	for k: Array in [[-5.35,.66],[2.86,7.30]]:
		var n := roundi((k[1]-k[0])/.75)
		for i in n:
			var a := lerpf(k[0],k[1],float(i)/n)
			var b := lerpf(k[0],k[1],float(i+1)/n)
			kit.quad("ot_soil",[P(a,base(a)+.20,3.4),P(b,base(b)+.20,3.4),P(b,base(b)+.16,4.5),P(a,base(a)+.16,4.5)],[Vector2(a,0),Vector2(b,0),Vector2(b,1.1),Vector2(a,1.1)])
			kit.beam("mw_cope",P(a,base(a)+.06,4.52),P(b,base(b)+.06,4.52),.42,.14)
			var x := lerpf(a,b,.5)
			if i%2==0 and absf(x-3.35)>.5: hydra(P(x,base(x)+.36,3.95),.34,.46,["ot_fl_blue","ot_fl_violet","ot_fl_pink"][i/2%3],6)
			for j in 4:
				var q := dice.randf_range(a,b)
				blade_p(["qt_fern","qt_grass0","mw_weed2","qt_fern"][j],P(q,base(q)+.16,dice.randf_range(3.6,4.4)),dice.randf_range(.45,.85))
		kit.beam("mw_cope",P(k[0],base(k[0])+.06,3.4),P(k[0],base(k[0])+.06,4.55),.42,.14)
		kit.beam("mw_cope",P(k[1],base(k[1])+.06,3.4),P(k[1],base(k[1])+.06,4.55),.42,.14)
	kit.quad("bw_step",[P(.66,base(.66)+.06,3.38),P(2.86,base(2.86)+.06,3.38),P(2.86,base(2.86)+.04,4.75),P(.66,base(.66)+.04,4.75)],[Vector2(0,0),Vector2(2.2,0),Vector2(2.2,1.37),Vector2(0,1.37)])
	# 대문 옆에 내놓은 물그릇 하나. 지나는 아이들이 들여다본다
	var o := P(3.35,base(3.35)+.20,4.02)
	kit.turn("gf_bowl0",o,[[.33,.28],[.40,.29],[.40,.34],[.22,.36],[.0,.27]],14)
	disc("gf_water",o+Vector3.UP*.355,.29)
	lying("gf_pad",o+Vector3(.1,.364,.08),1.,.5)
	school_(o+Vector3.UP*.360,.25,.25,3,[0,1])

func flags_w() -> void:
	# 대문 위로 솟은 장대의 금붕어 깃발. 아랫길에서도 보인다
	var foot := P(-2.9,0.,3.05)
	stick("wb_pine",foot,foot+Vector3.UP*4.3,.06)
	kit.turn("cf_bulb",foot+Vector3.UP*4.3,[[.10,.0],[.06,.06],[.0,.07],[-.05,.03]],8)
	for k: Array in [[4.05,1.5,0.],[3.25,1.15,.9],[2.60,.85,1.7]]: flag_(foot+Vector3.UP*k[0],k[1],k[2])
	# 이층 널대의 작은 깃발
	flag_(P(3.95,4.35,-1.25),.5,2.4)

func flag_(o: Vector3,big: float,late: float) -> void:
	var hinge := Node3D.new()
	hinge.position = o
	town.stage.add_child(hinge)
	var title := "gf_flag"
	var part := MeshInstance3D.new()
	part.mesh = life.quiet.card(title)
	part.material_override = town.skin(title)
	part.scale = Vector3.ONE*big
	part.position = Vector3(town.extent(title).x*.5*big+.03,-town.extent(title).y*.5*big,0.)
	hinge.add_child(part)
	flags.append([hinge,late])

# --- 텃밭 길 끝에서 큰길까지 -------------------------------------------------------
func lane_w() -> void:
	const N := 30
	for i in N:
		var a := lerpf(LANE[0][0],LANE[-1][0],float(i)/N)
		var b := lerpf(LANE[0][0],LANE[-1][0],float(i+1)/N)
		for j in 5:
			var v := []
			for q: Array in [[a,j],[b,j],[b,j+1],[a,j+1]]:
				var z := lerpf(side_z(q[0],1),side_z(q[0],3),q[1]/5.)
				v.append(Vector3(q[0],lane_y(q[0],z)+.03,z))
			kit.quad("mw_road",v,v.map(func(o: Vector3) -> Vector2: return Vector2(o.x+112.2,o.z+172.)))
		if b>-24.9: continue
		# 산 쪽: 낮은 경계석 뒤의 수국 둑
		var p := Vector3(a,lane_y(a,side_z(a,1)),side_z(a,1))
		var q_ := Vector3(b,lane_y(b,side_z(b,1)),side_z(b,1))
		kit.beam("mw_cope",p+Vector3.UP*.06,q_+Vector3.UP*.06,.14,.30)
		var back := Vector3(-.35,0.,-1.25)
		kit.quad("gk_turf",[p+back+Vector3.UP*.72,q_+back+Vector3.UP*.72,q_+Vector3.UP*.15,p+Vector3.UP*.15],[Vector2(a+80.,0),Vector2(b+80.,0),Vector2(b+80.,1.4),Vector2(a+80.,1.4)])
		if i%2==0 and i>1: hydra(p.lerp(p+back,.42)+Vector3.UP*.62,.46,.62,["ot_fl_blue","ot_fl_blue","ot_fl_violet","ot_fl_pink"][i/2%4],8)
		for j in 5: blade_p(["qt_fern","qt_grass0","qt_grass1","qt_fern","mw_weed1"][j],p.lerp(q_,dice.randf())+back*dice.randf_range(.06,.9)+Vector3.UP*dice.randf_range(.12,.4),dice.randf_range(.45,.95))
		# 집 쪽: 담 밑의 배수로와 풀
		var s := Vector3(a,lane_y(a,side_z(a,3))+.03,side_z(a,3))
		var t := Vector3(b,lane_y(b,side_z(b,3))+.03,side_z(b,3))
		kit.quad("pz_grate" if i%6<2 else "hu_conc",[s+Vector3(0,.006,-.34),t+Vector3(0,.006,-.34),t+Vector3.UP*.006,s+Vector3.UP*.006],[Vector2(a+80.,0),Vector2(b+80.,0),Vector2(b+80.,.32),Vector2(a+80.,.32)])
		for j in 2: blade_p(["qt_fern","mw_weed2"][j],s.lerp(t,dice.randf())+Vector3(0,-.02,.06),dice.randf_range(.3,.6))

func tick(now: float) -> void:
	if town.eye.position.distance_squared_to(O_W)>900.: return
	var beat := floorf(now*15.)/15.
	for k: Array in swim:
		var a: float = k[5]+beat*k[4]+.5*sin(beat*.31+k[5]*3.)
		if k[6]:      # 유리 수조: 좌우로 오간다
			var s := sin(a)
			k[0].position = k[1]+kit_right()*s*k[2]+Vector3.UP*.04*sin(beat*.9+k[5])
			k[0].basis = Basis(kit_right()*(-1. if cos(a)*k[4]>0. else 1.),Vector3.UP,kit_right().cross(Vector3.UP)*(-1. if cos(a)*k[4]>0. else 1.)).scaled_local(Vector3.ONE*.62)
			continue
		var o: Vector3 = k[1]+Vector3(cos(a)*k[2],.0005*fmod(k[5]*10.,7.),sin(a)*k[3])
		var h := Vector3(-sin(a)*k[2],0.,cos(a)*k[3]).normalized()*signf(k[4])
		h = h.rotated(Vector3.UP,.22*sin(beat*7.+k[5]*5.))
		k[0].position = o
		k[0].basis = Basis(-h,Vector3.UP.cross(-h),Vector3.UP).scaled_local(Vector3.ONE*.7)
	for k: Array in flags:
		k[0].rotation = Vector3(0.,-.35+.42*sin(beat*.8+k[1])+.12*sin(beat*3.1+k[1]),-.16-.16*sin(beat*.6+k[1]*.7)+.05*sin(beat*4.3))
	for k: Array in bells: k[0].rotation = Vector3(.10*sin(beat*1.7+k[1]),TURN_W-PI*.5,.14*sin(beat*1.2+k[1]))
func kit_right() -> Vector3: return Vector3(cos(TURN_W),0.,-sin(TURN_W))
