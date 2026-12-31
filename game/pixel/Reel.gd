extends RefCounted
## X 에 올릴 30초 영상. 놀 때 돌아갈 필요가 없으니 컷마다 렌즈·빛·물건을 따로 꾸민다(게임에는 영향 없음).
## 켜기: -- --reel 폴더 컷:장 컷:처음-끝 … (--longer, --gloom 과 함께). 장은 1초에 RATE. 마무리는 tools/pixel/reel.py
## 컷: clock 거리의 시각, fov 화각, take [시각, 눈, 보는 자리], focus 초점 거리(m), depth 초점이 맞는 폭(m), blur 흐림, glow 번짐
const RATE := 30.
const CUTS := {
	# 빗속의 빨간 우산. 등 뒤에서 낮게 따라가고, 상점가의 불빛이 앞에서 들어와 젖은 바닥에 길게 눕는다
	"rain":{"clock":49.6,"fov":34.,"focus":6.2,"depth":5.,"blur":.065,"glow":.85,"wet":true,"take":[[0.,Vector3(-42.5,.38,1.0),Vector3(-30.,2.35,.45)],[5.,Vector3(-40.1,.44,1.0),Vector3(-27.6,2.45,.45)]],
		"cast":[["coat_under",-37.1,.45,1.,.78,2,"ffd9cc",1.3],["girl_under",-30.4,-1.75,-1.,.8,1,"e7b04a",.55],["suit_under",-27.4,1.9,-1.,.9,0,"7f93a6",.2]],
		"lamps":[[Vector3(-32.6,1.7,.5),"ffb060",2.3,5.5],[Vector3(-28.6,2.2,2.7),"ff5a30",1.0,3.6],[Vector3(-26.4,1.7,-2.3),"ffa24a",2.4,4.5],[Vector3(-25.2,1.7,2.9),"ffa850",2.2,4.5],[Vector3(-20.,2.,-1.8),"ffb060",2.,5.],[Vector3(-34.3,1.3,-.5),"ffb060",.5,2.4],[Vector3(-35.2,3.4,-1.2),"6f9ce6",1.3,5.],[Vector3(-37.5,3.,3.2),"7fa6e0",.9,5.]]},
	"flags":{"clock":49.6,"fov":31.,"focus":22.,"depth":44.,"blur":.02,"take":[[0.,Vector3(-31.4,1.5,.4),Vector3(-16.4,4.05,.4)],[4.,Vector3(-30.,1.5,.4),Vector3(-15.,4.05,.4)]],"lamps":[[Vector3(-20.5,4.6,.4),"ffd6a0",1.5,6.],[Vector3(.4,4.6,.4),"ffd6a0",1.8,6.],[Vector3(21.4,4.6,.4),"ffd6a0",1.8,6.]]},
	"street":{"clock":49.6,"fov":24.,"focus":16.,"depth":9.,"blur":.08,"take":[[0.,Vector3(-39.,1.35,.9),Vector3(-10.,2.2,.4)],[4.,Vector3(-37.,1.35,.9),Vector3(-9.,2.2,.4)]]},
	"ramen":{"clock":31.,"fov":46.,"focus":6.,"depth":3.,"blur":.09,"take":[[0.,Vector3(-28.6,1.25,-2.7),Vector3(-27.6,1.95,4.2)],[4.,Vector3(-26.2,1.25,-2.7),Vector3(-26.4,1.95,4.2)]]},
	"noodle":{"clock":32.05,"thin":.26,"fov":50.,"focus":1.6,"depth":1.1,"blur":.08,"glow":.22,"take":[[0.,Vector3(-25.8,1.5,4.62),Vector3(-24.75,1.38,5.7)],[4.,Vector3(-25.6,1.5,4.6),Vector3(-24.65,1.38,5.7)]],"lamps":[[Vector3(-25.5,1.75,4.75),"ffd0a0",.18,1.8],[Vector3(-24.3,1.2,6.4),"ff7a30",.3,1.8]]},
	"bowl":{"clock":32.,"fov":44.,"focus":1.7,"depth":1.2,"blur":.09,"glow":.5,"take":[[0.,Vector3(-26.45,1.5,6.7),Vector3(-24.95,1.40,5.2)],[4.,Vector3(-26.4,1.5,6.4),Vector3(-24.9,1.40,5.1)]],"lamps":[[Vector3(-25.5,2.0,5.4),"ffb868",.6,2.2],[Vector3(-24.6,1.6,4.5),"7ea2dc",.7,2.2]]},
	"counter":{"clock":34.,"fov":42.,"focus":2.6,"depth":1.6,"blur":.1,"take":[[0.,Vector3(-27.5,1.5,7.6),Vector3(-25.6,1.35,5.6)],[4.,Vector3(-27.4,1.5,7.2),Vector3(-25.6,1.35,5.4)]]},
	"upstairs":{"clock":40.,"fov":50.,"focus":5.,"depth":3.,"blur":.08,"take":[[0.,Vector3(-28.6,4.75,10.6),Vector3(-26.9,4.35,5.)],[4.,Vector3(-28.,4.75,10.6),Vector3(-26.6,4.35,5.)]]},
	"taiyaki":{"clock":25.,"fov":38.,"focus":1.9,"depth":1.,"blur":.1,"take":[[0.,Vector3(-20.4,1.5,-1.7),Vector3(-19.2,1.12,-3.7)],[3.,Vector3(-19.9,1.45,-1.8),Vector3(-19.1,1.12,-3.7)]]},
	"skewer":{"clock":16.,"fov":33.,"focus":2.5,"depth":1.5,"blur":.10,"glow":.4,"sparks":Vector3(16.35,1.12,4.25),"take":[[0.,Vector3(17.75,1.42,1.95),Vector3(16.45,1.38,4.3)],[4.,Vector3(17.35,1.42,2.1),Vector3(16.4,1.38,4.3)]],"lamps":[[Vector3(16.35,1.35,3.95),"ff7a2c",.22,1.6],[Vector3(18.3,2.3,2.0),"7a9ad0",1.0,2.6]]},
	"book":{"clock":30.,"fov":52.,"focus":5.,"depth":3.,"blur":.06,"take":[[0.,Vector3(13.9,1.6,-4.4),Vector3(14.4,1.4,-7.6)],[3.,Vector3(13.9,1.6,-5.),Vector3(14.5,1.3,-7.6)]]},
	"sunset":{"clock":47.,"fov":40.,"focus":10.,"depth":8.,"blur":.07,"take":[[0.,Vector3(-14.,.7,.8),Vector3(-34.,2.7,.6)],[5.,Vector3(-15.,.9,.8),Vector3(-34.,2.9,.6)]]},
	"after":{"clock":49.6,"fov":34.,"focus":9.,"depth":7.,"blur":.09,"take":[[0.,Vector3(-44.,.42,.7),Vector3(-30.,2.15,.45)],[4.,Vector3(-42.6,.46,.7),Vector3(-29.,2.1,.45)]]}}

func aim(town: Control,cut: Dictionary,t: float) -> void:
	var take: Array = cut.take
	var k := 0
	while k<take.size()-2 and t>take[k+1][0]: k += 1
	var u := smoothstep(0.,1.,clampf((t-take[k][0])/(take[k+1][0]-take[k][0]),0.,1.)) if cut.get("ease",false) else clampf((t-take[k][0])/(take[k+1][0]-take[k][0]),0.,1.)
	town.eye.fov = cut.fov
	town.eye.position = take[k][1].lerp(take[k+1][1],u)
	town.eye.look_at(take[k][2].lerp(take[k+1][2],u))

func lens(town: Control,cut: Dictionary) -> void:
	var a := CameraAttributesPractical.new()
	a.dof_blur_far_enabled = true
	a.dof_blur_far_distance = cut.focus+cut.depth*.5
	a.dof_blur_far_transition = cut.depth*1.5
	a.dof_blur_near_enabled = true
	a.dof_blur_near_distance = maxf(cut.focus-cut.depth*.5,.1)
	a.dof_blur_near_transition = cut.depth*.5
	a.dof_blur_amount = cut.blur
	town.eye.attributes = a
	town.mood.glow_intensity = cut.get("glow",.55)

# 컷마다 세우는 것: 우산 든 사람, 등, 웅덩이, 불티
var set_: Node3D
var actors: Array = []
func dress(town: Control,cut: Dictionary) -> void:
	if set_: set_.queue_free()
	for a: Array in actors:
		town.cast.erase(a[0])
		a[0].queue_free()
	actors = []
	set_ = Node3D.new()
	town.stage.add_child(set_)
	for k: Array in cut.get("cast",[]):
		var node: MeshInstance3D = town.actor(k[0],Vector3(k[1],0,k[2]),PI*.5*k[3],absf(k[1])*.13)
		actors.append([node,k,shade_(town,k)])
	for k: Array in cut.get("lamps",[]):
		var l := OmniLight3D.new()
		l.position = k[0]
		l.light_color = Color(k[1])
		l.light_energy = k[2]
		l.omni_range = k[3]
		l.light_volumetric_fog_energy = .8
		set_.add_child(l)
	if cut.has("cast"):
		for w: Node3D in town.walkers:
			w.set_meta("lane",80.)
			w.position.z = 80.      # 늘 다니던 사람은 이 컷에서 비켜 둔다
	for mat: ShaderMaterial in town.threads:
		mat.set_shader_parameter("neon",0.)
		if mat.get_shader_parameter("kind")==1: mat.set_shader_parameter("tint",Color("a9bdd6"))
		if mat.get_shader_parameter("kind")!=0: mat.set_shader_parameter("dry",0. if cut.get("wet",false) else 1.)
	if cut.get("wet",false): puddles(town)
	if cut.has("thin"):      # 김이 렌즈를 덮는 컷은 옅게
		for shop in town.shops: for node: Node in shop.find_children("*","MeshInstance3D",true,false):
			var mat: Material = (node as MeshInstance3D).material_override
			if mat is ShaderMaterial and mat.shader.resource_path.ends_with("steam.gdshader"): mat.set_shader_parameter("thick",cut.thin)
	if cut.has("sparks"):
		sparks(cut.sparks)
		for shop in town.shops:
			if shop.trade=="skewer": for m: ShaderMaterial in shop.smoke: m.set_shader_parameter("thick",.45)

# 손에 쥔 종이우산. 살은 여덟, 등불이 종이를 비쳐 나온다
func shade_(town: Control,k: Array) -> Node3D:
	var hand: Node3D = load("res://pixel/shops/Umbrella.gd").new()
	var all := Node3D.new()
	set_.add_child(all)
	for inner: bool in [false,true]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		hand.cone(tool,Vector3(0,.86,0),Vector3.DOWN,.62,.24,inner,12)
		var node := MeshInstance3D.new()
		node.mesh = tool.commit()
		var mat: ShaderMaterial = town.skin("wg_open%d"%k[5]).duplicate()
		var c := Color(k[6]).srgb_to_linear()
		mat.set_shader_parameter("shine",0.)
		mat.set_shader_parameter("tint",Vector3(c.r,c.g,c.b)*(.8 if inner else 1.25))
		mat.set_shader_parameter("open_sky",1.+k[7]*5.)
		node.material_override = mat
		all.add_child(node)
	hand.free()
	var stick := MeshInstance3D.new()
	var rod := BoxMesh.new()
	rod.size = Vector3(.018,1.,.018)
	stick.mesh = rod
	stick.position.y = .36
	stick.material_override = town.skin("wg_dark")
	all.add_child(stick)
	return all

func walk(town: Control,t: float) -> void:
	for a: Array in actors:
		var k: Array = a[1]
		a[0].position = Vector3(k[1]+t*k[3]*k[4],0,k[2])
		var turn := Basis(Vector3.UP,PI*.5*k[3])
		a[2].transform = Transform3D(turn*Basis(Vector3.RIGHT,.10)*Basis(Vector3.BACK,-.05+.015*sin(town.clock*5.)),a[0].position+turn*Vector3(.13,1.20+.012*sin(town.clock*12.),.20))

var soaked := false
func puddles(town: Control) -> void:
	if soaked: return
	soaked = true
	var noise := FastNoiseLite.new()
	noise.seed = 21
	noise.frequency = .006
	for title: String in ["pz_slab","pz_fan","pz_tar"]:
		var mat: ShaderMaterial = town.skin(title)
		var size_: Vector2i = Vector2i(mat.get_shader_parameter("dots"))
		var map := noise.get_seamless_image(size_.x,size_.y)
		for y in size_.y: for x in size_.x:
			var v := map.get_pixel(x,y).r
			map.set_pixel(x,y,Color.WHITE*(.97 if v>.56 else .60+.40*v))
		map.generate_mipmaps()
		for m: ShaderMaterial in [mat]+town.extra: if m.shader.resource_path.ends_with("wet.gdshader"): m.set_shader_parameter("wet",ImageTexture.create_from_image(map))

func sparks(at: Vector3) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = QuadMesh.new()
	many.instance_count = 46
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	for i in 46:
		many.set_instance_transform(i,Transform3D.IDENTITY)
		many.set_instance_custom_data(i,Color(dice.randf(),dice.randf(),dice.randf(),dice.randf()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.position = at
	node.custom_aabb = AABB(Vector3(-2,-1,-2),Vector3(4,4,4))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/spark.gdshader")
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_.add_child(node)

func quiet(town: Control) -> void:
	for shop in town.shops:
		if "folk" in shop and shop.folk and shop.folk.hint: shop.folk.hint.hide()

func play(town: Control,args: PackedStringArray) -> void:
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_HIGH,true)
	RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_HEXAGON)
	var k := args.find("--reel")
	for want: String in args.slice(k+2):
		if want.begins_with("--"): break
		var part := want.split(":")
		var cut: Dictionary = CUTS[part[0]]
		var span := part[1].split("-")
		var first := int(span[0])
		var last := int(span[-1])
		RenderingServer.render_loop_enabled = false
		lens(town,cut)
		dress(town,cut)
		# 문과 방, 사람이 자리를 잡게 앞의 한 걸음 반을 그리지 않고 흘린다
		town.clock = cut.clock+(first-45)/RATE
		for i in range(first-45,last+1):
			aim(town,cut,maxf(i,0)/RATE)
			walk(town,i/RATE)
			quiet(town)
			var draw := i>=first-(8 if first==last else 5)
			for v: SubViewport in [town.world,town.below]: v.render_target_update_mode = SubViewport.UPDATE_ALWAYS if draw else SubViewport.UPDATE_DISABLED
			RenderingServer.render_loop_enabled = draw
			if draw: await RenderingServer.frame_post_draw
			else: await town.get_tree().process_frame
			quiet(town)
			if i>=first: town.get_viewport().get_texture().get_image().save_png("%s/%s_%04d.png"%[args[k+1],part[0],i])
