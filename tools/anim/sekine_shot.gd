extends Node
func _ready() -> void:
	var out := OS.get_environment("OUT")
	var sv := SubViewport.new(); sv.size = Vector2i(900, 600); sv.own_world_3d = true; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; sv.msaa_3d = Viewport.MSAA_4X; add_child(sv)
	var we := WorldEnvironment.new(); we.environment = Environment.new(); we.environment.background_mode = Environment.BG_COLOR; we.environment.background_color = Color(0.1, 0.1, 0.11); we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; we.environment.ambient_light_color = Color(0.8, 0.85, 1); we.environment.ambient_light_energy = float(OS.get_environment("AMB") if OS.get_environment("AMB") != "" else "0.5"); we.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC; sv.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 30, 0); sun.light_energy = 0.8 if OS.get_environment("AMB") == "" else 0.0; sun.shadow_enabled = true; sv.add_child(sun)
	for q in [[Vector3(0, -0.05, 0), Vector3(12, 0.1, 12)], [Vector3(0, 1.5, -3.5), Vector3(12, 3, 0.2)]]:
		var fl := MeshInstance3D.new(); fl.mesh = BoxMesh.new(); fl.mesh.size = q[1]; fl.position = q[0]
		var m := StandardMaterial3D.new(); m.albedo_color = Color(0.42, 0.41, 0.38); fl.material_override = m; sv.add_child(fl)
	var cam := Camera3D.new(); cam.fov = 60; cam.near = 0.02; cam.position = Vector3(0, 1.56, 0); sv.add_child(cam); cam.current = true
	var fp := SekineFP10.new(); sv.add_child(fp); fp.setup(cam); fp.switch_on(true)
	var shots := [["torch", 0, 60], ["torch", -35, 40], ["torch", -70, 40], ["rummage", -35, 60], ["down", -60, 60], ["walk", -60, 45]]
	for s: Array in shots:
		match s[0]:
			"torch": fp.hold_torch()
			"rummage": fp.rummage()
			"down": fp.hands_down()
			"walk": fp.walk(1.2)
		cam.rotation_degrees = Vector3(s[1], 0, 0)
		for k in s[2]: await get_tree().process_frame
		RenderingServer.force_draw(false); sv.get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [out, s[0], -s[1]], 0.95)
	fp.hold_torch(); fp.walk(0); cam.rotation = Vector3.ZERO
	for k in 60: await get_tree().process_frame
	var c2 := Camera3D.new(); c2.fov = 45; sv.add_child(c2); c2.current = true
	c2.position = Vector3(1.6, 1.5, -2.2); c2.look_at(Vector3(0, 0.95, 0)); await get_tree().process_frame; RenderingServer.force_draw(false); sv.get_texture().get_image().save_jpg(out + "/ext.jpg", 0.95)
	c2.fov = 25; c2.position = fp.torch.global_position + Vector3(0.35, 0.28, -0.35); c2.look_at(fp.torch.global_position); await get_tree().process_frame; RenderingServer.force_draw(false); sv.get_texture().get_image().save_jpg(out + "/torch.jpg", 0.95)
	c2.position = fp.torch.global_position + Vector3(-0.45, 0.2, 0.2); c2.look_at(fp.torch.global_position); await get_tree().process_frame; RenderingServer.force_draw(false); sv.get_texture().get_image().save_jpg(out + "/torch2.jpg", 0.95)
	get_tree().quit()
