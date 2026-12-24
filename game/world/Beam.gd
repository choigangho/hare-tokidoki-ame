class_name HareBeam extends Node3D
## 창이나 천창으로 드는 햇살 한 줄기와 그 속을 떠다니는 먼지. 볕의 빛깔(shine)이 0 이면 통째로 숨는다.
## 실내, 숲길, 상점가 천창 어디서든 쓴다. 볕이 드는 네모와 볕이 가는 쪽만 적는다.
##   var beam := HareBeam.new()
##   beam.build({at=[x,y,z], u=[..], v=[..], way=[..], panes=[4,2], dense=.1, dust=300})   # m, 부모 좌표
##   add_child(beam); beam.shine(Vector3(1,.8,.6))
const SHAFT := preload("res://shaders/Sunbeam.gdshader")
const DUST := preload("res://shaders/SunbeamDust.gdshader")
var skins: Array[ShaderMaterial] = []
var shaft := MeshInstance3D.new()
var motes := MultiMeshInstance3D.new()

static func vec(row: Array) -> Vector3:
	return Vector3(row[0],row[1],row[2])

func build(plan: Dictionary,layers := 1) -> void:
	var panes: Array = plan.get("panes",[1,1])
	shaft.material_override = skin(SHAFT)
	put("dense",plan.get("dense",.10))
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.use_custom_data = true
	group.mesh = QuadMesh.new()
	group.instance_count = int(plan.get("dust",260))
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(vec(plan.at))
	for i in group.instance_count:
		group.set_instance_transform(i,Transform3D.IDENTITY)
		group.set_instance_custom_data(i,Color(dice.randf(),dice.randf(),dice.randf(),dice.randf()))
	motes.multimesh = group
	motes.material_override = skin(DUST)
	put("strength",plan.get("bright",1.))
	put("panes",Vector2(panes[0],panes[1]))
	put("bar",plan.get("bar",.02))
	put("haze",plan.get("haze",.03))
	put("leaves",plan.get("leaves",0.))
	aim(vec(plan.at),vec(plan.u),vec(plan.v),vec(plan.way))
	for node: GeometryInstance3D in [shaft,motes]:
		node.layers = layers
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	hide()

## 볕이 드는 네모와 가는 쪽을 새로 정한다. 바깥에서는 해가 움직일 때마다 부른다.
func aim(at: Vector3,u: Vector3,v: Vector3,way: Vector3) -> void:
	var arrays := BoxMesh.new().get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var q := points[i]+Vector3(.5,.5,.5)
		points[i] = at+u*q.x+v*q.y+way*q.z
	arrays[Mesh.ARRAY_VERTEX] = points
	# 창을 뒤집어 적어도 뒷면이 바깥을 향하게 한다
	if u.cross(v).dot(way)<0.:
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		order.reverse()
		arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	shaft.mesh = mesh
	motes.custom_aabb = mesh.get_aabb()
	put("corner",at)
	put("u",u)
	put("v",v)
	put("way",way)

func skin(shader: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	skins.append(mat)
	return mat

func put(key: String,value: Variant) -> void:
	for mat in skins:
		mat.set_shader_parameter(key,value)

func shine(color: Vector3) -> void:
	visible = color.length()>.01
	put("sun",color)
