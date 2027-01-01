extends RefCounted
# 중간길 동쪽의 서쪽 절반(실험 1구간, x -112.2 ~ -67.79). 길바닥, 도랑, 마름모 돌담, 흰 난간. 자리와 높이는 본편에서 잰 midway1.json, 그림은 own/midway.py.
# 집은 homes/ 의 B2360·B2363·B2380·B2364, 아래쪽 지붕은 B2361·B2381.
const W := -112.2
static var E: float = -55. if preload("res://pixel/Quiet.gd").on() else -67.79      # 한적한 자리에서는 네거리까지 잇는다(midway1.json 의 east)
const DITCH := .30      # 도랑 안쪽 너비
const DEEP := .27
const LIP := .09
# 옛 땅을 걷어 내는 네모(x0,x1,z0,z1)
const OLD := [[W,-67.79,-76.6,-69.],[W,-108.,-69.,-67.9],[-86.4,-67.79,-69.,-60.4]]
const EAST := [-67.79,-60.9,-73.3,-66.9]
const CORNER := [-60.9,-55.,-72.1,-65.7]      # 두부 가게 동쪽의 네거리(QuietCorner.gd)
const ALLEY := [-62.6,-55.2,-65.7,-60.75]      # 네거리에서 큰길로 내려가는 계단 골목의 위쪽
const STAIR := [-60.62,-59.13]      # 윗마당으로 오르는 계단
# 난간이 비는 자리: 목욕탕 뒤로 내려가는 샛길, 라디오 집으로 건너는 널
const GATES := [[-87.5,-86.45],[-94.9,-93.85]]
const BATH := [-76.85,-54.9]      # 한적한 자리에서 목욕탕과 두부 가게 앞마당, 네거리가 길과 만나는 데(QuietBath.gd)
const STOKE := [-88.35,-86.05,-71.1,-60.4]      # 한적한 자리에서 목욕탕의 불 때는 마당(QuietBath.gd)
static var plan: Dictionary
var town: Control
var kit: RefCounted

static func data() -> Dictionary:
	if plan.is_empty():
		plan = JSON.parse_string(FileAccess.get_file_as_string("res://pixel/midway1.json"))
		if E>-67.:
			for k: String in ["road","hill","sea"]: plan[k] = plan[k].filter(func(p: Array) -> bool: return p[0]<=-67.79)+plan.east[k]
			plan.walls.append_array([plan.east.wall,plan.east.wall2])
	return plan

static func along(list: Array,x: float,k := 1) -> float:
	for i in list.size()-1:
		if x<=list[i+1][0]: return remap(maxf(x,list[i][0]),list[i][0],list[i+1][0],list[i][k],list[i+1][k])
	return list[-1][k]
static func road(x: float) -> float: return along(data().road,x)
static func hill(x: float) -> float: return along(data().hill,x)
static func sea(x: float) -> float: return along(data().sea,x)
# 네거리에서 큰길로 내려가는 계단 골목의 가운데와, 그 골목을 막는 자리인지
static func lane(z: float) -> float: return remap(clampf(z,-69.,-34.),-69.,-34.,-57.2,-60.)
static func crowds(x: float,z: float,wide: float) -> bool:      # 배경 집(왼쪽 앞 모서리 x,z 에서 동과 북으로)이 골목과 새로 지은 집에 걸리는가
	return E>-67. and (x<-43.5 and x+wide>-73.5 and z>-61. and z-6.8<-32.5 or x<-12. and x+wide>-43.5 and z<-57.)      # 뒤는 동쪽 길 끝의 비탈: 길 위에 떠 있었다
static func blocks(x: float,z: float,wide: float) -> bool: return E>-67. and z>-69. and z<-32.5 and (absf(x-lane(z))<wide or x>-59. and x<-44. and z>-60.8 and z<-50.)      # 뒤는 격자문 집의 터
# 의원 앞길의 옛 흙을 걷어 낼 네모들. 집 앞의 시멘트 띠가 비스듬해서 한 걸음마다 나눈다(QuietClinic.gd 의 lot)
static func strip() -> Array:
	var out := [[-58.62,-52.5,-60.76,-51.5],[-58.95,-55.0,-51.5,-50.2]]      # 앞의 둘은 골목의 윗부분과 격자문 집(QuietKoshi.gd)
	for i in 17:      # 좁은 돌계단. 비스듬해서 한 걸음마다 나눈다
		var z := -50.2+i
		var c := -58.03-.14*(z+50.7)
		out.append([c-.98,c+1.16,z,z+1.])
	for i in 23:
		var x := -55.1+i*.5
		var z := -68.262-.1889*(x+.25+49.025)-.37
		out.append([x,x+.5,z,z+2.31])
	return out
static func inside(p: Vector3) -> bool: return p.x>W and p.x<E and p.z>(-76.6 if p.x<-60.9 else -72.1) and p.z<-60.4

# 전봇대는 도랑 안에 서지 않게 길 쪽으로 조금 비킨다
static func pole(i: int,p: Vector3) -> Vector3:
	if i==43 and E>-60.: return Vector3(-51.26,14.20,-67.10)      # 길 한가운데에 섰던 것을 네거리 모퉁이로
	if i==44 and E>-60.: return Vector3(-58.45,17.45,-90.6)      # 학교 앞길의 새 돌담 뒤로
	return Vector3(p.x,road(p.x),hill(p.x)+DITCH+LIP+.17) if i in [64,65] else p

# 네모 밖에 남는 조각만 돌려준다. 걸친 세모는 네모의 네 변을 따라 자른다
static func carve(v: PackedVector3Array,index: PackedInt32Array,more_ := []) -> Array:
	var out := PackedInt32Array()
	var more := PackedVector3Array(v)
	for i in range(0,index.size(),3):
		var tri := [v[index[i]],v[index[i+1]],v[index[i+2]]]
		var left := [tri]
		var hit := false
		for q: Array in OLD+more_:
			if maxf(tri[0].x,maxf(tri[1].x,tri[2].x))<=q[0] or minf(tri[0].x,minf(tri[1].x,tri[2].x))>=q[1] or maxf(tri[0].z,maxf(tri[1].z,tri[2].z))<=q[2] or minf(tri[0].z,minf(tri[1].z,tri[2].z))>=q[3]: continue
			hit = true
			var next := []
			for g: Array in left: next.append_array(_outside(g,q))
			left = next
		if not hit:
			out.append_array([index[i],index[i+1],index[i+2]])
			continue
		for g: Array in left:
			for k in range(1,g.size()-1):
				out.append_array([more.size(),more.size()+1,more.size()+2])
				more.append_array([g[0],g[k],g[k+1]])
	return [more,out]

static func _outside(ring: Array,q: Array) -> Array:
	var out := []
	for side: Plane in (q[4] if q.size()>4 else [Plane(Vector3.LEFT,-q[0]),Plane(Vector3.RIGHT,q[1]),Plane(Vector3.FORWARD,-q[2]),Plane(Vector3.BACK,q[3])]):      # 다섯째가 있으면 비스듬한 볼록 조각(QuietDye.gd 의 holes)
		var far := _half(ring,side,1.)
		if far.size()>2: out.append(far)
		ring = _half(ring,side,-1.)
		if ring.size()<3: break
	return out

static func _half(ring: Array,side: Plane,way: float) -> Array:
	var out := []
	for i in ring.size():
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i+1)%ring.size()]
		var p := side.distance_to(a)*way
		var q := side.distance_to(b)*way
		if p>=0.: out.append(a)
		if p*q<0.: out.append(a.lerp(b,p/(p-q)))
	return out

# 옛 난간에서 이 구간의 점을 뺀다. 길가의 긴 줄은 둘로 끊긴다
static func trim(lines: Array,yard := false) -> Array:
	var out := []
	for line: Array in lines:
		var now := []
		for p: Array in line:
			if (yard and p[0]>-115.2 and p[0]<-114.2 and p[2]>-71.5 and p[2]<-69.9) or (yard and p[0]>-60.6 and p[0]<-55.9 and p[2]>-60.5 and p[2]<-33.4) or (yard and p[0]>STOKE[0] and p[0]<-86. and p[2]>-71.2 and p[2]<STOKE[3]) or p[0]>W and p[0]<E and p[2]>-76. and p[2]<(-68. if p[0]<-88.5 or p[0]>-86. else -70.4):
				if now.size()>1: out.append(now)
				now = []
			else: now.append(p)
		if now.size()>1: out.append(now)
	return out

func build(town_in: Control) -> void:
	town = town_in
	var was: Array = [town.stage,town.bins]
	var node := Node3D.new()
	node.name = "midway1"
	town.street.add_child(node)
	town.stage = node
	town.bins = {}
	kit = load("res://pixel/Kit.gd").new().on(town)
	floor_()
	ditch()
	for part: Dictionary in data().walls: wall(part)
	if E>-67.:
		for part: Dictionary in data().east.corner: wall(part)      # 네거리 빈터를 받치는 축대
	banks()
	rails()
	extras()
	town.pack()
	for part in node.find_children("*","MeshInstance3D",true,false): part.material_override = town.village.airy(part.material_override)
	town.stage = was[0]
	town.bins = was[1]

func steps_() -> Array:      # 길의 마디. 꺾이는 점은 모두 넣고 그 사이를 60 cm 안팎으로 나눈다
	var xs := [W,E]
	for k: String in ["road","hill","sea"]:
		for p: Array in data()[k]:
			if p[0]>W+.01 and p[0]<E-.01 and p[0] not in xs: xs.append(p[0])
	xs.sort()
	var out := []
	for i in xs.size()-1:
		var n := ceili((xs[i+1]-xs[i])/.6)
		for j in n: out.append(lerpf(xs[i],xs[i+1],float(j)/n))
	return out+[E]

func quad(title: String,v: Array,uv: Array) -> void: kit.quad(title,v,uv)

func floor_() -> void:
	var xs := steps_()
	for i in xs.size()-1:
		var a: float = xs[i]
		var b: float = xs[i+1]
		var p := [hill(a)+DITCH+LIP,hill(b)+DITCH+LIP,sea(b),sea(a)]
		quad("mw_road",[Vector3(a,road(a),p[0]),Vector3(b,road(b),p[1]),Vector3(b,road(b),p[2]),Vector3(a,road(a),p[3])],[Vector2(a-W,p[0]-hill(a)),Vector2(b-W,p[1]-hill(b)),Vector2(b-W,p[2]-hill(b)),Vector2(a-W,p[3]-hill(a))])

# 산 쪽 도랑. 덮개가 없다. 문 앞에만 돌판을 걸친다
func ditch() -> void:
	var xs := steps_()
	for i in xs.size()-1:
		var a: float = xs[i]
		var b: float = xs[i+1]
		var at := func(x: float,d: float,y: float) -> Vector3: return Vector3(x,road(x)+y,hill(x)+d)
		var u := a-W
		var w := b-W
		quad("mw_bed",[at.call(a,0.,-DEEP),at.call(b,0.,-DEEP),at.call(b,DITCH,-DEEP),at.call(a,DITCH,-DEEP)],[Vector2(u,0),Vector2(w,0),Vector2(w,.31),Vector2(u,.31)])
		quad("mw_side",[at.call(b,DITCH,.018),at.call(a,DITCH,.018),at.call(a,DITCH,-DEEP),at.call(b,DITCH,-DEEP)],[Vector2(w,0),Vector2(u,0),Vector2(u,.29),Vector2(w,.29)])
		quad("mw_cope",[at.call(a,DITCH,.018),at.call(b,DITCH,.018),at.call(b,DITCH+LIP,.012),at.call(a,DITCH+LIP,.012)],[Vector2(u,.33),Vector2(w,.33),Vector2(w,.42),Vector2(u,.42)])
		# 바다 쪽 턱과 그 밑의 옹벽
		var s := func(x: float,d: float,y: float) -> Vector3: return Vector3(x,road(x)+y,sea(x)+d)
		if not gates().any(func(g: Array) -> bool: return (a+b)*.5>g[0] and (a+b)*.5<g[1]):
			quad("mw_cope",[s.call(b,0.,.13),s.call(a,0.,.13),s.call(a,0.,-.02),s.call(b,0.,-.02)],[Vector2(w,.02),Vector2(u,.02),Vector2(u,.17),Vector2(w,.17)])
			quad("mw_cope",[s.call(a,0.,.13),s.call(b,0.,.13),s.call(b,.20,.13),s.call(a,.20,.13)],[Vector2(u,.1),Vector2(w,.1),Vector2(w,.3),Vector2(u,.3)])
		if a<-60.95 or E<-60.: quad("hu_conc",[s.call(a,.20,.13),s.call(b,.20,.13),s.call(b,.20,-3.6),s.call(a,.20,-3.6)],[Vector2(u,0),Vector2(w,0),Vector2(w,3.7),Vector2(u,3.7)])

func slab(x0: float,x1: float,title := "mw_cope") -> void:      # 도랑에 걸친 돌판
	var y := road((x0+x1)*.5)
	var q := [Vector3(x0,y+.055,hill(x0)-.02),Vector3(x1,y+.055,hill(x1)-.02),Vector3(x1,y+.055,hill(x1)+DITCH+.14),Vector3(x0,y+.055,hill(x0)+DITCH+.14)]
	quad(title,q,[Vector2(0,.04),Vector2(x1-x0,.04),Vector2(x1-x0,.48),Vector2(0,.48)])
	for e: Array in [[3,2],[2,1],[0,3]]: quad(title,[q[e[0]],q[e[1]],q[e[1]]+Vector3.DOWN*.08,q[e[0]]+Vector3.DOWN*.08],[Vector2(0,.02),Vector2(1,.02),Vector2(1,.10),Vector2(0,.10)])

# --- 돌담: 돌 하나하나가 줄눈보다 1~4 cm 튀어나온다
func wall(part: Dictionary) -> void:
	var title: String = ("qt_wall_" if preload("res://pixel/Quiet.gd").on() else "mw_wall_")+part.name      # 한적한 자리 시험은 조금 다듬은 네모 돌
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://pixel/art/%s.json"%title))
	var line: Array = part.line
	var s: Array = d.s
	var foot := func(x: float,u: float) -> float: return remap(u,0.,s[-1],part.foot[0],part.foot[1]) if "foot" in part else road(x)-.4
	var way := Vector2(line[0][1]-line[-1][1],line[-1][0]-line[0][0]).normalized()
	ahead = Vector3(way.x,0.,way.y)
	var spot := func(u: float,y: float,out: float) -> Vector3:
		for i in s.size()-1:
			if u<=s[i+1] or i==s.size()-2:
				var a := Vector2(line[i][0],line[i][1])
				var b := Vector2(line[i+1][0],line[i+1][1])
				var o := a.lerp(b,(u-s[i])/(s[i+1]-s[i]))
				var n := Vector2(a.y-b.y,b.x-a.x).normalized()
				o += n*out
				return Vector3(o.x,y,o.y)
		return Vector3.ZERO
	var uv := func(p: Array) -> Vector2: return Vector2(p[0],d.high-p[1])
	for i in s.size()-1:      # 줄눈
		var n := ceili((s[i+1]-s[i])/.6)
		for j in n:
			var a := lerpf(s[i],s[i+1],float(j)/n)
			var b := lerpf(s[i],s[i+1],float(j+1)/n)
			var x0: float = lerpf(line[i][0],line[i+1][0],float(j)/n)
			var x1: float = lerpf(line[i][0],line[i+1][0],float(j+1)/n)
			var t0: float = lerpf(line[i][2],line[i+1][2],float(j)/n)
			var t1: float = lerpf(line[i][2],line[i+1][2],float(j+1)/n)
			var r0: float = foot.call(x0,a)
			var r1: float = foot.call(x1,b)
			quad(title,[spot.call(a,t0,0.),spot.call(b,t1,0.),spot.call(b,r1,0.),spot.call(a,r0,0.)],[uv.call([a,t0]),uv.call([b,t1]),uv.call([b,r1]),uv.call([a,r0])])
			# 위 끝의 시멘트 마감. 살짝 내밀어 돌에 그늘을 떨군다
			var c := [spot.call(a,t0,.055),spot.call(b,t1,.055),spot.call(b,t1-.11,.055),spot.call(a,t0-.11,.055)]
			quad("mw_cope",c,[Vector2(a,.0),Vector2(b,.0),Vector2(b,.11),Vector2(a,.11)])
			quad("mw_cope",[spot.call(a,t0,-.24),spot.call(b,t1,-.24),c[1],c[0]],[Vector2(a,.2),Vector2(b,.2),Vector2(b,.49),Vector2(a,.49)])
			quad("mw_cope",[c[3],c[2],spot.call(b,t1-.11,0.),spot.call(a,t0-.11,0.)],[Vector2(a,.4),Vector2(b,.4),Vector2(b,.45),Vector2(a,.45)])
	for e: Array in [[0,-1.],[s.size()-1,1.]]:      # 토막의 옆 끝
		var o: float = s[e[0]]
		var t: float = line[e[0]][2]
		var r: float = foot.call(line[e[0]][0],o)
		var q := [spot.call(o,t,.05),spot.call(o,t,-.6),spot.call(o,r,-.6),spot.call(o,r,.05)]
		if e[1]<0.: q = [q[1],q[0],q[3],q[2]]
		quad(title,q,[Vector2(1.,.1),Vector2(1.65,.1),Vector2(1.65,t-r+.1),Vector2(1.,t-r+.1)])
	for stone: Array in d.stones:
		var ring: Array = stone[1]
		var mid := Vector2.ZERO
		for p: Array in ring: mid += Vector2(p[0],p[1])/ring.size()
		var inner := []
		for p: Array in ring:
			var e := Vector2(p[0],p[1])-mid
			var q: Vector2 = mid+e*maxf(.4,1.-.024/maxf(e.length(),.03))
			inner.append([q.x,q.y])
		var high: float = stone[0]
		for i in range(1,ring.size()-1): _tri(title,[spot.call(inner[0][0],inner[0][1],high),spot.call(inner[i][0],inner[i][1],high),spot.call(inner[i+1][0],inner[i+1][1],high)],[uv.call(inner[0]),uv.call(inner[i]),uv.call(inner[i+1])])
		for i in ring.size():
			var a: Array = ring[i]
			var b: Array = ring[(i+1)%ring.size()]
			var p: Array = inner[i]
			var q: Array = inner[(i+1)%ring.size()]
			var v := [spot.call(p[0],p[1],high),spot.call(q[0],q[1],high),spot.call(b[0],b[1],.0),spot.call(a[0],a[1],.0)]
			var t := [uv.call(p),uv.call(q),uv.call(b),uv.call(a)]
			_tri(title,[v[0],v[1],v[2]],[t[0],t[1],t[2]])
			_tri(title,[v[0],v[2],v[3]],[t[0],t[2],t[3]])
	for h: Array in part.get("holes",[]):      # 물 빠지는 토관
		var o: float = remap(h[0],line[0][0],line[-1][0],0.,s[-1])
		var c: Vector3 = spot.call(o,h[1],0.)
		var out: Vector3 = (spot.call(o,h[1],1.)-c).normalized()
		tube("ot_pot_clay",c-out*.05,c+out*.075,.045)
		tube("cf_iron",c+out*.02,c+out*.077,.033)

var ahead := Vector3.BACK      # 지금 쌓는 담이 보는 쪽
var wound := false      # 참이면 돌의 세모를 앞면으로 돌려 감는다. 볕을 마주 받는 담은 이래야 돌이 밝아진다
func _tri(title: String,v: Array,t: Array) -> void:
	var n: Vector3 = (v[1]-v[0]).cross(v[2]-v[0]).normalized()
	if n.dot(ahead)<0. and absf(n.y)<.9: n = -n
	if wound and n.dot((v[1]-v[0]).cross(v[2]-v[0]))>0.:
		v = [v[0],v[2],v[1]]
		t = [t[0],t[2],t[1]]
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = town.bins[title]
	var r := Vector3.UP.cross(n).normalized() if absf(n.y)<.98 else Vector3.RIGHT
	for i in 3:
		tool.set_normal(n)
		tool.set_tangent(Plane(r,1. if n.cross(r).dot(Vector3.DOWN)>0. else -1.))
		tool.set_uv((t[i] as Vector2)/town.extent(title))
		tool.add_vertex(v[i])

# 둥근 관. 그림은 길이를 따라 흐른다
func tube(title: String,a: Vector3,b: Vector3,r: float,n := 8,slip := 0.) -> void:
	var l := (b-a).normalized()
	var x := l.cross(Vector3.UP if absf(l.y)<.9 else Vector3.RIGHT).normalized()
	var y := x.cross(l).normalized()
	var long := a.distance_to(b)
	for i in n:
		var p := (x*cos(TAU*i/n)+y*sin(TAU*i/n))*r
		var q := (x*cos(TAU*(i+1)/n)+y*sin(TAU*(i+1)/n))*r
		var w := TAU*r/n
		quad(title,[a+q,b+q,b+p,a+p],[Vector2(slip,w*(i+1)),Vector2(slip+long,w*(i+1)),Vector2(slip+long,w*i),Vector2(slip,w*i)])
	for e: Array in [[a,-1.],[b,1.]]:
		for i in range(1,n-1):
			var c := func(k: int) -> Vector3: return e[0]+(x*cos(TAU*k/n)+y*sin(TAU*k/n))*r
			kit._tri(title,[c.call(0),c.call(i),c.call(i+1)],[Vector2(0,0),Vector2(r,0),Vector2(r,r)],l*e[1])

# 담 뒤의 땅: 마당과 빈터
func banks() -> void:
	# 하숙집 마당은 평평한 흙과 시멘트, 그 동쪽은 풀 비탈
	var land := func(title: String,rows: Array) -> void:
		for i in rows.size()-1:
			var a: Array = rows[i]
			var b: Array = rows[i+1]
			quad(title,[Vector3(a[0],a[3],a[2]),Vector3(b[0],b[3],b[2]),Vector3(b[0],b[4],b[1]),Vector3(a[0],a[4],a[1])],[Vector2(a[0]-W,a[2]+80.),Vector2(b[0]-W,b[2]+80.),Vector2(b[0]-W,b[1]+80.),Vector2(a[0]-W,a[1]+80.)])
	var at := func(x: float,back: float,y0: float,y1: float) -> Array: return [x,hill(x)-.2,back,y0,y1]
	var yard := []
	for x: float in [-91.7,-89.7,-87.,-83.,-80.,-77.,-74.95]: yard.append([x,hill(x)-.2 if x>-89.9 else hill(x)+.02,-76.6,18.0,18.0 if x>-89.9 else road(x)])
	land.call("mw_yard",yard)
	var wild := []
	for x: float in [-74.95,-74.,-72.,-71.,-70.,-69.,-68.,-67.79]: wild.append(at.call(x,-76.6,18.0,along(data().walls[3].line,x,2)-.03))
	land.call("vg_grass",wild)
	if E>-67.:      # 두부 가게 건너편 담 위의 풀밭
		var far := []
		for k: Array in [[-67.79,18.1],[-66.6,18.0],[-65.76,17.5],[-64.91,17.05],[-64.07,16.6],[-63.31,16.2],[-60.9,16.08]]: far.append(at.call(k[0],-73.3,k[1],along(data().east.wall.line,k[0],2)-.03))
		land.call("vg_grass",far)
	land.call("hu_conc",[at.call(W,-76.6,20.8,20.8),at.call(-102.1,-76.6,20.8,20.8)])
	land.call("hu_conc",[at.call(-100.6,-76.6,19.6,19.6),at.call(-91.7,-76.6,19.6,19.55)])
	# 두 집 사이의 막다른 돌계단
	for i in 7:
		var y := road(-101.35)+.06+i*.235
		var z := hill(-101.35)-.05-i*.40
		kit.zero = Vector3.ZERO
		kit.right = Vector3.RIGHT
		kit.deep = Vector3.FORWARD
		kit.box("mw_cope",-102.1,-100.6,y-.6,y+.17,-z,-z+(.46 if i<6 else 4.))
	# 아래 마당: 목욕탕 터
	quad("vg_slab",[Vector3(-86.4,13.4,-70.3),Vector3(-67.79,13.4,-70.3),Vector3(-67.79,13.4,-60.4),Vector3(-86.4,13.4,-60.4)],[Vector2(0,0),Vector2(18,0),Vector2(18,10),Vector2(0,10)])

const DOORS := [[-87.5,-86.45],[-99.2,-93.6],[-111.45,-110.05]]      # 한적한 자리: 라디오집의 널 마루, 판화 작업실의 문
func gates() -> Array: return DOORS+[BATH] if town.quiet else GATES

func rails() -> void:
	# 기둥 사이 2 m 안팎. 두 줄. 이음매와 밑동에 녹
	var ends := [W+.06]
	for g: Array in DOORS if town.quiet else GATES:
		ends.append(g[0])
		ends.append(g[1])
	ends.append(BATH[0] if town.quiet else E-.04)
	ends.sort()
	for k in range(0,ends.size(),2):
		var a: float = ends[k]
		var b: float = ends[k+1]
		var n := maxi(1,roundi((b-a)/2.))
		var tops := []
		for i in n+1:
			var x := lerpf(a,b,float(i)/n)
			var o := Vector3(x,road(x)+.13,sea(x)+.10)
			tops.append(o)
			tube("mw_pipe",o,o+Vector3.UP*.86,.030,8,fmod(i*.71,3.))
			kit.turn("mw_rust",o+Vector3.DOWN*.02,[[.17,.0315],[.045,.0315],[.045,.055],[.0,.058]],8)
			kit.turn("mw_pipe",o+Vector3.UP*.86,[[.022,.0],[.012,.022],[.0,.030]],8)
		for y: float in [.40,.78]:
			for i in n:
				var p: Vector3 = tops[i]+Vector3.UP*y
				var q: Vector3 = tops[i+1]+Vector3.UP*y
				tube("mw_pipe",p,q,.0215,8,fmod(i*1.37+y,2.))
				if i%2==0: tube("mw_rust",p.lerp(q,.5-.045/p.distance_to(q)),p.lerp(q,.5+.045/p.distance_to(q)),.0265,8)      # 두 칸마다 관을 이은 자리
				for e: Vector3 in [p,q]: tube("mw_rust",e-(q-p).normalized()*.045,e+(q-p).normalized()*.045,.0245,8,.05)

func extras() -> void:
	slab(-98.55,-97.35)
	slab(-91.4,-90.1)
	slab(-102.05,-100.65)
	green()
	things()

# 풀 한 포기를 엇갈린 그림 두 장으로 세운다. 앞뒤가 다 보인다
func tuft(title: String,o: Vector3,wide: float,high: float,turn: float) -> void:
	for a: float in [turn,turn+1.45]:
		var x := Vector3(cos(a),0,sin(a))*wide*.5
		var up := Vector3.UP*high
		var full: Vector2 = town.extent(title)
		for s: float in [1.,-1.]: quad(title,[o-x*s+up,o+x*s+up,o+x*s,o-x*s],[Vector2(0,0),Vector2(full.x,0),full,Vector2(0,full.y)])

# 풀은 흙이 고이는 데서만 난다: 담 위 마감의 이음, 물 빠지는 토관, 길의 이음이 턱과 만나는 자리, 그리고 풀 비탈
func green() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 7044
	var x := W+1.7
	while x<minf(E,-60.9):
		if not gates().any(func(g: Array) -> bool: return x>g[0]-.2 and x<g[1]+.2):
			for i in 1+dice.randi()%3: tuft("mw_weed%d"%(dice.randi()%4),Vector3(x+dice.randfn()*.10,road(x),sea(x)-.015),dice.randf_range(.14,.30),dice.randf_range(.07,.20),dice.randf()*3.)
		x += 3.6
	for part: Dictionary in data().walls:
		for h: Array in part.get("holes",[]):
			for i in 2: tuft("mw_weed%d"%(i*3),Vector3(h[0]+dice.randfn()*.05,h[1]-.10,hill(h[0])+.05),.22,.16,dice.randf()*3.)
	# 돌판 위쪽(물이 흘러오는 쪽)에는 흙이 걸려 풀이 모인다
	for x0: float in [-98.62,-91.5,-102.15]:
		for i in 7: tuft("mw_weed%d"%(dice.randi()%4),Vector3(x0-dice.randf()*.5,road(x0)-DEEP,hill(x0)+dice.randf_range(.04,.26)),.30,dice.randf_range(.2,.38),dice.randf()*3.)
	# 풀 비탈. 담이 낮아지는 까닭이다: 뒤가 마당이 아니라 자연 비탈이라 낮은 담으로 흙만 막았다
	for i in 240:
		var u := dice.randf_range(-74.8,-67.91)
		var t := dice.randf()
		var low: float = along(data().walls[3].line,u,2)-.03
		var z := lerpf(hill(u)-.24,-76.5,t)
		var dry := dice.randf()<.35
		tuft("sl_dry" if dry else "sl_lush",Vector3(u,lerpf(low,18.,t)-.04,z),dice.randf_range(.5,.9),dice.randf_range(.22,.50)*(.7 if t<.08 else 1.),dice.randf()*3.)
	if E>-67.:
		for i in 150:
			var u := dice.randf_range(-67.6,-60.95)
			var t := dice.randf()
			tuft("sl_dry" if dice.randf()<.3 else "sl_lush",Vector3(u,along(data().east.wall.line,u,2)-.05,lerpf(hill(u)-.24,-73.2,t)),dice.randf_range(.5,.9),dice.randf_range(.2,.45)*(.7 if t<.15 else 1.),dice.randf()*3.)
	camellia(Vector3(-70.5,16.7,-74.2),dice)

# 담 너머로 가지를 내민 동백 한 그루와 그 밑에 떨어진 꽃
func camellia(o: Vector3,dice: RandomNumberGenerator) -> void:
	var tips := []
	for i in 7:
		var a := TAU*i/7.+dice.randfn()*.2
		var m := o+Vector3(cos(a)*.25,.75+dice.randf()*.3,sin(a)*.25)
		var e := m+Vector3(cos(a)*dice.randf_range(.45,.75),dice.randf_range(.25,.75),sin(a)*dice.randf_range(.45,.75))
		tube("cf_beam",o+Vector3(cos(a),0,sin(a))*.05,m,.032,6)
		tube("cf_beam",m,e,.018,5)
		tips.append(m.lerp(e,.5))
		tips.append(e)
	tips.append(o+Vector3.UP*1.7)
	for c: Vector3 in tips:
		for i in 95:
			var n := Vector3(dice.randfn(),dice.randfn(),dice.randfn()).normalized()
			var p := c+n*Vector3(.42,.34,.42)*pow(dice.randf(),.4)
			var out := (n+Vector3.UP*.3).normalized()
			var y := out.cross(Vector3(dice.randfn(),dice.randfn(),dice.randfn())).normalized()
			var x := out.cross(y).normalized()*.045
			y *= .075
			quad("ot_leaf_camellia",[p-x+y,p+x+y,p+x-y,p-x-y],[Vector2(0,0),Vector2(.066,0),Vector2(.066,.108),Vector2(0,.108)])
		for i in 2:
			var n := Vector3(dice.randfn(),dice.randfn()+.3,dice.randfn()+.6).normalized()
			bloom(c+n*.40,n,.05)
	for i in 34:      # 떨어진 꽃은 길의 낮은 쪽과 도랑으로 모인다
		var x := -70.6+dice.randfn()*.8
		var d := absf(dice.randfn())*.75
		bloom(Vector3(x,road(x)+(.012 if d>DITCH else -DEEP+.02),hill(x)+d+.02),Vector3(dice.randfn()*.12,1.,dice.randfn()*.12).normalized(),.036)

func bloom(o: Vector3,n: Vector3,r: float) -> void:
	var x := n.cross(Vector3(.3,.2,.9)).normalized()*r
	var y := n.cross(x).normalized()*r
	var full: Vector2 = town.extent("ot_fl_camellia")
	quad("ot_fl_camellia",[o-x-y,o+x-y,o+x+y,o-x+y],[Vector2(0,0),Vector2(full.x,0),full,Vector2(0,full.y)])

# 놓인 물건. 모두 그 자리에서 쓰는 것이다
func things() -> void:
	# 할머니가 아침마다 도랑을 쓰는 대나무 비와 양동이: 돌판 옆 난간에
	var by := -100.4 if town.quiet else -97.      # 한적한 자리에서는 라디오집 창 앞을 비운다
	var o := Vector3(by,road(by),sea(by)-.10)
	tube("sl_dry",o+Vector3(.02,.02,-.16),o+Vector3(.02,.42,-.03),.045,7)
	tube("of_plank",o+Vector3(.02,.30,-.07),o+Vector3(.06,1.42,.10),.014,6)
	kit.turn("sl_grey",o+Vector3(-.42,0.,-.12),[[.26,.0],[.03,.09],[.03,.13],[.27,.15],[.27,.155],[.0,.11]],12)
	# 가스통 두 개. 배달하는 이가 내려놓기 쉬운 길 쪽 벽
	var g := Vector3(-72.95,18.0,-77.62)
	for i in (0 if town.quiet else 2):      # 한적한 자리의 것은 부엌 앞에 있다(QuietHome.gd)
		var q := g+Vector3(-i*.42,0,i*.085)
		kit.turn("sl_grey",q,[[1.22,.0],[1.22,.10],[1.10,.11],[1.06,.15],[.98,.18],[.06,.18],[.0,.15]],12)
		kit.turn("cf_brass",q,[[1.32,.0],[1.32,.03],[1.2,.03]],8)
	# 모래주머니 셋: 가장 낮은 자리, 비가 오면 도랑이 넘친다
	for i in (0 if town.quiet else 3):
		var x := -73.1+i*.44
		kit.zero = Vector3(x,road(x),sea(x)-.17)
		kit.turn("mw_yard",kit.zero+Vector3.UP*.0,[[.15,.0],[.14,.10],[.09,.19],[.03,.20],[.0,.17]],10)
