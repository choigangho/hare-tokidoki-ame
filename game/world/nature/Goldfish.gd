extends MultiMeshInstance3D
## 모형은 tools/animals/goldfish.py가 만든다. 몸통의 +X가 머리 방향. 수조마다 높이가 다른 세 줄을 오가며 코너에서는 깊이 쪽으로 돈다.
const CENTERS := [1.36,3.37]
const COUNT := 12
var elapsed := 0.

func build() -> void:
	var model := preload("res://world/animals/Model.gd").fetch("goldfish")
	var shape: ArrayMesh = (model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D).mesh.duplicate()
	model.free()
	for k in 2:
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://shaders/Goldfish.gdshader") if k==0 else preload("res://shaders/GoldfishFin.gdshader")
		paint.render_priority = -k
		shape.surface_set_material(k,paint)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 26.
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = shape
	multimesh.instance_count = COUNT
	multimesh.custom_aabb = AABB(Vector3(.32,.62,.05),Vector3(4.1,.94,.36))
	pose(0.)

static func swim(i: int,t: float) -> Transform3D:
	var lane := (i%6)/2
	var center: float = CENTERS[i/6]
	# 같은 높이의 두 마리는 반 바퀴 차이로 순환한다. 회전할 때는 상하 속도도 줄인다.
	var pair := floori(i*.5)
	var phase := t*(.31+.046*cos(pair*1.6))+pair*2.16
	var a := phase+.21*sin(phase*2.+pair)+PI*(i%2)
	var turn := 1. if pair%2 else -1.
	var radius := .604+.062*sin(i*2.16)
	var lift := .041*cos(2.*a)+.012*sin(a+pair)
	var p := Vector3(center+radius*cos(a),.913+.185*lane+lift,.235+.058*turn*sin(a))
	var tangent := Vector3(-radius*sin(a),-.082*sin(2.*a)+.012*cos(a+pair),.058*turn*cos(a)).normalized()
	var side := tangent.cross(Vector3.UP).normalized()
	var axes := Basis(tangent,side.cross(tangent),side)
	return Transform3D(axes.scaled(Vector3.ONE*(.85+.15*cos(i*1.7))),p)

func pose(t: float) -> void:
	for i in range(COUNT):
		multimesh.set_instance_transform(i,swim(i,t))

func _process(delta: float) -> void:
	elapsed += delta
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_squared_to(global_position)<900.:
		pose(elapsed)
