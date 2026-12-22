class_name HareStreetProps extends Node3D
## 두 구역이 함께 쓰는 거리 소품. 모양은 tools/mesh/make_street.py 가 만들고 배치와 충돌은 부르는 쪽이 정한다.
##   var gear := HareStreetProps.new()
##   add_child(gear)
##   gear.put("ac_round",wall*Transform3D(Basis.IDENTITY,Vector3(1.2,0,0)),"d8d2bf")
##   gear.pipe([Vector3(0,3,.05),Vector3(0,.1,.05)],.03,"b8b1a0")
##   gear.finish()
## 벽에 붙는 것은 z=0 이 벽면이고 바깥이 +Z, 바닥에 놓는 것은 y=0 이 바닥이다.
const FOLDER := "res://assets/props/street/"
const NEAR := 13.
const CELL := 6.
static var meshes := {}
var placed := {}
var tubes := {}

## tint 는 도장한 면에만 곱한다. 흰색이면 만든 색 그대로다.
func put(key: String,at: Transform3D,tint := "ffffff") -> void:
	var cell := Vector2i(floori(at.origin.x/CELL),floori(at.origin.z/CELL))
	var id := [key,cell]
	if not placed.has(id):
		placed[id] = []
	placed[id].append([at,Color(tint)])

## 벽을 타는 관. 꺾이는 곳을 둥글리고 1.2 m 마다 고정쇠를 단다. 좌표는 이 노드 기준이다.
func pipe(points: Array,radius: float,tint: String,clamps := true,sides := 10) -> void:
	if points.size()<2:
		return
	var line := PackedVector3Array([points[0]])
	for i in range(1,points.size()-1):
		var a: Vector3 = points[i-1]
		var b: Vector3 = points[i]
		var c: Vector3 = points[i+1]
		var reach := minf(radius*2.6,minf(a.distance_to(b),b.distance_to(c))*.48)
		var p := b.move_toward(a,reach)
		var q := b.move_toward(c,reach)
		for k in 6:
			line.append(p.bezier_interpolate(p.lerp(b,.6667),q.lerp(b,.6667),q,k/5.))
	line.append(points[-1])
	var tool := tool_for(tint)
	var side := Vector3.ZERO
	var rings: Array[PackedVector3Array] = []
	var normals: Array[PackedVector3Array] = []
	for i in line.size():
		var way := line[maxi(i-1,0)].direction_to(line[mini(i+1,line.size()-1)])
		if i==0:
			side = way.cross(Vector3.UP if absf(way.y)<.9 else Vector3.RIGHT)
		side = (side-way*side.dot(way)).normalized()
		var up := way.cross(side)
		var ring := PackedVector3Array()
		var out := PackedVector3Array()
		for j in sides+1:
			var angle := TAU*j/sides
			var n := side*cos(angle)+up*sin(angle)
			out.append(n)
			ring.append(line[i]+n*radius)
		rings.append(ring)
		normals.append(out)
	for i in line.size()-1:
		for j in sides:
			for v: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				tool.set_normal(normals[i+v.x][j+v.y])
				tool.add_vertex(rings[i+v.x][j+v.y])
	for end: int in [0,line.size()-1]:
		var out := line[0]-line[1] if end==0 else line[-1]-line[-2]
		for j in sides:
			tool.set_normal(out.normalized())
			tool.add_vertex(line[end])
			tool.set_normal(out.normalized())
			tool.add_vertex(rings[end][j if end==0 else j+1])
			tool.set_normal(out.normalized())
			tool.add_vertex(rings[end][j+1 if end==0 else j])
	if clamps:
		for i in points.size()-1:
			var a: Vector3 = points[i]
			var b: Vector3 = points[i+1]
			var count := roundi(a.distance_to(b)/1.2)
			for k in count:
				var mid := a.lerp(b,(k+.5)/count)
				var half := a.direction_to(b)*.011
				pipe([mid-half,mid+half],radius*1.16,"85857f",false,sides)

func finish() -> void:
	for id: Array in placed:
		var spots: Array = placed[id]
		var near := batch(mesh(id[0]),spots)
		if not FileAccess.file_exists(file(id[0]+"_far")):
			continue
		var far := batch(mesh(id[0]+"_far"),spots)
		near.visibility_range_end = NEAR
		far.visibility_range_begin = NEAR
		far.visibility_range_end = 150.
		far.visibility_range_end_margin = 7.
	placed.clear()
	for tint: String in tubes:
		var node := MeshInstance3D.new()
		node.mesh = (tubes[tint] as SurfaceTool).commit()
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(tint)
		paint.roughness = .62
		node.material_override = paint
		add_child(node)
	tubes.clear()

## 충돌과 여유 폭을 잡을 때 쓰는 크기.
static func bounds(key: String) -> AABB:
	return mesh(key).get_aabb()

func tool_for(tint: String) -> SurfaceTool:
	if not tubes.has(tint):
		var fresh := SurfaceTool.new()
		fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
		tubes[tint] = fresh
	return tubes[tint]

func batch(shape: Mesh,spots: Array) -> MultiMeshInstance3D:
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.use_colors = true
	group.mesh = shape
	group.instance_count = spots.size()
	for i in spots.size():
		group.set_instance_transform(i,spots[i][0])
		group.set_instance_color(i,spots[i][1])
	var node := MultiMeshInstance3D.new()
	node.multimesh = group
	add_child(node)
	return node

static func file(key: String) -> String:
	return ProjectSettings.globalize_path(FOLDER+"%s.glb" % key).simplify_path()

static func mesh(key: String) -> Mesh:
	if meshes.has(key):
		return meshes[key]
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(file(key),state)!=OK or state.get_meshes().is_empty():
		push_error("[town] 거리 소품을 읽지 못함 "+key)
		meshes[key] = BoxMesh.new()
		return meshes[key]
	var shape := (state.get_meshes()[0] as GLTFMesh).mesh.get_mesh()
	for i in shape.get_surface_count():
		var mat := shape.surface_get_material(i) as BaseMaterial3D
		# 이름이 _paint 로 끝나는 재질만 인스턴스 색을 받는다.
		mat.vertex_color_use_as_albedo = mat.resource_name.ends_with("_paint")
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var skin := mat.albedo_texture
		if skin and not skin.get_image().has_mipmaps():
			var image := skin.get_image()
			image.generate_mipmaps()
			mat.albedo_texture = ImageTexture.create_from_image(image)
	meshes[key] = shape
	return shape
