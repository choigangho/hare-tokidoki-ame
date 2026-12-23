extends RefCounted
## N159·N163·N169. 학교 아래 골목과 위쪽 계단 사이의 석축. 길 가장자리와 담 윗선은 따로 잰다.
# 동쪽 발치 x, 바닥 높이, z, 갓돌 높이
const LINE := [
	Vector4(216.7,17.51,-152.4,20.72),Vector4(216.03,17.46,-151.4,20.89),
	Vector4(216.30,17.39,-150.2,20.87),Vector4(216.69,17.31,-149,20.76),
	Vector4(217.12,17.22,-147.8,20.52),Vector4(217.55,17.12,-146.6,20.31),
	Vector4(217.99,16.96,-145.4,20.03),Vector4(218.46,16.71,-144.2,19.74),
	Vector4(218.87,16.38,-143,19.46),Vector4(219.39,15.96,-141.8,19.17),
	Vector4(219.97,15.46,-140.6,18.77),Vector4(220.47,14.96,-139.4,18.25),
	Vector4(221.01,14.46,-138.2,17.69),Vector4(221.44,14.07,-137.2,17.19),
	Vector4(222.06,13.81,-136.12,16.69),Vector4(222.66,13.58,-135.02,15.99),
	Vector4(223.23,13.43,-134.51,15.52),Vector4(224.12,13.26,-133.67,15.32),
	Vector4(224.87,13.06,-132.51,15.14),Vector4(225.75,12.86,-131.62,14.98),
	Vector4(226.72,12.67,-131.05,14.78),Vector4(227.97,12.44,-130.73,14.37)]

static func build(hill: Node3D,rock: Texture2D) -> void:
	var path := PackedVector3Array()
	var crest := PackedVector3Array()
	var distance := PackedFloat32Array([0.])
	for v: Vector4 in LINE:
		var base := Vector3(v.x,v.y,v.z)
		var bend := smoothstep(221.44,224.99,v.x)
		# 굽이 아래쪽은 낮은 기존 갓돌 바깥을 지나도록 위쪽의 물림 폭을 좁힌다.
		var lip := smoothstep(221.46,222.65,v.x)
		var top := Vector3(v.x+.53-.21*bend-.24*lip,v.w,v.z-.19-.31*bend+.36*lip)
		path.append(base)
		crest.append(top)
		if path.size()<2:continue
		var run := base-path[-2]
		var length := run.slide(Vector3.UP).length()
		distance.append(distance[-1]+length)
		var inward := Vector3.UP.cross(run).normalized()
		var rise := top-crest[-2]
		var frame := Basis(rise/length,Vector3.UP,-inward)
		var mid := (top+crest[-2])*.5
		# 기울어진 줄눈 바로 안쪽에 암반을 채워 흙과 측구가 비치지 않게 한다.
		var tilt := Vector3(.151-.112*lip,1.,-.054+.016*lip)
		var core := Basis(rise/length,tilt,-inward)
		hill.piece(mid-tilt*2.09+inward*.073,Vector3(length+.037,4.12,.24),"47443e",core)
		hill.piece(mid+inward*.51-Vector3.UP*1.96,Vector3(length+.12,3.87,1.09),"ridge_stone",frame)
		hill.piece(mid+inward*.17,Vector3(length+.039,.17,.57),"817e74",frame)
		if v.x<222.:
			hill.piece(mid+inward*.08+Vector3.UP*.23,Vector3(length+.02,.39,.18),"938e80",frame)
		else:
			var lift := .59 if v.x<226. else .48
			hill.piece(mid+inward*.04+Vector3.UP*lift*.5,Vector3(length+.026,lift,.179),"817e74",frame)
			hill.piece(mid+inward*.04+Vector3.UP*lift,Vector3(length+.03,.041,.207),"69675f",frame)
			var pier := Basis(run.slide(Vector3.UP).normalized(),Vector3.UP,-inward)
			hill.piece(top+inward*.04+Vector3.UP*lift*.52,Vector3(.208,lift+.21,.233),"817e74",pier)
			hill.piece(top+inward*.04+Vector3.UP*(lift+.122),Vector3(.226,.045,.251),"938e80",pier)
	hill.wall_boundary(path)
	facing(hill,rock,crest,distance,17,0,Color(3.15,3.06,3.0))
	bend(hill,rock)
	lattice(hill)
	junction_wall(hill)
	collection_rack(hill)
	pruned_pine(hill)

# N163 모서리를 돌아갈 때 돌의 돌출 방향도 함께 돌린다.
static func outward(p: Vector3) -> Vector3:
	var t := smoothstep(221.7,227.7,p.x)
	return Vector3(-1.,0.,.13).lerp(Vector3(-.23,0.,1.),t).normalized()

static func point(crest: PackedVector3Array,d: PackedFloat32Array,x: int,y: int) -> Vector3:
	var seed := x*157+y*67
	var s := clampf(x*.245+.068*sin(seed),0.,d[-1])
	var i := clampi(d.bsearch(s),1,d.size()-1)
	var a := crest[i-1]
	var b := crest[i]
	var p := a.lerp(b,(s-d[i-1])/(d[i]-d[i-1]))
	var drop := y*.241+(.061*cos(seed) if y else .04)
	var turn := smoothstep(221.98,222.92,p.x)
	return p-Vector3((.151-.112*turn)*drop,drop,(-.054+.016*turn)*drop)+outward(p)*.104

static func stone(st: SurfaceTool,c: PackedVector3Array,d: PackedFloat32Array,x: int,y: int) -> void:
	var rim := [point(c,d,x-1,y),point(c,d,x,y-1),point(c,d,x+1,y),point(c,d,x,y+1)]
	if y==0:rim.remove_at(1)
	var seed := x*83+y*19
	var center := point(c,d,x,y)
	center += outward(center)*(.047+.018*sin(seed))
	var tint := Color("b8b9b9")*(.86+.15*cos(seed))*(1.-.59*smoothstep(-138.3,-136.7,center.z))
	tint *= Color.WHITE.lerp(Color(.94,1.04,1.18),smoothstep(-136.9,-135.05,center.z))
	for j in rim.size():
		var a: Vector3 = rim[j]
		var b: Vector3 = rim[(j+1)%rim.size()]
		var cut := a.lerp(b,.46+.2*sin(seed+j))
		cut += outward(cut)*(.029+.016*cos(seed-j))
		for pair in [[a,cut],[cut,b]]:
			for v: Vector3 in [center,pair[0],pair[1]]:
				var pos := v.lerp(center,.032)
				st.set_color(tint)
				st.set_uv(Vector2(pos.z+maxf(pos.x-221.4,0.)*.84,pos.y)*.74)
				st.add_vertex(pos)

# 맞은편 집 하부. 동쪽 기초의 두 모서리를 따라 문턱을 높인다.
static func house_frame() -> Transform3D:
	var along := Vector3(-3.80,0,-9.78).normalized()
	var frame := Basis(along,Vector3.UP,along.cross(Vector3.UP))
	return Transform3D(frame,Vector3(215.74,16.19,-142.03)+frame.z*.49)

static func lattice(hill: Node3D) -> void:
	var home := house_frame()
	var frame := home.basis
	var start := home.origin
	var edge := PackedVector3Array()
	for i in 9:
		edge.append(start+frame*Vector3(i*1.24,minf(i*.235,1.26),.285))
	hill.wall_boundary(edge)
	const WOOD := "80563c"
	const DARK := "32271f"
	hill.piece(start+frame*Vector3(4.96,2.04,.094),Vector3(9.92,4.39,.24),"d4cbb4",frame)
	hill.piece(start+frame*Vector3(4.96,4.26,.32),Vector3(10.04,.13,.92),DARK,frame)
	for end: float in [0.,9.92]:
		hill.piece(start+frame*Vector3(end,1.99,-.25),Vector3(.12,4.58,.88),"d4cbb4",frame)
	for i in 5:
		hill.piece(start+frame*Vector3(i*1.24,2.11,.236),Vector3(.108,4.34,.125),WOOD,frame)
	for i in 4:
		var base := [.38,.71,1.,1.18][i] as float
		var x := i*1.24+.62
		var high := 3.08
		var mid := (base+high)*.5
		hill.piece(start+frame*Vector3(x,base*.5-.15,.215),Vector3(1.23,base+.3,.132),"817e74",frame)
		if i>0:
			hill.piece(start+frame*Vector3(x,mid,.227),Vector3(1.14,high-base,.062),"182123",frame)
			for j in 9:
				hill.piece(start+frame*Vector3(x+(j-4)*.125,mid,.304),Vector3(.047,high-base,.092),"775943",frame)
			for t: float in [.08,.64,.95]:
				hill.piece(start+frame*Vector3(x,lerpf(base,high,t),.28),Vector3(1.17,.047,.061),DARK,frame)
		else:
			hill.piece(start+frame*Vector3(x,2.19,.231),Vector3(.42,.23,.04),DARK,frame)
		for h: float in [base,high]:
			hill.piece(start+frame*Vector3(x,h,.283),Vector3(1.24,.108,.16),DARK,frame)
		hill.piece(start+frame*Vector3(x,high+.17,.44),Vector3(1.25,.072,.665),"504944",frame*Basis(Vector3.RIGHT,.21))
		hill.piece(start+frame*Vector3(x,high+.072,.743),Vector3(1.25,.084,.077),WOOD,frame)
	var tubes := {}
	hill.tube(tubes,start+frame*Vector3(1.23,1.94,.398),.042,2.87,"c2bcb1")
	hill.finish_tubes(tubes,10)

# N163 삼거리 서쪽. 안쪽 집으로 올라가며 두 번 높아지는 회색 블록담.
const WEST := [
	Vector3(216.46,16.28,-142.21),Vector3(216.96,15.92,-141.06),
	Vector3(217.43,15.48,-139.93),Vector3(217.92,15.03,-138.81),
	Vector3(218.41,14.61,-137.67),Vector3(218.88,14.23,-136.55),
	Vector3(219.04,13.96,-135.42),Vector3(218.28,13.92,-134.92),
	Vector3(217.18,14.15,-134.31)]

static func junction_wall(hill: Node3D) -> void:
	hill.wall_boundary(PackedVector3Array(WEST))
	for i in range(1,WEST.size()):
		var a: Vector3 = WEST[i-1]
		var b: Vector3 = WEST[i]
		var axis := (b-a).slide(Vector3.UP).normalized()
		var n := Vector3.UP.cross(axis)
		var frame := Basis(-axis,Vector3.UP,n)
		var length := (b-a).slide(Vector3.UP).length()
		var top := 17.60 if i<=2 else (16.98 if i<=4 else 16.39)
		var mid := (a+b)*.5
		mid.y = top
		hill.piece(mid-Vector3.UP*1.42,Vector3(length+.01,2.84,.166),"696867",frame)
		hill.piece(mid+Vector3.UP*.03,Vector3(length+.046,.075,.243),"817e74",frame)
		for row in ceili((top-minf(a.y,b.y)+.1)/.21):
			for col in 3:
				var p := mid+axis*((col-1)*length/3.)-Vector3.UP*(row+.5)*.21
				hill.piece(p,Vector3(length/3.-.009,.2,.194),"817e74" if (i*3+row+col)%5 else "938e80",frame)
		if i in [4,6,8]:
			hill.piece(Vector3(b.x,top-1.28,b.z),Vector3(.227,2.68,.227),"817e74",frame)
		if i==5:
			var door := mid+n*.124-Vector3.UP*1.21
			hill.piece(door,Vector3(.84,1.85,.072),"4c423b",frame)
			for j in 8:
				hill.piece(door+n*.051+axis*(j-3.5)*.10,Vector3(.089,1.78,.041),"65544a",frame)
			hill.piece(door+Vector3.UP*.97+n*.062,Vector3(1.07,.108,.36),"938e80",frame)
			hill.piece(door+axis*.28+n*.09,Vector3(.031,.206,.05),"aba397",frame)

# 담 모서리의 수거대와 노란 덮개. 도로 쪽만 낮게 늘어진다.
const POLE := Vector3(219.5,13.94,-135.55)
static func collection_rack(hill: Node3D) -> void:
	var along: Vector3 = (WEST[6]-WEST[5]).slide(Vector3.UP).normalized()
	var front := Vector3.UP.cross(along)
	var frame := Basis(-along,Vector3.UP,front)
	var start: Vector3 = WEST[5]+along*.035+front*.11-Vector3.UP*.11
	var pipes := {}
	hill.porch_pots.append(POLE)
	hill.tube(pipes,POLE+Vector3.UP*2.82,.087,5.86,"938e80")
	for h: float in [.64,1.42,2.14,2.53,4.61,5.68]:
		hill.tube(pipes,POLE+Vector3.UP*h,.097,.052,"575954")
	hill.finish_tubes(pipes,12)
	var edge := PackedVector3Array()
	for i in 3:
		var post := start+along*(i*.49)+front*.33
		edge.append(post)
		hill.piece(post+Vector3.UP*.31,Vector3(.036,.76,.036),"777970",frame)
	hill.wall_boundary(edge)
	var mid := start+along*.49
	hill.piece(mid+front*.22+Vector3.UP*.11,Vector3(1.01,.3,.43),"b2b4af",frame)
	for i in 10:
		var at := start+along*(i+.5)*.099
		var sag := .059*sin(i*.37)+.019*cos(i*2.)
		var fold := at+front*(.36+.018*sin(i*1.2))+Vector3.UP*(.78+sag)
		hill.span(at+Vector3.UP*(1.13+sag*.28),fold,.12,.02,"b8a74d")
		hill.span(fold,at+front*.39+Vector3.UP*(.17+.04*cos(i*.7)),.115,.022,"c3b359")
	for i in 2:
		var center := mid+along*(i-.5)*.46+front*.045+Vector3.UP*1.46
		hill.piece(center,Vector3(.38,.43,.038),"d4d5c8",frame)
		hill.piece(center+front*.024+Vector3.UP*.136,Vector3(.34,.068,.013),"537374",frame)

# N169 돌담 위 전정한 소나무. 굽은 줄기에서 갈라진 가지 끝마다 잎이 층을 이룬다.
static func pruned_pine(hill: Node3D) -> void:
	var tree := preload("res://world/nature/Lemon.gd").new()
	tree.rng.seed = 169
	var stem := [Vector3(0,-.36,0),Vector3(.06,.72,-.08),Vector3(-.18,1.39,-.03),
		Vector3(.16,2.07,.06),Vector3(.08,2.65,0),Vector3(.28,3.17,-.12)]
	for i in range(1,stem.size()):
		tree.branch(stem[i-1],stem[i],.181-.023*i)
	for i in 10:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var base: Vector3 = stem[1+(i>>1)]
		var reach := 1.27-.105*i
		var elbow := base+axis*reach*.48+Vector3.UP*(.34+.09*sin(i))
		var end := elbow+axis*reach*.52+Vector3.UP*.07
		tree.branch(base,elbow,.069-.004*i)
		tree.branch(elbow,end,.044)
		for j in 4:
			var tip := end+axis.rotated(Vector3.UP,j*1.66)*.266+Vector3.UP*.15
			tree.branch(end,tip,.021)
			for k in 112:
				var dir := Vector3.RIGHT.rotated(Vector3.UP,2.4*k)
				var r := sqrt(tree.rng.randf())
				var at := tip+dir*(.43*r)+Vector3.UP*(.28*(1.-r*r)+tree.rng.randf_range(-.067,.041))
				tree.leaf(at,dir,.122,.101,.052,Color("214432").lerp(Color("628347"),tree.rng.randf()))
	var pine := MeshInstance3D.new()
	pine.mesh = tree.mesh_from_faces()
	pine.position = Vector3(224.62,15.31,-134.07)
	pine.scale = Vector3(1.04,.90,1.04)
	hill.add_child(pine)

# N143. 반사경 뒤는 윗길이 높고 굽이를 지나며 낮아진다.
# 기존 아랫길 석축의 줄눈 기준은 유지하고 접점까지 따로 쌓는다.
static func bend(hill: Node3D,rock: Texture2D) -> void:
	var base := PackedVector3Array([Vector3(215.13,17.6,-156.34),Vector3(215.07,17.59,-155.04),
		Vector3(215.11,17.53,-153.82),Vector3(215.49,17.5,-152.58),Vector3(216.03,17.46,-151.4)])
	var crest := PackedVector3Array()
	var distance := PackedFloat32Array([0.])
	for i in base.size():
		var h: float = [22.68,22.63,22.21,21.59,20.89][i]
		var top := base[i]+Vector3(.151,1.,-.054)*(h-base[i].y)
		crest.append(top)
		if not i:continue
		var a := crest[i-1]
		var line := top-a
		var span := line.slide(Vector3.UP).length()
		distance.append(distance[-1]+span)
		var frame := Basis(line/span,Vector3(.151,1.,-.054),Vector3.LEFT)
		var center := (top+a)*.5
		var depth := h-base[i].y+1.
		hill.piece(center-frame.y*depth*.5+Vector3.RIGHT*.32,Vector3(span+.044,depth,.73),"47443e",frame)
		var cap := Basis(line/span,Vector3.UP,Vector3.LEFT)
		hill.piece(center+Vector3.RIGHT*.73,Vector3(span+.04,.175,1.74),"817e74",cap)
		for row in 3:
			for j in 3:
				var block := a.lerp(top,(j+.5)/3.)+Vector3(.04,.18+.19*row,0)
				hill.piece(block,Vector3(span/3.-.009,.18,.218),"817e74" if (row+j)%3 else "938e80",cap)
		hill.piece(center+Vector3(.04,.68,0),Vector3(span+.012,.061,.246),"69675f",cap)
	hill.wall_boundary(base)
	hill.wall_boundary(crest)
	facing(hill,rock,crest,distance,24,1,Color(1.78,1.83,1.95))
	corner_posts(hill)

static func facing(hill: Node3D,rock: Texture2D,crest: PackedVector3Array,distance: PackedFloat32Array,
		rows: int,margin: int,tint: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(ceili(distance[-1]/.245)+margin):
		for y in range(rows):
			if (x+y)%2==0:stone(st,crest,distance,x,y)
	st.generate_normals()
	var wall := MeshInstance3D.new()
	wall.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = rock
	mat.albedo_color = tint
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .94
	wall.material_override = mat
	hill.add_child(wall)

static func corner_posts(hill: Node3D) -> void:
	# 기존 반사경의 축과 같은 자리에 콘크리트 전주와 줄무늬 보호대를 씌운다.
	var pole := Vector3(214.64,17.77,-155.74)
	var pipes := {}
	hill.porch_pots.append(pole)
	hill.tube(pipes,pole+Vector3.UP*3.81,.135,7.92,"837e74")
	for y: float in [.38,.79,2.39,2.66,4.47,6.94]:
		hill.tube(pipes,pole+Vector3.UP*y,.151,.043,"524e48")
	hill.tube(pipes,pole+Vector3.UP*.58,.158,.38,"34332e")
	for i in 10:
		var turn := Basis(Vector3.UP,i*TAU/10.)
		hill.piece(pole+turn*Vector3(0,.58,.158),Vector3(.042,.36,.009),"d7ac50",turn)
	hill.finish_tubes(pipes,16)
	# 측구 바깥 모서리만 채우는 붉은 기초. 학교 쪽에서 내리막으로 낮아진다.
	var ramp := Basis(Vector3(1.,-.064,0),Vector3.UP,Vector3(0,-.038,1.))
	hill.piece(Vector3(214.29,17.582,-155.99),Vector3(1.71,.285,1.32),"875849",ramp)
	# 두 담이 꺾이는 안쪽에 기초석을 물려 비탈 흙이 돌 틈으로 나오지 않게 한다.
	for i in 3:
		var seat := Vector3(213.52+i*.45,17.986-i*.032,-156.016)
		hill.piece(seat,Vector3(.448,.459,.448),"817e74",Basis(Vector3.UP,-.048))
	var toe := Basis(Vector3(.137,-.126,1.),Vector3.UP,Vector3.LEFT)
	hill.piece(Vector3(214.982,17.712,-155.15),Vector3(1.56,.74,.342),"817e74",toe)
	hill.wall_boundary(PackedVector3Array([Vector3(213.3,17.88,-155.81),Vector3(214.69,17.8,-155.81),
		Vector3(214.91,17.65,-154.37)]))
