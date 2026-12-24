class_name HareAfloat extends Node3D
## 물에 뜬 것과 그것이 비친 모습. 배는 바람에 맞춰 흔들리고, 수면 밑에서 올려다본 그림을 따로 찍어 바다(Channel.gdshader)에 비춘다.
## 비친 그림의 세계에는 배와 등대, 맞은편 뭍만 세운다. 그림자를 다시 만들지 않으므로 값이 싸다.
const LEVEL := .25
# 이보다 멀거나 높은 곳에서는 배가 작아 비친 그림을 찍지 않는다.
const REACH := 70.
const HIGH := 16.
const HULLS := 10
static var wind := 3.
var town: Node3D
var water: ShaderMaterial
var view: SubViewport
var eye := Camera3D.new()
var sun := DirectionalLight3D.new()
var fill := DirectionalLight3D.new()
var twins: Array[RID] = []
var sources: Array[GeometryInstance3D] = []
# 움직이는 것만 매 프레임 자리를 맞춘다.
var moving: Array[int] = []
var boats: Array[Node3D] = []
var buoys: Array[Node3D] = []
var spots := PackedVector2Array()
var shown := 0.
var dressed: Node

## 매어 둔 작은 배가 원래 자리에서 벗어난 만큼. 물결은 배보다 짧아 오르내림은 작고, 옆으로 구르는 폭이 바람을 따라 커진다.
## 부두에 양 끝을 묶은 배(tied)는 돌아가지 않고 덜 구른다.
static func pose(c: float,turn: float,tied := false) -> Transform3D:
	var lift := (.018+.007*wind)*(.7*sin(2.3*c+turn)+.45*sin(3.7*c+turn*2.3))
	var roll := (.008+.0050*wind)*(.75*sin(2.05*c+turn*1.7)+.35*sin(3.1*c+turn))
	var pitch := (.004+.0016*wind)*sin(2.6*c+turn*.9)
	var yaw := (.010+.0035*wind)*sin(.41*c+turn*1.3)
	if tied:
		yaw = 0.
		roll *= .6
	return Transform3D(Basis.from_euler(Vector3(roll,yaw,pitch)),Vector3(0,lift,0))

func build(target: Node3D,channel: ShaderMaterial,dock: Node3D) -> void:
	town = target
	water = channel
	# 이름이 겹치는 배는 엔진이 이름을 바꾸므로, 바다 쪽 보도가 들고 있는 목록에서 바로 가져온다.
	var walk := town.find_child("SeaSide",true,false)
	if walk:
		for node: Node3D in walk.floats:
			(buoys if node is MeshInstance3D else boats).append(node)
	if dock and dock.get("boat"):
		boats.append(dock.boat)
	for x in range(-32,33,4):
		for z in [8.,24.,40.]:
			if dock:
				var p := dock.to_global(Vector3(x,0,z))
				spots.append(Vector2(p.x,p.z))
	view = SubViewport.new()
	view.world_3d = World3D.new()
	view.transparent_bg = true
	view.use_hdr_2d = true
	view.positional_shadow_atlas_size = 0
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(view)
	view.add_child(eye)
	eye.current = true
	for lamp: DirectionalLight3D in [sun,fill]:
		lamp.shadow_enabled = false
		view.add_child(lamp)
	eye.environment = Environment.new()
	stand()
	water.set_shader_parameter("mirror_view",view.get_texture())
	town.weather.changed.connect(func(_kind: String) -> void: dress.call_deferred())

func stand() -> void:
	var roots: Array[Node] = []
	roots.append_array(boats)
	roots.append_array(buoys)
	for name_: String in ["Ferry","Tug","RedLight","WhiteLight"]:
		var found := town.find_child(name_,true,false)
		if found:
			roots.append(found)
	for node: Node in town.find_children("Coast*","MeshInstance3D",true,false):
		roots.append(node)
	for root: Node in roots:
		var parts := root.find_children("*","GeometryInstance3D",true,false)
		if root is GeometryInstance3D:
			parts.append(root)
		for node: GeometryInstance3D in parts:
			var shape: Resource = node.mesh if node is MeshInstance3D else node.multimesh if node is MultiMeshInstance3D else null
			if not shape or not node.visible or node in sources:
				continue
			var twin := RenderingServer.instance_create2(shape.get_rid(),view.world_3d.scenario)
			RenderingServer.instance_set_transform(twin,node.global_transform)
			RenderingServer.instance_geometry_set_cast_shadows_setting(twin,RenderingServer.SHADOW_CASTING_SETTING_OFF)
			if not node.name.begins_with("Coast") and not root.name.contains("Light"):
				moving.append(twins.size())
			twins.append(twin)
			sources.append(node)
	dress()

## 재질은 마감(Finish.gd)이 바꿔 끼울 수 있어, 켤 때와 날씨가 바뀔 때 다시 읽는다.
func dress() -> void:
	dressed = town.fresh_look
	for i in twins.size():
		var node := sources[i]
		if not is_instance_valid(node):
			continue
		var whole := node.material_override
		RenderingServer.instance_geometry_set_material_override(twins[i],whole.get_rid() if whole else RID())
		if node is not MeshInstance3D:
			continue
		for s in node.mesh.get_surface_count():
			var part: Material = node.get_surface_override_material(s)
			RenderingServer.instance_set_surface_override_material(twins[i],s,part.get_rid() if part else RID())
	var from: Environment = town.camera.environment
	var env := eye.environment
	# 하늘은 수면이 직접 비추므로 배경은 비워 두고 빛만 받는다.
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.sky = from.sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = from.ambient_light_sky_contribution
	env.ambient_light_color = from.ambient_light_color
	env.ambient_light_energy = from.ambient_light_energy
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR

func near(at: Vector3) -> float:
	var best := INF
	for p in spots:
		best = minf(best,p.distance_to(Vector2(at.x,at.z)))
	return (1.-smoothstep(REACH*.7,REACH,best))*(1.-smoothstep(HIGH*.7,HIGH,at.y))

func _process(_delta: float) -> void:
	if not view:
		return
	wind = town.weather.wind
	if dressed!=town.fresh_look:
		dress()
	var hulls: Array[Vector4] = []
	for boat in boats:
		if hulls.size()<HULLS and is_instance_valid(boat):
			var at := boat.global_position
			var along := boat.global_basis.x
			hulls.append(Vector4(at.x,at.z,along.x,along.z))
	while hulls.size()<HULLS:
		hulls.append(Vector4(-5000,-5000,1,0))
	water.set_shader_parameter("hulls",hulls)
	var main := town.camera as Camera3D
	shown = near(main.global_position)
	water.set_shader_parameter("mirror_on",shown)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if shown>0. else SubViewport.UPDATE_DISABLED
	if shown<=0.:
		return
	var size := Vector2i(main.get_viewport().get_visible_rect().size*.6)
	if view.size!=size:
		view.size = size
	# 물 밑으로 뒤집은 자리에서 올려다보면, 위아래만 바뀐 비친 그림이 된다.
	var from := main.global_transform
	var look := from.basis.get_euler()
	eye.global_transform = Transform3D(Basis.from_euler(Vector3(-look.x,look.y,0)),Vector3(from.origin.x,2.*LEVEL-from.origin.y,from.origin.z))
	eye.fov = main.fov
	eye.keep_aspect = main.keep_aspect
	eye.near = main.near
	eye.far = main.far
	copy_light(sun,town.sunlight)
	copy_light(fill,town.bounce)
	for i in moving:
		if is_instance_valid(sources[i]):
			RenderingServer.instance_set_transform(twins[i],sources[i].global_transform)

func copy_light(to: DirectionalLight3D,from: DirectionalLight3D) -> void:
	to.global_basis = from.global_basis
	to.light_color = from.light_color
	to.light_energy = from.light_energy
	to.light_specular = 0.
	to.visible = from.visible

func _exit_tree() -> void:
	for twin in twins:
		RenderingServer.free_rid(twin)
	twins.clear()
