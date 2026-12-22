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

static func stair_grain(grain: Texture2D) -> Texture2D:
	var stone := grain
	var local := "res://assets/fab/StoneSurface/T_rfyhr1p0_1K_B.jpg"
	if FileAccess.file_exists(local):
		var img := Image.load_from_file(ProjectSettings.globalize_path(local))
		if img and not img.is_empty():
			img.generate_mipmaps()
			stone = ImageTexture.create_from_image(img)
	return stone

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
