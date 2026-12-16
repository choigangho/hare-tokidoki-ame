class_name Director10 extends Node3D
## 장면 감독 — 언리얼 AAsaDirector 옮김(ue/Asagiri/Source/Asagiri/AsaDirector.cpp).
## 장면표 game10/data/story/story.json 을 장(chapter)·단계(step) 순서대로 돌림.
## 하늘·비·젖음·불꽃·전철 흔들림·길 안내·시오리 앞장서기·사진·현상·화질 단계.
## 좌표: 장면표는 언리얼 cm → U.p() 로 Godot m.

static var shared: Director10

signal chapter_started(index: int)
signal step_started(step: Dictionary)

enum Mode { HIDDEN, STAND, LEAD, LEAVE }
const LEAD_ID := "shiori"

# ── 다른 스레드가 읽는 값(UI·동작) ──
var notebook_open := false
var notebook_back := false
var phone_a := 0.0
var viewfinder := false
var aligned := false
var cur_era := 2026
var chap_scenes := PackedStringArray()   # 단계 → 장면 id(PropSet10)
var cur_scene := ""
var _props_dirty := false
var rain := 0.0
var fig_mode := {}            # id → "hidden"/"stand"/"lead"/"leave"
var chapters: Array = []
var quality := 1

# ── HUD 가 읽는 값 ──
var fade_a := 1.0
var fade_to := 1.0
var fade_spd := 1.0
var flash_a := 0.0
var card_lines: PackedStringArray = []
var card_a := 0.0
var card_left := 0.0
var card_dim := 0.0
var sub_who := ""
var sub_text := ""
var sub_left := 0.0
var sub_a := 0.0
var phone_who := ""
var phone_text := ""
var phone_left := 0.0
var objective := ""
var prompt := ""
var hint := ""
var chapter_title := ""
var arrow := false
var arrow_angle := 0.0        # 라디안, 0 = 앞, + = 왼쪽
var arrow_dist := 0.0
var develop_t := -1.0
var develop_sec := 12.0
var photos: Array[Texture2D] = []
var note_todo: PackedStringArray = []
var note_done: PackedStringArray = []
var film_amt := 0.0
var ended := false

# ── 안쪽 ──
var story: Dictionary = {}
var skies := {}
var sky_cur := {}
var sky_from := {}
var sky_to := {}
var sky_t := 1.0
var sky_sec := 3.0
var last_wet := -1.0
var rain_from := 0.0
var rain_to := 0.0
var rain_t := 1.0
var rain_sec := 3.0
var mute := false
var ground_wet := 0.0
var puddle := 0.0
var rain_density := 0.75

var chap := -1
var step_i := 0
var step: Dictionary = {}
var step_type := ""
var step_t := 0.0
var step_started_ := false
var intro_left := 0.0
var clock := 0.0
var auto := false

var route_p := PackedVector3Array()
var route_w: Array[bool] = []
var route_s := PackedFloat32Array()
var warp_lines := {}
var warp_fx := {}
var warp_mute := {}
var warp_phase := 0
var warp_to := 0
var warp_t := 0.0
var warp_line_i := 0

var player_i := 0
var player_s := 0.0
var shiori_s := 0.0
var shiori_wait := 0.0
var shiori_run := false
var lead_stop_i := -1
var pending_stand := false
var leave_to := Vector3.ZERO
var last_progress_t := 0.0
var last_progress_i := 0

var goto_on := false
var goto_at := Vector3.ZERO
var goto_r := 4.0
var goto_i := -1
var align_hold := 0.0
var cut_done := false
var quality_msg_t := 0.0

var figs := {}                # id → Figure10
var fig_at := {}
var fig_face := {}

var train_t := 0.0
var fire_t := 0.0
var next_burst := 0.0
var sparks: Array = []        # [pos, vel, life, color]

var tour: Array = []          # [[pos, yaw, pitch]]
var tour_t := 0.0
var tour_shot := 0
var tour_acc := 0.0
var tour_n := 0
var tour_worst := 0.0
var tour_out := ""

# ── 장면 노드 ──
var sun: DirectionalLight3D
var world_env: WorldEnvironment
var env: Environment
var sky_mat: ProceduralSkyMaterial
var grade: ColorRect          # 필름 색(post.gdshader)
var rain_mm: MultiMeshInstance3D
var drops := PackedVector3Array()
var fire_mm: Array[MultiMeshInstance3D] = []
var base_sun := 2.2
var base_sky := 1.0
var base_fog := 0.0028
var fog_mul := 1.0           # 시험: --fog=배율(마을 모양 볼 때 안개 줄이기)
var film_cam: Node = null     # UI 스레드 FilmCamera(그룹 film_camera) 있으면 셔터를 맡김


func _init() -> void:
	shared = self


func _ready() -> void:
	process_priority = -10            # 플레이어보다 먼저(frozen·auto 를 정함)
	_build_env()
	_build_rain()
	_build_fire()
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		quality = int(cfg.get_value("video", "quality", 1))
	apply_quality(quality, false)
	var g := get_node_or_null("/root/Game")
	if g and "_res_on" in g:
		g._res_on = false             # v9z 자동 해상도는 끔(화질 단계가 맡음)
	_load_story()
	add_child(Pen10.new())         # 펜 맛 화면 시험(T)


## Main10 이 마을을 다 지은 뒤 부름. 명령줄: -- --chapter=N --auto --quality=Q --tour="x,y,z,yaw,pitch;..." --notitle --bench[=자리표]
func begin() -> void:
	var start_c := 0
	var test := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--chapter="):
			start_c = int(a.substr(10)); test = true
		elif a == "--auto":
			auto = true; test = true
		elif a.begins_with("--fog="):
			fog_mul = maxf(0.0, float(a.substr(6)))
		elif a.begins_with("--quality="):
			apply_quality(clampi(int(a.substr(10)), 0, 2), false)
		elif a == "--uncap":
			Engine.max_fps = 0
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)   # 수직 동기도 꺼야 60 위로 잼
		elif a == "--notitle" or a == "--trial" or a.begins_with("--trial="):
			test = true
		elif a.begins_with("--tour="):
			test = true
			for ps in a.substr(7).trim_prefix("\"").trim_suffix("\"").split(";", false):
				var v := ps.split(",")
				if v.size() >= 5:
					tour.append([U.p([float(v[0]), float(v[1]), float(v[2])]), float(v[3]), float(v[4])])
			tour_t = -8.0
		elif a.begins_with("--tour-out="):
			tour_out = a.substr(11)
	if Town10.world == "v11":           # v11 마을(tools/plan11): 장면표는 옛 지도 좌표라 이야기 없이 걷기만
		var at := Vector3(150.0, 6.0, -30.0)
		var w = U.json(U.DATA + "v11/world_v11.json")
		if w is Dictionary and w.has("spawn"):
			var sp: Array = w["spawn"]["at"]
			at = Vector3(float(sp[0]), float(sp[2]), -float(sp[1]))      # 설계 m (x, y 북, z) → Godot (x, z, −y)
		if w is Dictionary and w.has("chunks") and not OS.get_environment("V11_ALL"):   # 열린 조각 밖은 셰이더가 안 그림(모델은 경계 넘어도 됨)
			var r := Rect2()
			var first := true
			for c: Dictionary in w["chunks"]:
				if String(c.get("state", "")) != "open": continue
				for p: Array in c["poly"]:
					var v := Vector2(float(p[0]), -float(p[1]))
					if first: r = Rect2(v, Vector2.ZERO); first = false
					else: r = r.expand(v)
			if not first:
				r = r.grow(3.0)      # 걸친 집(가운데가 안이면 통째로 남김)이 반으로 잘려 보이지 않게 3 m 여유
				RenderingServer.global_shader_parameter_set("chunk_clip", Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
		teleport(at)
		if skies.has("clear"):          # 장을 안 거치므로 하늘을 여기서 정함(안 하면 Godot 기본 안개 0.01 그대로)
			sky_cur = skies["clear"].duplicate(); sky_from = sky_cur; sky_to = sky_cur; sky_t = 1.0
			apply_sky(sky_cur)
		fade_to = 0.0
		fade_spd = 0.8
		var pl := player()
		if pl: pl.frozen = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if Bench10.attach(self, "res://game10/bench_spots_v11.json") != null:
			test = true      # --bench: v11 자리표(game10/bench_spots_v11.json)
		return
	if Bench10.attach(self) != null:
		test = true          # --bench: 성능 기준선 측정(game10/Bench10.gd)
	if chapters.size():
		start_chapter(clampi(start_c, 0, chapters.size() - 1))
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--step="):          # 시험: 장의 N 번째 단계부터(그 앞 마지막 자리로 옮김)
				_skip_to_step(int(a.substr(7)))
	var menus := get_tree().get_first_node_in_group("ui_menus")
	if not test and menus and menus.has_method("show_title"):
		menus.show_title()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ------------------------------------------------------------------ 불러오기
func _load_story() -> bool:
	var o = U.json(U.DATA + "story/story.json")
	if not (o is Dictionary):
		push_error("[asa] story.json 없음 — tools/godot10/sync.py 먼저")
		return false
	story = o
	chapters = story.get("chapters", [])
	var trial := Trial10.load_chapters()         # --trial: 대사 없는 시험판 장면만(game10/trial/)
	if trial.size():
		chapters = trial
	for k in story.get("sky", {}):
		var s: Dictionary = story["sky"][k]
		skies[k] = {
			"sun": U.num(s, "sun", 1.0), "pitch": U.num(s, "pitch", -40.0), "yaw": U.num(s, "yaw", 215.0),
			"sky": U.num(s, "sky", 1.0), "fog": U.num(s, "fog", 1.0), "sat": U.num(s, "sat", 1.0),
			"fogcol": U.col3(s, "fogcol", Color(0.55, 0.62, 0.72)), "tint": U.col3(s, "tint", Color(1, 1, 1)),
			"night": U.num(s, "night", 0.0)}
	print("[asa] 장면표 %d 장, 하늘 %d" % [chapters.size(), skies.size()])
	return true


static func sky_lerp(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var r := {}
	for k in a:
		r[k] = lerp(a[k], b.get(k, a[k]), t)
	return r


# ------------------------------------------------------------------ 장면 노드
func _build_env() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 90.0
	sun.light_angular_distance = 0.5
	add_child(sun)
	sky_mat = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_sky_affect = 0.35
	env.adjustment_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_hdr_threshold = 1.2
	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	# 필름 색(채도는 Environment, 이득·바램·비네트·그레인·번짐은 화면 셰이더)
	var cl := CanvasLayer.new()
	cl.layer = -1
	add_child(cl)
	grade = ColorRect.new()
	grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = load("res://game10/shaders/post.gdshader")
	grade.material = sm
	grade.add_to_group("hide_in_photo_never")
	cl.add_child(grade)


func apply_sky(s: Dictionary) -> void:
	if s.is_empty():
		return
	sun.light_energy = base_sun * float(s["sun"])
	sun.rotation = U.rot_ue(float(s["pitch"]), float(s["yaw"]), 0.0)
	var fc: Color = s["fogcol"]
	var night: float = s["night"]
	sky_mat.sky_horizon_color = fc
	sky_mat.sky_top_color = fc.darkened(0.35).lerp(Color(0.25, 0.4, 0.65), 0.35 * (1.0 - night))
	sky_mat.ground_horizon_color = fc.darkened(0.1)
	sky_mat.ground_bottom_color = Color(0.32, 0.29, 0.26)     # 아래 반구 회갈색(언리얼 큐브맵 하늘빛과 같게)
	sky_mat.sky_energy_multiplier = lerpf(1.0, 0.08, night)
	sky_mat.sun_angle_max = 20.0
	env.ambient_light_energy = base_sky * float(s["sky"])
	env.fog_density = base_fog * float(s["fog"]) * fog_mul
	env.fog_light_color = fc
	var fm := film_amt
	var sat: float = float(s["sat"]) * (1.0 - 0.18 * fm)
	env.adjustment_saturation = sat
	env.adjustment_contrast = 1.0 - 0.08 * fm
	env.tonemap_exposure = pow(2.0, -1.6 * night)
	var t: Color = s["tint"]
	var sm := grade.material as ShaderMaterial
	sm.set_shader_parameter("gain", Vector3(t.r * (1.0 + 0.05 * fm), t.g * (1.0 + 0.015 * fm), t.b * (1.0 - 0.06 * fm)))
	sm.set_shader_parameter("offset", Vector3(0.012, 0.010, 0.006) * fm)
	sm.set_shader_parameter("vignette", 0.25 + 0.35 * fm)
	sm.set_shader_parameter("grain", 0.38 * fm)
	sm.set_shader_parameter("fringe", 0.9 * fm)


func _build_rain() -> void:
	# 가는 막대 3200개(카메라 둘레 30 m 상자에서 돌림, 화질 단계에 따라 일부만 씀)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.012, 0.5, 0.012)
	var m := ShaderMaterial.new()
	m.shader = load("res://game10/shaders/rain.gdshader")
	mesh.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = 3200
	mm.visible_instance_count = 0
	rain_mm = MultiMeshInstance3D.new()
	rain_mm.name = "Rain"
	rain_mm.multimesh = mm
	rain_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain_mm.custom_aabb = AABB(Vector3(-1e4, -1e3, -1e4), Vector3(2e4, 2e3, 2e4))
	rain_mm.add_to_group("hide_in_photo")
	add_child(rain_mm)
	drops.resize(3200)
	for i in 3200:
		drops[i] = Vector3(randf() * 30.0, randf() * 14.0, randf() * 30.0)


func _build_fire() -> void:
	var cols := [Color(1, 0.55, 0.2), Color(0.5, 0.8, 1), Color(1, 0.35, 0.5), Color(0.9, 0.95, 0.6)]
	for c in 4:
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 6
		s.rings = 3
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = cols[c]
		m.emission_enabled = true
		m.emission = cols[c]
		m.emission_energy_multiplier = 6.0
		s.material = m
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = s
		mm.instance_count = 160
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-1e4, -1e3, -1e4), Vector3(2e4, 2e3, 2e4))
		add_child(mi)
		fire_mm.append(mi)


# ------------------------------------------------------------------ 화질(F5 가벼움 · F6 보통 · F7 높음)
func apply_quality(q: int, save: bool) -> void:
	quality = clampi(q, 0, 2)
	var vp := get_viewport()
	vp.scaling_3d_scale = [0.6, 0.85, 1.0][quality]
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if quality == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	Engine.max_fps = 60 if quality == 2 else 30
	rain_density = [0.45, 0.75, 1.0][quality]
	if sun:
		sun.directional_shadow_max_distance = [60.0, 90.0, 140.0][quality]
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if quality == 0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096][quality], true)
	if env:
		env.ssao_enabled = quality > 0
		env.ssr_enabled = quality == 2
		env.glow_enabled = quality > 0
	if save:
		var cfg := ConfigFile.new()
		cfg.load("user://settings.cfg")
		cfg.set_value("video", "quality", quality)
		cfg.save("user://settings.cfg")
	print("[asa] 화질 %d" % quality)


# ------------------------------------------------------------------ 도우미
func player() -> Player10:
	return Player10.shared


func ground(at: Vector3, up := 1.5, down := 6.0) -> Vector3:
	var ex: Array[RID] = []
	if player():
		ex.append(player().get_rid())
	return U.ground(get_world_3d(), at, up, down, ex)


## 컷에 look 이 없으면(null) 가까운 인물(10 m 안, 시오리 빼고), 없으면 길의 앞쪽을 봄 — 예전엔 원점(0,0,0)을 봤음.
func _cut_look(at: Vector3) -> Variant:
	var best: Variant = null
	var bd := 100.0
	for id in figs:
		var f: Figure10 = figs[id]
		if id == LEAD_ID or not f.visible:
			continue
		var d := at.distance_squared_to(f.global_position)
		if d < bd:
			bd = d; best = f.global_position + Vector3(0, 1.5, 0)
	if best != null or route_p.is_empty():
		return best
	var bi := 0
	var bdr := 1e18
	for i in route_p.size():
		var d2 := route_p[i].distance_squared_to(at)
		if d2 < bdr:
			bdr = d2; bi = i
	var ahead := route_p[mini(bi + 3, route_p.size() - 1)]
	return null if U.dist2d(ahead, at) < 0.5 else ahead + Vector3(0, 1.5, 0)


func teleport(at: Vector3, look = null) -> void:
	var pl := player()
	if pl == null:
		return
	pl.place(ground(at, 1.8, 8.0))
	if look is Vector3:
		pl.look_at_point(look, 35.0)


func say(who: String, text: String, sec: float) -> void:
	sub_who = who
	sub_text = text
	sub_left = sec
	print("[asa] 자막 %s: %s" % [who, text])


func fig(id: String) -> Figure10:
	if figs.has(id):
		return figs[id]
	var f := Figure10.new()
	add_child(f)
	f.build(id, story.get("figures", {}).get(id, {}))
	f.visible = false
	figs[id] = f
	fig_mode[id] = "hidden"
	return f


func _mode(id: String) -> int:
	return ["hidden", "stand", "lead", "leave"].find(str(fig_mode.get(id, "hidden")))


func _set_mode(id: String, m: int) -> void:
	fig_mode[id] = ["hidden", "stand", "lead", "leave"][m]


## UI 「이어 걷기」: 슬롯 0 에서 이어 감(장 처음부터, 노트는 저장된 대로)
func continue_game() -> void:
	if not Save10.load_into(0, self):
		jump_chapter(maxi(chap, 0))


## UI 일시정지 「노트」
func open_notebook() -> void:
	notebook_open = true


## UI 일시정지 일지: {index, chapter(id), title, era(글), date, frame}. 장 번호는 장 id(c1 → 1장)로 셈(c0 머리말은 0)
func pause_info() -> Dictionary:
	var out := {"index": maxi(chap, 0), "chapter": "", "title": chapter_title, "era": "", "date": "", "frame": 0}
	if chap < 0 or chap >= chapters.size():
		return out
	var c: Dictionary = chapters[chap]
	var cid := U.str_(c, "id")
	out["chapter"] = cid
	out["date"] = U.T("STORY_%s_date" % cid, U.str_(c, "date"))
	var era := int(U.num(c, "era", 2026))
	var n := cid.substr(1).to_int() if cid.begins_with("c") else chap
	out["era"] = "%d · %s" % [era, U.T("UI_PAUSE_CH", "%d장") % n] if n > 0 else str(era)
	if out["date"] != "":
		out["era"] = "%s · %s" % [out["date"], out["era"]]
	var fc := get_tree().get_first_node_in_group("film_camera")
	if fc and era < 2030 and bool(fc.get("film_loaded")):
		out["frame"] = 37 - int(fc.get("left"))
	return out


func jump_chapter(i: int) -> void:
	develop_t = -1.0
	ended = false
	sparks.clear()
	fire_t = 0.0
	train_t = 0.0
	start_chapter(i)


func set_auto(on: bool, time_scale := 1.0) -> void:
	auto = on
	Engine.time_scale = time_scale


func get_status() -> String:
	return "장 %d 단계 %d %s  자리 %d/%d" % [chap, step_i, step_type, player_i, route_p.size()]


# ------------------------------------------------------------------ 장
func _skip_to_step(n: int) -> void:
	var steps: Array = chapters[chap].get("steps", [])
	n = clampi(n, 0, steps.size() - 1)
	var at: Variant = null
	var look: Variant = null
	for k in n:
		var s: Dictionary = steps[k]
		if U.has_p(s, "at") and str(s.get("t", "")) in ["goto", "cut", "photo", "interact"]:
			at = U.p(s["at"]); look = U.p(s["look"]) if U.has_p(s, "look") else null
	step_i = n
	step_started_ = false
	_sync_props()
	if at is Vector3:
		teleport(at, look if look is Vector3 and U.dist2d(look, at) > 0.5 else _cut_look(at))
	print("[asa] 시험: %d 단계부터" % n)


func start_chapter(i: int) -> void:
	if i < 0 or i >= chapters.size():
		ended = true
		fade_to = 1.0
		fade_spd = 0.5
		objective = ""
		prompt = ""
		chapter_title = ""
		card_lines = PackedStringArray([U.T("HUD_END", "— 끝 —"), "", U.T("HUD_END_QUIT", "Esc  나가기")])
		card_a = 1.0
		card_left = 1e9
		card_dim = 0.0
		print("[asa] 끝까지 옴")
		Steam10.on_chapter(chapters.size(), chapters.size())
		return
	chap = i
	step_i = 0
	step_started_ = false
	var c: Dictionary = chapters[i]
	print("[asa] 장 시작 %d %s" % [i, U.str_(c, "id")])
	for id in figs:
		figs[id].visible = false
		figs[id].set_umbrella(false)
		_set_mode(id, Mode.HIDDEN)
	shiori_run = false
	lead_stop_i = -1
	goto_on = false
	goto_i = -1
	pending_stand = false
	objective = ""; prompt = ""; hint = ""
	viewfinder = false; notebook_open = false; notebook_back = false
	sub_left = 0.0; phone_left = 0.0; warp_phase = 0
	# 길
	route_p.clear(); route_w.clear(); route_s.clear()
	warp_lines.clear(); warp_fx.clear(); warp_mute.clear()
	var r = c.get("route")
	if r is Array:
		for v in r:
			route_p.append(U.p(v))
			route_w.append(v.size() > 3 and float(v[3]) > 0.5)
			var k := route_p.size() - 1
			route_s.append(0.0 if k == 0 else route_s[k - 1] + (0.0 if route_w[k] else route_p[k - 1].distance_to(route_p[k])))
	for o in c.get("warps", []):
		var k := int(o.get("i", -1))
		var lines: Array = []
		for x in o.get("lines", []):
			lines.append([str(x[0]), str(x[1]), float(x[2]) if x.size() > 2 else 3.0])
		warp_lines[k] = lines
		if o.has("fx"): warp_fx[k] = str(o["fx"])
		if bool(o.get("mute", false)): warp_mute[k] = true
	# 장면 소품: 장·단계(장면)에 맞는 것만 보임(규칙은 PropSet10.gd)
	var era := int(U.num(c, "era", 2026))
	chap_scenes = PropSet10.scenes_of_steps(c.get("steps", []))
	cur_scene = ""
	cur_era = era
	_props_dirty = true
	_sync_props()
	# 과거(2026) = 필름, 현재(2036) = 디지털
	film_amt = 1.0 if U.bool_(c, "film", era < 2030) else 0.0
	# 하늘·비
	var sn := U.str_(c, "sky")
	if skies.has(sn):
		sky_cur = skies[sn].duplicate(); sky_from = sky_cur; sky_to = sky_cur; sky_t = 1.0; last_wet = -1.0
	apply_sky(sky_cur)
	rain = U.num(c, "rain", 0.0); rain_to = rain; rain_from = rain; rain_t = 1.0; mute = false
	ground_wet = 1.0 if rain > 0.05 else 0.0
	puddle = clampf(rain * 1.2, 0.0, 0.85) if rain > 0.05 else 0.0
	# 노트(6장): 찍을 자리
	note_todo.clear()
	if U.bool_(c, "notebook", false):
		note_done.clear(); photos.clear()
		for s in c.get("steps", []):
			if str(s.get("t", "")) == "photo":
				note_todo.append(U.ST(s, "note"))
	# 자리
	var st: Dictionary = c.get("start", {})
	teleport(U.p(st.get("at")), U.p(st.get("look")) if st.has("look") else null)
	var pl := player()
	if pl:
		pl.lock_move = U.bool_(c, "lock", false)
		pl.running = false
	cur_era = era
	Acts10.on_chapter(era)
	Trial10.on_chapter(self)
	player_i = 0; player_s = 0.0; shiori_s = 0.0
	last_progress_t = clock; last_progress_i = 0
	_update_progress()
	chapter_title = U.T("STORY_%s_title" % U.str_(c, "id"), U.str_(c, "title"))
	fade_a = 1.0; fade_to = 1.0
	if chapter_title != "":
		card_lines = PackedStringArray([chapter_title, "", U.T("STORY_%s_sub" % U.str_(c, "id"), U.str_(c, "sub"))])
		card_a = 1.0; card_dim = 0.0; card_left = 0.0
		intro_left = 4.2
	else:
		intro_left = 0.6
	Steam10.on_chapter(i, chapters.size())
	Save10.save(0, self)                       # 자동 저장(슬롯 0)
	var meta := get_node_or_null("/root/UiMeta")   # UI 스레드: 본 장 기록·저장 우산 표시
	if meta:
		if meta.has_method("mark_chapter_seen"): meta.mark_chapter_seen(U.str_(c, "id"))
		if meta.has_method("notify_saved"): meta.notify_saved()
	chapter_started.emit(i)


## 지금 단계의 장면(step_i 기준). 바뀌었을 때만 소품을 다시 켜고 끔.
func _sync_props() -> void:
	var sc := ""
	if step_i < chap_scenes.size():
		sc = chap_scenes[step_i]
	elif chap_scenes.size() > 0:
		sc = chap_scenes[chap_scenes.size() - 1]
	if sc == cur_scene and not _props_dirty:
		return
	cur_scene = sc
	_props_dirty = false
	var era_props: Dictionary = story.get("era_props", {})
	var shown := 0
	for n in get_tree().get_nodes_in_group("scene_prop"):
		var name: String = n.get_meta("prop_name", "")
		var show := PropSet10.should_show(name, n.get_meta("prop_def", {}), n.get_meta("place_scenes", []), era_props, cur_scene, cur_era)
		if show: shown += 1
		_show_prop(n, show)
	print("[asa] 장면 %s 소품 %d개 켬" % [cur_scene, shown])


func _show_prop(n: Node, show: bool) -> void:
	if n is Node3D:
		n.visible = show
	for cs in n.find_children("*", "CollisionShape3D", true, false):
		(cs as CollisionShape3D).set_deferred("disabled", not show)


# ------------------------------------------------------------------ 길
func _next_warp_after(i: int) -> int:
	for j in range(i + 1, route_p.size()):
		if route_w[j]:
			return j
	return -1


func _nearest_route(p: Vector3, from: int) -> int:
	if route_p.is_empty():
		return 0
	var w := _next_warp_after(from)
	var hi := w - 1 if w > 0 else route_p.size() - 1
	var best := from
	var bd := 1e18
	for i in range(maxi(0, from - 8), mini(hi, from + 40) + 1):
		var d := route_p[i] - p
		d.y *= 0.5
		var dd := d.length() + (2.5 if i < from else 0.0)     # 되돌아오는 길: 앞쪽 번호 우선
		if dd < bd:
			bd = dd; best = i
	return best if bd < 15.0 else from


func _route_at(s: float) -> Array:      # [pos, i]
	if route_p.is_empty():
		return [Vector3.ZERO, 0]
	for i in range(1, route_p.size()):
		if route_s[i] >= s and not route_w[i]:
			var l := route_s[i] - route_s[i - 1]
			var t := clampf((s - route_s[i - 1]) / l, 0.0, 1.0) if l > 0.01 else 1.0
			return [route_p[i - 1].lerp(route_p[i], t), i]
		elif route_s[i] >= s and route_w[i]:
			return [route_p[i - 1], i - 1]
	return [route_p[route_p.size() - 1], route_p.size() - 1]


func _update_progress() -> void:
	var pl := player()
	if pl == null or route_p.is_empty():
		return
	var feet := pl.global_position
	player_i = _nearest_route(feet, player_i)
	var s := route_s[player_i]
	if player_i + 1 < route_p.size() and not route_w[player_i + 1]:
		var a := route_p[player_i]
		var b := route_p[player_i + 1]
		var t := clampf((feet - a).dot(b - a) / maxf(0.0001, (b - a).length_squared()), 0.0, 1.0)
		s += t * (route_s[player_i + 1] - route_s[player_i])
	player_s = s
	if player_i > last_progress_i:
		last_progress_i = player_i
		last_progress_t = clock


# ------------------------------------------------------------------ 단계
func _start_step() -> void:
	var steps: Array = chapters[chap].get("steps", [])
	if step_i >= steps.size():
		start_chapter(chap + 1)
		return
	step = steps[step_i]
	_sync_props()
	step_t = 0.0
	step_started_ = true
	step_type = U.str_(step, "t")
	print("[asa] 단계 %d.%d %s %s" % [chap, step_i, step_type, U.str_(step, "obj")])
	align_hold = 0.0
	if step_type in ["goto", "photo", "interact", "walk"]:      # walk = 시험판의 조용한 걷기(표시·화살표 없음)
		goto_at = U.p(step.get("at"))
		goto_r = U.num(step, "r", 400.0) / 100.0
		goto_on = true
		objective = U.ST(step, "obj")
		goto_i = -1
		var bd := 1e18
		for i in range(player_i, route_p.size()):
			var d := route_p[i].distance_squared_to(goto_at)
			if d < bd:
				bd = d; goto_i = i
			if d < 0.36:
				break
		last_progress_t = clock
		if step_type == "photo":
			film_cam = get_tree().get_first_node_in_group("film_camera")
			if film_cam and film_cam.has_method("begin_shot"):
				film_cam.begin_shot({"at_m": goto_at, "look_m": U.p(step.get("look")), "r_m": goto_r,
					"tol": U.num(step, "tol", 14.0), "note": U.ST(step, "note"), "obj": objective})
	elif step_type == "look":
		objective = U.ST(step, "obj")
	step_started.emit(step)


func _next_step() -> void:
	step_i += 1
	step_started_ = false


func _in_goto(feet: Vector3) -> bool:
	var d := feet - goto_at
	return Vector2(d.x, d.z).length() < goto_r and absf(d.y) < 4.5


func _update_step(dt: float) -> bool:
	var pl := player()
	if pl == null:
		return false
	var t := step_type
	step_t += dt
	var first := step_t <= dt + 0.0001
	var feet := pl.global_position
	match t:
		"card":
			if first:
				card_lines = PackedStringArray()
				var li := 0
				for ln in step.get("lines", []):
					card_lines.append(U.T("STORY_%s_lines_%d" % [U.str_(step, "k"), li], str(ln)) if step.has("k") else str(ln))
					li += 1
				card_left = U.num(step, "sec", 4.0)
				card_dim = 0.78
			return card_left <= 0.0 and card_a < 0.05
		"say":
			if first:
				say(U.ST(step, "who"), U.ST(step, "text"), U.num(step, "sec", 3.0))
			return sub_left <= 0.0
		"wait":
			return step_t >= U.num(step, "sec", 1.0)
		"weather":
			rain_from = rain
			rain_to = U.num(step, "rain", rain)
			rain_sec = maxf(0.1, U.num(step, "sec", 3.0))
			rain_t = 0.0
			if step.has("mute"):
				mute = U.bool_(step, "mute", false)
			var sn := U.str_(step, "sky")
			if skies.has(sn):
				sky_from = sky_cur.duplicate(); sky_to = skies[sn]; sky_t = 0.0; sky_sec = rain_sec
			return true
		"fig":
			var id := U.str_(step, "id")
			var f := fig(id)
			if step.has("show"):
				var b := U.bool_(step, "show", true)
				f.visible = b
				if not b: _set_mode(id, Mode.HIDDEN)
				elif _mode(id) == Mode.HIDDEN: _set_mode(id, Mode.STAND)
			if step.has("at"):
				fig_at[id] = U.p(step["at"])
				f.global_position = ground(fig_at[id], 1.5, 6.0)
				if id == LEAD_ID and route_p.size():
					shiori_s = route_s[_nearest_route(fig_at[id], 0)]
			if step.has("face"):
				fig_face[id] = U.p(step["face"])
				f.rotation.y = U.yaw_of(U.flat(fig_face[id] - f.global_position))
			if step.has("umbrella"):
				f.set_umbrella(U.bool_(step, "umbrella", false))
			if step.has("run"):
				shiori_run = U.bool_(step, "run", false)
			var m := U.str_(step, "mode")
			if m == "stand":
				if _mode(id) == Mode.LEAD and id == LEAD_ID and not step.has("at") and route_p.size():
					pending_stand = true          # 앞장서던 중이면 멈출 자리까지 가서 섬
				else:
					_set_mode(id, Mode.STAND); fig_at[id] = f.global_position
			elif m == "lead":
				_set_mode(id, Mode.LEAD)
				if route_p.size(): shiori_s = route_s[_nearest_route(f.global_position, 0)]
			elif m == "leave":
				_set_mode(id, Mode.LEAVE)
				leave_to = U.p(step.get("to"))
			if m == "lead" or m == "leave":
				lead_stop_i = -1; pending_stand = false
			if step.has("stop") and route_p.size():
				lead_stop_i = _nearest_route(U.p(step["stop"]), 0)
			return true
		"goto", "walk":
			var passed := route_p.size() > 0 and goto_i >= 0 and player_i >= goto_i
			if _in_goto(feet) or passed:
				goto_on = false; objective = ""
				return true
			return false
		"interact":
			var inside := _in_goto(feet)
			prompt = U.ST(step, "prompt") if inside else ""
			if inside and (Input.is_action_just_pressed("interact") or (auto and step_t > 1.0)):
				prompt = ""; objective = ""; goto_on = false
				return true
			return false
		"photo", "look":
			return _photo_look(t == "photo", feet, dt)
		"text":
			if first:
				phone_who = U.ST(step, "who"); phone_text = U.ST(step, "text"); phone_left = U.num(step, "sec", 6.0)
				print("[asa] 문자 %s: %s" % [phone_who, phone_text])
			return phone_left <= 0.0
		"note":
			var nt := U.ST(step, "text")
			if not note_done.has(nt): note_done.append(nt)
			return true
		"fx":
			var k := U.str_(step, "kind")
			var s := U.num(step, "sec", 2.0)
			if k == "shutter": flash_a = 0.55
			elif k == "train":
				train_t = s
				get_tree().call_group("rail10", "story_pass", s)     # 진짜 기차가 머리 위로(game10/rail)
			elif k == "fireworks":
				fire_t = s; next_burst = 0.0
			if Sound10.shared: Sound10.shared.play_fx(k)
			return true
		"fade":
			if first:
				fade_to = 1.0; fade_spd = 1.0 / maxf(0.1, U.num(step, "sec", 1.0))
			if fade_a >= 0.99:
				if not U.bool_(step, "hold", false): fade_to = 0.0
				return true
			return false
		"notebook":
			if first:
				notebook_open = true; notebook_back = U.bool_(step, "back", false)
			if step_t > 9.0 or (step_t > 1.5 and Input.is_action_just_pressed("notebook")):
				notebook_open = false; notebook_back = false
				return true
			return false
		"develop":
			if first:
				develop_sec = U.num(step, "sec", 12.0); develop_t = 0.0; fade_to = 0.0
			return develop_t >= develop_sec
		"hand":
			if pl.hands: pl.hands.visible_parts(U.bool_(step, "on", true))
			return step_t > U.num(step, "sec", 0.0)
		"film":
			film_amt = 1.0 if U.bool_(step, "on", true) else 0.0
			last_wet = -1.0
			apply_sky(sky_cur)
			return true
		"cut":
			return _cut(dt)
		"end":
			develop_t = -1.0
			start_chapter(chap + 1)
			return false
	var tr := Trial10.handle_step(self, step, step_t, dt)       # 시험판 단계(crowd·girl·…)
	if tr != 0:
		return tr == 2
	var r := Acts10.handle_step(step, step_t, dt)       # act·companion·hands·body·door
	if r == 0:
		push_warning("[asa] 모르는 단계 %s" % t)
		return true
	return r == 2


func _photo_look(is_photo: bool, feet: Vector3, dt: float) -> bool:
	var pl := player()
	var target := U.p(step.get("look" if is_photo else "at"))
	var inside := (not is_photo) or _in_goto(feet)
	var eye := pl.eye_pos()
	var want := (target - eye).normalized()
	if inside and auto:
		var wy := atan2(-want.x, -want.z)
		var wp := asin(clampf(want.y, -1.0, 1.0))
		pl.yaw = U.interp_angle(pl.yaw, wy, dt, 5.0)
		pl.pitch = U.interp(pl.pitch, wp, dt, 5.0)
	var fwd := pl.eye_dir()
	var ang := rad_to_deg(acos(clampf(fwd.dot(want), -1.0, 1.0)))
	var ang_yaw := absf(rad_to_deg(angle_difference(atan2(-fwd.x, -fwd.z), atan2(-want.x, -want.z))))
	var tol := U.num(step, "tol", 14.0 if is_photo else 22.0)
	var ok := ang_yaw < tol and ang < tol + 25.0       # 수평이 맞으면 됨(높낮이는 너그럽게)
	if not is_photo:
		align_hold = align_hold + dt if ok else 0.0
		if align_hold > 0.6:
			objective = ""
			return true
		return false
	viewfinder = inside
	aligned = inside and ok
	prompt = (U.T("HUD_SHOOT", "F  찍기") if ok else U.T("HUD_FIND_FRAME", "노트의 구도를 찾아 보기")) if inside else ""
	align_hold = align_hold + dt if aligned else 0.0
	if film_cam and is_instance_valid(film_cam) and film_cam.has_method("handles_shutter") and film_cam.handles_shutter():
		return false                    # 셔터는 UI 스레드 카메라가 맡음 → photo_taken() 이 끝냄
	var shoot := Input.is_action_just_pressed("shutter") or (auto and align_hold > 0.4)
	if inside and shoot:
		if not ok:
			hint = U.T("HUD_WRONG_FRAME", "노트의 구도와 다르다")
			return false
		photo_taken()
		return true
	return false


## 사진 한 장 찍힘(감독 자신 또는 UI 카메라가 부름). 노트 처리·저장·끝내기.
func photo_taken(img: Image = null) -> void:
	if step_type != "photo":
		return
	var n := U.ST(step, "note")
	Input10.rumble(get_tree(), 0.35, 0.1, 0.1)      # 셔터 손맛(설정 「패드 진동」 끄면 안 함)
	_save_photo(img)
	flash_a = 0.9
	if note_todo.has(n): note_todo.remove_at(note_todo.find(n))
	if not note_done.has(n): note_done.append(n)
	if note_todo.is_empty() and note_done.size() > 0: Steam10.unlock("ACH_NOTEBOOK")
	say("", U.T("HUD_NOTE", "노트") + "  " + n, 3.6)
	viewfinder = false; aligned = false
	prompt = ""; objective = ""; hint = ""; goto_on = false
	if film_cam and is_instance_valid(film_cam) and film_cam.has_method("end_shot"):
		film_cam.end_shot()
	film_cam = null
	print("[asa] 사진 %d %s" % [photos.size(), n])
	if step_started_ and step_type == "photo":
		_next_step()


func _save_photo(img: Image) -> void:
	var pl := player()
	if img == null and pl:
		img = await pl.take_photo(640, 360)
	if img == null:
		return
	photos.append(ImageTexture.create_from_image(img))
	DirAccess.make_dir_recursive_absolute("user://photos")
	img.save_png("user://photos/photo_%02d.png" % photos.size())


func _cut(dt: float) -> bool:
	var dark := U.num(step, "dark", 0.0)
	var pl := player()
	if step_t <= dt + 0.0001:
		fade_to = 1.0; fade_spd = 2.5; cut_done = false
	if not cut_done and fade_a >= 0.99:
		teleport(U.p(step.get("at")), U.p(step.get("look")) if U.has_p(step, "look") else _cut_look(U.p(step.get("at"))))
		if route_p.size():
			var fe := pl.global_position
			var best := player_i
			var bd := 1e18
			for i in route_p.size():
				var d := route_p[i].distance_squared_to(fe) + (36.0 if i < player_i else 0.0)
				if d < bd:
					bd = d; best = i
			player_i = best; last_progress_i = best; last_progress_t = clock
			_update_progress()
			if _mode(LEAD_ID) == Mode.LEAD:
				shiori_s = player_s + 3.0
		if figs.has(LEAD_ID) and _mode(LEAD_ID) == Mode.STAND and figs[LEAD_ID].visible:
			var s: Figure10 = figs[LEAD_ID]
			var basis := Basis(Vector3.UP, pl.yaw)
			var np := ground(pl.global_position + basis * Vector3(0.7, 0, -1.7), 1.5, 5.0)
			s.global_position = np
			fig_at[LEAD_ID] = np
			fig_face[LEAD_ID] = pl.global_position
		var cap := U.ST(step, "caption")
		if cap != "":
			card_lines = PackedStringArray([cap]); card_left = 2.2; card_dim = 0.0
		fade_to = dark; fade_spd = 1.3; cut_done = true
	return cut_done and fade_a <= dark + 0.03


# ------------------------------------------------------------------ 넘김(실내·굴: 암전 → 다음 자리)
func _update_warp(dt: float) -> void:
	var pl := player()
	if pl == null or route_p.is_empty():
		return
	if warp_phase == 0:
		if not (step_type in ["goto", "photo", "interact"]) or intro_left > 0.0 or not step_started_:
			return
		var j := _next_warp_after(player_i)
		if j < 1 or player_i < j - 5:
			return
		var d := pl.global_position - route_p[j - 1]
		if Vector2(d.x, d.z).length() > 3.0 or absf(d.y) > 5.0:
			return
		warp_to = j; warp_phase = 1; fade_to = 1.0; fade_spd = 2.2; warp_line_i = 0
		print("[asa] 넘김 %d → %d" % [j - 1, j])
		return
	if warp_phase == 1 and fade_a >= 0.99:
		var j := warp_to
		teleport(route_p[j], route_p[mini(j + 3, route_p.size() - 1)])
		player_i = j; player_s = route_s[j]; last_progress_i = j; last_progress_t = clock
		if _mode(LEAD_ID) == Mode.LEAD:
			shiori_s = maxf(shiori_s, route_s[j] + 2.6)
		if warp_mute.has(j): mute = true
		if warp_fx.get(j, "") == "train":
			train_t = 3.0
			get_tree().call_group("rail10", "story_pass", 3.0)
		warp_phase = 2; warp_t = 0.0; warp_line_i = 0; sub_left = 0.0
		return
	if warp_phase == 2:
		warp_t += dt
		var l: Array = warp_lines.get(warp_to, [])
		if sub_left <= 0.0:
			if warp_line_i < l.size():
				var w: Array = l[warp_line_i]
				warp_line_i += 1
				say(w[0], w[1], w[2])
			elif warp_t > 0.9:
				warp_phase = 0; fade_to = 0.0; fade_spd = 1.4; mute = false


# ------------------------------------------------------------------ 시오리: 길을 따라 3~6 m 앞, 멀어지면 멈춰 돌아봄
func _update_lead(dt: float) -> void:
	var pl := player()
	if pl == null:
		return
	for id in figs:
		var f: Figure10 = figs[id]
		var m := _mode(id)
		if m == Mode.HIDDEN:
			continue
		if m == Mode.STAND:
			f.place_at(ground(f.global_position, 1.2, 4.0), 0.0, dt)
			if fig_face.has(id): f.face_to(fig_face[id], dt, 3.0)
			continue
		if m == Mode.LEAVE:
			var d := U.flat(leave_to - f.global_position)
			var sl := minf(d.length(), 1.5 * dt)
			var np := ground(f.global_position + d.normalized() * sl, 1.2, 4.0)
			f.place_at(np, sl / maxf(dt, 0.001), dt)
			f.face_dir(d, dt)
			if d.length() < 0.6 or np.distance_to(pl.global_position) > 26.0:
				f.visible = false; _set_mode(id, Mode.HIDDEN)
			continue
		if route_p.is_empty():
			continue
		var limit := shiori_s
		var stop_i := goto_i if (goto_on and goto_i >= 0) else -1
		if lead_stop_i >= 0: stop_i = lead_stop_i
		if stop_i >= 0: limit = maxf(limit, route_s[stop_i])
		var si: int = _route_at(shiori_s)[1]
		var w := _next_warp_after(maxi(si - 1, 0))
		if w > 0 and w > player_i: limit = minf(limit, route_s[w - 1])     # 넘김 앞에서 기다림
		var desired := minf(player_s + 4.5, limit)
		var psp := Vector2(pl.velocity.x, pl.velocity.z).length()
		var speed := 0.0
		if shiori_s < desired - 0.2:
			var behind := player_s > shiori_s + 0.8
			speed = 7.0 if behind else (4.7 if (shiori_run or psp > 3.2) else 1.75)
			if player_s < shiori_s - 13.0: speed = 0.0          # 너무 뒤처지면 기다림
		var old := shiori_s
		shiori_s = minf(desired, shiori_s + speed * dt)
		var moved := (shiori_s - old) / maxf(dt, 0.001)
		var pt: Vector3 = _route_at(shiori_s)[0]
		var ahead: Vector3 = _route_at(shiori_s + 1.2)[0]
		var side := Vector3.UP.cross(U.flat(ahead - pt).normalized())
		pt += side * 0.35                                       # 길 가운데를 조금 비켜
		f.place_at(ground(pt, 1.5, 5.0), moved, dt)
		if pending_stand and (stop_i < 0 or shiori_s >= limit - 0.3):
			pending_stand = false; _set_mode(id, Mode.STAND); fig_at[id] = f.global_position; lead_stop_i = -1
			continue
		if moved > 0.2:
			f.face_dir(ahead - pt, dt); shiori_wait = 0.0
		else:
			shiori_wait += dt
			if shiori_wait > 0.8: f.face_to(pl.global_position, dt, 3.0)


# ------------------------------------------------------------------ 날씨·비·불꽃
func _update_weather(dt: float) -> void:
	if rain_t < 1.0:
		rain_t = minf(1.0, rain_t + dt / rain_sec)
		rain = lerpf(rain_from, rain_to, smoothstep(0.0, 1.0, rain_t))
	var sky_move := sky_t < 1.0
	if sky_move:
		sky_t = minf(1.0, sky_t + dt / sky_sec)
		sky_cur = sky_lerp(sky_from, sky_to, smoothstep(0.0, 1.0, sky_t))
	# 빨리 젖고 천천히 마름, 웅덩이는 더 느리게(WET_v10.md 3절)
	ground_wet = clampf(ground_wet + (dt / 20.0 if rain > 0.05 else -dt / 180.0), 0.0, 1.0)
	puddle = clampf(puddle + (dt / 60.0 * rain if rain > 0.05 else -dt / 400.0), 0.0, 0.85)
	RenderingServer.global_shader_parameter_set("rain_amount", 0.0 if mute else rain)
	RenderingServer.global_shader_parameter_set("rain_wet", ground_wet)
	RenderingServer.global_shader_parameter_set("rain_puddle", puddle)
	# 비가 오면 그만큼 하늘도 흐리게
	var wet := clampf(rain, 0.0, 1.0) * 0.6
	if sky_move or absf(wet - last_wet) > 0.002:
		last_wet = wet
		if skies.has("rain36") and wet > 0.0 and float(sky_cur.get("night", 0.0)) < 0.5:
			apply_sky(sky_lerp(sky_cur, skies["rain36"], wet))
		else:
			apply_sky(sky_cur)


func _update_rain(dt: float) -> void:
	var pl := player()
	if pl == null:
		return
	var eye := pl.eye_pos()
	var r := 0.0 if mute else rain
	var mm := rain_mm.multimesh
	var vis := mini(roundi(r * drops.size() * rain_density), drops.size())
	mm.visible_instance_count = vis
	if vis == 0:
		return
	var W := 30.0
	var H := 14.0
	var fall := 11.0 * dt
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(4.0))
	for i in vis:
		var d := drops[i]
		d.y -= fall
		d.x += fall * 0.08
		if d.y < 0.0: d.y += H
		drops[i] = d
		var p := Vector3(eye.x - W * 0.5 + fposmod(d.x - (eye.x - W * 0.5), W),
			eye.y - 5.0 + fposmod(d.y - (eye.y - 5.0), H),
			eye.z - W * 0.5 + fposmod(d.z - (eye.z - W * 0.5), W))
		mm.set_instance_transform(i, Transform3D(tilt, p))


func _update_fx(dt: float) -> void:
	var pl := player()
	if train_t > 0.0:
		train_t -= dt
		if pl: pl.shake = 2.2 * clampf(train_t, 0.0, 1.0)
		flash_a = maxf(flash_a, 0.06 + 0.06 * sin(clock * 40.0))
	elif pl:
		pl.shake = 0.0
	if fire_t > 0.0:
		fire_t -= dt
		next_burst -= dt
		if next_burst <= 0.0 and fire_t > 1.5:
			next_burst = randf_range(0.7, 1.6)
			var c := U.p([randf_range(18500, 23500), randf_range(-9000, -3000), randf_range(7500, 10500)])
			var col := randi() % 4
			var sp := randf_range(11.0, 17.0)
			for k in 60:
				var v := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized() * sp
				sparks.append([c, v, randf_range(1.6, 2.4), col])
			flash_a = maxf(flash_a, 0.05)
			if Sound10.shared: Sound10.shared.play_fx("firework", 0.6, c)
	var i := sparks.size() - 1
	while i >= 0:
		var s: Array = sparks[i]
		s[1] = s[1] * pow(0.35, dt)
		s[1].y -= 2.6 * dt
		s[0] = s[0] + s[1] * dt
		s[2] -= dt
		if s[2] <= 0.0:
			sparks[i] = sparks[sparks.size() - 1]
			sparks.pop_back()
		i -= 1
	if sparks.size() or fire_t > -1.0:
		var n := [0, 0, 0, 0]
		for s in sparks:
			var c: int = s[3]
			if n[c] < 160:
				var sc := 0.5 * clampf(s[2], 0.0, 1.0)
				fire_mm[c].multimesh.set_instance_transform(n[c], Transform3D(Basis.from_scale(Vector3.ONE * sc), s[0]))
				n[c] += 1
		for c in 4:
			fire_mm[c].multimesh.visible_instance_count = n[c]


# ------------------------------------------------------------------ 화면 글씨 상태
func _update_hud(dt: float) -> void:
	fade_a = move_toward(fade_a, fade_to, dt * fade_spd)
	flash_a = maxf(0.0, flash_a - dt * 2.2)
	if sub_left > 0.0: sub_left -= dt
	sub_a = move_toward(sub_a, 1.0 if sub_left > 0.0 else 0.0, dt * 5.0)
	if sub_a <= 0.0 and sub_left <= 0.0:
		sub_text = ""; sub_who = ""
	if card_left > 0.0: card_left -= dt
	card_a = move_toward(card_a, 1.0 if (card_left > 0.0 or intro_left > 0.0) else 0.0, dt * 1.6)
	if phone_left > 0.0: phone_left -= dt
	phone_a = move_toward(phone_a, 1.0 if phone_left > 0.0 else 0.0, dt * 3.0)
	if develop_t >= 0.0: develop_t += dt
	# 길 화살표: 시오리가 앞장서지 않을 때, 걸어야 하는 단계에서
	arrow = false
	var pl := player()
	var lead: bool = _mode(LEAD_ID) == Mode.LEAD and figs.has(LEAD_ID) and figs[LEAD_ID].visible
	if pl and goto_on and not lead and route_p.size() and warp_phase == 0:
		var w := _next_warp_after(player_i)
		var hi := w - 1 if w > 0 else route_p.size() - 1
		var tgt := mini(player_i + 5, hi)
		if goto_i >= 0: tgt = mini(tgt, goto_i)
		var near := U.dist2d(pl.global_position, goto_at) < 7.0
		var d := (goto_at if near else route_p[tgt]) - pl.global_position
		arrow_angle = angle_difference(pl.yaw, atan2(-d.x, -d.z))
		arrow_dist = U.dist2d(pl.global_position, goto_at)
		arrow = arrow_dist > 2.5 and step_type != "walk"


# ------------------------------------------------------------------ 측정(같은 자리 fps·메모리): --tour="x,y,z,yaw,pitch;..."(언리얼 cm·도)
func _update_tour(dt: float) -> void:
	if tour.is_empty():
		return
	var pl := player()
	if pl == null:
		return
	tour_t += dt
	if tour_t < 0.0:
		return
	var i := floori(tour_t / 6.0)
	if i >= tour.size():
		get_tree().quit()
		return
	pl.lock_move = true
	pl.frozen = true
	pl.place(tour[i][0], U.yaw_ue(float(tour[i][1])))
	pl.pitch = deg_to_rad(float(tour[i][2]))
	var l := tour_t - i * 6.0
	if l >= 1.5 and l < 4.0:
		tour_acc += dt; tour_n += 1; tour_worst = maxf(tour_worst, dt)
	if l >= 4.0 and tour_shot <= i:
		tour_shot = i + 1
		var mem := OS.get_static_memory_usage() / 1048576.0
		var vmem := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
		var line := "[asa] 측정 %d fps=%.1f 최저=%.1f draws=%d prims=%d 메모리=%.0fMB 영상=%.0fMB" % [
			i, tour_n / maxf(tour_acc, 0.001), 1.0 / maxf(tour_worst, 0.001),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), mem, vmem]
		print(line)
		var hn := get_tree().get_first_node_in_group("hud_fallback") as Control
		print("[asa] 화면 글씨 size=%s sub=%.2f fade=%.2f card=%.2f phone=%.2f" % [hn.size if hn else Vector2.ZERO, sub_a, fade_a, card_a, phone_a])
		tour_acc = 0.0; tour_n = 0; tour_worst = 0.0
		if tour_out != "":
			var img := get_viewport().get_texture().get_image()
			DirAccess.make_dir_recursive_absolute(tour_out)
			img.save_png(tour_out.path_join("tour_%02d.png" % i))
			var f := FileAccess.open(tour_out.path_join("tour.txt"), FileAccess.READ_WRITE if FileAccess.file_exists(tour_out.path_join("tour.txt")) else FileAccess.WRITE)
			f.seek_end()
			f.store_line(line)


# ------------------------------------------------------------------ 매 프레임
func _process(dt: float) -> void:
	clock += dt
	_update_tour(dt)
	if Input.is_action_just_pressed("menu"):
		var menus := get_tree().get_first_node_in_group("ui_menus")
		if menus and menus.has_method("show_pause"):
			menus.show_pause()
		else:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
	var pl := player()
	if pl == null or chap < 0:
		_update_hud(dt)
		return
	if intro_left > 0.0:
		intro_left -= dt
		last_progress_t = clock
		if intro_left <= 0.0:
			fade_to = 0.0; fade_spd = 0.8
	if card_left > 0.0 or warp_phase > 0 or fade_a > 0.5 or sub_left > 0.0:
		last_progress_t = maxf(last_progress_t, clock - 5.0)      # 보는 중엔 '막힘' 안내 안 띄움
	_update_progress()
	if not ended and warp_phase == 0 and intro_left <= 0.0:
		if not step_started_: _start_step()
		if step_started_ and _update_step(dt): _next_step()
	_update_warp(dt)
	_update_lead(dt)
	Trial10.update(self, dt)
	_update_weather(dt)
	_update_rain(dt)
	_update_fx(dt)
	# 화질
	for q in 3:
		if Input.is_action_just_pressed("quality_%d" % q):
			apply_quality(q, true); quality_msg_t = 2.5
	if quality_msg_t > 0.0:
		quality_msg_t -= dt
		hint = U.T("HUD_QUALITY", "화질: %s   (F5 가벼움 · F6 보통 · F7 높음)") % [U.T("HUD_Q_LOW", "가벼움"), U.T("HUD_Q_MID", "보통"), U.T("HUD_Q_HIGH", "높음")][quality]
		if quality_msg_t <= 0.0: hint = ""
	# Tab 노트, Enter 대사 넘김, R 길 찾기
	if Input.is_action_just_pressed("notebook") and step_type != "notebook" and (note_done.size() or note_todo.size()):
		notebook_open = not notebook_open
	if Input.is_action_just_pressed("skip_line") and sub_left > 0.3:
		sub_left = 0.3
	var stuck := goto_on and route_p.size() and warp_phase == 0 and clock - last_progress_t > 12.0
	var stuck_msg := U.T("HUD_STUCK", "R  막혔으면 길 앞으로 건너뛰기")
	if stuck and not auto: hint = stuck_msg
	elif hint == stuck_msg: hint = ""
	if goto_on and route_p.size() and warp_phase == 0 and (Input.is_action_just_pressed("unstuck") or (auto and clock - last_progress_t > 6.0)):
		var w := _next_warp_after(player_i)
		var hi := w - 1 if w > 0 else route_p.size() - 1
		var to := mini(player_i + 4, hi)
		push_warning("[asa] 막힘 %d (%s) → %d" % [player_i, pl.global_position, to])
		teleport(route_p[to], route_p[mini(to + 2, route_p.size() - 1)])
		player_i = to; last_progress_i = to; last_progress_t = clock; hint = ""
	pl.frozen = warp_phase > 0 or intro_left > 0.0 or card_left > 0.0 or fade_a > 0.85 or develop_t >= 0.0 or ended
	# 시험용 자동 걷기
	pl.auto = auto
	if auto:
		pl.running = true
		pl.auto_target = null
		if goto_on and step_type != "look":
			var tgt := goto_at
			if route_p.size():
				var w := _next_warp_after(player_i)
				var hi := w - 1 if w > 0 else route_p.size() - 1
				var ii := mini(player_i + 3, hi)
				if goto_i >= 0 and goto_i >= player_i: ii = mini(ii, goto_i)
				if U.dist2d(pl.global_position, goto_at) > 5.0 or (goto_i >= 0 and player_i < goto_i): tgt = route_p[ii]
			var there := step_type in ["photo", "interact"] and U.dist2d(pl.global_position, goto_at) < goto_r * 0.6
			if not there: pl.auto_target = tgt
	_update_hud(dt)
