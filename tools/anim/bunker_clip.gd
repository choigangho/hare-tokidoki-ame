extends Node
## 1인칭 시험 영상(어두운 방 구석의 시오리). OUT=폴더
func _ready() -> void:
	var out := OS.get_environment("OUT"); var only := OS.get_environment("ONLY").split(",", false)
	var sv := SubViewport.new(); sv.size = Vector2i(1920, 1080); sv.own_world_3d = true; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; sv.msaa_3d = Viewport.MSAA_4X; add_child(sv)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.5, 0.6, 0.8); e.ambient_light_energy = 0.11; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = e; sv.add_child(we)
	var nz := NoiseTexture2D.new(); nz.seamless = true; nz.noise = FastNoiseLite.new(); nz.noise.frequency = 0.006; nz.noise.fractal_octaves = 6; nz.color_ramp = Gradient.new(); nz.color_ramp.set_color(0, Color(0.16, 0.155, 0.14)); nz.color_ramp.set_color(1, Color(0.42, 0.40, 0.36))
	var m := StandardMaterial3D.new(); m.albedo_texture = nz; m.uv1_triplanar = true; m.uv1_world_triplanar = true; m.uv1_scale = Vector3.ONE * 0.4; m.roughness = 0.95
	for q in [[Vector3(0, -0.05, 0), Vector3(8, 0.1, 8)], [Vector3(0, 1.3, -3.0), Vector3(8, 2.6, 0.2)], [Vector3(1.0, 1.3, 0), Vector3(0.2, 2.6, 8)], [Vector3(0, 2.65, 0), Vector3(8, 0.1, 8)]]:
		var b := MeshInstance3D.new(); b.mesh = BoxMesh.new(); b.mesh.size = q[1]; b.position = q[0]; b.material_override = m; sv.add_child(b)
	var s := ShioriCurl10.new(); sv.add_child(s); s.position = Vector3(0.46, 0, -2.5); s.rotation_degrees.y = -6.0
	var cam := Camera3D.new(); cam.fov = 55; cam.near = 0.02; sv.add_child(cam); cam.current = true
	var fp := SekineFP10.new(); sv.add_child(fp); fp.floor_y = 0.0
	var at := Vector3(0.12, 1.5, -0.25); cam.position = at; fp.setup(cam); fp.switch_on(true)
	var key := func(t: float, ks: Array) -> Vector3:      # [시각, 자리/각도]
		for i in range(ks.size() - 1):
			if t < ks[i + 1][0]: return (ks[i][1] as Vector3).lerp(ks[i + 1][1], smoothstep(ks[i][0], ks[i + 1][0], t))
		return ks[-1][1]
	var pos := [[0.0, Vector3(-0.05, 1.52, 1.7)], [0.6, Vector3(-0.05, 1.52, 1.7)], [3.2, Vector3(0.12, 1.5, 0.35)], [30.0, Vector3(0.12, 1.5, 0.35)]]
	var rot := [[0.0, Vector3(-6, 8, 0)], [1.4, Vector3(-12, -2, 0)], [3.4, Vector3(-17, -6, 0)], [30.0, Vector3(-17, -6, 0)]]
	var fov := [[0.0, Vector3.ONE * 50], [30.0, Vector3.ONE * 50]]
	s.sob(); var did := {}
	for fr in 312:
		var t := fr / 24.0
		cam.position = key.call(t, pos) + Vector3(sin(t * 1.1) * 0.006, sin(t * 2.0) * 0.008, 0); cam.rotation_degrees = key.call(t, rot) + Vector3(sin(t * 1.7) * 0.35, sin(t * 1.25) * 0.4, 0)
		fp.sway = Vector3(sin(t * 9.0) + sin(t * 13.7), sin(t * 11.0), 0) * 0.0009
		cam.fov = key.call(t, fov).x
		if fr == 14: fp.walk(0.6)
		if fr == 78: fp.walk(0.0)
		if fr == 184: s.still()
		if fr == 212: s.raise(cam)
		fp.light.light_energy = 2.4 * (0.25 if fr in [150, 151, 154, 190, 191] else 0.0 if fr in [192, 193] else 1.0)
		s.talk(maxf(0.0, sin((fr - 214) * 1.1)) * 0.4 if fr > 214 and fr < 246 else 0.0)
		for k in 2: await get_tree().process_frame
		if only.size() and not str(fr) in only: continue
		RenderingServer.force_draw(false); sv.get_texture().get_image().save_jpg("%s/f_%04d.jpg" % [out, fr], 0.93)
	get_tree().quit()
