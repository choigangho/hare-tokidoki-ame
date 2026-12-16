extends "res://world/buildings/Structure.gd"
## LN059 맞은편 B2486.3의 실제 난간 윗면에 이불을 걸친다.
const METAL := "737872"

func build() -> void:
	position = Vector3(272.11,20.4,-161.52)
	var right := Vector3(7.70,0,-2.26).normalized()
	basis = Basis(right,Vector3.UP,right.cross(Vector3.UP))
	piece(Vector3(0,-.048,-.912),Vector3(3.65,.101,.038),METAL)
	piece(Vector3(0,1.034,-.909),Vector3(3.62,.05,.029),METAL)
	for side: float in [-1.,1.]:
		piece(Vector3(side*1.803,1.034,-.449),Vector3(.048,.05,.926),METAL)
		piece(Vector3(side*1.801,-.049,-.449),Vector3(.047,.1,.92),METAL)
		for u: float in [.89,1.77]:
			piece(Vector3(side*u,.5,-.913),Vector3(.034,1.034,.038),METAL)
			piece(Vector3(side*u,-.19,-.435),Vector3(.073,.084,.895),METAL)
	drape(-.49,1.42,1.105,.104,Color("adc8c3"),Color("366270"))
	drape(.774,.7,.862,.065,Color("efe0bb"),Color("b96749"))
	finish_parts()
	for child in get_children():
		child.visibility_range_end = 38.

func drape(x: float,width: float,drop: float,r: float,cloth: Color,thread: Color) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 안쪽 자락에서 손잡이 위 반원을 거쳐 바깥 자락까지 한 장으로 잇는다.
	const U := 32
	const V := 42
	for j in range(V+1):
		var bend := clampf((j-10)/10.,0.,1.)*PI
		var hang := maxf(0.,(j-20)/22.)
		var back := maxf(0.,(10-j)/10.)
		var y := 1.046+r*sin(bend)-drop*hang-.63*back
		var z := -.865+r*cos(bend)
		for i in range(U+1):
			var u := float(i)/U
			var wave := sin(16.*u+x)+.35*sin(37.*u+.47*hang)
			var at := Vector3(x+(u-.5)*width,y,z)
			at.z -= hang*(.045+.028*wave)+.012*sin(hang*PI)
			at.y += hang*(.042*(u-.5)+.015*wave)
			var dye := cloth
			if i in [0,U] or j in [V-6,V-5,V-2,V]:
				dye = thread
			mesh.set_color(dye.srgb_to_linear())
			mesh.set_uv(Vector2(.036*hang*hang,0.))
			mesh.add_vertex(at)
			if i==0 or j==0:
				continue
			var k := j*(U+1)+i
			for idx: int in [k-U-2,k-1,k,k-U-2,k,k-U-1]:
				mesh.add_index(idx)
	mesh.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Petals.gdshader")
	mesh.set_material(mat)
	var panel := MeshInstance3D.new()
	panel.mesh = mesh.commit()
	add_child(panel)
	for sign_x: float in [-1.,1.]:
		var a := x+sign_x*width*.32
		# 플라스틱 집게가 양쪽 자락을 누른다.
		for j in range(10):
			var angle := j*PI/10.
			var p := Vector3(a,1.045,-.865)+Vector3(0,sin(angle),cos(angle))*(r+.015)
			var q := Vector3(a,1.045,-.865)+Vector3(0,sin(angle+PI/10.),cos(angle+PI/10.))*(r+.015)
			span(p,q,.039,.017,"eee2c6")
		for s: float in [-1.,1.]:
			piece(Vector3(a,.992,-.865+s*(r+.014)),Vector3(.04,.121,.019),"eee2c6")

# LN136 B2347. 두 층의 큰 창은 3.02 m 간격, 아래층 가운데만 작은 젖빛 창이다.
func hillside(house: Dictionary) -> void:
	var a: Array = house.poly[7]
	var b: Array = house.poly[8]
	position = Vector3(a[0],float(house.z)+.45,-float(a[1]))
	var right := Vector3(float(b[0])-a[0],0.,float(a[1])-b[1]).normalized()
	basis = Basis(right,Vector3.UP,right.cross(Vector3.UP))
	# 창을 통해 빨래를 널 수 있는 얕은 바깥 난간. 이불은 손잡이 윗면에 걸친다.
	const DARK := "454944"
	const CEDAR := "74503c"
	const TRIM := "ad9471"
	for x: float in [.55,2.47]:
		piece(Vector3(x,.805,-.444),Vector3(.044,.049,.89),DARK)
		piece(Vector3(x,1.026,-.44),Vector3(.042,.043,.87),DARK)
		span(Vector3(x,.398,-.02),Vector3(x,.781,-.812),.043,.041,METAL)
		piece(Vector3(x,.914,-.865),Vector3(.044,.247,.047),DARK)
	for h: float in [.806,1.024]:
		piece(Vector3(1.51,h,-.865),Vector3(1.962,.044,.042),DARK)
	for j in range(7):
		piece(Vector3(1.51,.81,-.17-j*.091),Vector3(1.88,.025,.029),METAL)
	drape(1.22,1.09,.863,.068,Color("d7decd"),Color("456782"))
	drape(2.127,.486,.59,.039,Color("86a7af"),Color("faf0d7"))
	# 작은 창의 세로살. 유리와 살 사이에는 창턱보다 넓은 간격을 둔다.
	for h: float in [1.39,2.125]:
		piece(Vector3(4.53,h,-.155),Vector3(1.045,.04,.041),CEDAR)
		for x: float in [4.08,4.98]:
			piece(Vector3(x,h,-.078),Vector3(.044,.037,.154),DARK)
	for j in range(9):
		piece(Vector3(4.09+.11*j,1.76,-.17),Vector3(.026,.75,.022),CEDAR)
	for x: float in [1.51,4.53,7.55]:
		var h := 2.36 if x==1.51 else 5.29
		piece(Vector3(x,h,-.229),Vector3(2.04,.052,.503),DARK,Basis(Vector3.RIGHT,-.14))
		piece(Vector3(x,h-.062,-.474),Vector3(2.054,.068,.032),CEDAR)
		for side: float in [-1.,1.]:
			var px := x+side*.878
			span(Vector3(px,h-.286,0),Vector3(px,h-.062,-.429),.049,.042,CEDAR)
	# 바다 쪽 끝의 반쯤 내린 갈대발.
	for j in range(3):
		var x := 7.55+(j-1)*.625
		var drop: float = [.84,.73,.81][j]
		for i in range(45):
			piece(Vector3(x,5.14-drop*i/44.,-.275),Vector3(.61,.015,.012),TRIM)
		for side: float in [-1.,1.]:
			piece(Vector3(x+side*.245,5.19-drop*.5,-.28),Vector3(.009,drop+.13,.012),CEDAR)
		piece(Vector3(x,5.14-drop,-.276),Vector3(.619,.029,.023),CEDAR)
	# 처마의 물받이에서 빗물관을 꺾어 내려 창과 차양을 피한다.
	var pipes := {}
	var x_end := right.dot(Vector3(b[0],position.y,-float(b[1]))-position)-.236
	tube(pipes,Vector3(x_end,5.91,-.68),.086,.212,DARK)
	var out := Vector3(x_end,5.819,-.68)
	var elbow := Vector3(x_end,5.513,-.101)
	var tilt := atan2(out.z-elbow.z,out.y-elbow.y)
	tube(pipes,(out+elbow)*.5,.049,out.distance_to(elbow)+.04,METAL,0.,tilt)
	tube(pipes,Vector3(x_end,2.533,-.101),.049,6.056,METAL)
	for h: float in [-.23,1.18,2.61,4.06,5.47]:
		tube(pipes,Vector3(x_end,h,-.101),.056,.063,DARK)
		piece(Vector3(x_end,h,-.051),Vector3(.067,.044,.114),DARK)
	finish_tubes(pipes)
	finish_parts()
	for child: GeometryInstance3D in get_children():
		child.visibility_range_end = 61.
		child.visibility_range_end_margin = 5.
