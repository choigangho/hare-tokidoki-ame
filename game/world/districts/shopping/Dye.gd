class_name HareDye extends "res://world/buildings/Shop.gd"
## 비탈 윗길에 닿은 염색집 뒷면. 건물 모서리에서 오르막을 따라 잰 거리, 길 높이, 벽과의 간격.
const EDGE := [[0.,26.53,.40],[1.79,26.70,.63],[3.10,26.77,.79],[4.37,26.86,.96],
	[5.25,26.94,1.07],[6.13,27.03,1.18],[6.80,27.11,1.26],[7.36,27.24,1.24],
	[8.25,27.40,1.15],[9.80,27.68,.99],[11.24,27.92,.83],[12.37,28.11,.71]]
const TIMBER := "664938"
const BLACK := "372f2a"
const SILL := "927660"
const ZINC := "586964"
const PANE := "879890"
const BLUE := "254665"

func part_material(tint: String) -> Material:
	if tint==PANE:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/BathGlass.gdshader")
		return mat
	return super.part_material(tint)

func build(house: Dictionary) -> void:
	var origin: Array = house.poly[5]
	var end: Array = house.poly[4]
	position = Vector3(origin[0],0,-origin[1])
	var along := (Vector3(end[0],0,-end[1])-position).normalized()
	basis = Basis(along,Vector3.UP,along.cross(Vector3.UP))
	apron()
	for x: float in [.22,11.92]:
		var bottom := 26.50 if x<1. else 28.
		piece(Vector3(x,(bottom+29.56)*.5,.094),Vector3(.078,29.56-bottom,.078),ZINC)
		span(Vector3(x,29.56,.094),Vector3(x,29.9,.31),.082,.082,ZINC)
		for y: float in [bottom+.24,29.41]:
			piece(Vector3(x,y,.075),Vector3(.103,.042,.145),BLACK)
	for x: float in [1.86,4.77,7.77,10.45]:
		window(x)
	for i in range(39):
		var x := .43+i*.193
		var top := 27.53 if x<4 else 27.78
		piece(Vector3(x,(top+26.36)*.5,.021),Vector3(.189,top-26.36,.051),TIMBER if i%4 else BLACK)
		piece(Vector3(x-.093,(top+26.36)*.5,.057),Vector3(.022,top-26.36,.03),SILL)
	piece(Vector3(2.16,27.53,.05),Vector3(3.68,.061,.137),BLACK)
	piece(Vector3(5.94,27.78,.05),Vector3(3.89,.061,.137),BLACK)
	# 物干し(건조대) 받침쇠와 대나무 장대
	for x: float in [3.22,6.93]:
		span(Vector3(x,29.49,.05),Vector3(x,29.49,.63),.039,.044,ZINC)
		span(Vector3(x,29.04,.047),Vector3(x,29.48,.49),.029,.03,ZINC)
		piece(Vector3(x,29.31,.064),Vector3(.074,.56,.065),ZINC)
	piece(Vector3(5.06,29.542,.526),Vector3(4.26,.048,.05),"b89b69")
	piece(Vector3(2.89,28.49,.237),Vector3(.325,1.28,.055),BLUE)
	load_type()
	letter("波\n音\n染\n房",Vector3(2.89,28.49,.27),.21,PAPER)
	for y: float in [28.,28.98]:
		piece(Vector3(2.89,y,.10),Vector3(.12,.058,.27),BLACK)
	for i in range(5):
		for shift: float in [-.19,.19]:
			piece(Vector3(3.67+.706*i+shift,29.55,.55),Vector3(.033,.122,.092),SILL)
	finish_parts()
	fabric()

func window(x: float) -> void:
	var y := 28.63 if x<6 else 29.02
	var h := 1.39 if x<6 else .94
	var w := 2.25 if x<9 else 1.78
	piece(Vector3(x,y,.027),Vector3(w+.13,h+.14,.092),BLACK)
	for sign_x: float in [-1,1]:
		var d := .084 if sign_x<0 else .117
		var cx := x+sign_x*w*.25
		piece(Vector3(cx,y,d),Vector3(w*.5,h,.035),PANE)
		for j in range(5):
			piece(Vector3(cx+(j-2)*w/8,y,d+.032),Vector3(.024 if j%4 else .054,h,.044),TIMBER)
		for dy: float in [-.50,-.29,.50]:
			piece(Vector3(cx,y+h*dy,d+.034),Vector3(w*.5,.041,.049),TIMBER)
	piece(Vector3(x,y-h*.5-.061,.103),Vector3(w+.23,.073,.25),SILL)
	piece(Vector3(x,y+h*.5+.097,.144),Vector3(w+.27,.054,.34),ZINC,Basis(Vector3.RIGHT,.13))

func quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	for pt: Vector3 in [a,b,c,a,c,d]:
		st.add_vertex(pt)

func apron() -> void:
	# 길의 실제 꺾임마다 배수로 바깥 모서리를 공유한다.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var down := Vector3.DOWN*1.1
	for i in range(1,EDGE.size()):
		var a: Array = EDGE[i-1]
		var b: Array = EDGE[i]
		var p := Vector3(a[0],a[1],a[2])
		var q := Vector3(b[0],b[1],b[2])
		var l := p+Vector3(0,.055,.043)
		var r := q+Vector3(0,.055,.043)
		var u := Vector3(l.x,l.y,-.04)
		var v := Vector3(r.x,r.y,-.04)
		quad(st,u,v,r,l)
		quad(st,l,r,r+down,l+down)
		if i==1:
			quad(st,u,l,l+down,u+down)
		if i==EDGE.size()-1:
			quad(st,r,v,v+down,r+down)
		span(p+Vector3(0,.061,-.095),q+Vector3(0,.061,-.095),.118,.017,BLACK)
		span(p+Vector3(0,.079,-.178),q+Vector3(0,.079,-.178),.062,.055,"aea390")
		for j in range(ceili((q.x-p.x)/.063)):
			var c := p.lerp(q,(j+.5)/ceili((q.x-p.x)/.063))
			piece(c+Vector3(0,.074,-.095),Vector3(.021,.015,.134),ZINC)

	st.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = part_material("908879")
	add_child(node)
	var flowers := preload("res://world/buildings/Border.gd").new().build(true)
	for data: Vector3 in [Vector3(2.12,26.80,.66),Vector3(2.49,26.83,.86),
			Vector3(7.52,27.32,.88),Vector3(8.04,27.43,1.17),Vector3(8.63,27.54,.74)]:
		var pot := MeshInstance3D.new()
		pot.mesh = flowers
		pot.position = Vector3(data.x,data.y,.34)
		pot.scale = Vector3.ONE*data.z
		pot.rotation.y = data.x*5.
		add_child(pot)

func fabric() -> void:
	var mesh := PlaneMesh.new()
	mesh.orientation = PlaneMesh.FACE_Z
	mesh.size = Vector2(.592,1.86)
	mesh.subdivide_width = 17
	mesh.subdivide_depth = 30
	var cotton := ShaderMaterial.new()
	cotton.shader = preload("res://shaders/Indigo.gdshader")
	mesh.material = cotton
	for i in range(5):
		var cloth := MeshInstance3D.new()
		cloth.mesh = mesh
		cloth.position = Vector3(3.67+.706*i,28.61,.57)
		cloth.set_instance_shader_parameter("panel",float(i))
		cloth.extra_cull_margin = .32
		cloth.visibility_range_end = 80.
		add_child(cloth)
