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
# 물결의 시계(초). 셰이더와 배가 함께 읽는다.
var clock := 0.
var offing: Image
var slopes: Array[PackedFloat32Array] = []
var turn := 0
# 물 위로 나온 만큼만 남긴 모양. 잠긴 데까지 비치면 부표 둘레에 큰 그늘이 생긴다.
var cut := {}
# 떠 있는 것마다 지금 타고 있는 물결(HareSwell.ride)
static var riding := {}

## 매어 둔 작은 배가 원래 자리에서 벗어난 만큼. 물결은 배보다 짧아 오르내림은 작고, 옆으로 구르는 폭이 바람을 따라 커진다.
## 부두에 양 끝을 묶은 배(tied)는 돌아가지 않고 덜 구른다. 부두 가까이에서는 눈앞의 물결(who 의 자리)도 함께 탄다.
static func pose(c: float,turn: float,tied := false,who: Node3D = null) -> Transform3D:
	var lift := (.018+.007*wind)*(.7*sin(2.3*c+turn)+.45*sin(3.7*c+turn*2.3))
	var roll := (.008+.0050*wind)*(.75*sin(2.05*c+turn*1.7)+.35*sin(3.1*c+turn))
	var pitch := (.004+.0016*wind)*sin(2.6*c+turn*.9)
	var yaw := (.010+.0035*wind)*sin(.41*c+turn*1.3)
	if tied:
		yaw = 0.
		roll *= .6
	var wave: Vector3 = riding.get(who,Vector3.ZERO)
	return Transform3D(Basis.from_euler(Vector3(roll-atan(wave.z),yaw,pitch+atan(wave.y))),Vector3(0,lift+wave.x,0))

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
	var sea := town.find_child("Sea",true,false) as MeshInstance3D
	if sea and dock:
		HareSwell.surface(sea,dock,LEVEL)
		var spray := HareSpray.new()
		spray.name = "Spray"
		add_child(spray)
		spray.build(town,dock,LEVEL)
	var shore := water.get_shader_parameter("shore") as Texture2D
	if shore:
		offing = shore.get_image()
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
			if node is MeshInstance3D and not node.name.begins_with("Coast"):
				var dry := above(node.mesh,node.global_transform)
				if dry:
					cut[node] = dry
					shape = dry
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
		if cut.has(node):
			for s in node.mesh.get_surface_count():
				cut[node].surface_set_material(s,node.mesh.surface_get_material(s))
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

## 수면 아래를 잘라낸 모양. 모두 물 위에 있으면 null
func above(mesh: Mesh,frame: Transform3D) -> ArrayMesh:
	if (frame*mesh.get_aabb()).position.y>=LEVEL:
		return null
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var from := mesh.surface_get_arrays(s)
		var points: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = from[Mesh.ARRAY_INDEX] if from[Mesh.ARRAY_INDEX] else PackedInt32Array(range(points.size()))
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var count := 0
		for i in range(0,order.size()-2,3):
			# 삼각형을 수면에서 잘라 물 위의 다각형만 남긴다. 꼭짓점은 (처음, 다음, 그 사이의 몫)
			var kept: Array[Vector3] = []
			for j in 3:
				var a := order[i+j]
				var b := order[i+(j+1)%3]
				var ha := (frame*points[a]).y-LEVEL
				var hb := (frame*points[b]).y-LEVEL
				if ha>=0.:
					kept.append(Vector3(a,a,0))
				if (ha>=0.)!=(hb>=0.):
					kept.append(Vector3(a,b,ha/(ha-hb)))
			for j in range(1,kept.size()-1):
				for k: Vector3 in [kept[0],kept[j],kept[j+1]]:
					var a := int(k.x)
					var b := int(k.y)
					if from[Mesh.ARRAY_NORMAL]:
						tool.set_normal(from[Mesh.ARRAY_NORMAL][a].lerp(from[Mesh.ARRAY_NORMAL][b],k.z).normalized())
					if from[Mesh.ARRAY_COLOR]:
						tool.set_color(from[Mesh.ARRAY_COLOR][a].lerp(from[Mesh.ARRAY_COLOR][b],k.z))
					if from[Mesh.ARRAY_TEX_UV]:
						tool.set_uv(from[Mesh.ARRAY_TEX_UV][a].lerp(from[Mesh.ARRAY_TEX_UV][b],k.z))
					tool.add_vertex(points[a].lerp(points[b],k.z))
				count += 1
		if count==0:
			# 면의 번호가 밀리지 않게 보이지 않는 점 하나를 남긴다.
			for k in 3:
				tool.add_vertex(Vector3.ZERO)
		out = tool.commit(out)
		out.surface_set_material(s,mesh.surface_get_material(s))
	return out

func near(at: Vector3) -> float:
	var best := INF
	for p in spots:
		best = minf(best,p.distance_to(Vector2(at.x,at.z)))
	return (1.-smoothstep(REACH*.7,REACH,best))*(1.-smoothstep(HIGH*.7,HIGH,at.y))

func _process(delta: float) -> void:
	if not view:
		return
	clock = fposmod(clock+delta,3600.)
	water.set_shader_parameter("clock",clock)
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
	ride()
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

## 배와 부표가 탈 물결을 셈한다. 물결의 세기는 천천히 바뀌므로 한 번에 하나씩만 다시 잰다.
func ride() -> void:
	riding.clear()
	if shown<=0.:
		return
	var all := boats+buoys
	var fresh := slopes.size()!=all.size()
	if fresh:
		slopes.resize(all.size())
	turn = (turn+1)%maxi(all.size(),1)
	for i in all.size():
		var node := all[i]
		if not is_instance_valid(node):
			continue
		var at := Vector2(node.global_position.x,node.global_position.z)
		if fresh or i==turn:
			slopes[i] = HareSwell.slopes(wind,town.weather.heading,open_water(at))
		var along := Vector2(node.global_basis.x.x,node.global_basis.x.z).normalized()
		riding[node] = HareSwell.ride(at,along,Vector2(2.3,.75) if i<boats.size() else Vector2(.1,.1),slopes[i],clock)*shown

func open_water(at: Vector2) -> float:
	if not offing:
		return .3
	var uv := (Vector2(at.x,-at.y)+Vector2(2105,2205))/Vector2(4560,3610)
	return offing.get_pixelv(Vector2i(uv.clamp(Vector2.ZERO,Vector2.ONE*.999)*Vector2(offing.get_size()))).r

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
	riding.clear()
