class_name HareRunnel extends MeshInstance3D
## 비 오는 날 열린 도랑 바닥을 타고 흐르는 물. 물의 양은 날씨(Weather.gd)의 flow 를 셰이더가 읽는다.
const Paint := preload("res://shaders/Runnel.gdshader")
# 물결이 접히는 자리가 드러나지 않을 만큼 촘촘하게 나눈다(m).
const STEP := .15
# 물소리를 내는 자리 사이(m)
const APART := 3.

## line 은 도랑 바닥 가운데를 잇는 점(parent 의 자리), half 는 바닥 폭의 절반. 낮은 쪽 끝으로 흐른다.
static func lay(parent: Node3D,line: PackedVector3Array,half: float) -> HareRunnel:
	var way := line.duplicate()
	if way[-1].y>way[0].y:
		way.reverse()
	var course := Curve3D.new()
	for p in way:
		course.add_point(p)
	var long := course.get_baked_length()
	var out := HareRunnel.new()
	out.name = "Runnel"
	out.mesh = ribbon(course,long,half)
	var paint := ShaderMaterial.new()
	paint.shader = Paint
	# 물매가 급할수록 빠르다.
	paint.set_shader_parameter("speed",clampf(2.2*sqrt((way[0].y-way[-1].y)/long),.35,1.7))
	out.material_override = paint
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	# 반사 상자와 지붕 지도에는 찍지 않고, 멀면 그리지 않는다.
	out.layers = HareCover.SCREEN
	out.visibility_range_end = 45.
	parent.add_child(out)
	var count := maxi(1,roundi(long/APART))
	for i in count:
		HareWeatherSound.spout(parent,course.sample_baked(long*(i+.5)/count),"brooks")
	return out

static func ribbon(course: Curve3D,long: float,half: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := maxi(2,ceili(long/STEP))
	for i in rows+1:
		var t := long*i/rows
		var p := course.sample_baked(t)
		var u := course.sample_baked(minf(long,t+.12))-course.sample_baked(maxf(0.,t-.12))
		var side := Vector3(-u.z,0,u.x).normalized()
		for x: float in [-1.,0.,1.]:
			tool.set_normal(Vector3.UP)
			tool.set_tangent(Plane(side,1.))
			tool.set_uv(Vector2(x*half,t))
			tool.set_uv2(Vector2(x,clampf(minf(t,long-t)/.25,0.,1.)))
			tool.add_vertex(p+side*x*half)
	for i in rows:
		for j in 2:
			var k := i*3+j
			for n: int in [k,k+1,k+3,k+1,k+4,k+3]:
				tool.add_index(n)
	return tool.commit()
