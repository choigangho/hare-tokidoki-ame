extends "res://world/districts/station/CycleYard.gd"
## B2317. 지붕 윤곽과 높이는 기존 자료, 자전거 네 대와 사이 통로는 연출.
const START := Vector3(46.29,3.499,2.2)
const FRONT := Vector3(.44777,0,.89415)
const AXIS := Vector3(.89415,0,-.44777)
const POSE := Transform3D(Basis(AXIS,Vector3.UP,FRONT),START)
const AREA := Rect2(41.,-10.,20.,15.)
const POSTS := [Vector2(.45,-.43),Vector2(4.59,-.43),Vector2(8.38,-.43),Vector2(13.79,-.43),
	Vector2(.45,-7.88),Vector2(3.24,-7.88),Vector2(3.24,-4.63),Vector2(8.38,-4.63),Vector2(13.79,-4.63)]
const WALK := [Vector2(5.1,1.64),Vector2(8.,1.55),Vector2(9.67,.96),
	Vector2(10.,-.2),Vector2(10.,-4.77),Vector2(11.21,-6.91),Vector2(12.,-9.14)]
const SLAB := "938e80"

static func at_local(p: Vector2) -> Vector2:
	var d := Vector3(p.x,0,p.y)-START
	return Vector2(d.dot(AXIS),d.dot(FRONT))

static func top(p: Vector2) -> float:
	return START.y-.34*clampf((-p.y-2.48)/2.53,0.,1.)*clampf((p.x-4.)/3.,0.,1.)

static func surface(p: Vector2,ground: float) -> float:
	var q := at_local(p)
	if q.x>=.05 and q.x<=14.15 and q.y>= -5.01 and q.y<0.:
		return top(q)
	if q.x>=8.95 and q.x<=11.12 and q.y>=0. and q.y<=1.46:
		return top(q)-.282*q.y
	return ground

func occupied(p: Vector2) -> bool:
	var q := at_local(p)
	if q.y> -4.72 and q.y< -.31 and absf(q.x-13.79)<.255:
		return true
	for foot: Vector2 in POSTS:
		if q.distance_squared_to(foot)<.315*.315:
			return true
	for i in range(0,bike_edges.size(),2):
		if q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,bike_edges[i],bike_edges[i+1]))<.458*.458:
			return true
	return false

func panel(body: SurfaceTool,x: float,end: float,z: float,back: float) -> void:
	var p := PackedVector3Array()
	for q: Vector2 in [Vector2(x,z),Vector2(end,z),Vector2(end,back),Vector2(x,back)]:
		p.append(Vector3(q.x,top(q)-START.y-.282*maxf(0.,q.y),q.y))
	for i in 4:
		p.append(Vector3(p[i].x,-.79,p[i].z))
	for i in [0,2,1,0,3,2]:
		body.add_vertex(p[i])
	for i in 4:
		var j := (i+1)%4
		for k in [i,j+4,i+4,i,j,j+4]:
			body.add_vertex(p[k])

func fit(outline: Array,cement: Texture2D) -> void:
	transform = POSE
	concrete = cement
	var roof := preload("res://world/districts/station/StationPlatform.gd").new()
	add_child(roof)
	roof.global_transform = Transform3D(Basis.IDENTITY,Vector3.UP*.033)
	roof.ceiling(outline)
	for post: Vector2 in POSTS:
		var p := Vector3(post.x,0,post.y)
		piece(p+Vector3.UP*.907,Vector3(.114,3.22,.114),IRON)
		piece(p+Vector3.UP*(minf(0.,top(post)-START.y)-.177),Vector3(.271,.63,.271),"89877d")
		piece(p+Vector3.UP*2.413,Vector3(.21,.125,.21),RIM)
	piece(Vector3(1.84,2.436,-7.88),Vector3(3.64,.15,.114),IRON)
	for h: float in [.18,.9,1.63]:
		piece(Vector3(13.79,h,-2.53),Vector3(.05,.049,4.2),IRON)
	for j in 27:
		piece(Vector3(13.79,.893,-.61-j*.148),Vector3(.037,1.485,.027),RIM)
	for x: float in [8.96,11.11]:
		span(Vector3(x,.047,0),Vector3(x,-.37,1.46),.074,.095,RIM)
	for z: float in [-.43,-4.63]:
		piece(Vector3(7.1,2.443,z),Vector3(14.16,.154,.105),IRON)
	for i in 12:
		var x := .45+i*1.208
		var length_m := 8.25 if i<3 else 5.
		piece(Vector3(x,2.362,-.5*length_m),Vector3(.092,.106,length_m),RIM)
		if i%3==1:
			piece(Vector3(x,2.286,-2.74),Vector3(.187,.077,1.33),IRON)
			piece(Vector3(x,2.243,-2.74),Vector3(.133,.044,1.22),"e7e3cf")
	bicycles([Vector3(1.78,.01,-1.47),Vector3(3.08,.01,-1.37),
		Vector3(5.68,.01,-1.5),Vector3(6.68,.01,-1.51)],[.12,-.07,.18,.13])
	for j in 8:
		piece(Vector3(.88+j,.003,-1.37),Vector3(.035,.005,1.86),"d4c9a7")
	for x: float in [1.,4.91,7.94,11.78,13.38]:
		piece(Vector3(x,.086,-.275),Vector3(.435,.172,.132),RIM)
	load_type()
	piece(Vector3(10.38,2.138,-.43),Vector3(1.84,.43,.077),IRON)
	letter("駐 輪 場",Vector3(10.38,2.142,-.386),.219,"f2e9cc")
	for x: float in [9.73,11.03]:
		piece(Vector3(x,2.397,-.43),Vector3(.035,.21,.035),IRON)
	var body := SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	body.set_material(part_material(SLAB))
	panel(body,.05,14.15,0.,-2.48)
	panel(body,.05,4.,-2.48,-5.01)
	panel(body,4.,7.,-2.48,-5.01)
	panel(body,7.,14.15,-2.48,-5.01)
	panel(body,8.95,11.12,1.46,0.)
	body.generate_normals()
	var slab := MeshInstance3D.new()
	slab.mesh = body.commit()
	add_child(slab)
	finish_parts()
