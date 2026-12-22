extends RefCounted
## N148 서쪽 운동장 출입구. 기존 옹벽의 꺾임을 따라가고 양쪽 문짝은 운동장 안으로 열어 둔다.
const GREEN := "34554a"
const PIPE := "628080"
const POST := "938e80"

static func build(hill: Node3D) -> void:
	var west := PackedVector3Array([Vector3(182.45,23.32,-153.97),Vector3(181.15,23.45,-154.2),
		Vector3(180.4,23.79,-154.4),Vector3(179.62,24.29,-154.56)])
	var east := PackedVector3Array([Vector3(185.82,23.14,-154.56),Vector3(187.18,23.17,-154.96),
		Vector3(188.5,23.29,-155.38),Vector3(190,23.48,-156),Vector3(191.5,23.52,-156.45),
		Vector3(193,23.58,-156.51),Vector3(194.5,23.55,-156.57),Vector3(196,23.49,-156.63),
		Vector3(197.5,23.44,-156.69),Vector3(199,23.4,-156.75),Vector3(200.5,23.4,-156.81),
		Vector3(202,23.41,-156.87)])
	var panels: Array[Transform3D] = []
	wing(hill,west,-1.,panels)
	wing(hill,east,1.,panels)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/LineMesh.gdshader")
	var net := QuadMesh.new()
	net.material = mat
	var batch := MultiMesh.new()
	batch.mesh = net
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.instance_count = panels.size()
	for i in panels.size():
		batch.set_instance_transform(i,panels[i])
	var wire := MultiMeshInstance3D.new()
	wire.multimesh = batch
	wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hill.add_child(wire)
	gate_light(hill)

static func wing(hill: Node3D,path: PackedVector3Array,side: float,panels: Array[Transform3D]) -> void:
	var post := path[0]
	hill.wall_boundary(path)
	hill.porch_pots.append(post)
	var frame := Basis(Vector3.UP,.174)
	hill.piece(post+Vector3.UP*.58,Vector3(.355,1.54,.36),POST,frame)
	hill.piece(post+Vector3.UP*1.365,Vector3(.367,.054,.374),"9d9586",frame)
	hill.piece(post+Vector3.UP*.051,Vector3(.402,.19,.405),"817e74",frame)
	leaf(hill,post,side)
	var high := 4.45 if side<0 else 2.86
	var low := .92 if side<0 else .79
	for i in range(1,path.size()):
		var a := path[i-1]
		var b := path[i]
		var run := b-a
		var axis := run.slide(Vector3.UP).normalized()
		var normal := axis.cross(Vector3.UP)
		var span_m := run.slide(Vector3.UP).length()
		var slope := Basis(run/span_m,Vector3.UP,normal)
		var mid := (a+b)*.5
		hill.piece(mid+Vector3.UP*(low*.5-.25),Vector3(span_m+.018,low+.5,.168),POST,slope)
		hill.piece(mid+Vector3.UP*low,Vector3(span_m-.008,.068,.197),"9d9586",slope)
		if i==1:
			hill.piece(a+Vector3.UP*((high+1.3)*.5),Vector3(.062,high-1.27,.062),PIPE)
		hill.piece(b+Vector3.UP*((high+low)*.5),Vector3(.066,high-low+.086,.066),PIPE)
		hill.piece(b+Vector3.UP*(high+.049),Vector3(.076,.032,.076),"899a93")
		for y: float in [low+.08,high]:
			hill.span(a+Vector3.UP*y,b+Vector3.UP*y,.035,.035,PIPE)
		panels.append(Transform3D(Basis(run,Vector3.UP*(high-low-.08),normal),mid+Vector3.UP*((high+low+.08)*.5)))

static func leaf(hill: Node3D,post: Vector3,side: float) -> void:
	var hinge := post+Vector3(-side*.105,0,-.232)
	var tip := hinge+Vector3(side*.19,0,-1.46)
	hill.wall_boundary(PackedVector3Array([post,hinge,tip]))
	var bottom := .226 if side>0 else .112
	for h: float in [bottom,bottom+.90]:
		hill.span(hinge+Vector3.UP*h,tip+Vector3.UP*h,.048,.046,GREEN)
	for i in 13:
		var center := hinge.lerp(tip,i/12.)+Vector3.UP*(bottom+.45)
		var width := .047 if i==0 or i==12 else .016
		hill.piece(center,Vector3(width,.903,width),GREEN)
	for h: float in [bottom+.095,bottom+.81]:
		hill.piece(hinge+Vector3.UP*h,Vector3(.065,.094,.074),"50645c")
		hill.piece(hinge+Vector3(0,h,.048),Vector3(.047,.049,.102),"454b48")
	hill.piece(tip+Vector3.UP*(bottom+.61),Vector3(.087,.14,.062),"47645a")

static func gate_light(hill: Node3D) -> void:
	# 서쪽 담 바깥에 붙은 전주와 붉은 가로등. 밑동까지 담의 충돌 범위 안에 둔다.
	var pipes := {}
	var pole := Vector3(182.08,23.35,-153.84)
	hill.tube(pipes,pole+Vector3.UP*3.57,.103,7.48,"a29f95")
	for h: float in [2.78,3.06,4.52,6.2]:
		hill.tube(pipes,pole+Vector3.UP*h,.112,.034,"575b54")
	hill.span(pole+Vector3.UP*3.06,pole+Vector3(-.63,3.06,.08),.056,.056,"353b3b")
	hill.span(pole+Vector3.UP*2.78,pole+Vector3(-.56,3.06,.07),.032,.032,"353b3b")
	var lamp := Vector3(181.61,23.408,-153.94)
	var paint := "95584a"
	hill.tube(pipes,lamp+Vector3.UP*1.91,.041,3.86,paint)
	hill.tube(pipes,lamp+Vector3.UP*.34,.084,.94,paint)
	for h: float in [.08,.52,.81]:
		hill.tube(pipes,lamp+Vector3.UP*h,.099,.037,"80483d")
	var cap := lamp+Vector3(-.075,3.93,.52)
	hill.span(lamp+Vector3.UP*3.8,cap,.056,.062,paint)
	hill.span(lamp+Vector3.UP*3.56,lamp+Vector3(-.05,3.89,.35),.027,.032,paint)
	hill.tube(pipes,cap,.198,.064,paint)
	hill.tube(pipes,cap-Vector3.UP*.103,.132,.15,"dcd6bd")
	hill.tube(pipes,cap-Vector3.UP*.19,.083,.038,"784a40")
	hill.finish_tubes(pipes,12)
