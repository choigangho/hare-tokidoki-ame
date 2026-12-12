extends Node3D
## 세키네 몸 사진: 인자 = 나갈 폴더, 몸(.vrm) ...
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var out := a[0]
	var sv := SubViewport.new(); sv.size = Vector2i(600, 1000); sv.msaa_3d = Viewport.MSAA_4X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; sv.own_world_3d = true; add_child(sv)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.72, 0.75, 0.79)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.45
	var we := WorldEnvironment.new(); we.environment = e; sv.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, 35, 0); sun.shadow_enabled = true; sv.add_child(sun)
	var cam := Camera3D.new(); sv.add_child(cam); cam.current = true
	var neco: AnimationLibrary = load("res://game10/anim/necocoya.res"); var ual: AnimationLibrary = load("res://game10/anim/ual.res")
	print("neco ", neco.get_animation_list(), " ual ", ual.get_animation_list())
	for i in range(1, a.size()):
		var ar := a[i].split("|"); var m := (load(ar[0]) as PackedScene).instantiate() as Node3D; sv.add_child(m)
		var ap := AnimationPlayer.new(); m.add_child(ap); ap.root_node = ap.get_path_to(m)
		ap.add_animation_library("neco", neco); ap.add_animation_library("ual", ual)
		if OS.get_environment("NOHAIR") != "":
			for h in m.find_children("*Hair*", "MeshInstance3D", true, false): h.visible = false
		for s: Array in [["idle", ar[1] if ar.size() > 1 else "ual/Idle_Loop", 0.0], ["walk", ar[2] if ar.size() > 2 else "neco/Walk1", 0.5]]:
			for yaw in [0, 45, 90, 180]:
				for c: Array in [["all", 0.88, 4.3, 26.0], ["face", 1.5, 1.1, 24.0], ["top", 1.2, 2.2, 26.0]]:
					m.rotation.y = deg_to_rad(yaw)
					cam.fov = c[3]; cam.position = Vector3(0, c[1], c[2]); cam.look_at(Vector3(0, c[1], 0))
					ap.play(s[1]); ap.seek(s[2], true); ap.pause()
					for k in 12: await get_tree().process_frame
					RenderingServer.force_draw(false)
					sv.get_texture().get_image().save_png("%s/m%d_%s_%s_%d.png" % [out, i, s[0], c[0], yaw])
		m.queue_free(); await get_tree().process_frame
	get_tree().quit()
