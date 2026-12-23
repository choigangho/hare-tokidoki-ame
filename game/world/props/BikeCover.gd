extends RefCounted
## 세워 둔 오토바이에 씌운 덮개. 여러 구역이 함께 쓴다. 앞바퀴가 -x 쪽이다.
## 은빛 천이 손잡이와 안장에서 늘어져 주름지고, 자락 밑으로 바퀴가 조금 보인다.
const LONG := .95
const TOP := [Vector2(-.95,.84),Vector2(-.74,1.02),Vector2(-.50,1.22),Vector2(-.30,1.07),Vector2(-.08,.84),Vector2(.14,.80),Vector2(.46,.88),Vector2(.74,.88),Vector2(.95,.72)]
const WIDE := [Vector2(-.95,.24),Vector2(-.55,.32),Vector2(-.25,.28),Vector2(.2,.24),Vector2(.95,.21)]

static func along(row: Array,x: float) -> float:
	for i in row.size()-1:
		var a: Vector2 = row[i]
		var c: Vector2 = row[i+1]
		if x<=c.x:
			return lerpf(a.y,c.y,smoothstep(a.x,c.x,x))
	return row[-1].y

static func drape(parent: Node3D,place: Transform3D,tint := "85888b") -> void:
	const RINGS := 72
	const N := 52
	var crease := FastNoiseLite.new()
	crease.seed = 17
	crease.frequency = 1.
	crease.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	crease.fractal_octaves = 2
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in RINGS+1:
		var u := lerpf(-PI*.5,PI*.5,float(i)/RINGS)
		var x := LONG*sin(u)
		# 양 끝은 둥글게 여민다.
		var close := pow(maxf(cos(u),0.),.32)
		var top := along(TOP,x)
		var half := along(WIDE,x)
		for k in N+1:
			var t := PI*k/N
			var side := -signf(cos(t))*pow(absf(cos(t)),.62)
			# 끝의 sin(PI)가 아주 작은 음수가 될 수 있어 0에서 막는다.
			var up := pow(maxf(sin(t),0.),.55)*close
			var hem := .13+.02*sin(x*9.+side*2.)
			var y := lerpf(hem,top,up)
			var low := 1.-up
			var out := Vector3(sin(u)*.8,0.,side)
			# 자락으로 갈수록 깊어지는 세로 주름과 잔구김
			var fold := (.010+.012*low)*sin(x*31.*cos(u)+side*5.+sin(y*6.)*1.3+u*7.)
			fold += .075*lerpf(.30,1.,smoothstep(.05,.6,low))*(crease.get_noise_3d(x*3.6+y*1.1,y*1.5-x*.6,side*1.9)-.2)
			# 자락은 고무줄로 바퀴 쪽에 오므라든다.
			var flare := 1.+.05*sin(low*PI)-.13*pow(low,5.)
			var p := Vector3(x*flare,y,half*side*maxf(close,.05)*flare)+out*fold
			p.y += .022*crease.get_noise_3d(x*3.,7.,side*1.6)*up
			# 손잡이 거울 둘이 천을 밀어 올린 자리
			p.y += .08*exp(-pow((x+.46)/.10,2.)-pow((absf(p.z)-.24)/.09,2.))
			# 그늘에서도 주름이 읽히게 골을 조금 어둡게 한다.
			var dim := clampf(.80+fold*9.,.42,1.)*lerpf(.80,1.,up)
			tool.set_color(Color(dim,dim,dim))
			tool.add_vertex(p)
	for i in RINGS:
		for k in N:
			var p := i*(N+1)+k
			for v: int in [p,p+N+1,p+1,p+1,p+N+1,p+N+2]:
				tool.add_index(v)
	tool.generate_normals()
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(tint)
	cloth.vertex_color_use_as_albedo = true
	cloth.metallic = .30
	cloth.roughness = .38
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	show_part(parent,"BikeCover",tool.commit(),cloth,place)
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color("1d1d1e")
	rubber.roughness = .9
	var tyre := CylinderMesh.new()
	tyre.top_radius = .235
	tyre.bottom_radius = .235
	tyre.height = .10
	tyre.radial_segments = 28
	for x: float in [-.62,.60]:
		show_part(parent,"BikeTyre",tyre,rubber,place*Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(x,.235,0.)))

static func show_part(parent: Node3D,title: String,mesh: Mesh,mat: Material,place: Transform3D) -> void:
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = mesh
	node.material_override = mat
	node.transform = place
	parent.add_child(node)
