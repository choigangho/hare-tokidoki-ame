class_name HareBare
## 색만 칠한 면을 찾는다. 무늬 그림도 요철도 없는 재질을 모두 훑어, 조각과 색마다 넓이와 가까운 거리를 적는다.
## Live.gd 의 bare 명령이나 save(뿌리 노드, 눈 자리, 파일) 로 부른다. 넓은 것부터 적힌다.
## 넓이는 상자와 관이면 겉넓이, 나머지는 삼각형을 더한 값이다(㎡). reach 보다 먼 것은 뺀다.

## 재질의 종류. 무늬가 있으면 빈 글자.
static func kind(mat: Material) -> String:
	if not mat:
		return "재질 없음"
	if mat is StandardMaterial3D:
		if mat.albedo_texture or mat.normal_enabled and mat.normal_texture:
			return ""
		if mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:
			return "비치는 색"
		if mat.emission_enabled or mat.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED:
			return "빛나는 색"
		return "색"
	if mat is ShaderMaterial and mat.shader:
		var code: String = mat.shader.code
		if code.contains("uniform vec4 tint : source_color") and code.contains("vertex_tint"):
			if code.contains("#define SKIN"):
				return ""
			if code.contains("#define PARTS"):
				return ""
			return "유리" if code.contains("#define GLASS") else "색"
		if not code.contains("sampler2D") and not code.contains("noise") and not code.contains("hash"):
			return "셰이더 색"
	return ""

static func paint(mat: Material) -> String:
	if mat is StandardMaterial3D:
		return "%s %.2f" % [mat.albedo_color.to_html(false),mat.roughness]
	if mat is ShaderMaterial and mat.get_shader_parameter("tint") is Color:
		var rough: Variant = mat.get_shader_parameter("rough")
		return "%s %.2f" % [(mat.get_shader_parameter("tint") as Color).to_html(false),rough if rough!=null else 0.]
	return "-"

static func area_of(mesh: Mesh,i: int,scale: Vector3) -> float:
	if mesh is PrimitiveMesh:
		var s := mesh.get_aabb().size*scale
		return 2.*(s.x*s.y+s.y*s.z+s.z*s.x)
	var data := mesh.surface_get_arrays(i)
	var at: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = data[Mesh.ARRAY_INDEX] if data[Mesh.ARRAY_INDEX] else PackedInt32Array(range(at.size()))
	var sum := 0.
	for k in range(0,order.size()-2,3):
		sum += ((at[order[k+1]]-at[order[k]])*scale).cross((at[order[k+2]]-at[order[k]])*scale).length()*.5
	return sum

static func scan(root: Node,eye: Vector3,reach := 60.) -> Array:
	var rows := {}
	for node: GeometryInstance3D in root.find_children("*","GeometryInstance3D",true,false):
		if not node.is_visible_in_tree():
			continue
		var group := (node as MultiMeshInstance3D).multimesh if node is MultiMeshInstance3D else null
		var mesh: Mesh = group.mesh if group else (node as MeshInstance3D).mesh if node is MeshInstance3D else null
		if not mesh:
			continue
		var box := node.global_transform*node.get_aabb()
		var gap := eye.distance_to(eye.clamp(box.position,box.end))
		if gap>reach:
			continue
		var top: Node = node
		while top.get_parent()!=root and top.get_parent():
			top = top.get_parent()
		for i in mesh.get_surface_count():
			var mat: Material = node.material_override
			if not mat:
				mat = (node as MeshInstance3D).get_active_material(i) if node is MeshInstance3D else mesh.surface_get_material(i)
			var what := kind(mat)
			if what=="":
				continue
			var size := 0.
			if group:
				for k in group.instance_count:
					size += area_of(mesh,i,(node.global_transform*group.get_instance_transform(k)).basis.get_scale()) if mesh is PrimitiveMesh or k==0 else 0.
				if not mesh is PrimitiveMesh:
					size *= group.instance_count
			else:
				size = area_of(mesh,i,node.global_basis.get_scale())
			var key := "%s\t%s\t%s" % [top.name,what,paint(mat)]
			var row: Array = rows.get(key,[0.,INF,0])
			rows[key] = [row[0]+size,minf(row[1],gap),row[2]+1]
	var list := []
	for key: String in rows:
		list.append([key]+rows[key])
	list.sort_custom(func(a: Array,b: Array) -> bool: return a[1]>b[1])
	return list

static func save(root: Node,eye: Vector3,path: String,reach := 60.) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_line("조각\t종류\t색과 거칠기\t넓이\t거리\t덩어리")
	for row: Array in scan(root,eye,reach):
		file.store_line("%s\t%.1f\t%.1f\t%d" % row)
