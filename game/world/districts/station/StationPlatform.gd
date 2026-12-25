extends "res://world/buildings/Structure.gd"
## 역 건너편 배경 승강장. B2325 지붕 아래, 본선과 측선 사이의 곡선을 따른다.
const EDGE := "aaa79c"
const BEAM := "c1b49d"
const LIGHT := "e1dfce"
const IVORY := "d8cfb4"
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
	var mat := part_material("cfc5a4") as StandardMaterial3D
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
		# 낮은 자리마다 때가 밴 짙은 아스팔트
		span(a+Vector3.UP*.004,b+Vector3.UP*.004,3.72,.016,"5b5a58")
		if i>1:
			piece(a-Vector3.UP*.63,Vector3(.26,1.24,5.74),"817f76",basis_deck)
		for sign_side: float in [-1.,1.]:
			var offset := side*sign_side
			span(a+offset*2.87-Vector3.UP*.09,b+offset*2.87-Vector3.UP*.09,.24,.19,EDGE)
			# N380. 노란 점자 띠와 바깥쪽 콘크리트 판
			span(a+offset*2.06+Vector3.UP*.013,b+offset*2.06+Vector3.UP*.013,.32,.023,"cca14c")
			var slabs := roundi(a.distance_to(b)/.62)
			for j in slabs:
				var q := a.lerp(b,(j+.5)/slabs)+offset*2.58+Vector3.UP*.010
				piece(q,Vector3(a.distance_to(b)/slabs-.018,.022,.66),["a5a5a0","b0afa9","9b9b97"][(j*5+i)%3],basis_deck)
				for m in 5:
					piece(q+offset*.02+axis*(m-2)*.095+Vector3.UP*.012,Vector3(.030,.004,.36),"4f504e",basis_deck)
		for j in 2:
			var p := a.lerp(b,.15+.5*j)
			var top := p+Vector3.UP*(ROOF-FLOOR-.07)
			# 상아색 철기둥과 양쪽으로 뻗은 굵은 보. 만나는 자리에 리벳 박은 덧판을 댄다.
			piece((top+p)*.5,Vector3(.24,top.y-p.y,.26),IVORY,basis_deck)
			piece(p+Vector3.UP*.05,Vector3(.42,.10,.44),"55544f",basis_deck)
			for sign_side: float in [-1.,1.]:
				span(top-Vector3.UP*.20,top+side*sign_side*3.24-Vector3.UP*.02,.16,.24,IVORY)
				var plate := top+side*sign_side*.46-Vector3.UP*.30
				piece(plate,Vector3(.19,.44,.72),IVORY,basis_deck)
				for m in 12:
					var q := plate+side*(((m%4)-1.5)*.17)+Vector3.UP*((m/4-1)*.15)
					for face: float in [-1.,1.]:
						piece(q+axis*face*.10,Vector3(.018,.034,.034),"f0ead8",basis_deck)
				# 기둥을 잇는 세로보와 빗물관
				if j==0:
					span(top+side*sign_side*1.62-Vector3.UP*.16,top+side*sign_side*1.62+axis*a.distance_to(b)-Vector3.UP*.16,.11,.16,IVORY)
			if j==0:
				span(top+side*.62-Vector3.UP*.30,top+side*.62+axis*a.distance_to(b)-Vector3.UP*.30,.20,.20,"3b3d3e")
		var center := a.lerp(b,.40)
		if i%3==1:
			piece(center+Vector3.UP*1.45,Vector3(2.48,.67,.10),LIGHT,basis_deck)
			piece(center+Vector3.UP*1.29,Vector3(2.49,.095,.12),"33706e",basis_deck)
			for sign_x: float in [-1.,1.]:
				piece(center+axis*sign_x+Vector3.UP*1.61,Vector3(.05,1.14,.05),BEAM,basis_deck)
		elif i%3==2:
			# 등받이가 낮은 회색 걸상 네 자리. 검은 쇠 다리에 얹혔다.
			for j in 4:
				var seat := center+axis*(j-1.5)*.52
				piece(seat+Vector3.UP*.42,Vector3(.46,.05,.42),"b6b7b4",basis_deck)
				piece(seat+Vector3.UP*.66-side*.22,Vector3(.46,.36,.05),"c3c4c1",basis_deck*Basis(Vector3.RIGHT,-.18))
				piece(seat+Vector3.UP*.63-side*.27,Vector3(.05,.44,.03),"232425",basis_deck)
			piece(center+Vector3.UP*.36,Vector3(2.1,.05,.06),"232425",basis_deck)
			for sign_x: float in [-1.,1.]:
				piece(center+axis*sign_x*.82+Vector3.UP*.18,Vector3(.05,.34,.05),"232425",basis_deck)
				piece(center+axis*sign_x*.82+Vector3.UP*.02,Vector3(.06,.04,.50),"232425",basis_deck)
	# 북쪽 선로 쪽 처마에 매단 승강장 번호
	var sign_axis: Vector3 = AXIS[1].direction_to(AXIS[2])
	var sign_side := sign_axis.cross(Vector3.UP)
	if sign_side.z>0.:
		sign_side = -sign_side
	var plaque: Vector3 = AXIS[1]+sign_side*3.05+Vector3.UP*2.72
	var turned := Basis(sign_axis,Vector3.UP,sign_axis.cross(Vector3.UP))
	piece(plaque,Vector3(.44,.62,.20),"d9d6c9",turned)
	piece(plaque+Vector3.UP*.47,Vector3(.03,.36,.03),"6c6a62",turned)
	finish_parts()
