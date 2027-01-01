extends "res://pixel/QuietGate.gd"
# 비탈 사람들의 주차장(QuietLife.gd 가 부른다). 흰 이층집의 높은 축대 밑, 찻길의 끝.
# 사진에 있는 것: 축대 밑의 흰 줄과 쑥빛 상자 경차, 마당과 만나는 쇠 물받이. 위로는 차가 못 가니 여기서 손수레로 옮겨 싣는다.
# 칸은 서쪽부터 두부 가게 트럭, 짐 내리는 칸(장 보고 온 어머니의 경차), 손님 칸(비어 있다), 의원의 작은 차. 동쪽 끝이 손수레를 두는 함석 지붕.
const AT := Vector2(-35.3,-42.98)      # 담의 서쪽 끝
const E_ := Vector2(.9465,-.3226)      # 담을 따라 동쪽
const N_ := Vector2(.3226,.9465)       # 담에서 길 쪽
const WAY := .3285
const STALL := 2.55
const FIRST := .75
const LONG := 4.1
# 차: [이름, 담을 따라, 담에서 차 가운데까지, 앞이 담을 보나, 비뚤게 댄 각, 길이 절반, 폭 절반]
const CARS := [["truck",2.05,2.35,true,.015,1.68,.74],["van",4.62,2.42,true,-.02,1.70,.74],["hatch",9.70,2.22,false,.02,1.66,.76]]
const SHED := [11.55,14.35,1.45]       # 서쪽, 동쪽, 깊이
static func spot(s: float,d: float) -> Vector2: return AT+E_*s+N_*d
func build(life_in: RefCounted) -> void:
	life = life_in
	dice.seed = 1919
	start(life.village,Vector3.ZERO,0.)
	for x in range(-43,-16):
		for z in range(-50,-33):
			var y: float = life.village.height(Vector3(x,1.6,z))
			if is_finite(y) and y<7.: high[Vector2i(x,z)] = y
	fill_()
	var node := Node3D.new()
	node.name = "park"
	var was: Array = [town.stage,town.bins]
	was[0].add_child(node)
	town.stage = node
	town.bins = {}
	ground_p()
	for c: Array in CARS: park_(c)
	lift_gate()
	shed_()
	cart_(up(6.55,4.35),WAY+PI,1)
	life.later.append(["pk_mother_pack",up(6.55,3.50),WAY])
	life.later.append(["pk_tofu_unload",up(2.05,4.66),WAY+PI])
	wall_side()
	posts_()
	town.pack()
	# 해가 땅을 스치듯 눕는 비탈이라, 땅이 저에게 그림자를 드리우면 온 바닥에 줄이 진다
	for k: Node in node.get_children()+was[0].get_children():
		if k.name in ["mw_road","pz_ivory","pz_grate","land_434","land_435"]: (k as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	town.stage = was[0]
	town.bins = was[1]
	for title: String in leaf_p: life.quiet.scatter(title,leaf_p[title],false)

func fill_() -> void:
	for turn in 8:
		var more := {}
		for x in range(-43,-16):
			for z in range(-50,-33):
				if Vector2i(x,z) in high: continue
				var sum := 0.
				var n := 0
				for d: Vector2i in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
					if Vector2i(x,z)+d in high:
						sum += high[Vector2i(x,z)+d]
						n += 1
				if n: more[Vector2i(x,z)] = sum/n
		high.merge(more)
func up(s: float,d: float,y := .04) -> Vector3:
	var q := spot(s,d)
	return on(q.x,q.y,y)
# 바닥에 붙는 띠. 0.5 m 마다 끊어 땅을 따른다
func band(title: String,a: Vector2,b: Vector2,wide: float,lift: float) -> void:
	var n := maxi(1,ceili(a.distance_to(b)/.5))
	var side := (b-a).normalized().orthogonal()*wide*.5
	for j in n:
		var p := a.lerp(b,float(j)/n)
		var q := a.lerp(b,float(j+1)/n)
		var w := [q+side,q-side,p-side,p+side].map(func(o: Vector2) -> Vector3: return on(o.x,o.y,lift))
		if (w[1]-w[0]).cross(w[2]-w[0]).y>0.: w = [w[1],w[0],w[3],w[2]]
		kit.quad(title,w,[Vector2(0,j*.5),Vector2(wide,j*.5),Vector2(wide,j*.5+.5),Vector2(0,j*.5+.5)])

func ground_p() -> void:
	var ring := PackedVector2Array([spot(-1.6,.02),spot(14.5,.02)])
	for k: Array in [[-21.0,-47.25],[-20.6,-44.2],[-18.4,-42.2],[-20.1,-40.5],[-24.,-39.2],[-28.,-38.2],[-32.,-37.1],[-36.,-36.1],[-38.6,-35.6]]: ring.append(Vector2(k[0],k[1]))
	lay_c("mw_road",ring,func(x: float,z: float) -> float: return lie(x,z)+.028)
	for title: String in ["land_434","land_435"]: clear_(town.stage.get_node_or_null("../../"+title),ring)
	# 흰 줄과 칸 안의 바퀴 막이
	for i in 5: band("pz_ivory",spot(FIRST+i*STALL,.35),spot(FIRST+i*STALL,LONG),.10,.040)
	for i in 4:
		for s: float in [-.56,.56]:
			var o := up(FIRST+(i+.5)*STALL+s,.62,0.)
			kit.stand(o,WAY)
			kit.box("hu_conc",-.30,.30,.0,.13,-.07,.07)
			kit.box("pz_ivory",-.30,.30,.131,.136,-.05,.05)
	# 담 밑의 물길과 마당 어귀의 쇠 물받이
	band("pz_grate",spot(-1.4,.20),spot(SHED[0]-.1,.20),.24,.044)
	band("pz_grate",Vector2(-20.85,-47.0),Vector2(-20.45,-44.25),.34,.060)
	band("pz_grate",Vector2(-20.45,-44.25),Vector2(-18.55,-42.5),.34,.060)

# 새로 깐 바닥 밑의 옛 땅은 군데군데 솟아 있어 걷어 낸다
func clear_(old: MeshInstance3D,ring: PackedVector2Array) -> void:
	if not old: return
	var a := old.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
	var left := PackedInt32Array()
	for i in range(0,order.size(),3):
		var inside := true
		for k in 3:
			var p: Vector3 = old.transform*v[order[i+k]]
			inside = inside and Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),ring) and absf(p.y-lie(p.x,p.z))<.5
		if not inside: left.append_array(order.slice(i,i+3))
	a[Mesh.ARRAY_INDEX] = left
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	old.mesh = mesh

# --- 차 -------------------------------------------------------------------
# 높이마다 [높이, 앞 끝, 뒤 끝, 폭의 절반, 모서리]
const VAN := [[.24,1.62,1.64,.68,.10],[.32,1.69,1.69,.72,.13],[.62,1.70,1.70,.74,.15],[.93,1.66,1.70,.74,.15],[1.04,1.57,1.69,.725,.15],[1.40,1.28,1.665,.69,.14],[1.63,1.11,1.64,.655,.14],[1.76,1.01,1.60,.62,.14],[1.85,.82,1.48,.54,.14],[1.885,.55,1.2,.36,.12]]
const LITTLE := [[.22,1.58,1.58,.68,.14],[.30,1.64,1.64,.74,.18],[.56,1.65,1.65,.76,.20],[.78,1.60,1.64,.755,.22],[.86,1.48,1.63,.735,.22],[.935,.84,1.60,.715,.16],[1.16,.58,1.42,.66,.16],[1.36,.33,1.17,.58,.16],[1.43,.16,1.0,.50,.16],[1.46,-.05,.75,.34,.14]]
const CAB := [[.24,1.60,.38,.68,.08],[.34,1.66,.38,.72,.10],[.62,1.66,.38,.735,.12],[.96,1.62,.38,.735,.12],[1.04,1.56,.38,.72,.12],[1.56,1.20,.40,.66,.11],[1.68,1.08,.43,.61,.11],[1.74,.90,.55,.50,.10],[1.76,.80,.62,.36,.08]]      # 뒤 끝은 음수로 읽는다
var car_at: Transform3D
func cp(x: float,y: float,z: float) -> Vector3: return car_at*Vector3(x,y,z)
func park_(c: Array) -> void:
	park_at(c)
	match c[0]:
		"van":
			hull_(VAN,1.,["pk_van_side","pk_van_front","pk_van_back","pk_green"],1.885,109./64.,25./32.)
			wheels([-1.12,1.12],.665,.27)
			mirrors("pk_green",-1.16,1.10,.80)
		"hatch":
			hull_(LITTLE,1.,["pk_hatch_side","pk_hatch_front","pk_hatch_back","pk_pale"],1.46,106./64.,24./32.)
			wheels([-1.02,1.06],.685,.262)
			mirrors("pk_pale",-.62,.98,.80)
		"truck":
			hull_(CAB,-1.,["pk_truck_side","pk_truck_front","pk_truck_rear","pk_white"],1.76,1.66,23.5/32.)
			wheels([-1.10,1.10],.665,.262)
			mirrors("pk_white",-1.22,1.16,.82)
			bed()
# 둥근 몸: 옆과 앞뒤는 그림을 반듯이 비추고, 위를 보는 면은 지붕 그림
func hull_(rings: Array,tail: float,skins: Array,top: float,front: float,half: float) -> void:
	const ARC := 6
	var pts := []
	for g: Array in rings:
		var row := []
		for k in 4*ARC:
			var q := k/ARC
			var a := PI*.5*(q+float(k%ARC)/(ARC-1))
			var mx: float = (g[3]-g[4])*(1. if q in [0,3] else -1.)
			var mz: float = g[2]*tail-g[4] if q in [0,1] else -(g[1]-g[4])
			row.append(Vector3(mx+cos(a)*g[4],g[0],mz+sin(a)*g[4]))
		pts.append(row)
	var tilt := func(i: int,k: int) -> Vector3:      # 꼭짓점의 결. 이웃 높이까지 보고 부드럽게
		var q := k/ARC
		var a := PI*.5*(q+float(k%ARC)/(ARC-1))
		var out := Vector3(cos(a),0.,sin(a))
		var lo: Vector3 = pts[maxi(i-1,0)][k]
		var hi: Vector3 = pts[mini(i+1,pts.size()-1)][k]
		var along := (hi-lo).normalized()
		return (out-along*out.dot(along)).normalized() if absf(out.dot(along))<.995 else Vector3.UP
	for i in pts.size()-1:
		for k in 4*ARC:
			var l := (k+1)%(4*ARC)
			var v := [pts[i+1][k],pts[i+1][l],pts[i][l],pts[i][k]]
			var n := [tilt.call(i+1,k),tilt.call(i+1,l),tilt.call(i,l),tilt.call(i,k)]
			var m: Vector3 = ((v[1]-v[3]) as Vector3).cross(v[0]-v[2]).normalized()
			if m.dot(n[0]+n[1]+n[2]+n[3])<0.: m = -m
			var flat := Vector3(n[2].x+n[3].x,0.,n[2].z+n[3].z)
			var kind := 3 if m.y>.84 else 0 if absf(flat.x)>absf(flat.z) else 1 if flat.z<0. else 2
			var uv := v.map(func(p: Vector3) -> Vector2:
				if kind==3: return Vector2(p.x+1.,p.z+2.)
				if kind==0: return Vector2(p.z+front,top-p.y)
				return Vector2(half-p.x if kind==1 else half+p.x,top-p.y))
			skin_(skins[kind],v,uv,n)
	var cap: Array = pts[-1]
	for k in range(1,4*ARC-1): skin_(skins[3],[cap[0],cap[k],cap[k+1],cap[k+1]],[cap[0],cap[k],cap[k+1],cap[k+1]].map(func(p: Vector3) -> Vector2: return Vector2(p.x+1.,p.z+2.)),[Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP])
	# 바퀴집 안의 그늘
	var z0: float = -rings[1][1]+.12
	var z1: float = rings[1][2]*tail-.12 if tail>0. else -.44
	for s: float in [-1.,1.]: flat_c("pk_tire",[Vector3(s*.50,.86,z0),Vector3(s*.50,.86,z1),Vector3(s*.50,.20,z1),Vector3(s*.50,.20,z0)])
	var wide: float = rings[1][3]-.02
	flat_c("pk_tire",[Vector3(-wide,.26,z0),Vector3(wide,.26,z0),Vector3(wide,.26,z1),Vector3(-wide,.26,z1)])
func skin_(title: String,v: Array,uv: Array,n: Array) -> void:
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = town.bins[title]
	var whole: Vector2 = town.extent(title)
	var mid: Vector3 = n[0]+n[1]+n[2]+n[3]
	var turn: bool = ((v[1]-v[0]) as Vector3).cross(v[2]-v[0]).dot(mid)>0.      # 고도는 시계 방향이 앞
	for k: int in ([0,2,1,0,3,2] if turn else [0,1,2,0,2,3]):
		var m: Vector3 = car_at.basis*n[k]
		tool.set_normal(m)
		var t: Vector3 = (car_at.basis*(Vector3.BACK if absf(n[k].x)>absf(n[k].z) else Vector3.RIGHT))
		tool.set_tangent(Plane((t-m*t.dot(m)).normalized(),1.))
		tool.set_uv((uv[k] as Vector2)/whole)
		tool.add_vertex(car_at*(v[k] as Vector3))
func flat_c(title: String,v: Array,uv := []) -> void:      # 차에 붙는 네모. 양쪽에서 보인다
	var w := ((v[1]-v[0]) as Vector3).length()
	var h := ((v[3]-v[0]) as Vector3).length()
	var t: Array = uv if uv else [Vector2(0,0),Vector2(w,0),Vector2(w,h),Vector2(0,h)]
	var p := v.map(func(o: Vector3) -> Vector3: return car_at*o)
	kit.quad(title,p,t)
	kit.quad(title,[p[1],p[0],p[3],p[2]],[t[1],t[0],t[3],t[2]])
func block_c(title: String,a: Vector3,b: Vector3) -> void:      # 차에 붙는 상자
	var was: Array = [kit.zero,kit.right,kit.deep]
	kit.zero = car_at.origin
	var v := func(x: float,y: float,z: float) -> Vector3: return car_at*Vector3(x,y,z)
	for f: Array in [[[a.x,b.y,b.z],[b.x,b.y,b.z],[b.x,a.y,b.z],[a.x,a.y,b.z]],[[b.x,b.y,a.z],[a.x,b.y,a.z],[a.x,a.y,a.z],[b.x,a.y,a.z]],
			[[b.x,b.y,b.z],[b.x,b.y,a.z],[b.x,a.y,a.z],[b.x,a.y,b.z]],[[a.x,b.y,a.z],[a.x,b.y,b.z],[a.x,a.y,b.z],[a.x,a.y,a.z]],
			[[a.x,b.y,a.z],[b.x,b.y,a.z],[b.x,b.y,b.z],[a.x,b.y,b.z]],[[a.x,a.y,b.z],[b.x,a.y,b.z],[b.x,a.y,a.z],[a.x,a.y,a.z]]]:
		var q := f.map(func(k: Array) -> Vector3: return v.callv(k))
		var w: float = (q[1]-q[0]).length()
		var h: float = (q[3]-q[0]).length()
		kit.quad(title,q,[Vector2(0,0),Vector2(w,0),Vector2(w,h),Vector2(0,h)])
	kit.zero = was[0]
func wheels(zs: Array,out: float,r: float) -> void:
	for z: float in zs:
		for s: float in [-1.,1.]:
			var x := s*out
			flat_c("pk_hub",[Vector3(x+s*.062,r*2.,z-r),Vector3(x+s*.062,r*2.,z+r),Vector3(x+s*.062,0,z+r),Vector3(x+s*.062,0,z-r)],[Vector2(0,0),Vector2(.625,0),Vector2(.625,.625),Vector2(0,.625)])
			for i in 18:
				var a := TAU*i/18.
				var b := TAU*(i+1)/18.
				flat_c("pk_tire",[Vector3(x-s*.09,r+cos(a)*r*.95,z+sin(a)*r*.95),Vector3(x-s*.09,r+cos(b)*r*.95,z+sin(b)*r*.95),Vector3(x+s*.06,r+cos(b)*r*.95,z+sin(b)*r*.95),Vector3(x+s*.06,r+cos(a)*r*.95,z+sin(a)*r*.95)])
func mirrors(title: String,z: float,y: float,x: float) -> void:
	for s: float in [-1.,1.]:
		block_c(title,Vector3(minf(s*(x-.06),s*(x+.07)),y-.07,z-.05),Vector3(maxf(s*(x-.06),s*(x+.07)),y+.08,z+.035))
		flat_c("bw_dark",[Vector3(s*x-.05,y+.06,z+.038),Vector3(s*x+.06,y+.06,z+.038),Vector3(s*x+.06,y-.05,z+.038),Vector3(s*x-.05,y-.05,z+.038)])
# 트럭의 짐칸: 낮은 벽 셋, 뒤는 내려 열려 있고 두부 상자가 쌓여 있다
func bed() -> void:
	block_c("pk_tire",Vector3(-.50,.30,-.40),Vector3(.50,.52,1.60))
	block_c("pk_white",Vector3(-.74,.56,-.36),Vector3(.74,.64,1.68))
	for s: float in [-1.,1.]: block_c("pk_gate",Vector3(minf(s*.74,s*.71),.60,-.36),Vector3(maxf(s*.74,s*.71),.90,1.68))
	block_c("pk_gate",Vector3(-.74,.60,-.37),Vector3(.74,.94,-.33))
	block_c("pk_gate",Vector3(-.72,.28,1.69),Vector3(.72,.57,1.72))      # 내려 연 뒷벽
	for x: float in [-.60,.60]: block_c("pk_white",Vector3(x-.02,.94,-.36),Vector3(x+.02,1.50,-.32))
	block_c("pk_white",Vector3(-.62,1.48,-.36),Vector3(.62,1.52,-.32))
	for k: Array in [[-.45,-.02,0],[-.45,-.02,1],[-.45,-.02,2],[.09,-.02,0],[.09,-.02,1],[-.45,.44,0],[-.45,.44,1],[.10,.46,0]]:
		var a := Vector3(k[0]-.24,.645+k[2]*.20,k[1]-.20)
		block_c("pk_case",a,a+Vector3(.49,.195,.40))
	for s: float in [-1.,1.]: block_c("pk_van_back",Vector3(s*.62-.06,.40,1.60),Vector3(s*.62+.06,.52,1.69))
# 어머니의 경차는 뒷문이 위로 올라가 있다
func lift_gate() -> void:
	var c: Array = CARS[1]
	park_at(c)
	var a := Vector3(0.,1.80,1.56)
	var d := Vector3(0.,.26,.92).normalized()*.94
	var u := Vector3(0.,-d.z,d.y).normalized()*.05
	flat_c("pk_van_gate",[a+Vector3(-.62,0,0),a+Vector3(.62,0,0),a+Vector3(.62,0,0)+d,a+Vector3(-.62,0,0)+d],[Vector2(0,0),Vector2(1.25,0),Vector2(1.25,.9375),Vector2(0,.9375)])
	flat_c("bw_dark",[a+Vector3(-.60,0,0)+u,a+Vector3(.60,0,0)+u,a+Vector3(.60,0,0)+d+u,a+Vector3(-.60,0,0)+d+u])
	for s: float in [-1.,1.]: kit.beam("bw_dark",cp(s*.60,1.42,1.66),cp(s*.60,1.80+d.y*.55,1.56+d.z*.55),.025,.025)
func park_at(c: Array) -> void:
	var o := up(c[1],c[2],.035)
	var e := (up(c[1]+1.,c[2],.035)-up(c[1]-1.,c[2],.035)).normalized()
	var n := (up(c[1],c[2]+1.2,.035)-up(c[1],c[2]-1.2,.035)).normalized()
	car_at = Transform3D(Basis(e,n.cross(e).normalized(),e.cross(n.cross(e).normalized())).orthonormalized()*Basis(Vector3.UP,(0. if c[3] else PI)+c[4]),o)

# --- 손수레와 그 지붕 ---------------------------------------------------------
# 쇠파이프를 굽혀 만든 두 바퀴 손수레. 손잡이는 deep 쪽. load: 0 빈 것, 1 장 본 짐, 2 접어 세운 것
func cart_(o: Vector3,way: float,load_ := 0) -> void:
	kit.stand(o,way)
	var r := .25
	var h := .43
	kit.box("wb_pine",-.30,.30,h,h+.03,-.52,.46)
	for s: float in [-.31,.31]:
		kit.beam("pk_pipe",kit.p(s,h,-.56),kit.p(s,h,.50),.03,.03)
		kit.beam("pk_pipe",kit.p(s,h,.50),kit.p(s,.88,.86),.03,.03)
		kit.beam("pk_pipe",kit.p(s,h,-.54),kit.p(s,h+.20,-.54),.03,.03)
		kit.beam("pk_pipe",kit.p(s*.9,h,.34),kit.p(s*.9,.02,.36),.03,.03)
		kit.beam("pk_pipe",kit.p(s,h,-.12),kit.p(s,r,-.12),.03,.05)
		for k: float in [.028,.050]:
			var x := s+signf(s)*k
			var v := [kit.p(x,r*2.,-.12-r),kit.p(x,r*2.,-.12+r),kit.p(x,.0,-.12+r),kit.p(x,.0,-.12-r)]
			var t := [Vector2(0,0),Vector2(.5,0),Vector2(.5,.5),Vector2(0,.5)]
			kit.quad("pk_wheel",v,t)
			kit.quad("pk_wheel",[v[1],v[0],v[3],v[2]],[t[1],t[0],t[3],t[2]])
	kit.beam("pk_pipe",kit.p(-.31,h+.20,-.54),kit.p(.31,h+.20,-.54),.03,.03)
	kit.beam("pk_pipe",kit.p(-.31,.88,.86),kit.p(.31,.88,.86),.035,.035)
	kit.beam("pk_pipe",kit.p(-.36,r,-.12),kit.p(.36,r,-.12),.025,.025)
	if load_==1:      # 쌀자루는 어머니의 그림에 들어 있다
		kit.box("pk_mikan",-.27,.19,h+.03,h+.29,-.50,-.18)
func shed_() -> void:
	var a: float = SHED[0]
	var b: float = SHED[1]
	var o := up(a,0.,0.)
	var fall := up(b,.7,0.).y-o.y
	kit.stand(o,WAY)
	var w := b-a
	for u: float in [.06,w*.5,w-.06]:
		var y: float = fall*u/w
		kit.box("hu_conc",u-.09,u+.09,y-.1,y+.14,-1.40,-1.22)
		kit.box("wb_pine",u-.045,u+.045,y+.14,fall+2.02,-1.355,-1.265)
		kit.beam("wb_pine",kit.p(u,fall+2.02,-1.40),kit.p(u,fall+2.34,-.02),.06,.07)
	kit.box("wb_pine",-.05,w+.05,fall+1.96,fall+2.05,-1.36,-1.27)
	kit.box("wb_pine",-.05,w+.05,fall+2.27,fall+2.35,-.10,-.02)
	for lid: Array in [["pk_tin",.045],["pk_tin",.02]]:
		var v := [kit.p(-.18,fall+2.34+lid[1],.0),kit.p(w+.18,fall+2.34+lid[1],.0),kit.p(w+.18,fall+1.96+lid[1],-1.66),kit.p(-.18,fall+1.96+lid[1],-1.66)]
		var t := [Vector2(0,0),Vector2(w+.36,0),Vector2(w+.36,1.7),Vector2(0,1.7)]
		if lid[1]<.03: kit.quad(lid[0],[v[1],v[0],v[3],v[2]],[t[1],t[0],t[3],t[2]])
		else: kit.quad(lid[0],v,t)
	board("pk_sign",Rect2(w*.5-.62,fall+1.22,1.24,.74),-1.375)
	board("pk_sign",Rect2(w*.5-.62,fall+1.22,1.24,.74),-1.372)
	kit.turn("br_globe",kit.p(w*.22,fall+1.98,-.70),[[.10,.0],[.09,.05],[.04,.07],[.0,.0]],10)
	town.lamp(kit.p(w*.5,fall+1.85,-.85),"ffc98a",1.6,3.6)
	# 손수레 둘은 나란히, 하나는 벽에 세워 두었다. 벽에는 고무줄과 비 올 때 덮는 천
	var keep: Array = [kit.zero,kit.right,kit.deep]
	for k: Array in [[.55,.72],[1.42,.66]]: cart_(up(a+k[0],k[1],.02),WAY+(0. if k[0]<1. else .06),0)
	kit.zero = keep[0]
	kit.right = keep[1]
	kit.deep = keep[2]
	kit.box("wb_pine",w-.86,w-.14,fall*.9,fall*.9+.52,-.46,-.10)
	kit.box("pk_case",w-.80,w-.32,fall*.9+.52,fall*.9+.72,-.44,-.12)
	for i in 4: kit.beam("br_guard" if i==1 else "pk_pipe",kit.p(w-.80+i*.16,fall+1.62,-.05),kit.p(w-.78+i*.16,fall+1.06-.07*(i%2),-.06),.03,.03)
	kit.box("wb_pine",w-.92,w-.16,fall+1.60,fall+1.68,-.06,-.01)

# 담 쪽: 칸마다 이름 적은 판, 담 밑의 풀
func wall_side() -> void:
	for i in 4:
		var o := up(FIRST+(i+.5)*STALL,.075,0.)
		kit.stand(o,WAY)
		board("pk_name%d"%i,Rect2(-.44,1.38,.88,.28),-.05)
		kit.box("bw_dark",-.45,.45,1.37,1.67,-.045,.0)
	for i in 70:
		var s := dice.randf_range(-1.2,11.2)
		var q := spot(s,.07+.04*dice.randf())
		blade_p(["qt_grass0","mw_weed2","qt_fern"][i%3],Vector3(q.x,lie(q.x,q.y)-.01,q.y),dice.randf_range(.16,.42))

# 비탈 위 집들의 우편함을 모아 단 판. 작은 지붕을 얹었다
func posts_() -> void:
	var o := up(15.45,.30,0.)
	kit.stand(o,WAY)
	for s: float in [-.70,.70]: kit.box("wb_pine",s-.04,s+.04,-.2,1.72,-.03,.05)
	kit.box("wb_pine",-.72,.72,.70,1.66,.03,.07)
	board("pk_posts",Rect2(-.6875,.73,1.375,.906),-.19)
	kit.box("bw_dark",-.68,.68,.735,1.63,-.185,.03)
	kit.quad("pk_tin",[kit.p(-.86,1.90,.14),kit.p(.86,1.90,.14),kit.p(.86,1.70,-.36),kit.p(-.86,1.70,-.36)],[Vector2(0,0),Vector2(1.72,0),Vector2(1.72,.54),Vector2(0,.54)])
	kit.quad("wb_pine",[kit.p(.86,1.88,.14),kit.p(-.86,1.88,.14),kit.p(-.86,1.68,-.36),kit.p(.86,1.68,-.36)],[Vector2(0,0),Vector2(1.72,0),Vector2(1.72,.54),Vector2(0,.54)])
