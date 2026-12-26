class_name HareSchoolTurn
extends RefCounted
## 학교 앞 갈림길(N098)을 원본 자리로 돌린다. 땅과 집은 tools/world/school_turn.py 가 구울 때 옮기고,
## 게임에서 짓는 돌·난간·풀은 옛 좌표로 지은 뒤 여기서 같은 표로 옮긴다. 높이는 그대로다.
## 이보다 작은 물건은 모양을 두고 자리와 방향만 옮긴다(m).
const SMALL := 1.2
## 제본소(B2232)의 계단 쪽 모서리(동서, 남북)
const TIP := Vector2(171.04,185.03)
static var at := Vector2.ZERO
static var step := 0.
static var size := Vector2i.ZERO
static var shift := PackedFloat32Array()

static func learn(row: Dictionary) -> void:
	at = Vector2(row.at[0],row.at[1])
	step = row.step
	size = Vector2i(row.size[0],row.size[1])
	shift = PackedFloat32Array(row.shift)

static func covers(p: Vector3) -> bool:
	return step>0. and p.x>at.x and -p.z>at.y and p.x<at.x+(size.x-1)*step and -p.z<at.y+(size.y-1)*step

static func moved(p: Vector3) -> Vector3:
	if not covers(p):
		return p
	var u := (p.x-at.x)/step
	var v := (-p.z-at.y)/step
	var i := mini(int(u),size.x-2)
	var j := mini(int(v),size.y-2)
	u -= i
	v -= j
	var k := (i*size.y+j)*2
	var r := k+size.y*2
	return Vector3(p.x+lerpf(lerpf(shift[k],shift[r],u),lerpf(shift[k+2],shift[r+2],u),v),p.y,
		p.z-lerpf(lerpf(shift[k+1],shift[r+1],u),lerpf(shift[k+3],shift[r+3],u),v))

## 새 자리의 점이 옛 좌표로 어디였는지
static func before(p: Vector3) -> Vector3:
	if not covers(p):
		return p
	var old := p
	for i in 14:
		var miss := moved(old)-p
		if absf(miss.x)+absf(miss.z)<.0004:
			break
		old -= miss*.7
	return old

static func path(line: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in line:
		out.append(moved(p))
	return out

## 그 자리가 도는 각만큼의 돌림
static func turn_at(p: Vector3) -> Basis:
	var x := moved(p+Vector3(.05,0,0))-moved(p-Vector3(.05,0,0))
	var z := moved(p+Vector3(0,0,.05))-moved(p-Vector3(0,0,.05))
	return Basis(Vector3.UP,atan2(z.x-x.z,x.x+z.z))

static func rigid(frame: Transform3D,middle: Vector3) -> Transform3D:
	var turn := turn_at(middle)
	return Transform3D(turn*frame.basis,moved(middle)+turn*(frame.origin-middle))

## 다 지은 묶음을 통째로 옮긴다. keep 에 든 이름은 이미 새 자리에 있는 것이다.
static func apply(root: Node3D,keep: Array[String] = []) -> void:
	if step<=0.:
		return
	var zone := AABB(Vector3(at.x,-1000,-at.y-(size.y-1)*step),Vector3((size.x-1)*step,2000,(size.y-1)*step))
	walk(root,Transform3D.IDENTITY,zone,keep)

static func walk(node: Node,above: Transform3D,zone: AABB,keep: Array[String]) -> void:
	if String(node.name) in keep:
		return
	var frame := above
	if node is Node3D:
		var spot := node as Node3D
		frame = spot.transform if spot.top_level else above*spot.transform
		if node is MultiMeshInstance3D:
			sow(node,frame,zone)
		elif node is MeshInstance3D and (node as MeshInstance3D).mesh:
			var it := node as MeshInstance3D
			var bounds := it.mesh.get_aabb()
			var box := frame*bounds
			if box.intersects(zone):
				if box.get_longest_axis_size()<SMALL:
					it.transform = above.affine_inverse()*rigid(frame,box.get_center())
				else:
					it.mesh = bent(it.mesh,frame)
				frame = above*it.transform
		elif (node is Light3D or node is Decal) and covers(frame.origin):
			spot.transform = above.affine_inverse()*rigid(frame,frame.origin)
			frame = above*spot.transform
	for child in node.get_children():
		walk(child,frame,zone,keep)

static func sow(node: MultiMeshInstance3D,frame: Transform3D,zone: AABB) -> void:
	var many := node.multimesh
	if not many or not many.mesh or not many.transform_format==MultiMesh.TRANSFORM_3D or many.instance_count==0:
		return
	if not (frame*many.get_aabb()).intersects(zone):
		return
	var shape := many.mesh.get_aabb()
	var middle := shape.get_center()
	var back := frame.affine_inverse()
	var fresh: MultiMesh
	for i in many.instance_count:
		var one := frame*many.get_instance_transform(i)
		var center := one*middle
		if not covers(center):
			continue
		if not fresh:
			# 같은 묶음을 다른 자리에서도 쓸 수 있어 베껴서 고친다.
			fresh = many.duplicate()
			node.multimesh = fresh
		var out := rigid(one,center)
		if (one*shape).get_longest_axis_size()>=SMALL and not node.get_parent().name.begins_with("SchoolBikes"):
			# 긴 판과 가로대는 양 끝을 옮긴 자리에 맞춘다.
			var place := moved(center)
			var reach := 0.
			for k in 3:
				var half := one.basis[k]*shape.size[k]*.5
				if half.length()>reach:
					reach = half.length()
					place = (moved(center+half)+moved(center-half))*.5
				if half.length()>.0001:
					out.basis[k] = (moved(center+half)-moved(center-half))/shape.size[k]
			out.origin = place-out.basis*middle
		fresh.set_instance_transform(i,back*out)

static func bent(mesh: Mesh,frame: Transform3D) -> Mesh:
	var back := frame.affine_inverse()
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var rows := mesh.surface_get_arrays(s)
		var points: PackedVector3Array = rows[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = rows[Mesh.ARRAY_NORMAL] if rows[Mesh.ARRAY_NORMAL] else PackedVector3Array()
		var tangents: PackedFloat32Array = rows[Mesh.ARRAY_TANGENT] if rows[Mesh.ARRAY_TANGENT] else PackedFloat32Array()
		for i in points.size():
			var p := frame*points[i]
			if not covers(p):
				continue
			points[i] = back*moved(p)
			if normals.is_empty():
				continue
			var turn := back.basis*turn_at(p)*frame.basis
			normals[i] = (turn*normals[i]).normalized()
			if not tangents.is_empty():
				var t := (turn*Vector3(tangents[i*4],tangents[i*4+1],tangents[i*4+2])).normalized()
				tangents[i*4] = t.x
				tangents[i*4+1] = t.y
				tangents[i*4+2] = t.z
		rows[Mesh.ARRAY_VERTEX] = points
		if not normals.is_empty():
			rows[Mesh.ARRAY_NORMAL] = normals
		if not tangents.is_empty():
			rows[Mesh.ARRAY_TANGENT] = tangents
		var kind := Mesh.PRIMITIVE_TRIANGLES
		if mesh is ArrayMesh:
			kind = (mesh as ArrayMesh).surface_get_primitive_type(s)
		out.add_surface_from_arrays(kind,rows)
		out.surface_set_material(s,mesh.surface_get_material(s))
	return out
