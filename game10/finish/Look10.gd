extends Node3D
## 클라우드·맥 공용 근접 사진기: 마을(Main.tscn)을 띄운 뒤 정해 둔 자리마다 사진을 찍고 끝냄.
## --env=exp:1.4,amb:1.5,ssao:1,vig:0 (vig = 비네트)
##   xvfb-run -a godot --path . --rendering-method gl_compatibility res://game10/finish/Look10.tscn -- \
##       --look="x,y,h,방향,숙임;..." --look-out=/tmp/look [--look-wait=10] [--look-size=1280x720]
## 좌표는 설계 m(x 동, y, 높이). h 는 땅에서 눈까지(0.3 = 바닥 근접), 방향은 설계 평면 각도(0 = +x, 90 = +y), 숙임은 아래 −.
## 높이 h 가 20 보다 크면 절대 높이로 봄.

var shots: Array = []
var out := "/tmp/look"
var wait := 10.0
var cam: Camera3D
var t := 0.0
var i := -1
var sky := ""           # --sky=clear → 감독 멈추고 그 하늘로 고정, 비·젖음 0(검사용: 장면마다 바뀌는 빛·비 빼고 모양만 봄)
var env_set := {}       # --env=exp:1.4,amb:1.5,ssao:1 → 사진 찍기 전에 WorldEnvironment 값을 바꿔 봄(분위기 시험)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--look="):
			for ps in a.substr(7).split(";", false):
				var v := ps.split(",")
				if v.size() >= 5:
					shots.append([float(v[0]), float(v[1]), float(v[2]), float(v[3]), float(v[4]), String(v[5]) if v.size() > 5 else ""])
		elif a.begins_with("--look-out="): out = a.substr(11)
		elif a.begins_with("--sky="): sky = a.substr(6)
		elif a.begins_with("--env="):
			for kv in a.substr(6).split(",", false):
				var p := kv.split(":")
				if p.size() == 2: env_set[p[0]] = float(p[1])
		elif a.begins_with("--look-wait="): wait = float(a.substr(12))
		elif a.begins_with("--look-size="):
			var s := a.substr(12).split("x")
			get_window().size = Vector2i(int(s[0]), int(s[1]))
	var main := (load("res://game10/Main.tscn") as PackedScene).instantiate()
	add_child(main)
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.03
	add_child(cam)
	DirAccess.make_dir_recursive_absolute(out)


func _ground(x: float, y: float) -> float:
	var sp := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 80, -y), Vector3(x, -20, -y))
	var h := sp.intersect_ray(q)
	return float(h["position"].y) if not h.is_empty() else 0.0


func _process(dt: float) -> void:
	t += dt
	if t < wait: return
	for n in get_tree().get_nodes_in_group("hud_fallback"): (n as CanvasItem).visible = false
	for n in get_tree().get_nodes_in_group("ui_menus"): if n is CanvasItem: (n as CanvasItem).visible = false
	var k := floori((t - wait) / 2.5)
	if k >= shots.size():
		get_tree().quit(); return
	if k != i:
		i = k
		_env()
		var s: Array = shots[k]
		var x: float = s[0]; var y: float = s[1]; var h: float = s[2]
		var gy := h if h > 10.0 else (-h if h < 0.0 else _ground(x, y) + h)      # 10 넘거나 음수(−z)면 절대 높이(지붕 밑·실내용)
		cam.global_position = Vector3(x, gy, -y)
		var hd := deg_to_rad(float(s[3]))
		cam.rotation = Vector3(deg_to_rad(float(s[4])), atan2(-cos(hd), -(-sin(hd))), 0)
		cam.make_current()
	var l := (t - wait) - k * 2.5
	if l > 2.0 and l - dt <= 2.0:
		var img := get_viewport().get_texture().get_image()
		var nm: String = shots[k][5] if String(shots[k][5]) != "" else "look_%02d" % k
		img.save_png(out.path_join(nm + ".png"))
		print("[look] ", nm, " ", cam.global_position)


func _env() -> void:
	if sky != "":
		for n in get_tree().root.find_children("Director", "", true, false):
			if n.has_method("apply_sky"):
				n.set_process(false)
				var sk: Dictionary = n.get("skies")
				if sk.has(sky): n.call("apply_sky", sk[sky])
				var rm = n.get("rain_mm")
				if rm is Node3D: (rm as Node3D).visible = false
		for g in ["rain_amount", "rain_wet", "rain_puddle"]: RenderingServer.global_shader_parameter_set(g, 0.0)
	if env_set.is_empty(): return
	if env_set.has("vig"):           # --env=vig:0 → 필름 비네트·그레인·번짐 끔(검수 사진이 가장자리부터 어두웠음, 2026-12-11)
		for cr in get_tree().root.find_children("*", "CanvasItem", true, false):
			var mt := (cr as CanvasItem).material
			if mt is ShaderMaterial and (mt as ShaderMaterial).shader != null and (mt as ShaderMaterial).shader.resource_path.ends_with("post.gdshader"):
				(mt as ShaderMaterial).set_shader_parameter("vignette", env_set["vig"])
				(mt as ShaderMaterial).set_shader_parameter("grain", 0.0)
				(mt as ShaderMaterial).set_shader_parameter("fringe", 0.0)
	var we :=get_tree().root.find_children("*", "WorldEnvironment", true, false)
	if we.is_empty(): return
	var e := (we[0] as WorldEnvironment).environment
	if env_set.has("exp"): e.tonemap_exposure = env_set["exp"]
	if env_set.has("amb"): e.ambient_light_energy = env_set["amb"]
	if env_set.has("ssao"): e.ssao_enabled = env_set["ssao"] > 0.5
	if env_set.has("white"): e.tonemap_white = env_set["white"]
	if env_set.has("tm"): e.tonemap_mode = int(env_set["tm"]) as Environment.ToneMapper
	if env_set.has("fog"): e.fog_density = env_set["fog"]
	if env_set.has("vig"):            # 필름 비네트(post.gdshader) 세기 — 검수 사진은 0 으로 밝게
		for n in get_tree().root.find_children("Director", "", true, false):
			var gr = n.get("grade")
			if gr is ColorRect and (gr as ColorRect).material is ShaderMaterial:
				((gr as ColorRect).material as ShaderMaterial).set_shader_parameter("vignette", env_set["vig"])
	if env_set.has("sun"):
		for l in get_tree().root.find_children("*", "DirectionalLight3D", true, false): (l as DirectionalLight3D).light_energy = env_set["sun"]
	if i == 0: print("[look] env ", e.tonemap_mode, " exp=", e.tonemap_exposure, " amb=", e.ambient_light_energy, " ssao=", e.ssao_enabled, " fog=", e.fog_density)
