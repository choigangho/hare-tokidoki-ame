extends "res://world/f6/F6.gd"
## Same plan as F6. Only the artwork and the framing differ.
const FILM_FPS := 12
const CUT_FRAMES := 12*FILM_FPS
const PAINT := preload("res://world/f6/Paint.gdshader")
const FIGURES := preload("res://world/f6/Figures.gd")
# Horizon, sky, cloud, sun, fill, distance, power, mist, wind, rain, snow, window.
const DAYS := [
	["fbe9c6","5badd3","fff9e6","ffe3b1","c1d3f2","f6e4c6",1.24,.016,.89,0.,0.,.04],
	["ffbc98","888bbb","ffe0c0","ffb77a","a3a6d9","efbac3",.78,.071,.46,0.,0.,.79],
	["c6d2dc","8193a8","dbdfde","ccddec","99afcb","bbced8",.34,.066,.75,.32,0.,.9],
	["8296a8","384960","677888","acc4dd","7890ad","889eb4",.18,.095,1.9,1.,0.,1.2],
	["f8eede","b9cedd","f7f5f3","ffead3","bbd2e8","dae5ec",.61,.066,.69,0.,1.,.85]
]
var weather := 0
var elapsed := 0.
var noise_map := ImageTexture.new()
var sky_paint := ShaderMaterial.new()
var falling := ShaderMaterial.new()
var actor: FIGURES
var lantern: OmniLight3D
var sun: DirectionalLight3D
var rng := RandomNumberGenerator.new()


func paint(color: String) -> ShaderMaterial:
	if not materials.has(color):
		var mat := ShaderMaterial.new()
		mat.shader = PAINT
		mat.set_shader_parameter("pigment",Color(color))
		mat.set_shader_parameter("field",noise_map)
		mat.set_shader_parameter("glass",color=="63747b")
		mat.set_shader_parameter("accent",color in ["e29335","ffc464","e8b392","c8602d"])
		mat.set_shader_parameter("masonry",color in [STONE,PLASTER,CAP,WOOD,"c4bdb1","bcb9ac","827b71","bcb6a9"])
		mat.set_shader_parameter("fringe",color=="3c303d")
		mat.set_shader_parameter("hair",color in ["322934","392e38"])
		mat.set_shader_parameter("tartan",color=="484451")
		mat.set_shader_parameter("textile",color in ["322934","392e38","3c303d","484451","1e1e28","24242d","19574e","22483f","347569","272632","292634","e8b392","e29335","ffc464","c8602d"])
		mat.set_shader_parameter("ground",color in [PAVING,"bcb6a9","756f66","544e47"])
		mat.set_shader_parameter("leaves",color=="ffffff")
		materials[color] = mat
	return materials[color]

func part(parent: Node3D,shape: Mesh,at: Vector3,color: String) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.mesh = shape
	obj.material_override = paint(color)
	parent.add_child(obj)
	obj.position = at
	return obj

func mesh(shape: Mesh,color: String,at: Vector3) -> MeshInstance3D:
	return part(self,shape,at,color)

func branch(a: Vector3,b: Vector3,r: float) -> void:
	var trunk := CylinderMesh.new()
	trunk.height = a.distance_to(b)
	trunk.top_radius = r*.51
	trunk.bottom_radius = r
	trunk.radial_segments = 7
	var obj := part(self,trunk,(a+b)*.5,"50403b")
	obj.quaternion = Quaternion(Vector3.UP,(b-a).normalized())

func batch(shape: Mesh,count: int,mat: ShaderMaterial,flakes: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not flakes
	mm.use_custom_data = flakes
	mm.mesh = shape
	mm.instance_count = count
	var obj := MultiMeshInstance3D.new()
	obj.multimesh = mm
	obj.material_override = mat
	add_child(obj)
	if flakes:
		obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		obj.custom_aabb = AABB(Vector3(-50,-10,-40),Vector3(90,50,80))
	return mm

func grove() -> void:
	var clusters: Array[Vector3] = []
	for i in [8,10,12,14,17,19,21]:
		var base := xyz(point(i,0),ROAD[i][4])+Vector3(0,0,2.05)
		var fork_at := base+Vector3(.32,2.44,.09)
		branch(base-Vector3.UP*2.,fork_at,.22)
		for j in 6:
			var limb := fork_at+Vector3(cos(j*2.4)*1.74,rng.randf_range(.48,2.43),sin(j*2.4)*1.93)
			branch(fork_at,limb,.092)
			clusters.append(limb)
		clusters.append(base+Vector3(0,1.65,-.16))
	for i in 11:
		clusters.append(Vector3(-7.7-.72*i,3.86+.56*sin(i),-2.6))
	for i in 8:
		clusters.append(Vector3(-1.01+.4*i,3.75+.31*sin(i),-3.42))
	branch(Vector3(-6.1,.4,-1.32),Vector3(-6.12,4.9,-1.01),.18)
	for i in 6:
		var twig := Vector3(-6.55+cos(i)*1.12,6.1+sin(i),-1.2+sin(i)*1.43)
		branch(Vector3(-6.12,3.7,-1.01),twig,.067)
		clusters.append(twig)
	var crown := SphereMesh.new()
	crown.radial_segments = 7
	crown.rings = 3
	var mass := batch(crown,clusters.size()*5,paint("ffffff"),false)
	var leaf := QuadMesh.new()
	var spray := batch(leaf,clusters.size()*64,paint("ffffff"),false)
	var palette := ["234943","406348","749047","9ca952","456747","193f40"]
	for i in clusters.size():
		for k in 69:
			var n := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
			var rot := Basis.from_euler(Vector3(rng.randf_range(-2.,-.54),rng.randf()*TAU,rng.randf()))
			var col := Color(palette[rng.randi_range(0,5)]).srgb_to_linear()
			if k<5:
				mass.set_instance_transform(i*5+k,Transform3D(rot.scaled(Vector3(1.64,1.09,1.52)),clusters[i]+n*.58))
				mass.set_instance_color(i*5+k,col)
			else:
				spray.set_instance_transform(i*64+k-5,Transform3D(rot.scaled_local(Vector3(.064,.142,1)),clusters[i]+n*rng.randf_range(.7,1.19)))
				spray.set_instance_color(i*64+k-5,col)

func touches() -> void:
	# Wood window and flashing on the facade above the landing.
	block(Vector2(-6.46,4.2),Vector2(.13,4.47),5.91,6.05,CAP)
	block(Vector2(-6.46,4.2),Vector2(.16,3.77),3.45,4.95,"594137")
	for k in 7:
		block(Vector2(-6.355,2.64+.52*k),Vector2(.053,.459),3.54,4.85,"63747b")
	block(Vector2(-6.28,4.2),Vector2(.54,3.99),4.94,5.05,"36363f")
	block(Vector2(-6.32,4.2),Vector2(.28,3.91),3.37,3.48,CAP)
	for k in 3:
		var a := Vector2(-7.6,.35+k*.06)
		var b := Vector2(1.8,2.3+k*.06)
		for j in 9:
			var f := j/9.
			var g := (j+1)/9.
			rail(a.lerp(b,f),a.lerp(b,g),5.07+.2*k-.33*sin(PI*f),5.07+.2*k-.33*sin(PI*g),CAP)
	# Small light on the alley side of the stone column.
	var base := Vector2(-4.66,1.04)
	block(base,Vector2(.17,.17),2.28,2.56,"63747b")
	block(base,Vector2(.23,.23),2.56,2.61,CAP)
	block(base,Vector2(.18,.18),2.25,2.29,CAP)
	lantern = OmniLight3D.new()
	lantern.position = xyz(base,2.41)+Vector3(.13,.0,.19)
	lantern.light_color = Color("ffae64")
	lantern.omni_range = 2.68
	add_child(lantern)
	var blade := SphereMesh.new()
	blade.radial_segments = 5
	blade.rings = 2
	var tufts := batch(blade,600,paint("ffffff"),false)
	for i in 600:
		var u := rng.randf()
		var p := Vector3(-.835-2.71*u,.23+1.625*u,-.39-.88*u)
		if i>=160:
			if i<400:
				p = Vector3(-.51-2.77*u,2.81,-1.55-.89*u)+Vector3(0,-.31*pow(sin(u*11.),4),0)
			else:
				p = Vector3(-3.54-3.5*u,1.73+u*.46,-.54)
		p += Vector3(rng.randfn()*.061,rng.randf()*.09,rng.randfn()*.078)
		var mat := Basis.from_euler(Vector3(rng.randfn()*.64,rng.randf()*TAU,rng.randfn()*.7))
		var height := .18 if i<160 else .32
		tufts.set_instance_transform(i,Transform3D(mat.scaled_local(Vector3(.082,height,.045)),p))
		tufts.set_instance_color(i,Color(["70853b","b1af4e","427459","60894c","42705a"][i%5]).srgb_to_linear())

func atmosphere() -> void:
	sun = find_children("*","DirectionalLight3D",false,false)[0]
	sun.directional_shadow_max_distance = 25.
	sun.shadow_bias = .048
	sun.light_angular_distance = .65
	var env := cam.environment
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	sky_paint.shader = preload("res://world/f6/Air.gdshader")
	sky_paint.set_shader_parameter("field",noise_map)
	env.sky.sky_material = sky_paint
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_sky_affect = 0.
	env.fog_height = 0.
	env.fog_light_energy = .78
	falling.shader = preload("res://world/f6/Flurry.gdshader")
	var cloud := batch(QuadMesh.new(),6700,falling,true)
	for i in cloud.instance_count:
		cloud.set_instance_transform(i,Transform3D.IDENTITY)
		cloud.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))

func select_day(i: int) -> void:
	weather = i
	lantern.light_energy = DAYS[i][11]*1.55
	var d: Array = DAYS[i]
	for k in 3:
		sky_paint.set_shader_parameter(["horizon","blue","mist"][k],Color(d[k]))
	sun.light_color = Color(d[3])
	sun.rotation_degrees = Vector3(-17 if i==1 else -48,-67,0)
	cam.environment.ambient_light_color = Color(d[4])
	cam.environment.fog_light_color = Color(d[5])
	cam.environment.fog_density = d[7]*.45
	falling.set_shader_parameter("rain",d[9])
	falling.set_shader_parameter("snow",d[10])
	for mat: ShaderMaterial in materials.values():
		mat.set_shader_parameter("breeze",d[8])
		mat.set_shader_parameter("wet",d[9])
		mat.set_shader_parameter("frost",d[10])
		mat.set_shader_parameter("shade",.93 if i==0 else .38)
		mat.set_shader_parameter("glow",d[11])

func frame(t: float) -> void:
	sun.light_energy = DAYS[weather][6]*(.88+.12*cos(t*1.25))
	for mat: ShaderMaterial in materials.values():
		mat.set_shader_parameter("clock",t)
	falling.set_shader_parameter("clock",t)
	sky_paint.set_shader_parameter("clock",t)
	actor.animate(t,DAYS[weather][8],weather==2 or weather==3)
	for color in ["322934","392e38","3c303d"]:
		materials[color].set_shader_parameter("turn",cos(.67*t))

func wide() -> void:
	foot = Vector2(.1,-.51)
	level = 0.
	yaw = 345.
	pitch = 7.
	cam.fov = 82.
	pose()

func home() -> void:
	foot = Vector2(.46,-.38)
	level = 0.
	yaw = 308.
	pitch = 5.
	cam.fov = 52.
	pose()

func portrait() -> void:
	var rain_view := weather==2
	foot = Vector2(-2.48,1.21) if rain_view else Vector2(-2.14,1.35)
	level = floor_at(foot,.98)
	yaw = 314. if rain_view else 308.
	pitch = 11. if rain_view else 9.
	cam.fov = 58. if rain_view else 53.
	pose()

func _ready() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = .022
	noise.fractal_octaves = 4
	var img := noise.get_seamless_image(256,256)
	img.generate_mipmaps()
	noise_map.set_image(img)
	rng.seed = 288
	super()
	if reviewing:
		return
	touches()
	actor = FIGURES.new()
	add_child(actor)
	actor.build(self)
	atmosphere()
	home()
	select_day(0)
	frame(0.)
	var args := OS.get_cmdline_user_args()
	if args.has("--stills") or args.has("--film"):
		reviewing = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var length := CUT_FRAMES if args.has("--film") else 1
		for i in DAYS.size():
			select_day(i)
			if i==1 or i==2:
				portrait()
			else:
				home()
			for k in length:
				frame(1.+float(i*CUT_FRAMES+k)/FILM_FPS)
				await RenderingServer.frame_post_draw
				var path := "user://moment_%04d.png" % (i*length+k) if length>1 else "user://weather_%d.png" % i
				if get_viewport().get_texture().get_image().save_png(path)!=OK:
					get_tree().quit(1)
					return
		get_tree().quit()

func _process(delta: float) -> void:
	if not reviewing and is_instance_valid(sun):
		elapsed += delta
		frame(elapsed)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not reviewing:
		if event.keycode>=KEY_1 and event.keycode<=KEY_5:
			select_day(event.keycode-KEY_1)
		if event.keycode==KEY_P:
			portrait()
			return
		if event.keycode==KEY_C:
			wide()
			return
		if event.keycode==KEY_R:
			home()
			return
	super(event)
