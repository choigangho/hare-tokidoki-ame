extends "res://world/buildings/Structure.gd"
## LN147과 신사 뒤 LN028. 진입로 끝과 위층 문이 어긋난 곳은 돌아설 수 있게 넓힌다.
var outline := PackedVector2Array()
var bounds := Rect2()
var cement: Material

func floor_at(at: Vector2,feet: float,ground: float) -> float:
	if absf(feet-position.y)>.3 or not bounds.has_point(at):
		return ground
	if not Geometry2D.is_point_in_polygon(at,outline):
		return ground
	var d := (Vector3(at.x,position.y,at.y)-position).dot(basis.z)
	return position.y if d>=.32 else -INF

func slab() -> void:
	var top := PackedVector3Array()
	for pt in outline:
		top.append(to_local(Vector3(pt.x,position.y,pt.y)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var drop := Vector3.DOWN*.21
	var ids := Geometry2D.triangulate_polygon(outline)
	for i in range(0,ids.size(),3):
		var a := top[ids[i]]
		var b := top[ids[i+1]]
		var c := top[ids[i+2]]
		for p: Vector3 in [a,b,c,c+drop,b+drop,a+drop]:
			st.add_vertex(p)
	for i in top.size():
		var a := top[i-1]
		var b := top[i]
		for p: Vector3 in [b,a,a+drop,b,a+drop,b+drop]:
			st.add_vertex(p)
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = cement
	add_child(node)

func build(west: bool,mat: Material) -> void:
	cement = mat
	var out := Vector3(-.8325,0,.554) if west else Vector3(.8412,0,-.5407)
	out = out.normalized()
	basis = Basis(Vector3.UP.cross(out),Vector3.UP,out)
	position = Vector3(95.1615,75.629,-206.1837) if west else Vector3(283.5349,36.679,-265.2514)
	# 설계 좌표. 서쪽은 기존 다리 위를 덮고 동쪽은 계단 위 평지에서 끝낸다.
	var rim := [[92.51,207.23],[93.58,206.665],[94.90,205.123],[95.64,205.573],
		[94.58,207.146],[94.54,207.535],[94.165,207.631],[93.043,208.116],[92.55,208.01]] if west else [
		[284.042,264.388],[285.227,265.16],[284.315,267.227],[283.081,267.313],[282.795,265.828]]
	for row: Array in rim:
		outline.append(Vector2(row[0],-row[1]))
	if Geometry2D.is_polygon_clockwise(outline):
		outline.reverse()
	bounds = Rect2(outline[0],Vector2.ZERO)
	for pt in outline:
		bounds = bounds.expand(pt)
	slab()
	var steel := "485854"
	for x: float in [-.53,.49]:
		var depth := (.87 if x>0 else 1.06) if west else (1.52 if x>0 else 1.34)
		piece(Vector3(x,-.261,depth*.48),Vector3(.089,.112,depth),steel)
		piece(Vector3(x,-.512,-.014),Vector3(.14,.77,.104),steel)
		span(Vector3(x,-.83,.016),Vector3(x,-.30,.72*depth),.066,.064,steel)
	# 2층 벽 고정부에서 처마를 받치고 문 여닫는 높이는 비운다.
	var w := 1.58 if west else 1.98
	var enamel := "45706a" if west else "72503b"
	piece(Vector3(0,2.295,.305),Vector3(w,.077,.783),enamel,Basis(Vector3.RIGHT,.14))
	piece(Vector3(0,2.207,.686),Vector3(w+.023,.11,.042),steel)
	for sign_x: float in [-1.,1.]:
		var x := sign_x*(w*.5-.11)
		if not west and sign_x>0.:
			x = .49
		piece(Vector3(x,2.223,.277),Vector3(.055,.066,.653),steel)
		span(Vector3(x,1.955,-.023),Vector3(x,2.194,.518),.041,.04,steel)
	piece(Vector3(0,2.198,.216),Vector3(.29,.098,.126),"e6ddc6")
	for i in 9:
		piece(Vector3(0,.006,.15+i*.041),Vector3(.75,.012,.037),enamel)
	if not west:
		# 미닫이 옆 벽이 먼저 끝나는 31 cm는 난간 끝을 꺾어 닫는다.
		for h: float in [.126,.87]:
			span(Vector3(.897,h,-.222),Vector3(.55,h,-.222),.044,.04,steel if h<.2 else "795743")
		for x: float in [.684,.791]:
			piece(Vector3(x,.49,-.222),Vector3(.017,.74,.017),steel)
		var pot := MeshInstance3D.new()
		pot.mesh = preload("res://world/buildings/Border.gd").new().build(true)
		pot.position = Vector3(.785,.013,.051)
		pot.scale = Vector3.ONE*.68
		pot.visibility_range_end = 48.
		add_child(pot)
	finish_parts()
