class_name HareScans
## 메가스캔에서 가져온 재질과 식물. 파일은 나눠 줄 수 없어 저장소에 없고, 받은 사람의 컴퓨터에만 있다.
## 구역은 ready() 로 먼저 물어보고, 없으면 원래 재질과 모양을 그대로 쓴다. 쓰는 법은 docs/world/SCANS.md.
const HOME := "res://assets/fab/scans/"
## 비교할 때 --no-scans 로 끈다.
static var off := "--no-scans" in OS.get_cmdline_user_args()
static var shapes: Dictionary = {}
static var leaves: Dictionary = {}

static func path(file: String) -> String:
	return ProjectSettings.globalize_path(HOME+file)

## 이름들이 모두 있을 때만 참. 일부만 받은 컴퓨터에서 반쪽만 바뀌지 않게 한 번에 묻는다.
static func ready(names: Array) -> bool:
	if off:
		return false
	for key: String in names:
		if not (FileAccess.file_exists(path(key+"_Color.jpg")) or FileAccess.file_exists(path(key+"_Color.png"))):
			return false
	return true

static func picture(key: String,channel: String) -> ImageTexture:
	for tail: String in [".jpg",".png"]:
		var file := path("%s_%s%s" % [key,channel,tail])
		if FileAccess.file_exists(file):
			return HarePictures.file(file,channel!="Color")
	return null

## 한 가지 재질. size 는 그림 한 장이 덮는 길이(m)이고 UV 는 미터로 준다.
static func skin(key: String,size: float,tint := "ffffff") -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = picture(key,"Color")
	mat.albedo_color = Color(tint)
	mat.normal_enabled = true
	mat.normal_texture = picture(key,"NormalGL")
	mat.roughness = .9
	mat.uv1_scale = Vector3(1./size,1./size,1.)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat

## 상자로 지은 벽에 스캔한 결만 입힌다. 색은 low(어두운 곳)와 high(밝은 곳)로 사진에 맞춘다.
## span 은 스캔에서 low 와 high 로 볼 밝기(선형 0~1)다. 더 손볼 값은 돌려준 재질의 relief, grime, rough, shift 에 준다.
static func wall(key: String,size: float,low: String,high: String,span := Vector2(.1,.5)) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ScanWall.gdshader")
	mat.set_shader_parameter("skin",picture(key,"Color"))
	mat.set_shader_parameter("dent",picture(key,"NormalGL"))
	mat.set_shader_parameter("mist",HarePictures.file(ProjectSettings.globalize_path("res://assets/textures/cc0/Concrete048/Concrete048_1K-JPG_Color.jpg"),false))
	mat.set_shader_parameter("size",size)
	mat.set_shader_parameter("low",Color(low))
	mat.set_shader_parameter("high",Color(high))
	mat.set_shader_parameter("span",span)
	return mat

## 네 재질을 섞는다. 층마다 [이름, 크기(m), 색, 진하기, 밝기]. 진하기와 밝기는 안 적으면 원본 그대로 1. 점의 색 r, g, b 만큼 둘째, 셋째, 넷째가 앞의 것 위로 올라온다.
static func blend(layers: Array) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ScanBlend.gdshader")
	var keep := Vector4.ONE
	var gain := Vector4.ONE
	for i in 4:
		var layer: Array = layers[i]
		var mark: String = ["a","b","c","d"][i]
		mat.set_shader_parameter("skin_"+mark,picture(layer[0],"Color"))
		mat.set_shader_parameter("dent_"+mark,picture(layer[0],"NormalGL"))
		mat.set_shader_parameter("size_"+mark,layer[1])
		mat.set_shader_parameter("tint_"+mark,Color(layer[2] as String))
		if layer.size()>4:
			keep[i] = layer[3]
			gain[i] = layer[4]
	mat.set_shader_parameter("keep",keep)
	mat.set_shader_parameter("gain",gain)
	return mat

## 잘게 나눈 면. at(u, v) 는 0~1 자리를 받아 [위치, 미터 단위 UV, 섞는 색] 을 돌려준다.
## 보이는 쪽에서 볼 때 u 가 왼쪽이면 v 는 위쪽이어야 한다. 반대로 두면 면이 뒤집혀 안 보인다.
static func patch(parent: Node3D,title: String,across: int,up: int,at: Callable,mat: Material) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in up+1:
		for i in across+1:
			var point: Array = at.call(float(i)/across,float(j)/up)
			tool.set_uv(point[1])
			tool.set_color(point[2])
			tool.add_vertex(point[0])
	for j in up:
		for i in across:
			var k := j*(across+1)+i
			for n: int in [k,k+1,k+across+1,k+1,k+across+2,k+across+1]:
				tool.add_index(n)
	tool.generate_normals()
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.material_override = mat
	parent.add_child(node)
	return node

## 식물 하나의 모양들. 줄마다 가까운 모양부터 먼 모양까지.
static func forms(key: String) -> Array:
	if shapes.has(key):
		return shapes[key]
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var kinds := {}
	if doc.append_from_file(path(key+".glb"),state)==OK:
		var root := doc.generate_scene(state)
		for node: Node in root.find_children("*","",true,false):
			var mesh: Mesh = null
			if node is MeshInstance3D:
				mesh = node.mesh
			elif node is ImporterMeshInstance3D:
				mesh = node.mesh.get_mesh()
			if mesh:
				var kind := String(node.name).get_slice("_",0)
				if not kinds.has(kind):
					kinds[kind] = []
				kinds[kind].append(mesh)
		root.free()
	shapes[key] = kinds.values()
	return shapes[key]

static func leaf(key: String,tint: String,sway: float,gain := 1.) -> ShaderMaterial:
	var ticket := [key,tint,sway,gain]
	if not leaves.has(ticket):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/ScanLeaf.gdshader")
		mat.set_shader_parameter("foliage",picture(key,"Color"))
		mat.set_shader_parameter("dents",picture(key,"NormalGL"))
		var shade := Color(tint).srgb_to_linear()*gain
		mat.set_shader_parameter("tint",Color(shade.r,shade.g,shade.b).linear_to_srgb())
		mat.set_shader_parameter("sway_reach",sway)
		leaves[ticket] = mat
	return leaves[ticket]

## 같은 식물을 한 번에 놓는다. 자리마다 모양을 돌려 쓰고 near 미터보다 멀면 가벼운 모양으로 바꾼다.
## pick 을 주면 그 번호의 모양만 쓴다. first 는 가까이서 쓸 단계로, 잔뜩 심을 때 1이나 2로 올려 삼각형을 줄인다. gain 은 잎의 밝기.
## 걷는 판정은 만들지 않는다.
static func scatter(parent: Node3D,key: String,spots: Array[Transform3D],reach := 60.,near := 12.,tint := "ffffff",pick := [],sway := .02,first := 0,gain := 1.) -> void:
	var kinds := forms(key)
	if not kinds or not spots:
		return
	var use: Array = pick if pick else range(kinds.size())
	for n in use.size():
		var mine: Array[Transform3D] = []
		for i in range(n,spots.size(),use.size()):
			mine.append(spots[i])
		if not mine:
			continue
		var steps: Array = kinds[use[n]]
		steps = steps.slice(mini(first,steps.size()-1))
		for k in mini(2,steps.size()):
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = steps[k]
			batch.instance_count = mine.size()
			for i in mine.size():
				batch.set_instance_transform(i,mine[i])
			var node := MultiMeshInstance3D.new()
			node.name = "Scan_%s_%d_%d" % [key,use[n],k]
			node.multimesh = batch
			node.material_override = leaf(key,tint,sway,gain)
			node.visibility_range_begin = near if k==1 else 0.
			node.visibility_range_end = near if k==0 and steps.size()>1 else reach
			parent.add_child(node)
