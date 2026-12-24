class_name HareSwell extends RefCounted
## 부두 앞 물결의 높이. 바다 셰이더(Channel.gdshader 의 wind_waves)와 같은 식으로 셈해, 배와 부표가 눈앞의 물결을 탄다.
# 배를 들어 올릴 만큼 긴 세 겹(3.5m 이상)만 셈한다. 더 짧은 물결은 배를 흔들지 못한다.
const BANDS := 3
const ROWS := 8
const LONGEST := 8.7
# 물결을 솟게 하는 자리. 부두 좌표로 가운데와 반폭(m). 두 부두 사이의 물을 덮는다.
const LIVELY := Rect2(-29.5,8.,76.,54.)
# 안벽을 따라가는 쪽의 간격(m). 물 쪽으로는 gap 만큼 벌어진다.
const STEP := .33
# 수평선까지 이어지는 바깥 수면의 반폭
const FAR := 4300.

static var ways := PackedVector2Array()
static var speeds := PackedFloat32Array()
static var shifts := PackedFloat32Array()

static func prepare() -> void:
	var length_m := LONGEST
	for i in BANDS:
		for j in ROWS:
			var n := float(i*ROWS+j)
			var a := (j+.37*i+.5*fposmod(n*.618,1.))*.785398
			var k := TAU/length_m*(.82+.40*fposmod(n*.7549,1.))
			ways.append(Vector2(cos(a),sin(a))*k)
			speeds.append(floorf(sqrt(9.81*k)*572.9578+.5)/572.9578)
			shifts.append(n*2.4)
		length_m *= .64

## 바다 셰이더가 읽는 물결 64개. 방향에 파수를 곱한 것(xy), 빠르기(z), 파수의 역수(w)
static func table() -> PackedVector4Array:
	var out := PackedVector4Array()
	var length_m := LONGEST
	for i in 8:
		for j in ROWS:
			var n := float(i*ROWS+j)
			var a := (j+.37*i+.5*fposmod(n*.618,1.))*.785398
			var k := TAU/length_m*(.82+.40*fposmod(n*.7549,1.))
			# 시계가 한 시간에 되감겨도 이어지도록 주기를 맞춘다.
			out.append(Vector4(cos(a)*k,sin(a)*k,floorf(sqrt(9.81*k)*572.9578+.5)/572.9578,1./k))
		length_m *= .64
	return out

## 안벽에서 물 쪽으로 z(m) 만큼 나간 줄의 간격. 화면에서 삼각형이 화소보다 얇아지면 같은 화소를 여러 번 칠해 몹시 느려진다.
static func gap(z: float) -> float:
	return clampf((z-13.)*(z-13.)/500.,.25,3.)

# 안벽 앞은 촘촘하고 먼 쪽은 성긴 수면
static func net() -> ArrayMesh:
	var rows := PackedFloat32Array()
	var z := LIVELY.position.y
	while z<LIVELY.end.y-.3:
		rows.append(z)
		# 부두 상판 밑은 보이지 않는다.
		z += .7 if z<14.6 else gap(z)
	rows.append(LIVELY.end.y)
	var wide := int(LIVELY.size.x/STEP)+1
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var order := PackedInt32Array()
	for r in rows.size():
		for c in wide+1:
			points.append(Vector3(LIVELY.position.x+LIVELY.size.x*c/wide,0,rows[r]))
			normals.append(Vector3.UP)
			if r>0 and c>0:
				var i := r*(wide+1)+c
				order.append_array([i-wide-2,i-wide-1,i,i-wide-2,i,i-1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = order
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return out

## 풍속과 풍향, 물가에서 떨어진 정도(0~1)에 맞는 물결 하나하나의 기울기
static func slopes(wind: float,heading: Vector2,offing: float) -> PackedFloat32Array:
	if ways.is_empty():
		prepare()
	var out := PackedFloat32Array()
	var peak := .8*pow(maxf(wind,.3),.667)*lerpf(.6,1.,smoothstep(0.,.5,offing))
	var length_m := LONGEST
	for i in BANDS:
		var ratio := length_m/peak
		var energy := .00040*wind*exp(-1.1*ratio*ratio)*(1.+1.5*exp(-7.*(ratio-.75)*(ratio-.75)))
		energy += .00005*smoothstep(1.2,3.,length_m)
		for j in ROWS:
			var facing := maxf(0.,ways[i*ROWS+j].normalized().dot(heading))
			out.append(sqrt(energy*(.30*facing*facing+.012)*2.))
		length_m *= .64
	return out

## 물에 뜬 것이 타는 물결. 높이(x), along 쪽 기울기(y), 그 직각(along 의 오른쪽 아래) 기울기(z).
## size 는 길이와 폭의 어림(m)이고, 그보다 짧은 물결은 몸통 밑에서 서로 지워진다.
static func ride(at: Vector2,along: Vector2,size: Vector2,slope: PackedFloat32Array,clock: float) -> Vector3:
	var out := Vector3.ZERO
	var side := Vector2(-along.y,along.x)
	var p := at
	for n in ways.size():
		var way := ways[n]
		var k := way.length()
		var phase := p.dot(way)-speeds[n]*clock+shifts[n]
		var s := sin(phase)
		var tall := slope[n]/k
		p += way/k*(s*tall*.9)
		var u := way.dot(along)
		var v := way.dot(side)
		var felt := exp(-.5*(u*u*size.x*size.x+v*v*size.y*size.y))
		out.x += s*tall*felt
		var lean := cos(phase)*tall*felt
		out.y += u*lean
		out.z += v*lean
	return out

## 부두 앞만 촘촘한 수면. 바깥 네 장은 평평하고, 이음새는 같은 높이로 조금 겹친다.
static func surface(water: MeshInstance3D,dock: Node3D,level: float) -> void:
	var mat := water.mesh.surface_get_material(0) as ShaderMaterial
	var center := LIVELY.get_center()
	var fine := net()
	fine.surface_set_material(0,mat)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var hole := LIVELY.grow(-.4)
	for part: Rect2 in [Rect2(-FAR,-FAR,2.*FAR,FAR+hole.position.y),Rect2(-FAR,hole.end.y,2.*FAR,FAR-hole.end.y),
			Rect2(-FAR,hole.position.y,FAR+hole.position.x,hole.size.y),Rect2(hole.end.x,hole.position.y,FAR-hole.end.x,hole.size.y)]:
		var a := part.position
		var b := part.end
		for q: Vector2 in [a,Vector2(b.x,a.y),b,a,b,Vector2(a.x,b.y)]:
			tool.add_vertex(Vector3(q.x,0,q.y))
	var wide := MeshInstance3D.new()
	wide.name = "SeaFar"
	wide.mesh = tool.commit()
	wide.mesh.surface_set_material(0,mat)
	wide.layers = water.layers
	wide.cast_shadow = water.cast_shadow
	water.add_child(wide)
	water.mesh = fine
	water.custom_aabb = AABB(Vector3(LIVELY.position.x,-1.,LIVELY.position.y),Vector3(LIVELY.size.x,2.,LIVELY.size.y))
	water.global_transform = Transform3D(dock.global_basis,Vector3(dock.global_position.x,level,dock.global_position.z))
	mat.set_shader_parameter("lively",Vector4(center.x,center.y,LIVELY.size.x*.5,LIVELY.size.y*.5))
