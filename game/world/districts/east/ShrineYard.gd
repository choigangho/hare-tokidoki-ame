extends "res://world/districts/east/SchoolFront.gd"
## 신사 아랫마당. N066·N064·N063·N059·N058·N056·N055·N044 사진에서 읽었다. 높이와 자리는 추정이다.
## 막혀 있던 돌문을 지나 돌단 여섯을 올라 마당에 들고, 긴 판석 길이 社務所와 붉은 도리이로 갈라진다.
## 사진은 절이라 이름과 불교 시설은 옮기지 않았다. 도리이, 拝殿, 社務所, 神輿庫의 자리와 이름은 그대로 둔다.
## a는 돌문 가운데에서 동쪽, b는 안쪽으로 잰다. 바닥 자리는 tools/world/shrine_yard.py와 같다.
const GATE_AT := Vector3(274.202,0,-195.8375)
const GATE_AXIS := Vector3(.9375,0,-.3481)
const TREADS := [[-1.75,-1.4,24.3],[-1.4,-1.05,24.42],[-1.05,1.0,24.54],[1.0,4.9,24.62],[4.9,5.26,24.745],[5.26,5.62,24.87],[5.62,5.98,24.995],[5.98,6.34,25.12],[6.34,6.7,25.245],[6.7,7.2,25.37]]
const SLABS := ["g#73726d","g#6a6964","g#7a7871","g#62615d"]
const WAYS := [
	[Vector2(271.75,202.5),Vector2(270.5,206.0)],
	[Vector2(270.5,206.0),Vector2(272.3,208.7),Vector2(276.4,210.9),Vector2(282.6,213.6),Vector2(286.9,217.4),Vector2(289.0,220.4)],
	[Vector2(270.5,206.0),Vector2(266.8,208.9),Vector2(263.4,212.7)]]
const NEEDLES := ["3d5c2e","4a6e36","34532a","5a7c40"]
const OLD_NEEDLES := ["2c4526","365430","263c22","42623a"]
const PineBark := preload("res://world/districts/east/PineBark.gd")
var pine_bark: ShaderMaterial
## 마당에 선 녹나무 두 그루의 밑동과 줄기 굵기. 자리는 game/generated/trees.json과 같다.
const CAMPHORS := [[Vector3(273.758,25.035,-205.908),.46],[Vector3(298.19,25.36,-223.92),.60]]
var rng := RandomNumberGenerator.new()
var court: Node3D

func build_yard(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	rng.seed = 66
	var mason := preload("res://world/districts/east/GymLane.gd").new()
	mason.name = "YardMason"
	add_child(mason)
	mason.grain = grain
	mason.timber = timber
	mason.rubble = rubble
	court = preload("res://world/districts/east/GateCourt.gd").new()
	court.name = "GateCourt"
	add_child(court)
	court.grain = grain
	court.timber = timber
	court.rubble = rubble
	court.lay(height)
	frame(GATE_AT,GATE_AXIS)
	# 기둥은 셋째 돌단 위에 선다.
	wall.origin.y = .64
	stone_gate()
	wall.origin.y = 0.
	steps_up()
	side_walls(mason)
	close("YardGate_")
	wall = Transform3D.IDENTITY
	for i in WAYS.size():
		slab_way(WAYS[i],.012*i)
	# 돌계단 머리에서 돌문으로, 여섯 단에서 그 길로 놓인 판석(N066·N069)
	slab_way([court.by_gate(-.02,-5.45),court.by_gate(-.02,-3.6),court.by_gate(-.02,-1.78)],-.012)
	slab_way([court.by_gate(-3.05,-2.5),court.by_gate(-1.9,-2.5),court.by_gate(-.72,-2.5)],-.008)
	for tree: Array in CAMPHORS:
		camphor_foot(tree[0],tree[1])
	finish_cards("YardLitter",38.,{"8a6a35":"leaf","6f4a26":"leaf","9a8a3e":"leaf","5d7a35":"leaf"})
	front_lamp()
	notice_board()
	close("YardStone_")
	garden_pines([[Vector3(280.15,23.35,-190.7),1.2,1.75],[Vector3(263.4,25.0,-198.9),1.35],[Vector3(255.8,25.0,-204.9),1.1],[Vector3(276.7,25.05,-206.4),1.25]])
	feet.append_array([Vector3(263.4,25.,-198.9),Vector3(255.8,25.,-204.9),Vector3(276.7,25.05,-206.4)])
	finish_tubes(tubes,12)
	close("YardSmall_")

func steps_up() -> void:
	for item: Array in TREADS:
		var b0: float = item[0]
		var b1: float = item[1]
		var y: float = item[2]
		var deep := b1-b0
		var wide := 6.02 if b1<1.1 else 5.6
		# 넓은 바닥은 판석을 여러 줄로 나눈다.
		var rows := maxi(1,roundi(deep/.75))
		for r in rows:
			var x := -wide*.5
			while x<wide*.5-.05:
				var long := minf(rng.randf_range(.9,1.5),wide*.5-x)
				b(x+long*.5,y-.30,-(b0+(r+.5)*deep/rows),long-.015,.60,deep/rows-.012,SLABS[rng.randi()%4])
				x += long
	# 계단 끝의 갓돌과 쇠살 물길
	b(0,25.38,-7.12,5.6,.05,.22,"4a4d4e")
	for side: float in [-1.,1.]:
		bar(Vector3(side*2.25,24.5,-4.6),Vector3(side*2.25,25.47,-4.6),.05,"4b3d34")
		bar(Vector3(side*2.25,25.47,-4.6),Vector3(side*2.25,26.24,-6.9),.045,"4b3d34")
		bar(Vector3(side*2.25,25.3,-6.9),Vector3(side*2.25,26.24,-6.9),.05,"4b3d34")
		for t: float in [4.6,5.7,6.9]:
			feet.append(wall*Vector3(side*2.4,24.4,-t))
		# 돌문 안쪽에 세운 낮은 나무 살
		for i in 7:
			b(side*1.40,25.02,.55-i*.17,.05,.92,.10,"4a3a2f")
		for y: float in [24.74,25.36]:
			b(side*1.40,y,.04,.06,.07,1.25,"3f3128")

func side_walls(mason: Node3D) -> void:
	var line := func(points: Array) -> Array: return points.map(func(p: Vector2) -> Vector2: return at(p.x,-p.y))
	# 안마당 양옆의 낮은 석축. 서쪽은 숲 바닥, 동쪽은 神輿庫 앞을 받친다.
	var west: Array = line.call([Vector2(-2.95,.75),Vector2(-2.95,2.8),Vector2(-2.95,5.0),Vector2(-2.95,7.3)])
	court.low_wall(west,25.62,1109)
	var east: Array = line.call([Vector2(2.95,7.3),Vector2(2.95,5.0),Vector2(2.95,2.8),Vector2(2.95,.75)])
	court.low_wall(east,25.55,1110)
	# 돌문 동쪽으로 이어지는 담(GateCourt.gd). 서쪽 담은 체육관 뒤 길에서 돌문까지 GymLane.gd가 잇는다.
	var front: Array = line.call([Vector2(2.05,.15),Vector2(4.4,.25),Vector2(6.9,.35),Vector2(9.4,.45)])
	court.east_wall(front,func(p: Vector2) -> float: return lerpf(25.25,25.60,clampf((p.x-276.5)/7.,0.,1.)))
	mason.close("YardWall_")
	mason.wall = Transform3D.IDENTITY
	for points: Array in [west,east,front]:
		for i in points.size()-1:
			for k in 7:
				var p: Vector2 = (points[i] as Vector2).lerp(points[i+1],k/7.)
				feet.append(Vector3(p.x,24.,-p.y))

# "g#색"은 자잘한 알이 보이는 화강암 판석. 스캔이 없으면 그린 결로 선다.
func part_material(tint: String) -> Material:
	if not tint.begins_with("g#"):
		return super.part_material(tint)
	var want := tint.get_slice("#",1)
	if not HareScans.ready(["step_granite"]):
		return super.part_material("s#"+want)
	var skin := HareScans.skin("step_granite",1.35)
	var tone := Color(want).srgb_to_linear()
	skin.albedo_color = Color(tone.r/.214,tone.g/.187,tone.b/.159).linear_to_srgb()
	skin.uv1_triplanar = true
	skin.uv1_world_triplanar = true
	skin.uv1_scale = Vector3.ONE/1.35
	return skin

# 바닥을 못 읽는 자리는 바로 앞 자리의 높이를 쓴다.
var last_y := 25.05
func ground_y(p: Vector2) -> float:
	var y := road_at(p)
	if not is_nan(y):
		last_y = y
	return last_y

# 긴 판석을 세 줄로 이어 간 길. 굽이는 둥글게 돌고, 세 줄이 같은 높이로 완만하게 오르내린다.
func slab_way(points: Array,sink := 0.) -> void:
	const STEP := .2
	var line := PackedVector2Array()
	for k in points.size()-1:
		var parts := maxi(2,ceili((points[k] as Vector2).distance_to(points[k+1])/STEP))
		for i in parts:
			line.append((points[k] as Vector2).cubic_interpolate(points[k+1],points[maxi(k-1,0)],points[mini(k+2,points.size()-1)],float(i)/parts))
	line.append(points[-1])
	var side := PackedVector2Array()
	var run := PackedFloat32Array([0.])
	var ground := PackedFloat32Array()
	for i in line.size():
		var u := line[maxi(i-1,0)].direction_to(line[mini(i+1,line.size()-1)])
		side.append(Vector2(-u.y,u.x))
		if i>0:
			run.append(run[-1]+line[i-1].distance_to(line[i]))
		# 옆으로 기운 땅에서는 가장 높은 쪽과 평균의 가운데에 맞춘다.
		var high := -INF
		var mean := 0.
		for d: float in [-.6,-.3,0.,.3,.6]:
			var y := ground_y(line[i]+side[i]*d)
			high = maxf(high,y)
			mean += y/5.
		ground.append((high+mean)*.5)
	var level := PackedFloat32Array()
	for i in line.size():
		var sum := 0.
		var weight := 0.
		for j in range(maxi(i-7,0),mini(i+7,line.size()-1)+1):
			var w := exp(-pow((i-j)/3.5,2.))
			sum += ground[j]*w
			weight += w
		level.append(sum/weight+.032-sink)
	var spot := func(s: float,d: float) -> Vector3:
		var i := clampi(run.bsearch(s)-1,0,run.size()-2)
		var t := clampf((s-run[i])/(run[i+1]-run[i]),0.,1.)
		var p := line[i].lerp(line[i+1],t)+side[i].lerp(side[i+1],t)*d
		return Vector3(p.x,lerpf(level[i],level[i+1],t),-p.y)
	var tools := {}
	for row in 3:
		var d0 := (row-1.5)*.43+.007
		var d1 := d0+.416
		var s := 0.
		while s<run[-1]-.02:
			var end := s+rng.randf_range(.85,1.45)
			if run[-1]-end<.45:
				end = run[-1]
			var tint: String = SLABS[rng.randi()%4]
			if not tools.has(tint):
				tools[tint] = SurfaceTool.new()
				tools[tint].begin(Mesh.PRIMITIVE_TRIANGLES)
			var parts := maxi(1,ceili((end-s)/.3))
			for k in parts:
				var s0 := lerpf(s,end-.014,float(k)/parts)
				var s1 := lerpf(s,end-.014,float(k+1)/parts)
				var a: Vector3 = spot.call(s0,d0)
				var b1: Vector3 = spot.call(s1,d0)
				var c: Vector3 = spot.call(s1,d1)
				var e: Vector3 = spot.call(s0,d1)
				var quads := [[a,b1,c,e],[e,c,c+Vector3.DOWN*.3,e+Vector3.DOWN*.3],[b1,a,a+Vector3.DOWN*.3,b1+Vector3.DOWN*.3]]
				if k==0:
					quads.append([a,e,e+Vector3.DOWN*.3,a+Vector3.DOWN*.3])
				if k==parts-1:
					quads.append([c,b1,b1+Vector3.DOWN*.3,c+Vector3.DOWN*.3])
				for q: Array in quads:
					quad(tools[tint],q)
			s = end
	for tint: String in tools:
		var node := MeshInstance3D.new()
		node.name = "YardSlabs"
		node.mesh = tools[tint].commit()
		node.material_override = part_material(tint)
		node.visibility_range_end = 140.
		add_child(node)

# 평평한 네모 한 장. 점은 밖에서 보아 반시계로 준다.
func quad(tool: SurfaceTool,q: Array) -> void:
	tool.set_normal(((q[1] as Vector3)-q[0]).cross((q[2] as Vector3)-q[0]).normalized())
	for k: int in [0,2,1,0,3,2]:
		tool.add_vertex(q[k])

# 통돌 두 기둥에 이맛돌을 얹은 문. 아래로 갈수록 두껍고, 바깥 어깨와 안쪽 겨드랑이가 둥글다.
# 자리마다 [안쪽 점, 바깥 점, 두께 절반]을 두고 그 사이를 모서리가 닳은 네모로 잇는다.
func stone_gate() -> void:
	const FOOT := 23.2
	var half := []
	for i in 13:
		var y := lerpf(FOOT,25.48,i/12.)
		var t := (y-FOOT)/2.5
		half.append([Vector2(lerpf(1.56,1.44,t),y),Vector2(lerpf(2.38,2.06,t),y),lerpf(.84,.74,t)])
	# 기둥과 이맛돌 사이의 가는 이음
	half.append([Vector2(1.455,25.50),Vector2(2.045,25.50),.715])
	half.append([Vector2(1.44,25.52),Vector2(2.07,25.52),.76])
	for i in 9:
		var a := PI*.5*i/8.
		var arm := Vector2(cos(a),sin(a))
		half.append([Vector2(1.12+.32*arm.x,25.80+.32*arm.y),Vector2(1.44+.62*pow(arm.x,.5),25.95+.88*pow(arm.y,.5)),.77])
	for x: float in [.96,.80,.64,.48,.32,.16]:
		half.append([Vector2(x,26.115),Vector2(x*1.42,26.838),.77])
	var line := half.duplicate()
	line.append([Vector2(0,26.12),Vector2(0,26.845),.77])
	for i in range(half.size()-1,-1,-1):
		line.append([(half[i][0] as Vector2)*Vector2(-1,1),(half[i][1] as Vector2)*Vector2(-1,1),half[i][2]])
	const CORNERS := [Vector2(1,1),Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	const ROUND := .05
	const SIDES := 16
	var dent := FastNoiseLite.new()
	dent.seed = 44
	dent.frequency = .9
	for i in line.size():
		var inner: Vector2 = line[i][0]
		var outer: Vector2 = line[i][1]
		var mid := (inner+outer)*.5
		var way := (outer-inner).normalized()
		var wide := inner.distance_to(outer)*.5
		var deep: float = line[i][2]
		for k in SIDES:
			var a := PI*.5*(k/4+(k%4)/3.)
			var corner: Vector2 = CORNERS[k/4]
			var u := corner.x*(wide-ROUND)+cos(a)*ROUND
			var w := corner.y*(deep-ROUND)+sin(a)*ROUND
			var p := Vector3(mid.x+way.x*u,mid.y+way.y*u,w)
			p += Vector3(way.x*cos(a),way.y*cos(a),sin(a))*(dent.get_noise_3dv(p*1.3)*.028+dent.get_noise_3dv(p*6.)*.016)
			tool.add_vertex(p-Vector3(0,FOOT,0))
	for i in line.size()-1:
		for k in SIDES:
			var a := i*SIDES+k
			var c := i*SIDES+(k+1)%SIDES
			for q: int in [a,c,a+SIDES,c,c+SIDES,a+SIDES]:
				tool.add_index(q)
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.name = "YardGateStone"
	node.mesh = tool.commit()
	node.material_override = gate_stone()
	node.transform = wall*Transform3D(Basis.IDENTITY,Vector3(0,FOOT,0))
	add_child(node)
	# 문짝을 달던 나무틀
	for z: float in [-.36,.36]:
		b(0,26.06,z,2.5,.12,.16,"4a392c")

# 둥근 면에서도 결이 늘어나지 않게 세 방향에서 입힌 화강암. 위에서 흐른 검은 물때와 밑동의 이끼가 있다.
func gate_stone() -> ShaderMaterial:
	var code := Shader.new()
	code.code = """shader_type spatial;
#define PART_KIND 2
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 p;
varying vec3 n;
float hash(vec3 q) { return fract(sin(dot(q,vec3(127.1,311.7,74.7)))*43758.5453); }
float noise(vec3 q) {
	vec3 i = floor(q);
	vec3 f = fract(q);
	f = f*f*(3.-2.*f);
	return mix(mix(mix(hash(i),hash(i+vec3(1.,0.,0.)),f.x),mix(hash(i+vec3(0.,1.,0.)),hash(i+vec3(1.,1.,0.)),f.x),f.y),
		mix(mix(hash(i+vec3(0.,0.,1.)),hash(i+vec3(1.,0.,1.)),f.x),mix(hash(i+vec3(0.,1.,1.)),hash(i+vec3(1.,1.,1.)),f.x),f.y),f.z);
}
void vertex() { p = VERTEX; n = NORMAL; }
void fragment() {
	vec3 w = pow(abs(normalize(n)),vec3(4.));
	w /= w.x+w.y+w.z;
	float fine = texture(grain,p.zy*1.7).r*w.x+texture(grain,p.xz*1.7).r*w.y+texture(grain,p.xy*1.7).r*w.z;
	float step_size = length(fwidth(p));
	float near = 1.-smoothstep(.003,.014,step_size);
	float broad = .55*noise(p*1.3+3.)+.30*noise(p*3.7)+.15*noise(p*9.);
	vec3 col = mix(vec3(.098,.089,.072),vec3(.160,.148,.124),smoothstep(.25,.75,broad));
	col *= .72+1.5*fine;
	col *= mix(1.,mix(.62,1.34,hash(floor(p*150.))),.55*near);
	float pit = smoothstep(.70,.80,noise(p*vec3(26.,19.,26.)));
	col *= 1.-.35*pit*near;
	// 이맛돌에서 흘러내린 검은 물때
	float run = .6*noise(vec3(p.x*7.,p.y*.55,p.z*7.))+.4*noise(vec3(p.x*19.,p.y*1.1,p.z*19.));
	float stain = smoothstep(.46,.80,run+.16*(p.y-2.)*.5)*smoothstep(.3,2.6,p.y);
	stain = max(stain,smoothstep(.3,.9,n.y)*.85);
	col = mix(col,vec3(.060,.055,.044),stain*.5);
	// 희끗한 지의류와 밑동의 이끼
	col = mix(col,vec3(.32,.32,.28),smoothstep(.66,.80,noise(p*11.+9.))*.11*(1.-stain));
	col = mix(col,vec3(.085,.095,.045),smoothstep(.55,.85,noise(p*4.+5.)+.5*(1.-smoothstep(.55,1.3,p.y)))*.35);
	ALBEDO = col;
	ROUGHNESS = .95;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = code
	mat.set_shader_parameter("grain",grain)
	return mat

# 가지마다 납작한 잎 뭉치를 단 정원 소나무. 줄기는 두 번 휘고 뭉치는 작은 덩어리 여럿으로 나눈다.
func garden_pines(trees: Array) -> void:
	for tree: Array in trees:
		var foot: Vector3 = tree[0]
		var size: float = tree[1]
		# 셋째 값을 주면 가지가 그만큼 옆으로 퍼진 노송이 된다.
		var spread: float = tree[2] if tree.size()>2 else 1.
		var bend := rng.randf()*TAU
		var spine := [foot-Vector3.UP*.3]
		for k in 5:
			var side := Vector3(cos(bend+k*2.4),0,sin(bend+k*2.4))*.24
			spine.append(foot+(Vector3.UP*(.75+k*.78)+side)*size)
		pine_trunk(spine,.155*size*sqrt(spread),.045*size*spread)
		for k in 13:
			var t := .34+k*.054 if spread==1. else .52+k*.040
			var level: float = t*(spine.size()-1)
			var i := mini(int(level),spine.size()-2)
			var root: Vector3 = (spine[i] as Vector3).lerp(spine[i+1],level-i)
			var angle := bend+k*2.4
			var reach := lerpf(1.45,.35,smoothstep(.3,1.,t))*size*spread*rng.randf_range(.85,1.1)
			if k==12:
				reach = .05
			var tip := root+Vector3(cos(angle)*reach,.16*size,sin(angle)*reach)
			span(root,tip,.055*size,.055*size,"54463a")
			for m in (4 if spread==1. else 10):
				var off := Vector3(cos(m*1.9+k),0,sin(m*1.9+k))*((.30 if m<5 else .62)*size if m else 0.)
				var r := rng.randf_range(.27,.38)*size
				var center := tip+off+Vector3.UP*rng.randf_range(-.03,.06)*size
				# 솔잎은 다발째 위와 바깥으로 벌어진다. 올려다보면 드러나던 속의 공은 빼고 옆과 아래에도 두른다.
				for q in (52 if spread==1. else 84):
					var a := rng.randf()*TAU
					var h := sqrt(rng.randf())
					var up := sqrt(maxf(0.,1.-h*h))*(1. if q%5<3 else -.8)
					var out := Vector3(cos(a)*maxf(h,.35),up*.9+.25 if up>0. else up*.35,sin(a)*maxf(h,.35)).normalized()
					var side := out.cross(Vector3(sin(a*3.),.1,cos(a*3.))).normalized()
					var tuft := rng.randf_range(.095,.145)*size*(1. if spread==1. else .80)
					card(center+Vector3(cos(a)*h*r*.92,up*r*.38,sin(a)*h*r*.92),Vector3(tuft,tuft,tuft),NEEDLES[q%4] if spread==1. else OLD_NEEDLES[q%4],Basis(side,out,side.cross(out)))
	var shapes := {}
	for tint: String in NEEDLES+OLD_NEEDLES:
		shapes[tint] = "needles"
	finish_cards("PineNeedles",80.,shapes)

## 녹나무 밑동에서 땅으로 퍼지는 뿌리, 이끼, 떨어진 잎. 기둥처럼 땅에 꽂혀 보이던 줄기를 땅에 붙인다.
func camphor_foot(foot: Vector3,r: float) -> void:
	const SIDES := 7
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for k in 9:
		var a := TAU*k/9.+rng.randf_range(-.22,.22)
		var far := rng.randf_range(2.0,3.1)
		var bend := rng.randf_range(-.45,.45)
		var ring := func(reach: float,h: float,turn: float) -> Vector3: return foot+Vector3(cos(a+turn)*r*reach,h,sin(a+turn)*r*reach)
		var spine := [ring.call(.15,.50,0.),ring.call(.86,.22,0.),ring.call(lerpf(1.,far,.45),.055,bend*.4),ring.call(far,-.075,bend)]
		var line := PackedVector3Array()
		for i in 3:
			for q in 4:
				line.append((spine[i] as Vector3).cubic_interpolate(spine[i+1],spine[maxi(i-1,0)],spine[mini(i+2,3)],q/4.))
		line.append(spine[3])
		var thick := r*rng.randf_range(.24,.34)
		for i in line.size():
			var t := float(i)/(line.size()-1)
			var way := line[maxi(i-1,0)].direction_to(line[mini(i+1,line.size()-1)])
			var side := way.cross(Vector3.UP).normalized()
			var up := side.cross(way)
			for j in SIDES+1:
				var turn := TAU*j/SIDES
				var w := lerpf(thick,.025,t)*(1.+.13*sin(turn*3.+i*.9+k))
				tool.set_uv(Vector2(float(j)/SIDES,t*3.))
				tool.add_vertex(line[i]+(side*cos(turn)+up*sin(turn))*w)
		for i in line.size()-1:
			for j in SIDES:
				var n := base+i*(SIDES+1)+j
				for q: int in [n,n+1,n+SIDES+2,n,n+SIDES+2,n+SIDES+1]:
					tool.add_index(q)
		base += line.size()*(SIDES+1)
	tool.generate_normals()
	tool.generate_tangents()
	var skin := preload("res://world/Districts.gd").camphor_bark(StandardMaterial3D.new())
	# 뿌리는 줄기보다 가늘어 그림을 그만큼 좁게 감는다.
	skin.uv1_scale = Vector3(1.,.55,1.)
	tool.set_material(skin)
	var node := MeshInstance3D.new()
	node.name = "CamphorRoots"
	node.mesh = tool.commit()
	node.visibility_range_end = 60.
	add_child(node)
	for k in 230:
		var a := rng.randf()*TAU
		var d := r*1.2+3.4*pow(rng.randf(),.8)
		var p := Vector2(foot.x+cos(a)*d,-foot.z+sin(a)*d)
		var y := road_at(p)
		if is_nan(y) or absf(y-foot.y)>.25:
			continue
		card(Vector3(p.x,y+.012,-p.y),Vector3(.034,.058,.004)*rng.randf_range(.8,1.3),["8a6a35","6f4a26","9a8a3e","5d7a35"][k%4],Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,-PI*.5+rng.randf_range(-.22,.22)))

# 마디 없이 휘어 오르는 소나무 줄기. 껍질과 뿌리는 PineBark.gd가 만든다.
func pine_trunk(spine: Array,low: float,high: float) -> void:
	if not pine_bark:
		pine_bark = PineBark.bark("6a5748","3f332a",13.,10.)
	var node := PineBark.trunk(spine,low,high,(spine[0] as Vector3).y+.3,pine_bark)
	node.name = "PineTrunk"
	add_child(node)

# 접시 갓을 씌운 가로등과 글 없는 돌기둥
func front_lamp() -> void:
	var foot := Vector3(279.9,24.0,-193.4)
	tube(tubes,foot+Vector3.UP*2.3,.040,4.6,"2f3234")
	tube(tubes,foot+Vector3.UP*.5,.065,1.0,"2f3234")
	span(foot+Vector3.UP*4.5,foot+Vector3(-.45,4.72,.12),.045,.045,"2f3234")
	tube(tubes,foot+Vector3(-.50,4.66,.13),.34,.07,"8a6c42")
	tube(tubes,foot+Vector3(-.50,4.72,.13),.20,.10,"8d6d35")
	tube(tubes,foot+Vector3(-.50,4.57,.13),.09,.14,"efe6c8")
	HareLamps.mark(self,foot+Vector3(-.50,4.55,.13),Vector3(.18,.14,.18))
	feet.append(foot)
	var post := Vector3(278.75,24.1,-193.9)
	piece(post+Vector3.UP*.95,Vector3(.24,1.9,.24),"s#8f8c84",Basis(Vector3.UP,.36))
	piece(post+Vector3.UP*1.93,Vector3(.17,.08,.17),"s#97948b",Basis(Vector3.UP,.36))
	feet.append(post)
	# 돌계단 머리에 선 흰 나무 기둥. 글은 쓰지 않는다.
	var sign_post := Vector3(273.35,24.05,-191.15)
	piece(sign_post+Vector3.UP*1.15,Vector3(.15,2.3,.15),"s#a9a69b",Basis(Vector3.UP,.36))
	piece(sign_post+Vector3.UP*2.33,Vector3(.19,.05,.19),"s#77746b",Basis(Vector3.UP,.36))
	feet.append(sign_post)

# 지붕을 얹은 나무 알림판. 종이는 색만 있고 글은 읽을 수 없다.
func notice_board() -> void:
	var p := Vector2(275.0,204.6)
	var foot := Vector3(p.x,ground_y(p),-p.y)
	var turn := Basis(Vector3.UP,-.95)
	for x: float in [-.85,.85]:
		piece(foot+turn*Vector3(x,1.05,0),Vector3(.10,2.1,.10),"3f2f25",turn)
		feet.append(foot+turn*Vector3(x,0,0))
	# 뒷면은 가로 널 여섯 장에 띠장 셋, 발치에는 가로대와 주춧돌
	for i in 6:
		piece(foot+turn*Vector3(0,.915+i*.174,.006*(i%2)),Vector3(1.62,.168,.045),["w#5a4433","w#4f3b2d","w#634b38"][i%3],turn)
	for x: float in [-.55,0.,.55]:
		piece(foot+turn*Vector3(x,1.35,-.045),Vector3(.07,1.05,.045),"w#46352a",turn)
	for h: float in [.50,.80,1.90]:
		piece(foot+turn*Vector3(0,h,0),Vector3(1.66,.075,.055),"w#46352a",turn)
	for x: float in [-.85,.85]:
		piece(foot+turn*Vector3(x,.03,0),Vector3(.26,.20,.26),"s#8f8c84",turn)
	piece(foot+turn*Vector3(0,1.35,.035),Vector3(1.5,.93,.01),"23302c",turn)
	for i in 5:
		piece(foot+turn*Vector3(-.58+i*.29,1.36+.10*sin(i*2.),.045),Vector3(.23,.32+.05*(i%2),.006),["e4e0d2","b9cad6","e2d3a6","cfd8cc","e6dcd0"][i],turn)
	for side: float in [-1.,1.]:
		piece(foot+turn*Vector3(0,2.16,side*.16),Vector3(2.05,.05,.40),TILE,turn*Basis(Vector3.RIGHT,side*.40))
	piece(foot+turn*Vector3(0,2.25,0),Vector3(2.1,.08,.10),"33373a",turn)
