extends RefCounted
## N159. 학교 아래 골목과 위쪽 계단 사이의 석축. 길 가장자리와 담 윗선은 따로 잰다.
# 동쪽 발치 x, 바닥 높이, z, 갓돌 높이
const LINE := [
	Vector4(216.7,17.51,-152.4,20.72),Vector4(216.03,17.46,-151.4,20.89),
	Vector4(216.30,17.39,-150.2,20.87),Vector4(216.69,17.31,-149,20.76),
	Vector4(217.12,17.22,-147.8,20.52),Vector4(217.55,17.12,-146.6,20.31),
	Vector4(217.99,16.96,-145.4,20.03),Vector4(218.46,16.71,-144.2,19.74),
	Vector4(218.87,16.38,-143,19.46),Vector4(219.39,15.96,-141.8,19.17),
	Vector4(219.97,15.46,-140.6,18.77),Vector4(220.47,14.96,-139.4,18.25),
	Vector4(221.01,14.46,-138.2,17.69),Vector4(221.44,14.07,-137.2,17.19),
	Vector4(222.47,13.81,-136.68,16.82),Vector4(223.62,13.57,-136.48,16.43)]

static func build(hill: Node3D,rock: Texture2D) -> void:
	var path := PackedVector3Array()
	var crest := PackedVector3Array()
	var distance := PackedFloat32Array([0.])
	for v: Vector4 in LINE:
		var base := Vector3(v.x,v.y,v.z)
		var top := Vector3(v.x+.53,v.w,v.z-.19)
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
		var tilt := Vector3(.151,1.,-.054)
		var core := Basis(rise/length,tilt,-inward)
		hill.piece(mid-tilt*2.09+inward*.073,Vector3(length+.037,4.12,.24),"47443e",core)
		hill.piece(mid+inward*.51-Vector3.UP*1.96,Vector3(length+.12,3.87,1.09),"ridge_stone",frame)
		hill.piece(mid+inward*.17,Vector3(length+.039,.17,.57),"817e74",frame)
		hill.piece(mid+inward*.08+Vector3.UP*.23,Vector3(length+.02,.39,.18),"938e80",frame)
	hill.wall_boundary(path)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(ceili(distance[-1]/.245)):
		for y in range(17):
			if (x+y)%2==0:stone(st,crest,distance,x,y)
	st.generate_normals()
	var wall := MeshInstance3D.new()
	wall.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = rock
	mat.albedo_color = Color(3.15,3.06,3.0)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .94
	wall.material_override = mat
	hill.add_child(wall)
	lattice(hill)

static func point(crest: PackedVector3Array,d: PackedFloat32Array,x: int,y: int) -> Vector3:
	var seed := x*157+y*67
	var s := clampf(x*.245+.068*sin(seed),0.,d[-1])
	var i := clampi(d.bsearch(s),1,d.size()-1)
	var a := crest[i-1]
	var b := crest[i]
	var p := a.lerp(b,(s-d[i-1])/(d[i]-d[i-1]))
	var drop := y*.241+(.061*cos(seed) if y else .04)
	return p-Vector3(.073+.151*drop,drop,-.054*drop)

static func stone(st: SurfaceTool,c: PackedVector3Array,d: PackedFloat32Array,x: int,y: int) -> void:
	var rim := [point(c,d,x-1,y),point(c,d,x,y-1),point(c,d,x+1,y),point(c,d,x,y+1)]
	if y==0:rim.remove_at(1)
	var seed := x*83+y*19
	var center := point(c,d,x,y)
	center.x -= .047+.018*sin(seed)
	var tint := Color("b8b9b9")*(.86+.15*cos(seed))
	for j in rim.size():
		var a: Vector3 = rim[j]
		var b: Vector3 = rim[(j+1)%rim.size()]
		var cut := a.lerp(b,.46+.2*sin(seed+j))
		cut.x -= .029+.016*cos(seed-j)
		for pair in [[a,cut],[cut,b]]:
			for v: Vector3 in [center,pair[0],pair[1]]:
				var pos := v.lerp(center,.032)
				st.set_color(tint)
				st.set_uv(Vector2(pos.z,pos.y)*.74)
				st.add_vertex(pos)

# 맞은편 집 하부. 동쪽 기초의 두 모서리를 따라 문턱을 높인다.
static func lattice(hill: Node3D) -> void:
	var along := Vector3(-3.80,0,-9.78).normalized()
	var frame := Basis(along,Vector3.UP,along.cross(Vector3.UP))
	var start := Vector3(215.74,16.19,-142.03)+frame.z*.49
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
	for i in 9:
		hill.piece(start+frame*Vector3(i*1.24,2.11,.236),Vector3(.108,4.34,.125),WOOD,frame)
	for i in 8:
		var base := [.38,.71,1.,1.18,1.29,1.34,1.39,1.42][i] as float
		var x := i*1.24+.62
		var slats := i in [1,2,3]
		var high := 3.08 if i<4 else 3.44
		var mid := (base+high)*.5
		hill.piece(start+frame*Vector3(x,base*.5-.15,.215),Vector3(1.23,base+.3,.132),"817e74",frame)
		if i>0:
			hill.piece(start+frame*Vector3(x,mid,.227),Vector3(1.14,high-base,.062),"182123" if slats else "986c4d",frame)
			for j in 9:
				hill.piece(start+frame*Vector3(x+(j-4)*.125,mid,.304),Vector3(.059 if slats else .018,high-base,.092),"a48264" if slats else DARK,frame)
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
