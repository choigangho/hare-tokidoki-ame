class_name HareStoryCar extends HareCityCar
## 갓길에 세운 차. 앞 장면의 차가 오기 전까지 쓰는 임시 모형이다. 뒷문이 위로 열리고 짐칸이 비어 있다.
## 앞은 -Z, 원점은 바닥 가운데.
const BED := .66
const REAR := 2.1
var lid: Node3D
var opened := 0.
var opening := false

func set_up() -> void:
	make("mini",Color(.17,.19,.2))
	var shell: MeshInstance3D = get_child(0)
	var parts := shell.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = parts[Mesh.ARRAY_INDEX]
	var door := PackedInt32Array()
	var rest := PackedInt32Array()
	for i in range(0,order.size(),3):
		var p := (points[order[i]]+points[order[i+1]]+points[order[i+2]])/3.
		(door if p.z>1.9 and p.y>.6 and p.y<1.74 and absf(p.x)<.74 else rest).append_array([order[i],order[i+1],order[i+2]])
	var skin := shell.material_override
	parts[Mesh.ARRAY_INDEX] = rest
	var body := ArrayMesh.new()
	body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts)
	shell.mesh = body
	parts[Mesh.ARRAY_INDEX] = door
	var leaf := ArrayMesh.new()
	leaf.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts)
	lid = Node3D.new()
	lid.position = Vector3(0,1.74,1.97)
	add_child(lid)
	var shown := MeshInstance3D.new()
	shown.mesh = leaf
	shown.material_override = skin
	shown.position = -lid.position
	lid.add_child(shown)
	var lining := flat(Color("26282a"),.95)
	block(Vector3(0,.64,1.05),Vector3(1.24,.04,2.),lining)
	block(Vector3(0,1.02,.06),Vector3(1.3,.74,.1),flat(Color("1c1d20"),.9))
	for side: float in [-1.,1.]:
		block(Vector3(side*.66,.88,1.05),Vector3(.08,.5,1.95),lining)
		# 뒷등과 번호판 자리의 테두리
		block(Vector3(side*.70,1.2,2.0),Vector3(.05,1.1,.05),flat(Color("131415"),.7))
	# 짐칸 문턱
	block(Vector3(0,.625,2.0),Vector3(1.46,.075,.2),flat(Color("131415"),.6))
	# 부딪히는 모양
	for one: Array in [[Vector3(0,.33,0),Vector3(1.66,BED-.0,4.2)],[Vector3(0,1.1,-1.),Vector3(1.6,1.4,2.2)],[Vector3(-.74,1.2,1.05),Vector3(.12,1.2,2.)],[Vector3(.74,1.2,1.05),Vector3(.12,1.2,2.)],[Vector3(0,1.8,.9),Vector3(1.4,.08,2.)]]:
		var solid := StaticBody3D.new()
		solid.set_meta("surface","metal")
		solid.position = one[0]
		var slick := PhysicsMaterial.new()
		slick.friction = .3
		solid.physics_material_override = slick
		var shape := BoxShape3D.new()
		shape.size = one[1]
		var holder := CollisionShape3D.new()
		holder.shape = shape
		solid.add_child(holder)
		add_child(solid)
	var lamp := OmniLight3D.new()
	lamp.name = "Lamp"
	lamp.position = Vector3(0,1.62,1.2)
	lamp.light_color = Color(1.,.82,.58)
	lamp.omni_range = 3.2
	lamp.light_energy = 0.
	lamp.shadow_enabled = true
	add_child(lamp)

func rear() -> Vector3:
	return global_transform*Vector3(0,.9,REAR+.1)

func _process(dt: float) -> void:
	if opening and opened<1.:
		opened = minf(1.,opened+dt/1.5)
		lid.rotation.x = -smoothstep(0.,1.,opened)*1.62
		($Lamp as OmniLight3D).light_energy = smoothstep(.02,.15,opened)*.9
