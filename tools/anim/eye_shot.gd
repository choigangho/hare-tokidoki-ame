extends Node
func _ready() -> void:
	var out := OS.get_environment("OUT")
	var sv := SubViewport.new(); sv.size = Vector2i(1280, 960); sv.msaa_3d = Viewport.MSAA_4X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; sv.own_world_3d = true; add_child(sv)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.1, 0.1, 0.1); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.15; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = e; sv.add_child(we)
	var cam := Camera3D.new(); sv.add_child(cam); cam.current = true; cam.position = Vector3(0, 1.5, 3.0); cam.fov = 5
	var l := SpotLight3D.new(); sv.add_child(l); l.position = Vector3(0.17, 1.3, 2.7); l.look_at(Vector3(0, 0.5, 0.2)); l.light_energy = 2.2; l.spot_range = 16; l.light_color = Color(1, 0.86, 0.66); l.shadow_enabled = true
	var m := ShioriCurl10.new(); sv.add_child(m); m.still()
	for k in 60: await get_tree().process_frame
	var n := 0
	for v: Array in [[{}, 9.0, 0.0, Vector2(8, 0), 0.72]]:
		m.glare_over = v[0]; m.look.lim = v[1]; m.look.tilt = v[2]; m.look.part = v[3]; m.look.trim = v[4]
		if n == 0: m.raise(cam)
		else: m._glare(true)
		for k in 80: await get_tree().process_frame
		var h := (m.model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D)
		cam.look_at(h.global_transform * h.get_bone_global_pose(h.find_bone("LeftEye")).origin)
		await get_tree().process_frame
		RenderingServer.force_draw(false); sv.get_texture().get_image().save_jpg("%s/e%d.jpg" % [out, n], 0.95); n += 1
	get_tree().quit()
