extends "res://pixel/QuietPrint.gd"
# 길이 꺾이는 서쪽 끝의 염색집(옛 B2356 자리, QuietLife.gd 가 부른다). 길보다 한 길 낮은 마당에 높은 대나무 장대를 세우고 쪽빛 천을 길게 넌다.
# 목욕탕 포렴도 여기서 물들였다. 마당 남쪽은 비워 바다가 그대로 보인다. 그림과 사람은 own/dye.py.
# 자리: 길에서 집을 볼 때 u 는 왼쪽(바다)에서 오른쪽(윗길), d 는 안쪽(서). 마당은 d<1.4, 집은 그 뒤다.
const D_ := Vector3(-119.35,0.,-66.58)
const TURN_D := 1.9316
const FL_D := 19.30
const FACE := 1.4      # 집 앞벽의 d
const WIDE_D := 6.3
const BACK_D := 13.4
const EAVE_D := 22.35
const PEAK_D := 24.30
const HALL := Rect2(.48,FL_D,3.92,2.50)      # 앞이 트인 작업장
const DEEP_D := 5.0
const GATE_D := Vector2(1.52,2.92)
# 윗길의 바다 쪽 끝(옛 난간의 점: x,높이,z)과 길 안쪽을 보는 방향
const EDGE := [[-112.2,19.88,-68.73,.44,-.90],[-113.19,19.96,-69.21,.55,-.84],[-113.77,20.05,-69.64,.66,-.75],[-114.35,20.15,-70.08,.76,-.65],[-114.72,20.23,-70.70,.86,-.51],[-115.09,20.32,-71.33,.92,-.39],[-115.28,20.56,-72.03,.90,-.44],[-115.47,20.81,-72.74,.76,-.65],[-116.05,21.20,-73.15,.58,-.81],[-116.62,21.58,-73.56,.38,-.92],[-117.34,21.80,-73.72,.22,-.98],[-118.05,22.02,-73.88,.12,-.99],[-119.51,22.45,-73.97,.03,-1.],[-120.98,22.79,-74.05,-.10,-.99],[-122.41,23.06,-73.75,-.28,-.96],[-123.75,23.26,-73.18,-.24,-.97],[-125.2,23.39,-73.05,-.16,-.99],[-126.64,23.49,-72.73,-.24,-.97],[-128.06,23.59,-72.36,-.24,-.97],[-129.48,23.73,-72.03,-.28,-.96],[-130.88,23.95,-71.58,-.40,-.92],[-132.18,24.22,-70.91,-.45,-.89],[-133.49,24.47,-70.25,-.44,-.90],[-134.81,24.73,-69.61,-.41,-.91],[-136.16,24.97,-69.06,-.38,-.93]]
const ROAD_W := 2.60
static var pit_: PackedVector2Array
var flags: Array = []      # 바람에 날리는 천: [마디, 왼쪽 위, 폭, 길이, 엇갈림, 세기]

static func out_(u: float,d: float) -> Vector2: return Vector2(D_.x+u*cos(TURN_D)-d*sin(TURN_D),D_.z-u*sin(TURN_D)-d*cos(TURN_D))
static func in_(x: float,z: float) -> Vector2:
	var a := x-D_.x
	var b := z-D_.z
	return Vector2(a*cos(TURN_D)-b*sin(TURN_D),-a*sin(TURN_D)-b*cos(TURN_D))
static func pit() -> PackedVector2Array:      # 옛 비탈을 걷어 낸 자리의 윤곽(세상 자리)
	if pit_.is_empty():
		for i in range(1,15): pit_.append(Vector2(EDGE[i][0]-EDGE[i][3]*.14,EDGE[i][2]-EDGE[i][4]*.14))
		for p: Array in [[7.62,FACE],[WIDE_D,FACE],[WIDE_D,FACE+DEEP_D],[0.,FACE+DEEP_D],[0.,-6.55]]: pit_.append(out_(p[0],p[1]))
	return pit_
static func covers(x: float,z: float) -> bool:      # 염색집 마당과 집 자리의 옛 덤불은 심지 않는다
	var p := in_(x,z)
	return p.x>-.3 and p.x<WIDE_D+.4 and p.y>-6.7 and p.y<BACK_D+.3 or Geometry2D.is_point_in_polygon(Vector2(x,z),pit())
static func holes() -> Array: return pieces(pit())
static func pieces(area: PackedVector2Array) -> Array:      # Midway1.carve 가 땅을 도려낼 볼록한 조각들
	var out := []
	for ring: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(area):
		var c := Vector2.ZERO
		var box := Rect2(ring[0],Vector2.ZERO)
		for p in ring:
			c += p/ring.size()
			box = box.expand(p)
		var sides := []
		for i in ring.size():
			var a := ring[i]
			var b := ring[(i+1)%ring.size()]
			var n := Vector2(b.y-a.y,a.x-b.x).normalized()
			if n.dot(c-a)>0.: n = -n
			if a.distance_to(b)>.001: sides.append(Plane(Vector3(n.x,0.,n.y),n.dot(a)))
		out.append([box.position.x,box.end.x,box.position.y,box.end.y,sides])
	return out
static func step_(d: float) -> float: return 20.20-.18*clampf(ceilf((d+5.35)/.30),0.,5.)      # 길에서 마당으로 내려서는 돌계단
static func walk_y(u: float,d: float,x: float) -> float:
	if u>GATE_D.x+.05 and u<GATE_D.y-.05 and d>-6.1 and d<-3.85: return step_(d)
	if d>FACE-.12 and d<FACE+.16: return FL_D if u>HALL.position.x+.1 and u<HALL.end.x-.1 else -INF
	if d>=FACE+.16: return FL_D if u>.25 and u<WIDE_D-.2 and d<FACE+DEEP_D-.3 else -INF
	return FL_D if u>.30 and Geometry2D.is_point_in_polygon(out_(u+.28*float(u>3.),d-.28),pit()) else -INF

func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 2356
	start(life.village,D_,TURN_D)
	bend()
	plot()
	house_d()
	hall_d()
	poles_d()
	water_d()
	boards_d()

func at_house() -> void: kit.stand(kit_at(0.,FACE),TURN_D)
func at_plot() -> void: kit.stand(D_,TURN_D)
func kit_at(u: float,d: float) -> Vector3:
	var p := out_(u,d)
	return Vector3(p.x,0.,p.y)

# --- 꺾인 길: 아랫길과 같은 바닥을 윗갈림길까지 잇는다 ------------------------------------
func bend() -> void:
	var v := 0.
	for i in EDGE.size()-1:
		var a: Array = EDGE[i]
		var b: Array = EDGE[i+1]
		var pa := Vector3(a[0],a[1],a[2])
		var pb := Vector3(b[0],b[1],b[2])
		var na := Vector3(a[3],0.,a[4])
		var nb := Vector3(b[3],0.,b[4])
		var w := v+Vector2(pa.x-pb.x,pa.z-pb.z).length()
		for k in 2:
			var s := ROAD_W*.5*k
			var e := s+ROAD_W*.5
			kit.quad("mw_road",[pb+nb*s+Vector3.UP*.028,pb+nb*e+Vector3.UP*.028,pa+na*e+Vector3.UP*.028,pa+na*s+Vector3.UP*.028],[Vector2(w,s),Vector2(w,e),Vector2(v,e),Vector2(v,s)])
		# 바다 쪽의 낮은 턱
		if i!=3 and i!=4:
			kit.quad("mw_cope",[pb-nb*.20+Vector3.UP*.15,pb+Vector3.UP*.15,pa+Vector3.UP*.15,pa-na*.20+Vector3.UP*.15],[Vector2(w,.1),Vector2(w,.3),Vector2(v,.3),Vector2(v,.1)])
			kit.quad("mw_cope",[pb+Vector3.UP*.15,pa+Vector3.UP*.15,pa,pb],[Vector2(w,.02),Vector2(v,.02),Vector2(v,.17),Vector2(w,.17)])
		v = w
	# 새로 잇는 난간: 작업실 문 옆에서 꺾이는 데까지, 그리고 마당으로 내려서는 어귀의 양쪽
	var tops := func(list: Array) -> void:
		for i in list.size():
			var p: Vector3 = list[i]
			kit.beam("vg_pipe",p+Vector3.DOWN*.2,p+Vector3.UP*.92,.06,.06)
			if i+1<list.size():
				for y: float in [.46,.88]: kit.beam("vg_pipe",p+Vector3.UP*y,list[i+1]+Vector3.UP*y,.045,.045)
	tops.call([Vector3(-111.5,19.82,midway.sea(-111.5)-.06),Vector3(-112.3,19.89,-68.79),Vector3(-113.19,19.96,-69.21)])
	tops.call([Vector3(-113.19,19.96,-69.21),Vector3(-114.30,20.14,-70.04)])
	tops.call([Vector3(-115.13,20.36,-71.42),Vector3(-115.47,20.81,-72.74)])
	# 산 쪽 벽 밑의 풀
	for i in range(8,EDGE.size()-1):
		if dice.randf()<.35: continue
		var a: Array = EDGE[i]
		var o := Vector3(a[0]+a[3]*(ROAD_W-.05),a[1]+.01,a[2]+a[4]*(ROAD_W-.05))
		town.loose(["qt_fern","qt_grass0","qt_grass0"][dice.randi()%3],o).scale = Vector3.ONE*dice.randf_range(.5,.85)

# --- 마당 -----------------------------------------------------------------
func plot() -> void:
	at_plot()
	var ring := pit()
	var tri := Geometry2D.triangulate_polygon(ring)
	for i in range(0,tri.size(),3):
		var v := []
		var t := []
		for k in 3:
			v.append(Vector3(ring[tri[i+k]].x,FL_D,ring[tri[i+k]].y))
			t.append(ring[tri[i+k]]-Vector2(-124.,-76.))
		kit._tri("dy_earth",v,t,Vector3.UP)
	# 길을 받치는 돌담(마당 쪽 얼굴)
	var run := 0.
	for i in 13:
		var a := Vector3(ring[i].x,EDGE[i+1][1],ring[i].y)
		var b := Vector3(ring[i+1].x,EDGE[i+2][1],ring[i+1].y)
		var w := run+Vector2(a.x-b.x,a.z-b.z).length()
		var n := (b-a).cross(Vector3.UP).normalized()
		if n.dot(kit_at(3.,-2.)-a)<0.: n = -n
		var fa := Vector3(a.x,FL_D-.1,a.z)
		var fb := Vector3(b.x,FL_D-.1,b.z)
		for q: Array in [[[a+Vector3.UP*.13,b+Vector3.UP*.13,fb],[Vector2(run,-a.y),Vector2(w,-b.y),Vector2(w,-fb.y)]],[[a+Vector3.UP*.13,fb,fa],[Vector2(run,-a.y),Vector2(w,-fb.y),Vector2(run,-fa.y)]]]: kit._tri("kh_stone",q[0],q[1],n)
		run = w
	# 집 옆의 막음 담과, 바다 쪽 축대
	kit.punched("kh_stone",WIDE_D,8.1,FL_D-.1,23.25,FACE,[],23.3)
	kit.flank("kh_stone",0.,15.6,FL_D-.02,-6.7,BACK_D,-1.)
	kit.box("mw_cope",-.06,.22,FL_D-.03,FL_D+.10,-6.55,FACE)
	# 낮은 대울. 앉으면 바다가 보이는 높이
	for i in 7: kit.beam("dy_pole",kit.p(.08,FL_D,-6.3+i*1.24),kit.p(.08,FL_D+.52,-6.3+i*1.24),.05,.05)
	for y: float in [.24,.46]: kit.beam("dy_pole",kit.p(.08,FL_D+y,-6.4),kit.p(.08,FL_D+y,1.25),.036,.036)
	# 어귀의 돌계단
	kit.box("mw_cope",GATE_D.x,GATE_D.y,FL_D-.1,20.20,-6.02,-5.35)
	for i in 5: kit.box("mw_cope",GATE_D.x,GATE_D.y,FL_D-.1,20.20-.18*(i+1),-5.35+i*.30,-5.03+i*.30)
	for u: float in [GATE_D.x-.14,GATE_D.y]: kit.box("kh_stone",u,u+.14,FL_D-.1,20.34,-5.95,-5.30)
	# 어귀의 나무 간판
	for u: float in [3.10,4.10]: kit.beam("dy_wood",kit.p(u,FL_D,-5.02),kit.p(u,21.62,-5.02),.08,.08)
	kit.box("dy_wood",2.98,4.22,21.58,21.65,-5.12,-4.92)
	kit.box("dy_wood",3.02,4.18,21.10,21.50,-5.04,-5.00)
	board("dy_sign",Rect2(3.06,21.14,1.08,.36),-5.055)

# --- 집 -------------------------------------------------------------------
func house_d() -> void:
	at_house()
	var long := BACK_D-FACE
	kit.punched("dy_wall",0.,WIDE_D,FL_D-.1,EAVE_D,.0,[HALL],EAVE_D)
	kit.punched("dy_wood",HALL.end.x+.12,WIDE_D,FL_D-.1,FL_D+.92,-.012,[],EAVE_D)
	for u: float in [.0,HALL.position.x-.16,HALL.end.x,WIDE_D-.14]: kit.box("dy_wood",u,u+.16,FL_D-.1,EAVE_D,-.05,.10)
	kit.box("dy_wood",-.04,WIDE_D+.04,HALL.end.y,HALL.end.y+.24,-.07,.12)
	for k: Array in [[HALL.position.x,1.],[HALL.end.x,-1.]]: kit.flank("dy_wood",k[0],FL_D,HALL.end.y,0.,.16,k[1])
	var high := Rect2(2.55,22.75,1.2,.62)      # 박공의 살창
	kit.box("dy_wood",2.35,3.95,22.58,22.68,-.09,.0)
	board("of_drape1",high,-.012)
	kit.casing("dy_wood",high,-.02,Vector2i(7,1),.06,.05,.026)
	brow("mw_tile",-.25,WIDE_D+.25,22.42,1.05,.30)
	# 옆벽: 바다 쪽은 창이 셋, 윗길 쪽은 조용한 벽
	go(kit_at(0.,BACK_D),Vector3(out_(0.,0.).x-out_(0.,1.).x,0.,out_(0.,0.).y-out_(0.,1.).y).normalized())
	var sea_ := [Rect2(1.3,19.95,1.7,1.35),Rect2(4.3,19.95,1.7,1.35),Rect2(8.0,20.05,2.2,1.25)]
	kit.punched("dy_wall2",0.,long,FL_D,EAVE_D,.0,sea_,EAVE_D)
	kit.punched("dy_wood",0.,long,15.6,FL_D+.02,-.01,[],FL_D)
	for h: Rect2 in sea_:
		board("wb_cur",h,.06)
		kit.casing("dy_wood",h,.02,Vector2i(3,2),.07,.10,.030)
	for u: float in [0.,3.6,7.2,long-.14]: kit.box("dy_wood",u,u+.14,FL_D,EAVE_D,-.03,.0)
	gable("mw_tile",0.,long,WIDE_D,EAVE_D,PEAK_D,.50,"dy_wall",.60,"dy_wood")
	kit.flank("dy_wood",0.,15.6,FL_D,0.,WIDE_D,-1.)
	kit.flank("dy_wall",0.,FL_D,EAVE_D,0.,WIDE_D,-1.)
	go(kit_at(WIDE_D,FACE),Vector3(out_(0.,1.).x-out_(0.,0.).x,0.,out_(0.,1.).y-out_(0.,0.).y).normalized())
	kit.punched("dy_wall",0.,long,FL_D-.1,EAVE_D,.0,[],EAVE_D)
	at_plot()

func vat(u: float,d: float,lid := false) -> void:      # 땅에 묻은 항아리. 주둥이만 나온다
	kit.turn("dy_jar",kit.p(u,FL_D,d),[[.10,.36],[.17,.38],[.18,.43],[.10,.47],[.0,.50]],18)
	if lid:
		town.face("dy_lid",kit.p(u-.44,FL_D+.205,d+.44),kit.right,-kit.deep,Vector2(.88,.88),Vector2.ZERO,null,Vector2i.ONE,true)
		kit.turn("wb_pine",kit.p(u,FL_D+.17,d),[[.03,.42],[.0,.42]],18)
	else: town.face("dy_vat",kit.p(u-.39,FL_D+.12,d+.39),kit.right,-kit.deep,Vector2(.78,.78),Vector2.ZERO,null,Vector2i.ONE,true)

func hall_d() -> void:
	at_house()
	const TOP_D := 22.20
	kit.flat("dy_clay",.1,WIDE_D-.1,.02,DEEP_D,FL_D+.006)
	kit.punched("dy_wall2",.1,WIDE_D-.1,FL_D,TOP_D,DEEP_D-.02,[],TOP_D)
	kit.punched("dy_wall2",.1,WIDE_D-.1,FL_D,TOP_D,.12,[HALL],TOP_D)
	kit.flank("dy_wall2",.1,FL_D,TOP_D,.12,DEEP_D,1.)
	kit.flank("dy_wall2",WIDE_D-.1,FL_D,TOP_D,.12,DEEP_D,-1.)
	kit.flat("dy_wood",.1,WIDE_D-.1,.12,DEEP_D,TOP_D,true)
	for d: float in [1.3,2.7,4.1]: kit.box("dy_wood",.1,WIDE_D-.1,TOP_D-.20,TOP_D-.02,d-.07,d+.07)
	# 항아리 여섯. 앞줄 가운데에서 천을 건져 올린다
	for k: Array in [[1.10,1.25,true],[2.42,1.25,false],[3.74,1.25,false],[1.10,3.15,false],[2.42,3.15,true],[3.74,3.15,true]]: vat(k[0],k[1],k[2])
	life.later.append(["dy_dyer_lift",kit.p(2.42,FL_D,1.78),TURN_D])
	for k: Array in [[2.0,.55],[3.3,.62],[3.0,2.2]]: town.face("dy_drip",kit.p(k[0]-.5,FL_D+.012,k[1]+.4),kit.right,-kit.deep,Vector2(1.06,.81),Vector2.ZERO,null,Vector2i.ONE,true)
	for u: float in [1.75,3.1]: stick("dy_pole",kit.p(u,FL_D+.02,2.42+.05*u),kit.p(u-.1,FL_D+1.75,2.62),.030)
	# 안벽 선반: 다 물들여 감아 둔 천
	for j in 3: kit.box("dy_wood",.35,4.6,20.15+j*.52,20.19+j*.52,4.52,DEEP_D-.02)
	for u: float in [.38,2.46,4.54]: kit.box("dy_wood",u,u+.06,FL_D,21.55,4.55,DEEP_D-.02)
	for j in 3:
		var u := .56
		while u<4.4:
			if absf(u-2.49)>.12 and dice.randf()<.9:
				var r := dice.randf_range(.062,.082)
				roll_(["wp_blue","dy_cloth0","wp_blue","dy_water","dy_cloth0","wp_blue","sl_ivory"][dice.randi()%7],kit.p(u,20.19+j*.52+r,4.56),kit.p(u,20.19+j*.52+r,4.92),r,9)
			u += .185
	# 오른쪽: 맡은 일을 적는 낮은 마루와 돌돌 만 새 천
	kit.box("wb_pine",4.75,WIDE_D-.1,FL_D,FL_D+.40,1.7,DEEP_D-.05)
	kit.box("dy_wood",5.0,5.9,FL_D+.40,FL_D+.70,2.5,3.0)
	kit.box("sl_ivory",5.2,5.5,FL_D+.70,FL_D+.72,2.6,2.86)
	kit.turn("dy_wood",kit.p(5.72,FL_D+.70,2.72),[[.06,.03],[.06,.05],[.0,.05]],8)
	for k: Array in [[2.42,20.98,.95,1.5],[1.4,21.1,3.5,.9],[5.2,21.0,2.8,.8]]: pendant(k[0],k[1],k[2],TOP_D,"ffd09a",k[3],4.2)
	at_plot()

# --- 장대와 천 ---------------------------------------------------------------
func flag(k: int,o: Vector3,long: float,late: float,much := 1.) -> void:
	var node := MeshInstance3D.new()      # 모양은 tick 이 만든다. 아직 비어 있어 걸음을 막지 않는다
	town.stage.add_child(node)
	node.material_override = life.village.airy(town.skin("dy_cloth%d"%k))
	node.set_meta("airy",true)
	node.custom_aabb = AABB(o-Vector3(3.,long+.5,3.),Vector3(6.,long+1.5,6.))
	flags.append([node,o,town.extent("dy_cloth%d"%k).x,long,late,much])

func poles_d() -> void:
	at_plot()
	# 큰 장대: 집 앞에 셋을 세우고 가로대 둘. 지붕보다 높다
	const B := .25
	for u: float in [.35,3.50,6.72]:
		kit.beam("dy_pole",kit.p(u,FL_D-.1,B),kit.p(u+.03,28.05,B),.11,.11)
		kit.beam("dy_pole",kit.p(u+.02,24.6,B),kit.p(u,22.4,FACE+.1),.06,.06)
	kit.beam("dy_pole",kit.p(-.15,27.70,B-.07),kit.p(7.15,27.75,B-.07),.085,.085)
	for u: float in [.35,3.50,6.72]: kit.box("cf_beam",u-.08,u+.10,27.62,27.80,B-.13,B+.08)
	for i in 7: flag([0,1,3,2,1,4,0][i],kit.p(.52+i*.90,27.70,B-.10),[4.6,4.2,4.8,4.0,4.6,4.3,4.9][i]*.98,i*.75)
	# 앞 장대: 어귀에서 가까운 넷. 끝이 머리 위를 스친다
	const A := -2.55
	for u: float in [3.45,6.62]:
		kit.beam("dy_pole",kit.p(u,FL_D-.1,A),kit.p(u-.02,26.35,A),.10,.10)
		for s: float in [-.55,.55]: kit.beam("dy_pole",kit.p(u,21.9,A),kit.p(u,FL_D-.05,A+s),.05,.05)
	kit.beam("dy_pole",kit.p(3.05,26.02,A-.07),kit.p(7.0,26.06,A-.07),.08,.08)
	for u: float in [3.45,6.62]: kit.box("cf_beam",u-.08,u+.08,25.94,26.12,A-.13,A+.07)
	for i in 3: flag([4,2,3][i],kit.p(3.68+i*.95,26.03,A-.10),[5.15,4.9,5.25][i],2.+i*.9,1.1)
	# 목욕탕의 여벌 포렴: 바다를 등지고 낮은 장대에서 마르는 중
	for d: float in [-3.2,-1.35]: kit.beam("dy_pole",kit.p(.85,FL_D-.05,d),kit.p(.85,21.5,d),.06,.06)
	kit.beam("dy_pole",kit.p(.85,21.38,-3.45),kit.p(.85,21.40,-1.10),.05,.05)
	var s: Vector2 = town.extent("ba_noren")
	var node := Node3D.new()
	town.stage.add_child(node)
	node.position = kit.p(.85,21.36,-2.28)
	node.rotation.y = TURN_D+PI*.5
	for k in 2:
		var part: MeshInstance3D = town.loose("ba_noren",Vector3.ZERO,false)
		part.reparent(node,false)
		part.position = Vector3(0,-s.y,-.004+.008*k)
		part.rotation.y = PI*(1-k)
	life.bath.hung.append([node,.05,1.3])
	town.lamp(kit.p(2.4,21.9,.3),"ffc890",.7,3.2)

func tick(now: float) -> void:
	for f: Array in flags:
		var node: MeshInstance3D = f[0]
		var far: float = node.custom_aabb.get_center().distance_to(town.eye.position)
		if far>70. and node.mesh: continue
		const N := 14
		const M := 3
		var long: float = f[3]
		var gust := .62+.38*sin(now*.43+f[4]*.35)*sin(now*.19+1.)
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var g := PackedFloat32Array()
		var t := PackedVector2Array()
		var ix := PackedInt32Array()
		var at := func(a: float,b: float) -> Vector3:      # a 폭, b 아래로. 바닷바람이 길 쪽으로 밀고 물결이 내려간다
			var push: float = b*b*(.20*gust)*f[5]*long*.55
			var wave: float = sin(now*2.1-b*5.2+f[4]+a*.9)*.13*b*(.5+gust)+sin(now*3.7-b*9.+f[4]*2.)*.035*b
			return f[1]+kit_right*(a*f[2]+b*b*.10*gust*long*.5+.03*b*sin(now*1.3+f[4]))+Vector3.DOWN*(b*long-.10*b*b*gust*long*.4)-kit_deep*(push+wave)
		for side_ in 2:
			var o := v.size()
			for j in N+1:
				for i in M:
					var a := float(i)/(M-1)
					var b := float(j)/N
					var p: Vector3 = at.call(a,b)
					var x: Vector3 = (at.call(a+.05,b)-p).normalized()
					var y: Vector3 = (at.call(a,b+.02)-p).normalized()
					var face := y.cross(x).normalized()*(1. if side_==0 else -1.)
					v.append(p+face*.003)
					n.append(face)
					g.append_array([x.x,x.y,x.z,1.])
					t.append(Vector2(a,b*long/town.extent("dy_cloth0").y))
			for j in N:
				for i in M-1:
					var q := o+j*M+i
					ix.append_array([q,q+1,q+M+1,q,q+M+1,q+M] if side_==0 else [q,q+M+1,q+1,q,q+M,q+M+1])
		var mesh: ArrayMesh = node.mesh if node.mesh else ArrayMesh.new()
		mesh.clear_surfaces()
		var list := []
		list.resize(Mesh.ARRAY_MAX)
		list[Mesh.ARRAY_VERTEX] = v
		list[Mesh.ARRAY_NORMAL] = n
		list[Mesh.ARRAY_TANGENT] = g
		list[Mesh.ARRAY_TEX_UV] = t
		list[Mesh.ARRAY_INDEX] = ix
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,list)
		node.mesh = mesh
var kit_right := Vector3(cos(TURN_D),0.,-sin(TURN_D))
var kit_deep := Vector3(-sin(TURN_D),0.,-cos(TURN_D))

# --- 헹구는 물길, 풀 먹인 널 --------------------------------------------------------
func water_d() -> void:
	at_plot()
	const C0 := -3.62
	# 돌담에서 나온 대통이 물확에 떨어지고, 넘친 물이 마당을 건너 바다 쪽으로 빠진다
	kit.beam("dy_pole",kit.p(6.45,20.42,-3.35),kit.p(5.72,20.30,-3.35),.085,.085)
	stick("sl_ivory",kit.p(5.72,20.29,-3.35),kit.p(5.66,FL_D+.40,-3.35),.030)
	for k: Array in [[3.9,6.0,C0-.12,C0],[3.9,6.0,C0+.55,C0+.67],[3.78,3.9,C0-.12,C0+.67],[6.0,6.12,C0-.12,C0+.67]]: kit.box("kh_stone",k[0],k[1],FL_D,FL_D+.46,k[2],k[3])
	kit.flat("dy_water",3.9,6.0,C0,C0+.55,FL_D+.36)
	for u: float in [4.25,4.95]: town.face("dy_cloth%d"%(3 if u<4.5 else 1),kit.p(u,FL_D+.372,C0+.50),kit.right,-kit.deep,Vector2(.55,.44),Vector2.ZERO,null,Vector2i.ONE,true)
	for k: Array in [[C0+.02,C0+.12],[C0+.45,C0+.55]]: kit.box("mw_cope",.22,3.78,FL_D,FL_D+.075,k[0],k[1])
	kit.flat("dy_water",.0,3.78,C0+.12,C0+.45,FL_D+.03)
	kit.box("dy_water",-.03,.0,17.4,FL_D+.03,C0+.16,C0+.41)
	for u: float in [1.62,2.28]: kit.box("mw_cope",u,u+.60,FL_D+.075,FL_D+.13,C0-.06,C0+.62)      # 건너는 돌판
	town.face("wp_wet",kit.p(3.6,FL_D+.006,C0+1.45),kit.right,-kit.deep,Vector2(2.4,1.0),Vector2.ZERO,null,Vector2i.ONE,true)
	# 헹군 천을 담는 소쿠리와 나무 함지
	for k: Array in [[3.35,-2.0,1.],[5.2,-2.35,.9]]:
		kit.turn("wb_pine",kit.p(k[0],FL_D,k[1]),[[.22*k[2],.33*k[2]],[.24*k[2],.36*k[2]],[.0,.28*k[2]]],14)
		town.face("dy_basket",kit.p(k[0]-.33*k[2],FL_D+.21*k[2],k[1]+.33*k[2]),kit.right,-kit.deep,Vector2(.66,.66)*k[2],Vector2.ZERO,null,Vector2i.ONE,true)
	# 바다를 보며 쉬는 돌
	kit.box("ot_granite",.45,.85,FL_D,FL_D+.38,-.75,.55)

func boards_d() -> void:
	# 윗길 돌담에 기대어 말리는 널 다섯, 집 앞벽에 둘
	at_plot()
	for i in 5:
		var d := -1.95+i*.44
		var a: Vector3 = kit.p(6.86+.06*i,FL_D,d)
		var up: Vector3 = (Vector3.UP*2.25+kit.right*.42).normalized()
		var x: Vector3 = kit.deep
		var s: Vector2 = town.extent("dy_board0")
		var q := [a+up*s.y,a+up*s.y+x*s.x,a+x*s.x,a]
		kit.quad("dy_board%d"%(i%3),q,[Vector2(0,0),Vector2(s.x,0),s,Vector2(0,s.y)])
		kit.beam("wb_pine",a+x*s.x*.5+kit.right*.03,a+x*s.x*.5+up*s.y+kit.right*.03,s.x,.035)
	at_house()
	for i in 2:
		var u := 4.72+i*.62
		var s: Vector2 = town.extent("dy_board0")
		var q := [kit.p(u,FL_D+s.y*.985,-.10),kit.p(u+s.x,FL_D+s.y*.985,-.10),kit.p(u+s.x,FL_D,-.42),kit.p(u,FL_D,-.42)]
		kit.quad("dy_board%d"%(2-i),q,[Vector2(0,0),Vector2(s.x,0),s,Vector2(0,s.y)])
		kit.beam("wb_pine",kit.p(u+s.x*.5,FL_D,-.395),kit.p(u+s.x*.5,FL_D+s.y*.985,-.075),s.x,.035)
	at_plot()
	for k: Array in [[.62,1.05],[1.25,1.10]]:
		kit.turn("ot_pot_clay",kit.p(k[0]-.2,FL_D,k[1]),[[.24,.0],[.24,.17],[.0,.13]],10)
		town.loose("qt_fern",kit.p(k[0]-.2,FL_D+.2,k[1])).scale = Vector3.ONE*.7
