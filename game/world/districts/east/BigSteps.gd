extends "res://world/districts/east/SchoolFront.gd"
## 학교 앞 큰 계단. N179·N189 사진에서 읽었다.
## 넓은 화강암 단, 도로 쪽의 낮은 담, 석축 쪽의 긴 갓돌, 지붕 달린 마을 지도판과 붉은 가로등이다.
## 단의 자리와 높이는 tools/world/grove_steps.py를 따른다. 지도판의 글과 그림은 지어낸 것이다.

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
	map_board()
	public_phone()
	red_lamp()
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

# 지붕을 얹은 마을 지도판, 물확 화단과 작은 돌기둥
func map_board() -> void:
	var foot := Vector3(239.62,11.45,-135.0)
	var y := road_at(Vector2(240.6,134.4))
	if not is_nan(y):
		foot.y = y
	var look := Basis(Vector3.UP,.62)
	const WOOD := "4b372b"
	for x: float in [-.82,.82]:
		piece(foot+look*Vector3(x,1.25,0),Vector3(.11,2.6,.11),WOOD,look)
	piece(foot+look*Vector3(0,1.72,0),Vector3(1.55,1.10,.07),WOOD,look)
	piece(foot+look*Vector3(0,1.72,.04),Vector3(1.44,.98,.02),"cfd9c6",look)
	# 바다, 선로, 길, 집을 색 조각으로만 그린다.
	piece(foot+look*Vector3(0,1.34,.052),Vector3(1.44,.20,.006),"7fa9bd",look)
	piece(foot+look*Vector3(0,1.50,.054),Vector3(1.40,.018,.006),"4a4d50",look*Basis(Vector3.BACK,.05))
	for i in 7:
		piece(foot+look*Vector3(-.6+i*.2,1.82+.10*sin(i*2.1),.054),Vector3(.30,.014,.006),"d8b06a",look*Basis(Vector3.BACK,sin(i*1.7)))
	for i in 46:
		var dot: float = .045 if i<16 else .022
		piece(foot+look*Vector3(-.66+1.32*fposmod(sin(i*12.99)*437.58,1.),1.60+.56*fposmod(sin(i*78.23)*957.3,1.),.056),Vector3(dot,dot,.006),["b8553f","6f8a55","5a6f8f","8a7a5a"][i%4],look)
	for item: Array in [[-.45,1.95,.44,.16],[.18,2.02,.52,.12],[.42,1.66,.34,.10]]:
		piece(foot+look*Vector3(item[0],item[1],.0515),Vector3(item[2],item[3],.004),"a9c08e",look)
	# 아래 흰 칸의 알아볼 수 없는 작은 글줄
	for i in 24:
		piece(foot+look*Vector3(-.62+(i%6)*.225,1.285-(i/6)*.018,.0555),Vector3(.15+.03*sin(i*2.),.006,.004),"6f7f86",look)
	piece(foot+look*Vector3(0,1.02,.02),Vector3(1.55,.26,.06),"2f5f9c",look)
	piece(foot+look*Vector3(-.12,1.02,.055),Vector3(1.05,.05,.006),"e6e9ea",look)
	piece(foot+look*Vector3(.57,1.02,.055),Vector3(.18,.035,.006),"e6e9ea",look)
	for side: float in [-1.,1.]:
		piece(foot+look*Vector3(.645,1.02+side*.028,.055),Vector3(.095,.030,.006),"e6e9ea",look*Basis(Vector3.BACK,-side*.75))
	for side: float in [-1.,1.]:
		var turn := look*Basis(Vector3.RIGHT,side*.36)
		piece(foot+look*Vector3(0,2.62,side*.24),Vector3(2.15,.06,.56),"5f7464",turn)
		for i in 8:
			piece(foot+look*Vector3(-.95+i*.27,2.665,side*.24),Vector3(.035,.03,.56),"738a78",turn)
	piece(foot+look*Vector3(0,2.74,0),Vector3(2.2,.09,.14),"53655a",look)
	feet.append(foot)
	feet.append(foot+look*Vector3(.7,0,0))
	feet.append(foot+look*Vector3(-.7,0,0))
	# 네모 돌을 두 줄 쌓은 화단과 풀
	var bed := foot+look*Vector3(1.25,0,-.10)
	for row in 3:
		for i in 2:
			piece(bed+look*Vector3((i-.5)*.42+(.06 if row%2 else -.05)*(1 if i else -1),.10+row*.225,0),Vector3(.425,.215,.74),["s#7d7b74","s#74726c","s#86837b"][(i+row)%3],look)
	piece(bed+Vector3.UP*.33,Vector3(.82,.62,.70),"s#55534e",look)
	piece(bed+Vector3.UP*.655,Vector3(.70,.02,.58),"4a4033",look)
	plant(preload("res://world/buildings/Border.gd").new().build(false,false),bed+Vector3.UP*.62,1.15)
	feet.append(bed)
	# 작은 돌기둥. 글은 새기지 않았다.
	var post := foot+look*Vector3(-.55,0,.72)
	piece(post+Vector3.UP*.42,Vector3(.20,.95,.20),"s#8f8c84",look)
	piece(post+Vector3.UP*.91,Vector3(.14,.06,.14),"s#8f8c84",look)
	feet.append(post)

# 지도판 앞의 초록 공중전화(N179). 검은 테의 둥근 투명 덮개 안에 있다. 상표와 글은 넣지 않았다.
func public_phone() -> void:
	var foot := Vector3(239.62,11.45,-135.0)
	var y := road_at(Vector2(240.6,134.4))
	if not is_nan(y):
		foot.y = y
	var look := Basis(Vector3.UP,.62)
	foot += look*Vector3(.36,0,.42)
	const DARK := "24282a"
	const LIME := "86b84c"
	piece(foot+look*Vector3(0,.36,-.12),Vector3(.30,.74,.22),"s#8f8f8a",look)
	piece(foot+look*Vector3(0,.76,0),Vector3(.60,.05,.50),"a3a7a6",look)
	# 덮개의 테: 곧은 옆과 둥근 머리
	for z: float in [-.25,.25]:
		for x: float in [-.30,.30]:
			piece(foot+look*Vector3(x,1.24,z),Vector3(.045,.98,.045),DARK,look)
	for i in 10:
		var a0 := PI*i/10.
		var a1 := PI*(i+1)/10.
		var p := Vector3(cos(a0)*.30,1.72+sin(a0)*.26,0)
		var q := Vector3(cos(a1)*.30,1.72+sin(a1)*.26,0)
		piece(foot+look*((p+q)*.5),Vector3(p.distance_to(q)+.02,.03,.56),DARK,look*Basis(Vector3.BACK,atan2(q.y-p.y,q.x-p.x)))
	# 전화기
	piece(foot+look*Vector3(.02,1.13,-.12),Vector3(.32,.52,.20),LIME,look)
	piece(foot+look*Vector3(.02,.93,-.02),Vector3(.32,.14,.12),"78a742",look*Basis(Vector3.RIGHT,.35))
	piece(foot+look*Vector3(-.10,1.18,.0),Vector3(.055,.30,.05),"3b4a36",look)
	for h: float in [1.06,1.30]:
		piece(foot+look*Vector3(-.10,h,.01),Vector3(.075,.07,.07),"3b4a36",look)
	piece(foot+look*Vector3(.07,1.30,-.015),Vector3(.15,.07,.02),"35403a",look)
	piece(foot+look*Vector3(.07,1.13,-.017),Vector3(.15,.18,.012),"b9beb8",look)
	for i in 12:
		piece(foot+look*Vector3(.022+(i%3)*.048,1.19-(i/3)*.040,-.008),Vector3(.032,.026,.012),"e7e8e2",look)
	piece(foot+look*Vector3(.12,1.22,-.01),Vector3(.018,.06,.016),"2a2d2b",look)
	var cord := foot+look*Vector3(-.10,1.03,.01)
	for i in 6:
		var t := i/6.
		var s := (i+1)/6.
		span(cord+look*Vector3(.14*t,-.12*sin(PI*t),.02),cord+look*Vector3(.14*s,-.12*sin(PI*s),.02),.014,.014,"4a4d4a")
	# 투명한 옆과 뒤
	var clear := StandardMaterial3D.new()
	clear.albedo_color = Color(.78,.86,.86,.20)
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.cull_mode = BaseMaterial3D.CULL_DISABLED
	clear.roughness = .12
	for item: Array in [[Vector3(-.30,1.25,0),Vector3(.008,.94,.46)],[Vector3(.30,1.25,0),Vector3(.008,.94,.46)],[Vector3(0,1.33,-.25),Vector3(.56,1.10,.008)]]:
		var box := BoxMesh.new()
		box.size = item[1]
		box.material = clear
		var node := MeshInstance3D.new()
		node.name = "PhoneGlass"
		node.mesh = box
		node.transform = Transform3D(look,foot+look*(item[0] as Vector3))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 45.
		add_child(node)
	feet.append(foot)

# 왼쪽 아래 모서리의 붉은 갓등
func red_lamp() -> void:
	const RED := "7a3a34"
	var foot := Vector3(239.55,11.2,-129.75)
	var y := road_at(Vector2(239.7,129.4))
	if not is_nan(y):
		foot.y = y
	tube(tubes,foot+Vector3.UP*.45,.12,.95,RED)
	tube(tubes,foot+Vector3.UP*.95,.15,.10,RED)
	tube(tubes,foot+Vector3.UP*2.55,.062,3.3,RED)
	for h: float in [1.6,3.0,4.1]:
		tube(tubes,foot+Vector3.UP*h,.085,.07,RED)
	# 갈고리처럼 휘어 내려온 팔
	var hook := foot+Vector3.UP*4.2
	var prev := hook
	for i in range(1,13):
		var a := PI*i/12.
		var p := hook+Vector3(-.30+.30*cos(a),.34*sin(a),0)
		span(prev,p,.05,.05,RED)
		prev = p
	tube(tubes,prev-Vector3.UP*.10,.05,.20,RED)
	tube(tubes,prev-Vector3.UP*.22,.20,.10,RED)
	tube(tubes,prev-Vector3.UP*.30,.26,.05,RED)
	var ball := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radius = .17
	shape.height = .32
	ball.mesh = shape
	ball.position = prev-Vector3.UP*.44
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("d9d6c8")
	glass.roughness = .3
	ball.material_override = glass
	add_child(ball)
	feet.append(foot)
