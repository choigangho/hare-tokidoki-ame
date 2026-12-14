class_name Quay12 extends "res://Structure12.gd"
## 상점길 끝 물가. +X는 해안도로 방향, +Z는 바다 쪽.
const IRON := "405453"
const TOP := "8e9586"
const WHITE := "f2e7cd"
const BLUE := "29606d"
const ORANGE := "db562c"
const RUBBER := "262f32"
var boat := Node3D.new()
var berth := Vector3.ZERO
var elapsed := 0.
var moorings: Array[MeshInstance3D] = []
var anchors := PackedVector3Array()
var cleats := PackedVector3Array()

func build(data: Dictionary) -> void:
	position = Vector3(data.center[0],data.height,-float(data.center[1]))
	rotation.y = data.angle
	if data.has("stop"):
		var stop := preload("res://Stop12.gd").new()
		stop.name = "Stop"
		add_child(stop)
		stop.build(data.stop)
	var half := float(data.half)-.106
	var shore := float(data.end)-.115
	var road := float(data.start)+.115
	barrier(Vector3(-half,0,shore),Vector3(half,0,shore),true)
	for sign_x: float in [-1,1]:
		var start := Vector3(sign_x*half,0,road)
		barrier(start,Vector3(sign_x*half,0,shore),true)
		barrier(start,Vector3(sign_x*2.6,0,road),false)
	for x: float in data.lamps:
		lamp(Vector3(x,0,data.lamp_depth))
	for x: float in [-12.,4.,15.5]:
		ring(Vector3(x,.84,shore-.107))
	for x: float in [-15,-8,-4,0,4,8,12,16]:
		piece(Vector3(x,-1.08,shore+.18),Vector3(.29,2.16,.23),RUBBER)
	finish_parts()
	berth = Vector3(2.4,.25-data.height,shore+2.05)
	add_child(boat)
	boat.position = berth
	skiff()
	for i in range(2):
		var point := Vector3([-3.8,8.15][i],.18,shore+.236)
		anchors.append(point)
		cleats.append(Vector3([-3.62,3.68][i],.79 if i==0 else 1.,-.48))
		piece(point-Vector3.UP*.07,Vector3(.245,.27,.222),IRON)
		piece(point+Vector3.UP*.068,Vector3(.414,.06,.242),RUBBER)
		for j in range(4):
			var rope := MeshInstance3D.new()
			var cord := CylinderMesh.new()
			cord.radial_segments = 6
			cord.rings = 1
			cord.material = part_material("9b8157")
			rope.mesh = cord
			rope.visibility_range_end = 64.
			moorings.append(rope)
			add_child(rope)
	finish_parts()
	_process(0.)

func barrier(a: Vector3,b: Vector3,water: bool) -> void:
	var steps := ceili(a.distance_to(b)/1.84)
	var up := Vector3.UP
	var high := 1.035 if water else .82
	for i in range(steps+1):
		var foot := a.lerp(b,float(i)/steps)
		piece(foot+up*high*.52,Vector3(.071,high,.071),IRON)
		piece(foot+up*.151,Vector3(.129,.073,.129),TOP)
		if water and i<steps:
			for k in range(1,12):
				var at := a.lerp(b,(i+float(k)/12)/steps)
				piece(at+up*.62,Vector3(.017,.757,.017),IRON)
	for h: float in [.248,high]:
		span(a+up*h,b+up*h,.064,.052,TOP if h==high else IRON)
	if not water:
		span(a+up*.53,b+up*.53,.038,.035,IRON)

func ring(at: Vector3) -> void:
	piece(at+Vector3.BACK*.055,Vector3(.78,.54,.055),IRON)
	for j in range(32):
		var a := Vector3.RIGHT.rotated(Vector3.BACK,j*TAU/32)
		var b := Vector3.RIGHT.rotated(Vector3.BACK,(j+1)*TAU/32)
		var color := WHITE if j%8<2 else ORANGE
		piece(at+(a+b)*.158,Vector3(.116,.075,.106),color,Basis(Vector3.BACK,(j+.5)*TAU/32))

func lamp(at: Vector3) -> void:
	piece(at+Vector3.UP*.285,Vector3(.24,.59,.24),IRON)
	piece(at+Vector3.UP*2.22,Vector3(.102,4.44,.102),IRON)
	var top := at+Vector3.UP*4.31
	span(top,top+Vector3.BACK*.83,.071,.071,IRON)
	span(top-Vector3.UP*.46,top+Vector3.BACK*.47,.047,.047,IRON)
	top += Vector3.BACK*.797
	piece(top,Vector3(.49,.109,.49),IRON)
	piece(top-Vector3.UP*.15,Vector3(.29,.224,.29),"ffe8b9")
	piece(top-Vector3.UP*.278,Vector3(.332,.043,.332),IRON)

func panel(mesh: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: String) -> void:
	mesh.set_color(Color(color))
	mesh.set_normal((b-a).cross(c-a).normalized())
	for pt: Vector3 in [a,c,b,a,d,c]:
		mesh.add_vertex(pt)

func skiff() -> void:
	# 배의 단면을 선미부터 뱃머리까지 이어 옆구리와 안쪽 턱을 함께 만든다.
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := PackedVector3Array()
	for section: Vector3 in [Vector3(-4,.91,.75),Vector3(-2.8,1.13,.71),Vector3(-1,1.21,.68),
			Vector3(1,1.18,.71),Vector3(2.4,.99,.804),Vector3(3.52,.62,.948),Vector3(4.47,.05,1.15)]:
		var x := section.x
		var w := section.y
		var h := section.z
		var row := PackedVector3Array()
		for s: float in [-1.,1.]:
			row.append_array([Vector3(x,-.36,s*w*.63),Vector3(x,.135,s*w*.83),Vector3(x,h-.077,s*w),
				Vector3(x,h,s*w),Vector3(x,h,s*w*.893),Vector3(x,.45,s*w*.814)])
		if last.size():
			for j in [0,6]:
				for i in range(5):
					var k: int = j+i
					panel(shell,last[k],row[k],row[k+1],last[k+1],[BLUE,WHITE,RUBBER,WHITE,"b5c1ae"][i])
			panel(shell,last[5],last[11],row[11],row[5],"758f8d")
		if x==-4. or x>4.:
			panel(shell,row[0],row[6],row[9],row[3],WHITE)
		last = row
	var body := MeshInstance3D.new()
	body.mesh = shell.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	body.material_override = mat
	boat.add_child(body)
	var cabin := preload("res://Structure12.gd").new()
	boat.add_child(cabin)
	cabin.piece(Vector3(.43,.932,0),Vector3(2.12,.98,1.56),WHITE)
	cabin.piece(Vector3(.43,1.797,0),Vector3(1.88,.801,1.456),"29424a")
	for s: float in [-1,1]:
		for x: float in [-.5,.16,.771,1.362]:
			cabin.piece(Vector3(x,1.824,s*.729),Vector3(.064,.835,.058),WHITE)
		cabin.piece(Vector3(.42,1.38,s*.785),Vector3(2.235,.072,.104),BLUE)
		for x: float in [-3.62,3.68]:
			cabin.piece(Vector3(x,.607 if x<0 else .731,s*.48),Vector3(.16,.412 if x<0 else .59,.144),IRON)
	for i in range(4):
		cabin.piece(Vector3(-3.26+.53*i,.62,.15),Vector3(.506,.345,1.36),"407787" if i%2==0 else BLUE)
	cabin.piece(Vector3(.31,2.22,0),Vector3(2.654,.133,1.86),WHITE)
	cabin.piece(Vector3(.32,2.311,0),Vector3(2.686,.059,1.88),BLUE)
	cabin.piece(Vector3(.45,3.44,0),Vector3(.064,2.315,.064),WHITE)
	cabin.piece(Vector3(.45,3.46,0),Vector3(.054,.052,1.24),IRON)
	cabin.piece(Vector3(.45,4.62,0),Vector3(.109,.11,.107),ORANGE)
	cabin.span(Vector3(-.66,2.34,0),Vector3(.44,4.36,0),.018,.018,RUBBER)
	cabin.span(Vector3(1.55,2.34,0),Vector3(.47,4.36,0),.018,.018,RUBBER)
	cabin.finish_parts()

func _process(delta: float) -> void:
	elapsed += delta
	boat.position.y = berth.y+.047*sin(elapsed*1.48)+.019*sin(elapsed*2.3)
	boat.rotation = Vector3(.023*sin(elapsed*1.81),0,.009*sin(elapsed*1.04))
	for i in range(2):
		var last := anchors[i]
		for j in range(4):
			var t := (j+1)*.25
			var end := anchors[i].lerp(boat.transform*cleats[i],t)-Vector3.UP*.68*t*(1.-t)
			var axis := last.direction_to(end)
			var right := axis.cross(Vector3.UP).normalized()
			moorings[i*4+j].transform = Transform3D(Basis(right*.015,axis*last.distance_to(end)*.5,
				right.cross(axis)*.015),(last+end)*.5)
			last = end
