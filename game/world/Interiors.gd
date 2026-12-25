class_name HareInteriors
## 창문 속 방(shaders/Interior.gdshaderinc). 집의 창과 가게 유리가 같은 셰이더와 같은 그림 다섯 장을 나눠 쓴다.
## 방의 모양은 tools/windows/rooms.py 에 있고, 켤 때는 --window-rooms 나 F1 창을 쓴다.
const FACTS := "res://assets/rooms/panes.json"
const PICTURE := "res://assets/rooms/panes_%s.png"
# 가게 유리에 고르는 방. 차례는 rooms.py 의 ROOMS 와 같다.
const SHOPS := {"florist":10,"closed":11,"grocer":12,"books":13,"office":14,"cafe":15}
# 마을의 집 창이 모두 바뀌므로 전후 그림을 보고 정할 때까지 꺼 둔다.
static var on := "--window-rooms" in OS.get_cmdline_user_args()
# 밤 창에 비치는 텔레비전 불빛과 유리의 빗방울
static var stirring := "--still-windows" not in OS.get_cmdline_user_args()
static var wired: Array[WeakRef] = []
static var sizes := PackedVector4Array()
static var plain: ShaderMaterial

## Window.gdshader 를 쓰는 재질에 방 그림을 넣는다.
static func wire(glass: ShaderMaterial) -> ShaderMaterial:
	if sizes.is_empty():
		var facts: Variant = JSON.parse_string(FileAccess.get_file_as_string(FACTS))
		if not facts is Dictionary:
			push_warning("[panes] 창문 속 방 그림이 없음")
			return glass
		for i: int in facts.sizes.size():
			var size: Array = facts.sizes[i]
			# 잎이 무성한 꽃집은 물건을 두껍게 쳐야 잎 사이가 점점이 뚫리지 않는다.
			sizes.append(Vector4(size[0],size[1],size[2],.3 if i==SHOPS.florist else .2))
	for part: String in ["day","lamp","day_back","lamp_back","deep"]:
		glass.set_shader_parameter("room_"+part,HarePictures.file(ProjectSettings.globalize_path(PICTURE % part)))
	glass.set_shader_parameter("room_size",sizes)
	glass.set_shader_parameter("rooms",float(on))
	glass.set_shader_parameter("stirring",float(stirring))
	wired.append(weakref(glass))
	return glass

static func turn(value: bool) -> void:
	on = value
	tell("rooms",on)
	HareCurtains.show(on)

static func stir(value: bool) -> void:
	stirring = value
	tell("stirring",stirring)
	HareCurtains.tell("stirring",float(value))

static func tell(key: StringName,value: bool) -> void:
	for held in wired:
		var glass: ShaderMaterial = held.get_ref()
		if glass:
			glass.set_shader_parameter(key,float(value))

## 구역 파일이 스스로 세운 창에 쓰는 유리. 모두 한 재질을 나눠 쓴다.
static func glass() -> ShaderMaterial:
	if not plain:
		plain = ShaderMaterial.new()
		plain.shader = preload("res://shaders/Window.gdshader")
		wire(plain)
	return plain

## 창 한 장을 tool 에 더한다. frame 의 가운데가 창의 가운데, +z 가 바깥이다. dice 는 창마다 다른 0~1 의 수.
static func pane(tool: SurfaceTool,frame: Transform3D,size: Vector2,dice: float) -> void:
	sheet(tool,frame,size,clampf(dice,.001,.999),0.)

## 가게 유리 뒤에 방을 둔다. at 은 방 안에서 유리가 놓인 자리로, 0 이면 왼쪽 벽, 1 이면 오른쪽 벽에 붙는다.
static func shop(tool: SurfaceTool,frame: Transform3D,size: Vector2,room: String,at := .5) -> void:
	sheet(tool,frame,size,(SHOPS[room]+clampf(at,.03,.97))/16.,6.)

static func sheet(tool: SurfaceTool,frame: Transform3D,size: Vector2,code: float,kind: float) -> void:
	for uv: Vector2 in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.RIGHT]:
		tool.set_color(Color(code,size.x/6.,size.y/4.))
		tool.set_normal(frame.basis.z.normalized())
		tool.set_uv(uv+Vector2(kind,0))
		tool.add_vertex(frame*Vector3((uv.x-.5)*size.x,(uv.y-.5)*size.y,0))
