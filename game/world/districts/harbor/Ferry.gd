extends Node3D
## 역 뒤 전망길에서 내려다보는 양방향 연락선. 두 선착장과 배를 각각 한 번에 그린다.
const WEST := Vector3(74,.25,225)
const EAST := Vector3(286,.25,265)
const RUN := 72.0
const RAMP := 12.0
const REST := 24.0
const LEG := RUN+REST
const WHITE := "f9f4dc"
const DARK := "243743"
const RED := "cb4a29"
const SEA := "157574"
var clock := 29.0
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

func dock(x: float,z: float,shore: float) -> void:
	var sign_z := signf(shore-z)
	var length_m := absf(shore-z)
	box(Vector3(x,.68,z),Vector3(6,2.05,14),DARK)
	box(Vector3(x,1.78,z),Vector3(6.3,.32,14.3),"a59980")
	box(Vector3(x,1.6,(shore+z)/2),Vector3(4.6,.62,length_m),"81796d")
	for side: float in [-1.0,1.0]:
		box(Vector3(x+side*2.1,2.4,(shore+z)/2),Vector3(.19,.22,length_m),WHITE)
		for i in range(5):
			box(Vector3(x+side*2.1,1.15,lerpf(z,shore,i/5.0)),Vector3(.38,2.7,.38),DARK)
		box(Vector3(x,1.5,z+side*6),Vector3(.6,4.0,.6),DARK)
		box(Vector3(x,3.65,z+side*6),Vector3(.63,.45,.63),WHITE)
	var shed := Vector3(x,3.22,shore-sign_z*7)
	box(shed,Vector3(5.7,2.7,6.6),WHITE)
	box(shed+Vector3.UP*.19,Vector3(5.79,.95,6.69),DARK)
	box(shed+Vector3.UP*1.44,Vector3(7,.38,8),SEA)

func hull() -> void:
	# 선체 두 끝의 폭을 좁히고 같은 높이의 승하선판을 둔다.
	var outline := PackedVector2Array([Vector2(-14.6,-3),Vector2(-11,-5),Vector2(11,-5),Vector2(14.6,-3),
			Vector2(14.6,3),Vector2(11,5),Vector2(-11,5),Vector2(-14.6,3)])
	for i in range(outline.size()):
		var a := Vector3(outline[i-1].x,0,outline[i-1].y)
		var b := Vector3(outline[i].x,0,outline[i].y)
		var up := Vector3.UP
		quad(a*.91-up*.45,a+up*.78,b+up*.78,b*.91-up*.45,DARK)
		quad(a+up*.78,a+up*1.53,b+up*1.53,b+up*.78,RED)
		surface.set_color(Color("9b9685"))
		surface.set_normal(up)
		for point: Vector3 in [a,b,Vector3.ZERO]:
			surface.add_vertex(point+up*1.53)
	for s: float in [-1.0,1.0]:
		box(Vector3(s*14.51,1.62,0),Vector3(1.1,.19,5.7),"db9f41")
		box(Vector3(0,1.93,s*4.74),Vector3(22,.86,.42),SEA)
		box(Vector3(0,2.51,s*4.74),Vector3(22,.18,.21),WHITE)
		for j in range(-5,6):
			box(Vector3(j*2,2.25,s*4.74),Vector3(.14,.59,.14),WHITE)
		for j in [-9,-5,5,9]:
			box(Vector3(j,1.05,s*5),Vector3(.69,1.05,.35),DARK)
		box(Vector3(s*9.8,2.95,3.9),Vector3(.46,3,.46),WHITE)
		box(Vector3(s*9.8,2.95,-3.9),Vector3(.46,3,.46),WHITE)
	box(Vector3(0,2.88,0),Vector3(15.2,2.76,7.6),WHITE)
	box(Vector3(0,3.25,0),Vector3(15.25,1.32,7.65),DARK)
	for j in range(-4,5):
		box(Vector3(j*1.75,3.25,0),Vector3(.18,1.4,7.72),WHITE)
	box(Vector3(0,4.4,0),Vector3(20.5,.38,9.2),WHITE)
	box(Vector3(0,4.72,0),Vector3(19.9,.34,9),SEA)
	box(Vector3(0,5.97,0),Vector3(6.6,2.4,5.2),WHITE)
	box(Vector3(0,6.28,0),Vector3(6.75,1.16,5.35),DARK)
	box(Vector3(0,7.21,0),Vector3(7.8,.31,6.2),WHITE)
	box(Vector3(0,8.68,0),Vector3(.29,3.1,.29),DARK)
	box(Vector3(0,9.64,0),Vector3(2.68,.24,.3),WHITE)
	for s: float in [-1.0,1.0]:
		box(Vector3(s*2.99,6.28,0),Vector3(.24,1.21,5.45),WHITE)
		box(Vector3(s*6,5.87,0),Vector3(1.37,2.15,1.75),RED)
		box(Vector3(s*6,7.1,0),Vector3(1.4,.4,1.8),DARK)

func build(channel: ShaderMaterial) -> void:
	water = channel
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	dock(56,222,179)
	dock(304,268,300)
	finish(MeshInstance3D.new())
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	hull()
	finish(ship)
	ship.rotation.y = -atan2(EAST.z-WEST.z,EAST.x-WEST.x)
	sample_time(clock)

func sample_time(seconds: float) -> void:
	clock = fposmod(seconds,LEG*2.0)
	var t := minf(fposmod(clock,LEG),RUN)
	var speed := minf(minf(t,RUN-t)/RAMP,1.0)
	var travel := t-RAMP*.5
	if t<RAMP:
		travel = .5*t*t/RAMP
	elif t>RUN-RAMP:
		travel = RUN-RAMP-.5*(RUN-t)*(RUN-t)/RAMP
	var fraction := travel/(RUN-RAMP)
	var direction := 1.0 if clock<LEG else -1.0
	ship.position = WEST.lerp(EAST,fraction if direction>0 else 1.0-fraction)
	ship.position.y += .042*sin(clock*TAU/4.0)
	ship.rotation.x = .009*sin(clock*TAU/6.0)
	var axis := (EAST-WEST).normalized()
	water.set_shader_parameter("ferry",Vector4(ship.position.x,ship.position.z,axis.x,axis.z))
	water.set_shader_parameter("thrust",direction*speed)

func _process(delta: float) -> void:
	sample_time(clock+delta)
