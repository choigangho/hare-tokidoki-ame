class_name HareStoryStage extends Node3D
## 새 게임 무대마다 함께 쓰는 손: 재질, 상자, 소품, 등, 밤하늘.
const PROPS := "res://assets/props/"

func surface(name_: String,size: float,tint := Color.WHITE,rough := .85) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = HarePictures.gen(name_,"Color")
	mat.normal_enabled = true
	mat.normal_texture = HarePictures.gen(name_,"NormalGL")
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE/size
	mat.albedo_color = tint
	mat.roughness = rough
	return mat

func plain(color: Color,rough := .6,metal := 0.,glow := 0.) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	mat.metallic = metal
	if glow>0.:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	return mat

func box(at: Vector3,size: Vector3,mat: Material,yaw := 0.) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	node.rotation.y = yaw
	add_child(node)
	return node

func prop(name_: String,at: Vector3,yaw: float) -> Node3D:
	var node := HareStoryPerson.open(PROPS+name_+".glb") as Node3D
	node.position = at
	node.rotation.y = deg_to_rad(yaw)
	add_child(node)
	return node

func lamp(at: Vector3,to: Vector3,color: Color,power: float,angle: float,reach: float,mist := 1.,shadow := true) -> SpotLight3D:
	var light := SpotLight3D.new()
	add_child(light)
	# 나무에 붙이기 전에도 부를 수 있게 look_at 을 쓰지 않는다.
	light.transform = Transform3D(Basis.looking_at(to-at,Vector3.UP if absf((to-at).normalized().y)<.98 else Vector3.FORWARD),at)
	light.light_color = color
	light.light_energy = power
	light.spot_angle = angle
	light.spot_range = reach
	light.spot_attenuation = 1.1
	light.spot_angle_attenuation = .7
	light.shadow_enabled = shadow
	light.shadow_blur = 1.4
	light.shadow_bias = .03
	light.light_volumetric_fog_energy = mist
	light.light_size = .06
	return light

## 비 갠 밤의 하늘과 공기
func night(fill := .055) -> void:
	var world := WorldEnvironment.new()
	var e := Environment.new()
	var dome := Sky.new()
	var air := ProceduralSkyMaterial.new()
	air.sky_top_color = Color(.006,.008,.014)
	air.sky_horizon_color = Color(.040,.036,.040)
	air.sky_curve = .12
	air.ground_bottom_color = Color(.004,.004,.005)
	air.ground_horizon_color = Color(.03,.028,.030)
	air.sun_angle_max = 0.
	dome.sky_material = air
	dome.radiance_size = Sky.RADIANCE_SIZE_64
	e.background_mode = Environment.BG_SKY
	e.sky = dome
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(.36,.45,.62)
	e.ambient_light_energy = fill
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.25
	e.ssao_enabled = true
	e.ssao_radius = .6
	e.ssao_intensity = 2.
	e.ssr_enabled = true
	e.ssr_max_steps = 48
	e.ssr_fade_in = .1
	e.ssr_depth_tolerance = .4
	e.glow_enabled = true
	e.glow_intensity = .55
	e.glow_bloom = .04
	e.glow_hdr_threshold = 1.
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = .008
	e.volumetric_fog_albedo = Color(.75,.80,.9)
	e.volumetric_fog_anisotropy = .45
	e.volumetric_fog_length = 48.
	e.volumetric_fog_ambient_inject = .3
	e.volumetric_fog_temporal_reprojection_enabled = false
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.06
	e.adjustment_saturation = .92
	world.environment = e
	add_child(world)

## 낮. 해 하나와 하늘
func day(tone := Color(1.,.95,.86),power := 1.5,turn := Vector3(-.85,.6,0)) -> DirectionalLight3D:
	var world := WorldEnvironment.new()
	var e := Environment.new()
	var dome := Sky.new()
	var air := ProceduralSkyMaterial.new()
	air.sky_top_color = Color(.23,.42,.68)
	air.sky_horizon_color = Color(.70,.78,.84)
	air.ground_horizon_color = Color(.60,.66,.68)
	air.ground_bottom_color = Color(.25,.28,.26)
	dome.sky_material = air
	dome.radiance_size = Sky.RADIANCE_SIZE_64
	e.background_mode = Environment.BG_SKY
	e.sky = dome
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(.66,.74,.84)
	e.ambient_light_energy = .42
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.1
	e.fog_enabled = true
	e.fog_light_color = Color(.68,.76,.82)
	e.fog_density = .0035
	world.environment = e
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = turn
	sun.light_color = tone
	sun.light_energy = power
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 60.
	add_child(sun)
	return sun

## 방 안. 고르게 어두운 바탕만 깔고 등은 장면이 놓는다.
func indoors(tint: Color,fill: float) -> void:
	var world := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = tint
	e.ambient_light_energy = fill
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.25
	world.environment = e
	add_child(world)

func bulb(at: Vector3,color: Color,power: float,reach: float,shade := false) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = power
	light.omni_range = reach
	light.shadow_enabled = shade
	add_child(light)
	return light
