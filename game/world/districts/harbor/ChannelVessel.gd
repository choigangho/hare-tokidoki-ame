extends Node3D
## 수로의 배와 부두는 색을 정점에 넣어 선체 단위로 한 번에 그린다.
var ship := MeshInstance3D.new()
var water: ShaderMaterial
var surface := SurfaceTool.new()

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: String) -> void:
	surface.set_color(Color(tint))
	surface.set_normal((b-a).cross(c-a).normalized())
	for vertex: Vector3 in [a,c,b,a,d,c]:
		surface.add_vertex(vertex)

func box(center: Vector3,extent: Vector3,tint: String) -> void:
	var x := Vector3.RIGHT*extent.x*.5
	var y := Vector3.UP*extent.y*.5
	var z := Vector3.BACK*extent.z*.5
	for s: float in [-1.0,1.0]:
		var a := center+x*s
		var b := center+y*s
		var c := center+z*s
		quad(a-y-z*s,a+y-z*s,a+y+z*s,a-y+z*s,tint)
		quad(b-z-x*s,b+z-x*s,b+z+x*s,b-z+x*s,tint)
		quad(c-x-y*s,c+x-y*s,c+x+y*s,c-x+y*s,tint)

func finish(target: MeshInstance3D) -> void:
	surface.index()
	target.mesh = surface.commit()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = .84
	target.material_override = paint
	target.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(target)
	surface.clear()
