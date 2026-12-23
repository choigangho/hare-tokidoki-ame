class_name HareBatch extends Node3D
## 구역 파일들이 하나씩 놓은 작은 부재를 가까운 것끼리 한 메시로 묶어 그린다.
## 색만 다른 부재는 색을 정점에 옮겨 재질 하나로 그리고, 그림을 입힌 부재는 재질이 같은 것끼리 묶는다.
## 원래 노드는 그대로 두고 그리기에서만 뺀다. 움직이거나 바람을 타는 것은 건드리지 않는다.
const CELL := 16.
# 이보다 큰 것은 이미 묶여 있거나 따로 가려내는 편이 낫다(m).
const LARGE := 22.
# 가까이에서만 보이는 정밀한 모형은 제 거리에서 바뀌어야 하므로 뺀다.
const NEAR := 60.
# 삼각형이 이보다 많은 물건은 한 번에 그리는 값이 이미 싸고, 옮겨 적으면 메모리만 든다.
const HEAVY := 3000
const REACH := [70.,90.,120.,160.,215.,350.]
# 문이나 열차처럼 다른 파일이 움직이는 것
const MOVING := ["Railway.gd","MarketPark.gd","Studio.gd","Ferry.gd","Room.gd","Rooms.gd"]
var hidden: Array[GeometryInstance3D] = []
var settled: Dictionary = {}
var paints: Dictionary = {}
var shapes: Dictionary = {}
var jobs: Array = []

func build(town: Node3D,finish: HareFinish) -> void:
	var start := Time.get_ticks_msec()
	var known := {}
	for mat: ShaderMaterial in finish.paints.values():
		known[mat] = true
	var all := town.find_children("*","GeometryInstance3D",true,false)
	var turns := {}
	for node: GeometryInstance3D in all:
		if node.visibility_range_begin>0.:
			turns[node.visibility_range_begin] = true
	var groups := {}
	for node: GeometryInstance3D in all:
		if not fits(node,turns) or moves(node,town):
			continue
		var many := node as MultiMeshInstance3D
		var shape: Mesh = many.multimesh.mesh if many else (node as MeshInstance3D).mesh
		var mats: Array[ShaderMaterial] = []
		for i in shape.get_surface_count():
			var mat := (node.material_override if node.material_override else shape.surface_get_material(i) if many
				else (node as MeshInstance3D).get_active_material(i)) as ShaderMaterial
			if not mat or not known.has(mat) or int(mat.get_shader_parameter("mapping") if mat.get_shader_parameter("mapping") else 1)==3:
				break
			mats.append(mat)
		if mats.size()!=shape.get_surface_count() or mats.is_empty():
			continue
		var box := node.global_transform*node.get_aabb()
		if box.size.length()>LARGE:
			continue
		if not light(shape,many.multimesh.instance_count if many else 1):
			continue
		var center := box.get_center()
		var place := Vector3i(floori(center.x/CELL),floori(center.y/CELL),floori(center.z/CELL))
		var reach := 0.
		if node.visibility_range_end>0.:
			reach = REACH[-1]
			for step: float in REACH:
				if node.visibility_range_end<=step:
					reach = step
					break
			reach = maxf(reach,node.visibility_range_end)
		for i in mats.size():
			var bare := plain(mats[i])
			var skin: Variant = bare if bare!="" else mats[i]
			var key := [place,skin,node.cast_shadow,node.layers,reach]
			if not groups.has(key):
				groups[key] = []
			groups[key].append([node,shape,i,mats[i]])
		hidden.append(node)
	# 혼자뿐인 묶음은 이득이 없지만, 여러 면으로 된 물건의 한 면일 수 있어 함께 옮긴다.
	for key: Array in groups:
		var parts: Array = []
		for item: Array in groups[key]:
			parts.append(gather(item[0],item[1],item[2],item[3],key[1] is String))
		jobs.append([key,parts,[]])
	var task := WorkerThreadPool.add_group_task(join,jobs.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	for job: Array in jobs:
		place_group(job[0],job[2],finish)
	switch(true)
	print("[batch] 물건 ",hidden.size(),"개를 ",jobs.size(),"묶음으로, ",Time.get_ticks_msec()-start," ms")
	jobs.clear()
	shapes.clear()

func fits(node: GeometryInstance3D,turns: Dictionary) -> bool:
	if not (node is MeshInstance3D or node is MultiMeshInstance3D) or not node.is_visible_in_tree():
		return false
	if node.visibility_range_begin>0. or node.visibility_range_end>0. and (node.visibility_range_end<NEAR or turns.has(node.visibility_range_end)):
		return false
	if node.layers&HareCover.SCREEN or node.material_overlay or node.transparency>0. or node.extra_cull_margin>0.:
		return false
	if node is MultiMeshInstance3D:
		var group := (node as MultiMeshInstance3D).multimesh
		return group!=null and group.mesh!=null and group.instance_count>0 and not group.use_colors and not group.use_custom_data
	var mesh := (node as MeshInstance3D).mesh
	return mesh!=null and (node as MeshInstance3D).skin==null and mesh.get_blend_shape_count()==0 if mesh is ArrayMesh else mesh!=null

func moves(node: Node,town: Node3D) -> bool:
	var chain: Array[Node] = []
	var at := node
	var still := false
	while at!=town and at!=null:
		if settled.has(at):
			still = settled[at]
			break
		chain.append(at)
		var code := at.get_script() as Script
		if at is Camera3D or code and (at.has_method("_process") or at.has_method("_physics_process") or code.resource_path.get_file() in MOVING):
			still = true
			break
		at = at.get_parent()
	for step in chain:
		settled[step] = still
		if step==at:
			break
	return still

# 그림이 없는 칠이면 묶을 이름, 아니면 빈 글.
func plain(mat: ShaderMaterial) -> String:
	if paints.has(mat):
		return paints[mat]
	var code := mat.shader.code.left(200)
	var tint: Color = mat.get_shader_parameter("tint")
	var out := ""
	if not code.contains("#define SKIN") and not mat.get_shader_parameter("vertex_tint") and maxf(tint.r,maxf(tint.g,tint.b))<=1.:
		out = ("glass" if code.contains("#define GLASS") else "paint")+("|" if code.contains("cull_disabled") else "")
	paints[mat] = out
	return out

# 묶어도 될 만큼 가볍고 법선이 있는 삼각형 메시인지
func light(shape: Mesh,copies: int) -> bool:
	var faces := 0
	for i in shape.get_surface_count():
		if shape.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES if shape is ArrayMesh else shape is PrimitiveMesh and shape is PointMesh:
			return false
		var data := read(shape,i)
		if not data[Mesh.ARRAY_NORMAL]:
			return false
		faces += (data[Mesh.ARRAY_INDEX].size() if data[Mesh.ARRAY_INDEX] else data[Mesh.ARRAY_VERTEX].size())/3
	return faces*copies<HEAVY

# 상자와 원기둥은 노드마다 따로 만들었어도 치수가 같으면 한 번만 읽는다.
func read(shape: Mesh,surface: int) -> Array:
	var key: Array = [shape,surface]
	if shape is BoxMesh:
		var box := shape as BoxMesh
		key = [box.size,box.subdivide_width,box.subdivide_height,box.subdivide_depth]
	elif shape is CylinderMesh:
		var tube := shape as CylinderMesh
		key = [tube.top_radius,tube.bottom_radius,tube.height,tube.radial_segments,tube.rings,tube.cap_top,tube.cap_bottom]
	if not shapes.has(key):
		shapes[key] = shape.surface_get_arrays(surface)
	return shapes[key]

func gather(node: GeometryInstance3D,shape: Mesh,surface: int,mat: ShaderMaterial,bare: bool) -> Array:
	var spots: Array[Transform3D] = []
	if node is MultiMeshInstance3D:
		var group := (node as MultiMeshInstance3D).multimesh
		var shown := group.visible_instance_count if group.visible_instance_count>=0 else group.instance_count
		for i in shown:
			spots.append(node.global_transform*group.get_instance_transform(i))
	else:
		spots.append(node.global_transform)
	# 색과 쇠의 정도. 재질의 색과 같게 Mobile은 선형으로, 클라우드에서 쓰는 Compatibility는 그대로 담는다.
	var tint := PackedByteArray()
	var gloss := Vector2.ZERO
	if bare:
		var c: Color = mat.get_shader_parameter("tint")
		if RenderingServer.get_current_rendering_method()!="gl_compatibility":
			c = c.srgb_to_linear()
		tint.resize(8)
		tint.encode_half(0,c.r)
		tint.encode_half(2,c.g)
		tint.encode_half(4,c.b)
		tint.encode_half(6,mat.get_shader_parameter("metal"))
		gloss = Vector2(mat.get_shader_parameter("rough"),mat.get_shader_parameter("shine"))
	return [read(shape,surface),spots,tint,gloss]

## 일꾼 스레드에서 돈다. 엔진 자료를 건드리지 않고 배열만 잇는다.
func join(index: int) -> void:
	var bare: bool = jobs[index][0][1] is String
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var colors := PackedColorArray()
	var coats := PackedByteArray()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	for part: Array in jobs[index][1]:
		var src: Array = part[0]
		var from: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var around: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var list: PackedInt32Array = src[Mesh.ARRAY_INDEX] if src[Mesh.ARRAY_INDEX] else PackedInt32Array()
		if list.is_empty():
			list = PackedInt32Array(range(from.size()))
		var tint := PackedColorArray()
		var coat := PackedByteArray()
		var wrap := PackedVector2Array()
		if bare:
			coat = part[2]
			while coat.size()<from.size()*8:
				coat.append_array(coat.duplicate())
			coat.resize(from.size()*8)
			wrap.resize(from.size())
			wrap.fill(part[3])
		else:
			if src[Mesh.ARRAY_COLOR]:
				tint = src[Mesh.ARRAY_COLOR]
			else:
				tint.resize(from.size())
				tint.fill(Color.WHITE)
			if src[Mesh.ARRAY_TEX_UV]:
				wrap = src[Mesh.ARRAY_TEX_UV]
			else:
				wrap.resize(from.size())
		for spot: Transform3D in part[1]:
			var base := points.size()
			points.append_array(spot*from)
			var flipped := spot.basis.determinant()<0.
			if absf(spot.basis.determinant())<1e-12:
				normals.append_array(around)
			else:
				normals.append_array(Transform3D(spot.basis.inverse().transposed(),Vector3.ZERO)*around)
			if not bare:
				tangents.append_array(turned(src[Mesh.ARRAY_TANGENT],spot.basis,from.size()))
			if bare:
				coats.append_array(coat)
			else:
				colors.append_array(tint)
			uvs.append_array(wrap)
			var at := order.size()
			order.resize(at+list.size())
			if flipped:
				for i in range(0,list.size(),3):
					order[at+i] = base+list[i]
					order[at+i+1] = base+list[i+2]
					order[at+i+2] = base+list[i+1]
			else:
				for i in list.size():
					order[at+i] = base+list[i]
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	if bare:
		arrays[Mesh.ARRAY_CUSTOM0] = coats
	else:
		arrays[Mesh.ARRAY_TANGENT] = tangents
		arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = order
	jobs[index][2] = arrays

static func turned(source: Variant,basis: Basis,count: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(count*4)
	var from: PackedFloat32Array = source if source else PackedFloat32Array()
	for i in count:
		var side := Vector3.RIGHT
		var hand := 1.
		if not from.is_empty():
			side = (basis*Vector3(from[i*4],from[i*4+1],from[i*4+2])).normalized()
			hand = from[i*4+3]
		out[i*4] = side.x
		out[i*4+1] = side.y
		out[i*4+2] = side.z
		out[i*4+3] = hand
	return out

func place_group(key: Array,arrays: Array,finish: HareFinish) -> void:
	var mat: ShaderMaterial
	if key[1] is String:
		if not paints.has(key[1]):
			paints[key[1]] = finish.painted((key[1] as String).begins_with("glass"),(key[1] as String).ends_with("|"))
		mat = paints[key[1]]
	else:
		mat = key[1]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},
		Mesh.ARRAY_CUSTOM_RGBA_HALF<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT if key[1] is String else 0)
	mesh.surface_set_material(0,mat)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = key[2]
	node.layers = key[3]
	if key[4]>0.:
		# 묶음의 가운데에서 재므로 가장자리에 있는 것이 일찍 사라지지 않게 늘린다.
		node.visibility_range_end = key[4]+mesh.get_aabb().size.length()*.5
		node.visibility_range_end_margin = 7.
	add_child(node)

## 묶은 것과 원래 것 가운데 어느 쪽을 그릴지 고른다. 비교할 때만 끈다.
func switch(on: bool) -> void:
	visible = on
	for node in hidden:
		if is_instance_valid(node):
			RenderingServer.instance_set_visible(node.get_instance(),not on and node.is_visible_in_tree())

func undo() -> void:
	switch(false)
	hidden.clear()
	queue_free()
