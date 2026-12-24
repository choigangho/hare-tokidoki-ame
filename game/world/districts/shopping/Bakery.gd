extends "res://world/buildings/Shop.gd"
## 상점가 어귀의 빵집. 옆 골목 쪽 창을 달고 길 쪽 앞면을 부른다.
const OAK := "855135"
const TRIM := "53382a"
const CREAM := "eddbb4"
const LAMP := "ffda8b"
var buns: Array[Transform3D] = []

func build(house: Dictionary,walker: HareWalk,village: Node3D) -> void:
	var a: Array = house.poly[3]
	var b: Array = house.poly[2]
	position = Vector3(a[0],house.z+.2,-float(a[1]))
	var axis := (Vector3(b[0],position.y,-float(b[1]))-position).normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	load_type()
	# 길 쪽 앞면은 BreadFront.gd가 사진(N295 H135)의 나무 살과 비스듬한 벽으로 짓는다.
	for x: float in [0.,5.81]:
		var p := to_global(Vector3(x,0,.51))
		walker.shop_edges.append(Vector2(p.x,p.z))
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(.38,.55,.61,.13)
	glass.roughness = .18
	# 진열 창의 빵
	for row in 3:
		for i in 5-row%2:
			bun(3.98+i*.11+.05*(row%2),1.335+row*.20,.425,.047,.034,.022)
	var front := preload("res://world/districts/east/BreadFront.gd").new()
	front.name = "Front"
	add_child(front)
	front.stand(village,Transform3D(Basis.IDENTITY,Vector3(0,-.15,0)))
	cooling_window(house,walker,glass)
	finish_parts()
	draw_buns()
	for child in get_children():
		if child is MultiMeshInstance3D:
			child.visibility_range_end = 79.

# 골목 쪽 첫 창. 벽이 정면과 직각이 아니므로 실제 모서리에서 옆면 좌표계를 잡는다.
func cooling_window(house: Dictionary,walker: HareWalk,glass: Material) -> void:
	var back: Array = house.poly[1]
	var front: Array = house.poly[2]
	var corner := to_local(Vector3(front[0],position.y,-float(front[1])))
	var side := to_local(Vector3(back[0],position.y,-float(back[1])))-corner
	var along := side.normalized()
	var wall := Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),corner)
	var frame := preload("res://world/buildings/Structure.gd").new()
	frame.transform = wall
	add_child(frame)
	frame.piece(Vector3(1.675,1.65,.075),Vector3(1.69,1.16,.037),TRIM)
	for i in range(11):
		frame.piece(Vector3(.925+i*.15,1.65,.1),Vector3(.146,1.09,.024),"98633e")
	for x: float in [.818,2.532]:
		frame.piece(Vector3(x,1.65,.168),Vector3(.075,1.22,.35),TRIM)
		var edge := frame.to_global(Vector3(x,0,.345))
		walker.shop_edges.append(Vector2(edge.x,edge.z))
	for y: float in [1.065,2.235]:
		frame.piece(Vector3(1.675,y,.189),Vector3(1.83,.092,.39),TRIM)
		frame.piece(Vector3(1.675,y,.383),Vector3(1.84,.034,.018),OAK)
	for x: float in [.877,1.675,2.473]:
		frame.piece(Vector3(x,1.65,.336),Vector3(.036,1.09,.042),OAK)
	frame.piece(Vector3(1.675,1.947,.336),Vector3(1.63,.04,.042),OAK)
	for i in range(9):
		frame.piece(Vector3(1.035+i*.16,2.083,.337),Vector3(.015,.24,.025),OAK)
	piece(wall*Vector3(1.675,2.168,.225),Vector3(1.46,.022,.068),LAMP,wall.basis)
	for row in range(3):
		var y := 1.14+row*.266
		frame.piece(Vector3(1.675,y,.214),Vector3(1.59,.023,.216),"484039")
		frame.piece(Vector3(1.675,y+.018,.311),Vector3(1.59,.027,.015),"93897a")
		for i in range(8):
			if (row==0 and i<3) or (row==2 and i>5):
				continue
			var x := 1.004+.19*i
			var p := wall*Vector3(x,y+.053,.218)
			bun(p.x,p.y,p.z,.084,.059,.083)
			if row==1:
				piece(p+Vector3.UP*.056,Vector3(.073,.009,.026),CREAM,wall.basis)
	var pane := QuadMesh.new()
	pane.size = Vector2(1.61,1.09)
	pane.material = glass
	var window := MeshInstance3D.new()
	window.mesh = pane
	window.position = Vector3(1.675,1.65,.325)
	window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frame.add_child(window)
	# 얕은 철판 차양과 벽에 고정한 삼각 받침.
	var slope := Basis(Vector3.RIGHT,.16)
	frame.piece(Vector3(1.675,2.399,.294),Vector3(2.04,.038,.66),"536960",slope)
	frame.piece(Vector3(1.675,2.325,.62),Vector3(2.05,.07,.037),"40524e")
	for i in range(6):
		frame.piece(Vector3(.7+i*.39,2.424,.294),Vector3(.019,.026,.66),"687c71",slope)
	for x: float in [.826,2.524]:
		frame.span(Vector3(x,2.075,.312),Vector3(x,2.335,.565),.023,.025,TRIM)
	# 지붕 물받이 아래부터 뒷모서리까지 이어지는 덮개와 배수구.
	var pitch := side.length()/23.
	for i in range(23):
		var x := (i+.5)*pitch
		frame.piece(Vector3(x,-.226,.177),Vector3(pitch+.001,.065,.35),"4f5049")
		if i in [0,10,21]:
			for j in range(13):
				frame.piece(Vector3(x+pitch*((j+.5)/13.-.5),-.188,.177),Vector3(.019,.015,.29),"797c75")
			for z: float in [.024,.33]:
				frame.piece(Vector3(x,-.188,z),Vector3(pitch,.016,.029),"797c75")
		else:
			frame.piece(Vector3(x,-.197,.177),Vector3(pitch-.009,.031,.329),"a49e8e" if i%3 else "989589")
			for dx: float in [-.21,.21]:
				frame.piece(Vector3(x+dx,-.181,.177),Vector3(.026,.004,.089),"4f5049")
	frame.finish_parts()
	for child in frame.get_children():
		if child is GeometryInstance3D:
			child.visibility_range_end = 52.

func bun(x: float,y: float,z: float,w: float,h: float,d: float) -> void:
	buns.append(Transform3D(Basis.from_scale(Vector3(w,h,d)),Vector3(x,y,z)))

func draw_buns() -> void:
	var loaf := SphereMesh.new()
	loaf.radius = 1.
	loaf.height = 2.
	loaf.radial_segments = 20
	loaf.rings = 10
	var crust := ShaderMaterial.new()
	crust.shader = preload("res://shaders/Crust.gdshader")
	loaf.material = crust
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = loaf
	batch.instance_count = buns.size()
	for i in range(buns.size()):
		batch.set_instance_transform(i,buns[i])
	var rack := MultiMeshInstance3D.new()
	rack.multimesh = batch
	add_child(rack)

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint ==LAMP:
		mat.emission_enabled = true
		mat.emission = Color(tint)
		mat.emission_energy_multiplier = 1.6
	return mat
