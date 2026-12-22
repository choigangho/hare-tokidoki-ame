extends RefCounted
## N142에서 내려다보는 기와집. B2340의 산쪽 모서리에 붙는 방의 깊이는 추정.
const HALF := 2.62
const BACK := -4.85
const FRONT := .37
const HIP := -.81
const RIDGE := 1.94

static func wave(x: float) -> float:
	return .052*pow(.5+.5*cos(x*TAU/.28),2.)

# 넓은 기와골을 여러 줄로 겹쳐 처마 끝과 비스듬한 귀마루에서도 골이 이어지게 한다.
static func course(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,rows: int) -> void:
	var axis := a.direction_to(b)
	var count := ceili(a.distance_to(b)/.28)*6
	for row in rows:
		var t := float(row)/rows
		var u := float(row+1)/rows
		var left := a.lerp(c,t)
		var right := b.lerp(d,t)
		var top_left := a.lerp(c,u)
		var top_right := b.lerp(d,u)
		var last := PackedVector3Array()
		for i in count+1:
			var f := float(i)/count
			var bottom := left.lerp(right,f)
			var top := top_left.lerp(top_right,f)
			var low := bottom+Vector3.UP*wave((bottom-a).dot(axis))
			var high := top+Vector3.UP*wave((top-a).dot(axis))
			var line := PackedVector3Array([low-Vector3.UP*.026,low+Vector3.UP*.026,high])
			if i>0:
				var tint := Color("76818c").lerp(Color("4d5865"),.38+.25*sin(row*13.+floori(i/6.)*7.))
				for k in 2:
					for idx: int in [k,k+3,k+4,k,k+4,k+1]:
						st.set_color(tint if k else Color("303942"))
						st.add_vertex(last[idx] if idx<3 else line[idx-3])
			last = line

static func build(hill: Node3D) -> void:
	var axis := Vector3(.27,0,.963).normalized()
	var f := Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),Vector3(152.19,37.54,-154.81))
	var put := func(x:float,y:float,z:float,w:float,h:float,d:float,tint:String):
		hill.piece(f*Vector3(x,y,z),Vector3(w,h,d),tint,f.basis)
	put.call(0.,-3.33,-2.32,4.41,6.55,4.65,"aea99c")
	put.call(0.,-.12,-2.24,5.25,.18,5.24,"443e38")
	for x: float in [-2.2,-.86,.38,2.2]:
		put.call(x,-2.31,.042,.105,4.54,.121,"3c322d")
	for y: float in [-.35,-1.35,-2.84,-4.29]:
		put.call(0.,y,.062,4.51,.082,.072,"40362e")
	put.call(-.89,-1.49,.073,2.55,2.48,.042,"464850")
	for i in 16:
		var x := -2.12+i*.156
		var h := 2.62+.113*cos(i*2.1)
		put.call(x,-1.12-h*.5,.122,.154,h,.076,["713f33","673b33","83483b","5b3932"][i%4])
	for x: float in [-1.95,-.62,.79,2.07]:
		put.call(x,-.263,.192,.107,.27,.363,"564838")
	for z: float in [-.05,-1.5,-3.,-4.5]:
		put.call(2.214,-2.34,z,.084,4.5,.104,"473932")
	for y: float in [-.38,-1.34,-2.78,-4.25]:
		put.call(2.229,y,-2.33,.072,.069,4.62,"403634")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .61
	st.set_material(mat)
	st.set_smooth_group(-1)
	var top := Vector3(0,RIDGE,HIP)
	var rise := (FRONT-HIP)*RIDGE/HALF
	var shoulder := HALF-FRONT+HIP
	course(st,Vector3(-HALF,0,FRONT),Vector3(HALF,0,FRONT),
		Vector3(-shoulder,rise,HIP),Vector3(shoulder,rise,HIP),5)
	for sign_x: float in [-1.,1.]:
		var corner := Vector3(sign_x*HALF,0,FRONT)
		var joint := Vector3(sign_x*shoulder,rise,HIP)
		course(st,corner,Vector3(sign_x*HALF,0,BACK),joint,Vector3(sign_x*shoulder,rise,BACK),5)
		course(st,joint,Vector3(sign_x*shoulder,rise,BACK),top,Vector3(0,RIDGE,BACK),6)
		for q: Vector3 in [joint,top,Vector3(0,rise,HIP),Vector3(0,RIDGE,BACK),Vector3(0,0,BACK),Vector3(sign_x*HALF,0,BACK)]:
			st.set_color(Color("423a33"))
			st.add_vertex(q)
		hill.span(f*corner,f*joint,.126,.14,"586069")
		hill.span(f*joint,f*top,.142,.15,"454c55")
		hill.span(f*(joint-Vector3.UP*.097),f*(top-Vector3.UP*.097),.11,.152,"372f28")
		put.call(sign_x*HALF,-.037,(FRONT+BACK)*.5,.077,.083,FRONT-BACK,"34423e")
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.transform = f
	hill.add_child(node)
	put.call(0.,RIDGE+.054,(HIP+BACK)*.5,.21,.18,HIP-BACK+.21,"424c58")
	put.call(0.,-.054,FRONT+.028,5.34,.085,.096,"364742")
	put.call(-2.11,-1.42,.231,.067,2.79,.067,"46645a")
