extends Node
## 설정 값(autoload 「UiSettings」). 저장: user://settings.cfg [settings].
## 값을 바꾸면 changed 신호 → 감독·플레이어가 받아 화질·FOV·감도·자막을 다시 읽음.
## 설계: docs/ui/UI_v10.md 3-3. (언리얼 초안 FAsaSettings 를 옮김)

signal changed

const PATH := "user://settings.cfg"

# 화면
var quality: int = 1              # 0 가벼움 · 1 보통 · 2 높음
var resolution: Vector2i = Vector2i(1920, 1080)
var window_mode: int = 1          # 0 전체 화면 · 1 전체 화면(창) · 2 창
var frame_limit: int = 60         # 0 = 제한 없음
var vsync: bool = true
var brightness: float = 0.5       # 0~1
var fov: float = 80.0
var head_bob: int = 1             # 0 끔 · 1 약하게 · 2 보통
var less_motion: bool = false     # 움직임 줄이기(걸음 흔들림·셔터 반동·메뉴 움직임 끔)
var less_flash: bool = false      # 번쩍임 줄이기
# 조작
var mouse_sens: float = 0.5
var pad_sens: float = 0.5
var pad_deadzone: float = 0.15    # 오른쪽 스틱 데드존 0.05~0.4
var invert_y: bool = false
var finder_hold: bool = false     # 파인더: 누를 때마다 들고 내림(끔) / 누르는 동안만(켬)
var rumble: bool = true
var pad_glyphs: int = 0           # 0 A·B·X·Y(덱 포함) · 1 ✕·○·□·△
# 소리(0~1)
var vol_master: float = 0.9
var vol_music: float = 0.7
var vol_ambient: float = 0.9
# 자막·언어
var language: String = "ko"       # ko · ja · en
var sub_size: int = 1             # 0 작게 · 1 보통 · 2 크게
var sub_back: bool = false
# 걷기 영상(녹화용): 목표·키 안내·저장 표시 끔
var walk_video: bool = false
var walk_video_subs: bool = true

const KEYS := ["quality", "resolution", "window_mode", "frame_limit", "vsync", "brightness", "fov", "head_bob",
	"less_motion", "less_flash", "mouse_sens", "pad_sens", "pad_deadzone", "invert_y", "finder_hold", "rumble", "pad_glyphs",
	"vol_master", "vol_music", "vol_ambient", "language", "sub_size", "sub_back", "walk_video", "walk_video_subs"]


func _ready() -> void:
	load_settings()
	apply_engine()


func sub_font_size() -> int:
	return 28 if sub_size == 0 else (42 if sub_size == 2 else 34)


func load_settings() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK:
		_apply_locale()
		return
	for k: String in KEYS:
		if c.has_section_key("settings", k):
			set(k, c.get_value("settings", k))
	_apply_locale()


func save_settings() -> void:
	var c := ConfigFile.new()
	c.load(PATH)          # [input](키 설정) 같은 다른 칸은 그대로 둠
	for k: String in KEYS:
		c.set_value("settings", k, get(k))
	c.set_value("video", "quality", quality)     # 뼈대(Director10) 가 읽는 자리
	c.set_value("game", "lang", language)        # 뼈대(Main10) 가 시작할 때 읽는 자리
	c.save(PATH)


## 값 하나 바꾸고 저장·적용·알림.
func set_value(key: String, v: Variant) -> void:
	set(key, v)
	save_settings()
	if key in ["resolution", "window_mode", "frame_limit", "vsync"]:
		apply_engine()
	if key.begins_with("vol_"):
		_apply_volume()
	if key == "language":
		_apply_locale()
	changed.emit()


func apply_engine() -> void:
	if DisplayServer.get_name() == "headless":
		return
	match window_mode:
		0: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		1: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_size(resolution)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = frame_limit
	_apply_volume()


func _apply_volume() -> void:
	# 버스 이름은 소리 쪽(Sound10)이 만들면 맞춤. 없으면 Master 만.
	_bus("Master", vol_master)
	_bus("Music", vol_music)
	_bus("Ambient", vol_ambient)


func _bus(bus_name: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus_name)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))


func _apply_locale() -> void:
	TranslationServer.set_locale(language)
