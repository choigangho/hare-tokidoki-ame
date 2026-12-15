extends "res://Structure12.gd"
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
	mat.shader = preload("res://Petals12.gdshader")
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
