extends "res://world/roads/CarPark.gd"
## N238 월세 주차장 서쪽. 둥글게 돌아가는 분홍빛 돌담, 비석을 세운 움푹한 자리와 돌단, 다섯 단 돌계단, 흰 줄.
## 좌표 틀은 CarPark.gd와 같다(x 길을 따라 동쪽, z 선로 쪽). N223과 N238의 방위로 자리를 맞췄고 높이는 비례로 추정했다.
const EDGE_A := -4.5
const STEP_A := -1.72
const STEP_END := -.52
# 담 밑선. 첫 점은 움푹한 자리의 안쪽 모서리다.
const CURVE := [Vector2(-4.5,-4.95),Vector2(-4.5,-3.95),Vector2(-5.3,-3.86),Vector2(-6.2,-3.86),Vector2(-7.1,-3.96),Vector2(-7.95,-4.18),
	Vector2(-8.7,-4.50),Vector2(-9.4,-4.92),Vector2(-10.1,-5.45)]
const POST := Vector2(.2,-.95)
const LATTICE := Vector2(-4.6,-.95)
var feet := PackedVector3Array()
var tubes := {}
var leaves: Node3D
var rng := RandomNumberGenerator.new()

func build_niche(village: Node3D) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rng.seed = 238
	stone_scale = 1.95
	var along := Vector3(8.57,0,-6.22).normalized()
	wall = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),FRAME_AT)
	leaves = preload("res://world/districts/east/ShrineSteps.gd").new()
	add_child(leaves)
	round_wall()
	niche()
	stairs()
	rails()
	rope()
	finish_tubes(tubes,10)
	close("StoneNiche_")
	leaves.finish_cards("StoneNicheLeaves",90.)

func top_y(a: float) -> float:
	return lerpf(12.30,11.95,smoothstep(-7.,-10.1,a))

func guard_line(from: Vector2,to: Vector2) -> void:
	var count := maxi(1,ceili(from.distance_to(to)/.4))
	for i in count+1:
		var p := from.lerp(to,float(i)/count)
		feet.append(spot(p.x,p.y))

# 밑선을 25 cm 간격으로 나눈 점과 바깥 방향
func fine_curve() -> Array:
	var out := []
	for i in CURVE.size()-1:
		var a: Vector2 = CURVE[i]
		var c: Vector2 = CURVE[i+1]
		var count := maxi(1,ceili(a.distance_to(c)/.25))
		for k in count:
			out.append(a.lerp(c,float(k)/count))
	out.append(CURVE[-1])
	return out

func round_wall() -> void:
	var line := fine_curve()
	var normals: Array[Vector2] = []
	for i in line.size():
		var u: Vector2 = (line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).normalized()
		normals.append(Vector2(-u.y,u.x)*-1.)
	# 바깥은 선로 쪽(+z)이다.
	for i in normals.size():
		if normals[i].y<-.2 or (absf(normals[i].y)<.2 and normals[i].x<0.):
			normals[i] = -normals[i]
	const ROWS := 13
	const BATTER := .62
	for band: Array in [[-99.,-5.95,Vector3(.35,.285,.255),Vector3(.66,.555,.50),"RoundWallPink"],[-5.95,99.,Vector3(.30,.255,.195),Vector3(.57,.495,.385),"RoundWallTan"]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ids := []
		for i in line.size():
			if line[i].x>=band[0]-.3 and line[i].x<=band[1]+.05:
				ids.append(i)
		var run := 0.
		var noise := FastNoiseLite.new()
		noise.frequency = 1.4
		for n in ids.size():
			var i: int = ids[n]
			var p: Vector2 = line[i]
			if n>0:
				run += p.distance_to(line[ids[n-1]])
			var low := ground(p.x,p.y)-.25
			var high := top_y(p.x)
			for j in ROWS+1:
				var t := float(j)/ROWS
				var y := lerpf(low,high,t)
				var q := p-normals[i]*(BATTER*t*(1. if i>0 else .0))+normals[i]*noise.get_noise_2d(i*.25,y)*.07
				st.set_uv(Vector2(run,y-low)*1.6)
				st.set_color(Color(0,clampf((high-y)/4.,0.,1.),0))
				st.add_vertex(wall*Vector3(q.x,y,q.y))
		var wide := ROWS+1
		for n in ids.size()-1:
			for j in ROWS:
				var q := n*wide+j
				for k: int in [0,wide,1,1,wide,wide+1]:
					st.add_index(q+k)
		st.generate_normals()
		var mat := surface(false)
		mat.set_shader_parameter("rock_dark",band[2])
		mat.set_shader_parameter("rock_light",band[3])
		mat.set_shader_parameter("moss_amount",.16)
		var node := MeshInstance3D.new()
		node.name = band[4]
		node.mesh = st.commit()
		node.material_override = mat
		node.visibility_range_end = 220.
		add_child(node)
	# 위에 한 줄 두른 회색 블록과 갓, 그 뒤의 흙
	for i in range(1,line.size()-1):
		if line[i].x>-4.51:
			continue
		var a: Vector2 = line[i]-normals[i]*.70
		var c: Vector2 = line[i+1]-normals[i+1]*.70
		for k in 3:
			var y0 := top_y(line[i].x)+.07+k*.185
			var y1 := top_y(line[i+1].x)+.07+k*.185
			span(wall*Vector3(a.x,y0,a.y),wall*Vector3(c.x,y1,c.y),.15,.176,["2#a5a298","2#9b978c","2#aca99f"][(i/2+k)%3])
		span(wall*Vector3(a.x,top_y(line[i].x)+.56,a.y),wall*Vector3(c.x,top_y(line[i+1].x)+.56,c.y),.20,.05,"2#b3b0a6")
		var back := -5.35
		if minf(a.y,c.y)>back+.1:
			var mid := (a+c)*.5
			b(mid.x,top_y(mid.x)+.20,(mid.y+back)*.5,absf(a.x-c.x)+.04,.5,mid.y-back,"4c4331")
	# 담 밑의 낮은 콘크리트 턱과 잡초
	for i in 8:
		var a := Vector2(-4.95-i*.36,-3.52-.012*i*i*.35)
		var c := Vector2(-4.95-(i+1)*.36,-3.52-.012*(i+1)*(i+1)*.35)
		span(spot(a.x,a.y)+Vector3.UP*.09,spot(c.x,c.y)+Vector3.UP*.09,.34,.26,["2#8e8a7e","2#858175"][i%2])
	for k in 260:
		var a := rng.randf_range(-7.9,-2.0)
		var d := -3.32-rng.randf()*.05 if a<-4.7 else -3.86+rng.randf()*.06
		if sin(a*5.1)+sin(a*2.3)<.1:
			continue
		leaf(Vector3(a,ground(a,d)+rng.randf()*.10+.02,d),rng.randf_range(.05,.10),["5f7a35","71883d","4c662c"][rng.randi()%3])
	# 담 위쪽에 매달린 덤불과 서쪽 끝의 마른 덩굴
	for k in 420:
		var v := Vector2(rng.randfn(0.,.20),rng.randfn(0.,.34))
		leaf(Vector3(-5.75+v.x,11.35+v.y,-4.22+rng.randf_range(-.10,.16)-(v.y+.3)*.12),rng.randf_range(.07,.12),["5d7a37","6d8a43","4a642d"][rng.randi()%3])
	for k in 900:
		var t := rng.randf()
		var a := lerpf(-8.0,-10.0,sqrt(rng.randf()))
		var d := lerpf(-4.15,-5.35,clampf((a+7.95)/-2.15,0.,1.))
		var y := ground(a,d)+t*t*3.2
		leaf(Vector3(a,y,d+.10-t*.3+rng.randf()*.12),rng.randf_range(.06,.12),["7d6a3a","8f7440","6c5a34","66702f"][rng.randi()%4])
	# 담 위 화단의 둥근 떨기나무
	for bush: Array in [[-6.0,.46,"g"],[-6.9,.40,"r"],[-7.8,.50,"g"],[-8.7,.42,"g"],[-5.2,.32,"r"]]:
		var tones: Array = ["47632f","5b7838","6c7f3c"] if bush[2]=="g" else ["7c3f2c","925034","5e5a33"]
		var center := Vector3(bush[0],top_y(bush[0])+.62+(bush[1] as float)*.6,-4.95)
		for k in 420:
			var dir := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
			leaf(center+dir*(bush[1] as float)*rng.randf_range(.72,1.06)*Vector3(1.15,.85,.8),rng.randf_range(.07,.12),tones[rng.randi()%3])
	for i in range(1,CURVE.size()-1):
		var inset := Vector2(0,.12)
		guard_line(CURVE[i]+inset,CURVE[i+1]+inset)

func leaf(at: Vector3,size: float,tint: String) -> void:
	leaves.card(wall*at,Vector3(size*.6,size,.002),tint,Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-1.1,.3)))

func ledge(a: float) -> float:
	return ground(a,-4.)+1.12

# 돌단과 비석. 안쪽 벽은 그늘진 갈색 돌이고 위에서 뿌리가 내려온다.
func niche() -> void:
	var foot := func(a: float) -> float: return ground(a,-4.)-.2
	var ledge_back := func(a: float) -> float: return ledge(a)+.03
	skin(EDGE_A,STEP_A,[[foot,-3.98],[ledge,-4.08],[ledge_back,-4.95]],false,.03,"NicheLedge")
	skin(STEP_A,-.05,[[ledge,-4.50],[ledge_back,-4.95]],false,.02,"NicheLedgeEast")
	var high := func(_a: float) -> float: return 12.0
	skin(EDGE_A,-.02,[[ledge,-4.60],[high,-5.02]],false,.07,"NicheBack")
	for item: Array in [["NicheBack",Vector3(.25,.190,.120),Vector3(.52,.42,.275)],
			["NicheLedge",Vector3(.29,.245,.185),Vector3(.56,.48,.365)],["NicheLedgeEast",Vector3(.27,.225,.165),Vector3(.52,.44,.33)]]:
		var mat := (get_node(item[0] as String) as MeshInstance3D).material_override as ShaderMaterial
		mat.set_shader_parameter("rock_dark",item[1])
		mat.set_shader_parameter("rock_light",item[2])
	# 비석 넷과 그 앞의 검은 돌
	for item: Array in [[-3.65,.24,.80],[-3.10,.27,.88],[-2.55,.25,.74],[-1.98,.24,.82]]:
		var a: float = item[0]
		var y := ledge(a)
		b(a,y+.07,-4.42,.46,.16,.34,"2#6b675c")
		b(a,y+.15+(item[2] as float)*.5,-4.45,item[1],item[2],.15,"2#aaa392")
		b(a,y+.17+(item[2] as float),-4.45,(item[1] as float)*.72,.06,.13,"2#a09a89")
		b(a+.27,y+.17,-4.38,.20,.24,.20,"2#3d3b37")
	# 블록담 밑으로 튀어나온 돌 머리
	var a := EDGE_A+.1
	while a<-.1:
		var w := rng.randf_range(.26,.46)
		b(a+w*.5,12.02+rng.randf_range(-.05,.05),-4.90,w-.05,rng.randf_range(.24,.34),rng.randf_range(.36,.56),["2#8a7b60","2#7c6e55","2#978769"][rng.randi()%3])
		a += w
	b(-2.25,12.32,-5.02,4.6,.26,.42,"2#9b927d")
	# 늘어진 마른 뿌리와 붉은 잎
	for k in 22:
		var x := rng.randf_range(-4.3,-.4)
		var long := rng.randf_range(.5,1.6)
		bar(Vector3(x,11.9,-4.80),Vector3(x+rng.randf_range(-.15,.15),11.9-long,-4.70),.016,"5d4329")
		for j in 9:
			leaf(Vector3(x+rng.randf_range(-.16,.16),11.9-long*rng.randf(),-4.66+rng.randf()*.05),rng.randf_range(.05,.09),["8a4b2a","a0683a","6d5a30"][rng.randi()%3])
	guard_line(Vector2(EDGE_A,-3.86),Vector2(STEP_A,-3.86))

# 돌단 옆으로 오르는 막돌 계단 다섯 단. 위는 울타리로 막힌 자리라 걷지 않는다.
func stairs() -> void:
	var tones := ["2#6f6858","2#625b4c","2#787060","2#5a5446","2#6b5f50"]
	for k in 5:
		var d := -3.10-k*.29
		var y := ground(-1.1,d)
		var rise := 1.12*(k+1)/5.
		var a := STEP_A+.02
		var part := 0
		while a<STEP_END-.08:
			# 디딤돌은 크기와 앞선이 제각각이다. 밑에는 작은 돌을 괸다(N238 H315).
			var w := minf(rng.randf_range(.24,.58),STEP_END-a)
			if STEP_END-a-w<.14:
				w = STEP_END-a
			var turn := Basis(Vector3.UP,rng.randf_range(-.10,.10))*Basis(Vector3.BACK,rng.randf_range(-.05,.05))
			var cap := rng.randf_range(.10,.14)
			var out := rng.randf_range(-.035,.035)
			piece(wall*Vector3(a+w*.5,y+rise-cap*.5+rng.randf_range(-.018,.012),d-.18+out),Vector3(w-.012,cap,.42),tones[(k*2+part)%5],wall.basis*turn)
			var under := a
			while under<a+w-.05:
				var small := minf(rng.randf_range(.13,.24),a+w-under)
				b(under+small*.5,y+(rise-cap)*.5-.03,d-.20+rng.randf_range(-.02,.02),small-.018,rise-cap+.04,.36,tones[rng.randi()%5])
				under += small
			a += w
			part += 1
	# 계단 양옆의 큰 돌
	for item: Array in [[STEP_END+.10,-3.4,.34],[STEP_END+.14,-3.85,.72],[STEP_END+.12,-4.3,1.05]]:
		b(item[0],ground(-.5,item[1])+(item[2] as float)*.5-.05,item[1],.26,item[2]+.1,.46,tones[rng.randi()%5])
	guard_line(Vector2(STEP_A+.1,-3.02),Vector2(STEP_END+.1,-3.02))
	guard_line(Vector2(STEP_END+.1,-3.02),Vector2(STEP_END+.2,-4.2))
	guard_line(Vector2(STEP_A,-3.02),Vector2(STEP_A,-3.86))

# 서쪽은 검은 난간, 계단 쪽은 녹색 철망 문
func rails() -> void:
	for run: Array in [[EDGE_A+.06,-2.50,-4.14,.92,"232826",.115],[-2.50,STEP_A+.05,-4.08,1.0,"2f6b52",.075],[STEP_A+.05,-.35,-4.60,.72,"3a3a34",.12]]:
		var from: float = run[0]
		var to: float = run[1]
		var d: float = run[2]
		var tall: float = run[3]
		var tint: String = run[4]
		var count := roundi((to-from)/(run[5] as float))
		for i in count+1:
			var a := lerpf(from,to,float(i)/count)
			b(a,ledge(a)+tall*.5+.03,d,.034 if i%8==0 else .017,tall,.034 if i%8==0 else .017,tint)
		for h: float in [.10,tall]:
			bar(Vector3(from,ledge(from)+h,d),Vector3(to,ledge(to)+h,d),.034,tint)

# 울타리 기둥과 갈색 말뚝을 잇는 흰 줄. 가운데가 조금 처진다.
func rope() -> void:
	var a := spot(LATTICE.x,LATTICE.y)+Vector3.UP*.82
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
