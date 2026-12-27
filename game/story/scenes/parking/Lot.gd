class_name HareStoryLot extends Node3D
## 회사 뒤편의 작은 노천 주차장. 밤, 비가 막 그친 뒤. 차가 서는 줄은 x 쪽으로 늘어서고 벽은 -Z, 회사 뒷벽은 +Z 다.
## 칸 폭 2.6m, 주인공 차는 x=0 칸. 바퀴 막이는 z=-1.78.
const PROPS := "res://assets/props/"
const STOP_Z := -1.78
var ground: ShaderMaterial
var hum_at := Vector3(-3.4,1.,7.9)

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
	light.look_at_from_position(at,to,Vector3.UP if absf((to-at).normalized().y)<.98 else Vector3.FORWARD)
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

func _ready() -> void:
	sky()
	floor_()
	wall()
	office()
	far()

func sky() -> void:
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
	e.ambient_light_energy = .055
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

func floor_() -> void:
	ground = ShaderMaterial.new()
	ground.shader = preload("res://story/scenes/parking/Ground.gdshader")
	ground.set_shader_parameter("stone",HarePictures.gen("p_asphalt_fine","Color"))
	ground.set_shader_parameter("bump",HarePictures.gen("p_asphalt_fine","NormalGL"))
	var node := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60,24)
	node.mesh = plane
	node.position = Vector3(0,0,3)
	node.material_override = ground
	add_child(node)
	# 바퀴 막이. 앞뒤가 비스듬한 콘크리트 토막에 노란 반사띠
	var stone := surface("p_conc_streaked",.9,Color(.62,.61,.58),.7)
	var mark := plain(Color(.75,.52,.06),.45)
	for bay in range(-4,6):
		for half: float in [-.52,.52]:
			var x := bay*2.6+half
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var ring := [Vector2(-.082,0),Vector2(-.070,.090),Vector2(-.052,.118),Vector2(.052,.118),Vector2(.070,.090),Vector2(.082,0)]
			var ends := [[-.30,.94],[-.285,1.],[.285,1.],[.30,.94]]
			for i in 3:
				for k in ring.size()-1:
					var q := []
					for pair: Array in [[i,k],[i,k+1],[i+1,k+1],[i+1,k]]:
						var r: Vector2 = ring[pair[1]]*ends[pair[0]][1]
						q.append(Vector3(ends[pair[0]][0],r.y,r.x))
					for v: int in [0,1,2,0,2,3]:
						st.add_vertex(q[v])
			for side: Array in [[0,1],[3,-1]]:
				for k in range(1,ring.size()-1):
					var tri := [0,k,k+1] if side[1]<0 else [0,k+1,k]
					for v: int in tri:
						st.add_vertex(Vector3(ends[side[0]][0],ring[v].y*.94,ring[v].x*.94))
			st.generate_normals()
			var stop := MeshInstance3D.new()
			stop.mesh = st.commit()
			stop.material_override = stone
			stop.position = Vector3(x,0,STOP_Z)
			add_child(stop)
			for s: float in [-.19,.19]:
				box(Vector3(x+s,.099,STOP_Z+.0665),Vector3(.10,.026,.006),mark).rotation.x = -.35

func wall() -> void:
	# 블록담과 그 위 그물 울타리
	var block := surface("p_block_cmu",.8,Color(.50,.50,.48),.8)
	box(Vector3(0,.70,-3.10),Vector3(40,1.40,.12),block)
	box(Vector3(0,1.42,-3.10),Vector3(40,.05,.15),surface("p_conc_rough",1.,Color(.45,.45,.43),.75))
	var post := plain(Color(.30,.33,.31),.5,.5)
	for k in 21:
		box(Vector3(-20+k*2.,2.0,-3.10),Vector3(.04,1.15,.04),post)
	box(Vector3(0,2.56,-3.10),Vector3(40,.035,.035),post)
	var net := ShaderMaterial.new()
	var code := Shader.new()
	code.code = "shader_type spatial;render_mode cull_disabled;varying vec3 at;void vertex(){at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}void fragment(){vec2 p=vec2(at.x+at.y,at.x-at.y)/.078;vec2 d=abs(fract(p)-.5);float w=max(fwidth(p.x),fwidth(p.y));float wire=1.-smoothstep(.035,.035+w,min(.5-d.x,.5-d.y));ALPHA=mix(wire,.10,clamp(w*2.5-.4,0.,1.));ALBEDO=vec3(.20,.23,.21);ROUGHNESS=.5;METALLIC=.4;}"
	net.shader = code
	box(Vector3(0,2.,-3.10),Vector3(40,1.12,.001),net)

func office() -> void:
	# 회사 뒷벽: 긴 판벽, 철문, 어두운 창 줄, 하나만 켜진 창
	var skin := surface("p_alc",1.8,Color(.42,.43,.44),.8)
	box(Vector3(0,5.2,8.75),Vector3(40,10.4,.3),skin)
	box(Vector3(0,.16,8.56),Vector3(40,.32,.10),surface("p_conc_rough",1.,Color(.36,.36,.35),.75))
	var frame := plain(Color(.16,.17,.18),.4,.5)
	var glass := plain(Color(.012,.016,.022),.06)
	for floor_no in 3:
		for k in 9:
			var x := -13.6+k*3.4
			var y := 2.0+floor_no*3.1
			if floor_no==0 and absf(x-3.4)<2.:
				continue
			var lit := floor_no==1 and k==6 or floor_no==2 and k==2
			box(Vector3(x,y,8.58),Vector3(1.86,1.16,.05),frame)
			for s: float in [-.45,.45]:
				box(Vector3(x+s,y,8.555),Vector3(.86,1.04,.03),plain(Color(.72,.80,.78),.5,0.,.9) if lit else glass)
	# 철문과 문 위의 등
	box(Vector3(3.4,1.05,8.58),Vector3(1.06,2.14,.06),frame)
	box(Vector3(3.4,1.03,8.55),Vector3(.92,2.02,.05),plain(Color(.23,.27,.28),.45,.3))
	box(Vector3(3.04,1.0,8.50),Vector3(.03,.14,.05),plain(Color(.6,.6,.58),.3,.8))
	box(Vector3(3.4,2.42,8.50),Vector3(.34,.10,.14),plain(Color(1.,.90,.72),.5,0.,5.))
	lamp(Vector3(3.4,2.36,8.40),Vector3(3.4,0,7.6),Color(1.,.84,.62),2.2,62.,6.,.6)
	# 홈통과 실외기
	for x: float in [-8.6,8.6]:
		var pipe := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.top_radius = .05
		tube.bottom_radius = .05
		tube.height = 10.
		pipe.mesh = tube
		pipe.material_override = plain(Color(.30,.31,.31),.5)
		pipe.position = Vector3(x,5.,8.50)
		add_child(pipe)
	# 음료 자판기. 찬 빛이 마당을 가로질러 든다.
	var machine := prop("SM_P_vending_machine",Vector3(-3.4,0,8.18),180)
	for shown: MeshInstance3D in machine.find_children("*","MeshInstance3D",true,false):
		for i in shown.mesh.get_surface_count():
			var mat := shown.mesh.surface_get_material(i)
			if mat is BaseMaterial3D:
				var power: float = {"P_vm_header":.7,"P_vm_inner":.42,"P_vm_strip":1.2,"P_vm_btn_on":3.,"P_vm_led":2.}.get(mat.resource_name,0.)
				if mat.resource_name.begins_with("P_vm_drink") or mat.resource_name in ["P_vm_pet","P_vm_cap"]:
					power = .35
				if power>0.:
					mat = mat.duplicate()
					mat.emission_enabled = true
					mat.emission = Color(.86,.94,1.) if power>1. else mat.albedo_color
					mat.emission_energy_multiplier = power
					shown.set_surface_override_material(i,mat)
	lamp(Vector3(-3.4,1.45,7.72),Vector3(-1.4,.7,0),Color(.74,.88,1.),3.6,62.,16.,1.2)
	prop("SM_P_cardboard_stack",Vector3(-1.9,0,8.15),12)
	# 주차장 등: 회사 벽 쪽 기둥에서 마당을 비춘다.
	box(Vector3(6.1,2.8,7.9),Vector3(.11,5.6,.11),plain(Color(.28,.29,.29),.45,.6))
	box(Vector3(6.1,5.62,7.45),Vector3(.07,.07,1.0),plain(Color(.28,.29,.29),.45,.6))
	box(Vector3(6.1,5.56,6.85),Vector3(.24,.07,.50),plain(Color(.2,.2,.2),.5))
	box(Vector3(6.1,5.52,6.85),Vector3(.18,.02,.40),plain(Color(1.,.80,.52),.5,0.,14.))
	lamp(Vector3(6.1,5.48,6.8),Vector3(3.1,0,2.3),Color(1.,.76,.48),30.,40.,15.,1.2)

func far() -> void:
	# 담 너머: 가로등 하나, 지붕들, 멀리 불 켜진 창
	var dark := plain(Color(.030,.033,.040),.9)
	var roof := plain(Color(.018,.020,.026),.7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 15:
		var x := -34.+k*5.+rng.randf_range(-1.,1.)
		var z := -9.-rng.randf()*7.
		var wide := rng.randf_range(4.,5.6)
		var tall := rng.randf_range(3.6,6.6)
		box(Vector3(x,tall*.5,z),Vector3(wide,tall,5.),dark)
		var top := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(wide+.9,1.5,5.9)
		top.mesh = prism
		top.material_override = roof
		top.position = Vector3(x,tall+.75,z)
		add_child(top)
		if k in [1,4,8,12]:
			var warm := Color(1.,.72,.42) if rng.randf()<.7 else Color(.8,.9,1.)
			box(Vector3(x+rng.randf_range(-1.,1.),tall-1.3,z+2.52),Vector3(.74,.62,.03),plain(warm,.6,0.,.16))
			box(Vector3(get_child(-1).position.x,tall-1.3,z+2.54),Vector3(.035,.62,.02),dark)
	var post := prop("SM_P_denchu_lamp",Vector3(-6.8,0,-4.2),-60)
	post.name = "Street"
	lamp(Vector3(-6.2,5.35,-3.3),Vector3(1.4,.9,1.2),Color(.70,.82,1.),15.,42.,16.,.5)
