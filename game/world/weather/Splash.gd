class_name HareSplash extends MeshInstance3D
## 처마에서 넘쳐 떨어지는 물줄기와 웅덩이를 밟은 자리. 물줄기의 양은 비보다 늦게 줄어드는 HareWeather.flow 를 따른다.
# 물줄기를 찾는 둘레(m). 지도의 한 칸은 .25m
const REACH := 12.5
# 물줄기가 휘는 마디
const BENDS := 4
# 한 번 디딜 때 튀는 방울
const DROPS := 26
# 걸음의 폭과 두 발의 사이(m)
const STRIDE := .68
const APART := .11
var town: Node3D
var paint := ShaderMaterial.new()
# 고인 물의 비침(Mirror.gdshader). 밟은 자리의 물결을 함께 받는다.
var pane: ShaderMaterial
var treads := PackedVector4Array()
var clock := 0.
var turn := 0
var last := Vector2(INF,INF)
var gone := 0.

func _init() -> void:
	treads.resize(8)
	treads.fill(Vector4(0,-1000,0,-100))
	var at := PackedVector3Array()
	var uv := PackedVector2Array()
	var order := PackedInt32Array()
	var half := int(REACH*4.)
	for y in range(-half,half):
		for x in range(-half,half):
			if Vector2(x+.5,y+.5).length()>half:
				continue
			for what in 3:
				strip(at,uv,order,Vector3(x,what,y),BENDS if what==0 else 1)
	for i in treads.size():
		for k in DROPS:
			strip(at,uv,order,Vector3(i,3,k),1)
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = at
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_INDEX] = order
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	shape.custom_aabb = AABB(Vector3(-2000,-500,-2000),Vector3(4000,1000,4000))
	mesh = shape
	paint.shader = preload("res://shaders/Splash.gdshader")
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	layers = HareCover.SCREEN
	visible = false

static func strip(at: PackedVector3Array,uv: PackedVector2Array,order: PackedInt32Array,p: Vector3,parts: int) -> void:
	var first := at.size()
	for i in parts+1:
		for side in 2:
			at.append(p)
			uv.append(Vector2(side,float(i)/parts))
	for i in parts:
		for k: int in [0,1,3,0,3,2]:
			order.append(first+2*i+k)

func build(target: Node3D,mirror: ShaderMaterial) -> void:
	town = target
	pane = mirror

func set_cover(map: Texture2D,area: Vector4) -> void:
	paint.set_shader_parameter("finish_cover",map)
	paint.set_shader_parameter("finish_area",area)

## 지붕의 재질. 물줄기는 기와와 양철에서만 떨어진다.
func set_skins(image: Image) -> void:
	paint.set_shader_parameter("skins",ImageTexture.create_from_image(image))

## 발을 디딘다. 물이 고인 자리인지는 셰이더가 웅덩이 지도로 가린다.
func tread(at: Vector3) -> void:
	treads[turn] = Vector4(at.x,at.y,at.z,clock)
	turn = (turn+1)%treads.size()
	for mat in [paint,pane]:
		mat.set_shader_parameter("treads",treads)

func walk() -> void:
	var here := Vector2(town.camera.global_position.x,town.camera.global_position.z)
	var moved := here-last if last.is_finite() else Vector2(INF,0)
	last = here
	# 순간 이동과 제자리는 걸음으로 치지 않는다.
	if moved.length()>1.5 or moved.length()<.0005:
		return
	gone += moved.length()
	if gone<STRIDE:
		return
	gone = fmod(gone,STRIDE)
	var side := moved.normalized().orthogonal()*(APART if turn%2==0 else -APART)
	tread(Vector3(here.x+side.x,town.walker.foot_y,here.y+side.y))

func _process(delta: float) -> void:
	clock += delta
	var weather: HareWeather = town.weather
	visible = "rain" in HareAir.wanted and weather.wet>.08
	if not visible:
		return
	if not town.preview:
		walk()
	for mat in [paint,pane]:
		mat.set_shader_parameter("tread_now",clock)
