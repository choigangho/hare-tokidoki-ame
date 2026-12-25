class_name HareLamps extends Node3D
## 가로등과 보안등. 어두워지면 등갓이 밝아지고, 가까운 것 몇 개만 진짜 조명으로 길을 비춘다.
## 거리 소품(HareStreetProps)의 등은 저절로 찾는다. 코드로 빚은 가로등은 짓는 자리에서 HareLamps.mark 를 한 줄 부른다.
## 등이 없는 전봇대에는 보안등을 단다. 낮 모습은 사진에 맞춰 두었으므로 이 등은 어두울 때만 보인다.
const GROUP := "street_lamps"
const TUBES := "tired_tubes"
# 등이 달린 거리 소품과 그 등의 재질 이름
const HEADS := {"pole_lamp":"lens","pole_lamp_slim":"lens","lane_pole_lamp":"lens","lamp_tilt":"lens","lamp_hook":"globe"}
# 전봇대의 새 보안등은 흰빛, 갓을 씌운 옛 등은 전구 빛깔이다.
const COOL := Color(.86,.93,1.)
const WARM := Color(1.,.74,.44)
# 모바일 렌더러는 물건 하나를 조명 여덟 개까지만 비춘다. 가게의 등 몫을 남긴다.
const POOL := 6
const REACH := 42.
# 가로등에 견준 현관 등의 세기
const PORCH := .28
# 보안등을 새로 달 때 이미 있는 등과 띄우는 거리(m)
const APART := 14.
# 수명이 다해 이따금 깜빡이는 보안등(x, z). 가장 가까운 등이 맡는다. 눈에 거슬리지 않게 몇 곳만 둔다.
# 빛 원뿔이 닿는 거리(m)와 밝기
const SHAFT := 5.5
const SHAFT_POWER := 3.
const TIRED := [[203.2,-121.],[348.3,-182.5],[34.5,-95.9]]
## 등 밑에 퍼지는 빛과 깜빡임을 켤지. 견줄 때 --no-lamp-air 나 F1 창으로 끈다.
static var airy := "--no-lamp-air" not in OS.get_cmdline_user_args()
static var boxes := {}
var town: Node3D
var spots: Array[Dictionary] = []
# 전봇대에 새로 단 보안등
var added: MultiMeshInstance3D
# 등 밑의 공기에 퍼지는 빛. 등 하나가 원뿔 하나다.
var shafts: MultiMeshInstance3D
var shaft_paint: ShaderMaterial
# 원뿔의 차례에 맞춘 등의 번호와, 깜빡이는 등마다의 지금 밝기
var shafted: Array[int] = []
var tired := {}
var tubes: Array[MeshInstance3D] = []
var clock := 0.
# 등의 번호마다 빛나는 알이 놓인 자리(묶음, 차례)
var bulb_of := {}
var bulbs: Array[MultiMeshInstance3D] = []
var paints: Array[StandardMaterial3D] = []
var tints: Array[Color] = []
var pool: Array[SpotLight3D] = []
var held: Array[int] = []
## 0 꺼짐, 1 다 켜짐. 하늘(Sky.gd)이 넣는다.
var lit := 0.

## 코드로 빚은 가로등의 등을 적어 둔다. at 은 parent 기준 등의 가운데, size 는 등의 크기(m)다.
static func mark(parent: Node3D,at: Vector3,size: Vector3,cool := false) -> void:
	place(parent,Transform3D(Basis.IDENTITY,at),size,cool,1.)

## 집 현관의 작은 등. 문 앞 몇 걸음만 비춘다. at 의 축은 등갓의 방향이다.
static func porch(parent: Node3D,at: Transform3D,size: Vector3) -> void:
	place(parent,at,size,false,PORCH)

static func place(parent: Node3D,at: Transform3D,size: Vector3,cool: bool,power: float) -> void:
	var spot := Marker3D.new()
	spot.transform = at
	spot.set_meta("power",power)
	spot.set_meta("size",size)
	spot.set_meta("cool",cool)
	spot.add_to_group(GROUP)
	parent.add_child(spot)

## 수명이 다한 형광등 하나. 묶음에서 떼어 재질을 따로 주고, 낮에도 켜져 있으므로 늘 깜빡인다.
static func tire_tube(parent: Node3D,shape: PrimitiveMesh,paint: StandardMaterial3D,at: Transform3D) -> void:
	var own := shape.duplicate() as PrimitiveMesh
	own.material = paint.duplicate()
	var tube := MeshInstance3D.new()
	tube.mesh = own
	tube.transform = at
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tube.set_meta("full",paint.emission_energy_multiplier)
	tube.add_to_group(TUBES)
	parent.add_child(tube)

## 등 재질의 이름은 공통 마감(Finish.gd)을 입으면 사라진다. 그 전에 등의 자리와 크기를 재 둔다.
static func measure() -> void:
	for key: String in HEADS:
		if HareStreetProps.meshes.has(key):
			box_of(key)

static func box_of(key: String) -> AABB:
	if not boxes.has(key):
		boxes[key] = head(HareStreetProps.mesh(key),HEADS[key])
	return boxes[key]

func build(target: Node3D) -> void:
	town = target
	for node: Marker3D in town.get_tree().get_nodes_in_group(GROUP):
		if town.is_ancestor_of(node):
			spots.append({"at":node.global_transform,"size":node.get_meta("size"),"cool":node.get_meta("cool"),"power":node.get_meta("power")})
	var known := {}
	for key: String in HEADS:
		if HareStreetProps.meshes.has(key):
			known[HareStreetProps.meshes[key]] = box_of(key)
	for node: MultiMeshInstance3D in town.find_children("*","MultiMeshInstance3D",true,false):
		if not node.multimesh or not known.has(node.multimesh.mesh):
			continue
		var box: AABB = known[node.multimesh.mesh]
		for i in node.multimesh.instance_count:
			var place := node.global_transform*node.multimesh.get_instance_transform(i)
			spots.append({"at":place*Transform3D(Basis.IDENTITY,box.get_center()),"size":box.size,"cool":box.size.x<.4 and node.multimesh.mesh!=HareStreetProps.meshes.get("lamp_hook"),"power":1.})
	add_to_poles()
	for node: MeshInstance3D in town.get_tree().get_nodes_in_group(TUBES):
		if town.is_ancestor_of(node):
			tubes.append(node)
	tire()
	hang_shafts()
	for cool: bool in [false,true]:
		var mine := spots.filter(func(s: Dictionary) -> bool: return s.cool==cool)
		if not mine.is_empty():
			glass(mine,COOL if cool else WARM)
	for i in POOL:
		var light := SpotLight3D.new()
		light.rotation_degrees.x = -90.
		light.spot_range = 17.
		light.spot_angle = 72.
		light.spot_angle_attenuation = .8
		light.spot_attenuation = .75
		# light_size 를 주면 켜는 순간 모든 재질의 셰이더를 새로 번역하고, 그 뒤로도 비용이 크다. 번짐은 blur 로만 낸다.
		light.shadow_blur = 1.6
		light.shadow_enabled = true
		light.shadow_bias = .06
		light.distance_fade_enabled = true
		light.distance_fade_begin = REACH-14.
		light.distance_fade_length = 12.
		light.distance_fade_shadow = 16.
		light.visible = false
		add_child(light)
		pool.append(light)
		held.append(-1)

# 전봇대의 밑동. 거리 소품의 전봇대와 전선 줄(SchoolLine.gd)의 콘크리트 기둥을 함께 찾는다.
func pole_feet() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var prop: Mesh = HareStreetProps.meshes.get("pole")
	for node: MultiMeshInstance3D in town.find_children("*","MultiMeshInstance3D",true,false):
		if not node.multimesh or not node.multimesh.mesh or node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var pipe := node.multimesh.mesh as CylinderMesh
		if node.multimesh.mesh!=prop and not (pipe and is_equal_approx(pipe.top_radius,.61)):
			continue
		for i in node.multimesh.instance_count:
			var place := node.global_transform*node.multimesh.get_instance_transform(i)
			var tall := place.basis.y.length()
			if pipe and tall<6.:
				continue
			out.append(place.origin-(place.basis.y*.5 if pipe else Vector3.ZERO))
	return out

func add_to_poles() -> void:
	var shape := HareStreetProps.mesh("pole_lamp")
	var lens := box_of("pole_lamp")
	var places: Array[Transform3D] = []
	for foot in pole_feet():
		if spots.any(func(s: Dictionary) -> bool: return s.power==1. and Vector2(s.at.origin.x-foot.x,s.at.origin.z-foot.z).length()<APART):
			continue
		var place := Transform3D(Basis(Vector3.UP,open_side(foot)),foot)
		places.append(place)
		spots.append({"at":place*Transform3D(Basis.IDENTITY,lens.get_center()),"size":lens.size,"cool":true,"power":1.})
	if places.is_empty():
		return
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = shape
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i,places[i])
		many.set_instance_color(i,Color.WHITE)
	added = MultiMeshInstance3D.new()
	added.multimesh = many
	added.visible = false
	add_child(added)

# 둘레에서 걸을 수 있는 바닥이 가장 넓게 이어지는 쪽. 등의 팔은 로컬 +x 로 뻗는다.
func open_side(foot: Vector3) -> float:
	var walker: HareWalk = town.walker
	var was: float = walker.foot_y
	walker.foot_y = foot.y
	var way := Vector2.ZERO
	for k in 16:
		var out := Vector2.from_angle(TAU*k/16.)
		for far: float in [1.,2.,3.,4.5]:
			var p := Vector2(foot.x,foot.z)+out*far
			var h: float = walker.height_at(p)
			if not is_finite(h) or absf(h-foot.y)>.3+far*.3 or walker.near_obstacle(p):
				break
			way += out
	walker.foot_y = was
	return -way.angle()

# 등 재질을 입은 면만 재서 등의 자리와 크기를 얻는다.
static func head(shape: Mesh,name: String) -> AABB:
	for s in shape.get_surface_count():
		if shape.surface_get_material(s).resource_name==name:
			var at: PackedVector3Array = shape.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			var box := AABB(at[0],Vector3.ZERO)
			for p in at:
				box = box.expand(p)
			return box
	return shape.get_aabb()

# 켜졌을 때만 보이는 빛나는 알. 등갓보다 조금 크게 덮는다.
func glass(mine: Array,tint: Color) -> void:
	var ball := SphereMesh.new()
	ball.radius = .5
	ball.height = 1.
	ball.radial_segments = 16
	ball.rings = 8
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = tint
	paint.vertex_color_use_as_albedo = true
	paint.disable_fog = false
	ball.material = paint
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = ball
	many.instance_count = mine.size()
	for i in mine.size():
		var place: Transform3D = mine[i].at
		many.set_instance_color(i,Color.WHITE)
		bulb_of[spots.find(mine[i])] = [bulbs.size(),i]
		many.set_instance_transform(i,place*Transform3D(Basis.from_scale(mine[i].size*(1.12 if mine[i].power==1. else 1.3)),Vector3.ZERO))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = HareCover.SCREEN
	node.visible = false
	add_child(node)
	bulbs.append(node)
	paints.append(paint)
	tints.append(tint)

# 자리표에 가장 가까운 등을 깜빡이는 등으로 삼는다.
func tire() -> void:
	for spot: Array in TIRED:
		var best := -1
		var least := 6.
		for i in spots.size():
			var at: Vector3 = spots[i].at.origin
			var d := Vector2(at.x-spot[0],at.z-spot[1]).length()
			if spots[i].power==1. and d<least:
				least = d
				best = i
		if best>=0:
			tired[best] = 1.

# 등마다 아래로 벌어진 원뿔을 세운다. 뒷면만 그리므로 빛 속에 들어가도 끊기지 않는다.
func hang_shafts() -> void:
	for i in spots.size():
		if spots[i].power==1.:
			shafted.append(i)
	if shafted.is_empty():
		return
	var cone := CylinderMesh.new()
	cone.top_radius = .02
	cone.bottom_radius = 1.45
	cone.height = 1.
	cone.radial_segments = 20
	cone.rings = 1
	var arrays := cone.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for k in points.size():
		points[k].y -= .5
	arrays[Mesh.ARRAY_VERTEX] = points
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	shaft_paint = ShaderMaterial.new()
	shaft_paint.shader = HareBeam.SHAFT
	shaft_paint.set_shader_parameter("lamp",true)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = shape
	many.instance_count = shafted.size()
	for k in shafted.size():
		var spot := spots[shafted[k]]
		many.set_instance_transform(k,Transform3D(Basis.from_scale(Vector3.ONE*SHAFT),under(spot)))
		many.set_instance_custom_data(k,Color(float(spot.cool),1.,0.))
	shafts = MultiMeshInstance3D.new()
	shafts.multimesh = many
	shafts.material_override = shaft_paint
	shafts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 반사 상자와 지붕 지도에는 찍히지 않는다.
	shafts.layers = HareCover.SCREEN
	shafts.visible = false
	add_child(shafts)

static func under(spot: Dictionary) -> Vector3:
	return spot.at.origin-Vector3.UP*(spot.size.y*.5+.04)

## 이따금 두 번 까무룩 어두워지는 등의 밝기. 1초에 세 번 넘게 번쩍이지 않는다. turn 은 등마다 다른 0~1 의 수.
static func falter(t: float,turn: float) -> float:
	var span := 11.+13.*turn
	var u := fposmod(t+span*turn,span)
	var first := smoothstep(0.,.05,u)*(1.-smoothstep(.10,.30,u))
	var second := smoothstep(.62,.70,u)*(1.-smoothstep(.82,1.25,u))
	return 1.-.62*first-.38*second

## 하늘의 어둡기에 맞춰 켠다. roof 는 Sky.gd 의 천창 밝기다. 비 오는 낮에는 켜지 않는다.
func follow(roof: float,on: bool) -> void:
	lit = 1.-smoothstep(.15,.37,roof) if on else 0.
	for i in bulbs.size():
		bulbs[i].visible = lit>.01
		paints[i].albedo_color = tints[i]*(2.*lit)
	if added:
		added.visible = lit>.01
	if shafts:
		var s: Dictionary = town.sky.state
		# 맑은 밤에는 갓 밑만 옅게 뿌옇고, 안개와 비가 짙을수록 원뿔이 드러난다.
		var murk: float = .035+.10*s.haze+.10*s.mist+.05*town.weather.wet
		shaft_paint.set_shader_parameter("murk",murk)
		var strong := lit*SHAFT_POWER
		for tone: Array in [["cool",COOL],["warm",WARM]]:
			var c: Color = tone[1].srgb_to_linear()
			shaft_paint.set_shader_parameter(tone[0],Vector3(c.r,c.g,c.b)*strong)
		shafts.visible = airy and lit>.01
	pick()

## 빛 원뿔과 깜빡임을 켜고 끈다.
func set_airy(on: bool) -> void:
	airy = on
	if shafts:
		shafts.visible = airy and lit>.01
	waver()
	pick()

func _process(delta: float) -> void:
	clock += delta
	for i in tubes.size():
		if not is_instance_valid(tubes[i]):
			continue
		var paint := tubes[i].mesh.surface_get_material(0) as StandardMaterial3D
		paint.emission_energy_multiplier = float(tubes[i].get_meta("full"))*(falter(clock,.37+i*.29) if airy else 1.)
	if lit>.01:
		waver()
		pick()

# 밝기가 달라진 등만 고쳐 넣는다.
func waver() -> void:
	for i: int in tired:
		var now := falter(clock,fposmod(i*.618,1.)) if airy else 1.
		if absf(now-tired[i])<.004:
			continue
		tired[i] = now
		if shafts:
			shafts.multimesh.set_instance_custom_data(shafted.find(i),Color(float(spots[i].cool),now,0.))
		var place: Array = bulb_of[i]
		(bulbs[place[0]].multimesh).set_instance_color(place[1],Color(now,now,now))

# 가까운 등에 조명을 나눠 준다. 이미 맡은 등은 그대로 두어 깜빡이지 않게 한다.
func pick() -> void:
	if lit<=.01:
		for light in pool:
			light.visible = false
		held.fill(-1)
		return
	var eye: Vector3 = town.camera.global_position
	var near: Array = []
	for i in spots.size():
		var d: float = eye.distance_to(spots[i].at.origin)
		if d<REACH:
			near.append([d,i])
	near.sort()
	var want := near.slice(0,POOL).map(func(n: Array) -> int: return n[1])
	for k in POOL:
		if held[k] not in want:
			held[k] = -1
	for i: int in want:
		if i not in held:
			held[held.find(-1)] = i
	# 자리가 모자라 갈아타는 거리에서는 미리 어둡게 해 둔다.
	var edge: float = near[POOL][0] if near.size()>POOL else REACH
	for k in POOL:
		var light := pool[k]
		light.visible = held[k]>=0
		if held[k]<0:
			continue
		var spot := spots[held[k]]
		light.global_position = under(spot)
		light.light_color = COOL if spot.cool else WARM
		light.spot_range = 17. if spot.power==1. else 9.
		light.light_energy = lit*tired.get(held[k],1.)*spot.power*(13. if spot.cool else 9.)*(1.-smoothstep(edge*.82,edge,eye.distance_to(spot.at.origin)))
