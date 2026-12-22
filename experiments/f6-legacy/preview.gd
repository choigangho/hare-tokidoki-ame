extends SceneTree
## F6 H135 단면 확인용. 형상과 통행 폭만 보고 최종 사진은 Town으로 촬영한다.
const Lane := preload("res://world/districts/hillside/BayLane.gd")

func _initialize() -> void:
	render.call_deferred()

func paint(key: String) -> Material:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.from_string(key,Color("756f65"))
	return material

func render() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1 or DisplayServer.get_name()=="headless" or FileAccess.file_exists(args[0]):
		quit(2)
		return
	var lane := Lane.new()
	root.add_child(lane)
	lane.finish = paint
	var edges := lane.shaded_turn([],Callable())
	lane.finish_parts()
	var floor_mesh := ImmediateMesh.new()
	floor_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paint("80716a"))
	for i in range(1,edges[0].size()):
		for p in [edges[0][i-1],edges[0][i],edges[1][i-1],edges[0][i],edges[1][i],edges[1][i-1]]:
			floor_mesh.surface_set_normal(Vector3.UP)
			floor_mesh.surface_add_vertex(p)
	floor_mesh.surface_end()
	var floor_node := MeshInstance3D.new()
	floor_node.mesh = floor_mesh
	root.add_child(floor_node)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60,20,0)
	root.add_child(sun)
	var camera := Camera3D.new()
	root.add_child(camera)
	var axes := lane.shade_frame()
	camera.position = axes*Vector3(4.3,6.,1.24)
	camera.look_at(axes*Vector3(3.18,0.,1.),-axes.basis.x)
	camera.fov = 72.
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(args[0])
	quit(0 if result==OK else 1)
