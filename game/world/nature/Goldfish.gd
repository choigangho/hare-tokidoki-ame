extends MultiMeshInstance3D
## 몸통의 +X가 머리 방향. 수조마다 높이가 다른 세 줄을 오가며 코너에서는 깊이 쪽으로 돈다.
const CENTERS := [1.36,3.37]
const COUNT := 12
var elapsed := 0.
var body := SurfaceTool.new()

func triangle(a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
	body.set_color(tint)
	for p: Vector3 in [a,b,c]:
		body.add_vertex(p)

func build() -> void:
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	var flank := Color("fd7627")
	var fin := Color("f5ab60")
	var rings := [Vector3(-.056,.009,.008),Vector3(-.034,.024,.018),
		Vector3(-.008,.036,.025),Vector3(.021,.032,.024),
		Vector3(.046,.021,.018),Vector3(.061,.006,.006),Vector3(.064,0,0)]
	var prev := PackedVector3Array()
	for r: Vector3 in rings:
		var row := PackedVector3Array()
		for j in range(12):
			var a := j*TAU/12.
			row.append(Vector3(r.x,r.y*cos(a),r.z*sin(a)))
		if not prev.is_empty():
			for j in range(12):
				var k := (j+1)%12
				triangle(prev[j],prev[k],row[k],flank)
				if r.y>0.:
					triangle(prev[j],row[k],row[j],flank)
		prev = row
	# 갈라진 꼬리와 등지느러미, 아가미 아래 가슴지느러미.
	for s: float in [-1.,1.]:
		var root := Vector3(-.05,0,0)
		var tip := Vector3(-.113,-.026,.023*s)
		var mid := Vector3(-.091,.002,.019*s)
		triangle(root,Vector3(-.11,.039,.012*s),mid,fin)
		triangle(root,mid,tip,fin)
		triangle(root,tip,Vector3(-.052,-.008,0),fin)
		triangle(Vector3(.019,-.004,.022*s),Vector3(-.012,-.026,.043*s),Vector3(.018,-.015,.021*s),fin)
	triangle(Vector3(.017,.028,0),Vector3(-.029,.052,0),Vector3(-.041,.018,0),fin)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/Goldfish.gdshader")
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 26.
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = body.commit()
	multimesh.instance_count = COUNT
	multimesh.custom_aabb = AABB(Vector3(.32,.62,.05),Vector3(4.1,.94,.36))
	body = null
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
