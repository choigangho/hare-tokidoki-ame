class_name TitleTown
extends Node
## 시작 화면 창 밖 = 진짜 3D 마을(지학실 3층 창 눈). TitleFog 의 유리 셰이더가 이 그림을 바깥으로 씀.
##  · view: 마을을 찍는 SubViewport(같은 World3D — 감독의 하늘·빛·비를 그대로 씀). 화질 설정 따라 크기.
##  · blur: 김 너머 흐린 바깥용 1/8 크기 SubViewport(8×8 상자 평균 셰이더 한 번) — ViewportTexture 엔 밉맵이 없어서.
##  · 시작 화면이 떠 있는 동안 본 화면(root)의 3D 그리기는 끔 → 마을을 두 번 그리지 않음.
##  · 마을(Town10)이 아직 안 섰으면 ready() 가 false → 유리는 정지 그림(title_town.jpg)을 씀.
## 눈 자리는 tools/view10/shots_scenery.json 「s01_jigaku_window」(설계 m: x 동, y 북, z 위)와 같음.

const EYE_D := Vector3(208.5, 63.4, 17.3)
const AT_D := Vector3(118.0, 180.0, 30.5)
const FOV := 64.0
const SCALES := [0.75, 1.0, 1.0, 1.0]    # 화질 0~3 → 창 크기에 곱함(바깥 마을은 화면 해상도 그대로 — 닦은 자리가 또렷하게)

var view: SubViewport
var blur: SubViewport
var cam: Camera3D
var force_live := false          # 시험: Town10 없이도 3D 바깥을 씀
var _base: Transform3D
var _t := 0.0
var _look := Vector2.ZERO
var _active := false


static func design_to_godot(v: Vector3) -> Vector3:
	return Vector3(v.x, v.z, -v.y)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var q := clampi(int(_setting("quality", 1)), 0, 3)
	view = SubViewport.new()
	view.name = "TitleTownView"
	var win := get_viewport().get_visible_rect().size
	if win.x < 64.0:
		win = Vector2(1920, 1080)
	var k: float = minf(SCALES[q], 2560.0 / win.x)
	view.size = Vector2i(int(win.x * k), int(win.y * k))
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.msaa_3d = Viewport.MSAA_2X if q >= 1 else Viewport.MSAA_DISABLED
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	add_child(view)
	cam = Camera3D.new()
	cam.fov = FOV
	cam.near = 0.2
	cam.far = 3000.0
	var eye := design_to_godot(EYE_D)
	_base = Transform3D(Basis(), eye).looking_at(design_to_godot(AT_D), Vector3.UP)
	cam.transform = _base
	view.add_child(cam)
	cam.current = true

	blur = SubViewport.new()
	blur.name = "TitleTownBlur"
	blur.size = Vector2i(view.size.x / 8, view.size.y / 8)
	blur.disable_3d = true
	blur.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(blur)
	var r := ColorRect.new()
	r.size = Vector2(blur.size)
	var m := ShaderMaterial.new()
	m.shader = load("res://modules/story/ui/shaders/title_blur.gdshader")
	m.set_shader_parameter("src", view.get_texture())
	m.set_shader_parameter("src_px", Vector2(1.0, 1.0) / Vector2(view.size))
	r.material = m
	blur.add_child(r)


## 마을이 섰는지(Town10.build 끝) — 섰으면 유리가 3D 바깥으로 넘어감.
func ready_live() -> bool:
	if force_live:
		return true
	if not ResourceLoader.exists("res://modules/story/Town10.gd"):
		return false
	var town: Variant = (load("res://modules/story/Town10.gd") as Script).get("shared")
	return town != null and is_instance_valid(town) and (town.get("report") as Dictionary).has("ms")


func set_active(on: bool) -> void:
	if on == _active:
		return
	_active = on
	var mode := SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	view.render_target_update_mode = mode
	blur.render_target_update_mode = mode
	# 시작 화면이 화면 전체를 덮는 동안 뒤 플레이어 카메라는 안 그림
	get_viewport().disable_3d = on


## look: 마우스·스틱 쪽(-1..1). 고개를 살짝 돌리고 몸을 조금 옮겨 진짜 시차를 냄. less = 움직임 줄이기.
func tick(dt: float, look: Vector2, less: bool) -> void:
	if not _active:
		return
	_t += dt
	_look = _look.lerp(look, 1.0 - pow(0.04, dt))
	var k := 0.3 if less else 1.0
	# 숨 쉬듯 아주 느린 흔들림(서 있는 사람의 머리) + 시선
	var yaw := deg_to_rad(-_look.x * 1.6 * k + sin(_t * 0.23) * 0.35 * k)
	var pitch := deg_to_rad(-_look.y * 0.9 * k + sin(_t * 0.31 + 1.3) * 0.18 * k)
	var b := _base.basis * Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var o := _base.origin + _base.basis * Vector3(_look.x * 0.12 * k, sin(_t * 0.5) * 0.012 * k, 0.0)
	cam.global_transform = Transform3D(b, o)


func sharp_texture() -> Texture2D:
	return view.get_texture()


func blur_texture() -> Texture2D:
	return blur.get_texture()


func _setting(key: String, def: Variant) -> Variant:
	var s := get_node_or_null("/root/UiSettings")
	if s and key in s:
		return s.get(key)
	return def


func _exit_tree() -> void:
	if _active and get_viewport():
		get_viewport().disable_3d = false
