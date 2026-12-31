extends RefCounted
# 벽에 붙는 것들을 짓는 연장. 어느 집에서나 쓴다. 자리는 그 벽의 좌표로 준다:
# u 는 마주 보고 오른쪽, y 는 위, d 는 벽 안쪽(-는 길 쪽). 모두 미터이고 크기를 받아 짓는다.
var plaza: RefCounted      # Plaza.gd 의 quad 를 빌린다
var town: Control
var zero: Vector3
var right: Vector3
var deep: Vector3
var count := 0

func at(plaza_in: RefCounted,zero_in: Vector3,right_in: Vector3) -> RefCounted:
	plaza = plaza_in
	town = plaza.town
	zero = zero_in
	right = right_in
	deep = Vector3.UP.cross(right_in)
	return self

func on(town_in: Control) -> RefCounted:      # 벽 없이 기둥이나 울타리만 세울 때
	town = town_in
	right = Vector3.RIGHT
	return self

func p(u: float,y: float,d: float) -> Vector3: return zero+right*u+Vector3.UP*y+deep*d

# 네 귀(왼쪽 위부터 시계 방향)와 미터로 준 그림 자리
func quad(title: String,v: Array,uv: Array) -> void:
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = town.bins[title]
	var whole: Vector2 = town.extent(title)
	var r: Vector3 = ((v[1] as Vector3)-v[0]).normalized()
	var d: Vector3 = ((v[3] as Vector3)-v[0]).normalized()
	var n := r.cross(-d).normalized()
	for k: int in [0,1,2,0,2,3]:
		tool.set_normal(n)
		tool.set_tangent(Plane(r,1. if n.cross(r).dot(d)>0. else -1.))
		tool.set_uv((uv[k] as Vector2)/whole)
		tool.add_vertex(v[k])

# a 에서 b 로 놓은 각재. 나뭇결은 길이를 따라 흐른다. wide 는 벽 방향 두께, thick 은 깊이 방향 두께
func beam(title: String,a: Vector3,b: Vector3,wide: float,thick: float) -> void:
	count += 1
	var slip := Vector2(fmod(count*.737,3.),fmod(count*.193,.5))
	var l := (b-a).normalized()
	var w := deep.cross(l)
	if w.length()<.01: w = right
	w = w.normalized()
	var t := l.cross(w).normalized()
	var long := a.distance_to(b)
	for side: Array in [[w,wide,thick],[-w,wide,thick],[t,thick,wide],[-t,thick,wide]]:
		var n: Vector3 = side[0]
		var up := n.cross(l)*float(side[2])*.5
		var o := n*float(side[1])*.5
		quad(title,[a+o+up,b+o+up,b+o-up,a+o-up],[slip,slip+Vector2(long,0),slip+Vector2(long,side[2]),slip+Vector2(0,side[2])])
	for tip: Array in [[b,l],[a,-l]]:
		var up := (tip[1] as Vector3).cross(w)*thick*.5
		var x := w*wide*.5
		quad(title,[tip[0]-x+up,tip[0]+x+up,tip[0]+x-up,tip[0]-x-up],[slip,slip+Vector2(wide,0),slip+Vector2(wide,thick),slip+Vector2(0,thick)])

# 반듯한 상자. 가장 긴 쪽으로 결이 흐른다
func box(title: String,u0: float,u1: float,y0: float,y1: float,d0: float,d1: float) -> void:
	var m := p((u0+u1)*.5,(y0+y1)*.5,(d0+d1)*.5)
	var s := Vector3(u1-u0,y1-y0,d1-d0)
	if s.y>=s.x and s.y>=s.z: beam(title,m-Vector3.UP*s.y*.5,m+Vector3.UP*s.y*.5,s.x,s.z)
	elif s.x>=s.z: beam(title,m-right*s.x*.5,m+right*s.x*.5,s.y,s.z)
	else: beam(title,m-deep*s.z*.5,m+deep*s.z*.5,s.x,s.y)

# 벽과 나란한 볼록한 면. ring 은 (u, y) 를 왼쪽 위부터 시계 방향으로. 그림은 (0, high) 를 왼쪽 위로 깐다
func slab(title: String,ring: Array,d: float,high: float) -> void:
	for i in range(1,ring.size()-1):
		var q: Array = [ring[0],ring[i],ring[i+1]]
		var v := q.map(func(e: Vector2) -> Vector3: return p(e.x,e.y,d))
		var t := q.map(func(e: Vector2) -> Vector2: return Vector2(e.x,high-e.y))
		_tri(title,v,t,-deep)

func _tri(title: String,v: Array,t: Array,n: Vector3) -> void:
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = town.bins[title]
	for i in 3:
		tool.set_normal(n)
		tool.set_tangent(Plane(right,1. if n.cross(right).dot(Vector3.DOWN)>0. else -1.))
		tool.set_uv((t[i] as Vector2)/town.extent(title))
		tool.add_vertex(v[i])

# 볼록한 판을 d0 에서 d1 까지 두껍게 뽑은 것. ring 은 slab 과 같다. 옆면은 edge 그림으로
func prism(title: String,ring: Array,d0: float,d1: float,high: float,edge := "") -> void:
	slab(title,ring,d0,high)
	for i in ring.size():
		var a: Vector2 = ring[i]
		var b: Vector2 = ring[(i+1)%ring.size()]
		var w := a.distance_to(b)
		quad(edge if edge else title,[p(b.x,b.y,d0),p(a.x,a.y,d0),p(a.x,a.y,d1),p(b.x,b.y,d1)],[Vector2(0,0),Vector2(w,0),Vector2(w,d1-d0),Vector2(0,d1-d0)])

# 네모 구멍을 낸 벽. holes 는 Rect2(u, y, 폭, 높이)
func punched(title: String,u0: float,u1: float,y0: float,y1: float,d: float,holes: Array,high: float) -> void:
	var xs := [u0,u1]
	for h: Rect2 in holes: xs.append_array([h.position.x,h.end.x])
	xs.sort()
	for i in xs.size()-1:
		var a: float = xs[i]
		var b: float = xs[i+1]
		if b-a<.001: continue
		var cuts: Array = holes.filter(func(h: Rect2) -> bool: return h.position.x<b-.001 and h.end.x>a+.001)
		cuts.sort_custom(func(e: Rect2,f: Rect2) -> bool: return e.position.y<f.position.y)
		var y := y0
		for h: Rect2 in cuts:
			if h.position.y-y>.001: slab(title,[Vector2(a,h.position.y),Vector2(b,h.position.y),Vector2(b,y),Vector2(a,y)],d,high)
			y = h.end.y
		if y1-y>.001: slab(title,[Vector2(a,y1),Vector2(b,y1),Vector2(b,y),Vector2(a,y)],d,high)

# 바닥이나 천장
func flat(title: String,u0: float,u1: float,d0: float,d1: float,y: float,down := false) -> void:
	var q := [p(u0,y,d1),p(u1,y,d1),p(u1,y,d0),p(u0,y,d0)]
	if down: q = [q[1],q[0],q[3],q[2]]
	quad(title,q,[Vector2(u0,-d1),Vector2(u1,-d1),Vector2(u1,-d0),Vector2(u0,-d0)])

# 옆벽. face 가 1 이면 오른쪽을 본다
func flank(title: String,u: float,y0: float,y1: float,d0: float,d1: float,face: float) -> void:
	var a := d1 if face<0. else d0
	var b := d0 if face<0. else d1
	quad(title,[p(u,y1,b),p(u,y1,a),p(u,y0,a),p(u,y0,b)],[Vector2(b,0),Vector2(a,0),Vector2(a,y1-y0),Vector2(b,y1-y0)])

# 살을 나눈 창틀. n 은 가로세로 칸 수. 유리는 glass 로 따로 끼운다
func casing(title: String,h: Rect2,d: float,n: Vector2i,edge := .07,thick := .11,bar := .026) -> void:
	box(title,h.position.x,h.position.x+edge,h.position.y,h.end.y,d-thick*.5,d+thick*.5)
	box(title,h.end.x-edge,h.end.x,h.position.y,h.end.y,d-thick*.5,d+thick*.5)
	box(title,h.position.x+edge,h.end.x-edge,h.end.y-edge,h.end.y,d-thick*.5,d+thick*.5)
	box(title,h.position.x+edge,h.end.x-edge,h.position.y,h.position.y+edge,d-thick*.5,d+thick*.5)
	var inner := h.grow(-edge)
	for i in range(1,n.x):
		var u := inner.position.x+inner.size.x*i/n.x
		box(title,u-bar*.5,u+bar*.5,inner.position.y,inner.end.y,d-.024,d+.024)
	for j in range(1,n.y):
		var y := inner.position.y+inner.size.y*j/n.y
		box(title,inner.position.x,inner.end.x,y-bar*.5,y+bar*.5,d-.020,d+.020)

# 길 건너가 비치는 유리. ring 은 (u, y) 볼록한 모양
func glass(ring: Array,d: float,parent: Node3D,veil := 1.) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,ring.size()-1):
		for q: Vector2 in [ring[0],ring[i],ring[i+1]]:
			tool.set_normal(-deep)
			tool.add_vertex(p(q.x,q.y,d))
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = 1
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/sheen.gdshader")
	mat.set_shader_parameter("across",town.skin("yo_across").get_shader_parameter("art"))
	mat.set_shader_parameter("out_way",-deep)
	mat.set_shader_parameter("veil",veil)
	node.material_override = mat
	parent.add_child(node)

# 둥글게 돌린 것. rings 는 [높이, 반지름] 을 위에서부터
func turn(title: String,o: Vector3,rings: Array,n := 14) -> void:
	for j in rings.size()-1:
		var hi: Array = rings[j]
		var lo: Array = rings[j+1]
		for i in n:
			var a := Vector3(sin(TAU*i/n),0,cos(TAU*i/n))
			var b := Vector3(sin(TAU*(i+1)/n),0,cos(TAU*(i+1)/n))
			var v := [o+a*hi[1]+Vector3.UP*hi[0],o+b*hi[1]+Vector3.UP*hi[0],o+b*lo[1]+Vector3.UP*lo[0],o+a*lo[1]+Vector3.UP*lo[0]]
			var t := [Vector2(i*.12,-hi[0]),Vector2(i*.12+.12,-hi[0]),Vector2(i*.12+.12,-lo[0]),Vector2(i*.12,-lo[0])]
			var m := (a+b).normalized()
			_tri(title,[v[0],v[1],v[2]],[t[0],t[1],t[2]],m)
			_tri(title,[v[0],v[2],v[3]],[t[0],t[2],t[3]],m)

# 그림 한 장(찻잔, 병)을 세운다. 길을 보고 선다
func card(title: String,u: float,y: float,d: float) -> void:
	var s: Vector2 = town.extent(title)
	town.face(title,p(u-s.x*.5,y+s.y,d),right,Vector3.DOWN,s)

# 시멘트 전봇대. 위로 갈수록 가늘고 쇠띠가 감긴다. can 이면 변압기 통을 단다. way 는 전선이 가는 방향(라디안)
func post(o: Vector3,high: float,way: float,can := false) -> void:
	turn("vg_pole",o,[[high,.0],[high,.095],[high*.5,.125],[-.4,.150]],10)
	for y: float in [2.5,high*.55,high-1.6]: turn("cf_iron",o+Vector3.UP*y,[[.035,.12],[.035,.146],[.0,.146],[.0,.12]],10)
	var x := Basis(Vector3.UP,way).x
	for y: float in [high-.30,high-.95]: town.crate("hu_post","hu_post",o+Vector3.UP*y,.09,way,true,Vector2(1.5,.09))
	for i in 7: town.crate("cf_iron","cf_iron",o+Vector3.UP*(2.9+i*.45)+x*(.2 if i%2 else -.2),.022,way,true,Vector2(.18,.022))
	if can: turn("vg_pole",o+Vector3.UP*(high-2.3)+x*.36,[[.74,.0],[.74,.19],[.70,.21],[.04,.21],[.0,.19],[.0,.0]],12)

# 철길 가의 흰 울타리. ps 는 밑동을 따라가는 점들
func fence(title: String,ps: Array,high := .92,gap := 2.2) -> void:
	for i in ps.size()-1:
		var a: Vector3 = ps[i]
		var b: Vector3 = ps[i+1]
		var n := maxi(1,roundi(a.distance_to(b)/gap))
		for j in n: town.crate(title,title,a.lerp(b,float(j)/n)+Vector3.DOWN*.25,.11,atan2(-(b-a).z,(b-a).x),true,Vector2(.11,high+.25))
		for y: float in [high*.50,high*.88]:
			var way := atan2(-(b-a).z,(b-a).x)
			var x := (b-a).normalized()
			for f: float in [-1.,1.]: town.face(title,(a if f>0. else b)+Vector3.UP*(y+.05)+Basis(Vector3.UP,way).z*.03*f,x*f,Vector3.DOWN,Vector2(a.distance_to(b),.10))
			var z := Basis(Vector3.UP,way).z
			town.face(title,a+Vector3.UP*(y+.05)-z*.03,x,z,Vector2(a.distance_to(b),.06))

# 길턱. 길 쪽(z 가 큰 쪽)으로 옆면이 보인다
func curb(title: String,ps: Array,high := .16,wide := .18) -> void:
	for i in ps.size()-1:
		var a: Vector3 = ps[i]
		var b: Vector3 = ps[i+1]
		var x := (b-a).normalized()
		var z := x.cross(Vector3.UP).normalized()
		town.face(title,a+Vector3.UP*high,x,Vector3.DOWN,Vector2(a.distance_to(b),high+.12))
		town.face(title,a+Vector3.UP*high-z*wide,x,z,Vector2(a.distance_to(b),wide))

# --- 길가에 서는 것들(그림은 own/wayside.py). o 는 발밑, way 는 앞면이 보는 쪽(라디안, 0 이면 +z) ---

func stand(o: Vector3,way: float) -> void:
	zero = o
	right = Basis(Vector3.UP,way).x
	deep = -Basis(Vector3.UP,way).z

func pipe(title: String,u: float,d: float,y0: float,y1: float,r: float) -> void:
	turn(title,p(u,0.,d),[[y1,.0],[y1,r],[y0,r]],8)

# 벽과 나란한 둥근 판
func turn_flat(title: String,u: float,y: float,d: float,r: float) -> void:
	var ring := []
	for i in 16: ring.append(Vector2(u-cos(TAU*i/16.)*r,y+sin(TAU*i/16.)*r))
	slab(title,ring,d,y+r)

# 앞뒤가 있는 얇은 판. 뒤는 맨 쇠
func plate(title: String,y: float,d := -.04,size_in := 1.) -> void:
	var s: Vector2 = town.extent(title)*size_in
	town.face(title,p(-s.x*.5,y+s.y,d),right,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)

# 정지 표지: 흰 기둥 위의 붉은 역삼각형
func halt(o: Vector3,way: float) -> void:
	stand(o,way)
	pipe("pz_ivory",0.,0.,-.2,2.62,.032)
	plate("wy_halt",1.92)
	var back := [Vector2(-.38,2.62),Vector2(.38,2.62),Vector2(.0,1.95)]      # 뒷면
	_tri("rl_crown",[p(back[1].x,back[1].y,-.034),p(back[0].x,back[0].y,-.034),p(back[2].x,back[2].y,-.034)],[Vector2(0,0),Vector2(.7,0),Vector2(.35,.6)],deep)

# 버스 정류장 표지: 무거운 받침, 둥근 붉은 머리, 시간표
func busstop(o: Vector3,way: float) -> void:
	stand(o,way)
	turn("hu_conc",o,[[.16,.0],[.16,.20],[.0,.25]],12)
	pipe("pz_ivory",0.,.03,.0,2.15,.028)
	box("pz_ivory",-.25,.25,.72,1.80,-.03,.012)
	plate("wy_times",.73,-.036)
	plate("wy_bus",1.84,-.036)

# 등받이 있는 나무 벤치. 널은 조금씩 벌어져 있다
func bench(o: Vector3,way: float,long := 1.8,title := "wy_pink") -> void:
	stand(o,way)
	for u: float in [-long*.5+.12,0.,long*.5-.12]:
		box("rl_steel",u-.022,u+.022,-.05,.42,-.20,-.16)
		beam("rl_steel",p(u,-.05,.17),p(u,.84,.25),.044,.044)
		box("rl_steel",u-.022,u+.022,.385,.42,-.20,.20)
	for i in 4: box(title,-long*.5,long*.5,.42,.45,-.22+i*.108,-.13+i*.108)
	for i in 3: box(title,-long*.5,long*.5,.52+i*.115,.615+i*.115,.165+i*.012,.195+i*.012)

# 글자 없는 흰 판. 두 다리로 서거나 울타리에 걸린다
func board(o: Vector3,way: float,y := .62,title := "wy_board") -> void:
	stand(o,way)
	var s: Vector2 = town.extent(title)
	for u: float in [-s.x*.38,s.x*.38]: box("rl_steel",u-.018,u+.018,-.1,y+s.y-.05,.012,.048)
	box("pz_ivory",-s.x*.5,s.x*.5,y,y+s.y,-.012,.012)
	plate(title,y,-.018)
