extends "res://world/buildings/Structure.gd"
## 서쪽 차도에서 그네 뒤로 돌아 벤치에 닿는다. 차도는 지도의 직선 구간, 산책길은 연출.
const MOUTH := Vector3(-28.49,2.565,1.63)
const ROAD := Vector3(-.5336,0,.8457)
const SIDE := Vector3(.8457,0,.5336)
const FRAME := Basis(SIDE,Vector3.UP,ROAD)
const AREA := Rect2(-34,-10,29,18)
const TAP := Vector3(-19.58,2.822,5.527)
const WALK := [MOUTH,Vector3(-26.335,2.59,2.99),Vector3(-26.14,2.689,3.114),Vector3(-25.8,2.704,3.3),
	Vector3(-24.6,2.719,3.56),Vector3(-23,2.738,3.92),Vector3(-21.4,2.795,4.04),
	Vector3(-19.7,2.837,3.91),Vector3(-18,2.82,3.58),Vector3(-16,2.837,3.02),
	Vector3(-14.3,2.85,2.65),Vector3(-12.6,2.849,2.48),Vector3(-11,2.844,2.46),
	Vector3(-9.5,2.841,2.62),Vector3(-8.3,2.846,2.96),Vector3(-7.1,2.85,3.55),Vector3(-6.,2.832,4.)]
const PAVERS := ["b9a487","b39f83","bda98e","b2997a"]
const GREEN := "486b60"
var stone: Texture2D
var paving_tools: Array[SurfaceTool] = []

static func floor_at(at: Vector2,ground: float) -> float:
	var local := FRAME.transposed()*(Vector3(at.x,0,at.y)-MOUTH)
	if local.z>= -10. and local.z<=3.22 and absf(local.x)<2.67:
		ground = MOUTH.y-local.z*.006
	if absf(at.x-TAP.x)<.79 and at.y>4.44 and at.y<5.14:
		return TAP.y+.026
	if at.y<1. or at.y>5.13:
		return ground
	var best := .86
	for i in range(1,WALK.size()):
		var a: Vector3 = WALK[i-1]
		var b: Vector3 = WALK[i]
		if at.x<a.x-1. or at.x>b.x+1.:
			continue
		var v := Vector2(b.x-a.x,b.z-a.z)
		var d := at-Vector2(a.x,a.z)
		var t := clampf(d.dot(v)/v.length_squared(),0.,1.)
		var gap := (d-v*t).length_squared()
		if gap<best:
			best = gap
			ground = lerpf(a.y,b.y,t)
	return ground

static func blocked(at: Vector2) -> bool:
	var local := FRAME.transposed()*(Vector3(at.x,0,at.y)-MOUTH)
	if absf(local.x)<2.95 and local.z>2.96 and local.z<4.37:
		return true
	if absf(local.x-2.78)<.27 and ((local.z> -9.6 and local.z< -1.03) or (local.z>1.03 and local.z<3.21)):
		return true
	var d := (at-Vector2(TAP.x,TAP.z)).abs()
	return d.x<.814 and d.y<.624

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint) as StandardMaterial3D
	if stone and (tint in PAVERS or tint=="a39b8a"):
		mat.albedo_texture = stone
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.albedo_color *= Color(1.28,1.28,1.28)
	return mat

func build(concrete: Texture2D) -> Array:
	stone = concrete
	var plants := []
	var tubes := {}
	for tint: String in PAVERS:
		var slab := SurfaceTool.new()
		slab.begin(Mesh.PRIMITIVE_TRIANGLES)
		slab.set_material(part_material(tint))
		paving_tools.append(slab)
	var prev := Vector3.ZERO
	for i in WALK.size():
		var p: Vector3 = WALK[i]
		var u: Vector3 = (p-WALK[maxi(i-1,0)]).cross(Vector3.UP).normalized()
		var v: Vector3 = (WALK[mini(i+1,WALK.size()-1)]-p).cross(Vector3.UP).normalized()
		var side := ROAD if i<=2 else (u+v)/(1.+u.dot(v))
		if i>1:
			paving(WALK[i-1],p,prev,side,i)
		prev = side
		if i>=3 and i<14 and i not in [7,8]:
			var root := p+side*(1.16 if i%3 else -1.18)-Vector3.UP*.064
			plants.append(["sedge",root.x,root.y,root.z,.78+.21*sin(i),i*2.])
	var street := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	for slab in paving_tools:
		slab.commit(mesh)
	paving_tools.clear()
	street.mesh = mesh
	add_child(street)
	# 공원 울타리는 산책길 양쪽에서 멈춘다.
	for interval: Vector2 in [Vector2(-9.35,-1.3),Vector2(1.3,3.18)]:
		var count := ceili((interval.y-interval.x)/1.71)
		var start := MOUTH+SIDE*2.78
		for j in count+1:
			var t := lerpf(interval.x,interval.y,float(j)/count)
			var foot := start+ROAD*t-Vector3.UP*(t*.006)
			tube(tubes,foot+Vector3.UP*.331,.042,.899,GREEN)
			tube(tubes,foot+Vector3.UP*.077,.087,.215,"a39b8a")
			tube(tubes,foot+Vector3.UP*.778,.047,.031,"c1b494")
		for h: float in [.331,.712]:
			span(start+ROAD*interval.x+Vector3.UP*(h-interval.x*.006),start+ROAD*interval.y+Vector3.UP*(h-interval.y*.006),.043,.045,GREEN)
	var bed := MOUTH+ROAD*3.67-Vector3.UP*.02
	piece(bed,Vector3(5.52,.688,1.04),"a39b8a",FRAME)
	piece(bed+Vector3.UP*.355,Vector3(5.34,.038,.86),"645039",FRAME)
	for j in 16:
		var root := bed+SIDE*(j-7.5)*.332+Vector3.UP*.361
		plants.append(["ajisai" if j%5<3 else "sedge",root.x,root.y,root.z,1.+.217*sin(j*3.4),j*1.7])
		if j%2:
			root += ROAD*1.22-Vector3.UP*.39
			plants.append(["shrub",root.x,root.y,root.z,1.35+.25*sin(j),j*2.1])
	for j in 20:
		var x := -22.35+j*.288
		var z := 6.23+.24*sin(j*.43)
		plants.append(["ajisai" if j in [2,3,4,12,13,14,15] else "meadow",x,2.765,z,.81+.17*sin(j*2.1),j*.83])
	basin(tubes)
	finish_tubes(tubes)
	finish_parts()
	return plants

func paving(a: Vector3,b: Vector3,u: Vector3,v: Vector3,index: int) -> void:
	var count := ceili(a.distance_to(b)/.43)
	for j in count:
		var t := (j+.5)/count
		var side := u.lerp(v,t)
		for k in range(-2,3):
			var offset := k*.328
			var along := (b-a+(v-u)*offset)/count
			var axes := Basis(along.normalized(),Vector3.UP,side)
			var mid := a.lerp(b,t)+side*offset
			var slab := paving_tools[(j*3+k+index*5)%4]
			var dt := (.5-.003/along.length())/count
			var left := a.lerp(b,t-dt)
			var right := a.lerp(b,t+dt)
			var start := u.lerp(v,t-dt)
			var end := u.lerp(v,t+dt)
			var p := left+start*(offset-.161)
			var q := left+start*(offset+.161)
			var r := right+end*(offset-.161)
			var s := right+end*(offset+.161)
			slab.set_normal(side.cross(along).normalized())
			for at: Vector3 in [p,r,q,q,r,s]:
				slab.add_vertex(at)
			piece(mid-Vector3.UP*.048,Vector3(along.length()+.068,.074,.34),"776853",axes)

func basin(tubes: Dictionary) -> void:
	piece(TAP-Vector3.UP*.075,Vector3(1.27,.214,.827),"a39b8a")
	piece(TAP+Vector3.UP*.418,Vector3(.98,.79,.584),GREEN)
	for i in range(-2,3):
		piece(TAP+Vector3(i*.316,-.031,-.728),Vector3(.308,.114,.73),"a39b8a")
	for j in 8:
		for i in range(-5,6):
			var tint: String = ["648884","709596","50777a","678e89"][(i*i+j*7+i*j)%4]
			piece(TAP+Vector3(i*.088,.108+j*.094,-.296),Vector3(.085,.09,.018),tint)
		for side: float in [-1.,1.]:
			for k in 6:
				piece(TAP+Vector3(side*.495,.108+j*.094,(k-2.5)*.097),Vector3(.019,.09,.093),"648884" if (k+j)%3 else "709596")
	piece(TAP+Vector3.UP*.816,Vector3(1.067,.088,.665),"a39b8a")
	piece(TAP+Vector3.UP*.861,Vector3(.925,.014,.531),"656965")
	for side: float in [-1.,1.]:
		piece(TAP+Vector3(.497*side,.896,0),Vector3(.072,.091,.664),"a39b8a")
		piece(TAP+Vector3(0,.896,.299*side),Vector3(.93,.091,.067),"a39b8a")
	var tap := TAP+Vector3(.31,1.031,.134)
	tube(tubes,tap,.034,.34,"a9b5b1")
	tube(tubes,tap+Vector3(-.091,.101,0),.021,.216,"cad0c9",PI*.5)
	tube(tubes,tap+Vector3(-.188,.079,0),.024,.069,"a9b5b1")
	tube(tubes,tap+Vector3(0,.177,0),.072,.029,"729eaa")
	tube(tubes,TAP+Vector3(-.16,.871,0),.078,.01,"282e2c")
	for j in range(-2,3):
		piece(TAP+Vector3(-.16+j*.026,.878,0),Vector3(.009,.006,.137),"adb4ac")
