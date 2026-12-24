extends "res://world/buildings/Shop.gd"
## 육교 맞은편 공동주택의 자전거 보관소와 낮은 화단. +Z가 큰길 쪽.
const IRON := "647773"
const RIM := "98a49b"
const BED := Rect2(-1.32,-1.03,3.53,1.94)
const SHED := Rect2(4.27,-.63,4.51,2.43)

var bike_edges := PackedVector2Array()
var bounds := Rect2()
var tires := PackedVector2Array()
var concrete: Texture2D
var rental := false

func part_material(tint: String) -> Material:
	if tint!="938e80" or not concrete:
		return super.part_material(tint)
	var slab := ShaderMaterial.new()
	slab.shader = preload("res://shaders/CycleSlab.gdshader")
	slab.set_shader_parameter("concrete",concrete)
	slab.set_shader_parameter("yard",global_transform.affine_inverse())
	var marks := tires.duplicate()
	assert(marks.size()<=8)
	while marks.size()<8:
		marks.append(Vector2(-50.,-50.))
	slab.set_shader_parameter("tires",marks)
	slab.set_shader_parameter("rental",rental)
	return slab

func build(at: Vector3,forward: Vector3,village: HareDistricts) -> void:
	position = at
	basis = Basis(Vector3.UP.cross(forward),Vector3.UP,forward)
	var area := BED.merge(SHED).grow(.55)
	for i in range(4):
		var corner := area.get_support(Vector2(-1 if i%2 else 1,-1 if i<2 else 1))
		var world := to_global(Vector3(corner.x,0,corner.y))
		var flat := Vector2(world.x,world.z)
		bounds = Rect2(flat,Vector2.ZERO) if i==0 else bounds.expand(flat)
	concrete = village.surfaces.get("Concrete034")
	var soil := village.materials.get("Soil") as ShaderMaterial
	if soil:
		soil.set_shader_parameter("cycle_yard",global_transform.affine_inverse())
	load_type()
	flowerbed()
	shelter()
	finish_parts()
	for child in get_children():
		if child is GeometryInstance3D:
			child.visibility_range_end = 78.

func local_point(at: Vector2) -> Vector2:
	var p := to_local(Vector3(at.x,position.y,at.y))
	return Vector2(p.x,p.z)

func floor_at(at: Vector2,ground: float) -> float:
	if bounds.has_point(at) and SHED.has_point(local_point(at)):
		return position.y+.03
	return ground

func blocked(at: Vector2) -> bool:
	if not bounds.has_point(at):
		return false
	var flat := local_point(at)
	if BED.grow(.24).has_point(flat) or Rect2(4.08,-1.05,4.94,.97).has_point(flat):
		return true
	for i in range(0,bike_edges.size(),2):
		var nearest := Geometry2D.get_closest_point_to_segment(flat,bike_edges[i],bike_edges[i+1])
		if flat.distance_squared_to(nearest)<.47*.47:
			return true
	return false

func flowerbed() -> void:
	var mid := BED.get_center()
	piece(Vector3(mid.x,-.053,mid.y),Vector3(BED.size.x-.14,.32,BED.size.y-.14),"604938")
	for side: float in [-1.,1.]:
		for i in range(9):
			var p := Vector3(mid.x+(i-4)*.391,-.014,mid.y+side*.91)
			piece(p,Vector3(.383,.391,.118),"967761" if i%3 else "836551")
		for i in range(5):
			var p := Vector3(mid.x+side*1.7,-.014,mid.y+(i-2)*.337)
			piece(p,Vector3(.12,.39,.33),"876c5c")
	for bloom: bool in [true,false]:
		var mesh := preload("res://world/buildings/Border.gd").new().build(bloom,false)
		var group := MultiMesh.new()
		group.transform_format = MultiMesh.TRANSFORM_3D
		group.mesh = mesh
		group.instance_count = 7 if bloom else 16
		for i in range(group.instance_count):
			var x := -.99+i*.47 if bloom else -.98+i*.19
			var z := .43+.14*sin(i*2.3) if bloom else -.55+.16*cos(i*1.48)
			var turn := Basis(Vector3.UP,i*2.41).scaled(Vector3.ONE*(1.13+.28*sin(2.14*i)))
			group.set_instance_transform(i,Transform3D(turn,Vector3(x,.10,z)))
		var plants := MultiMeshInstance3D.new()
		plants.multimesh = group
		add_child(plants)

func shelter() -> void:
	var center := SHED.get_center()
	piece(Vector3(center.x,-.115,center.y),Vector3(SHED.size.x,.29,SHED.size.y),"938e80")
	for x: float in [4.45,6.52,8.6]:
		piece(Vector3(x,.14,-.45),Vector3(.21,.25,.21),"88857b")
		piece(Vector3(x,1.1,-.45),Vector3(.089,2.16,.089),IRON)
		span(Vector3(x,1.42,-.45),Vector3(x,2.2,.64),.058,.076,IRON)
		span(Vector3(x,2.09,-.69),Vector3(x,2.31,1.88),.074,.101,IRON)
	for z: float in [-.64,.58,1.82]:
		piece(Vector3(center.x,2.22+z*.086,z),Vector3(4.83,.072,.076),RIM)
	var slope := Basis(Vector3.RIGHT,-.086)
	piece(Vector3(center.x,2.324,.57),Vector3(4.84,.032,2.61),"80918c",slope)
	for i in range(41):
		piece(Vector3(4.13+i*.12,2.35,.57),Vector3(.019,.036,2.61),RIM,slope)
	piece(Vector3(center.x,2.402,1.872),Vector3(4.86,.119,.055),IRON)
	piece(Vector3(center.x,2.17,-.762),Vector3(4.87,.11,.111),IRON)
	piece(Vector3(8.7,1.07,-.747),Vector3(.067,2.26,.067),IRON)
	for y: float in [.31,.78]:
		piece(Vector3(center.x,y,-.365),Vector3(4.25,.05,.049),RIM)
	piece(Vector3(5.44,1.38,-.391),Vector3(1.08,.31,.052),IRON)
	piece(Vector3(5.44,1.38,-.36),Vector3(1.04,.27,.014),PAPER)
	letter("入居者専用",Vector3(5.44,1.38,-.349),.133,"435955")
	bicycles()

func bicycles(places := [Vector3(4.98,.05,.69),Vector3(5.94,.05,.61),Vector3(7.96,.05,.72)],
		angles := [.13,-.06,-.17],colors := ["703e35","56736d","c6b389"],
		rises := PackedFloat32Array()) -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var file := ProjectSettings.globalize_path("res://assets/props/SM_P_bicycle.glb").simplify_path()
	if doc.append_from_file(file,state)!=OK:
		push_error("[town] 자전거를 읽지 못함")
		return
	var mesh := (state.get_meshes()[0] as GLTFMesh).mesh.get_mesh()
	# 원본 소품은 그대로 두고 여기서 읽은 사본에서만 판형 바구니를 교체한다.
	for j in range(mesh.get_surface_count()-1,-1,-1):
		if mesh.surface_get_material(j).resource_name=="P_basket":
			mesh.surface_remove(j)
	for i in range(places.size()):
		var bike := MeshInstance3D.new()
		bike.mesh = mesh
		bike.position = places[i]
		bike.rotation.y = PI/2+angles[i]
		# 앞바퀴와 뒷바퀴의 지면 높이 차. 바구니와 페달도 같은 축으로 기울인다.
		if i<rises.size():
			bike.rotate_object_local(Vector3.BACK,atan2(rises[i],1.1))
		for j in range(mesh.get_surface_count()):
			if mesh.surface_get_material(j).resource_name=="P_bike_frame":
				bike.set_surface_override_material(j,part_material(colors[i%colors.size()]))
		add_child(bike)
		details(bike.transform)
		for x: float in [-.75,.75]:
			var point := bike.transform*Vector3(x,0,0)
			bike_edges.append(Vector2(point.x,point.z))
			var hub := bike.transform*Vector3(signf(x)*.55,0,0)
			tires.append(Vector2(hub.x,hub.z))

func details(frame: Transform3D) -> void:
	const WIRE := "525659"
	piece(frame*Vector3(.66,.756,0),Vector3(.291,.012,.32),WIRE,frame.basis)
	for side: float in [-1,1]:
		for i in range(9):
			var d := (i-4)*.038
			piece(frame*Vector3(.66+d,.863,side*.161),Vector3(.005,.218,.005),WIRE,frame.basis)
			piece(frame*Vector3(.66+side*.149,.863,d),Vector3(.005,.218,.005),WIRE,frame.basis)
		for j in range(5):
			var y := .782+j*.048
			var w := .011 if j==4 else .005
			piece(frame*Vector3(.66,y,side*.161),Vector3(.309,w,w),WIRE,frame.basis)
			piece(frame*Vector3(.66+side*.149,y,0),Vector3(w,w,.327),WIRE,frame.basis)
		span(frame*Vector3(.55,.33,.03*side),frame*Vector3(.713,.755,.116*side),.013,.013,WIRE)
		span(frame*Vector3(-.55,.33,.03*side),frame*Vector3(-.65,.724,.084*side),.012,.012,WIRE)
		span(frame*Vector3(-.16,.74,0),frame*Vector3(-.31,.73,.08*side),.013,.013,WIRE)
		var crank := Vector3(-.08,.30,.055*side)
		var pedal := crank+Vector3(.09,.118,0)*side
		span(frame*crank,frame*pedal,.022,.019,WIRE)
		piece(frame*(pedal+Vector3(0,0,.05*side)),Vector3(.074,.023,.113),WIRE,frame.basis)
	span(frame*Vector3(.397,.85,0),frame*Vector3(.519,.871,0),.02,.018,WIRE)
	span(frame*Vector3(.37,.60,0),frame*Vector3(.47,.61,0),.03,.03,WIRE)
	piece(frame*Vector3(-.753,.716,0),Vector3(.025,.044,.079),"aa3928",frame.basis)
