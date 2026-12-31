extends Node3D
# 돌담만 세워 놓고 빨리 찍는다: godot … res://pixel/stone/Try.tscn -- 폴더 이름=담,눈x,y,z,보는x,y,z,각[,시각] …   영상은 --film=장수 를 붙인다
var eye := Camera3D.new()
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ShaderMaterial.new()
	env.sky.sky_material.shader = load("res://pixel/sky.gdshader")
	var sunward := Vector3(1.,.235,.40)      # 거리의 해(Street.gd)를 돌담이 보는 쪽에 맞게 반 바퀴 돌린 것
	env.sky.sky_material.set_shader_parameter("sun",sunward)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true
	env.glow_intensity = .42
	env.glow_bloom = .02
	env.glow_hdr_threshold = .8
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.look_at_from_position(sunward,Vector3.ZERO)
	sun.light_color = Color("ffb884")
	sun.light_energy = 2.
	sun.shadow_enabled = true
	sun.shadow_bias = .02
	sun.shadow_normal_bias = .4
	sun.directional_shadow_max_distance = 22.
	add_child(eye)
	eye.near = .05
	var walls := {}
	var tile := preload("res://pixel/stone/Stone.gd")
	add_child(tile.sheet("st_ground",Vector3(-6,0,-.10),Vector3.RIGHT,Vector3.BACK,Vector2(12,4.2)))
	add_child(tile.sheet("st_ground",Vector3(-2.95,2.46,-2.6),Vector3.RIGHT,Vector3.BACK,Vector2(5.9,2.05),Color(.75,.95,.6)))
	var film := 0
	for a: String in args.slice(1):
		if a.begins_with("--film="): film = int(a.get_slice("=",1))
	for a: String in args.slice(1):
		if a.begins_with("--"): continue
		var v := a.get_slice("=",1).split(",")
		for k: String in walls: walls[k].hide()
		if v[0] not in walls:
			walls[v[0]] = old(v[0]) if v[0].begins_with("mw_") else tile.stand(v[0],self)
			for b: String in args:
				if b.begins_with("--calm=") and walls[v[0]].get_child_count(): walls[v[0]].get_child(0).material_override.set_shader_parameter("calm",float(b.get_slice("=",1)))
		walls[v[0]].show()
		eye.position = Vector3(float(v[1]),float(v[2]),float(v[3]))
		eye.look_at(Vector3(float(v[4]),float(v[5]),float(v[6])))
		eye.fov = float(v[7])
		for i in maxi(film,1):
			var g: Node = walls[v[0]].get_node_or_null("Green")
			if g: g.material_override.set_shader_parameter("now",i/15.)
			for j in (1 if i else 4): await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s%s.png"%[args[0],a.get_slice("=",0),"_%04d"%i if film else ""])
	get_tree().quit()

# 견줄 옛 돌담: 판판한 벽에 그림만 붙인 것. 같은 자리, 같은 빛
func old(title: String) -> Node3D:
	var node := MeshInstance3D.new()
	var im: Image = load("res://pixel/stone/Stone.gd").paint(title)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/dot.gdshader")
	mat.set_shader_parameter("art",ImageTexture.create_from_image(im))
	mat.set_shader_parameter("dots",Vector2(im.get_size()))
	mat.set_shader_parameter("open_sky",3.5)
	mat.set_shader_parameter("reach",240.)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var whole := Vector2(im.get_size())/96.
	for q: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
		tool.set_normal(Vector3.BACK)
		tool.set_tangent(Plane(Vector3.RIGHT,1.))
		tool.set_uv(Vector2(q.x*6.6,q.y*2.55)/whole)
		tool.add_vertex(Vector3(q.x*6.6-3.3,2.55-q.y*2.55,-.02))
	node.mesh = tool.commit()
	node.material_override = mat
	add_child(node)
	return node
