extends "res://world/districts/harbor/ChannelVessel.gd"
## 선착장 바깥 수로를 도는 항만 예인선. X축이 선수, 물에 잠긴 밑면이 원점 아래다.
const NAVY := "183344"
const HULL := "206169"
const IVORY := "f6f1d8"
const OCHRE := "eda83a"
const RUBBER := "20282d"
const PERIOD := 164.
const START := 22.
const COURSE := [
	Vector2(188,187),Vector2(209,202),Vector2(269,202),Vector2(346,174),
	Vector2(412,116),Vector2(439,69),Vector2(425,40),Vector2(396,39),
	Vector2(355,72),Vector2(312,109),Vector2(239,138),Vector2(198,158)]
var path := Curve2D.new()
var clock := START
var wake := PackedVector2Array()

func build(channel: ShaderMaterial) -> void:
	water = channel
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	hull()
	cabin()
	finish(ship)
	path.bake_interval = .5
	for i in COURSE.size()+1:
		var j := i%COURSE.size()
		var p: Vector2 = COURSE[j]
		var ahead: Vector2 = COURSE[(j+1)%COURSE.size()]
		var behind: Vector2 = COURSE[j-1]
		var axis := behind.direction_to(ahead)
		path.add_point(p,-axis*p.distance_to(behind)/3.,axis*p.distance_to(ahead)/3.)
	wake.resize(8)
	sample_time(clock)

func hull() -> void:
	var edge := [Vector2(-9.5,-2.18),Vector2(-8.2,-3.19),Vector2(-5.3,-3.51),
			Vector2(4.6,-3.51),Vector2(7.8,-2.87),Vector2(9.68,-1.46),Vector2(10.21,0),
			Vector2(9.68,1.46),Vector2(7.8,2.87),Vector2(4.6,3.51),Vector2(-5.3,3.51),
			Vector2(-8.2,3.19),Vector2(-9.5,2.18)]
	var up := Vector3.UP
	for i in edge.size():
		var a := Vector3(edge[i-1].x,0,edge[i-1].y)
		var b := Vector3(edge[i].x,0,edge[i].y)
		var ha := 1.61+.69*smoothstep(3.9,9.6,a.x)
		var hb := 1.61+.69*smoothstep(3.9,9.6,b.x)
		quad(a*.89-up*.79,a+up*.38,b+up*.38,b*.89-up*.79,"953d2f")
		quad(a+up*.38,a+up*ha,b+up*hb,b+up*.38,HULL)
		quad(a+up*ha,a+up*(ha+.29),b+up*(hb+.29),b+up*hb,RUBBER)
		quad(a+up*(ha+.29),a*.94+up*(ha+.29),b*.94+up*(hb+.29),b+up*(hb+.29),NAVY)
		quad(a*.94+up*(ha+.29),a*.94+up*1.53,b*.94+up*1.53,b*.94+up*(hb+.29),IVORY)
		surface.set_color(Color("73847a"))
		surface.set_normal(up)
		for p: Vector3 in [a,b,Vector3.ZERO]:
			surface.add_vertex(p+up*1.53)
	for side: float in [-1.,1.]:
		for x: float in [-5.1,-2.8,-.5,1.8,4.1]:
			# 선체 옆 완충 타이어의 안쪽 구멍으로 선체가 비친다.
			var c := Vector3(x,1.13,side*3.79)
			for j in 12:
				var a := Vector3.RIGHT.rotated(Vector3.BACK,side*TAU*j/12.)
				var b := Vector3.RIGHT.rotated(Vector3.BACK,side*TAU*(j+1)/12.)
				var depth := Vector3.BACK*side*.31
				quad(c+a*.62,c+b*.62,c+b*.26,c+a*.26,RUBBER)
				quad(c+a*.62-depth,c+b*.62-depth,c+b*.62,c+a*.62,RUBBER)
				quad(c+a*.26,c+b*.26,c+b*.26-depth,c+a*.26-depth,NAVY)
		box(Vector3(0,2.55,side*3.15),Vector3(13.,.091,.094),IVORY)
		for j in 9:
			box(Vector3(-6.44+j*1.61,2.04,side*3.15),Vector3(.085,1.06,.084),IVORY)
		box(Vector3(-6.85,2.02,side*1.33),Vector3(.38,.94,.36),NAVY)
	box(Vector3(-6.85,2.44,0),Vector3(.42,.42,3.61),OCHRE)
	# 선수에 감아 둔 밧줄과 드럼 양쪽 원판.
	for i in 14:
		var a := Vector3.RIGHT.rotated(Vector3.BACK,TAU*i/14.)
		var b := Vector3.RIGHT.rotated(Vector3.BACK,TAU*(i+1)/14.)
		var hub := Vector3(5.96,2.235,0)
		var z := Vector3.BACK*1.08
		quad(hub+a*.532-z,hub+b*.532-z,hub+b*.532+z,hub+a*.532+z,"aa8253")
		for s: float in [-1.,1.]:
			var c := hub+z*s
			surface.set_normal(Vector3.BACK*s)
			surface.set_color(Color(OCHRE))
			surface.add_vertex(c)
			surface.add_vertex(c+(b if s>0 else a)*.734)
			surface.add_vertex(c+(a if s>0 else b)*.734)
	for s: float in [-1.,1.]:
		box(Vector3(5.96,1.95,s*1.19),Vector3(.401,.923,.21),HULL)
		box(Vector3(8.03,2.32,s*1.79),Vector3(.385,1.76,.395),RUBBER)
		box(Vector3(8.03,3.208,s*1.79),Vector3(.52,.16,.52),IVORY)
	box(Vector3(9.83,1.325,0),Vector3(.79,1.58,2.78),RUBBER)

func cabin() -> void:
	box(Vector3(-.56,2.66,0),Vector3(8.36,2.28,4.96),IVORY)
	box(Vector3(-.56,3.856,0),Vector3(8.84,.21,5.61),HULL)
	box(Vector3(1.21,4.94,0),Vector3(4.42,2.13,4.22),IVORY)
	box(Vector3(1.21,5.298,0),Vector3(4.53,1.12,4.31),NAVY)
	box(Vector3(1.21,6.08,0),Vector3(5.19,.26,5.02),OCHRE)
	for side: float in [-1.,1.]:
		for x: float in [-.97,.087,1.21,2.33,3.38]:
			box(Vector3(x,5.285,2.16*side),Vector3(.116,1.22,.097),IVORY)
		for j in 4:
			box(Vector3(-2.81+j*1.47,2.925,2.51*side),Vector3(.998,.754,.14),NAVY)
		box(Vector3(-2.86,5.14,1.52*side),Vector3(1.25,2.46,1.07),OCHRE)
		box(Vector3(-2.86,6.235,1.52*side),Vector3(1.31,.741,1.12),RUBBER)
		box(Vector3(-2.86,5.416,1.52*side),Vector3(1.28,.354,1.1),"ac3d2b")
		for z: float in [-1.,0.,1.]:
			box(Vector3(1.21+2.275*side,5.295,z),Vector3(.086,1.2,.121),IVORY)
	box(Vector3(.317,7.935,0),Vector3(.171,3.61,.171),IVORY)
	box(Vector3(.317,8.362,0),Vector3(.202,.122,3.31),IVORY)
	box(Vector3(.317,9.68,0),Vector3(.29,.39,.29),"ad3929")
	box(Vector3(1.92,6.54,0),Vector3(.36,.739,.36),NAVY)
	box(Vector3(1.92,6.92,0),Vector3(.525,.277,2.09),IVORY)

func route_at(seconds: float) -> Vector2:
	# 뱃머리를 돌리는 양 끝에서 감속한다. 한 바퀴 끝과 시작의 속도도 같다.
	var t := fposmod(seconds,PERIOD)/PERIOD
	var fraction := t-.41*sin(2.*TAU*t)/(2.*TAU)
	return path.sample_baked(path.get_baked_length()*fraction,true)

func sample_time(seconds: float) -> void:
	clock = fposmod(seconds,PERIOD)
	var p := route_at(clock)
	var before := route_at(clock-1.6)
	var after := route_at(clock+1.6)
	var ahead := before.direction_to(after)
	var turn := before.direction_to(p).cross(p.direction_to(after))
	ship.position = Vector3(p.x,.25+.052*sin(TAU*clock/4.),p.y)
	ship.rotation = Vector3(.013*sin(TAU*clock/4.)-.28*turn,-ahead.angle(),.009*sin(TAU*clock/3.28))
	for i in wake.size():
		wake[i] = route_at(clock-1.65*i)
	water.set_shader_parameter("tug",Vector4(p.x,p.y,ahead.x,ahead.y))
	water.set_shader_parameter("tug_wake",wake)

func _process(delta: float) -> void:
	sample_time(clock+delta)
