extends Node3D
## 세키네 걸음 비교 영상 틀: 걸음마다 옆·비스듬 두 칸(제자리 걷기 + 움직이는 바닥). 창 없이 godot_bg 로.
## -- <폴더> <몸.vrm> <애니 이름:바닥속도> ...
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var body: PackedScene = load(a[1]); var views: Array = []
	for i in range(2, a.size()):
		var nm := a[i].get_slice(":", 0); var spd := float(a[i].get_slice(":", 1))
		for side in [true, false]:
			var sv := SubViewport.new(); sv.size = Vector2i(480, 640); sv.msaa_3d = Viewport.MSAA_4X; sv.own_world_3d = true
			sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(sv)
			var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.74, 0.77, 0.8)
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.5
			var we := WorldEnvironment.new(); we.environment = e; sv.add_child(we)
			var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, 25, 0); sun.shadow_enabled = true; sv.add_child(sun)
			var cam := Camera3D.new(); cam.fov = 28; sv.add_child(cam); cam.current = true
			var yaw := -PI / 2 if side else -PI / 4
			cam.position = Vector3(0, 0.95, 4.4); cam.look_at(Vector3(0, 0.85, 0))
			var fl := Node3D.new(); sv.add_child(fl); fl.rotation.y = yaw + PI / 2
			for k in range(-24, 25):
				var q := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(0.25, 6.0); q.mesh = pm
				var m := StandardMaterial3D.new(); m.albedo_color = Color(0.5, 0.52, 0.56) if k % 2 == 0 else Color(0.62, 0.64, 0.68); q.material_override = m
				q.position = Vector3(k * 0.25, 0, 0); fl.add_child(q)
			var strips := fl.get_children()
			var b := body.instantiate() as Node3D; sv.add_child(b); b.rotation.y = yaw
			var ap := AnimationPlayer.new(); b.add_child(ap); ap.root_node = ap.get_path_to(b)
			ap.add_animation_library("neco", load("res://game10/anim/necocoya.res")); ap.add_animation_library("ual", load("res://game10/anim/ual.res"))
			ap.get_animation(nm).loop_mode = Animation.LOOP_LINEAR; ap.play(nm)
			views.append([sv, strips, spd])
	for k in 30: await get_tree().process_frame
	for n in 180:
		await get_tree().process_frame
		for v: Array in views:
			(v[1][0].get_parent() as Node3D).position = (Basis(Vector3.UP, (v[1][0].get_parent() as Node3D).rotation.y) * Vector3(fposmod(n * float(v[2]) / 30.0, 0.5), 0, 0))
		RenderingServer.force_draw(false)
		for j in views.size(): (views[j][0] as SubViewport).get_texture().get_image().save_jpg("%s/v%d_%04d.jpg" % [a[0], j, n], 0.92)
	get_tree().quit()
