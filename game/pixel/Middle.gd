extends RefCounted
# 중간길 동쪽의 동쪽 절반(실험 2구간, x -68.16 ~ -24.27). 찻길 돌담, 시멘트 길, 도랑, 난간과 길가의 살림.
# 자리는 본편의 담과 길에서 쟀다(tools/pixel/own/middle.py 의 WALLS, ROAD_*). 돌은 그림(md_wall_*)과 같은 자리에 하나씩 볼록하게 세운다.
# 집은 homes/B2381.gd(동쪽 끝), B2393.gd, B2377.gd 가 짓는다.
const X0 := -68.16
const X1 := -24.27
const DRAIN := .30      # 도랑의 너비와 깊이
const DEEP := .26
const GATE := [-60.80,-58.95]      # 윗마당으로 오르는 계단
var v: RefCounted
var town: Control
var kit: RefCounted
var walls: Dictionary
var way: Dictionary
var node: Node3D

static func ready_() -> bool: return FileAccess.file_exists("res://pixel/art/md_wall.json") and "--no-middle" not in OS.get_cmdline_user_args()

func _init(village: RefCounted) -> void:
	v = village
	town = v.town
	walls = JSON.parse_string(FileAccess.get_file_as_string("res://pixel/art/md_wall.json"))
	way = JSON.parse_string(FileAccess.get_file_as_string("res://pixel/art/md_road.json"))

func along(list: String,x: float) -> float:
	var xs: Array = way.x
	for i in xs.size()-1:
		if x<=xs[i+1]: return remap(maxf(x,xs[i]),xs[i],xs[i+1],way[list][i],way[list][i+1])
	return way[list][-1]

# 산 쪽 담 밑의 길 높이
func rise(x: float) -> float:
	var last := 0.
	for k: String in ["a","b","d"]:
		var ps: Array = walls[k].points
		for i in ps.size():
			if x<=ps[i][0]:
				return ps[0][2] if i==0 and last==0. else remap(x,_px,ps[i][0],last,ps[i][2])
			last = ps[i][2]
			_px = ps[i][0]
	return last
var _px := 0.

func low_side(x: float) -> float:      # 바다 쪽 끝의 높이. 난간이 끝난 뒤로는 아랫길로 내려앉는다
	const L := [[-34.2,10.46],[-32.5,9.72],[-30.9,9.58],[-28.,9.48],[-26.,9.12],[-24.27,8.82]]
	if x<=L[0][0]: return rise(x)
	for i in L.size()-1:
		if x<=L[i+1][0]: return remap(x,L[i][0],L[i+1][0],L[i][1],L[i+1][1])
	return L[-1][1]

func road_y(x: float,z: float) -> float:
	var t := clampf(inverse_lerp(along("n",x),along("s",x),z),0.,1.)
	return lerpf(rise(x),low_side(x),t)


# --- 옛 땅 치우기 ---------------------------------------------------------
var hole := PackedVector2Array()      # 새 길과 도랑이 앉을 자리
func carve(a: Array,kind: int) -> void:      # 옛 바닥에서 새 길 자리를 오려 낸다. 오린 가장자리의 높이는 세모 안에서 잇는다
	if hole.is_empty():
		for i in way.x.size(): hole.append(Vector2(way.x[i],way.n[i]-.30))
		for i in range(way.x.size()-1,-1,-1): hole.append(Vector2(way.x[i],way.s[i]))
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	for i in range(0,index.size(),3):
		var p := v[index[i]]
		var q := v[index[i+1]]
		var r := v[index[i+2]]
		var whole := PackedInt32Array([index[i],index[i+1],index[i+2]])
		var lo := p.min(q).min(r)
		var hi := p.max(q).max(r)
		if hi.x<X0 or lo.x>X1 or hi.z<-74. or lo.z>-66.:
			keep.append_array(whole)
			continue
		var c := (p+q+r)/3.
		if gone(c,kind): continue
		var x := clampf(c.x,X0+.01,X1-.01)
		if absf(c.y-road_y(x,c.z))>.8:
			keep.append_array(whole)
			continue
		var flat := PackedVector2Array([Vector2(p.x,p.z),Vector2(q.x,q.z),Vector2(r.x,r.z)])
		var area := (flat[1]-flat[0]).cross(flat[2]-flat[0])
		if absf(area)<.002:
			if not Geometry2D.is_point_in_polygon(Vector2(c.x,c.z),hole): keep.append_array(whole)
			continue
		if Geometry2D.intersect_polygons(flat,hole).is_empty():
			keep.append_array(whole)
			continue
		for part: PackedVector2Array in Geometry2D.clip_polygons(flat,hole):
			var tri := Geometry2D.triangulate_polygon(part)
			var base := v.size()
			for e: Vector2 in part:
				var s := (e-flat[0]).cross(flat[2]-flat[0])/area
				var t := (flat[1]-flat[0]).cross(e-flat[0])/area
				v.append(p+(q-p)*s+(r-p)*t)
			for j in range(0,tri.size(),3):
				var turn := (part[tri[j+1]]-part[tri[j]]).cross(part[tri[j+2]]-part[tri[j]])
				keep.append_array([base+tri[j],base+tri[j+1],base+tri[j+2]] if turn*area>0. else [base+tri[j],base+tri[j+2],base+tri[j+1]])
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = keep

func gone(c: Vector3,kind: int) -> bool:      # 옛 담과 옛 계단
	if kind not in [1,2,3,4,6] or c.x<X0 or c.x>X1: return false
	for k: String in walls:
		var ps: Array = walls[k].points
		for i in ps.size()-1:
			var a := Vector2(ps[i][0],ps[i][1])
			var b := Vector2(ps[i+1][0],ps[i+1][1])
			var q := Geometry2D.get_closest_point_to_segment(Vector2(c.x,c.z),a,b)
			if q.distance_to(Vector2(c.x,c.z))<(.30 if kind>1 else .12) and c.y<float(ps[i][3])+.6 and (kind>1 or c.y>rise(c.x)+.1 and c.y<float(ps[i][3])-.2): return true
	return kind in [3,6] and c.x>-61.1 and c.x<-58.2 and c.z<-69.6 and c.z>-72.9

func clear(x: float,z: float) -> bool: return not (x>X0-1. and x<X1 and z>-82. and z<-61.)      # 이 구간의 나무는 여기서 직접 심는다

func wants_rail(ps: Array) -> bool: return not ps.all(func(q: Vector3) -> bool: return q.x>-43.5 and q.x<-34. and q.z>-70.6 and q.z<-68.)

# --- 세우기 --------------------------------------------------------------
func build() -> void:
	kit = load("res://pixel/Kit.gd").new().on(town)
	node = Node3D.new()
	node.name = "middle"
	town.street.add_child(node)
	var was: Array = [town.stage,town.bins]
	town.stage = node
	town.bins = {}
	for k: String in walls: wall(k)
	road()
	drain()
	stair()
	rail()
	weeds()
	town.pack()
	town.stage = was[0]
	town.bins = was[1]
	for part in node.find_children("*","MeshInstance3D",true,false): part.material_override = v.airy(part.material_override)

func wall(title: String) -> void:
	var w: Dictionary = walls[title]
	var ps: Array = w.points
	var far: Array = w.len
	var spot := func(s: float,y: float,d: float) -> Vector3:
		for i in ps.size()-1:
			if s<=far[i+1]+.0005 or i==ps.size()-2:
				var a := Vector3(ps[i][0],0,ps[i][1])
				var b := Vector3(ps[i+1][0],0,ps[i+1][1])
				var x := (b-a).normalized()
				return a+x*(s-far[i])+Vector3(-x.z,0,x.x)*d+Vector3.UP*y
		return Vector3.ZERO
	var art := "md_wall_"+title
	var size_: Vector2 = town.extent(art)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(q: Array,n: Vector3) -> void:      # q 는 (s, y, d) 셋
		for k: Vector3 in q:
			tool.set_normal(n)
			tool.set_tangent(Plane(Vector3(n.z,0,-n.x).normalized(),-1.))
			tool.set_uv(Vector2(k.x,w.up-k.y)/size_)
			tool.add_vertex(spot.call(k.x,k.y,k.z))
	for i in ps.size()-1:      # 돌 사이의 뒤판
		var n: Vector3 = (spot.call(far[i]+.01,0.,1.)-spot.call(far[i]+.01,0.,0.)).normalized()
		var q := [Vector3(far[i],ps[i][3],0),Vector3(far[i+1],ps[i+1][3],0),Vector3(far[i+1],w.low,0),Vector3(far[i],w.low,0)]
		tri.call([q[0],q[1],q[2]],n)
		tri.call([q[0],q[2],q[3]],n)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(title)
	for e: Dictionary in w.stones:
		var ring: Array = e.p.map(func(k: Array) -> Vector2: return Vector2(k[0],k[1]))
		if Geometry2D.is_polygon_clockwise(PackedVector2Array(ring)): ring.reverse()
		var mid := Vector2.ZERO
		for k: Vector2 in ring: mid += k/ring.size()
		var n: Vector3 = (spot.call(mid.x,0.,1.)-spot.call(mid.x,0.,0.)).normalized()
		var x := Vector3(n.z,0,-n.x)
		var tip := Vector2(dice.randf_range(-.045,.045),dice.randf_range(-.035,.035))      # 돌마다 조금씩 기운 앞면
		var face := (n+x*tip.x+Vector3.UP*tip.y).normalized()
		var lift := func(k: Vector2,inner: float) -> Vector3:
			var o := mid+(k-mid)*inner
			return Vector3(o.x,o.y,e.d-(o-mid).dot(tip) if inner<1. else 0.)
		var m := ring.size()
		for i in m:
			var a: Vector2 = ring[i]
			var b: Vector2 = ring[(i+1)%m]
			var out := (b-a).orthogonal().normalized()
			if out.dot((a+b)*.5-mid)<0.: out = -out
			var side := (n*.85+(x*out.x+Vector3.UP*out.y)*.52).normalized()
			tri.call([lift.call(a,1.),lift.call(b,1.),lift.call(b,.80)],side)
			tri.call([lift.call(a,1.),lift.call(b,.80),lift.call(a,.80)],side)
			tri.call([lift.call(a,.80),lift.call(b,.80),Vector3(mid.x,mid.y,e.d+.006)],face)
	var body := MeshInstance3D.new()
	body.mesh = tool.commit()
	body.material_override = town.skin(art)
	node.add_child(body)
	for q: Array in w.pipes:      # 뒤쪽 흙의 물을 빼는 짧은 관
		tube("sl_grey",spot.call(q[0],q[1],-.05),spot.call(q[0],q[1]-.01,.085),.034)
		kit.zero = spot.call(q[0],0.,.087)
		kit.deep = (spot.call(q[0],0.,0.)-spot.call(q[0],0.,1.)).normalized()
		kit.right = kit.deep.cross(Vector3.UP)
		kit.turn_flat("cf_iron",0.,q[1]-.01,0.,.026)
	kit.on(town)
	kit.zero = Vector3.ZERO
	kit.deep = Vector3.FORWARD
	# 갓돌: 앞으로 3cm 나온 시멘트. 1.2 m 쯤마다 마디
	for i in ps.size()-1:
		for f: Array in [[.05,.05,-.12,.05],[.05,-.34,.05,.05]]:
			var a: Vector3 = spot.call(far[i]+.0001,ps[i][3]+f[0],f[1])
			var b: Vector3 = spot.call(far[i+1],ps[i+1][3]+f[0],f[1])
			var c: Vector3 = spot.call(far[i+1],ps[i+1][3]+f[2],f[3])
			var d: Vector3 = spot.call(far[i]+.0001,ps[i][3]+f[2],f[3])
			kit.quad("hu_conc",[a,b,c,d],[Vector2(far[i],0),Vector2(far[i+1],0),Vector2(far[i+1],.17+.22*float(f[1]<0.)),Vector2(far[i],.17+.22*float(f[1]<0.))])
	for s: float in [0.,far[-1]]:      # 끝의 마구리
		var y: float = ps[0 if s==0. else -1][3]
		var foot: float = ps[0 if s==0. else -1][2]
		if title=="a" and s==0. or title=="d" and s>0.: continue      # 금에서 딱 끊는다
		var q := [spot.call(s,y+.05,-.34),spot.call(s,y+.05,.05),spot.call(s,foot-.3,.05),spot.call(s,foot-.3,-.34)]
		if s>0.: q = [q[1],q[0],q[3],q[2]]
		kit.quad("hu_conc",q,[Vector2(0,0),Vector2(.39,0),Vector2(.39,y-foot+.35),Vector2(0,y-foot+.35)])

func stations(a: float,b: float,step := .5) -> Array:
	var xs := [a,b]
	for x: float in way.x:
		if x>a and x<b: xs.append(x)
	var n := ceili((b-a)/step)
	for i in range(1,n): xs.append(lerpf(a,b,float(i)/n))
	xs.sort()
	var out := [xs[0]]
	for x: float in xs:
		if x-out[-1]>.004: out.append(x)
	return out

# 도랑이 지나지 않는 자리: 샛골목 어귀
func gutter(x: float) -> bool: return x<-34.0 or x>-30.9

func road() -> void:
	var r: Array = way.rect
	var xs := stations(X0,X1)
	for i in xs.size()-1:
		var a: float = xs[i]
		var b: float = xs[i+1]
		var mid := (a+b)*.5
		var d := DRAIN+.08 if gutter(mid) else -.35
		var rows := 6
		for j in rows:
			var q := []
			for k: Vector2 in [Vector2(a,j),Vector2(b,j),Vector2(b,j+1),Vector2(a,j+1)]:
				var z := lerpf(along("n",k.x)+d,along("s",k.x),k.y/rows)
				q.append(Vector3(k.x,road_y(k.x,z),z))
			kit.quad("md_road",q,q.map(func(p: Vector3) -> Vector2: return Vector2(p.x-r[0],p.z-r[2])))

func drain() -> void:
	var xs := stations(X0,X1)
	for i in xs.size()-1:
		var a: float = xs[i]
		var b: float = xs[i+1]
		if not gutter((a+b)*.5): continue
		var at := func(x: float,d: float,y: float) -> Vector3: return Vector3(x,rise(x)+y,along("n",x)+d)
		# 바닥, 길 쪽 옆면, 턱의 윗면
		kit.quad("md_drain",[at.call(a,-.02,-DEEP),at.call(b,-.02,-DEEP),at.call(b,DRAIN,-DEEP),at.call(a,DRAIN,-DEEP)],[Vector2(a,0),Vector2(b,0),Vector2(b,.32),Vector2(a,.32)])
		kit.quad("hu_conc",[at.call(b,DRAIN,.012),at.call(a,DRAIN,.012),at.call(a,DRAIN,-DEEP),at.call(b,DRAIN,-DEEP)],[Vector2(b,.5),Vector2(a,.5),Vector2(a,.78),Vector2(b,.78)])
		kit.quad("hu_conc",[at.call(a,DRAIN,.012),at.call(b,DRAIN,.012),at.call(b,DRAIN+.09,.012),at.call(a,DRAIN+.09,.012)],[Vector2(a,.2),Vector2(b,.2),Vector2(b,.29),Vector2(a,.29)])
	# 골목 어귀에서 물은 길 밑으로 든다: 어두운 구멍과 쇠살 덮개
	for x: float in [-34.0,-30.9]:
		kit.quad("cf_iron",[Vector3(x,rise(x),along("n",x)),Vector3(x,rise(x),along("n",x)+DRAIN),Vector3(x,rise(x)-DEEP,along("n",x)+DRAIN),Vector3(x,rise(x)-DEEP,along("n",x))],[Vector2(0,0),Vector2(.3,0),Vector2(.3,.26),Vector2(0,.26)])

# 윗마당으로 오르는 시멘트 계단. 도랑은 돌판 두 장으로 건넌다
func stair() -> void:
	var a := Vector3(GATE[0],0,-70.56)
	var b := Vector3(GATE[1],0,-70.14)
	var x := (b-a).normalized()
	kit.zero = a
	kit.right = x
	kit.deep = Vector3.UP.cross(x)
	var long := a.distance_to(b)
	var y0 := rise(-59.9)
	for k in 6:
		var y := lerpf(y0,16.03,(k+1)/6.)
		var d := -.02+k*.31
		kit.quad("hu_conc",[kit.p(0,y,d+.34),kit.p(long,y,d+.34),kit.p(long,y,d),kit.p(0,y,d)],[Vector2(k*.7,.1),Vector2(k*.7+long,.1),Vector2(k*.7+long,.44),Vector2(k*.7,.44)])
		kit.quad("hu_conc",[kit.p(0,y,d),kit.p(long,y,d),kit.p(long,y-.24,d),kit.p(0,y-.24,d)],[Vector2(k*.9,.6),Vector2(k*.9+long,.6),Vector2(k*.9+long,.84),Vector2(k*.9,.84)])
	kit.quad("hu_conc",[kit.p(0,16.03,2.6),kit.p(long,16.03,2.6),kit.p(long,16.03,1.8),kit.p(0,16.03,1.8)],[Vector2(0,0),Vector2(long,0),Vector2(long,.8),Vector2(0,.8)])
	for s: float in [0.,long]:
		var q := [kit.p(s,16.07,-.05),kit.p(s,16.07,2.3),kit.p(s,14.4,2.3),kit.p(s,14.4,-.05)]
		if s>0.: q = [q[1],q[0],q[3],q[2]]
		kit.quad("hu_conc",q,[Vector2(0,0),Vector2(2.35,0),Vector2(2.35,.95),Vector2(0,.95)])
	for k in 2: kit.box("bw_step" if town.sizes.has("bw_step") else "hu_conc",.18+k*.78,.90+k*.78,y0-.07,y0+.045,-.44,.02)

# 둥근 관 하나
func tube(title: String,a: Vector3,b: Vector3,r: float,n := 8) -> void:
	var l := (b-a).normalized()
	var x := l.cross(Vector3.UP)
	if x.length()<.01: x = Vector3.RIGHT
	x = x.normalized()
	var y := x.cross(l).normalized()
	var long := a.distance_to(b)
	for i in n:
		var p := (x*cos(TAU*i/n)+y*sin(TAU*i/n))*r
		var q := (x*cos(TAU*(i+1)/n)+y*sin(TAU*(i+1)/n))*r
		var m := (p+q).normalized()
		var o := fmod(a.x*.37,3.)
		var e := [a+p,b+p,b+q,a+q]
		var t := [Vector2(o,i*.03),Vector2(o+long,i*.03),Vector2(o+long,i*.03+.03),Vector2(o,i*.03+.03)]
		kit._tri(title,[e[0],e[1],e[2]],[t[0],t[1],t[2]],m)
		kit._tri(title,[e[0],e[2],e[3]],[t[0],t[2],t[3]],m)

# 바다 쪽 난간: 바랜 흰 쇠파이프 두 줄, 기둥 사이 2 m
func rail() -> void:
	var ps := []
	for k: Array in walls["s"].points: ps.append(Vector3(k[0],k[3]+.05,k[1]-.16))
	pipes(ps)

func pipes(ps: Array,gap := 2.) -> void:
	var far := [0.]
	for i in ps.size()-1: far.append(far[-1]+ps[i].distance_to(ps[i+1]))
	var spot := func(s: float) -> Vector3:
		for i in ps.size()-1:
			if s<=far[i+1]+.001: return ps[i].lerp(ps[i+1],(s-far[i])/(far[i+1]-far[i]))
		return ps[-1]
	var n := maxi(1,roundi(far[-1]/gap))
	for i in n+1:
		var o: Vector3 = spot.call(far[-1]*i/n)
		tube("md_pipe",o-Vector3.UP*.1,o+Vector3.UP*.93,.032)
		tube("md_rust",o-Vector3.UP*.02,o+Vector3.UP*.07,.0345)      # 밑동의 녹
		if i==n: continue
		var q: Vector3 = spot.call(far[-1]*(i+1)/n)
		for h: float in [.46,.90]:
			tube("md_pipe",o+Vector3.UP*h,q+Vector3.UP*h,.027)
			for e: Array in [[o,q],[q,o]]:
				var l: Vector3 = (e[1]-e[0]).normalized()
				tube("md_rust",e[0]+Vector3.UP*h+l*.025,e[0]+Vector3.UP*h+l*(.07 if h>.6 else .11),.0295)

# 풀은 물이 고이거나 흙이 드러난 데에만: 물구멍 밑, 계단 옆, 초록 집 앞의 흙띠, 난간 밑
func weeds() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 77
	var spots := []
	for k: String in ["a","b","d"]:
		for q: Array in walls[k].pipes:
			for i in walls[k].points.size()-1:
				var a: Array = walls[k].points[i]
				var b: Array = walls[k].points[i+1]
				if q[0]<walls[k].len[i] or q[0]>walls[k].len[i+1]: continue
				var t := inverse_lerp(walls[k].len[i],walls[k].len[i+1],q[0])
				for j in 3: spots.append([Vector3(lerpf(a[0],b[0],t)+dice.randf_range(-.22,.22),lerpf(a[2],b[2],t)-DEEP,lerpf(a[1],b[1],t)+dice.randf_range(.05,.12)),dice.randf_range(.18,.30)])
	for e: float in [-61.05,-58.75]: spots.append([Vector3(e,rise(e)-DEEP,along("n",e)+.10),.34])
	for i in 26:
		var x := dice.randf_range(-55.6,-43.6)
		if x>-54.6 and x<-52.2: continue      # 드나드는 문 앞
		spots.append([Vector3(x,road_y(x,along("s",x))-.16,along("s",x)+dice.randf_range(.06,.5)),dice.randf_range(.22,.5)])
	for i in 7:
		var x := -43.+i*1.35+dice.randf_range(-.3,.3)
		spots.append([Vector3(x,road_y(x,along("s",x))-.03,along("s",x)-.05),dice.randf_range(.12,.24)])
	for k: Array in spots:
		var title: String = "sl_dry" if dice.randf()<.3 else "sl_lush"
		var s: Vector2 = town.extent(title)*k[1]
		for w: float in [.35,-.8]:
			var r := Vector3(cos(w+k[0].x),0,sin(w+k[0].x))
			town.face(title,k[0]-r*s.x*.5+Vector3.UP*s.y,r,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
