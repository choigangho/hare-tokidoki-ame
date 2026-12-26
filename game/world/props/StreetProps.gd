class_name HareStreetProps extends Node3D
## 두 구역이 함께 쓰는 거리 소품. 모양은 tools/mesh/make_street.py 가 만들고 배치와 충돌은 부르는 쪽이 정한다.
##   var gear := HareStreetProps.new()
##   add_child(gear)
##   gear.put("ac_round",wall*Transform3D(Basis.IDENTITY,Vector3(1.2,0,0)),"d8d2bf")
##   gear.pipe([Vector3(0,3,.05),Vector3(0,.1,.05)],.03,"b8b1a0")
##   gear.finish()
## 벽에 붙는 것은 z=0 이 벽면이고 바깥이 +Z, 바닥에 놓는 것은 y=0 이 바닥이다.
const FOLDER := "res://assets/props/street/"
const ROW := ["pot_geranium","pot_aloe","pot_sansevieria","pot_shrub","pot_camellia","pot_jade","planter_flowers","planter_empty","foam_box"]
# 소품 재질의 이름으로 정하는 재료(Finish.gd). 0 칠한 쇠, 1 나무, 2 시멘트, 4 유리. 잎, 종이, 천, 고무는 적지 않는다.
const KINDS := {
	0:["zinc","steel","iron","rim","wire","chrome","rust","fins","rail","copper","mast","can","cast","galvam","alloy","high","brass","guard","pole","post","case_paint","body_paint","frame_paint","zinc_paint","box_paint","steel_paint","red_paint","lid_paint","shell_paint","tank_paint","rail_paint","reg_paint","pipe_paint","black_paint","bin_paint","panel_paint","shell","case","frame","pipe","plate","door","body","box","panel","back","lid","cap","roof","low","side"],
	1:["wood","board","timber","plank","oak","slat","log","batten","beam","red_wood"],
	2:["stone","mortar","footing","conc","cement","base","shaft","kerb","brick","block","chunk","slab","pit"],
	4:["glass","pane","cab_pane","mirror"],
}
const TONES := ["ffffff","efe6d8","dcd8cf","e9dcc8","d6dcd8"]
const NEAR := 13.
const CELL := 6.
## 전봇대에서 전선이 닿는 자리, 굵기, 50 m 간격에서의 처짐(m). 완금은 x, 전선은 z 방향으로 지난다.
const ANCHORS := {
	"pole": [
		[Vector3(-.80,9.73,.21),.016,.9],[Vector3(.30,9.73,.21),.016,.9],[Vector3(.80,9.73,.21),.016,.9],
		[Vector3(-.56,8.74,.21),.018,1.1],[Vector3(-.32,8.74,.21),.018,1.1],[Vector3(.32,8.74,.21),.018,1.1],
		[Vector3(.22,6.15,0),.026,1.4],[Vector3(.22,5.78,0),.036,1.5],[Vector3(.22,5.30,0),.022,1.7]],
	"pole_wood": [
		[Vector3(-.44,7.08,.14),.014,1.2],[Vector3(-.22,7.08,.14),.014,1.2],[Vector3(.22,7.08,.14),.014,1.2],[Vector3(.44,7.08,.14),.014,1.2],
		[Vector3(-.44,6.48,.14),.014,1.4],[Vector3(.44,6.48,.14),.014,1.4]]
}
static var meshes := {}
static var foliage := {}
var placed := {}
var tubes := {}
var cables: SurfaceTool
var cable_points := 0

## tint 는 도장한 면에만 곱한다. 흰색이면 만든 색 그대로다.
func put(key: String,at: Transform3D,tint := "ffffff") -> void:
	var cell := Vector2i(floori(at.origin.x/CELL),floori(at.origin.z/CELL))
	var id := [key,cell]
	if not placed.has(id):
		placed[id] = []
	placed[id].append([at,Color(tint)])

## 소품 몇 개만 붙일 때. items 는 [이름, 자리, 색(생략하면 만든 색)] 목록이고 자리는 host 기준이다.
static func attach(host: Node3D,items: Array) -> void:
	var gear := HareStreetProps.new()
	host.add_child(gear)
	for q: Array in items:
		gear.put(q[0],q[1],q[2] if q.size()>2 else "ffffff")
	gear.finish()

## attach 에 넘길 자리. size 는 크기 배율, turn 은 세로축 회전이다.
static func spot(at: Vector3,size := Vector3.ONE,turn := 0.) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,turn)*Basis.from_scale(size),at)

## 벽 밑을 따라 화분을 늘어놓는다. out 은 벽에서 바깥으로 향하는 방향, fill 은 채우는 정도다.
## 같은 seed 는 늘 같은 배치를 만든다. 놓은 자리의 [위치, 반지름] 목록을 돌려주니 걷는 판정에 쓴다.
func row(a: Vector3,b: Vector3,out: Vector3,seed: int,fill := .8,kinds := ROW) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var way := a.direction_to(b)
	var length := a.distance_to(b)
	var taken: Array = []
	var x := 0.
	var last := ""
	while x<length:
		var kind: String = kinds[rng.randi()%kinds.size()]
		while kind==last and kinds.size()>1:
			kind = kinds[rng.randi()%kinds.size()]
		var box := bounds(kind)
		var long := kind.begins_with("planter") or kind=="foam_box"
		var factor := rng.randf_range(.94,1.04) if long else rng.randf_range(.82,1.14)
		# 잎은 서로 조금 겹쳐도 되지만 화분끼리는 떨어지게 잡는다.
		var wide := box.size.x*factor*(1. if long else .86)
		if x+wide>length:
			break
		if rng.randf()<fill:
			var deep := box.size.z*factor*.5
			var at := a+way*(x+wide*.5)+out*(deep+(0. if long else rng.randf_range(0.,.07)))
			var turn := atan2(out.x,out.z)+(rng.randf_range(-.07,.07) if long else rng.randf()*TAU)
			put(kind,Transform3D(Basis(Vector3.UP,turn).scaled(Vector3.ONE*factor),at),TONES[rng.randi()%TONES.size()])
			taken.append([at,maxf(wide,deep*2.)*.5])
			last = kind
		x += wide+rng.randf_range(.02,.12)
	return taken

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

## 두 점 사이에 늘어진 전선 한 줄. sag 는 가운데가 처지는 깊이(m)다.
func wire(a: Vector3,b: Vector3,sag: float,width := .018) -> void:
	if not cables:
		cables = SurfaceTool.new()
		cables.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := clampi(ceili(a.distance_to(b)/1.5),4,40)
	for i in steps+1:
		var t := float(i)/steps
		var p := a.lerp(b,t)-Vector3.UP*4.*sag*t*(1.-t)
		var way := (b-a-Vector3.UP*4.*sag*(1.-2.*t)).normalized()
		for side: float in [-1.,1.]:
			cables.set_normal(way)
			cables.set_uv(Vector2(side,width))
			cables.set_uv2(Vector2(4.*sag*t*(1.-t),0.))
			cables.add_vertex(p)
		if i>0:
			for k: int in [-2,-1,0,0,-1,1]:
				cables.add_index(cable_points+k)
		cable_points += 2

## 같은 종류의 전봇대 둘을 모든 전선으로 잇는다. 완금이 서로 반대로 놓여도 선이 꼬이지 않게 짝을 맞춘다.
func link(a: Transform3D,b: Transform3D,key := "pole",slack := 1.) -> void:
	var span := a.origin.distance_to(b.origin)
	var crossed := a.basis.x.dot(b.basis.x)<0.
	for item: Array in ANCHORS[key]:
		var from: Vector3 = item[0]
		var to := from
		if crossed and absf(from.x)>.25:
			to = closest(key,Vector3(-from.x,from.y,from.z))
		wire(a*from,b*to,(item[2] as float)*slack*span*span/2500.,item[1])

func closest(key: String,at: Vector3) -> Vector3:
	var best: Vector3 = ANCHORS[key][0][0]
	for item: Array in ANCHORS[key]:
		if at.distance_squared_to(item[0])<at.distance_squared_to(best):
			best = item[0]
	return best

## 전봇대에서 땅으로 당긴 버팀줄. 아래 2 m 는 노란 덮개를 씌운다.
func guy(top: Vector3,foot: Vector3) -> void:
	wire(top,foot,0.,.014)
	pipe([foot,foot.move_toward(top,2.)],.021,"c9a02c",false)

func finish() -> void:
	for id: Array in placed:
		var spots: Array = placed[id]
		var near := batch(mesh(id[0]),spots)
		if not FileAccess.file_exists(file(id[0]+"_far")):
			continue
		var far := batch(mesh(id[0]+"_far"),spots)
		# 전봇대처럼 큰 것은 중심이 높아 그만큼 멀리서 바꾼다.
		var reach := maxf(NEAR,bounds(id[0]).size.length()*2.2)
		near.visibility_range_end = reach
		far.visibility_range_begin = reach
		far.visibility_range_end = 150.
		far.visibility_range_end_margin = 7.
		# 가까운 물건도 그림자는 간단한 모양으로 드리운다. 모습은 같고 그리는 양은 크게 준다.
		near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var shade := batch(mesh(id[0]+"_far"),spots)
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shade.visibility_range_end = reach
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
	if cables:
		var lines := MeshInstance3D.new()
		lines.mesh = cables.commit()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/Cable.gdshader")
		lines.material_override = mat
		lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lines.extra_cull_margin = .65
		add_child(lines)
		cables = null
		cable_points = 0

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

static func read(key: String) -> GLTFState:
	var state := GLTFState.new()
	return state if GLTFDocument.new().append_from_file(file(key),state)==OK and state.get_meshes() else null

static func mesh(key: String) -> Mesh:
	if meshes.has(key):
		return meshes[key]
	var ahead: Variant = HareAhead.take("소품|"+key)
	var state: GLTFState = ahead if ahead else read(key)
	if not state:
		push_error("[town] 거리 소품을 읽지 못함 "+key)
		meshes[key] = BoxMesh.new()
		return meshes[key]
	var shape := (state.get_meshes()[0] as GLTFMesh).mesh.get_mesh()
	for i in shape.get_surface_count():
		var mat := shape.surface_get_material(i) as BaseMaterial3D
		# 화분은 모두 같은 잎 그림을 쓰므로 재질 하나를 나눠 쓴다.
		if mat.resource_name=="leaf":
			var level := key.ends_with("_far")
			if foliage.has(level):
				shape.surface_set_material(i,foliage[level])
				continue
			foliage[level] = mat
		# 이름이 _paint 로 끝나는 재질만 인스턴스 색을 받는다.
		mat.vertex_color_use_as_albedo = mat.resource_name.ends_with("_paint")
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		for kind: int in KINDS:
			if mat.resource_name in KINDS[kind]:
				# 이름이 같아도 거친 것은 칠한 쇠가 아니다.
				if kind>0 or mat.metallic>.05 or mat.roughness<.62:
					mat.set_meta("part",float(kind))
		var skin := mat.albedo_texture
		if skin and not skin.get_image().has_mipmaps():
			var image := skin.get_image()
			image.generate_mipmaps()
			mat.albedo_texture = ImageTexture.create_from_image(image)
	meshes[key] = shape
	return shape
