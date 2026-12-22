extends RefCounted
## N112 전망 계단. 윗집으로 갈라지는 계단 입구는 비우고 석축 뒤 비탈에 심는다.

static func plant(beds: Array) -> void:
	# 잎에 가려진 뿌리 높이는 석축 위 경사에서 추정했다.
	for i in 19:
		var t := i/18.
		var x := 100.43+6.99*t
		var z := -173.59-2.52*t-.18*cos(2.41*i)
		var y := 64.69-3.61*t+.27*sin(4.3*t)
		beds.append(["shrub",x,y-.35,z,.75+.18*cos(i*1.79),i*2.37])
		if i%3!=1:
			beds.append(["fern",x-.08,y-.39,z+.39,.42+.1*sin(i),i*1.71])
		if i%4==2:
			beds.append(["kusu",x-.21,y-.06,z-1.28,.59+.10*sin(i),i*.97])

# N171과 N178 사이. 난간 너머 낮은 풀과 관목이 겹치되 멀리 있는 능선은 드러난다.
static func trail_verge(hill: Node3D,beds: Array,rail: Array) -> void:
	for row: Array in rail:
		var p := Vector3(row[0],row[2],-row[1])
		if p.x<125.1 or p.x>133.4:
			continue
		var reach := .86+.17*sin(p.x*3.7)
		var root := p+Vector3(.24+.65*(1.-smoothstep(125.1,126.8,p.x)),-1.64,reach)
		var tip := root+Vector3(.09*cos(p.x),1.69+.29*sin(p.x*2.7)-.22*exp(-pow(p.x-128.4,2.)),-.08)
		hill.span(root,tip,.044,.035,"544334")
		for j in 3:
			var angle := p.x*2.1+j*2.4
			var sprig := tip+Vector3(.23*cos(angle),.21*j-.13,.23*sin(angle))
			hill.span(tip,sprig,.017,.018,"64533d")
			beds.append(["shrub",sprig.x,sprig.y-.17,sprig.z,.51+.12*sin(angle),angle])
		beds.append(["fern",p.x+.06,p.y-.14,p.z+.38,.46+.08*sin(p.x*4.),p.x])

# N142 점검 덮개를 지나며 왼쪽으로 굽는 담. 보행 경계와 손잡이에 같은 선을 쓴다.
const WALL_X := [147.04,147.01,146.97,146.91,146.78,146.58,146.37,146.16,
	145.99,145.87,145.79,145.72,145.63]

static func bend_wall(path: PackedVector3Array) -> void:
	for i in WALL_X.size():
		path[i].x = WALL_X[i]

# N142. 두 계단 사이의 난간 바깥에 얇은 블록담이 붙어 있다.
# 실제 난간의 꺾임과 충돌선을 따라가고 모서리가 좁아지는 첫 단에는 돌 받침만 둔다.
static func stair_wall(hill: Node3D,path: PackedVector3Array,beds: Array) -> void:
	spur(hill,beds)
	if DisplayServer.get_name()!="headless":
		upper_siding(hill,beds)
	yard_slope(hill,path,beds)
	gable(hill,beds)
	# 얇은 검은 손잡이는 담 안쪽에 붙이고 위쪽 목재 난간과 잇는다.
	var pipes := {}
	for i in [0,3,6,9]:
		var p := path[i]-Vector3.RIGHT*.067
		hill.tube(pipes,p+Vector3.UP*.408,.024,.97,"323534")
		hill.tube(pipes,p+Vector3.UP*.045,.051,.047,"53534c")
	var top := path[9]+Vector3.UP*.88
	hill.span(top-Vector3.RIGHT*.067,top,.04,.04,"323534")
	hill.finish_tubes(pipes)
	for i in range(1,10):
		var a := path[i-1]
		var b := path[i]
		for h: float in [.41,.88]:
			var inset := Vector3(-.067,h,0.)
			hill.span(a+inset,b+inset,.038,.038,"303431")
		var run := (b-a).slide(Vector3.UP)
		var length := run.length()
		var axis := run.normalized()
		var outside := axis.cross(Vector3.UP)
		var slope := Basis(axis+Vector3.UP*(b.y-a.y)/length,Vector3.UP,outside)
		var center := (a+b)*.5+outside*.116
		hill.piece(center-Vector3.UP*.32,Vector3(length+.014,1.06,.19),"ridge_stone",slope)
		if i==1:
			continue
		hill.piece(center+Vector3.UP*.51,Vector3(length+.012,.65,.113),"817e74",slope)
		for j in 3:
			var courses := 2 if j%2==0 else 1
			for k in courses:
				var dx := ((k+.5)/courses-.5)*length
				var mid := center+slope.x*dx+Vector3.UP*(.304+.21*j)
				hill.piece(mid,Vector3(length/courses-.006,.199,.132),"938e80" if (i+k+j)%4 else "9d9586",slope)
		hill.piece(center+Vector3.UP*.856,Vector3(length-.004,.068,.174),"9d9586",slope)
		# 아래 갈림길은 비우고 담의 바깥 돌 틈에서만 잎이 흘러내린다.
		if i>=4:
			continue
		for k in 3:
			var root := center+slope.x*((k-1)*length*.31)+outside*.37
			var level := -.12+.11*sin(i*1.73+k*.71)
			for layer in range(1+(i*5+k*2)%3):
				var at := root+outside*(.043*layer)+Vector3.UP*(level-layer*.31)
				var phase := 2.34*i+1.7*k+layer
				beds.append(["shrub",at.x,at.y-.2,at.z,.22+.035*cos(phase),phase])
			if i%3!=0:
				beds.append(["fern",root.x+.06,root.y+level,root.z,.24+.06*cos(i+k),i*2.4+k])

# 사진의 넓은 잎은 담을 따라 뻗은 줄기마다 붙인다. 아랫길 발판 쪽으로는 늘이지 않는다.
static func trailing_leaves(hill: Node3D,path: PackedVector3Array) -> void:
	var vine := preload("res://world/nature/Glory.gd").new()
	vine.position = path[2]
	vine.rotation.y = -.63
	hill.add_child(vine)
	var rng := vine.leaves.rng
	rng.seed = 142045
	# 끝단은 골목을 향해 꺾어 담의 정면까지 덩굴을 늘인다.
	var edge := path.duplicate()
	edge.insert(0,path[0]+Vector3(-.185,.035,.038))
	for i in 75:
		var segment := 1+i/6
		var a := edge[segment-1]
		var b := edge[segment]
		var outward := (b-a).slide(Vector3.UP).normalized().cross(Vector3.UP)
		var base := a.lerp(b,(.5+i%6)/6.)-outward*(.115 if segment<=3 else .205)
		base.y = 38.343+.051*sin(i*1.78)-.067*maxi(0,4-segment)
		if segment==1:
			base += Vector3(-.055,.059,-.035)
		var last := vine.to_local(base-Vector3.UP*.075)
		var count := 8+roundi(2.*sin(i*1.87))
		var drop := minf(base.y-b.y-.42,.82+.31*cos(i*1.44))
		if segment<=3:
			drop *= .46+.19*sin(2.3*i)
		for j in count:
			var f := float(j+1)/count
			var reach := .16+.099*sin(i*2.24)+.048*sin(j*2.41+i)
			if segment<=2:
				reach *= .48
			var tip := vine.to_local(base+outward*(.13+reach*sqrt(f))+Vector3(.047*cos(i*1.63+j),.11*sin(f*PI)-f*drop,.03*sin(i+j)))
			vine.span(last,tip,.008,.009,"4f6541")
			var side := 1. if (i+j)%2 else -1.
			var stem := tip+Vector3(side*.075,.064,.085 if segment>1 else .015)
			vine.span(tip,stem,.005,.005,"6c7e45")
			var tint := Color("21573b").lerp(Color("74a85b"),rng.randf_range(.12,.72)-f*.11)
			vine.heart(stem,rng.randf_range(.086,.158)*(.78 if segment<=2 else 1.),tint,side,rng.randf_range(-.91,.96))
			last = tip
	vine.finish_vines()
	vine.finish_parts()

static func yard_soil(hill: Node3D) -> StandardMaterial3D:
	if hill.has_meta("n142_soil"):
		return hill.get_meta("n142_soil")
	var soil := StandardMaterial3D.new()
	var grain := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/cc0/Gravel023/Gravel023_1K-JPG_Color.jpg"))
	grain.generate_mipmaps()
	soil.albedo_texture = ImageTexture.create_from_image(grain)
	soil.albedo_color = Color("aa9987")
	soil.roughness = .96
	soil.cull_mode = BaseMaterial3D.CULL_DISABLED
	hill.set_meta("n142_soil",soil)
	return soil

# 꺾인 담 뒤부터 아래쪽 돌축대까지 한 장으로 연결해 단 사이로 바닥이 보이지 않게 한다.
static func yard_slope(hill: Node3D,path: PackedVector3Array,beds: Array) -> void:
	if DisplayServer.get_name()=="headless":
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(yard_soil(hill))
	var prev := PackedVector3Array()
	for i in range(2,14):
		var a := path[i]+Vector3(.075,.154,0.)
		var b := Vector3(minf(147.24+.21*(i-2),148.46),minf(a.y+.08,38.31),a.z)
		# 윗단 뒤쪽 모서리까지 덮은 다음 축대 쪽으로 낮춘다.
		var edge := 147.39-.39*maxi(0,i-9)
		var lip := Vector3(minf(b.x-.052,maxf(a.x+.13,edge)),a.y+.032,a.z)
		var row := PackedVector3Array([a,lip,b,b-Vector3.UP*1.08,a-Vector3.UP*1.08])
		if i>2:
			var n := row.size()
			for k in range(n-1):
				for idx: int in [k,k+n,k+n+1,k,k+n+1,k+1]:
					var q := prev[idx] if idx<n else row[idx-n]
					st.set_uv(Vector2(q.x,q.z-maxf(0.,38.21-q.y))*.94)
					st.add_vertex(q)
		if i>=4 and i<9:
			var root := b-Vector3(.02,.31,0.)
			for j in 3:
				var phase := 1.92*i+j*2.35
				beds.append(["shrub",root.x+.07*sin(phase),root.y-.26*j,root.z+.13*(j-1),.196+.048*sin(phase),phase])
		if i in [8,9,10,11]:
			var root := lip.lerp(b,.19+.05*sin(i))
			beds.append(["shrub",root.x,root.y-.12,root.z,.32+.07*sin(i),i*1.68])
		if i>=7 and i%2:
			var site := a.lerp(lip,.65+.14*cos(i))
			beds.append(["fern",site.x,site.y-.09,site.z,.31,i*2.3])
		prev = row
	st.generate_normals()
	var slope := MeshInstance3D.new()
	slope.mesh = st.commit()
	hill.add_child(slope)

# 아랫길의 휘는 축대와 블록담 사이. 집 쪽으로 조금씩 높아지는 한 장의 흙면.
static func allotment(hill: Node3D,path: PackedVector3Array,beds: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(yard_soil(hill))
	var edge := PackedVector3Array([Vector3(147.16,37.99,-158.65)])
	for i in range(1,15):
		var p := path[i]
		var inward := Vector3.UP.cross((path[i+1]-path[i-1]).slide(Vector3.UP).normalized())
		p += inward*.098
		p.y = 38.31-.19*maxf(0.,(3.-i)*.5)-.045*maxi(0,i-10)+.024*sin(i*1.8)
		edge.append(p)
	edge.append_array(PackedVector3Array([Vector3(149.62,38.07,-163.58),
		Vector3(148.59,38.25,-163.99),Vector3(147.31,38.27,-163.99),Vector3(147.11,38.26,-161.39)]))
	var center := Vector3(148.57,38.325,-160.96)
	# 흙이 드러난 중앙을 비우고 비탈 끝을 따라 잔돌과 낮은 풀을 띄엄띄엄 둔다.
	var rng := RandomNumberGenerator.new()
	rng.seed = 142045
	var gravel := stone_mesh()
	for j in range(2,12):
		var a := edge[j]
		var b := edge[j+1]
		for k in 7:
			var at := a.lerp(b,rng.randf()).lerp(center,rng.randf_range(.012,.152))
			var size := rng.randf_range(.018,.067)
			fieldstone(gravel,rng,at,Basis.from_scale(Vector3(size,.64*size,.92*size)))
		if j in [3,4,7,8,9,11]:
			var foot := a.lerp(b,.45)
			beds.append(["shrub",foot.x,foot.y-.135,foot.z,.26+.073*cos(2.5*j),1.78*j])
	gravel.generate_normals()
	var pebbles := MeshInstance3D.new()
	pebbles.mesh = gravel.commit()
	hill.add_child(pebbles)
	for i in edge.size():
		var a := edge[i]
		var b := edge[(i+1)%edge.size()]
		var c := a-Vector3.UP*.54
		var d := b-Vector3.UP*.54
		for q: Vector3 in [center,a,b,a,c,b,c,d,b]:
			st.set_uv(Vector2(q.x,q.z-maxf(0.,38.21-q.y))*.94)
			st.add_vertex(q)
	st.generate_normals()
	var patch := MeshInstance3D.new()
	patch.mesh = st.commit()
	hill.add_child(patch)
	# 흙마당 가운데 남은 수도와 느슨하게 감긴 호스. 돌담 바깥으로 나오지 않는다.
	var tap := Vector3(148.19,38.32,-161.06)
	hill.piece(tap,Vector3(.19,.104,.17),"716e61")
	hill.piece(tap+Vector3.UP*.177,Vector3(.036,.345,.036),"595951")
	hill.span(tap+Vector3.UP*.342,tap+Vector3(.12,.34,.038),.033,.032,"898877")
	hill.piece(tap+Vector3(.063,.386,.023),Vector3(.084,.019,.022),"605849")
	var end := tap+Vector3(.12,.34,.038)
	for j in 5:
		var t := (j+1)*.2
		var p := tap+Vector3(.12+.158*t,.34*(1.-t)+.023*t,.038+.083*t)
		hill.span(end,p,.022,.022,"686e9b")
		end = p
	for j in 34:
		var theta := j*.29
		var p := center+Vector3(.121+.415*sin(theta)+j*.008,.012+.008*cos(theta*1.7),.205-.173*cos(theta))
		hill.span(end,p,.023,.021,"777daf")
		end = p


# N142 두 갈래 사이의 흙마당. 아랫길의 기존 난간 뒤에만 돌을 쌓는다.
static func lower_bank(hill: Node3D,path: PackedVector3Array,beds: Array) -> void:
	upper_rooms(hill)
	# 윗참의 좁은 입구를 남기고 부채꼴로 벌어지는 단 안쪽을 흙마당으로 돌린다.
	# 오른쪽 난간을 따라 계단을 돌고 흙마당은 그 안쪽까지 이어진다.
	var rim := [Vector2(148.14,-159.14),Vector2(148.85,-159.21),Vector2(149.32,-159.25),
		Vector2(149.65,-159.40),Vector2(149.93,-159.71),Vector2(150.05,-160.15),
		Vector2(150.13,-160.60),Vector2(150.20,-161.04),Vector2(150.26,-161.50),
		Vector2(150.29,-161.94),Vector2(150.30,-162.32),Vector2(150.31,-162.68)]
	for i in rim.size():
		path[i] = Vector3(rim[i].x,path[i].y,rim[i].y)
	# 사진에서 지붕 사이로 보이는 수관. 뿌리는 계단 밖 두 흙비탈의 지표 높이에서 추정.
	# 가까운 나무는 낮은 가지가 보행자 얼굴에 닿지 않도록 난간 위에서 갈라진다.
	var root_base := Vector3(153.05,32.34,-162.65)
	var bend := root_base+Vector3(.11,1.83,-.04)
	var fork := root_base+Vector3(-.19,2.86,-.12)
	hill.span(root_base,bend,.171,.155,"56493a")
	hill.span(bend,fork,.128,.139,"56493a")
	for j in 9:
		var angle := 2.4*j
		var reach := .75+.24*cos(j*1.78)
		var tip := fork+Vector3(cos(angle)*reach,.41+.143*j,sin(angle)*reach)
		var joint := fork.lerp(bend,.075*(j%3))
		var elbow := joint.lerp(tip,.58)-Vector3.UP*.11
		hill.span(joint,elbow,.064,.074,"514330")
		hill.span(elbow,tip,.037,.04,"604934")
		beds.append(["shrub",tip.x,tip.y-.24,tip.z,.62+.14*sin(j*2.11),angle])
	for i in 5:
		beds.append(["fern",153.05+.13*i,32.37-.015*i,-162.65-.18*i,.34+.12*cos(i),1.91*i])
	beds.append(["kusu",163.90,29.61,-173.40,Vector3(1.06,1.59,1.12),2.21])
	beds.append(["kaki",162.70,30.01,-172.85,Vector3(.77,1.44,.83),.23])
	for i in range(1,mini(22,path.size())):
		var a := path[i-1]
		var b := path[i]
		var along := (b-a).slide(Vector3.UP).normalized()
		var inward := Vector3.UP.cross(along)
		var basis := Basis(along,Vector3.UP,-inward)
		var len_x := (b-a).dot(along)
		var front := (a+b)*.5+inward*(.036 if i<=9 else .19)
		var level := 38.16-.10*maxi(0,2-i)-.042*maxi(0,i-9)-.125*maxi(0,i-16)+.035*sin(i*1.3)
		var depth := minf(1.15,.22+.19*(i-2))+maxf(.0,.57-.076*absf(i-5.))
		if i<=2:
			depth = .32+.22*i
		if i>15:
			depth = maxf(.24,1.15-.19*(i-15))
		var h := level-front.y+.53
		var mid := front+inward*(depth*.5)
		hill.piece(Vector3(mid.x,level-h*.5,mid.z),Vector3(len_x+.085,h,depth),"ridge_stone",basis)
		hill.piece(Vector3(mid.x,level+.018,mid.z),Vector3(len_x+.083,.064,depth),"89755d",basis)
		if i>=12 and i<=18:
			var crown := front+inward*minf(depth*.65,.39)
			var size := .41+.14*sin(1.14*i)
			beds.append(["shrub",crown.x,level-.14,crown.z,size,i*1.81])
			if i in [12,16]:
				beds.append(["fern",front.x,level-.06,front.z,.52,i*2.03])
		if i<=3:
			continue
		for layer in range(ceili(h/.34)):
			var stone := front+inward*(.066+.016*sin(layer*2.3+i))
			stone.y = level-.17-.34*layer
			hill.piece(stone,Vector3(len_x+.016,.344,.176),"ridge_stone",
				basis*Basis(Vector3.UP,.064*cos(i+layer*2.)))
		for j in 3:
			var angle := i*2.77+j*1.64
			var root := front+along*(j-1)*.106+inward*.07
			root.y = level-.33-.33*j+.105*sin(angle)
			if (j==2 and i%4==1) or (j==0 and i in [6,7,12]) or (i<10 and j!=1):
				continue
			beds.append(["shrub",root.x,root.y,root.z,.26+.073*cos(angle),angle])
		if i%3!=0:
			beds.append(["fern",front.x,level-.18,front.z,.37+.13*cos(i),i*2.1])
	# 돌담과 층계참 사이의 삼각형 모서리. 마지막 구간은 계단 바깥으로 낮아진다.
	var toe := Vector3(147.28,37.06,-158.36)
	var joint_foot := Vector3(147.66,36.94,-158.91)
	path.insert(0,joint_foot)
	path.insert(0,toe)
	# 마당이 덮은 옛 계단 안쪽에서도 발을 놓을 수 없게 같은 축대 윤곽을 쓴다.
	var outline := PackedVector2Array()
	for foot in path.slice(0,15):
		outline.append(Vector2(foot.x,foot.z))
	outline.append_array(PackedVector2Array([Vector2(149.62,-163.58),Vector2(148.59,-163.99),
		Vector2(147.31,-163.99),Vector2(147.11,-161.39),Vector2(147.16,-158.65)]))
	hill.lookout_yard = outline
	for i in 2:
		var a := path[i]
		var b := path[i+1]
		var axis := (b-a).slide(Vector3.UP).normalized()
		var inward := Vector3.UP.cross(axis)
		var frame := Basis(axis,Vector3.UP,-inward)
		var mid := a.lerp(b,.5)+inward*(.092+.049*i)
		var run := (b-a).dot(axis)
		hill.piece(Vector3(mid.x,37.29+.06*i,mid.z),Vector3(run+.045,1.23+.12*i,.17+.1*i),"ridge_stone",frame)
		var incline := Basis((b-a).slide(Vector3.UP).normalized()+Vector3.UP*.31,Vector3.UP,-inward)
		hill.piece(Vector3(mid.x,37.915+.066*i,mid.z),Vector3(run+.052,.122,.175+.097*i),"756c53",incline)
		beds.append(["fern",mid.x,37.955+.131*i,mid.z,.18+.045*i,1.45*i])
	if DisplayServer.get_name()!="headless":
		# 난간 충돌선 안에서 끝돌을 돌려 계단 입구 쪽까지 잇는다.
		allotment(hill,path,beds)
		preload("res://world/districts/west/LowerGable.gd").build(hill)
		var st := stone_mesh()
		var rng := RandomNumberGenerator.new()
		rng.seed = 142158
		# 블록담과 흙마당 사이를 잇는 낮은 돌턱.
		for j in 5:
			var lip := toe+Vector3(-.101+.024*j,.873+.04*j,-.105-.164*j)
			fieldstone(st,rng,lip,Basis.from_scale(Vector3(.097,.122,.134)))
			beds.append(["fern",lip.x+.047,lip.y+.053,lip.z,.18+.045*cos(1.4*j),1.67*j])
		# 돌담 마지막 모서리에는 크기가 다른 돌을 담 쪽으로 돌려 쌓는다.
		for row in 5:
			var at := toe+Vector3(-.086,.062+.183*row,-.006)
			var frame := Basis(Vector3.UP,rng.randf_range(-.41,.32))
			fieldstone(st,rng,at,frame*Basis.from_scale(Vector3(.161,.129,.148)))
		for i in 4:
			var a := path[i]
			var b := path[i+1]
			var along := (b-a).slide(Vector3.UP).normalized()
			var out := along.cross(Vector3.UP)
			var run := (b-a).dot(along)
			var frame := Basis(along,Vector3.UP,out)
			for layer in 5:
				var count := ceili(run/(.24 if layer%2 else .33))
				for j in count:
					var at := a.lerp(b,(j+.5)/count)+out*rng.randf_range(.008,.065)
					at.y = 37.03+.197*layer+.098*mini(i,2)+rng.randf_range(-.042,.042)
					var size := Vector3(.61*run/count,rng.randf_range(.114,.16),rng.randf_range(.085,.151))
					fieldstone(st,rng,at,frame*Basis.from_scale(size))
		st.generate_normals()
		var stones := MeshInstance3D.new()
		stones.mesh = st.commit()
		hill.add_child(stones)
		trailing_leaves(hill,path)

	# 계단 쪽에서 보이는 마당의 뒤쪽 틈을 채운다.
	hill.piece(Vector3(147.91,36.44,-163.47),Vector3(1.53,3.44,1.81),"ridge_stone")
	hill.piece(Vector3(147.91,38.18,-163.47),Vector3(1.54,.074,1.83),"8d7a65")
	for i in 5:
		beds.append(["fern",147.51+.16*i,38.17,-163.92+.11*cos(i),.22+.04*sin(i),i*2.1])
	# 축대 끝의 짧은 울타리. 내리막 난간보다 안쪽으로 물린다.
	var start := Vector3(148.91,38.19,-164.24)
	var end := Vector3(149.87,37.77,-164.58)
	hill.span(start-Vector3.UP*.28,end-Vector3.UP*.28,.31,.61,"ridge_stone")
	for j in 12:
		var foot := start.lerp(end,j/11.)
		hill.piece(foot+Vector3.UP*.55,Vector3(.025,1.24,.025),"56463e")
	for y: float in [.11,1.14]:
		hill.span(start+Vector3.UP*y,end+Vector3.UP*y,.035,.038,"493d34")
	# 흰집 담 아래 낡은 세로 살과 철제 기둥.
	for i in 5:
		var x := 147.04+i*.49
		hill.piece(Vector3(x,38.9,-164.26),Vector3(.062,1.58,.066),"4b4740")
		if i==4:
			break
		for j in 6:
			hill.piece(Vector3(x+.05+.078*j,38.91,-164.26),Vector3(.059,1.27,.042),
				"6c574a" if (i+j)%3 else "58483e")
	for y: float in [38.36,39.44]:
		hill.piece(Vector3(148.02,y,-164.30),Vector3(2.02,.057,.053),"4b4740")

# B2339의 계단 쪽 높은 부분. 뒤쪽 방 길이는 기존 지붕의 용마루를 따라 추정.
static func upper_rooms(hill: Node3D) -> void:
	var axis := Vector3(3.12,0,3.65).normalized()
	var f := Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),Vector3(150.27,39.42,-166.65))
	var put := func(x:float,y:float,z:float,w:float,h:float,d:float,c:String,rot:=Basis.IDENTITY):
		hill.piece(f*Vector3(x,y,z),Vector3(w,h,d),c,f.basis*rot)
	# 아랫길 난간에서 안쪽으로 물린 기초. 기존 지붕 아래까지 이어 빈틈을 막는다.
	put.call(0.,-3.68,-2.39,4.23,5.27,4.82,"ridge_stone")
	put.call(0.,-.89,-2.38,4.26,.39,4.82,"928e83")
	put.call(0.,1.48,-2.4,4.22,5.16,4.8,"d9d6c1")
	# 앞 처마에서 뒤쪽 높은 창까지 경사가 이어진다. 뒤쪽 깊이는 기존 집터에서 추정.
	var pitch := Basis(Vector3.RIGHT,.164)
	put.call(0.,4.49,-2.4,4.82,.16,5.53,"484748",pitch)
	put.call(0.,4.59,-2.4,4.65,.085,5.36,"696761",pitch)
	for i in 14:
		put.call(-2.21+.34*i,4.642,-2.4,.022,.026,5.36,"5b5b57",pitch)
	var wedge := SurfaceTool.new()
	wedge.begin(Mesh.PRIMITIVE_TRIANGLES)
	wedge.set_material(hill.part_material("d9d6c1"))
	for side: float in [-1.,1.]:
		for corner: int in ([0,2,1] if side>0. else [0,1,2]):
			var point: Vector3 = [Vector3(0,4.04,0),Vector3(0,4.04,-4.8),Vector3(0,4.86,-4.8)][corner]
			wedge.add_vertex(f*(point+Vector3.RIGHT*side*2.11))
	wedge.generate_normals()
	var ends := MeshInstance3D.new()
	ends.mesh = wedge.commit()
	hill.add_child(ends)
	put.call(0.,4.45,-4.77,4.22,.82,.06,"d9d6c1")
	put.call(0.,4.01,.30,4.86,.12,.11,"454543")
	for side: float in [-1.,1.]:
		put.call(2.37*side,4.41,-2.4,.092,.11,5.47,"454543",pitch)
		put.call(2.16*side,1.65,-.24,.074,4.68,.074,"79776c")
		put.call(2.26*side,3.94,-.24,.28,.073,.074,"79776c")
		for y: float in [.33,1.73,3.52]:
			put.call(2.15*side,y,-.24,.124,.036,.103,"544e46")
	put.call(2.15,-.21,-2.4,.13,.14,4.82,"514d49")
	put.call(0.,1.97,.16,4.64,.103,.82,"54473f",Basis(Vector3.RIGHT,.14))
	for i in 2:
		var y := 1.27+1.64*i
		var half := .68 if i else .49
		put.call(.03,y,.024,3.53,2.*half+.1,.075,"655449")
		put.call(.03,y,.076,3.42,2.*half-.02,.04,"49494e" if i else "3e4546")
		for j in 5:
			put.call(-1.69+j*.86,y,.107,.039,2.*half+.04,.05,"ada797")
		for dy: float in [-half,.47*half,half]:
			put.call(.03,y+dy,.113,3.48,.035,.04,"b7b3a4")
		put.call(2.12,y,-2.3,.07,2.*half,2.1,"624f44")
		put.call(2.16,y,-2.3,.04,2.*half-.1,1.96,"52565a")
		for j in 3:
			put.call(2.19,y,-3.28+.98*j,.04,2.*half-.07,.044,"aca595")
		put.call(2.21,y+half+.07,-2.3,.46,.07,2.34,"63584d")
	# 높은 방은 정면과 사선에서 모두 보이도록 모서리 쪽에 좁은 창을 낸다.
	put.call(.49,5.25,-2.87,2.92,2.02,2.52,"d5cfbb")
	put.call(.49,6.30,-2.87,3.34,.12,2.97,"433d38",Basis(Vector3.RIGHT,.048))
	put.call(.49,6.38,-2.87,3.24,.052,2.94,"686361",Basis(Vector3.RIGHT,.048))
	for i in 10:
		put.call(-.96+i*.32,6.419,-2.87,.021,.028,2.94,"54524e",Basis(Vector3.RIGHT,.048))
	put.call(.49,5.76,-1.54,2.36,.63,.15,"53443c")
	put.call(.49,5.76,-1.45,2.26,.53,.05,"676475")
	for j in 5:
		put.call(-.63+.56*j,5.76,-1.415,.034,.57,.045,"352c2a")
	put.call(.49,6.11,-1.42,2.56,.069,.37,"534237")
	put.call(1.98,5.80,-2.78,.09,.46,1.71,"4e4038")
	put.call(2.035,5.80,-2.78,.035,.393,1.62,"55545a")
	for j in 4:
		put.call(2.063,5.80,-3.56+j*.52,.035,.42,.041,"443931")
	# 윗창 앞의 얕은 철제 발코니.
	put.call(.28,2.1,.36,2.73,.081,.74,"564335")
	for x: float in [-.98,.25,1.55]:
		hill.span(f*Vector3(x,1.65,.05),f*Vector3(x,2.07,.62),.046,.047,"504239")
	put.call(-1.41,2.54,.24,.68,.47,.39,"cbc9b8")
	for j in 7:
		put.call(-1.46,2.38+j*.052,.441,.43,.022,.019,"68655e")
	for j in 19:
		put.call(-1.03+.146*j,2.54,.703,.019,.85,.023,"583f37")
	for y: float in [2.24,2.96]:
		put.call(.28,y,.703,2.71,.04,.04,"503e37")
		for x: float in [-1.04,1.6]:
			put.call(x,y,.36,.036,.043,.69,"503e37")

	# 아랫길 쪽 창 바깥의 긴 빨래 발판과 세로살.
	put.call(2.58,.29,-2.34,1.03,.14,4.79,"706b60")
	put.call(2.57,.19,-2.34,1.07,.11,4.84,"494341")
	for j in 28:
		put.call(3.06,.86,-.06-.17*j,.024,1.02,.023,"55463c")
	for y: float in [.46,1.35]:
		put.call(3.06,y,-2.36,.046,.048,4.78,"423931")
		for z: float in [0.,-4.72]:
			put.call(2.60,y,z,1.,.042,.045,"493e38")
	for j in 4:
		var z := -.33-1.31*j
		hill.span(f*Vector3(2.1,-.53,z),f*Vector3(3.02,.17,z),.072,.072,"46413e")
		put.call(3.05,1.62,z,.042,2.57,.042,"473c32")
	put.call(3.05,2.91,-2.31,.053,.046,4.72,"564738")
	hill.span(f*Vector3(1.60,2.96,.703),f*Vector3(3.05,2.91,-.33),.039,.039,"433939")
	hill.span(f*Vector3(3.05,1.35,0),f*Vector3(3.97,1.35,-3.48),.038,.041,"544438")
	hill.span(f*Vector3(3.05,.36,-3.48),f*Vector3(3.97,1.35,-3.48),.036,.038,"544438")
	hill.span(f*Vector3(3.05,1.35,-3.48),f*Vector3(3.97,1.35,-3.48),.036,.038,"544438")

	if DisplayServer.get_name()!="headless":
		terrace_shade(hill,f)

# 위쪽 가로대와 바깥 난간 사이로 처지는 차양. 양 끝의 묶인 부분은 팽팽하게 남긴다.
static func terrace_shade(hill: Node3D,f: Transform3D) -> void:
	var cloth := StandardMaterial3D.new()
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.albedo_color = Color("282d3b")
	cloth.roughness = .95
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	sheet.set_material(cloth)
	var prev := PackedVector3Array()
	for i in 25:
		var u := float(i)/24.
		var row := PackedVector3Array()
		for j in 17:
			var v := float(j)/16.
			var sag := sin(PI*u)*v
			var ripple := .048*sin(7.*PI*u+v*1.4)*sin(PI*v)
			var x := lerpf(1.60+1.45*u,3.05+.92*u,v)+.18*sin(v*PI)+.13*sag+ripple
			var y := lerpf(2.96-.05*u,1.35,v)-.64*sag-.19*sin(PI*v)+ripple
			var z := lerpf(.703-1.033*u,-3.48*u,v)
			row.append(f*Vector3(x,y,z))
			if i and j:
				for pt: Vector3 in [prev[j-1],row[j-1],row[j],prev[j-1],row[j],prev[j]]:
					sheet.add_vertex(pt)
		prev = row
	sheet.generate_normals()
	var shade := MeshInstance3D.new()
	shade.mesh = sheet.commit()
	hill.add_child(shade)

# N142 위쪽 난간 뒤 흰 박공. 뒤쪽 깊이는 B2339 지붕과 윗길 사이에서 추정했다.
const GABLE := Rect2(145.86,-166.68,2.46,2.24)

const TERRACE := Rect2(148.32,-166.5,.72,2.14)

static func gable(hill: Node3D,beds: Array) -> void:
	var center := GABLE.get_center()
	var x := center.x
	var z := GABLE.end.y
	var width := GABLE.size.x
	var depth := GABLE.size.y
	hill.piece(Vector3(x,37.52,center.y),Vector3(width+.09,4.96,depth+.09),"ridge_stone")
	hill.piece(Vector3(x,41.62,center.y),Vector3(width,3.27,depth),"e3e0cc")
	hill.piece(Vector3(x,40.04,center.y),Vector3(width+.058,.13,depth+.053),"938e80")
	# 앞뒤 박공 삼각면은 처마 안쪽까지 채운다.
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	face.set_material(hill.part_material("e3e0cc"))
	for sign_x: float in [1.,-1.]:
		var end := center.y+sign_x*depth*.5
		for pt: Vector3 in [Vector3(x-width*.5*sign_x,43.25,end),Vector3(x,44.43,end),Vector3(x+width*.5*sign_x,43.25,end)]:
			face.add_vertex(pt)
		var slope := Basis(Vector3.BACK,-sign_x*.755)
		hill.piece(Vector3(x+sign_x*.71,43.81,center.y),Vector3(1.99,.134,depth+.5),"454a4c",slope)
		hill.piece(Vector3(x+sign_x*.71,43.75,z+.235),Vector3(2.,.16,.075),"747879",slope)
		for j in 11:
			var offset := (j+.5)*.13
			hill.piece(Vector3(x+sign_x*offset,44.58-.941*offset,center.y),Vector3(.195,.048,depth+.51),"51585b",slope)
		hill.piece(Vector3(x+sign_x*1.39,43.06,center.y),Vector3(.105,.12,depth+.53),"434a4a")
		hill.piece(Vector3(x+sign_x*1.253,41.03,z+.013),Vector3(.064,4.12,.066),"8b8b80")
	face.generate_normals()
	var panel := MeshInstance3D.new()
	panel.mesh = face.commit()
	hill.add_child(panel)
	hill.piece(Vector3(x,44.53,center.y),Vector3(.16,.17,depth+.59),"414746")
	# N142 정면. 왼쪽으로 치우친 두 짝 창과 창 아래의 실외기.
	var sill := Vector3(x-.235,41.49,z)
	hill.piece(sill+Vector3(0,.62,.03),Vector3(1.72,1.22,.08),"736c62")
	for side_x: float in [-1.,1.]:
		hill.piece(sill+Vector3(.399*side_x,.62,.077),Vector3(.793,1.10,.03),
			"666565" if side_x<0 else "404958")
	for dx: float in [-.81,0.,.81]:
		hill.piece(sill+Vector3(dx,.62,.107),Vector3(.044,1.17,.059),"bdbfb7")
	for dy: float in [.052,1.185]:
		hill.piece(sill+Vector3(0,dy,.11),Vector3(1.67,.049,.056),"cbccc1")
	hill.piece(sill+Vector3(0,-.026,.114),Vector3(1.89,.096,.263),"a7a599")
	hill.piece(sill+Vector3(0,1.38,.153),Vector3(2.04,.081,.48),"57554e",Basis(Vector3.RIGHT,.12))
	hill.piece(sill+Vector3(0,1.355,.38),Vector3(2.04,.085,.045),"b7b6a7")
	var unit := Vector3(x-.65,40.39,z+.208)
	hill.piece(unit,Vector3(.74,.49,.34),"b6b8af")
	for i in 11:
		hill.piece(unit+Vector3(-.084,.037*(i-5),.181),Vector3(.431,.021,.018),"505853")
	for dx: float in [-.235,.235]:
		hill.piece(unit+Vector3(dx,-.265,0),Vector3(.081,.055,.39),"6f7069")
		hill.span(unit+Vector3(dx,-.265,.138),unit+Vector3(dx,-.472,-.171),.038,.034,"676862")
	for dx: float in [-.243,-.084,.075]:
		hill.piece(unit+Vector3(dx,0,.195),Vector3(.018,.413,.016),"94988d")
	hill.span(unit+Vector3(.37,-.128,0),Vector3(x+1.22,40.29,z+.09),.046,.043,"69665f")
	hill.piece(Vector3(x,43.63,z+.02),Vector3(.28,.33,.044),"39362f")
	for i in 3:
		hill.piece(Vector3(x+.089*(i-1),43.63,z+.055),Vector3(.024,.36,.035),"a09c8b")
	# 윗길에서 보이는 옆면은 좁은 미닫이창, 뒷면은 환기창으로 추정했다.
	var side := GABLE.position.x
	hill.piece(Vector3(side-.024,41.38,center.y),Vector3(.065,1.27,1.52),"6d6960")
	hill.piece(Vector3(side-.06,41.38,center.y),Vector3(.026,1.16,1.41),"424e52")
	for offset: float in [-.716,0.,.716]:
		hill.piece(Vector3(side-.083,41.38,center.y+offset),Vector3(.05,1.22,.042),"aaa89d")
	for y: float in [40.78,41.61,41.98]:
		hill.piece(Vector3(side-.084,y,center.y),Vector3(.045,.04,1.48),"b9b7ac")
	for i in 11:
		hill.piece(Vector3(side-.126,41.17,center.y-.65+.13*i),Vector3(.018,.82,.019),"605e56")
	for y: float in [40.81,41.54]:
		hill.piece(Vector3(side-.116,y,center.y),Vector3(.035,.036,1.55),"69675e")
	hill.piece(Vector3(side-.104,42.13,center.y),Vector3(.27,.062,1.67),"696c65",Basis(Vector3.BACK,.13))
	hill.piece(Vector3(x,41.87,GABLE.position.y-.024),Vector3(.98,.56,.068),"514f48")
	for i in 7:
		hill.piece(Vector3(x,41.64+.074*i,GABLE.position.y-.077),Vector3(1.,.036,.083),"a6a597",Basis(Vector3.RIGHT,-.32))
	# 우측 비탈은 좁은 돌 축대 위에만 심어 나무 아래로 빈틈이 보이지 않게 한다.
	var bed := TERRACE.get_center()
	hill.piece(Vector3(bed.x,37.13,bed.y),Vector3(TERRACE.size.x,4.64,TERRACE.size.y),"ridge_stone")
	hill.piece(Vector3(bed.x,39.47,bed.y),Vector3(.75,.09,2.2),"817e74")
	for i in 7:
		beds.append(["shrub",bed.x+.09*sin(i),39.42,z-.31*i,.41+.10*cos(i),i*2.3])
		beds.append(["fern",bed.x+.28,39.47,z-.31*i,.33,i*1.63])

# N142 전주 뒤의 B2338. 현관으로 꺾이기 전 두 벽만 기존 창틀 높이에 맞춘다.
static func upper_siding(hill: Node3D,beds: Array) -> void:
	var corner := Vector3(140.96,39.75,-160.05)
	var turn := Vector3(142.41,39.75,-162.77)
	var axis := (turn-corner).normalized()
	var frame := Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	var f := Transform3D(frame,corner)
	var end := Vector3(143.03,39.75,-162.41)
	var side := (end-turn).normalized()
	var wrap := Basis(side,Vector3.UP,side.cross(Vector3.UP))
	for i in 21:
		var y := .486+.131*i
		var tint := "d3c5ad" if i%4 else "cabfae"
		hill.piece(turn.lerp(end,.5)+Vector3.UP*y+wrap.z*.031,Vector3(.735,.128,.056),tint,wrap)
		if y>1.23 and y<2.49:
			for x: float in [.332,2.751]:
				hill.piece(f*Vector3(x,y,.034),Vector3(.66,.128,.052),tint,frame)
		else:
			hill.piece(f*Vector3(1.54,y,.034),Vector3(3.08,.128,.052),tint,frame)
	for x: float in [.04,3.065]:
		hill.piece(f*Vector3(x,1.81,.069),Vector3(.088,2.79,.074),"e5ded0",frame)
	for x: float in [.681,1.542,2.402]:
		hill.piece(f*Vector3(x,1.85,.089),Vector3(.055,1.19,.048),"cec4af",frame)
	for y: float in [1.261,2.446]:
		hill.piece(f*Vector3(1.54,y,.084),Vector3(1.83,.066,.07),"ded8c9",frame)
	hill.piece(f*Vector3(1.54,2.57,.16),Vector3(2.04,.07,.39),"655c50",frame*Basis(Vector3.RIGHT,.12))
	# 창 아래 실외기와 그릴. 계단 위 차양과 닿지 않도록 벽에 붙인다.
	hill.piece(f*Vector3(1.30,.747,.262),Vector3(.81,.514,.378),"c8c7bc",frame)
	for j in 14:
		hill.piece(f*Vector3(1.17,.555+.029*j,.458),Vector3(.466,.016,.025),"666864",frame)
	for x: float in [.99,1.19,1.38]:
		hill.piece(f*Vector3(x,.743,.478),Vector3(.014,.419,.014),"bdbdb0",frame)
	for x: float in [1.01,1.59]:
		hill.piece(f*Vector3(x,.463,.24),Vector3(.09,.06,.46),"827f77",frame)
		hill.span(f*Vector3(x,.19,.017),f*Vector3(x,.45,.394),.046,.04,"736c63")
	hill.span(f*Vector3(1.71,.70,.26),f*Vector3(2.92,.70,.26),.041,.04,"cfcabd")
	hill.span(f*Vector3(2.92,.70,.26),f*Vector3(2.92,.08,.018),.041,.04,"cfcabd")

	# 집터 끝의 돌면은 옆 통로를 침범하지 않도록 기존 옹벽에서 3cm 이내로 내민다.
	var ends := [Vector3(143.35,39.75,-157.8),Vector3(143.39,39.75,-160.45),
		Vector3(143.42,39.75,-162.14),Vector3(143.46,39.75,-162.46)]
	for i in range(1,ends.size()):
		var a: Vector3 = ends[i-1]
		var b: Vector3 = ends[i]
		var run := a.distance_to(b)
		var edge := (b-a)/run
		var normal := edge.cross(Vector3.UP)
		var basis := Basis(edge,Vector3.UP,normal)
		var mid := (a+b)*.5
		hill.piece(mid-Vector3.UP*1.38,Vector3(run+.006,2.76,.054),"ridge_stone",basis)
		hill.piece(mid-Vector3.UP*.044,Vector3(run+.004,.092,.12),"9d9586",basis)
		for j in ceili(run/.47):
			var p := a+edge*(.19+j*.47)
			if p.distance_to(a)<run-.06:
				hill.piece(p-Vector3.UP*.042+normal*.061,Vector3(.008,.088,.004),"635e55",basis)

	# 현관참 옆 물받이는 계단의 유효 폭을 비워 둔다.
	var pipes := {}
	var drain := Vector3(143.397,38.57,-157.83)
	hill.tube(pipes,drain,.034,2.42,"a19f92")
	for h: float in [-.9,.02,.97]:
		hill.tube(pipes,drain+Vector3.UP*h,.042,.041,"63615c")
	hill.span(drain+Vector3.UP*1.185,Vector3(143.19,39.86,-157.83),.067,.066,"9b998c")
	hill.finish_tubes(pipes)
	# 집 사이 좁은 틈의 흙을 따라 자란 관목. 창과 아홉 단 입구는 가리지 않는다.
	hill.piece(Vector3(142.77,39.785,-159.56),Vector3(.69,.103,1.21),"75634f")
	for j in 6:
		var z := -159.05-.191*j
		beds.append(["shrub",142.72+.14*cos(j*1.8),39.74,z,.29+.11*cos(j*.95),j*2.17])
		beds.append(["fern",143.03,39.81,z,.32+.10*sin(j*2.3),j*.84])

# N142 왼쪽 갈림. 돌둑이 끝나는 지점에서 위쪽 참으로 돌아 나갈 수 있다.
const SPUR := [Vector3(145.87,37.39,-157.82), Vector3(145.84,37.63,-158.36),
	Vector3(145.71,37.93,-158.97), Vector3(145.44,38.24,-159.46)]
const WHITE_RAIL := [Vector3(144.35,38.02,-158.34),Vector3(145.21,38.18,-159.15),
	Vector3(145.45,37.69,-158.51),Vector3(145.65,37.19,-157.89)]
const FOOT := Rect2(144.61,-160.41,.58,.52)
const BED := Rect2(144.11,-159.53,1.58,1.66)

static func spur_blocked(at: Vector2) -> bool:
	if FOOT.grow(.16).has_point(at) or BED.grow(.11).has_point(at):
		return true
	return near_line(at,WHITE_RAIL,.19) or near_line(at,SPUR,.32)

static func near_line(at: Vector2,line: Array,radius: float) -> bool:
	for i in range(1,line.size()):
		var a: Vector3 = line[i-1]
		var b: Vector3 = line[i]
		var near := Geometry2D.get_closest_point_to_segment(at,Vector2(a.x,a.z),Vector2(b.x,b.z))
		if near.distance_squared_to(at)<radius*radius:
			return true
	return false

# 돌의 밑면은 비탈에 묻고, 윗면과 옆면의 모서리를 따로 깎는다.
static func fieldstone(st: SurfaceTool,rng: RandomNumberGenerator,center: Vector3,frame: Basis) -> void:
	var tint := Color("bfa88a").lerp(Color("fffdf3"),rng.randf())
	var n := rng.randi_range(5,8)
	var rings := PackedVector3Array()
	var lean := rng.randf_range(-.42,.42)
	for k in n:
		var theta := (k+rng.randf_range(-.22,.22))*TAU/n
		var rim := Vector3(cos(theta),0,sin(theta))*rng.randf_range(.86,1.09)
		var top := rim*rng.randf_range(.49,.83)
		top.y = .84+lean*top.x+rng.randf_range(-.16,.16)
		rings.append(center+frame*(rim*.79-Vector3.UP))
		rings.append(center+frame*(rim+Vector3.UP*rng.randf_range(-.37,.34)))
		rings.append(center+frame*top)
	for k in n:
		var a := k*3
		var b := ((k+1)%n)*3
		for idx: int in [a,b,a+1,b,b+1,a+1,a+1,b+1,a+2,b+1,b+2,a+2,a+2,b+2,-1]:
			var q := rings[idx] if idx>=0 else center+frame*Vector3.UP
			st.set_color(tint*(1.48 if idx<0 or idx%3==2 else (.96 if idx%3==1 else .38)))
			st.set_uv(Vector2(q.x-.61*q.y,q.z-.46*q.y)*1.48)
			st.add_vertex(q)

# 둑의 비탈과 각진 원석. 길 쪽 돌출은 기존 막힘 안에 둔다.
static func stone_mesh() -> SurfaceTool:
	var rock := StandardMaterial3D.new()
	var grain := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/cc0/Concrete048/Concrete048_1K-JPG_Color.jpg"))
	grain.generate_mipmaps()
	rock.albedo_texture = stair_grain(ImageTexture.create_from_image(grain))
	rock.vertex_color_use_as_albedo = true
	rock.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(rock)
	st.set_smooth_group(-1)
	return st

static func spur_rocks(hill: Node3D) -> void:
	var st := stone_mesh()
	var rng := RandomNumberGenerator.new()
	rng.seed = 142315
	for i in range(1,SPUR.size()):
		var a: Vector3 = SPUR[i-1]
		var b: Vector3 = SPUR[i]
		var axis := (b-a).slide(Vector3.UP).normalized()
		var side := axis.cross(Vector3.UP)
		var run := (b-a).dot(axis)
		var count := 3 if i==3 else 2
		var frame := Basis((b-a)/run,Vector3.UP,side)
		for j in count:
			var pos := a.lerp(b,(j+.5)/count)-Vector3.UP*.044
			var rise := rng.randf_range(.151,.223)
			var size := Vector3(run*(.52+.079*sin(i*4.1+j))/count,rise,rng.randf_range(.149,.215))
			fieldstone(st,rng,pos,frame*Basis(Vector3.UP,.17*sin(i+j))*Basis.from_scale(size))
		# 흰 난간 발밑은 흙 사이로 작은 돌이 불규칙하게 드러난다.
		for j in 14:
			var pos := a.lerp(b,rng.randf_range(.04,.96))-side*rng.randf_range(.145,.393)
			var r := rng.randf_range(.023,.093)
			fieldstone(st,rng,pos-Vector3.UP*.008,frame*Basis.from_scale(Vector3(r,.64*r,.89*r)))
	st.generate_normals()
	var stones := MeshInstance3D.new()
	stones.mesh = st.commit()
	hill.add_child(stones)
	var soil := StandardMaterial3D.new()
	var earth := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/cc0/Ground037/Ground037_1K-JPG_Color.jpg"))
	earth.generate_mipmaps()
	soil.albedo_texture = ImageTexture.create_from_image(earth)
	soil.albedo_color = Color("d9c8c3")
	soil.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(soil)
	for i in range(1,SPUR.size()):
		var a: Vector3 = SPUR[i-1]-Vector3.UP*.013
		var b: Vector3 = SPUR[i]-Vector3.UP*.013
		var edge := (b-a).slide(Vector3.UP).normalized().cross(Vector3.UP)*.428+Vector3.UP*.011
		var run := (b-a)*.075
		a -= run
		b += run
		for q: Vector3 in [a,b,b-edge,a,b-edge,a-edge]:
			st.set_uv(Vector2(q.x,q.z)*1.26)
			st.add_vertex(q)
	# 흰 난간 사이의 비탈. 앞쪽부터 낮아지고 옆은 원석 아래로 묻힌다.
	var prev := PackedVector3Array()
	for i in 17:
		var u := i/16.
		var row := PackedVector3Array()
		for j in 19:
			var v := j/18.
			var p := bed_point(u,v)
			if i==0 or i==16 or j==0 or j==18:
				p.y -= .49
			row.append(p)
			if i and j:
				for q: Vector3 in [prev[j-1],row[j-1],row[j],prev[j-1],row[j],prev[j]]:
					st.set_uv(Vector2(q.x,q.z)*1.13)
					st.add_vertex(q)
		prev = row
	st.generate_normals()
	var dirt := MeshInstance3D.new()
	dirt.mesh = st.commit()
	hill.add_child(dirt)
	# 원본에 드러난 마른 풀은 경사 아래쪽으로 눕힌다.
	var straw := StandardMaterial3D.new()
	straw.vertex_color_use_as_albedo = true
	straw.albedo_color = Color("b2986b")
	straw.roughness = 1.
	straw.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(straw)
	for i in 175:
		var u := rng.randf_range(.19,.92)
		var v := rng.randf_range(.155,.78)
		var tuft := bed_point(u,v)-Vector3.UP*.028
		for j in 6:
			var dx := rng.randf_range(-.115,.115)
			var h := rng.randf_range(.063,.159)
			var mid := tuft+Vector3(dx*.54,h*rng.randf_range(.42,.76),h*.31)
			var tip := tuft+Vector3(dx,h*rng.randf_range(-.08,.71),h*1.02)
			var w := Vector3.RIGHT*rng.randf_range(.002,.006)
			st.set_color(Color("99825f").lerp(Color("efd8ac"),rng.randf()))
			for q: Vector3 in [tuft-w,mid-w,mid+w,tuft-w,mid+w,tuft+w,mid-w,tip,mid+w]:
				st.add_vertex(q)
	st.generate_normals()
	var grass := MeshInstance3D.new()
	grass.mesh = st.commit()
	hill.add_child(grass)

static func bed_point(u: float,v: float) -> Vector3:
	var y := 37.29+.82*smoothstep(.0,.84,v)+.075*u+.032*sin(u*17.+v*13.)
	return Vector3(BED.position.x+u*(BED.size.x-.39*v*v),y,BED.end.y-v*BED.size.y)

static func spur(hill: Node3D,beds: Array) -> void:
	var tubes := {}
	if DisplayServer.get_name()!="headless":
		spur_rocks(hill)
	for i in range(1,SPUR.size()):
		var a: Vector3 = SPUR[i-1]
		var b: Vector3 = SPUR[i]
		var axis := (b-a).slide(Vector3.UP).normalized()
		var run := (b-a).dot(axis)
		var side := axis.cross(Vector3.UP)
		var basis := Basis(axis+Vector3.UP*(b.y-a.y)/run,Vector3.UP,side)
		hill.piece((a+b)*.5-Vector3.UP*.54,Vector3(run+.04,.91,.27),"ridge_stone",basis)
		hill.piece((a+b)*.5-side*.21-Vector3.UP*.21,Vector3(run+.078,.32,.43),"806d56",basis)
		for j in 4:
			var tuft := a.lerp(b,(j+.5)/4.)-side*(.26+.044*sin(j*2.1))
			beds.append(["fern",tuft.x,tuft.y-.025,tuft.z,.151+.043*sin(i*2.31+j),i*2.2+j])
	# 집 쪽 옹벽을 따라 낮은 덤불을 두고 윗참으로 돌아가는 통로는 비운다.
	for i in 7:
		var foot := bed_point(.11+.096*i,.76+.09*cos(2.4*i))
		beds.append(["shrub",foot.x,foot.y-.09,foot.z,.26+.09*cos(i*.77),i*1.91])
	for j in 16:
		var p := bed_point(.12+.69*absf(sin(j*2.41)),.12+.55*(j/16.))
		beds.append(["fern" if j%3==0 else "meadow",p.x,p.y-.013,p.z,.35+.15*sin(j*1.44),2.4*j])
	# 낮은 쪽 가장자리는 돌과 잎 사이로 흙이 보이도록 끊어 심는다.
	for j in 9:
		var p := bed_point(.15+.049*sin(j*1.73),.16+j*.087)
		beds.append(["shrub",p.x,p.y-.12,p.z,.33+.09*cos(j*1.5),j*2.12])
	# 흰 난간은 돌둑 끝에서 왼쪽으로 꺾인다.
	for i in WHITE_RAIL.size():
		var p: Vector3 = WHITE_RAIL[i]
		var ground := bed_point(.16,.28).y if i==0 else p.y
		hill.piece(Vector3(p.x,ground-.08,p.z),Vector3(.135,.31,.137),"969084")
		hill.tube(tubes,p+Vector3.UP*.13,.021,1.816,"deded6")
		if i>0:
			for h: float in [.19,.46,.73,1.0]:
				hill.span(WHITE_RAIL[i-1]+Vector3.UP*h,p+Vector3.UP*h,.026,.027,"e2e4dd")
	# 원석과 보수한 디딤돌 사이를 잇는 얇은 물길 턱. 돌둑의 기존 막힘 안에 둔다.
	for i in range(1,SPUR.size()):
		var a: Vector3 = SPUR[i-1]+Vector3(.145,-.084,0.)
		var b: Vector3 = SPUR[i]+Vector3(.145,-.084,0.)
		var axis := (b-a).slide(Vector3.UP).normalized()
		var run := (b-a).dot(axis)
		var frame := Basis((b-a)/run,Vector3.UP,axis.cross(Vector3.UP))
		hill.piece((a+b)*.5-Vector3.UP*.225,Vector3(run+.026,.47,.108),"938e80",frame)
	var base := FOOT.get_center()
	hill.piece(Vector3(base.x,37.8,base.y),Vector3(FOOT.size.x,.72,FOOT.size.y),"ridge_stone")
	hill.tube(tubes,Vector3(base.x,40.77,base.y),.105,5.28,"969994")
	for y: float in [38.28,39.53,39.63,41.1]:
		hill.tube(tubes,Vector3(base.x,y,base.y),.111,.032,"656662")
	hill.piece(Vector3(base.x,39.26,base.y+.108),Vector3(.064,.26,.018),"d0d1c8")
	# 비탈을 지나는 지선의 노란 보호관과 양끝 고정 띠.
	var cable := Vector3(145.75,37.24,-157.91)
	var anchor := Vector3(base.x,41.82,base.y)
	hill.span(cable,anchor,.012,.012,"50514d")
	hill.span(cable,cable.lerp(anchor,.196),.048,.048,"d7b867")
	for height: float in [.063,.175,.19]:
		hill.span(cable.lerp(anchor,height),cable.lerp(anchor,height+.007),.063,.063,"393730")
	hill.finish_tubes(tubes)

static func front_z(lip: Array,x: float) -> float:
	var pivot: float = lip[8] if lip.size()>8 else lip[0]
	return -lerpf(lip[1],lip[4],clampf((x-pivot)/(lip[3]-pivot),0.,1.))

static func stair_grain(grain: Texture2D) -> Texture2D:
	var stone := grain
	var local := "res://assets/fab/StoneSurface/T_rfyhr1p0_1K_B.jpg"
	if FileAccess.file_exists(local):
		var img := Image.load_from_file(ProjectSettings.globalize_path(local))
		if img and not img.is_empty():
			img.generate_mipmaps()
			stone = ImageTexture.create_from_image(img)
	return stone

# N142. 기존 보행 높이는 유지하고 닳은 단 코와 어두운 수직면을 한 면망으로 잇는다.
static func treads(hill: Node3D,lips: Array,grain: Texture2D) -> void:
	# 여섯째 단의 낮은 점검 덮개와 보수한 테두리.
	var plate := Vector3(146.13,lips[8][2]+.014,-160.42)
	hill.piece(plate,Vector3(1.03,.008,.32),"817e74")
	hill.piece(plate+Vector3.UP*.006,Vector3(.964,.007,.265),"4b4845")
	hill.piece(plate+Vector3(.037,.011,0),Vector3(.116,.004,.256),"938e80")
	for i in 4:
		hill.piece(plate+Vector3(.314+.086*(i%2),.011,.058 if i<2 else -.058),Vector3(.022,.004,.019),"282a28")
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/WeatheredSteps.gdshader")
	mat.set_shader_parameter("stone",stair_grain(grain))
	var depths := PackedFloat32Array([-.18,-.019,0.,.055,.38])
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_material(mat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 142
	for i in range(3,lips.size()):
		var lip: Array = lips[i]
		var width: float = lip[3]-lip[0]
		# 아래 좁은 단의 돌 이음선을 위쪽 갈림까지 이어 넓은 쪽 보행면과 구분한다.
		var wall_x: float = WALL_X[maxi(0,i-4)]
		var seam := minf(width,lip[3]-wall_x+.93+.067*sin((i-3)*1.34))
		var n := ceili(width/.024)
		var prev := PackedVector3Array()
		var old := PackedColorArray()
		for j in n+1:
			var t := float(j)/n
			var x: float = lip[3]-width*t
			var p := Vector3(x,lip[2],front_z(lip,x))
			var edge := width*t-seam
			var worn := smoothstep(-.34,-.13,edge)*(1.-smoothstep(-.11,.01,edge))
			var notch := smoothstep(.61,.95,cos(21.*x+2.17*i))
			var chip := .039+.013*sin(9.*x+i)+rng.randf_range(-.005,.005)-.014*notch-.008*worn
			# 아래 디딤돌은 왼쪽 끝이 먼저 나온다. 실제 발판과의 차이는 6cm 이내다.
			var lower := 1.-smoothstep(7.,11.,float(i))
			var skew := smoothstep(.08,1.,width*t)*(1.-smoothstep(.0,.22,edge))
			chip += lower*(.024*skew)*(.89+.11*cos(i))
			chip = clampf(chip,.024,.062)
			var back := p+Vector3(0,.009,-.383)
			if i+1<lips.size():
				back.x += (lips[i+1][3]-lip[3])*(1.-t)
				back.z = front_z(lips[i+1],back.x)-.003
			var band := PackedVector3Array([p+Vector3(0,-.123 if i<9 else -.18,.018),p+Vector3(0,-.019,chip),
				p+Vector3(0,.004-.012*notch,chip*.56),p+Vector3(0,.012,-.032),back])
			var tone := Color(.87,.92,.94)*rng.randf_range(.81,1.1)*(.72+.28*sin(t*PI))
			if edge>0.:
				tone *= Color(.78,.75,.70)
			else:
				tone *= Color(1.88,1.88,1.71)
				# 아랫단은 담 아래 물길과 돌둑 가장자리를 남기고 가운데만 닳았다.
				var track := x-wall_x+.53+.044*sin(i*2.1)+.018*sin(x*29.+i)
				var wear := 1.-smoothstep(.23,.39,absf(track))
				tone *= lerpf(1.,.54+wear*.82,lower)
			tone *= 1.-.59*(1.-smoothstep(.006,.051,absf(edge)))
			var repair := .46+.54*smoothstep(-.03,.04,sin(x*9.4+2.3*i)+.5*sin(x*17.8))
			var surface := tone.lerp(tone*Color(1.08,1.05,.91),lower)
			var patch := smoothstep(.38,.71,repair)*lower
			var colors := PackedColorArray([tone*.25,tone*(.26+.43*repair),tone*(.83-.31*notch),
				surface*(1.-.33*patch),surface*(.77+.17*patch)])
			if j>0:
				for k in 4:
					for idx: int in [k,k+5,k+6,k,k+6,k+1]:
						var q := prev[idx] if idx<5 else band[idx-5]
						var tint := old[idx] if idx<5 else colors[idx-5]
						tint.a = 1.
						mesh.set_color(tint)
						mesh.set_uv(Vector2(q.x,q.z-q.y)*.85)
						mesh.set_uv2(Vector2(-edge+(width/n if idx<5 else 0.),depths[idx%5]))
						mesh.add_vertex(q)
			prev = band
			old = colors
	mesh.generate_normals()
	var steps := MeshInstance3D.new()
	steps.mesh = mesh.commit()
	hill.add_child(steps)

const BANK_TREE := Vector3(127.14,40.93,-138.33)

# N167. 윗집 기초의 톱니 모양 단차를 따라가지 않고, 골목과 계단을 잇는 세 면으로 쌓는다.
static func corner(hill: Node3D,beds: Array) -> void:
	if DisplayServer.get_name()!="headless":
		tin_eave(hill)
	beds.append(["kusu",BANK_TREE.x,BANK_TREE.y,BANK_TREE.z,Vector3(.46,.86,.46),4.62])
	for i in 11:
		var t := i/10.
		var at := Vector3(125.64,41.55,-139.31).lerp(Vector3(127.74,40.55,-137.91),t)
		at.z += .19*sin(i*2.1)
		beds.append(["shrub",at.x,at.y-.31,at.z,.45+.14*cos(i*1.65),i*2.4])
	var line := PackedVector3Array([Vector3(117.28,42.1,-135.08),Vector3(120.64,42.1,-136.84),
		Vector3(122.13,42.32,-138.18),Vector3(122.33,42.71,-138.94),Vector3(122.21,43.02,-139.86)])
	var edge := PackedVector3Array([line[0]])
	for i in range(1,line.size()):
		var count := ceili(line[i-1].distance_to(line[i])/1.3)
		for j in range(1,count+1):
			edge.append(line[i-1].lerp(line[i],float(j)/count))
	hill.wall_boundary(edge)
	var rng := RandomNumberGenerator.new()
	rng.seed = 167
	for i in range(1,line.size()):
		var a := line[i-1]
		var b := line[i]
		var axis := (b-a).slide(Vector3.UP)
		var length := axis.length()
		axis /= length
		var out := axis.cross(Vector3.UP)
		var frame := Basis(axis,Vector3.UP,out)
		var mid := (a+b)*.5
		mid.y = 42.99
		hill.piece(mid-out*.23,Vector3(length+.08,2.42,.38),"514d43",frame)
		for row in 6:
			var start := 0.
			while start<length:
				var end := start+rng.randf_range(.49,.81)
				if end>length-.31:
					end = length
				var point := mid+axis*((start+end-length)*.5)-out*rng.randf_range(.063,.087)
				point.y = 44.01-.406*row
				hill.piece(point,Vector3(end-start-.009,.394,.186),"ridge_stone",frame)
				if row>=2 and rng.randf()<.46 and i<4:
					var root := point+out*.151
					beds.append(["fern",root.x,root.y-.2,root.z,.28+.065*sin(start),start*3.])
				start = end
		hill.piece(mid+Vector3.UP*1.259-out*.11,Vector3(length+.019,.093,.30),"817e74",frame)

	# 담 아래 흙이 드러난 턱과 모서리 돌 틈에 무리로 난 풀.
	for i in 13:
		var t := i/12.
		var foot := Vector3(118.65,42.56,-135.61).lerp(Vector3(121.62,42.32,-137.50),t)
		beds.append(["fern",foot.x,foot.y-.08,foot.z,.26+.12*cos(i*1.95),i*2.1])
		if i in [2,7,8,11]:
			beds.append(["shrub",foot.x,foot.y-.16,foot.z,.29+.08*sin(i),i*.9])
	for i in 6:
		beds.append(["fern",121.81+.06*sin(i),43.86-.12*i,-137.73+.07*cos(i),.3+.1*cos(i*1.4),i*1.51])

# B2336 계단 쪽. 창 위 녹슨 골판 처마는 경사진 두 길 사이 집의 벽에만 고정한다.
static func tin_eave(hill: Node3D) -> void:
	var axis := Vector3(4.36,0,4.).normalized()
	var frame := Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),Vector3(128.26,44.09,-141.45))
	var material := StandardMaterial3D.new()
	var local := "res://assets/fab/RustyCorrugated/T_teckfepq_1k_B.png"
	var fallback := "res://assets/textures/cc0/CorrugatedSteel005/CorrugatedSteel005_1K-JPG_Color.jpg"
	var img := Image.new()
	if not FileAccess.file_exists(local) or img.load(ProjectSettings.globalize_path(local))!=OK:
		img.load(ProjectSettings.globalize_path(fallback))
		material.albedo_color = Color("ae8068")
	img.generate_mipmaps()
	material.albedo_texture = ImageTexture.create_from_image(img)
	material.roughness = .86
	material.uv1_scale = Vector3(2.9,.71,1.)
	var pitch := Basis(Vector3.RIGHT,.39)
	var roof := MeshInstance3D.new()
	var panel := PlaneMesh.new()
	panel.size = Vector2(5.56,1.48)
	panel.material = material
	roof.mesh = panel
	roof.transform = frame*Transform3D(pitch,Vector3(0,-.26,.64))
	hill.add_child(roof)
	hill.piece(frame*Vector3(0,-.305,.62),Vector3(5.54,.063,1.46),"594437",frame.basis*pitch)
	hill.piece(frame*Vector3(0,-.59,1.32),Vector3(5.59,.101,.072),"61777b",frame.basis)
	for i in 5:
		var x := (i-2)*1.3
		hill.span(frame*Vector3(x,-.97,.014),frame*Vector3(x,-.57,1.11),.063,.084,"533f34")
	for i in 52:
		var center := frame*Vector3((i-25.5)*.106,-.25,.64)
		hill.piece(center,Vector3(.016,.014,1.476),"925a43" if i%5 else "796a5e",frame.basis*pitch)
