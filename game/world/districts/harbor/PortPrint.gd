extends "res://world/buildings/Shop.gd"
## B2277.3. 비탈 차도보다 낮은 작업장은 위쪽 채광창만 내고 출입은 서쪽 계단을 쓴다.
const RAIL := "484c49"
const SILL := "86857a"
const TEAL := "2a5759"
const IVORY := "eee1ba"
const BRICK := "984730"
const STONE := "706d62"
var cement: Texture2D

func part_material(tint: String) -> Material:
	if tint==TEAL:
		return joinery(tint)
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==STONE and cement:
		mat.albedo_texture = cement
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.albedo_color *= Color(1.52,1.52,1.52)
	return mat

func build(wood: Texture2D,concrete: Texture2D) -> void:
	var west := Vector3(-6.92,0,-1.53).normalized()
	transform = Transform3D(Basis(west,Vector3.UP,west.cross(Vector3.UP)),Vector3(76.77,29.5,-69.30))
	timber = wood
	cement = concrete
	load_type()
	footing()
	border_plants()
	windows()
	board()
	finish_parts()
	for node: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		node.visibility_range_end = 70.
		node.visibility_range_end_margin = 6.

func footing() -> void:
	# 도로 외곽선과 건물 앞면 사이의 빈 삼각형을 납작한 콘크리트 화단으로 닫는다.
	var border := [Vector2(0,.15),Vector2(1.04,.222),Vector2(2.05,.37),Vector2(3.07,.545),
		Vector2(4.06,.83),Vector2(5.07,1.144),Vector2(6.,1.54),Vector2(6.78,1.806),Vector2(6.92,1.825)]
	var fill := SurfaceTool.new()
	fill.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := PackedVector3Array()
	for p: Vector2 in border:
		var top := 1.835-.031*p.x
		var section := PackedVector3Array([Vector3(p.x,-.11,-.015),Vector3(p.x,top,-.015),
			Vector3(p.x,top,p.y-.02),Vector3(p.x,top-.024,p.y),Vector3(p.x,-.11,p.y)])
		if previous.is_empty():
			for idx in [0,1,2,0,2,3,0,3,4]:
				fill.add_vertex(section[idx])
		else:
			for i in range(4):
				for pt: Vector3 in [previous[i],section[i],section[i+1],previous[i],section[i+1],previous[i+1]]:
					fill.add_vertex(pt)
		previous = section
	for idx in [0,2,1,0,3,2,0,4,3]:
		fill.add_vertex(previous[idx])
	fill.generate_normals()
	var shoulder := MeshInstance3D.new()
	shoulder.mesh = fill.commit()
	shoulder.material_override = part_material(STONE)
	add_child(shoulder)
	piece(Vector3(3.54,1.015,.045),Vector3(7.06,1.967,.102),STONE)
	piece(Vector3(3.54,2.01,.086),Vector3(7.1,.073,.173),SILL)
	for i in 10:
		var x := .30+i*.72
		piece(Vector3(x,2.364,.091),Vector3(.036,.64,.052),RAIL)
		for j in 4:
			piece(Vector3(x+.14*j,2.326,.115),Vector3(.012,.56,.014),SILL)
	for y: float in [2.08,2.577]:
		piece(Vector3(3.54,y,.116),Vector3(6.57,.024,.029),RAIL)

func border_plants() -> void:
	var pots := MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = HareBorder.new().build(true)
	var sites := [Vector3(3.25,.64,.298),Vector3(4.96,.96,.443),Vector3(5.56,.78,.46),
		Vector3(6.05,1.07,.48),Vector3(6.44,.76,.873)]
	batch.instance_count = sites.size()
	for i in sites.size():
		var p: Vector3 = sites[i]
		var turn := Basis(Vector3.UP,i*1.7).scaled(Vector3.ONE*p.y)
		batch.set_instance_transform(i,Transform3D(turn,Vector3(p.x,1.835-.031*p.x,p.z)))
	pots.multimesh = batch
	add_child(pots)

func windows() -> void:
	# 2층은 차도에서 한 번 꺾인 벽 두 면을 따라간다.
	var along := Vector3(1.,0,.195).normalized()
	var out := along.cross(Vector3.UP)
	var turn := Basis(along,Vector3.UP,out)
	var stations: Array[float] = [-3.84,-1.54,1.24,4.4]
	for i in 4:
		var center := Vector3(4.624,4.89,0)+along*stations[i]
		var normal := out
		if i==2:
			center = Vector3(5.83,4.89,0)
			normal = Vector3.BACK
		var frame := Basis(Vector3.UP.cross(normal),Vector3.UP,normal)
		var window := preload("res://world/buildings/AlleyWindow.gd").new().build("B2277.3",1,1,i,center,normal)
		add_child(window)
		piece(center+frame*Vector3(0,.735,.177),Vector3(1.97,.055,.43),RAIL,frame*Basis(Vector3.RIGHT,.14))
		piece(center+frame*Vector3(0,.699,.386),Vector3(1.981,.062,.032),SILL,frame)
	var corner := Vector3(10.63,0,1.175)
	var tubes := {}
	tube(tubes,corner+out*.08+Vector3.UP*4.77,.052,2.47,SILL)
	for h: float in [3.82,5.48]:
		piece(corner+turn*Vector3(0,h,.075),Vector3(.122,.044,.157),RAIL,turn)
	span(corner+turn*Vector3(0,5.92,.08),corner+turn*Vector3(0,6.02,.39),.089,.086,SILL)
	finish_tubes(tubes)

func board() -> void:
	piece(Vector3(3.54,3.54,.085),Vector3(6.93,.746,.091),TEAL)
	for h: float in [3.19,3.89]:
		piece(Vector3(3.54,h,.141),Vector3(6.926,.019,.024),IVORY)
	letter("汐 見 活 版 印 刷 所",Vector3(3.51,3.545,.138),.416,IVORY)
	letter("名 刺　封 筒",Vector3(5.98,3.61,.138),.143,IVORY)
	letter("伝 票　製 本",Vector3(5.98,3.392,.138),.143,IVORY)
	for i in 3:
		var tint: String = ["88bfc3","dc8666","edd48b"][i]
		piece(Vector3(.68+i*.19,3.524,.14),Vector3(.149,.29,.016),tint)
	for x: float in [1.92,5.16]:
		span(Vector3(x,3.838,.114),Vector3(x,3.985,.534),.041,.041,RAIL)
		piece(Vector3(x,3.955,.536),Vector3(.44,.09,.165),SILL)
		piece(Vector3(x,3.893,.516),Vector3(.395,.041,.132),IVORY)
