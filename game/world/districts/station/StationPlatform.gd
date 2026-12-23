extends "res://world/buildings/Structure.gd"
## 역 건너편 배경 승강장. B2325 지붕 아래, 본선과 측선 사이의 곡선을 따른다.
const EDGE := "aaa79c"
const BEAM := "c1b49d"
const LIGHT := "e1dfce"
const FLOOR := 4.27
const ROOF := 7.69
const AXIS := [Vector3(107.,FLOOR,-12.31),Vector3(100.,FLOOR,-8.5),
	Vector3(90.,FLOOR,-3.07),Vector3(80.,FLOOR,2.31),Vector3(70.,FLOOR,7.56),
	Vector3(60.,FLOOR,12.72),Vector3(50.,FLOOR,17.71),Vector3(40.,FLOOR,22.61),
	Vector3(30.,FLOOR,27.41),Vector3(20.,FLOOR,32.1),Vector3(15.,FLOOR,34.35)]
static func under_roof(p: Vector3) -> bool:
	if p.x<10. or p.x>112. or p.y>3.2:
		return false
	var at := Vector3(p.x,FLOOR,p.z)
	for i in range(1,AXIS.size()):
		if Geometry3D.get_closest_point_to_segment(at,AXIS[i-1],AXIS[i]).distance_squared_to(at)<17.64:
			return true
	return false

# 지형에 구워진 지붕은 위에서만 보인다. 같은 윤곽으로 아래 면을 닫는다.
func fit_canopy(outline: Array,underside: float) -> void:
	# 윤곽은 월드 좌표다. 들보 위 합판을 기존 지붕 밑면에서 2 cm 내린다.
	global_transform = Transform3D(Basis.IDENTITY,Vector3.UP*(underside+.024-ROOF))
	ceiling(outline)
	finish_parts()

func ceiling(outline: Array) -> void:
	var polygon := PackedVector2Array()
	for i in outline.size()-1:
		polygon.append(Vector2(outline[i][0],-outline[i][1]))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# x,z 평면에서 아래쪽이 앞면이 되도록 삼각형 순서를 뒤집는다.
	var indices := Geometry2D.triangulate_polygon(polygon)
	indices.reverse()
	for j in indices:
		surface.set_normal(Vector3.DOWN)
		surface.add_vertex(Vector3(polygon[j].x,ROOF-.044,polygon[j].y))
	var lid := MeshInstance3D.new()
	lid.mesh = surface.commit()
	var mat := part_material("bdbfb4") as StandardMaterial3D
	lid.material_override = mat
	add_child(lid)
	for i in polygon.size():
		var a := Vector3(polygon[i-1].x,ROOF,polygon[i-1].y)
		var b := Vector3(polygon[i].x,ROOF,polygon[i].y)
		span(a,b,.14,.18,BEAM)
		span(a+Vector3.UP*.07,b+Vector3.UP*.07,.164,.041,LIGHT)

func build(world: Dictionary) -> void:
	# 지붕 동쪽은 선로가 모이므로 끝으로 갈수록 폭을 줄인다.
	var start: Vector3 = AXIS[0]
	var along := start.direction_to(Vector3(119.,FLOOR,-18.84))
	var normal := along.cross(Vector3.UP)
	for k in 14:
		var a := start+along*k
		var w := 5.28-.10*k
		span(a-Vector3.UP*.62,a+along-Vector3.UP*.62,w,1.24,"a6a397" if k%3 else "969383")
		span(a-Vector3.UP*.065,a+along-Vector3.UP*.065,w+.12,.13,LIGHT)
		for side: float in [-1.,1.]:
			var lip := a+normal*side*w*.5-Vector3.UP*.25
			span(lip,lip+along,.044,.23,"c0bcb2")
			for j in 3:
				var stain := lip+along*(.16+j*.32)+normal*.028*side-Vector3.UP*.22
				var drop := .23+.32*absf(sin(k*1.8+j*2.3))
				piece(stain-Vector3.UP*(drop*.5-.1),Vector3(.074,drop,.02),"938f87",Basis(along,Vector3.UP,normal))
			var stripe := a+normal*side*(w*.5-.39)+Vector3.UP*.008
			span(stripe,stripe+along,.19,.014,"b8a66a")
	for canopy: Dictionary in world.canopies:
		if canopy.id=="B2325":
			ceiling(canopy.poly)
			break
	for i in range(1,AXIS.size()):
		var a: Vector3 = AXIS[i-1]
		var b: Vector3 = AXIS[i]
		var axis := a.direction_to(b)
		var side := axis.cross(Vector3.UP)
		var basis_deck := Basis(axis,Vector3.UP,side)
		# 역 북쪽 길에서 보이는 밝은 처마와 승강장 끝의 보강재.
		var ridge := (a+b)*.5+Vector3.UP*(ROOF-FLOOR)
		for j in 13:
			piece(ridge+side*(j-6)*.5-Vector3.UP*.084,Vector3(a.distance_to(b),.078,.052),BEAM,basis_deck)
		for sign_z: float in [-1.,1.]:
			piece(ridge+side*3.27*sign_z,Vector3(a.distance_to(b)+.08,.21,.14),"e3d7c3",basis_deck)
		span(a-Vector3.UP*.62,b-Vector3.UP*.62,5.74,1.24,"b3afa4")
		if i>1:
			piece(a-Vector3.UP*.63,Vector3(.26,1.24,5.74),"817f76",basis_deck)
		for sign_side: float in [-1.,1.]:
			var offset := side*sign_side
			span(a+offset*2.87-Vector3.UP*.09,b+offset*2.87-Vector3.UP*.09,.24,.19,EDGE)
			span(a+offset*2.42+Vector3.UP*.013,b+offset*2.42+Vector3.UP*.013,.26,.023,"cca14c")
		for j in 2:
			var p := a.lerp(b,.15+.5*j)
			var top := p+Vector3.UP*(ROOF-FLOOR-.07)
			piece((top+p)*.5,Vector3(.21,top.y-p.y,.22),BEAM,basis_deck)
			piece(p+Vector3.UP*.19,Vector3(.29,.38,.32),EDGE,basis_deck)
			span(top-side*3.28,top+side*3.28,.114,.15,BEAM)
			for sign_side: float in [-1.,1.]:
				span(top-Vector3.UP*.66,top+side*sign_side*1.45,.076,.08,BEAM)
		var center := a.lerp(b,.40)
		if i%3==1:
			piece(center+Vector3.UP*1.45,Vector3(2.48,.67,.10),LIGHT,basis_deck)
			piece(center+Vector3.UP*1.29,Vector3(2.49,.095,.12),"33706e",basis_deck)
			for sign_x: float in [-1.,1.]:
				piece(center+axis*sign_x+Vector3.UP*1.61,Vector3(.05,1.14,.05),BEAM,basis_deck)
		elif i%3==2:
			for j in 4:
				var seat := center+axis*(j-1.5)*.54
				piece(seat+Vector3.UP*.43,Vector3(.51,.10,.98),"668d91",basis_deck)
				piece(seat+Vector3.UP*.66,Vector3(.51,.45,.11),"597e84",basis_deck)
				piece(seat+Vector3.UP*.19,Vector3(.12,.38,.63),BEAM,basis_deck)
	finish_parts()
