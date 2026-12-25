extends RefCounted
## N148 서쪽 운동장 출입구. 기존 옹벽의 꺾임을 따라가고 양쪽 문짝은 운동장 안으로 열어 둔다.
const GREEN := "34554a"
const PIPE := "628080"
const POST := "938e80"

static func build(hill: Node3D,rail: PackedVector3Array) -> void:
	var west := PackedVector3Array([Vector3(182.45,23.32,-153.97),Vector3(181.15,23.45,-154.2),
		Vector3(180.4,23.79,-154.4),Vector3(179.62,24.29,-154.56)])
	var east := PackedVector3Array([Vector3(185.82,23.14,-154.56),Vector3(187.18,23.17,-154.96),
		Vector3(188.5,23.29,-155.38),Vector3(190,23.48,-156),Vector3(191.5,23.52,-156.45),
		Vector3(193,23.58,-156.51),Vector3(194.5,23.55,-156.57),Vector3(196,23.49,-156.63),
		Vector3(197.5,23.44,-156.69),Vector3(199,23.4,-156.75),Vector3(200.5,23.4,-156.81),
		Vector3(202,23.41,-156.87),Vector3(203.5,23.42,-156.96),Vector3(205,23.39,-157.32),
		Vector3(206.5,23.33,-157.68),Vector3(208,23.31,-158.04),Vector3(209.5,23.3,-158.31),
		Vector3(211,23.32,-158.65),Vector3(212.5,23.33,-158.98),
		Vector3(214,23.18,-159.06),Vector3(215.5,23.02,-159.12)])
	var panels: Array[Transform3D] = []
	wing(hill,west,-1.,panels)
	stone_bank(hill,east)
	wing(hill,east,1.,panels)
	side_net(hill,rail.slice(0,8),west[-1],panels)
	mesh_panels(hill,panels,false)
	if rail.size()>=15:
		panels.clear()
		court(hill,rail.slice(-15),panels)
		mesh_panels(hill,panels,true)
	gate_light(hill)
	# 학교 담의 작은 두 색 안내판. 실재 표식은 쓰지 않는다.
	var board := Vector3(186.91,23.83,-154.307)
	var mount := Basis(Vector3.UP,-.124)
	hill.piece(board,Vector3(.64,.35,.023),"ebe9da",mount)
	hill.piece(board+mount*Vector3(0,-.113,.014),Vector3(.63,.111,.006),"218570",mount)
	for i in 3:
		hill.piece(board+mount*Vector3(.076,.112-i*.053,.014),Vector3(.39-i*.044,.02,.006),"285668",mount)
	hill.piece(board+mount*Vector3(-.21,.062,.014),Vector3(.097,.097,.006),"218570",mount.rotated(mount.z,.785))
	# 옹벽 밑에 포개 놓은 낡은 널. 배수구와 보행선 사이에 맞춘다.
	var plank := Vector3(203.16,19.696,-153.914)
	var along := Vector3(1.,-.196,-.135)
	for row in 4:
		for col in 2:
			var dir := along+Vector3(0,.008*sin(row*6+col),.014*sin(row+col))
			var center := plank+Vector3(.11*cos(row*4+col),row*.045,.122*col)
			hill.piece(center,Vector3(2.18+.23*sin(row*5+col),.044,.119),
				["6d5947","85735f","a38d73","746250"][(row+col)%4],Basis(dir,Vector3.UP,dir.cross(Vector3.UP).normalized()))
	hill.wall_boundary(PackedVector3Array([plank-along,plank,plank+along]))
	cover_bank(hill)
	bank_plants(hill.tile_beds)
	preload("res://world/districts/west/SchoolParking.gd").build(hill)
	preload("res://world/districts/west/SchoolBankSteps.gd").build(hill)

# 운동장 쪽 경계는 남기고 길 쪽 석축은 내리막에 붙인다. 양면의 발 높이가 다르다.
static func stone_bank(hill: Node3D,path: PackedVector3Array) -> void:
	var lip := [-154.56,-154.39,-154.38,-154.48,-154.52,-154.45,-154.29,-154.16,-154.04,-154.05,-154.06,-154.13,
		-154.26,-154.54,-154.93,-155.43,-155.92,-156.34,-156.63,-156.19,-156.13]
	var foot := [22.94,22.66,22.39,22.07,21.78,21.49,21.22,20.97,20.71,20.47,20.21,19.94,19.64,19.34,19.04,18.73,18.47,18.2,17.78,17.67,17.6]
	var back := path.duplicate()
	hill.wall_boundary(back)
	var edge := PackedVector3Array()
	var stones := SurfaceTool.new()
	stones.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in path.size():
		path[i].z = lip[i]
		edge.append(Vector3(path[i].x,foot[i],path[i].z))
		if i==0:continue
		var a := path[i-1]
		var b := path[i]
		var run := b-a
		var n := run.cross(Vector3.UP).normalized()
		var span := run.slide(Vector3.UP).length()
		var basis := Basis(run/span,Vector3.UP,n)
		var depth := b.y-edge[i].y+.34
		hill.piece((a+b)*.5-Vector3.UP*depth*.5-n*.215,Vector3(span+.04,depth,.61),"ridge_stone",basis)
		if i>=9:
			# N144에서 보이던 흙비탈을 운동장 옹벽 뒤에 넣고 상단을 덮는다.
			var reach := maxf(a.z-back[i-1].z,b.z-back[i].z)
			hill.piece((a+b)*.5-Vector3.UP*.19+Vector3.FORWARD*(reach*.5+.08),
				Vector3(span+.12,.35,reach+.15),"817e74",Basis(run/span,Vector3.UP,Vector3.BACK))
		if i>=2:
			for row in range(ceili(depth/.18)):
				for col in 4:
					quarry_face(stones,path,8*(i-1)+2*col+row%2,row)
		# 길이 꺾이는 끝의 긴 대각선은 짧은 충돌선 두 개로 잇는다.
		if span>1.65:
			edge.insert(edge.size()-1,edge[-2].lerp(edge[-1],.5))
	for i in range(path.size()-1,0,-1):
		if path[i].distance_to(path[i-1])>1.72:
			path.insert(i,path[i-1].lerp(path[i],.5))
	hill.wall_boundary(edge)
	var rock := MeshInstance3D.new()
	stones.generate_normals()
	rock.mesh = stones.commit()
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.vertex_color_is_srgb = true
	finish.albedo_texture = hill.aggregate
	finish.albedo_color = Color(1.01,1.09,1.22)
	finish.roughness = .95
	rock.material_override = finish
	hill.add_child(rock)
	streetlight(hill,Vector3(188.36,22.42,-154.09))
	streetlight(hill,Vector3(213.83,17.884,-155.71))

static func streetlight(hill: Node3D,lamp: Vector3) -> void:
	var tubes := {}
	hill.porch_pots.append(lamp)
	hill.tube(tubes,lamp+Vector3.UP*.073,.155,.22,POST)
	hill.tube(tubes,lamp+Vector3.UP*.58,.097,.87,"975e56")
	hill.tube(tubes,lamp+Vector3.UP*2.35,.055,2.74,"a57368")
	for h: float in [.19,.25,.92,.99,1.09,3.61]:
		hill.tube(tubes,lamp+Vector3.UP*h,.115 if h<1. else .071,.039,"85554c")
	var cap := lamp+Vector3(.02,3.98,.53)
	hill.span(lamp+Vector3.UP*3.68,cap,.058,.058,"975e56")
	hill.tube(tubes,cap,.188,.067,"85554c")
	hill.tube(tubes,cap-Vector3.UP*.11,.126,.17,"eee1c4")
	HareLamps.mark(hill,cap-Vector3.UP*.11,Vector3(.25,.17,.25))
	hill.finish_tubes(tubes,12)

# 이웃 돌끼리 같은 꼭짓점을 쓰고 모서리를 조금씩 깎아 줄눈을 남긴다.
static func corner(path: PackedVector3Array,x: int,y: int) -> Vector3:
	var i := floori(x/8.)
	var at := path[i].lerp(path[mini(i+1,path.size()-1)],(x%8)/8.)
	var seed := x*47+y*129
	if x>=64:
		# 아랫담은 넓고 납작한 돌. 같은 사선 위에 줄눈이 겹치지 않게 꼭짓점을 흔든다.
		var dx := .066*sin(seed*.742+x*y*.83)+.037*cos(y*.42+x*.88)
		var dy := .063*cos(seed*.657+x*y*.25)+.027*sin(x*.512+y*.34)
		return at+Vector3(dx,-.18*y+(dy if y else 0.),.129+.008*sin(seed))
	return at+Vector3(.057*sin(seed),-.18*y+(.055*cos(seed*3) if y else 0.),.113)

static func quarry_face(mesh: SurfaceTool,path: PackedVector3Array,x: int,y: int) -> void:
	var rim := [corner(path,x-1,y),corner(path,x,y-1),corner(path,x+1,y),corner(path,x,y+1)]
	if y==0:rim.remove_at(1)
	var key := x*17+y*31
	var center := corner(path,x,y)+Vector3.BACK*(.034+.019*cos(key))
	var color := Color("afa99d")*(.87+.12*sin(key))
	if x>=64:
		center.z = corner(path,x,y).z+.014+.007*cos(key)
		color = Color("c3b9a4")*(.91+.165*sin(key)+.095*cos(x*1.31))
	for i in rim.size():
		var a: Vector3 = rim[i]
		var b: Vector3 = rim[(i+1)%rim.size()]
		var cut := a.lerp(b,.48+.17*cos(key+i))
		cut.z += .016+.012*sin(key+i)
		if x>=64:
			cut = a.lerp(b,.5)+Vector3(.01*sin(a.y+b.y),.012*cos(a.x+b.x),.006)
		for pair in [[a,cut],[cut,b]]:
			for pt: Vector3 in [center,pair[0],pair[1]]:
				var v := pt.lerp(center,.057)
				if x>=64:
					v = pt.lerp(center,.052+.015*sin(key))
					if pt!=center:v.z -= .006
				var uv := Vector2(v.x,v.y)*1.42
				if x>=64:
					# 돌마다 결을 달리하고 줄눈 안쪽에 그늘을 둔다.
					uv = (uv*.43).rotated(key)
					mesh.set_color(color*(1.02 if pt==center else .965+.059*cos(pt.x*57.+pt.y*24.)))
				else:
					mesh.set_color(color)
				mesh.set_uv(uv)
				mesh.add_vertex(v)

static func wing(hill: Node3D,path: PackedVector3Array,side: float,panels: Array[Transform3D]) -> void:
	var post := path[0]
	hill.wall_boundary(path)
	hill.porch_pots.append(post)
	var frame := Basis(Vector3.UP,.174)
	var height := 1.67 if side>0 else 1.36
	var width := .406 if side>0 else .355
	hill.piece(post+Vector3.UP*(height*.5-.1),Vector3(width,height+.2,width+.046),"817e74",frame)
	hill.piece(post+Vector3.UP*(height+.009),Vector3(width+.008,.022,width+.055),POST,frame)
	hill.piece(post+Vector3.UP*.051,Vector3(width+.025,.19,width+.074),POST,frame)
	leaf(hill,post,side)
	var high := 4.45 if side<0 else 4.12
	var low := .92 if side<0 else 1.01
	for i in range(1,path.size()):
		var a := path[i-1]
		var b := path[i]
		var run := b-a
		var axis := run.slide(Vector3.UP).normalized()
		var normal := axis.cross(Vector3.UP)
		var span_m := run.slide(Vector3.UP).length()
		var slope := Basis(run/span_m,Vector3.UP,normal)
		var mid := (a+b)*.5
		hill.piece(mid+Vector3.UP*(low*.5-.25),Vector3(span_m+.018,low+.5,.168),POST,slope)
		hill.piece(mid+Vector3.UP*low,Vector3(span_m-.008,.068,.197),"9d9586",slope)
		if side>0 and i<=8:
			# 학교 정문 옆의 다섯 단 블록은 경사와 평행하게 쌓인다.
			for row in 5:
				var h := .1+row*.2
				for col in 3:
					var at := a+run*((col+.5)/3.)+Vector3.UP*h
					hill.piece(at,Vector3(span_m/3.-.01,.19,.191),"817e74" if (row+col+i)%4 else POST,slope)
		if side>0 and i==1:
			# 첫 칸은 문 기둥 위를 비우고 운동장 안쪽으로 공막이 망을 꺾는다.
			var inner := a+Vector3(.085,0,-1.692)
			var panel_center := a.lerp(inner,.5)+Vector3.UP*1.81
			hill.piece(a+Vector3.UP*1.91,Vector3(.041,.42,.041),GREEN)
			hill.piece(inner+Vector3.UP*1.16,Vector3(.046,1.93,.046),GREEN)
			for lift: float in [1.52,2.1]:
				hill.span(a+Vector3.UP*lift,inner+Vector3.UP*lift,.033,.033,GREEN)
			panels.append(Transform3D(Basis(inner-a,Vector3.UP*.58,(inner-a).cross(Vector3.UP).normalized()),panel_center))
			# 안쪽 지주는 열린 문짝 끝에 고정하므로 문짝과 충돌선을 공유한다.
			hill.piece(b+Vector3.UP*((high+low)*.5),Vector3(.075,high-low+.086,.075),GREEN)
			hill.span(b+Vector3.UP*1.16,b.lerp(path[i+1],.56)+Vector3.UP*2.78,.047,.047,GREEN)
			for h: float in [1.23,2.71,4.10]:
				hill.piece(b+Vector3.UP*h,Vector3(.087,.057,.087),"546b62")
			continue
		if i==1:
			hill.piece(a+Vector3.UP*((high+1.3)*.5),Vector3(.062,high-1.27,.062),PIPE)
		hill.piece(b+Vector3.UP*((high+low)*.5),Vector3(.066,high-low+.086,.066),PIPE)
		hill.piece(b+Vector3.UP*(high+.049),Vector3(.076,.032,.076),"899a93")
		for y: float in [low+.08,high]:
			hill.span(a+Vector3.UP*y,b+Vector3.UP*y,.035,.035,PIPE)
		panels.append(Transform3D(Basis(run,Vector3.UP*(high-low-.08),normal),mid+Vector3.UP*((high+low+.08)*.5)))

static func leaf(hill: Node3D,post: Vector3,side: float) -> void:
	var hinge := post+Vector3(-side*.105,0,-.232)
	var tip := hinge+Vector3(side*.19,0,-1.46)
	hill.wall_boundary(PackedVector3Array([post,hinge,tip]))
	var bottom := .235 if side>0 else .112
	for h: float in [bottom,bottom+.90]:
		hill.span(hinge+Vector3.UP*h,tip+Vector3.UP*h,.048,.046,GREEN)
	for i in 13:
		var center := hinge.lerp(tip,i/12.)+Vector3.UP*(bottom+.45)
		var width := .047 if i==0 or i==12 else .016
		hill.piece(center,Vector3(width,.903,width),GREEN)
	for h: float in [bottom+.095,bottom+.81]:
		hill.piece(hinge+Vector3.UP*h,Vector3(.065,.094,.074),"50645c")
		hill.piece(hinge+Vector3(0,h,.048),Vector3(.047,.049,.102),"454b48")
	hill.piece(tip+Vector3.UP*(bottom+.61),Vector3(.087,.14,.062),"47645a")

static func gate_light(hill: Node3D) -> void:
	# 서쪽 담 바깥에 붙은 전주와 붉은 가로등. 밑동까지 담의 충돌 범위 안에 둔다.
	var pipes := {}
	var pole := Vector3(182.08,23.35,-153.84)
	hill.tube(pipes,pole+Vector3.UP*3.57,.103,7.48,"a29f95")
	for h: float in [2.78,3.06,4.52,6.2]:
		hill.tube(pipes,pole+Vector3.UP*h,.112,.034,"575b54")
	hill.span(pole+Vector3.UP*3.06,pole+Vector3(-.63,3.06,.08),.056,.056,"353b3b")
	hill.span(pole+Vector3.UP*2.78,pole+Vector3(-.56,3.06,.07),.032,.032,"353b3b")
	var lamp := Vector3(181.61,23.408,-153.94)
	var paint := "95584a"
	hill.tube(pipes,lamp+Vector3.UP*1.91,.041,3.86,paint)
	hill.tube(pipes,lamp+Vector3.UP*.34,.084,.94,paint)
	for h: float in [.08,.52,.81]:
		hill.tube(pipes,lamp+Vector3.UP*h,.099,.037,"80483d")
	var cap := lamp+Vector3(-.075,3.93,.52)
	hill.span(lamp+Vector3.UP*3.8,cap,.056,.062,paint)
	hill.span(lamp+Vector3.UP*3.56,lamp+Vector3(-.05,3.89,.35),.027,.032,paint)
	hill.tube(pipes,cap,.198,.064,paint)
	hill.tube(pipes,cap-Vector3.UP*.103,.132,.15,"dcd6bd")
	HareLamps.mark(hill,cap-Vector3.UP*.103,Vector3(.26,.15,.26))
	hill.tube(pipes,cap-Vector3.UP*.19,.083,.038,"784a40")
	hill.finish_tubes(pipes,12)

# 서쪽 돌담의 방수포. 모퉁이 한 폭은 길게, 나머지는 석축이 보이게 걷어 올린다.
static func cover_bank(hill: Node3D) -> void:
	var edge := PackedVector3Array()
	for s: float in [0.,1.17,2.34,3.51,4.68]:
		var lip := bank_lip(s)
		edge.append(Vector3(lip.x,24.65+.137*s,lip.z))
	hill.wall_boundary(edge)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .54
	mat.vertex_color_use_as_albedo = true
	surface.set_material(mat)
	var pipes := {}
	for s: float in [0.,.97,2.4,3.71,4.63]:
		var at := cloth_top(s)
		hill.tube(pipes,at+Vector3(-.1,-.94,0),.018,1.96,"51574a")
		hill.span(at+Vector3(-.1,.044,0),at+Vector3(.056,-.05,0),.012,.013,"343830")
		hill.piece(at+Vector3(.056,-.051,0),Vector3(.024,.049,.042),"676956")
	for i in 24:
		var s := .17+i*.19+.07*sin(i*8.)
		if i in [3,4,11,14,15,20]:
			continue
		var at := bank_lip(s)
		hill.tile_beds.append(["fern",at.x+.015,24.65+.137*s,at.z,(.32 if s<.85 else .55+.18*sin(4.*i)),i*2.12])
	# 두 폭의 겹침은 앞쪽 천만 길 쪽으로 빼서 접힌 자락을 분리한다.
	var second := drape(surface,0.,.99,48,true,0)
	drape(surface,.94,4.68,144,false,second)
	surface.generate_normals()
	var cover := MeshInstance3D.new()
	cover.mesh = surface.commit()
	hill.add_child(cover)
	hill.finish_tubes(pipes,8)

static func bank_lip(s: float) -> Vector3:
	var y := 26.32+.10*s+.19*smoothstep(2.15,3.6,s)
	return Vector3(176.648-.055*s,y,-150.88-s)

# 지주는 담 위로 올려 묶되 담턱에 뿌리내린 풀의 높이는 고정한다.
static func cloth_top(s: float) -> Vector3:
	return bank_lip(s)+Vector3.UP*(.35-.17*smoothstep(.9,3.5,s))

static func drape(surface: SurfaceTool,start: float,end: float,steps: int,long_end: bool,base: int) -> int:
	for i in range(steps+1):
		var u := float(i)/steps
		var s := lerpf(start,end,u)
		var lip := cloth_top(s)
		if long_end:
			lip.z += .018*pow(1.-u,4.)
		var drop := 1.52+.28*u+.128*sin(u*PI)-.12*pow(1.-u,5.) if long_end else .95-.18*u+.035*sin(4.6*s)+.025*sin(11.*s)+.19*exp(-55.*(s-3.7)*(s-3.7))
		for j in 33:
			var v := maxf(0.,(j-4.)/28.)
			var wrap := maxf(0.,1.-j*.25)
			# 고정점에서 퍼지는 사선 주름과 아래로 처지는 자락을 겹친다.
			var fan := s+.135*v*sin(3.6*s)+.042*sin(5.*v+2.*s)
			var crease := sin(23.*fan)+.41*sin(48.*fan+v*3.1)
			var fold := exp(-pow((u+.63*v-.75)*8.,2.)) if long_end else 0.
			var pull := smoothstep(.0,.18,v)*(1.-wrap)
			var x := -.54*wrap+.025*(1.-wrap)+.022*crease*(.36+v)+.04*sin(PI*v)
			var z := -.033*sin(v*5.+s*3.)*v
			if long_end:
				x += .052*v+.082*fold*pull-.072*pow(1.-u,6.)*(1.-wrap)
				z += .07*sin(PI*v)*(1.-u)-.105*pow(v,3.)*pow(1.-u,3.)
			var sag := .028*sin(4.*s)*v+.009*crease*v+.032*fold*pull
			var p := lip+Vector3(x,-drop*v-.14*wrap*wrap+sag,z)
			var shade := 1.05+.107*crease-.32*fold*pull+.039*sin(33.*s+j*1.4)
			if j==32 or i==0 or i==steps:
				shade *= .71
			surface.set_color(Color(.134*shade,.227*shade,.87*shade))
			surface.add_vertex(p)
			if i>0 and j>0:
				var k := base+i*33+j
				for index: int in [k-34,k,k-33,k-34,k-1,k]:
					surface.add_index(index)
	return base+(steps+1)*33

# 방수포에서 운동장 쪽으로 본 통로. 굽이에서 좁아졌다가 위쪽 집 앞에서 다시 벌어진다.
static func lane_edge(line: PackedVector3Array,turn_count: int) -> PackedVector3Array:
	if turn_count<15:
		return line
	var inset := [0.15,.52,.56,.56,.54,.49,.35,.19,.07]
	for i in inset.size():
		line[6+i].x -= inset[i]
	return line

static func bank_plants(beds: Array) -> void:
	# 담턱은 낮게 비우고, 중간에 비친 집과 끝의 우거진 가지를 나눈다.
	for i in 17:
		var s := .13+i*.34
		var lip := bank_lip(s)
		var root := lip+Vector3(-.89-.08*sin(i*2.4),-.31-.27*cos(s*1.1),.04*sin(i))
		var size := .41+.14*sin(i*2.03)-.10*cos(1.3*s)
		beds.append(["shrub",root.x,root.y,root.z,size,2.37*i])
		if i%3!=1:
			beds.append(["sedge",lip.x-.23,lip.y-.22,lip.z,.82+.22*sin(i),i*1.64])
	for tree: Vector3 in [Vector3(175.18,26.41,-152.25),Vector3(175.32,26.71,-155.25)]:
		beds.append(["kusu",tree.x,tree.y,tree.z,.41 if tree.z< -154. else .31,tree.z])

# 길과 운동장의 단차를 따라 기존 난간의 교정 쪽에 철망을 붙인다.
static func side_net(hill: Node3D,rail: PackedVector3Array,corner: Vector3,panels: Array[Transform3D]) -> void:
	if rail.is_empty():
		return
	var offset := Vector3(.055,0.,0.)
	const HEIGHT := 3.86
	# 교문 쪽 마지막 지주에서 굽이까지 그물을 이어 빈 틈을 막는다.
	var a := corner+Vector3.UP*(4.45-HEIGHT)
	hill.wall_boundary(PackedVector3Array([corner,rail[0]+offset]))
	for i in rail.size():
		var b := rail[i]+offset
		hill.piece(b+Vector3.UP*(HEIGHT*.5),Vector3(.052,HEIGHT,.052),PIPE)
		hill.span(a+Vector3.UP*HEIGHT,b+Vector3.UP*HEIGHT,.044,.044,PIPE)
		var run := b-a
		var normal := run.cross(Vector3.UP).normalized()
		var center := (a+b)*.5+Vector3.UP*((HEIGHT+.08)*.5)
		panels.append(Transform3D(Basis(run,Vector3.UP*(HEIGHT-.08),normal),center))
		a = b

# 기존 노면을 따라가되 같은 재질을 쓰는 이웃 셀에는 덧칠하지 않는다.
static func pave(node: MeshInstance3D,materials: Dictionary) -> void:
	if materials.has("SchoolSlope"):
		node.material_override = materials.SchoolSlope
		return
	var ground := node.material_override as ShaderMaterial
	if not ground:return
	var image := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/gen/p_conc_broom_Color.png"))
	if not image:return
	image.generate_mipmaps()
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://shaders/SchoolSlope.gdshader")
	surface.set_shader_parameter("broom",ImageTexture.create_from_image(image))
	for key in ["contact_tex","contact_map","cement_tex"]:
		surface.set_shader_parameter(key,ground.get_shader_parameter(key))
	node.material_override = ground.duplicate()
	node.material_override.next_pass = surface
	materials.SchoolSlope = node.material_override

# 운동장 옆 굽이에서 높은 공막이 그물이 끝나고 계단 쪽은 낮은 세 줄 난간으로 이어진다.
static func court(hill: HareStructure,line: PackedVector3Array,panels: Array[Transform3D]) -> void:
	var tubes := {}
	# N098 270·315도에서 가로등은 높은 그물 끝보다 길 쪽이고, 자전거는 그 뒤에 선다.
	# 기존 보행 경계 밖으로 받침을 내밀어 운동장 쪽 비탈에 묻는다.
	var lamp := Vector3(178.20,27.79,-186.05)
	var pad := Vector3(177.94,27.79,-184.78)
	hill.piece(pad-Vector3.UP*1.87,Vector3(1.63,3.55,3.29),"ridge_stone")
	hill.piece(pad-Vector3.UP*.064,Vector3(1.72,.128,3.37),"787369")
	hill.wall_boundary(PackedVector3Array([lamp-Vector3.RIGHT*.21,lamp+Vector3.RIGHT*.21]))
	# 난간 하부는 길의 굽이를 따르고 높은 그물은 주차 턱 바깥으로 감는다.
	var turn := Vector3(177.47,27.79,-183.23)
	hill.piece(pad+Vector3(-.01,-.27,1.56),Vector3(1.59,.4,.16),"716e64")
	line = line.duplicate()
	line[7] = Vector3(178.59,27.79,-183.23)
	line[8] = Vector3(178.59,27.79,-186.35)
	line.insert(9,Vector3(177.18,27.68,-186.35))
	line.insert(7,turn)
	const NET_TOP := 5.0
	const LINK := "87939b"
	hill.set("school_curb",line)
	var links: Array[Transform3D] = []
	var pipes := HareStreetProps.new()
	pipes.name = "SchoolRails"
	hill.add_child(pipes)
	for i in line.size():
		var p := line[i]
		const PAINT := "c3cacb"
		hill.tube(tubes,p+Vector3.UP*.60,.027 if i>9 else .034,1.01,PAINT if i>9 else LINK)
		# 굽이의 기둥 몇 개는 가로대를 댄 자리와 밑동부터 칠이 터져 녹이 났다.
		if i in [10,11,13,14]:
			rusty(hill,p+Vector3.UP*.02,p+Vector3.UP*1.115,.0285,.0)
		if i in [0,3,6,9]:
			hill.tube(tubes,p+Vector3(.07,NET_TOP*.5,0),.082,NET_TOP,"ddd8c4")
			hill.tube(tubes,p+Vector3(.07,NET_TOP-.02,0),.093,.10,"cfcab8")
		if i==0:
			continue
		var a := line[i-1]
		if i<=9:
			# 운동장 쪽은 파르스름한 쇠기둥 사이에 마름모 철망을 맸다.
			var step := p-a
			pipes.pipe([a+Vector3.UP*1.09,p+Vector3.UP*1.09],.022,LINK,false)
			pipes.pipe([a+Vector3.UP*.22,p+Vector3.UP*.22],.006,LINK,false,6)
			links.append(Transform3D(Basis(step,Vector3.UP*.88,step.cross(Vector3.UP).normalized()),(a+p)*.5+Vector3.UP*.65))
		else:
			for h: float in [1.09,.69,.31]:
				pipes.pipe([a+Vector3.UP*h,p+Vector3.UP*h],.021,PAINT,false)
				# 이음쇠마다 녹이 슬어 칠이 일어났다.
				for q: Array in [[p,a,i],[a,p,i-1]]:
					var way: Vector3 = ((q[1] as Vector3)-(q[0] as Vector3)).normalized()
					var worn: bool = q[2] in [10,11,13,14]
					var joint: Vector3 = q[0]+Vector3.UP*h
					if worn:
						rusty(hill,joint-way*.01,joint+way*.075,.0272,.6)
						rusty(hill,joint+way*.075,joint+way*.42,.0216,-.12)
					else:
						pipes.pipe([joint,joint+way*.045],.0262,PAINT,false)
		# 높은 그물은 자전거 자리를 돌아가지 않고 큰 기둥끼리 곧게 잇는다(N098 0·315도).
		if i<=6 or i==9:
			if i==9:
				a = line[6]
			var foot := .16 if i<=6 else 1.12
			var run := p-a
			var center := (a+p)*.5+Vector3(.07,(NET_TOP+foot)*.5,0)
			panels.append(Transform3D(Basis(run,Vector3.UP*(NET_TOP-foot),run.cross(Vector3.UP).normalized()),center))
			hill.span(a+Vector3(.07,NET_TOP,0),p+Vector3(.07,NET_TOP,0),.085,.085,"ddd8c4")
	pipes.finish()
	mesh_panels(hill,links,false,Vector3(.36,.40,.42))
	# 받침 위에 주철 기둥의 밑동과 고리를 포갠다.
	hill.piece(lamp+Vector3.UP*.04,Vector3(.4,.22,.4),"85796b")
	for band: Array in [[.22,.18,.21],[.37,.14,.11],[.84,.115,.88],[1.3,.15,.06],[1.39,.12,.12],[3.23,.062,3.62],[5.04,.093,.12]]:
		hill.tube(tubes,lamp+Vector3.UP*band[0],band[1],band[2],"78473f")
	for i in 12:
		var angle := TAU*i/12.
		var rib := Vector3(.115*cos(angle),.84,.115*sin(angle))
		hill.tube(tubes,lamp+rib,.009,.85,"643d36")
	for ring: Array in [[.175,.187],[.298,.183],[.416,.143],[1.265,.145],[1.43,.102]]:
		hill.tube(tubes,lamp+Vector3.UP*ring[0],ring[1],.024,"5d3833")
	hill.span(lamp+Vector3.UP*5.,lamp+Vector3(-.75,5.22,0),.066,.07,"8e5c50")
	hill.piece(lamp+Vector3(-.78,5.2,0),Vector3(.52,.105,.21),"786e64")
	hill.piece(lamp+Vector3(-.78,5.14,0),Vector3(.43,.035,.18),"fff2cb")
	hill.finish_tubes(tubes)
	var row := HareStreetProps.new()
	row.name = "SchoolBikes"
	hill.add_child(row)
	# N098에는 노란 자전거, 회색 장바구니 자전거, 빨간 산악자전거, 하늘색 자전거가 차례로 선다.
	# 자리, 방향, 앞바퀴 쪽이 높은 만큼, 모형, 칠
	var bikes := [
		[Vector3(177.57,27.223,-175.6),.06,0.,"bike_city","2b2a26"],[Vector3(177.49,27.228,-177.64),-.04,.03,"bike_city","2f5f68"],
		[Vector3(177.38,27.313,-179.95),.07,.06,"bike_city","6e1a18"],[Vector3(177.17,27.483,-182.05),.18,.12,"school_bike_blue","ffffff"],
		[Vector3(178.37,27.803,-184.17),3.10,0.,"bike_city","b97a10"],[Vector3(177.99,27.803,-184.86),3.26,0.,"bike_city","8a9196"],
		[Vector3(177.03,27.558,-192.1),-.06,-.03,"bike_city","15171a"],[Vector3(177.2,27.518,-194.21),.12,-.01,"school_bike_white","ffffff"]]
	for bike: Array in bikes:
		# 받침다리로 선 만큼 살짝 기운다.
		var stand := Basis(Vector3.UP,PI*.5+bike[1])*Basis(Vector3.BACK,atan2(bike[2],1.1))*Basis(Vector3.RIGHT,.07)
		row.put(bike[3],Transform3D(stand,bike[0]),bike[4])
	row.finish()
	for i in bikes.size():
		var p: Vector3 = bikes[i][0]
		var axle := Basis(Vector3.UP,bikes[i][1])*Vector3.FORWARD*.81
		hill.wall_boundary(PackedVector3Array([p-axle,p+axle]))

# 칠이 들뜨고 녹이 번진 쇠관. more가 클수록 녹이 많다. 이음매(양 끝)와 가로대 높이에서 녹이 짙다.
static func rusty(hill: Node3D,a: Vector3,b: Vector3,radius: float,more: float) -> void:
	var tube := CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = a.distance_to(b)
	tube.radial_segments = 14
	tube.rings = 1
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/RustPaint.gdshader")
	mat.set_shader_parameter("more",more)
	mat.set_shader_parameter("base_y",a.y if absf(b.y-a.y)>.9 else -100.)
	mat.set_shader_parameter("start",a)
	var node := MeshInstance3D.new()
	node.mesh = tube
	node.material_override = mat
	node.transform = Transform3D(Basis(Quaternion(Vector3.UP,a.direction_to(b))),(a+b)*.5)
	hill.add_child(node)

static func mesh_panels(hill: Node3D,panels: Array[Transform3D],ball_net: bool,paint := Vector3.ZERO) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/BallNet.gdshader") if ball_net else preload("res://shaders/LineMesh.gdshader")
	if paint!=Vector3.ZERO:
		mat.set_shader_parameter("paint",paint)
		mat.set_shader_parameter("cell",.062)
	var net := QuadMesh.new()
	net.material = mat
	var batch := MultiMesh.new()
	batch.mesh = net
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.instance_count = panels.size()
	for i in panels.size():
		batch.set_instance_transform(i,panels[i])
	var wire := MultiMeshInstance3D.new()
	wire.multimesh = batch
	wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hill.add_child(wire)
