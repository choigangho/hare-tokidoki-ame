extends "res://world/buildings/Shop.gd"
## 공원과 LN010을 잇는 샛길. B2300 현관은 왼쪽, B2307의 유리 진열장은 오른쪽.
const AREA := Rect2(12.,-12.5,26.,19.)
const ENTRY := Vector3(16.85,3.275,2.71)
const ALONG := Vector3(.8950264,0,-.4460132)
const RIGHT := Vector3(.4460132,0,.8950264)
const LANE := [ENTRY-ALONG*1.79,ENTRY,Vector3(23.,3.275,-.36),
	Vector3(23.84,3.28,-.77),Vector3(24.8,3.288,-1.24),Vector3(25.63,3.29,-1.98),
	Vector3(26.35,3.312,-2.8),Vector3(27.1,3.362,-3.81),Vector3(27.79,3.39,-4.93),
	Vector3(28.38,3.41,-6.25),Vector3(28.66,3.424,-7.46),Vector3(28.68,3.45,-8.64),
	Vector3(28.68,3.45,-9.34),Vector3(28.68,3.44,-10.74)]
const ROAD := Vector3(28.68,3.44,-10.74)
const CONCRETE := "a49d8d"
const TRIM := "757269"
const BAR := "536f68"
const OAK := "775238"
const PILLARS := [Vector2(22.19,-5.23),Vector2(26.5,-5.23),Vector2(26.42,-7.72),Vector2(22.1,-7.72)]
const BEDS := [Vector2(19.37,27.69),Vector2(29.67,37.56)]
const PARK := [Vector2(-6.,4.),Vector2(-3.8,3.68),Vector2(.71,5.49),Vector2(4.6,6.23),Vector2(8.6,6.34),Vector2(11.9,5.2),Vector2(14.34,3.96)]
var concrete: Texture2D

static func floor_at(p: Vector2,ground: float) -> float:
	if p.x>=21.96 and p.x<26.73 and p.y> -7.94 and p.y< -4.98:
		return 3.406
	for end: Vector3 in [LANE[0],ROAD]:
		var axis := ALONG if end==LANE[0] else Vector3.BACK
		var d := Vector3(p.x,0,p.y)-end
		var t := d.dot(axis)
		if t>= -1.02 and t<0. and absf(d.dot(axis.cross(Vector3.UP)))<.79:
			var rise := .154 if end==LANE[0] else .178
			return end.y-rise*(2. if t< -.68 else (1. if t< -.34 else 0.))
	var best := .82*.82
	for i in range(1,LANE.size()):
		var a: Vector3 = LANE[i-1]
		var b: Vector3 = LANE[i]
		if p.x<a.x-.82 or p.x>b.x+.82:
			continue
		var u := Vector2(b.x-a.x,b.z-a.z)
		var delta := p-Vector2(a.x,a.z)
		var t := clampf(delta.dot(u)/u.length_squared(),0.,1.)
		var gap := (delta-u*t).length_squared()
		if gap<best and (i!=1 or delta.dot(u)>=0.) and (i!=LANE.size()-1 or delta.dot(u)<=u.length_squared()):
			ground = lerpf(a.y,b.y,t)
			best = gap
	return ground

static func blocked(p: Vector2) -> bool:
	if p.y> -11.61 and p.y< -10.57:
		for bed: Vector2 in BEDS:
			if p.x>bed.x-.19 and p.x<bed.y+.19:
				return true
	for post: Vector2 in PILLARS:
		if p.distance_squared_to(post)<.32*.32:
			return true
	if absf(p.x-22.18)<.258 and p.y> -7.78 and p.y< -5.21:
		return true
	if p.x>22. and p.x<26.55 and p.y> -7.68 and p.y< -6.77:
		return true
	var d := Vector3(p.x,0,p.y)-ENTRY
	var t := d.dot(ALONG)
	var side := d.dot(RIGHT)
	if t> -1.15 and t<4.61 and side>.96 and side<1.91:
		return true
	if t> -3.01 and t< -.87 and absf(absf(side)-.84)<.214:
		return true
	return absf(absf(p.x-ROAD.x)-.84)<.214 and p.y> -12. and p.y< -9.76

func part_material(tint: String) -> Material:
	if tint==OAK and timber:
		return joinery(tint)
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==CONCRETE and concrete:
		mat.albedo_texture = concrete
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.albedo_color *= Color(1.38,1.38,1.38)
	return mat

func build(cover: Array,cement: Texture2D,wood: Texture2D) -> Array:
	concrete = cement
	timber = wood
	var plants := []
	steps(LANE[0],ALONG,.154)
	steps(ROAD,Vector3.BACK,.178)
	pave()
	shelter(cover,plants)
	gardens(plants)
	var shop := preload("res://world/districts/west/ChimeWindow.gd").new()
	add_child(shop)
	shop.build(wood)
	finish_parts()
	return plants

func steps(end: Vector3,axis: Vector3,rise: float) -> void:
	var side := axis.cross(Vector3.UP)
	var frame := Basis(axis,Vector3.UP,side)
	for i in 3:
		var p := end-axis*(.34*(3-i))-Vector3.UP*(rise*(2-i))
		piece(p+axis*.17-Vector3.UP*.369,Vector3(.34,.738,1.66),CONCRETE,frame)
		for j in 3:
			piece(p+axis*(.029+.019*j),Vector3(.008,.003,1.51),TRIM,frame)
	for sign_side: float in [-1.,1.]:
		var origin := end+side*(sign_side*.84)
		var a := origin-axis*1.02-Vector3.UP*(2.*rise)
		var b := origin-axis*.34
		var slant := Basis((b-a)/.68,Vector3.UP,side)
		piece((a+b)*.5-Vector3.UP*.295,Vector3(.68,.77,.127),CONCRETE,slant)
		piece(origin+axis*.159-Vector3.UP*.295,Vector3(1.002,.77,.127),CONCRETE,frame)
		if sign_side<0.:
			continue
		for foot: Vector3 in [a,b+axis*.83]:
			piece(foot+Vector3.UP*.481,Vector3(.046,.861,.046),BAR,frame)
			piece(foot+Vector3.UP*.098,Vector3(.101,.046,.101),TRIM,frame)
		span(a+Vector3.UP*.912,b+Vector3.UP*.912,.05,.049,BAR)
		span(b+Vector3.UP*.912,b+axis*.95+Vector3.UP*.912,.05,.049,BAR)

func pave() -> void:
	var slab := SurfaceTool.new()
	slab.begin(Mesh.PRIMITIVE_TRIANGLES)
	slab.set_material(part_material(CONCRETE))
	var prev := Vector3.ZERO
	for i in LANE.size():
		var p: Vector3 = LANE[i]
		var u: Vector3 = (p-LANE[maxi(i-1,0)]).cross(Vector3.UP).normalized()
		var v: Vector3 = (LANE[mini(i+1,LANE.size()-1)]-p).cross(Vector3.UP).normalized()
		var side := (u+v)/(1.+u.dot(v))*.83
		if i>0:
			var a: Vector3 = LANE[i-1]
			slab.set_normal(Vector3.UP)
			for q: Vector3 in [a-prev,p-side,a+prev,a+prev,p-side,p+side]:
				slab.add_vertex(q)
			for s: float in [-1.,1.]:
				var left := a+prev*s
				var right := p+side*s
				span(left-Vector3.UP*.216,right-Vector3.UP*.216,.116,.454,CONCRETE)
			if i%2==0:
				span(p-side,p+side,.01,.003,TRIM)
		prev = side
	var deck := MeshInstance3D.new()
	deck.mesh = slab.commit()
	add_child(deck)

func shelter(cover: Array,plants: Array) -> void:
	var roof := preload("res://world/districts/station/StationPlatform.gd").new()
	add_child(roof)
	roof.position.y = .128
	roof.ceiling(cover)
	piece(Vector3(24.345,3.20,-6.46),Vector3(4.77,.402,2.96),CONCRETE)
	for j in 6:
		piece(Vector3(22.345+j*.801,3.393,-6.46),Vector3(.795,.026,2.948),"857d70" if j%3==0 else CONCRETE)
	for p: Vector2 in PILLARS:
		piece(Vector3(p.x,4.633,p.y),Vector3(.113,2.907,.114),OAK)
		piece(Vector3(p.x,3.374,p.y),Vector3(.195,.336,.196),TRIM)
	for z: float in [-5.23,-7.72]:
		piece(Vector3(24.31,6.021,z),Vector3(4.93,.166,.115),OAK)
	for i in 9:
		piece(Vector3(22.16+.537*i,5.895,-6.49),Vector3(.073,.091,3.),OAK)
	for x: float in [22.4,24.32,26.23]:
		for z: float in [-7.31,-7.]:
			piece(Vector3(x,3.673,z),Vector3(.081,.61,.081),OAK)
	for i in 4:
		piece(Vector3(24.32,3.952,-7.39+.145*i),Vector3(4.12,.065,.13),OAK)
	for x: float in [22.29,26.31]:
		piece(Vector3(x,4.004,-6.923),Vector3(.054,.102,.084),OAK)
	piece(Vector3(24.3,4.038,-6.912),Vector3(4.07,.023,.023),BAR)
	for i in 9:
		var x := 22.61+i*.419
		plants.append(["bloom",x,3.986,-7.19,.74+.2*sin(i*1.5),i*2.35])


func gardens(plants: Array) -> void:
	# 지형 조각 맞댐부 아래의 어두운 흙. 계단 옆에서 수면이 비치지 않게 한다.
	piece(Vector3(26.33,2.667,-6.08),Vector3(22.18,.18,9.94),"594b36")
	piece(Vector3(34.15,2.659,-9.65),Vector3(8.24,.18,2.96),"594b36")
	# 도로와 마당 사이에 보이는 단면을 화단 받침으로 감싼다.
	for bed: Vector2 in BEDS:
		var w := bed.y-bed.x
		var x := (bed.x+bed.y)*.5
		piece(Vector3(x,3.091,-11.112),Vector3(w,.734,.605),TRIM)
		piece(Vector3(x,3.416,-11.12),Vector3(w+.043,.101,.669),CONCRETE)
		piece(Vector3(x,3.457,-11.12),Vector3(w-.145,.043,.483),"564332")
		var count := floori(w/.282)
		for i in count:
			var at := bed.x+.17+(w-.34)*i/(count-1)
			var species := "ajisai" if i%11 in [1,2,3,4] else ("sedge" if i%3 else "meadow")
			plants.append([species,at,3.452,-11.12+.098*sin(i*1.7),.76+.23*sin(at*3.),i*2.4])
	# 갓돌 옆 화단 안쪽에 자란 풀. 젖은 그늘은 키 작은 포기만 남긴다.
	for q: Vector3 in [Vector3(27.17,3.31,-6.34),Vector3(27.07,3.31,-6.92),
			Vector3(26.91,3.31,-7.51),Vector3(25.32,3.32,-8.65),Vector3(25.96,3.33,-8.51),
			Vector3(29.82,3.34,-8.67),Vector3(30.13,3.34,-8.26),Vector3(30.37,3.34,-7.62),
			Vector3(30.19,3.32,-6.99),Vector3(30.55,3.32,-6.54)]:
		plants.append(["sedge" if q.x<28. else "meadow",q.x,q.y,q.z,.76+.23*sin(q.x*8.3),q.z*1.91])
	# 비탈에 붙은 선반 뒤 낮은 목책과 그늘 쪽 가림살.
	for i in 6:
		piece(Vector3(24.285,4.165+.117*i,-7.643),Vector3(4.3,.08,.039),OAK)
	for i in 14:
		piece(Vector3(22.18,4.344,-5.306-.174*i),Vector3(.044,1.838,.048),OAK)
	for h: float in [3.51,5.219]:
		piece(Vector3(22.19,h,-6.471),Vector3(.07,.076,2.533),OAK)
	for side: float in [-1.,1.]:
		for j in 6:
			var root: Vector3 = LANE[0]-ALONG*(.068+.293*j)+RIGHT*side*(1.419+.234*sin(j*2.))
			plants.append(["ajisai" if j<3 else "meadow",root.x,2.764,root.z,.94+.18*cos(j*2.56),side*j])
