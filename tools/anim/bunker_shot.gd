extends Node3D
## 시오리 웅크림 확인 사진: 인자 = 나갈 폴더
func _ready() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var sv := SubViewport.new(); sv.size = Vector2i(720, 720); sv.msaa_3d = Viewport.MSAA_4X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; sv.own_world_3d = true; add_child(sv)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.5, 0.52, 0.55); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.5
	var we := WorldEnvironment.new(); we.environment = e; sv.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, 35, 0); sun.shadow_enabled = true; sv.add_child(sun)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(6, 6); fl.mesh = pm; var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.45, 0.45, 0.43); fl.material_override = fm; sv.add_child(fl)
	var cam := Camera3D.new(); cam.fov = 32; sv.add_child(cam); cam.current = true
	var m := ShioriCurl10.new(); sv.add_child(m);
	var tg := Node3D.new(); sv.add_child(tg); tg.position = Vector3(0, 1.5, 4.2)
	for s in ["idle", "mid", "up"]:
		if s == "idle": m.still()
		elif s == "mid": m.raise(tg)
		for k in (90 if s == "idle" else 36 if s == "mid" else 90): await get_tree().process_frame
		for yaw in [35, 90, 0, 1]:
			var d := Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))
			cam.fov = 32; cam.position = d * 2.0 + Vector3(0, 1.15, 0.12); cam.look_at(Vector3(0, 0.42, 0.12))
			if yaw == 1: cam.position = tg.position; cam.fov = 10; cam.look_at(Vector3(0, 0.5, 0.2))      # 주인공 눈에서 당겨 봄
			await get_tree().process_frame
			RenderingServer.force_draw(false)
			sv.get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [out, s, yaw], 0.95)
	get_tree().quit()
