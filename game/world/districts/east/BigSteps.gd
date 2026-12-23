extends "res://world/districts/east/SchoolFront.gd"
## 학교 앞 큰 계단. N179·N189 사진에서 읽었다.
## 넓은 화강암 단, 도로 쪽의 낮은 담, 석축 쪽의 긴 갓돌이다. 지도판·공중전화·가로등 같은 소품은 StepsProps.gd에 있다.
## 단의 자리와 높이는 tools/world/grove_steps.py를 따른다.

func build_big(records: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	if not records.has("LN039") or not records.has("LN039_upper"):
		push_error("[town] 큰 계단 자료 누락")
		return
	granite(records.LN039.lips,village,"BigGranite")
	granite(records.LN039_upper.lips,village,"BigGraniteUpper")
	edges(records.LN039.lips,village)
	upper_edges(records.LN039_upper.lips,village)
	# 석축 뒤로 땅이 비는 곳을 메운다.
	prism([Vector2(231.6,135.6),Vector2(238.2,135.35),Vector2(239.1,136.7),Vector2(239.7,138.4),Vector2(231.6,137.6)],10.6,15.2,"s#6f6a5c")
	close("BigSteps_")
	apron(village)
	# 길가 석축 위의 소나무는 SchoolRoad.gd에 있다.
	pines([[Vector3(231.0,14.6,-137.4),1.1],[Vector3(235.3,15.2,-136.6),1.75],[Vector3(238.2,15.2,-137.2),1.45]])
	finish_tubes(tubes,14)
	close("BigStepsFoot_")

# 광장의 네모돌을 계단 발치와 타일 길까지 이어 깐다(N189). 옛 아스팔트 조각과 도랑 덮개가 그 밑에 남는다.
# 무늬는 Ground.gdshader가 땅의 자리로 그리므로 광장 돌과 줄이 맞는다.
# 첫 변과 끝 변은 가운데 판석 띠의 줄눈(Ground.gdshader의 p.x 1.66)을 그대로 따라가 옛 돌을 모두 덮는다.
const APRON := [Vector2(242.29,125.01),Vector2(240.13,127.89),Vector2(238.16,129.41),Vector2(238.08,129.80),Vector2(239.17,129.86),Vector2(239.21,132.0),Vector2(242.2,131.4),Vector2(242.62,130.6),Vector2(242.82,129.5),
	Vector2(242.74,128.1),Vector2(242.62,127.0),Vector2(243.08,125.3)]

func ground_y(p: Vector2,fallback: float) -> float:
	var y: float = level_of.call(Vector2(p.x,-p.y))
	return y if is_finite(y) else fallback

func apron(village: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	# UV.y -640은 돌 포장 표식이다(plaza.py).
	st.set_uv(Vector2(3.,-640.))
	st.set_color(Color(.47,.46,.445))
	var ring := PackedVector2Array(APRON)
	const CELL := .25
	for i in 25:
		for j in 29:
			var low := Vector2(237.2+i*CELL,125.2+j*CELL)
			var cell := PackedVector2Array([low,low+Vector2(CELL,0),low+Vector2(CELL,CELL),low+Vector2(0,CELL)])
			for part: PackedVector2Array in Geometry2D.intersect_polygons(cell,ring):
				var index := Geometry2D.triangulate_polygon(part)
				for k in range(0,index.size(),3):
					var tri := [part[index[k]],part[index[k+1]],part[index[k+2]]]
					# 위에서 보아 시계 방향이 앞면이다. 북쪽이 -z라 평면의 방향과 뒤집힌다.
					if ((tri[1]-tri[0]) as Vector2).cross(tri[2]-tri[0])>0.:
						tri.reverse()
					for q: Vector2 in tri:
						# 판석 띠와 만나는 끝은 종잇장만큼만 띄운다.
						var gap := minf(q.distance_to(Geometry2D.get_closest_point_to_segment(q,APRON[0],APRON[1])),q.distance_to(Geometry2D.get_closest_point_to_segment(q,APRON[0],APRON[-1])))
						# 첫 단 밑으로 들어가는 자리는 단 앞의 바닥 높이를 쓴다.
						var spot := q+Vector2(.24,0) if q.x<239.45 and q.y>129.8 else q
						st.add_vertex(Vector3(q.x,ground_y(spot,11.1)+lerpf(.007,.022,smoothstep(.05,.8,gap)),-q.y))
	var node := MeshInstance3D.new()
	node.name = "PlazaApron"
	node.mesh = st.commit()
	node.material_override = village.finish("Paving")
	add_child(node)
	# 풀밭과 만나는 낮은 돌 테두리. 꺾이는 자리를 둥글게 이어 돌 사이가 벌어지지 않는다.
	var path := PackedVector2Array()
	for i in range(6,11):
		for k in 8:
			path.append((APRON[i] as Vector2).cubic_interpolate(APRON[i+1],APRON[i-1] if i>6 else APRON[i],APRON[mini(i+2,11)],k/8.))
	path.append(APRON[11])
	var edging := SurfaceTool.new()
	edging.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 189
	for k in path.size()/2:
		var from := path[k*2]
		var to := path[mini(k*2+2,path.size()-1)]
		var out := (to-from).normalized().orthogonal()*-.045
		if out.x<0.:
			out = -out
		var a := Vector3(from.x+out.x,ground_y(from,11.1)-.05,-from.y-out.y)
		var c := Vector3(to.x+out.x,ground_y(to,11.1)-.05,-to.y-out.y)
		Stones.block(edging,Transform3D(Basis.looking_at(c-a),(a+c)*.5),Vector3(.20,.24,a.distance_to(c)+.004),Color(["8d8a83","97938b","827f79"][k%3]),rng,.014)
	Stones.blocks_done(edging,self,village,"ApronEdge",true)

# 모서리가 닳고 알갱이가 보이는 화강암 단(N179). 이음매와 깨진 자리는 시멘트로 때웠다. 땜질 자리는 추정이다.
const GRAIN := ["8a8e92","95999c","7f8388","9a9da0","868a8e","909498"]
const PATCH := "cbc8bf"

func granite(lips: Array,village: Node3D,label: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 179
	for i in lips.size():
		var a := foot_of(lips[i],0)
		var c := foot_of(lips[i],1)
		# 양 끝을 옆 담과 갓돌 밑으로 조금 넣어 밑바탕이 드러나지 않게 한다.
		var over := (c-a).normalized()*.11
		a -= over
		c += over
		var up := Vector3(lips[i][6],0,-lips[i][7]).normalized()
		var deep := .42
		if i+1<lips.size():
			var mid := (foot_of(lips[i+1],0)+foot_of(lips[i+1],1)-a-c)*.5
			deep = clampf(absf(mid.dot(up))+.07,.3,.78)
		var cuts := [0.,rng.randf_range(.24,.36),rng.randf_range(.58,.72),1.] if i%3 else [0.,rng.randf_range(.42,.58),1.]
		for k in cuts.size()-1:
			slab(st,a.lerp(c,cuts[k]),a.lerp(c,cuts[k+1]),up,deep,Color(GRAIN[rng.randi()%6]).lightened(rng.randf()*.08),rng)
			if k>0:
				mortar(st,a.lerp(c,cuts[k]),(c-a).normalized(),up,deep,rng)
		if rng.randf()<.55:
			mortar(st,a.lerp(c,rng.randf_range(.1,.9)),(c-a).normalized(),up,deep*.55,rng)
	st.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = st.commit()
	node.material_override = Stones.speckle(village)
	add_child(node)

func quad_of(st: SurfaceTool,q: Array,tones: Array,out: Vector3) -> void:
	var n: Vector3 = ((q[1]-q[0]) as Vector3).cross(q[2]-q[0]).normalized()
	var flip := n.dot(out)>0.
	st.set_normal(n if flip else -n)
	for k: int in ([0,2,1,0,3,2] if flip else [0,1,2,0,2,3]):
		st.set_color(tones[k])
		st.set_uv(Vector2.ZERO)
		st.add_vertex(q[k])

func slab(st: SurfaceTool,from: Vector3,to: Vector3,up: Vector3,deep: float,tone: Color,rng: RandomNumberGenerator) -> void:
	var along := (to-from).normalized()
	var n := maxi(2,roundi(from.distance_to(to)/.16))
	var worn := tone.lightened(.10)
	var grime := tone.darkened(.38)
	var rows := []
	for i in n+1:
		var p := (from+along*.006).lerp(to-along*.006,float(i)/n)
		var chip := rng.randf_range(0.,.012)+(.022 if rng.randf()<.08 else 0.)
		# 앞면 아래, 앞면 위, 닳은 모서리, 디딤면 가운데, 안쪽 구석
		rows.append([p-up*.035-Vector3.UP*.29,p-up*(.037-chip*.4)-Vector3.UP*(.016+chip),p-up*(.018-chip)+Vector3.UP*.012,
			p+up*deep*.55+Vector3.UP*rng.randf_range(.014,.019),p+up*(deep-.02)+Vector3.UP*.018])
	var shade := [grime,tone,worn,tone,grime]
	for i in n:
		for j in 4:
			quad_of(st,[rows[i][j],rows[i][j+1],rows[i+1][j+1],rows[i+1][j]],[shade[j],shade[j+1],shade[j+1],shade[j]],-up if j==0 else Vector3.UP)

# 이음매를 따라 번진 시멘트. 디딤면에서 앞면으로 흘러내린다.
func mortar(st: SurfaceTool,at: Vector3,along: Vector3,up: Vector3,deep: float,rng: RandomNumberGenerator) -> void:
	var tone := Color(PATCH).darkened(rng.randf()*.14)
	var tones := [tone,tone,tone,tone]
	var wide := rng.randf_range(.007,.018)
	var foot := wide*rng.randf_range(.8,1.7)
	var drop := rng.randf_range(.06,.17)
	var lift := Vector3.UP*.022
	var face := -up*.042
	quad_of(st,[at-along*wide-up*.028+lift,at-along*wide*.6+up*deep*.9+lift,at+along*wide*.6+up*deep*.9+lift,at+along*wide-up*.028+lift],tones,Vector3.UP)
	var edges_at := []
	for j in 5:
		var t := j/4.
		var half := lerpf(wide,foot,t*t)
		var low := face-Vector3.UP*(-.008+t*drop)
		edges_at.append([at-along*(half+rng.randf_range(-.006,.006))+low,at+along*(half*rng.randf_range(.6,1.))+low])
	for j in 4:
		quad_of(st,[edges_at[j+1][0],edges_at[j][0],edges_at[j][1],edges_at[j+1][1]],tones,-up)

func foot_of(lip: Array,k: int) -> Vector3:
	return Vector3(lip[k*3],lip[k*3+2],-lip[k*3+1])

# 아래 계단의 석축 쪽. 도로 쪽 석축과 담은 SchoolRoad.gd가 놓는다.
func edges(lips: Array,village: Node3D) -> void:
	var out := (foot_of(lips[0],0)-foot_of(lips[0],1)).normalized()
	# 석축 쪽의 길고 넓은 화강암 갓돌
	var side := -out
	var low := foot_of(lips[0],1)+side*.30+Vector3(.15,.06,0)
	var high := foot_of(lips[-1],1)+side*.30+Vector3(0,.10,0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 391
	curb(st,low,high,Vector2(.40,.26),1.15,rng)
	Stones.blocks_done(st,self,village,"BigCurb",true)

# 두 점 사이를 길이가 조금씩 다른 돌로 잇는다. size는 너비와 두께다.
func curb(st: SurfaceTool,a: Vector3,c: Vector3,size: Vector2,long: float,rng: RandomNumberGenerator) -> void:
	var n := maxi(1,roundi(a.distance_to(c)/long))
	var cuts := [0.]
	for k in range(1,n):
		cuts.append((k+rng.randf_range(-.16,.16))/n)
	cuts.append(1.)
	var turn := Basis.looking_at(c-a)
	for k in n:
		var from := a.lerp(c,cuts[k])
		var to := a.lerp(c,cuts[k+1])
		var off := turn*Vector3(rng.randf_range(-.008,.008),rng.randf_range(-.006,.006),0)
		Stones.block(st,Transform3D(turn,(from+to)*.5+off),Vector3(size.x,size.y,from.distance_to(to)-.010),Color(GRAIN[rng.randi()%6]),rng)

# 위쪽 굽은 계단의 낮은 담. 막는 선은 옛 난간 자리와 같다.
func upper_edges(lips: Array,village: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 392
	for k in 2:
		var prev := Vector3.ZERO
		for i in range(0,lips.size(),2):
			var a := foot_of(lips[i],k)
			var other := foot_of(lips[i],1-k)
			var out := (a-other)
			out.y = 0.
			var p := a+out.normalized()*.27
			if i>0 and not (k==0 and i>=20 and i<=23):
				span(prev+Vector3.UP*.08,p+Vector3.UP*.08,.30,.72,"rubble")
				curb(st,prev+Vector3.UP*.47,p+Vector3.UP*.47,Vector2(.38,.11),.9,rng)
			prev = p
	Stones.blocks_done(st,self,village,"UpperCurb",true)
