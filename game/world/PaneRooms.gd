class_name HarePaneRooms extends Node3D
## 다가선 창에만 방을 진짜 모형으로 세운다. 먼 창은 유리에 그린 그림(shaders/Window.gdshader)을 그대로 쓴다.
## 모형과 색 그림은 tools/windows/solid.py 가 굽는다. 방 열 가지가 재질 하나와 겹 그림 두 장을 나눠 쓴다.
## 창을 고르는 셈은 Window.gdshader 의 것과 같아야 그림과 모형이 이어진다.
const NAMES := ["tatami","alcove","living","kitchen","study","storeroom","hallway","bedroom","dining","bare"]
const SHAPE := "res://assets/rooms/pane_%s.bin"
const PICTURE := "res://assets/rooms/pane_%s_%s.jpg"
# 셰이더는 8~10 m 에서 그림으로 넘어간다.
const REACH := 10.2
const CELL := 12.
const MOST := 14
static var stage: HarePaneRooms
static var paint: ShaderMaterial
static var drops: ShaderMaterial
static var cover: Array = []
# 칸마다 그 안의 창
static var spots := {}
static var sizes: Array = []
var groups: Array[MultiMesh] = []
var wet := MultiMesh.new()
var now := PackedInt32Array()
var wait := 0.
var task := -1
var pages: Array = [[],[]]

static func mix() -> void:
	paint = ShaderMaterial.new()
	paint.shader = preload("res://shaders/Curtain.gdshader")
	drops = ShaderMaterial.new()
	drops.shader = preload("res://shaders/CurtainLace.gdshader")
	drops.render_priority = 1
	paint.set_shader_parameter("solid",1.)
	drops.set_shader_parameter("solid",2.)
	if cover:
		set_cover(cover[0],cover[1])

static func set_cover(map: Texture2D,area: Vector4) -> void:
	cover = [map,area]
	if drops:
		drops.set_shader_parameter("roof_map",map)
		drops.set_shader_parameter("roof_area",area)

## 창 하나를 적어 둔다. 발이나 장지가 있는 창은 그림으로 둔다.
static func note(node: MeshInstance3D,face: Basis,middle: Vector3,size: Vector2,code: int,row: int) -> void:
	var seed := code/255.
	if fposmod(seed*173.3,1.)<.30 and size.x>.42 and size.y>.32:
		return
	if sizes.is_empty():
		sizes = JSON.parse_string(FileAccess.get_file_as_string(HareInteriors.FACTS)).sizes
	var pick := fposmod(seed*173.9,1.)
	var id := int(pick*9.99)
	if size.y>1.5:
		id = [0,1,2,7,8,9][int(pick*5.99)]
	elif size.x<1.1 or size.y<.8:
		id = [3,4,5,6][int(pick*3.99)]
	var hall := Vector2(sizes[id][0],sizes[id][1])
	var fit := minf(1.,minf((hall.x-.1)/size.x,(hall.y-.1)/size.y))
	var pane := size*fit
	var sill := .05 if size.y>1.5 else clampf(2.02-pane.y,.3,1.25)
	var center := Vector2(hall.x*.5+(fposmod(seed*211.7,1.)-.5)*(hall.x-pane.x-.1),sill+pane.y*.5)
	var flip := 1.
	if fposmod(seed*389.3,1.)<.5:
		flip = -1.
		center.x = hall.x-center.x
	var where := node.global_transform if node.is_inside_tree() else node.transform
	face = (where.basis*face).orthonormalized()
	middle = where*middle
	var spread := face*Basis.from_scale(Vector3(flip,1.,1.)/fit)
	var custom := Color(code+256*(row&7) if row>=0 else code,size.x,size.y,(row>>3) if row>=0 else -1)
	var key := Vector2i((Vector2(middle.x,middle.z)/CELL).floor())
	if not spots.has(key):
		spots[key] = []
	spots[key].append([middle,face.z,id,Transform3D(spread,middle-spread*Vector3(center.x,center.y,0)),Color(center.x,center.y,id),custom,weakref(node),
		Transform3D(face*Basis.from_scale(Vector3(size.x,size.y,1.)),middle)])

func _ready() -> void:
	stage = self
	name = "PaneRooms"
	for i in NAMES.size():
		groups.append(row(solid(i),paint))
	var sheet := QuadMesh.new()
	wet = row(sheet,drops)
	# 그림은 뒤에서 읽어 켤 때 멈추지 않게 한다.
	task = WorkerThreadPool.add_task(fetch)

func _exit_tree() -> void:
	if task>=0:
		WorkerThreadPool.wait_for_task_completion(task)
	if stage==self:
		stage = null

func row(shape: Mesh,look: ShaderMaterial) -> MultiMesh:
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.use_colors = true
	group.use_custom_data = true
	group.mesh = shape
	group.instance_count = MOST
	group.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = group
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(node)
	return group

static func solid(id: int) -> ArrayMesh:
	var raw := FileAccess.get_file_as_bytes(SHAPE % NAMES[id])
	var shape := ArrayMesh.new()
	if raw.size()<16 or raw.slice(0,4).get_string_from_ascii()!="PR01":
		push_warning("[panes] 방 모형이 없음 "+NAMES[id])
		return shape
	var points := raw.decode_u32(4)
	var corners := raw.decode_u32(8)
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = raw.slice(12,12+points*12).to_vector3_array()
	data[Mesh.ARRAY_TEX_UV] = raw.slice(12+points*12,12+points*20).to_vector2_array()
	data[Mesh.ARRAY_INDEX] = raw.slice(12+points*20,12+points*20+corners*4).to_int32_array()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return shape

func fetch() -> void:
	for part in 2:
		for id in NAMES.size():
			var image := Image.load_from_file(ProjectSettings.globalize_path(PICTURE % [NAMES[id],["day","lamp"][part]]))
			if not image:
				return
			image.generate_mipmaps()
			image.compress(Image.COMPRESS_S3TC,Image.COMPRESS_SOURCE_SRGB)
			pages[part].append(image)
	hand_over.call_deferred()

func hand_over() -> void:
	for part in 2:
		var book := Texture2DArray.new()
		book.create_from_images(pages[part])
		paint.set_shader_parameter(["solid_day","solid_lamp"][part],book)
	pages.clear()
	WorkerThreadPool.wait_for_task_completion(task)
	task = -1

func _process(delta: float) -> void:
	wait -= delta
	if wait>0. or task>=0:
		return
	wait = .1
	var camera := get_viewport().get_camera_3d()
	var near: Array = []
	if camera and HareInteriors.on:
		var eye := camera.global_position
		var home := Vector2i((Vector2(eye.x,eye.z)/CELL).floor())
		for x in range(-1,2):
			for z in range(-1,2):
				for one: Array in spots.get(home+Vector2i(x,z),[]):
					var gap: Vector3 = eye-one[0]
					var node: Node3D = one[6].get_ref()
					if gap.length()<REACH+one[5].g*.5 and gap.dot(one[1])>0. and node and node.is_visible_in_tree():
						near.append([gap.length(),one])
	near.sort_custom(func(a: Array,b: Array) -> bool: return a[0]<b[0])
	near.resize(mini(near.size(),MOST))
	var marks := PackedInt32Array()
	for one: Array in near:
		marks.append(hash(one[1][0]))
	marks.sort()
	if marks==now:
		return
	now = marks
	var count := PackedInt32Array()
	count.resize(NAMES.size())
	var reach := AABB(global_position,Vector3.ZERO)
	for i in near.size():
		var one: Array = near[i][1]
		put(groups[one[2]],count[one[2]],one[3],one[4],one[5])
		count[one[2]] += 1
		put(wet,i,one[7],Color(0,0,0),one[5])
		reach = AABB(one[0],Vector3.ZERO) if i==0 else reach.expand(one[0])
	for id in NAMES.size():
		groups[id].visible_instance_count = count[id]
		groups[id].custom_aabb = reach.grow(5.)
	wet.visible_instance_count = near.size()
	wet.custom_aabb = reach.grow(3.)

static func put(group: MultiMesh,i: int,where: Transform3D,tint: Color,custom: Color) -> void:
	group.set_instance_transform(i,where)
	group.set_instance_color(i,tint)
	group.set_instance_custom_data(i,custom)
