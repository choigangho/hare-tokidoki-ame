class_name FilmCamera
extends Node3D
## 플레이어 손의 사진부 필름 카메라(수동 SLR) — 모델·손동작·파인더·구도 판정. 플레이어 Camera3D 의 자식으로 둠(그룹 「film_camera」).
## 언리얼 초안 AsaCameraRig(동작) + FAsaFilmCamera(판정·필름) + SAsaViewfinder(파인더 층)를 한 노드로 옮김. UI_v10.md 4-1.
##
## 실제 SLR 순서: 들기(0.42초, 아래→눈으로 호) → 접안부가 눈에 닿으며 파인더 화면 → 초점(분할 원 어긋났다 맞음 0.35초)
##   → 셔터(검지 1.2 mm, 미러 암전 70 ms, 몸 살짝 튐) → 감기(엄지 레버 135°, 카운터 한 칸) → 내리기(0.32초).
##   필름 끝(36): 레버가 50° 에서 걸림. 필름 없음·구도 틀림: 단추가 안 눌림(잠긴 소리). 글자 안내 없음.
##   필름 넣기(6장, 6.5초): 되감기 손잡이 → 뒷뚜껑 → 필름 통 → 혀 → 닫기 → 빈 셔터 두 번(S→0→1).
##
## 감독과 연결(뼈대 스레드와 맞춘 이름):
##   감독 → begin_shot(spec) / end_shot() / get_camera() / load_film() / play_load_film() / set_coat(bool)
##   여기 → Director10.shared.photo_taken() (셔터 인정), 매 프레임 Player10.shared.set_camera_raise(a)·그룹 「hands」.set_camera_raise(a)
##   소리는 sound 신호(이름: raise, lower, focus, shutter_film, mirror_return, shutter_dry, film_advance, lever_return,
##   lever_stuck, rewind_pull, door_open, cartridge_in, film_leader, door_close) — 감독이 Sound10 에 이음.
##   view_kick(도: x 숙임, y 돌기, z 기울기) 는 플레이어가 카메라 회전에 더함.

signal sound(name: StringName)
signal loaded

enum St { HIDDEN, HOLD, RAISING, EYE, LOWERING, LOADING }
enum Act { NONE, FIRE, DRY, WIND, WIND_STUCK }

const PARTS := "res://assets/camera_v10/SM_Cam_%s.glb"
const HANDS := "res://assets/camera_v10/SM_%s.glb"
# make_hands.py 가 쓴 부품 원점(카메라 공간 m, hands.json 과 같게)
const INDEX_PIVOT := Vector3(0.092, 0.045, -0.012)
const THUMB_PIVOT := Vector3(0.094, -0.016, 0.040)
const THUMB_REST := Vector3(0.040, 0.054, 0.027)       # 쉴 때 엄지 끝(뒤판 오른쪽 위)
const THUMB_ON_LEVER := Vector3(0.0, 0.004, 0.009)     # 감을 때 엄지 끝 = 레버 끝 + 이만큼(뒤·위)
const INDEX_TIP := Vector3(0.052, 0.0759, 0.002)       # 검지 끝(단추 위)
const LENS_AXIS := Vector3(0.0, 0.034, 0.0)
# make_camera.py 치수(바꾸면 같이) — 모델 좌표 m: x 오른쪽(앞에서 봄), y 뒤, z 위
const ZT := 0.062
const Y0 := -0.017
const HUB := Vector2(-0.047, 0.002)
const EYEPIECE := Vector3(0.0, 0.0245, 0.075)
const SKIN := Color(0.78, 0.6, 0.5)
const SHIRT := Color(0.92, 0.92, 0.9)
const COAT := Color(0.07, 0.07, 0.08)

# ── 필름·판정 상태(저장됨) ──
var has_camera := false        # 1장 방공호 상자(c1_09)에서 얻음 — 비어 있음
var film_loaded := false       # 6장에서 새 필름
var left := 0                  # 남은 컷
var taken: Array[int] = []     # 찍은 칸(노트 n) — 현상 안 함, 끝 장 「반도 안 찼다」 판정에만

# ── 화면이 읽는 값 ──
var raise_a := 0.0             # 0 내림 ~ 1 눈에 댐
var finder_a := 0.0            # 파인더 화면 섞기
var black_a := 0.0             # 미러 암전
var split_px := 0.0            # 분할 원 어긋남(1080p px)
var view_kick := Vector3.ZERO  # 도
var score := 0.0               # 구도 맞음 정도 0~1(겹침 스케치 진하기)
var aligned := false

var spec: Dictionary = {}      # 지금 찍을 구도(감독이 begin_shot 으로 넣음)

var _state: St = St.HIDDEN
var _t := 0.0
var _raise_from := 0.0
var _act: Act = Act.NONE
var _act_t := -1.0
var _last := false
var _lever := 0.0
var _button := 0.0             # m(아래로 음수)
var _counter := 0.0
var _counter_to := 0
var _rewind := 0.0
var _door := 0.0
var _focus_deg := 0.0
var _focus_m := 5.0
var _focused_m := 5.0
var _focus_t := -1.0
var _split_from := 0.0
var _load_t := -1.0

var _model: Node3D
var _inner: Node3D
var _p: Dictionary = {}        # 부품 이름 → Node3D
var _hand_r: Node3D
var _index_r: Node3D
var _thumb_r: Node3D
var _hand_l: Node3D
var _sleeve_mat: StandardMaterial3D
var _hands_mesh := false
var _layer: CanvasLayer
var _finder: ColorRect
var _sketch: TextureRect
var _dim: ColorRect


func _ready() -> void:
	add_to_group("film_camera")
	_ensure()
	if _state == St.HIDDEN:
		show_camera(false)


## 감독이 _ready 전에 불러도 되게: 모델·파인더를 처음 쓸 때 만듦.
func _ensure() -> void:
	if _model == null:
		_build()
		_build_finder()


# ───────────────────────── 만들기 ─────────────────────────

## 모델 좌표(m) → glTF 좌표(Inner 안): (x, z, -y). Inner 는 Y 축 180° 돌아 렌즈가 카메라 앞(-Z).
static func G(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, z, -y)


## 모델 좌표 → 카메라 공간(손 자리표시용): (-x, z, y)
static func C(x: float, y: float, z: float) -> Vector3:
	return Vector3(-x, z, y)


func _part(name: String, at: Vector3) -> Node3D:
	var n: Node3D
	var path := PARTS % name
	var ps := load(path) as PackedScene if ResourceLoader.exists(path) else null
	if ps != null:
		n = ps.instantiate()
	else:
		n = Node3D.new()
		push_warning("[cam] %s 없음 — assets/camera_v10 가져오기 먼저" % path)
	n.position = at
	_inner.add_child(n)
	_p[name] = n
	return n


func _box(parent: Node3D, pos_cm: Vector3, size_cm: Vector3, col: Color, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size_cm / 100.0
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.8
	m.material_override = mat
	m.position = pos_cm / 100.0
	m.rotation_degrees = rot_deg
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


func _build() -> void:
	_model = Node3D.new()
	_model.name = "CamModel"
	add_child(_model)
	_inner = Node3D.new()
	_inner.rotation_degrees = Vector3(0, 180, 0)
	_model.add_child(_inner)
	_part("Body", Vector3.ZERO)
	_part("Lever", G(HUB.x, HUB.y, ZT + 0.0048))
	_part("Button", G(HUB.x, HUB.y, ZT + 0.0064))
	_part("Counter", G(-0.062, 0.011, ZT))
	_part("Rewind", G(0.047, 0.001, ZT + 0.002))
	_part("Focus", G(0.0, Y0 - 0.004, 0.034))
	_part("Door", G(0.066, -Y0, 0.0))
	_part("Cartridge", G(0.048, 0.0215, 0.012)).visible = false
	_build_hands()
	_set_layer(_model)


## 손·팔·소매: tools/ui/camera/make_hands.py 가 만든 glb(카메라 공간, 원점 = 몸통 바닥 가운데). 없으면 예전 자리표시 상자.
func _build_hands() -> void:
	_sleeve_mat = StandardMaterial3D.new()
	_sleeve_mat.albedo_color = SHIRT
	_sleeve_mat.roughness = 0.9
	if not ResourceLoader.exists(HANDS % "Hand_R"):
		_build_hand_boxes()
		return
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.albedo_color = Color(1, 1, 1)
	skin.roughness = 0.55
	skin.rim_enabled = true          # 살갗 가장자리 빛(값싼 피부 느낌)
	skin.rim = 0.25
	skin.rim_tint = 0.6
	_hand_r = Node3D.new()
	_model.add_child(_hand_r)
	_hand_part("Hand_R", _hand_r, skin)
	_hand_part("Sleeve_R", _hand_r, _sleeve_mat)
	_index_r = Node3D.new()
	_index_r.position = INDEX_PIVOT
	_model.add_child(_index_r)
	_hand_part("Hand_R_Index", _index_r, skin)
	_thumb_r = Node3D.new()
	_thumb_r.position = THUMB_PIVOT
	_model.add_child(_thumb_r)
	_hand_part("Hand_R_Thumb", _thumb_r, skin)
	_hand_l = Node3D.new()                     # 초점 돌릴 때 렌즈 축 둘레로 조금 돎
	_hand_l.position = LENS_AXIS
	_model.add_child(_hand_l)
	var l := Node3D.new()
	l.position = -LENS_AXIS
	_hand_l.add_child(l)
	_hand_part("Hand_L", l, skin)
	_hand_part("Sleeve_L", l, _sleeve_mat)
	_hands_mesh = true


func _hand_part(n: String, parent: Node3D, mat: Material) -> void:
	var inst := (load(HANDS % n) as PackedScene).instantiate()
	parent.add_child(inst)
	for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if inst is MeshInstance3D:
		(inst as MeshInstance3D).material_override = mat
		(inst as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_hand_boxes() -> void:
	# 손(자리표시 상자). 카메라 공간 cm: x 오른쪽, y 위, z 뒤
	_hand_r = Node3D.new()
	_hand_r.position = C(-0.064, 0.004, 0.030)
	_model.add_child(_hand_r)
	_box(_hand_r, Vector3(2.2, -0.5, 1.5), Vector3(3.0, 8.0, 8.5), SKIN)            # 손바닥(몸통 오른쪽 끝을 감쌈)
	_box(_hand_r, Vector3(0.4, -1.0, -2.5), Vector3(4.0, 6.0, 2.0), SKIN)           # 가운데·약지·새끼
	var sr := _box(_hand_r, Vector3(6, -8, 6), Vector3(7.5, 24, 7.5), SHIRT, Vector3(-55, 35, 0))
	sr.material_override = _sleeve_mat
	_index_r = Node3D.new()
	_model.add_child(_index_r)
	_box(_index_r, Vector3(2.8, 0.2, -0.4), Vector3(6.0, 1.6, 1.7), SKIN, Vector3(0, 12, -8))
	_thumb_r = Node3D.new()
	_model.add_child(_thumb_r)
	_box(_thumb_r, Vector3(1.0, -0.4, 1.6), Vector3(1.8, 1.7, 3.8), SKIN, Vector3(-20, -25, 0))
	_hand_l = Node3D.new()
	_hand_l.position = C(0.0, Y0 - 0.025, 0.004)
	_model.add_child(_hand_l)
	_box(_hand_l, Vector3(-0.5, -0.8, 0.0), Vector3(8.0, 2.6, 7.5), SKIN)
	_box(_hand_l, Vector3(3.5, 2.2, -0.5), Vector3(1.8, 4.5, 5.0), SKIN)
	_box(_hand_l, Vector3(-3.6, 2.4, -0.5), Vector3(1.8, 5.0, 5.0), SKIN)
	var sl := _box(_hand_l, Vector3(-3, -6, 9), Vector3(7.5, 24, 7.5), SHIRT, Vector3(-70, -15, 0))
	sl.material_override = _sleeve_mat


## 1인칭 손 물건은 다른 레이어(20)에 둬서 그림자·반사에서 빼고 싶을 때 플레이어 카메라 cull_mask 로 거름.
func _set_layer(n: Node) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = 1 << 19
	for c in n.get_children():
		_set_layer(c)


func _build_finder() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 4
	add_child(_layer)
	_finder = ColorRect.new()
	_finder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_finder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://game10/ui/shaders/finder.gdshader")
	_finder.material = m
	_layer.add_child(_finder)
	_sketch = TextureRect.new()      # 노트 연필 구도(파인더 창 3:2, 화면 높이 86 %)
	_sketch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sketch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sketch.stretch_mode = TextureRect.STRETCH_SCALE
	_layer.add_child(_sketch)
	_dim = ColorRect.new()            # 눈 대는 순간 어두워짐 + 미러 암전
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.color = Color(0, 0, 0, 0)
	_layer.add_child(_dim)


# ───────────────────────── 감독이 부름 ─────────────────────────

func get_camera() -> void:
	has_camera = true


func load_film(frames := 36) -> void:
	film_loaded = true
	left = frames
	taken.clear()


func show_camera(on: bool) -> void:
	_ensure()
	_state = St.HOLD if on else St.HIDDEN
	_t = 0.0
	raise_a = 0.0; finder_a = 0.0; black_a = 0.0
	_model.visible = on
	_p["Cartridge"].visible = false


func set_coat(coat: bool) -> void:
	_ensure()
	_sleeve_mat.albedo_color = COAT if coat else SHIRT


## 찍을 구도. spec = story.json photo 단계 + at_m·look_m(Godot m). 쓰는 키: n, at_m, look_m, r(cm)|r_m, eye_y_m|eye_z(cm),
## yaw_tol, pitch_tol, z_tol(cm), tol(옛 키), overlay(textures/shots/ 안 PNG — 노트 연필 구도 스케치).
func begin_shot(s: Dictionary) -> void:
	_ensure()
	spec = s
	# 사진 단계가 왔는데 카메라·필름이 없으면(감독에 카메라 얻기·필름 넣기 장면이 아직 없을 때) 막히지 않게 채움
	if not has_camera:
		get_camera()
	if not film_loaded:
		load_film()
	var ov: String = s.get("overlay", "")
	_sketch.texture = UiKit.tex("shots/" + ov) if ov != "" else null
	if _state == St.HIDDEN and has_camera:
		show_camera(true)


func end_shot() -> void:
	spec = {}
	_sketch.texture = null
	if _state in [St.EYE, St.RAISING]:
		raise(false)


func raise(up: bool) -> void:
	if _state == St.HIDDEN or _state == St.LOADING:
		return
	if up and (_state == St.HOLD or _state == St.LOWERING):
		_raise_from = raise_a; _state = St.RAISING; _t = 0.0; sound.emit(&"raise")
	elif not up and (_state == St.EYE or _state == St.RAISING):
		_raise_from = raise_a; _state = St.LOWERING; _t = 0.0; sound.emit(&"lower")


## 감독(Director10)이 물음: true 면 셔터는 이 카메라가 맡음(찍히면 photo_taken(img) 를 부름).
func handles_shutter() -> bool:
	return has_camera


func is_at_eye() -> bool:
	return _state == St.EYE


func is_busy() -> bool:
	return _state in [St.RAISING, St.LOWERING, St.LOADING] or _act_t >= 0.0


## 셔터 누름. 찍혔으면 true.
func shutter() -> bool:
	if _state != St.EYE or _act_t >= 0.0:
		return false
	var n := int(spec.get("n", -1))
	if not film_loaded or left <= 0 or spec.is_empty() or not aligned or taken.has(n):
		_start_act(Act.DRY)
		return false
	left -= 1
	taken.append(n)
	_last = left <= 0
	_start_act(Act.FIRE)
	# 감독에 넘기는 한 장: 미러가 올라가기 전 화면(파인더 층 포함 — 앨범·디버그용, 게임 안에서 보여 주지 않음)
	var img := get_viewport().get_texture().get_image()
	var d := UiKit.director()
	if d and d.has_method("photo_taken"):
		d.photo_taken(img)
	return true


func play_load_film() -> void:
	_ensure()
	if _state == St.HIDDEN:
		show_camera(true)
	_state = St.LOADING
	_load_t = 0.0; _t = 0.0
	raise_a = 0.0; finder_a = 0.0
	_counter = 0.0; _counter_to = -1


func write_save(d: Dictionary) -> void:
	d["has_camera"] = has_camera; d["film_loaded"] = film_loaded; d["frames_left"] = left; d["taken"] = taken.duplicate()


func read_save(d: Dictionary) -> void:
	has_camera = d.get("has_camera", false); film_loaded = d.get("film_loaded", false); left = int(d.get("frames_left", 0))
	taken.clear()
	for v in d.get("taken", []):
		taken.append(int(v))
	_counter_to = 37 - left if film_loaded else 0
	_counter = _counter_to + 1


# ───────────────────────── 입력 ─────────────────────────

func _unhandled_input(e: InputEvent) -> void:
	if _state == St.HIDDEN or get_tree().paused:
		return
	var hold: bool = _setting("finder_hold", false)
	if InputMap.has_action("camera_raise"):
		if e.is_action_pressed("camera_raise"):
			if hold: raise(true)
			else: raise(not (_state == St.EYE or _state == St.RAISING))
		elif e.is_action_released("camera_raise") and hold:
			raise(false)
	if InputMap.has_action("shutter") and e.is_action_pressed("shutter"):
		shutter()


# ───────────────────────── 구도 판정 ─────────────────────────

func _evaluate() -> void:
	aligned = false
	score = 0.0
	if spec.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var at: Vector3 = spec.get("at_m", eye)
	var r: float = spec.get("r_m", float(spec.get("r", 450.0)) / 100.0)
	var dv := eye - at
	if Vector2(dv.x, dv.z).length() > r or absf(dv.y) > 4.5:
		return
	var fwd := -cam.global_basis.z
	var view_yaw := rad_to_deg(atan2(-fwd.x, -fwd.z))
	var view_pitch := rad_to_deg(asin(clampf(fwd.y, -1, 1)))
	var want_yaw := view_yaw
	var want_pitch := view_pitch
	if spec.has("look_m"):
		var to: Vector3 = (spec.look_m as Vector3) - eye
		want_yaw = rad_to_deg(atan2(-to.x, -to.z))
		want_pitch = rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))
	var has_ang := spec.has("yaw_g") and spec.has("pitch_g")    # Godot 각(도)이 따로 있으면 그걸 씀
	if has_ang:
		want_yaw = spec.yaw_g; want_pitch = spec.pitch_g
	var yaw_tol: float = spec.get("yaw_tol", spec.get("tol", 12.0))
	var pitch_tol: float = spec.get("pitch_tol", 10.0 if has_ang else yaw_tol + 25.0)
	var dyaw := wrapf(view_yaw - want_yaw, -180.0, 180.0)
	var dpitch := view_pitch - want_pitch
	var eye_y: float = spec.get("eye_y_m", float(spec.get("eye_z", 0.0)) / 100.0)
	var z_tol: float = float(spec.get("z_tol", 6.0)) / 100.0
	var dz := eye.y - eye_y if eye_y != 0.0 else 0.0
	var part := func(dv2: float, tol: float) -> float: return clampf(1.0 - absf(dv2) / (tol * 2.5), 0.0, 1.0)
	score = part.call(dyaw, yaw_tol) * part.call(dpitch, pitch_tol) * (part.call(dz, z_tol) if eye_y != 0.0 else 1.0)
	aligned = absf(dyaw) < yaw_tol and absf(dpitch) < pitch_tol and (eye_y == 0.0 or absf(dz) < z_tol)


# ───────────────────────── 매 프레임 ─────────────────────────

static func _smooth(a: float) -> float:
	a = clampf(a, 0.0, 1.0)
	return a * a * (3.0 - 2.0 * a)


static func _ease_out(a: float) -> float:
	a = clampf(a, 0.0, 1.0)
	return 1.0 - (1.0 - a) * (1.0 - a)


static func _win(t: float, a: float, b: float) -> float:
	return clampf((t - a) / maxf(1e-4, b - a), 0.0, 1.0)


func _pose_hold() -> Transform3D:
	# 가슴 앞에 내려 듦: 앞으로 30° 숙여 윗판·뒷면이 보이게
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(-30), deg_to_rad(6), deg_to_rad(-3))), Vector3(0.05, -0.19, -0.30))   # 언리얼 초안보다 조금 위(화면 아래쪽에 윗판이 보이게)


func _pose_eye() -> Transform3D:
	# 접안부가 눈 1.2 cm 앞
	return Transform3D(Basis(), Vector3(0, 0, -0.012) - C(EYEPIECE.x, EYEPIECE.y, EYEPIECE.z))


func _pose_inspect() -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(-62), 0, 0)), Vector3(0.01, -0.15, -0.22))


func _start_act(a: Act) -> void:
	_act = a
	_act_t = 0.0


func _cue(p: float, now: float, at: float, n: StringName) -> void:
	if p < at and now >= at:
		sound.emit(n)


func _tick_action(dt: float) -> void:
	if _act_t < 0.0:
		return
	var p := _act_t
	_act_t += dt
	var less: bool = _setting("less_motion", false)
	match _act:
		Act.DRY:
			_button = -0.0004 * sin(PI * _win(_act_t, 0.0, 0.16))      # 0.4 mm 만 들어가고 걸림
			_cue(p, _act_t, 0.03, &"shutter_dry")
			if _act_t > 0.2:
				_act_t = -1.0; _act = Act.NONE; _button = 0.0
		Act.FIRE:
			# 0~0.05 누름 / 0.05 미러 올라감(검정) / 0.12 미러 내려옴 / 0.15 손가락 뗌 / 0.35 감기
			_button = -0.0012 * (_smooth(_win(_act_t, 0.0, 0.05)) if _act_t < 0.15 else 1.0 - _smooth(_win(_act_t, 0.15, 0.22)))
			_cue(p, _act_t, 0.05, &"shutter_film")
			_cue(p, _act_t, 0.12, &"mirror_return")
			black_a = 1.0 if (_act_t >= 0.05 and _act_t < 0.12 and _state == St.EYE) else maxf(0.0, black_a - dt * 14.0)
			var k := _win(_act_t, 0.05, 0.35)
			view_kick = Vector3(0.35 * sin(PI * minf(1.0, k * 3.0)) * (1.0 - k), 0, 0) * (0.0 if less else 1.0)
			if _act_t >= 0.35:
				_act = Act.WIND_STUCK if _last else Act.WIND
				_act_t = 0.0
				sound.emit(&"lever_stuck" if _last else &"film_advance")
				if not _last and _state != St.LOADING:
					_counter_to = 37 - left        # 카운터 창 = 다음에 찍을 칸
		_:
			# 감기: 0~0.30 레버 0→135°, 0.30~0.46 스프링으로 돌아옴. 막힘: 50° 에서 멈칫
			var mx := 50.0 if _act == Act.WIND_STUCK else 135.0
			_lever = mx * _smooth(_win(_act_t, 0.0, 0.30)) if _act_t < 0.30 else mx * (1.0 - _ease_out(_win(_act_t, 0.30, 0.46)))
			_cue(p, _act_t, 0.30, &"lever_return")
			view_kick = Vector3(0, 0, 0.25 * sin(TAU * _win(_act_t, 0.0, 0.46))) * (0.0 if less else 1.0)
			if _act_t > 0.5:
				_act_t = -1.0; _act = Act.NONE; _lever = 0.0; view_kick = Vector3.ZERO


func _tick_load(dt: float) -> void:
	var p := _load_t
	_load_t += dt
	var tw := _smooth(_win(_load_t, 0.0, 0.6)) if _load_t < 5.9 else 1.0 - _smooth(_win(_load_t, 5.9, 6.4))
	_model.transform = _pose_hold().interpolate_with(_pose_inspect(), tw)
	_rewind = 0.01 * _smooth(_win(_load_t, 0.8, 1.0)) * (1.0 - _smooth(_win(_load_t, 3.0, 3.15)))
	var op := _ease_out(_win(_load_t, 1.05, 1.45))
	var cl := _smooth(_win(_load_t, 3.3, 3.6))
	_door = 100.0 * op * (1.0 - cl) + 4.0 * sin(PI * _win(_load_t, 1.45, 1.6)) * (1.0 - cl)
	var cart: Node3D = _p["Cartridge"]
	cart.visible = _load_t >= 1.7 and _load_t < 3.6
	cart.position = G(0.10, 0.08, -0.03).lerp(G(0.048, 0.0215, 0.012), _smooth(_win(_load_t, 1.7, 2.2)))
	_cue(p, _load_t, 0.8, &"rewind_pull"); _cue(p, _load_t, 1.05, &"door_open"); _cue(p, _load_t, 1.7, &"cartridge_in")
	_cue(p, _load_t, 2.4, &"film_leader"); _cue(p, _load_t, 3.6, &"door_close")
	if p < 3.9 and _load_t >= 3.9:
		_counter_to = 0; _start_act(Act.FIRE)       # S → ·  (빈 셔터)
	if p < 4.9 and _load_t >= 4.9:
		_counter_to = 1; _start_act(Act.FIRE)       # · → 1
	if _load_t > 6.5:
		_state = St.HOLD; _load_t = -1.0; _t = 0.0
		load_film()
		loaded.emit()


func _process(dt: float) -> void:
	if _state == St.HIDDEN:
		_push_raise(0.0)
		_finder.visible = false
		return
	_t += dt
	_tick_action(dt)
	if _state == St.LOADING:
		_tick_load(dt)
	else:
		if _state == St.RAISING:
			raise_a = minf(1.0, _raise_from + _t / 0.42)
			if raise_a >= 1.0:
				_state = St.EYE; _t = 0.0
				_split_from = (1.0 if randf() < 0.5 else -1.0) * randf_range(6.0, 14.0)
				_focus_t = 0.0; _focused_m = _focus_m
		elif _state == St.LOWERING:
			raise_a = maxf(0.0, _raise_from - _t / 0.32)
			if raise_a <= 0.0:
				_state = St.HOLD; _t = 0.0
		var e := _smooth(raise_a)
		var x := _pose_hold().interpolate_with(_pose_eye(), e)
		x.origin += Vector3(0, 0.03, 0.04) * sin(PI * e)            # 호를 그리며
		if _state == St.HOLD and not _setting("less_motion", false):
			x.origin.y += 0.0025 * sin(_t * TAU / 4.2)               # 숨
		_model.transform = x
		finder_a = _smooth(_win(raise_a, 0.82, 1.0))
		_model.visible = finder_a < 0.98                              # 근평면에 잘리기 전에 숨김
		_tick_focus(dt)
	if _act != Act.FIRE:
		black_a = maxf(0.0, black_a - dt * 14.0)
	if _act_t < 0.0:
		view_kick = view_kick.lerp(Vector3.ZERO, 1.0 - exp(-12.0 * dt))
	_counter = move_toward(_counter, float(_counter_to + 1), dt * 6.0)
	_apply_parts()
	_evaluate()
	_push_raise(raise_a)
	_update_finder()


func _tick_focus(dt: float) -> void:
	if _state != St.EYE:
		split_px = 0.0
		return
	_focus_m = _ray_distance()
	if _focus_t < 0.0 and absf(_focus_m - _focused_m) / maxf(0.5, _focused_m) > 0.35:
		_split_from = clampf((_focus_m - _focused_m) / maxf(0.5, _focused_m) * 8.0, -14.0, 14.0)
		_focus_t = -0.12; _focused_m = _focus_m
	if _focus_t < 0.0 and _focus_t > -0.13:
		_focus_t += dt; split_px = _split_from
		if _focus_t >= 0.0: _focus_t = 0.0
	elif _focus_t >= 0.0:
		var p := _focus_t
		_focus_t += dt
		if p == 0.0:
			sound.emit(&"focus")
		var k := _ease_out(_win(_focus_t, 0.0, 0.35))
		split_px = _split_from * (1.0 - k)
		_focus_deg += (_split_from * 3.0) * (k - _ease_out(_win(p, 0.0, 0.35)))
		if _focus_t > 0.35:
			_focus_t = -1.0; split_px = 0.0


func _ray_distance() -> float:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_inside_tree():
		return _focus_m
	var space := get_world_3d().direct_space_state
	var from := cam.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * 60.0)
	var hit := space.intersect_ray(q)
	return from.distance_to(hit.position) if hit else 60.0


func _apply_parts() -> void:
	# 부품(Inner = glTF 공간: 위 = +Y). 레버: 위에서 볼 때 몸통 쪽 → 찍는 사람 쪽으로(+Y 축 양의 회전)
	_p["Lever"].rotation.y = deg_to_rad(_lever)
	_p["Button"].position = G(HUB.x, HUB.y, ZT + 0.0064) + Vector3(0, _button, 0)
	_p["Counter"].rotation.y = deg_to_rad(9.0 * _counter)
	_p["Rewind"].position = G(0.047, 0.001, ZT + 0.002) + Vector3(0, _rewind, 0)
	_p["Door"].rotation.y = deg_to_rad(-_door)
	_p["Focus"].rotation.z = deg_to_rad(_focus_deg)
	# 손가락: 검지는 단추를 따라, 엄지는 레버 끝을 따라
	var la := deg_to_rad(18.0 + _lever)
	var tip := HUB + 0.045 * Vector2(cos(la), sin(la))
	if _hands_mesh:
		# 검지: 뿌리 마디 둘레로 굽혀 끝이 단추를 따라 내려감
		var to_tip := INDEX_TIP - INDEX_PIVOT
		var ax := to_tip.cross(Vector3.DOWN).normalized()
		_index_r.basis = Basis(ax, -_button * 1.2 / to_tip.length())
		# 엄지: 뿌리(CMC) 둘레로 돌려 끝이 레버 끝(+쉼 간격)을 바라봄
		var rest := THUMB_REST - THUMB_PIVOT
		var on := C(tip.x, tip.y, ZT + 0.004) + THUMB_ON_LEVER
		var want := THUMB_REST.lerp(on, smoothstep(0.0, 12.0, _lever)) - THUMB_PIVOT
		var q := Quaternion(rest.normalized(), want.normalized())
		_thumb_r.basis = Basis(q)
	else:
		_index_r.position = C(HUB.x, HUB.y, ZT + 0.0105) + Vector3(0, _button * 1.2, 0)
		_thumb_r.position = C(tip.x, tip.y + 0.004, ZT + 0.004)
	_hand_l.rotation.z = deg_to_rad(clampf(split_px * 0.6, -8.0, 8.0))


func _update_finder() -> void:
	var on := finder_a > 0.001 or black_a > 0.01 or raise_a > 0.01
	_finder.visible = on
	if not on:
		_sketch.visible = false
		_dim.color.a = 0.0
		return
	var m := _finder.material as ShaderMaterial
	m.set_shader_parameter("finder_a", finder_a)
	m.set_shader_parameter("split", split_px)
	m.set_shader_parameter("black", black_a)
	# 노트 연필 구도: 파인더 창 가운데. 맞을수록 옅어지며 장면에 녹아듦
	var vs := get_viewport().get_visible_rect().size
	var h := vs.y * 0.86
	_sketch.size = Vector2(h * 1.5, h)
	_sketch.position = (vs - _sketch.size) / 2
	_sketch.visible = _sketch.texture != null
	_sketch.modulate.a = finder_a * lerpf(0.45, 0.12, score * score)
	# 접안부에 눈을 대는 순간 0.5 에서 가장 어둡게(약 60 %) + 미러 암전
	_dim.color.a = maxf(0.6 * sin(PI * raise_a), black_a) if raise_a < 1.0 else black_a


func _push_raise(a: float) -> void:
	var pl := UiKit.player()
	if pl and pl.has_method("set_camera_raise"):
		pl.set_camera_raise(a)
	var hands := get_tree().get_first_node_in_group("hands") if is_inside_tree() else null
	if hands and hands.has_method("set_camera_raise"):
		hands.set_camera_raise(a)


func _setting(key: String, def: Variant) -> Variant:
	var s := get_node_or_null("/root/UiSettings")
	return s.get(key) if s else def
