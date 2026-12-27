extends SceneTree
## 남자가 내미는 가족사진을 찍는다. godot --path game --resolution 1016x712 --script ../tools/story/people/family_photo.gd -- 나올.png
## 그다음 family_print.py 가 색을 바래게 하고 구김을 넣는다.
func _initialize() -> void:
	take()

func take() -> void:
	await process_frame
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	var sky := Sky.new()
	var air := ProceduralSkyMaterial.new()
	air.sky_top_color = Color(.30,.50,.78)
	air.sky_horizon_color = Color(.80,.86,.90)
	air.ground_horizon_color = Color(.80,.86,.90)
	sky.sky_material = air
	e.environment.sky = sky
	e.environment.background_mode = Environment.BG_SKY
	e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.environment.ambient_light_energy = .9
	root.add_child(e)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-.50,.45,0)
	sun.light_color = Color(1.,.94,.84)
	sun.light_energy = 2.4
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 12.
	root.add_child(sun)
	for part: Array in [[Vector3(0,-.05,0),Vector3(14,.1,3.2),Color(.62,.60,.55)],[Vector3(0,-2.,-90),Vector3(600,.1,176),Color(.16,.33,.42)],[Vector3(-60,3,-150),Vector3(70,10,10),Color(.34,.45,.46)],[Vector3(-30,1.,-150),Vector3(50,7,10),Color(.38,.49,.50)]]:
		slab(part[0],part[1],part[2])
	for k in 15:
		slab(Vector3(-7+k,.5,-1.4),Vector3(.06,1.,.06),Color(.85,.86,.85))
	for y: float in [.55,1.02]:
		slab(Vector3(0,y,-1.4),Vector3(14,.05,.05),Color(.88,.89,.88))
	for row: Array in [["stranger",Vector3(-.36,0,0),10.,1.2,.42],["mother",Vector3(.32,0,.02),-8.,.4,.34],["child",Vector3(-.02,0,.34),2.,2.,.62]]:
		var one := HareStoryPerson.make(row[0])
		root.add_child(one)
		one.position = row[1]
		one.rotation_degrees.y = row[2]
		var a := HareStoryActing.new(one)
		a.clips = [[0.,"Idle_Loop",row[3],1.,.1]]
		a.path = [[0.,row[1],row[2]]]
		a.look = [[-1.,9.,.1,func(_t: float) -> Vector3: return Vector3(0,1.35,3.2)]]
		a.bend = {"spine_01":[[0.,Vector3(-3,0,0)]]}
		a.pose(.1)
		one.face(.07,0.)
		(one.materials.face as ShaderMaterial).set_shader_parameter("beard",.1 if row[0]=="stranger" else 0.)
		if row[0]=="stranger":
			(one.materials.jacket as ShaderMaterial).set_shader_parameter("tone",Color("4d6076"))
			(one.materials.jacket as ShaderMaterial).set_shader_parameter("worn",.1)
	var c := Camera3D.new()
	root.add_child(c)
	c.look_at_from_position(Vector3(.05,1.30,3.1),Vector3(-.02,1.17,0))
	c.fov = 26.
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()

func slab(at: Vector3,size: Vector3,color: Color) -> void:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	node.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = .6
	node.material_override = mat
	node.position = at
	root.add_child(node)
