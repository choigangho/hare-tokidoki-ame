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

# N142. 두 계단 사이의 난간 바깥에 얇은 블록담이 붙어 있다.
# 실제 난간의 꺾임과 충돌선을 따라가고 모서리가 좁아지는 첫 단에는 돌 받침만 둔다.
static func stair_wall(hill: Node3D,path: PackedVector3Array,beds: Array) -> void:
	for i in range(1,10):
		var a := path[i-1]
		var b := path[i]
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
		for k in 3:
			if (i==4 and k<2) or (i==7 and k==2):
				continue
			var root := center+slope.x*((k-1)*length*.31)+outside*.31
			var level := -.12+.11*sin(i*1.73+k*.71)
			for layer in range(1+(i*5+k*2)%3):
				var at := root+outside*(.043*layer)+Vector3.UP*(level-layer*.31)
				var phase := 2.34*i+1.7*k+layer
				beds.append(["shrub",at.x,at.y-.2,at.z,.22+.035*cos(phase),phase])
			if i%3!=0:
				beds.append(["fern",root.x+.06,root.y+level,root.z,.24+.06*cos(i+k),i*2.4+k])

# N142. 기존 보행 높이는 유지하고 닳은 단 코와 어두운 수직면을 한 면망으로 잇는다.
static func treads(hill: Node3D,lips: Array,grain: Texture2D) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = grain
	var local := "res://assets/fab/StoneSurface/T_rfyhr1p0_1K_B.jpg"
	if FileAccess.file_exists(local):
		var img := Image.load_from_file(ProjectSettings.globalize_path(local))
		if img and not img.is_empty():
			img.generate_mipmaps()
			mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .94
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_material(mat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 142
	for i in range(3,lips.size()):
		var lip: Array = lips[i]
		var width: float = lip[3]-lip[0]
		var depth: float = lips[i+1][1]-lip[1] if i+1<lips.size() else .38
		# 아래 좁은 단의 돌 이음선을 위쪽 갈림까지 이어 넓은 쪽 보행면과 구분한다.
		var seam := minf(width,1.09+.053*(i-3)+.085*sin((i-3)*.85))
		var n := ceili(width/.038)
		var prev := PackedVector3Array()
		var old := PackedColorArray()
		for j in n+1:
			var t := float(j)/n
			var p := Vector3(lip[3]-width*t,lip[2],-lip[1])
			var edge := width*t-seam
			var worn := smoothstep(-.34,-.13,edge)*(1.-smoothstep(-.11,.01,edge))
			var chip := maxf(.019,rng.randf_range(.021,.036)+.011*sin(5.*t*width+i)-.008*worn)
			# 아래 디딤돌은 왼쪽 끝이 먼저 나온다. 실제 발판과의 차이는 6cm 이내다.
			var lower := 1.-smoothstep(5.,9.,float(i))
			var skew := smoothstep(.08,1.,width*t)*(1.-smoothstep(.0,.22,edge))
			chip += lower*(.024*skew)*(.89+.11*cos(i))
			chip = clampf(chip,.024,.06)
			var back := p-Vector3(0,-.009,depth+.003)
			if i+1<lips.size():
				back.x += (lips[i+1][3]-lip[3])*(1.-t)
			var band := PackedVector3Array([p+Vector3(0,-.18,.018),p+Vector3(0,-.019,chip),
				p+Vector3(0,.004,chip*.56),p+Vector3(0,.012,-.032),back])
			var tone := Color(.87,.92,.94)*rng.randf_range(.81,1.1)*(.72+.28*sin(t*PI))
			if edge>0.:
				tone *= Color(.78,.75,.70)
			else:
				tone *= Color(1.42,1.39,1.28)
				tone *= 1.-.34*lower*smoothstep(.18,.4,absf(edge+.51+.04*sin(i)))
			tone *= 1.-.59*(1.-smoothstep(.006,.051,absf(edge)))
			var colors := PackedColorArray([tone*.23,tone*.41,tone*.83,tone,tone*.63])
			if j>0:
				for k in 4:
					for idx: int in [k,k+5,k+6,k,k+6,k+1]:
						var q := prev[idx] if idx<5 else band[idx-5]
						var tint := old[idx] if idx<5 else colors[idx-5]
						tint.a = 1.
						mesh.set_color(tint)
						mesh.set_uv(Vector2(q.x,q.z-q.y)*.85)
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
