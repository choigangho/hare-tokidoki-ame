extends RefCounted
## N142. 전망길에서 내려온 돌계단이 밭 돌담 밑에서 북쪽으로 꺾이는 모퉁이.
## 자리와 길 가장자리는 tools/world/lookout_bend.py에서 받는다. 높이와 두께는 추정이다.
const Bank := preload("res://world/districts/west/LookoutBank.gd")

static func line(rows: Array) -> PackedVector3Array:
	var path := PackedVector3Array()
	for row: Array in rows:
		path.append(Vector3(row[0],row[2],-row[1]))
	return path

static func boundary(hill: Node3D,path: PackedVector3Array) -> void:
	var bounds := Rect2(Vector2(path[0].x,path[0].z),Vector2.ZERO)
	for p in path:
		bounds = bounds.expand(Vector2(p.x,p.z))
	hill.rails.append(path)
	hill.limits.append(bounds.grow(.35))

static func build(hill: Node3D,record: Dictionary) -> void:
	var wall := line(record.wall)
	var white := line(record.white)
	var mesh := line(record.mesh)
	for path: PackedVector3Array in [wall,white,mesh]:
		boundary(hill,path)
	if DisplayServer.get_name()=="headless":
		return
	block_wall(hill,wall)
	white_rail(hill,white)
	rust_fence(hill,mesh)
	boulders(hill,record.lips)
	soil(hill,record.soil)
	treads(hill,record.lips)
	patches(hill,record)
	low_house(hill)
	valley_eave(hill)
	rubble(hill,record.rim)
	gourds(hill,record.soil)

# 계단 북쪽의 얇은 블록담. 줄눈은 단의 기울기를 따르고 안쪽에 검은 손잡이를 단다.
static func block_wall(hill: Node3D,path: PackedVector3Array) -> void:
	var a := path[0]
	var b := path[-1]
	var pipes := {}
	for i in range(1,path.size()):
		var p := path[i-1]
		var q := path[i]
		var run := (q-p).slide(Vector3.UP)
		var axis := run.normalized()
		var out := axis.cross(Vector3.UP)
		var slope := Basis(axis+Vector3.UP*(q.y-p.y)/run.length(),Vector3.UP,out)
		var mid := (p+q)*.5
		hill.piece(mid-Vector3.UP*.25,Vector3(run.length()+.02,.72,.24),"ridge_stone",slope)
		var n := maxi(1,roundi(run.length()/.39))
		hill.piece(mid+Vector3.UP*.52,Vector3(run.length()+.02,.84,.108),"817e74",slope)
		for row in 4:
			for j in n:
				var t := (j+.5)/n-.5
				hill.piece(mid+slope.x*run.length()*t+Vector3.UP*(.205+.193*row),
					Vector3(run.length()/n-.008,.185,.12),"938e80" if (i+j+row)%3 else "9d9586",slope)
		# 줄눈은 블록보다 어두운 가는 선으로 앞뒤 면에 긋는다.
		for row in 5:
			hill.piece(mid+Vector3.UP*(.109+.193*row),Vector3(run.length(),.010,.128),"69665e",slope)
		for row in 4:
			for j in n:
				var t := (j+(.5 if row%2 else 0.))/n-.5
				hill.piece(mid+slope.x*run.length()*t+Vector3.UP*(.205+.193*row),Vector3(.010,.185,.128),"69665e",slope)
		hill.piece(mid+Vector3.UP*.955,Vector3(run.length()+.01,.06,.16),"9d9586",slope)
		var rail := Vector3.UP*.70+out*.17
		hill.span(p+rail,q+rail,.036,.036,"303431")
	hill.piece(b+Vector3(.0,.45,0),Vector3(.10,1.05,.15),"9d9586")
	for t: float in [0.,.36,.7,1.]:
		var foot := a.lerp(b,t)+Vector3(0,.30,.17)
		hill.tube(pipes,foot,.022,.86,"303431")
	hill.finish_tubes(pipes)

static func white_rail(hill: Node3D,path: PackedVector3Array) -> void:
	var pipes := {}
	for i in path.size():
		hill.tube(pipes,path[i]+Vector3.UP*.50,.032,1.12,"e4e6e2")
		if i==0:
			continue
		for h: float in [.28,.52,.76,1.02]:
			hill.span(path[i-1]+Vector3.UP*h,path[i]+Vector3.UP*h,.04,.04,"e4e6e2")
	# 비탈 전주의 지선을 감싼 노란 보호관.
	var foot := path[3]+Vector3(.30,-.1,-.62)
	hill.span(foot,foot+Vector3(-.30,1.25,.16),.034,.034,"b9a24a")
	hill.finish_tubes(pipes)

# 낮은 민트색 틀에 녹슨 마름모 철망. 집 쪽에는 함석을 덧댄 가림막이 선다.
static func rust_fence(hill: Node3D,path: PackedVector3Array) -> void:
	for i in range(1,path.size()):
		var a := path[i-1]
		var b := path[i]
		if a.distance_to(b)<.05:
			continue
		for h: float in [.10,.80]:
			hill.span(a+Vector3.UP*h,b+Vector3.UP*h,.036,.036,"86a79a")
		if i%4==1 or i==path.size()-1:
			hill.piece(a+Vector3.UP*.42,Vector3(.045,.86,.045),"86a79a")
		var n := maxi(2,roundi(a.distance_to(b)/.09))
		for j in n:
			var p := a.lerp(b,float(j)/n)
			var q := a.lerp(b,float(j+1)/n)
			for k in 7:
				var low := Vector3.UP*(.12+.095*k)
				var high := low+Vector3.UP*.095
				hill.span(p+low,q+high,.007,.007,"5d4640")
				hill.span(p+high,q+low,.007,.007,"5d4640")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1421
	# B2340 남쪽 벽 앞. 골을 세운 녹슨 함석을 한 장씩 어긋나게 세운다.
	var a := Vector3(151.42,33.6,-157.3)
	var b := Vector3(154.25,33.2,-155.95)
	var along := (b-a).slide(Vector3.UP).normalized()
	var axes := Basis(along,Vector3.UP,along.cross(Vector3.UP))
	var count := 26
	for i in count:
		var p := a.lerp(b,(i+.5)/count)
		var top := 36.05-.35*float(i)/count+rng.randf_range(-.07,.07)
		var h := top-p.y
		var tint: String = ["4d2420","3f2521","5a2c24","41352f"][rng.randi()%4]
		hill.piece(p+Vector3.UP*h*.5+axes.z*(.012 if i%2 else -.012),Vector3(.121,h,.022),tint,axes)

static func boulders(hill: Node3D,lips: Array) -> void:
	var st := Bank.stone_mesh()
	var rng := RandomNumberGenerator.new()
	rng.seed = 142151
	for i in lips.size():
		var lip: Array = lips[i]
		var p := Vector3(lip[0]-.12,lip[2],-lip[1]+.13)
		if i<6:
			for k in 3:
				var r := rng.randf_range(.05,.11)
				Bank.fieldstone(st,rng,p+Vector3(rng.randf_range(-.2,.2),.05,rng.randf_range(-.02,.3)),Basis.from_scale(Vector3(r*1.3,r,r)))
			continue
		var size := Vector3(rng.randf_range(.17,.25),rng.randf_range(.15,.22),rng.randf_range(.15,.21))
		Bank.fieldstone(st,rng,p+Vector3(0,.12,.06),Basis(Vector3.UP,rng.randf_range(-.4,.4))*Basis.from_scale(size))
	st.generate_normals()
	var stones := MeshInstance3D.new()
	stones.mesh = st.commit()
	hill.add_child(stones)

static func texture(path: String) -> ImageTexture:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

static func soil(hill: Node3D,points: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(Bank.yard_soil(hill))
	for i in range(0,points.size(),3):
		st.set_uv(Vector2(points[i],points[i+2])*.8)
		st.add_vertex(Vector3(points[i],points[i+1],points[i+2]))
	st.generate_normals()
	var ground := MeshInstance3D.new()
	ground.mesh = st.commit()
	hill.add_child(ground)

# 닳은 돌단. 앞선은 4cm 안에서 울퉁불퉁하고 밝은 돌과 때운 시멘트가 섞인다.
static func treads(hill: Node3D,lips: Array) -> void:
	# 단마다 각진 면을 살리려고 이웃 면과 법선을 섞지 않는다.
	var st := Bank.stone_mesh()
	var rng := RandomNumberGenerator.new()
	rng.seed = 14277
	for i in lips.size():
		var lip: Array = lips[i]
		var h: float = lip[2]
		var south: float = -lip[1]
		var north: float = -lip[4]
		var depth := .40 if i==0 else float(lip[0]-lips[i-1][0])+.03
		var n := 26
		var split := rng.randf_range(.3,.7)
		var bright := rng.randf_range(.92,1.12)
		var prev := PackedVector3Array()
		var tint_old := PackedColorArray()
		for j in n+1:
			var t := float(j)/n
			var z := lerpf(south,north,t)
			var wear := sin(t*PI)
			var edge := .014+.012*sin(t*5.+i*2.)+rng.randf_range(-.007,.007)
			var x: float = lip[0]+edge
			var dip := .012*wear
			var band := PackedVector3Array([Vector3(x-.012,h-.17,z),Vector3(x,h-.03,z),Vector3(x-.022,h+.012-dip,z),
				Vector3(x-.10,h+.018-dip*.5,z),Vector3(x-depth,h+.016,z)])
			var base := Color(1.42,1.40,1.29)*bright if t<split else Color(.98,.98,.96)*bright
			base *= rng.randf_range(.88,1.1)
			if absf(t-split)<.025:
				base *= .55
			var side := lerpf(.62,1.,smoothstep(0.,.12,minf(t,1.-t)))
			var colors := PackedColorArray([base*.34,base*.55,base*1.12*side,base*side,base*.62*side])
			if j>0:
				for k in 4:
					for idx: int in [k,k+5,k+6,k,k+6,k+1]:
						var q := prev[idx] if idx<5 else band[idx-5]
						var c := tint_old[idx] if idx<5 else colors[idx-5]
						c.a = 1.
						st.set_color(c)
						st.set_uv(Vector2(q.x+q.y,q.z)*.9)
						st.add_vertex(q)
			prev = band
			tint_old = colors
	st.generate_normals()
	var steps := MeshInstance3D.new()
	steps.mesh = st.commit()
	hill.add_child(steps)
	# 양옆의 시멘트 턱.
	for i in range(1,lips.size()):
		var p: Array = lips[i-1]
		var q: Array = lips[i]
		hill.span(Vector3(p[0],p[2]-.02,-p[1]+.02),Vector3(q[0],q[2]-.02,-q[1]+.02),.15,.20,"938e80")
	# 여섯 단 위 점검 덮개.
	hill.piece(Vector3(148.17,37.105,-154.42),Vector3(.36,.012,.52),"4b4845")

# 오래된 콘크리트 위에 덧댄 어두운 아스팔트와 밝은 시멘트 자국.
static func patches(hill: Node3D,record: Dictionary) -> void:
	var walk := line(record.walk).slice(record.lips.size())
	var dark := StandardMaterial3D.new()
	dark.albedo_texture = texture("res://assets/textures/gen/p_asphalt_patched_Color.png")
	dark.albedo_color = Color(.88,.88,.90)
	dark.roughness = .95
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pale := StandardMaterial3D.new()
	pale.albedo_texture = texture("res://assets/textures/gen/p_conc_rough_Color.png")
	pale.albedo_color = Color(.98,.97,.93)
	pale.roughness = .92
	pale.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rng := RandomNumberGenerator.new()
	rng.seed = 1423
	for i in range(0,walk.size()-1):
		var a := walk[i]
		var b := walk[i+1]
		var axis := (b-a).normalized()
		var side := axis.cross(Vector3.UP).normalized()
		var up := side.cross(axis).normalized()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(dark if i%3==1 else pale)
		var mid := (a+b)*.5+side*rng.randf_range(-.22,.22)+up*(.007+.0012*(i%3))
		var n := 9
		var rim := PackedVector3Array()
		for k in n:
			var angle := TAU*k/n+rng.randf_range(-.2,.2)
			# 네모에 가까운 덧댐. 귀퉁이만 깨진다.
			var c := Vector2(cos(angle),sin(angle))
			c /= pow(pow(absf(c.x),4.)+pow(absf(c.y),4.),.25)
			rim.append(mid+axis*c.x*rng.randf_range(.21,.33)+side*c.y*rng.randf_range(.24,.36))
		for k in n:
			for q: Vector3 in [mid,rim[k],rim[(k+1)%n]]:
				st.set_normal(up)
				st.set_uv(Vector2(q.x,q.z)*.7)
				st.add_vertex(q)
		var patch := MeshInstance3D.new()
		patch.mesh = st.commit()
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hill.add_child(patch)

static func tiles() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = texture("res://assets/textures/gen/p_kawara_ibushi_Color.png")
	mat.normal_enabled = true
	mat.normal_texture = texture("res://assets/textures/gen/p_kawara_ibushi_NormalGL.png")
	mat.roughness = .7
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

# B2340 계단 쪽 앞면. 구운 모임지붕의 아래 자락을 처마로 쓰고 그 위에 작은 박공을 세운다.
static func low_house(hill: Node3D) -> void:
	var left := Vector3(151.757,0,-157.798)
	var right := Vector3(162.149,0,-153.071)
	var axis := (right-left).normalized()
	var back := Vector3.UP.cross(axis)
	if back.z>0.:
		back = -back
	var frame := Basis(axis,Vector3.UP,-back)
	var mid := left+axis*2.35
	var peak := 38.98
	var half := 2.5
	var drop := 1.78
	var front := .55
	var deep := 4.2
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(tiles())
	for side: float in [-1.,1.]:
		var last := Vector3(mid.x,peak,mid.z)
		for k in range(1,7):
			var t := k/6.
			# 처마로 갈수록 완만해지는 휜 물매.
			var next := mid+axis*half*side*t+Vector3.UP*(peak-drop*(1.18*t-.18*t*t))
			for q: Array in [[last,front,k-1],[next,front,k],[next,deep,k],[last,front,k-1],[next,deep,k],[last,deep,k-1]]:
				st.set_uv(Vector2(q[1],q[2]*.42)*.62)
				st.add_vertex(q[0]+back*q[1])
			hill.span(last+back*front-Vector3.UP*.06,next+back*front-Vector3.UP*.06,.09,.10,"34353a")
			last = next
	st.generate_normals()
	st.generate_tangents()
	var roof := MeshInstance3D.new()
	roof.mesh = st.commit()
	hill.add_child(roof)
	var top := mid+Vector3.UP*(peak+.07)
	hill.span(top+back*front,top+back*deep,.20,.17,"3b3c42")
	hill.span(top+back*front+Vector3.UP*.11,top+back*deep+Vector3.UP*.11,.13,.07,"505158")
	hill.piece(top+back*(front-.04)+Vector3.UP*.08,Vector3(.30,.36,.10),"34353a",frame)
	# 박공 안쪽의 어두운 판과 통풍 살.
	for i in 7:
		var y := i*.13
		hill.piece(mid+back*(front+.30)+Vector3.UP*(peak-.24-y),Vector3(.25+y*2.9,.137,.04),"3a332d" if i%2 else "463d35",frame)
	# 벽은 (154.28, 156.568)에서 2도 꺾인다. 두 면을 따로 잡아 판이 벽 속에 묻히지 않게 한다.
	var turn := Vector3(154.28,0,-156.568)
	for part: Array in [[left,turn,[.06,2.74]],[turn,right,[1.95]]]:
		var from: Vector3 = part[0]
		var along: Vector3 = (part[1]-from).normalized()
		var wall := Basis(along,Vector3.UP,along.cross(Vector3.UP))
		var out := wall.z if wall.z.dot(back)<0. else -wall.z
		var wide: float = part[2][-1]
		# 비에 바랜 청회색 미장. 앞면 창(x .64~2.2)은 비우고 둘레에만 붙인다.
		var sheets := [Rect2(0,33.97,wide,2.95)]
		if from==left:
			sheets = [Rect2(0,33.97,.60,2.95),Rect2(2.27,33.97,wide-2.27,2.95),Rect2(.60,36.47,1.67,.45)]
		for q: Rect2 in sheets:
			var c := q.get_center()
			hill.piece(from+along*c.x+out*.034+Vector3.UP*c.y,Vector3(q.size.x,q.size.y,.026),"747f86",wall)
		hill.piece(from+along*wide*.5+out*.04+Vector3.UP*36.93,Vector3(wide,.11,.09),"2f2b29",wall)
		for x: float in part[2]:
			hill.piece(from+along*x+out*.04+Vector3.UP*35.45,Vector3(.11,2.95,.09),"2f2b29",wall)
		if from==turn:
			hill.piece(from+along*.66+out*.05+Vector3.UP*36.25,Vector3(1.12,.95,.05),"d4d6d3",wall)
			continue
		# 처마 밑 계량기 세 개.
		for k in 3:
			var at := from+along*(.38+.36*k)+out*.12+Vector3.UP*36.66
			HareStreetProps.attach(hill,[["meter_square",Transform3D(Basis(Vector3.UP.cross(out),Vector3.UP,out),at-out*.07+Vector3.DOWN*.135),"b4b9b4"]])

# 밭 돌담의 얼굴. 크기가 다른 막돌을 엇갈려 붙이고 길 쪽으로 7cm 넘게 나오지 않게 한다.
static func rubble(hill: Node3D,rim: Array) -> void:
	var st := Bank.stone_mesh()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1427
	for i in range(1,rim.size()):
		var a := Vector2(rim[i-1][0],-rim[i-1][1])
		var b := Vector2(rim[i][0],-rim[i][1])
		var axis := (b-a).normalized()
		var out := Vector2(-axis.y,axis.x)
		if out.x<0.:
			out = -out
		var frame := Basis(Vector3(axis.x,0,axis.y),Vector3(out.x,0,out.y),Vector3(axis.x,0,axis.y).cross(Vector3(out.x,0,out.y)))
		var count := roundi(a.distance_to(b)/.23)
		for j in count:
			var flat := a.lerp(b,(j+.5)/count)
			var low: float = lerpf(35.9,33.6,clampf((-flat.y-155.)/8.6,0.,1.))
			for row in 9:
				var r := rng.randf_range(.135,.19)
				var y := low+.08+row*.2+rng.randf_range(-.04,.04)
				if y+r*.86>lerpf(float(rim[i-1][2]),float(rim[i][2]),(j+.5)/count)+.10:
					break
				var pos := Vector3(flat.x+axis.x*(.11 if row%2 else 0.)+out.x*.005,y,flat.y+axis.y*(.11 if row%2 else 0.)+out.y*.005)
				Bank.fieldstone(st,rng,pos,frame*Basis(Vector3.UP,rng.randf_range(-.5,.5))*Basis.from_scale(Vector3(r*rng.randf_range(.8,1.35),.055,r*rng.randf_range(.74,.98))))
	st.generate_normals()
	var stones := MeshInstance3D.new()
	stones.mesh = st.commit()
	# 밭 아래 붉은 갈색 막돌에만 적용한다. 흰 난간 옆의 돌은 그대로 둔다.
	var material := stones.mesh.surface_get_material(0) as StandardMaterial3D
	material.albedo_color = Color("d4b4a0")
	hill.add_child(stones)

# 모퉁이 밭을 덮은 호박잎. 얕은 깔때기 꼴의 큰 잎을 층지게 겹친다.
static func gourds(hill: Node3D,points: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .95
	mat.metallic_specular = .15
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	var n := 20
	for k in n:
		for idx: int in [-1,k,k+1]:
			var t := TAU*idx/n
			var lobe := .93+.07*cos(t*5.)
			if idx>=0 and posmod(idx,n)==n/2:
				lobe = .55
			var q := Vector3.ZERO if idx<0 else Vector3(cos(t)*lobe,.17+.05*sin(t*5.),sin(t)*lobe)
			st.set_color(Color("6b8a45") if idx<0 else Color("3b6a2c"))
			st.add_vertex(q)
	st.generate_normals()
	var rng := RandomNumberGenerator.new()
	rng.seed = 14212
	var spots: Array[Transform3D] = []
	for i in range(0,points.size(),9):
		var a := Vector3(points[i],points[i+1],points[i+2])
		var b := Vector3(points[i+3],points[i+4],points[i+5])
		var c := Vector3(points[i+6],points[i+7],points[i+8])
		var mid := (a+b+c)/3.
		if mid.x<147.3 or mid.z>-155.25 or mid.z< -161.5:
			continue
		for k in 5:
			var u := rng.randf()
			var v := rng.randf()*(1.-u)
			var size := rng.randf_range(.09,.17)
			var p := a+(b-a)*u+(c-a)*v+Vector3.UP*rng.randf_range(.16,.52)
			var turn := Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-.55,.55))
			spots.append(Transform3D(turn*Basis.from_scale(Vector3.ONE*size),p))
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = st.commit()
	batch.instance_count = spots.size()
	for i in spots.size():
		batch.set_instance_transform(i,spots[i])
	var leaves := MultiMeshInstance3D.new()
	leaves.multimesh = batch
	hill.add_child(leaves)

# 밭 위쪽의 세로 살. 기존 윗길 난간의 굽이와 충돌선을 그대로 따른다.
static func field_fence(hill: Node3D,path: PackedVector3Array) -> void:
	for i in range(1,19):
		var a := path[i-1]
		var b := path[i]
		var axis := (b-a).slide(Vector3.UP).normalized()
		var out := axis.cross(Vector3.UP)
		var frame := Basis(axis,Vector3.UP,out)
		var n := ceili((b-a).dot(axis)/.096)
		for j in n:
			var p := a.lerp(b,(j+.5)/n)+out*.057
			var h := 1.01+.026*cos(i*3.4+j)
			var tone: String = ["655046","725242","553d36","70584c","604635"][(i*7+j)%5]
			hill.piece(p+Vector3.UP*(.116+h*.5),Vector3(.054,h,.033),tone,frame)
		for y: float in [.22,1.07]:
			var offset := out*.033+Vector3.UP*y
			hill.span(a+offset,b+offset,.044,.046,"48382e")
		if i<4 or i%3==0:
			hill.piece(a+Vector3.UP*.62,Vector3(.078,1.16,.081),"514239",frame)

# 남쪽 B2343. 계곡 쪽 1층을 덮는 낮은 기와와 덧댄 함석. 가려진 깊이는 추정했다.
static func valley_eave(hill: Node3D) -> void:
	var corner := Vector3(152.76,35.36,-151.44)
	var axis := Vector3(-4.49,0,7.52).normalized()
	var out := axis.cross(Vector3.UP)
	var wall := Basis(axis,Vector3.UP,out)
	var length := 7.06
	var edge := out*1.23-Vector3.UP*.47
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(tiles())
	for q: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
		st.set_uv(Vector2(q.x*length,q.y*1.3)*.67)
		st.add_vertex(corner+axis*(q.x*length-.14)+edge*q.y-out*.037)
	st.generate_normals()
	st.generate_tangents()
	var roof := MeshInstance3D.new()
	roof.mesh = st.commit()
	hill.add_child(roof)
	var end := corner+edge-axis*.14-out*.037
	hill.span(end,end+axis*length,.10,.092,"4e4640")
	for j in 7:
		var p := corner+axis*(j*(length-.24)/6.)
		hill.span(p-Vector3.UP*.085,p+edge-Vector3.UP*.086,.079,.125,"534239")
		hill.piece(p+Vector3.UP*.56+out*.07,Vector3(.093,1.18,.103),"544030",wall)
	for j in 17:
		var at := end+axis*(.5+j)*.38
		var lip := out*(.82+.045*sin(2.4*j))-Vector3.UP*.213
		var plate := Basis(axis,lip.normalized().cross(axis),lip.normalized())
		var tint: String = ["755145","7f5747","544841","644943"][(j*7)%4]
		hill.piece(at+lip*.5-Vector3.UP*.047,Vector3(.379,.034,lip.length()),tint,plate)
		hill.span(at,at+lip,.024,.029,"694b40")
