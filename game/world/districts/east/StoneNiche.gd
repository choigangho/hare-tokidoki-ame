extends "res://world/roads/CarPark.gd"
## N238 월세 주차장 서쪽. 둥글게 돌아가는 분홍빛 돌담, 비석을 세운 움푹한 자리와 돌단, 여섯 단 돌계단, 흰 줄.
## 좌표 틀은 CarPark.gd와 같다(x 길을 따라 동쪽, z 선로 쪽). 자리는 N238 네 방향의 방위와 바닥선으로 쟀다(카메라 a -3.42, d 2.82, 해발 9.86m).
const EDGE_A := -4.5
const STEP_A := -1.52
const STEP_END := -.40
# 돌단 윗면과 둥근 담 윗선(해발 m). 땅은 기울어도 둘 다 수평이다.
const LEDGE_Y := 9.50
const RIM_Y := 12.64
# 담이 뒤로 눕는 거리
const RAKE := .75
const BlendWall := preload("res://world/districts/east/BlendWall.gd")
# 담 밑선. 첫 점은 움푹한 자리의 안쪽 모서리다.
const CURVE := [Vector2(-4.5,-4.95),Vector2(-4.5,-3.98),Vector2(-5.5,-3.93),Vector2(-7.,-3.90),Vector2(-8.5,-3.90),Vector2(-9.8,-3.98),
	Vector2(-10.7,-4.24),Vector2(-11.35,-4.72),Vector2(-11.8,-5.35),Vector2(-12.05,-6.1),Vector2(-12.15,-7.1)]
const POST := Vector2(.2,-.95)
const LATTICE := Vector2(-4.6,.35)
var feet := PackedVector3Array()
var tubes := {}
var leaves: Node3D
var rng := RandomNumberGenerator.new()
var rocks := SurfaceTool.new()
var bumps := FastNoiseLite.new()

func build_niche(village: Node3D) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rng.seed = 238
	bumps.seed = 238
	bumps.frequency = 1.
	rocks.begin(Mesh.PRIMITIVE_TRIANGLES)
	stone_scale = 1.95
	var along := Vector3(8.57,0,-6.22).normalized()
	wall = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),FRAME_AT)
	leaves = preload("res://world/districts/east/ShrineSteps.gd").new()
	add_child(leaves)
	round_wall()
	fence_rim()
	curb()
	greens()
	niche()
	stairs()
	rails()
	rope()
	finish_rocks()
	finish_tubes(tubes,10)
	close("StoneNiche_")
	leaves.finish_cards("StoneNicheLeaves",90.)
	var office := preload("res://world/districts/east/RailOffice.gd").new()
	office.name = "RailOffice"
	add_child(office)
	office.raise(village)
	for side: Array in [[Vector2(-12.05,1.7),Vector2(-10.95,.75)],[Vector2(-10.95,.75),Vector2(-10.95,-3.7)]]:
		guard_line(side[0],side[1])

func top_y(_a: float) -> float:
	return RIM_Y

func guard_line(from: Vector2,to: Vector2) -> void:
	var count := maxi(1,ceili(from.distance_to(to)/.4))
	for i in count+1:
		var p := from.lerp(to,float(i)/count)
		feet.append(spot(p.x,p.y))

# 밑선을 고른 간격으로 나눈 점들과 바깥 방향들. 움푹한 자리로 꺾이는 첫 마디는 뺀다.
func fine_curve(gap := .25) -> Array:
	var out: Array[Vector2] = []
	for i in range(1,CURVE.size()-1):
		var a: Vector2 = CURVE[i]
		var c: Vector2 = CURVE[i+1]
		var before: Vector2 = CURVE[i-1] if i>1 else a*2.-c
		var after: Vector2 = CURVE[i+2] if i<CURVE.size()-2 else c*2.-a
		var count := maxi(1,ceili(a.distance_to(c)/gap))
		for k in count:
			out.append(a.cubic_interpolate(c,before,after,float(k)/count))
	out.append(CURVE[-1])
	var normals: Array[Vector2] = []
	for i in out.size():
		var u := (out[mini(i+1,out.size()-1)]-out[maxi(i-1,0)]).normalized()
		# 서쪽으로 갈 때 바깥은 왼쪽(선로 쪽)이다.
		normals.append(Vector2(u.y,-u.x))
	return [out,normals]

func round_wall() -> void:
	var curve := fine_curve()
	var line: Array = curve[0].duplicate()
	line.reverse()
	# 서쪽은 희끗하고 분홍빛 도는 돌, 움푹한 자리 쪽은 누런 돌이다. 모난 돌을 마름모로 세워 물렸다(N238 H270·H315).
	var foot := func(a: float) -> float: return ground(a,-4.)-.25
	var flat := line.map(func(p: Vector2) -> Vector2:
		var q := wall*Vector3(p.x,0,p.y)
		return Vector2(q.x,-q.z))
	var face := BlendWall.new(flat,line.map(func(p: Vector2) -> float: return foot.call(p.x)),line.map(func(p: Vector2) -> float: return RIM_Y),-1.,RAKE,2388,.16)
	# 밑선은 그대로 두고 윗선만 물린다.
	for i in face.line.size():
		face.line[i] = (face.line[i] as Vector2)-(face.outs[i] as Vector2)*RAKE
	face.tones = ["e0dad3","d5c8bf","caac9d","e4e1dc","c4a08f","d3bfb2","bdaca2","dcd2ca","cbb9ae"]
	face.other = ["c0aa84","ae9873","c9b58f","a28e6c","b8a27d","b3a186","bfa98a"]
	var total: float = face.ends[-1]
	face.turn = Vector2(total-3.6,total-1.7)
	face.mud = Color(.50,.43,.35)
	face.mortar = .80
	face.roundness = .16
	face.ragged = .009
	face.chip = .013
	face.drip = .20
	face.loose = Vector2(.25,.23)
	face.shade = Vector2(.86,1.08)
	face.backing()
	face.diamonds(.31,.007,.030)
	set_stones(face,"RoundWall")
	# 가운데 높이에 한 줄 덧댄 시멘트 턱
	var ends: Array = curve[0]
	var outs: Array = curve[1]
	for i in ends.size()-1:
		var a: Vector2 = ends[i]
		if a.x>-4.9 or a.x<-8.4:
			continue
		var back := RAKE*(10.12-8.)/(RIM_Y-8.)-.05
		var from: Vector2 = a-outs[i]*back
		var to: Vector2 = (ends[i+1] as Vector2)-(outs[i+1] as Vector2)*back
		rock_span(Vector3(from.x,10.12,from.y),Vector3(to.x,10.12,to.y),.10,.13,"a59879")
	# 움푹한 자리로 꺾이는 모서리. 벽돌을 세로로 쌓고 시멘트를 발랐다.
	for k in 44:
		var y := LEDGE_Y+.04+k*.071
		var back := -3.98-RAKE*(y-8.)/(RIM_Y-8.)
		b(-4.44,y,back-.13,.13,.060,.30,["2#8d5a46","2#9c6a52","2#7f5444","2#a58a70"][(k*7+k/3)%4])
	for k in 12:
		var y := LEDGE_Y+.13+k*.262
		var back := -3.98-RAKE*(y-8.)/(RIM_Y-8.)
		b(-4.45,y,back-.62,.12,.27,.72,["2#a08d6b","2#8f7d5e","2#aa9775"][k%3])
	for i in range(0,CURVE.size()-2):
		guard_line(CURVE[i+1],CURVE[i+2])

# 담 위에 이어진 블록담 다섯 줄과 갓. 안쪽은 흙으로 채운다.
func fence_rim() -> void:
	var curve := fine_curve(.39)
	var line: Array = curve[0]
	var outs: Array = curve[1]
	var inner := PackedVector2Array()
	for i in line.size()-1:
		var a: Vector2 = line[i]-outs[i]*(RAKE+.10)
		var c: Vector2 = line[i+1]-outs[i+1]*(RAKE+.10)
		inner.append(a)
		span(wall*Vector3(a.x,RIM_Y+.48,a.y),wall*Vector3(c.x,RIM_Y+.48,c.y),.128,.94,"2#7d7a70")
		for k in 5:
			var y := RIM_Y+.095+k*.188
			var trim := .008/a.distance_to(c)
			var from := a.lerp(c,trim)
			var to := a.lerp(c,1.-trim)
			span(wall*Vector3(from.x,y,from.y),wall*Vector3(to.x,y,to.y),.150,.178,["2#a9a79e","2#9f9c92","2#b1afa6","2#a4a298"][(i*5+k*3+i*k)%4])
		span(wall*Vector3(a.x,RIM_Y+.965,a.y),wall*Vector3(c.x,RIM_Y+.965,c.y),.20,.05,"2#8b867a")
	inner.append_array([Vector2(-10.6,-7.6),Vector2(-4.5,-7.6)])
	var bed := SurfaceTool.new()
	bed.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in Geometry2D.triangulate_polygon(inner):
		bed.set_normal(Vector3.UP)
		bed.set_uv(inner[k])
		bed.add_vertex(wall*Vector3(inner[k].x,RIM_Y+.42,inner[k].y))
	var soil := MeshInstance3D.new()
	soil.name = "NicheBed"
	soil.mesh = bed.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = grain
	mat.albedo_color = Color("6b5c45")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	soil.material_override = mat
	add_child(soil)
	# 갓 밑으로 흐르는 검은 물때(N238 H315)
	var marks := HareMarks.new(2380)
	marks.name = "NicheBlockMarks"
	add_child(marks)
	for i in line.size()-1:
		var out := (wall.basis*Vector3(outs[i].x,0,outs[i].y)).normalized()
		var edge: Vector2 = line[i]-outs[i]*(RAKE+.022)
		for k in 3:
			marks.put(["drip","drip","stain"][k],wall*Vector3(edge.x,RIM_Y+(.93 if k<2 else rng.randf_range(.5,.8)),edge.y),out,Vector2(rng.randf_range(.16,.38),rng.randf_range(.25,.75) if k<2 else .2),rng.randf_range(.25,.70))
	marks.finish()

# 담 밑의 낮은 시멘트 턱. 서쪽 끝은 비스듬히 내려앉고 위에는 흙과 풀이 있다.
func curb() -> void:
	var from := -4.86
	var to := -10.3
	const N := 14
	for i in N:
		var a := lerpf(from,to,float(i)/N)
		var c := lerpf(from,to,float(i+1)/N)
		var high_a := .46*smoothstep(-10.5,-9.6,a)+.04
		var high_c := .46*smoothstep(-10.5,-9.6,c)+.04
		var ya := ground(a,-3.4)
		var yc := ground(c,-3.4)
		rock_span(Vector3(a,ya+high_a*.5-.05,-3.36),Vector3(c,yc+high_c*.5-.05,-3.36),.17,(high_a+high_c)*.5+.10,["a79f8c","9e9682","aea692"][i%3])
		b((a+c)*.5,(ya+yc)*.5+(high_a+high_c)*.25-.07,-3.68,absf(a-c)+.01,(high_a+high_c)*.5,.52,"5b4c38")
	guard_line(Vector2(from,-3.22),Vector2(to,-3.22))

func greens() -> void:
	var green := ["6f8a3c","83983f","56732f","93a24c"]
	# 턱 위와 앞, 돌단 밑, 돌 틈에 뭉쳐 난 풀
	for tuft: Array in [[-5.5,-3.55,.44,.22],[-6.3,-3.56,.44,.12],[-7.3,-3.55,.44,.20],[-8.1,-3.55,.44,.26],[-8.7,-3.55,.44,.26],[-9.3,-3.52,.42,.22],[-9.9,-3.5,.30,.24],
			[-10.5,-3.30,.02,.32],[-11.0,-3.45,.02,.34],[-10.0,-3.12,.02,.26],[-9.3,-3.12,.02,.22],[-7.7,-3.10,.02,.24],[-7.1,-3.12,.02,.24],[-5.3,-3.10,.02,.18],
			[-4.1,-3.80,.02,.24],[-2.6,-3.84,.02,.12],[-1.9,-3.84,.02,.12],[-4.65,-3.72,1.0,.22],[-4.62,-3.74,.72,.18]]:
		for k in int(620.*(tuft[3] as float)):
			var v := Vector3(rng.randfn(0.,.62),absf(rng.randfn(0.,.42)),rng.randfn(0.,.30))*(tuft[3] as float)
			leaf(Vector3(tuft[0],ground(tuft[0],tuft[1])+(tuft[2] as float),tuft[1])+v,rng.randf_range(.035,.075),green[rng.randi()%4])
	var curve := fine_curve()
	var line: Array = curve[0]
	var outs: Array = curve[1]
	for spot_on: Array in [[-7.6,8.95],[-8.6,9.05],[-7.0,10.3],[-9.5,10.4],[-9.0,12.35],[-6.3,9.2],[-10.6,11.4]]:
		var best := 0
		for i in line.size():
			if absf(line[i].x-(spot_on[0] as float))<absf(line[best].x-(spot_on[0] as float)):
				best = i
		var p: Vector2 = line[best]-outs[best]*(RAKE*((spot_on[1] as float)-8.)/(RIM_Y-8.)-.05)
		for k in 60:
			leaf(Vector3(p.x+rng.randfn(0.,.09),(spot_on[1] as float)+rng.randfn(0.,.07),p.y+rng.randf()*.06),rng.randf_range(.035,.07),green[rng.randi()%4])
	# 담 윗부분에서 자라 나온 떨기나무(N238 H315)
	for k in 900:
		var dir := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()*pow(rng.randf(),.4)
		var y := 11.95+dir.y*.72
		leaf(Vector3(-6.5+dir.x*(.46-.18*dir.y),y,-4.42-(y-11.9)*.16+dir.z*.24),rng.randf_range(.06,.11),["8d9440","a09a48","6d7d34","5b6e2e","b0a253"][rng.randi()%5])
	# 서쪽 끝을 덮은 마른 덩굴. 가는 줄기가 밑으로 늘어진다.
	var reach := []
	for i in line.size():
		if line[i].x<-9.5:
			reach.append(i)
	for k in 5200:
		var i: int = reach[rng.randi()%reach.size()]
		var far := clampf((-9.5-line[i].x)/1.6,0.,1.)
		var tall := lerpf(.5,3.5,far)*lerpf(.75,1.1,.5+.5*sin(line[i].y*4.+line[i].x*3.))
		var up := pow(rng.randf(),1.25)*tall
		var y := ground(line[i].x,-4.)+up
		var off := .06+rng.randf()*(.30*(1.-up/tall)+.10)-RAKE*(y-8.)/(RIM_Y-8.)
		var p: Vector2 = line[i]+outs[i]*off
		var tint: String = ["8a5b3c","9c6d49","7b5236","a57d55","7d7440","6b7a38"][rng.randi()%(6 if up<1.4 else 5)]
		leaves.card(wall*Vector3(p.x+rng.randfn(0.,.08),y,p.y),Vector3(rng.randf_range(.018,.05),rng.randf_range(.07,.20),.002),tint,Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-.5,.35)))
	# 담 위 뜰의 나무(N238 H270·H315): 둥근 상록수, 붉은 단풍, 다듬은 떨기, 성근 나무 둘, 집 앞의 붉은 떨기
	for tree: Array in [[-10.6,-6.9,14.6,1.15,1.15,"dark",2200],[-9.7,-7.6,15.7,1.05,1.0,"red",1500],[-9.3,-6.6,15.2,.75,.8,"dark",1000],[-8.5,-6.5,14.55,1.05,.62,"moss",1500],
			[-6.9,-6.6,15.2,.62,.95,"thin",260],[-4.7,-6.5,14.7,.32,.85,"rust",330],[-1.2,-6.3,14.55,.92,.62,"plum",1500],[1.4,-6.2,14.0,1.0,.36,"rust",420]]:
		var tones: Array = {"dark":["35502b","43602f","2a4224","547038"],"red":["7a3a2a","93492f","5b5a30","45602f"],"moss":["6b7434","7f8238","565f2c","8f8c45"],
			"thin":["6e8040","8b8a48","a0703c"],"rust":["8a4433","a05a40","6e3a2e"],"plum":["6a3a30","7d4a34","4d4a2c","86583c"]}[tree[5]]
		var at := Vector3(tree[0],tree[2],tree[1])
		var low_end := Vector3(at.x,13.0,at.z)
		bar(low_end,at,.07,"4a3b2c")
		for k in 7:
			var way := Vector3(rng.randfn()*(tree[3] as float)*.45,rng.randf_range(.1,.8)*(tree[4] as float),rng.randfn()*(tree[3] as float)*.45)
			bar(low_end.lerp(at,.75),at+way,.022,"4a3b2c")
		for k in int(tree[6]):
			var dir := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
			# 가지마다 뭉쳐 윤곽이 고르지 않다.
			var swell := 1.+.34*bumps.get_noise_3d(dir.x*1.6+at.x*3.,dir.y*1.6,dir.z*1.6)
			leaf(at+dir*Vector3(tree[3],tree[4],tree[3])*swell*pow(rng.randf(),.28),rng.randf_range(.07,.13),tones[rng.randi()%tones.size()])

func leaf(at: Vector3,size: float,tint: String) -> void:
	leaves.card(wall*at,Vector3(size*.6,size,.002),tint,Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-1.1,.3)))

func ledge(_a: float) -> float:
	return LEDGE_Y

# 모서리가 닳고 겉이 울퉁불퉁한 돌 하나. at 은 이 틀의 자리, box 는 크기다.
func rock(at: Vector3,box: Vector3,tint: String,turn := Basis.IDENTITY,rough := .016,worn := .035) -> void:
	var half := box*.5
	var r := minf(worn,minf(half.x,minf(half.y,half.z))*.8)
	var core := half-Vector3.ONE*r
	var tone := Color(tint)
	var gain := rng.randf_range(.90,1.08)
	var shift := Vector2(rng.randf(),rng.randf())*3.
	for f in 6:
		var axis := f/2
		var n := Vector3.ZERO
		n[axis] = 1. if f%2 else -1.
		var u := Vector3.ZERO
		u[(axis+1)%3] = n[axis]
		var v := n.cross(u)
		var wide := absf(u.dot(box))
		var high := absf(v.dot(box))
		var nu := clampi(ceili(wide/.055),2,28)
		var nv := clampi(ceili(high/.055),2,14)
		var grid := []
		for j in nv+1:
			for i in nu+1:
				var p := n*half[axis]+u*wide*(float(i)/nu-.5)+v*high*(float(j)/nv-.5)
				var inside := p.clamp(-core,core)
				var out := (p-inside).normalized()
				var q := at+turn*(inside+out*r)
				q += turn*out*(rough*1.6*bumps.get_noise_3d(q.x*4.,q.y*4.,q.z*4.)+rough*bumps.get_noise_3d(q.x*13.,q.y*13.,q.z*13.)+rough*.5*bumps.get_noise_3d(q.x*34.,q.y*34.,q.z*34.))
				var dim := gain*(1.+.22*bumps.get_noise_3d(q.x*3.,q.y*3.,q.z*3.+20.))
				grid.append([wall*q,Vector2(p.dot(u),p.dot(v))+shift,Color(tone.r*dim,tone.g*dim,tone.b*dim)])
		for j in nv:
			for i in nu:
				var o := j*(nu+1)+i
				for k: int in [o,o+nu+2,o+1,o,o+nu+1,o+nu+2]:
					rocks.set_color(grid[k][2])
					rocks.set_uv(grid[k][1])
					rocks.add_vertex(grid[k][0])

func rock_span(a: Vector3,c: Vector3,deep: float,tall: float,tint: String) -> void:
	var way := (c-a).normalized()
	rock((a+c)*.5,Vector3(a.distance_to(c)+.05,tall,deep),tint,Basis(way,Vector3.UP,way.cross(Vector3.UP)).orthonormalized(),.009,.02)

func finish_rocks() -> void:
	rocks.generate_normals()
	rocks.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = "NicheRocks"
	node.mesh = rocks.commit()
	node.material_override = rough_stone(1.1)
	add_child(node)

# 돌단과 비석. 안쪽 벽은 막돌이고 위에서 뿌리가 내려온다.
func niche() -> void:
	var foot := func(a: float) -> float: return ground(a,-4.)-.2
	var ledge_back := func(a: float) -> float: return ledge(a)+.03
	skin(EDGE_A,STEP_A,[[foot,-3.98],[ledge,-4.08],[ledge_back,-4.95]],false,.03,"NicheLedge")
	skin(STEP_A,-.05,[[ledge,-4.50],[ledge_back,-4.95]],false,.02,"NicheLedgeEast")
	var high := func(_a: float) -> float: return 12.60
	skin(EDGE_A,-.02,[[ledge,-4.80],[high,-5.18]],false,.0,"NicheBack")
	for item: Array in [["NicheBack",Vector3(.25,.190,.120),Vector3(.52,.42,.275)],
			["NicheLedge",Vector3(.29,.245,.185),Vector3(.56,.48,.365)],["NicheLedgeEast",Vector3(.27,.225,.165),Vector3(.52,.44,.33)]]:
		var mat := (get_node(item[0] as String) as MeshInstance3D).material_override as ShaderMaterial
		mat.set_shader_parameter("rock_dark",item[1])
		mat.set_shader_parameter("rock_light",item[2])
	# 돌단 앞면. 마름모로 물린 누런 돌이고 맨 위는 얇은 시멘트 갓이다.
	var low_top := func(_a: float) -> float: return LEDGE_Y-.07
	var front := masonry([Vector2(EDGE_A,-4.02),Vector2(-3.1,-4.02),Vector2(STEP_A,-4.02)],foot,low_top,.09,2381,["b39e79","a08c69","bfab86","927f60","ab9672","a5957a"],Color(.55,.47,.35))
	front.mortar = .72
	front.roundness = .22
	front.chip = .015
	front.loose = Vector2(.26,.24)
	front.backing()
	front.diamonds(.31,.009,.036)
	set_stones(front,"NicheFront")
	var at := EDGE_A
	while at<STEP_A-.05:
		var wide := minf(rng.randf_range(.6,1.1),STEP_A-at)
		rock(Vector3(at+wide*.5,LEDGE_Y-.03,-4.13),Vector3(wide+.02,.09,.30),"a2967c",Basis.IDENTITY,.008,.02)
		at += wide
	# 안쪽 벽. 크고 납작한 막돌 사이를 누런 모르타르로 두껍게 메웠다.
	var inside := masonry([Vector2(EDGE_A,-5.02),Vector2(-2.9,-5.02),Vector2(-1.4,-5.02),Vector2(-.02,-5.02)],ledge,high,.30,2382,["b8a27d","a8946f","c1ae8a","9a9483","aba28d","9c8a69","b39b78"],Color(.58,.49,.35))
	inside.mortar = .90
	inside.roundness = .22
	inside.chip = .016
	inside.rise = 0.
	inside.snug = true
	inside.rubble(.44,.31,[],.006,.030)
	inside.backing()
	set_stones(inside,"NicheInside")
	# 동쪽 구석은 시멘트를 덧발라 매끈하고, 위로 갈수록 돌이 드러난다.
	for k in 7:
		var a := -1.30+k*.19
		var tall := 1.15+k*.17+rng.randf_range(-.08,.08)
		rock(Vector3(a,LEDGE_Y+tall*.5,-4.80-tall*.03),Vector3(.24,tall,.14),"cdbd9c",Basis.IDENTITY,.012,.03)
	# 벽에 기대 세운 윗머리 둥근 비석 다섯. 키가 저마다 다르고 앞에는 검은 돌상이 있다(N238 H000·H315).
	for item: Array in [[-3.92,11.24,.25],[-3.27,11.48,.27],[-2.64,11.60,.29],[-1.98,11.14,.27],[-1.52,11.04,.22]]:
		var a: float = item[0]
		var top: float = item[1]
		var wide: float = item[2]
		var low := LEDGE_Y+.86
		var tint := "b9ad90"
		b(a,(low+top)*.5,-4.70,wide,top-low,.13,"2#"+tint)
		for k in 7:
			var up := (k+.5)/7.
			b(a,top+wide*.42*up,-4.70,wide*sqrt(1.-up*up),wide*.062,.13,"2#"+tint)
		# 테를 남기고 얕게 파낸 글 자리
		b(a,(low+top)*.5+.03,-4.632,wide*.66,(top-low)*.86,.006,"2#9a8f76")
		for k in 5:
			b(a,lerpf(top-.08,low+.14,k/4.),-4.627,wide*.16,.035,.004,"2#6f6654")
		if a>-1.9:
			continue
		rock(Vector3(a,LEDGE_Y+1.00,-4.47),Vector3(.42,.06,.26),"4b4842",Basis.IDENTITY,.004,.012)
		b(a,LEDGE_Y+.92,-4.52,.30,.10,.10,"1c1a17")
		for x: float in [-.15,.15]:
			rock(Vector3(a+x,LEDGE_Y+.90,-4.45),Vector3(.06,.16,.18),"4b4842",Basis.IDENTITY,.004,.012)
	# 두 단으로 쌓은 받침돌
	for row: Array in [[.20,.40,-4.46,.36],[.62,.42,-4.56,.30]]:
		var a := EDGE_A+.12
		while a<-1.45:
			var w := rng.randf_range(.34,.62)
			rock(Vector3(a+w*.5,LEDGE_Y+(row[0] as float),row[2]),Vector3(w-.012,row[1],row[3]),["a3967a","b0a489","958869","aea38b"][rng.randi()%4],Basis.IDENTITY,.010,.025)
			a += w
	# 블록담을 받친 시멘트 보와, 그 밑으로 드문드문 튀어나온 돌 머리
	b(-2.25,12.66,-4.98,4.5,.15,.46,"2#9a9079")
	for item: Array in [[-3.85,.26,.20],[-3.05,.40,.26],[-2.60,.42,.28],[-1.62,.26,.30],[-1.22,.40,.26],[-.62,.34,.34],[-.20,.42,.36],[.35,.50,.30],[1.15,.46,.26]]:
		rock(Vector3(item[0],12.58-(item[2] as float)*.5,-4.86),Vector3(item[1],item[2],.52),["b3a688","9d8f70","c0b498"][rng.randi()%3],Basis(Vector3.UP,rng.randf_range(-.12,.12))*Basis(Vector3.BACK,rng.randf_range(-.08,.08)),.018,.045)
	# 늘어진 마른 뿌리와 붉은 잎
	for k in 34:
		var x := rng.randf_range(-4.2,-.3)
		var long := rng.randf_range(.25,1.25)
		var from := Vector3(x,12.55,-4.78)
		for j in 4:
			var to := from+Vector3(rng.randfn(0.,.07),-long*.25,-.015)
			bar(from,to,.010,"6a4a30")
			for n in 5:
				leaf(from.lerp(to,rng.randf())+Vector3(rng.randfn(0.,.07),0,rng.randf()*.05),rng.randf_range(.035,.075),["8a4b2a","a0683a","6d5a30","b98a45"][rng.randi()%4])
			from = to
	guard_line(Vector2(EDGE_A,-3.86),Vector2(STEP_A,-3.86))

# 돌단 옆으로 오르는 닳은 돌계단 여섯 단. 위는 울타리로 막힌 자리라 걷지 않는다.
func stairs() -> void:
	const TONES := ["94897a","877c6c","9c9282","8d8372"]
	for k in 6:
		var d := -2.72-k*.255
		var y := lerpf(ground(-.8,-2.72),LEDGE_Y,(k+1)/6.)
		# 밑단일수록 오른쪽으로 벌어진다.
		var a := STEP_A+.03-.02*k+.10*(1.-k/5.)
		var to := lerpf(-.02,STEP_END,minf(k/3.,1.))
		var turn := Basis(Vector3.UP,rng.randf_range(-.05,.05)+.07*(1.-k/5.))
		var mid := lerpf(a,to,rng.randf_range(.38,.62))
		for run: Array in ([[a,mid],[mid,to]] if k%2 else [[a,to]]):
			rock(Vector3((run[0]+run[1])*.5,y-.17,d-.25),Vector3(run[1]-run[0]-.004,.34,.52),TONES[rng.randi()%4],turn,.022,.018)
	# 왼쪽은 허물어진 막돌, 오른쪽은 계단을 따라 내려오는 거무스름한 돌난간
	for item: Array in [[-1.50,8.42,-2.98,.24,.34,.34],[-1.56,8.66,-3.32,.26,.50,.36],[-1.60,8.92,-3.66,.24,.62,.36],[-1.44,8.30,-2.74,.20,.20,.24]]:
		rock(Vector3(item[0],item[1],item[2]),Vector3(item[3],item[4],item[5]),["75695a","837767","6a6052"][rng.randi()%3],Basis(Vector3.UP,rng.randf_range(-.3,.3))*Basis(Vector3.BACK,rng.randf_range(-.15,.15)),.034,.025)
	# 두 장의 긴 판을 비탈에 맞춰 눕혔다.
	for k in 2:
		rock(Vector3(-.27+k*.13,LEDGE_Y-.10-k*.62,-3.78+k*.74),Vector3(.16,.44,.86),["625b50","6d655a"][k],Basis(Vector3.RIGHT,.70),.022,.02)
	guard_line(Vector2(STEP_A,-2.60),Vector2(STEP_END+.5,-2.60))
	guard_line(Vector2(STEP_A,-3.1),Vector2(STEP_END+.4,-3.1))
	guard_line(Vector2(STEP_END+.5,-2.60),Vector2(STEP_END+.3,-4.2))
	guard_line(Vector2(STEP_A,-2.60),Vector2(STEP_A,-3.86))

# 돌단 앞을 막은 검은 쇠난간. 서쪽 끝은 벽 쪽으로 꺾이고, 동쪽 1.1m에는 녹색 그물을 덧댔다.
func rails() -> void:
	const IRON_TINT := "2c2f2c"
	for run: Array in [[Vector2(EDGE_A+.07,-4.62),Vector2(EDGE_A+.07,-4.16),1.10,.115],[Vector2(EDGE_A+.07,-4.16),Vector2(STEP_A,-4.12),1.10,.115],[Vector2(STEP_A,-4.20),Vector2(-.36,-4.55),.62,.085]]:
		var from: Vector2 = run[0]
		var to: Vector2 = run[1]
		var tall: float = run[2]
		var tint := IRON_TINT if tall>1. else "6b5a4a"
		var count := maxi(1,roundi(from.distance_to(to)/(run[3] as float)))
		for i in count+1:
			var p := from.lerp(to,float(i)/count)
			var post := i%10==0 or i==count
			b(p.x,LEDGE_Y+tall*.5+.03,p.y,.040 if post else .019,tall,.040 if post else .019,tint)
		for h: float in [.10,tall+.02]:
			bar(Vector3(from.x,LEDGE_Y+h,from.y),Vector3(to.x,LEDGE_Y+h,to.y),.034,tint)
	const NET := "3f8668"
	for i in 23:
		b(STEP_A-1.10+i*.05,LEDGE_Y+.46,-4.075,.006,1.30,.006,NET)
	for i in 27:
		b(STEP_A-.55,LEDGE_Y-.19+i*.05,-4.075,1.10,.006,.006,NET)
	# 난간에서 흰 옹벽으로 건너지른 파란 장대
	bar(Vector3(STEP_A-.1,LEDGE_Y+1.16,-4.12),Vector3(.55,LEDGE_Y+1.10,-4.52),.022,"6f9fc4")

# 울타리 기둥과 갈색 말뚝을 잇는 흰 줄. 가운데가 조금 처진다.
func rope() -> void:
	var a := spot(LATTICE.x,LATTICE.y)+Vector3.UP*.86
	var c := spot(POST.x,POST.y)+Vector3.UP*.80
	piece(spot(POST.x,POST.y)+Vector3.UP*.5,Vector3(.055,1.0,.055),"6d4a38")
	piece(spot(POST.x,POST.y)+Vector3.UP*.02,Vector3(.16,.05,.16),"6a675f")
	var last := a
	const PARTS := 60
	for i in range(1,PARTS+1):
		var t := float(i)/PARTS
		var next := a.lerp(c,t)-Vector3.UP*sin(PI*t)*.16
		span(last,next,.020,.020 if i%2 else .026,"d8d8d2" if i%2 else "bfc0bb")
		last = next
	for item: Array in [[a,.10],[c,.07]]:
		for k in 3:
			piece((item[0] as Vector3)-Vector3.UP*(.03+k*.035),Vector3(.085,.022,.085),"d8d8d2")
	# 말뚝에서 주차장 바닥으로 늘어진 줄 끝
	bar_world(c,spot(POST.x+.5,POST.y-1.0)+Vector3.UP*.03)
	guard_line(LATTICE,POST)

func bar_world(from: Vector3,to: Vector3) -> void:
	span(from,to,.016,.016,"cfcfc9")
