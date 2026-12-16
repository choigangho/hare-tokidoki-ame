class_name UiKit
extends RefCounted
## UI 공통: 글꼴·색·번역 글자·감독/플레이어 찾기. (언리얼 초안 AsaUI 네임스페이스를 옮김)

const DIR := "res://modules/story/ui/"
const TEX := DIR + "textures/"

# 색(UI_v10.md 2절 표)
const PAPER := Color("#EEEAE1")   # 인화지 흰색
const INK := Color("#22282D")     # 먹
const RAIN := Color("#7D8C95")    # 빗빛 회청
const AMBER := Color("#C98B45")   # 필름 번호 주황
const CLEAN := Color("#F4F6F7")   # 2036 깨끗한 흰색
const LIGHT := Color("#F3F1EC")   # 어두운 바탕 위 글자
const BLUE := Color("#2F4E9C")    # 등사 파랑 잉크
const RED := Color("#E0503C")     # 등사 빨강

static var _fonts: Dictionary = {}


## 바탕(명조): 고운바탕 + 일본어는 시포리 명조. 제목·자막·장 카드·메뉴.
static func serif() -> Font:
	return _font("serif", ["GowunBatang-Regular.ttf", "ShipporiMincho-Regular-JIS.ttf"])


## 고딕: 프리텐다드 JP. 설정 표·키 안내·2036 화면.
static func sans(medium := false) -> Font:
	return _font("sans_m" if medium else "sans", ["PretendardJP-Medium.otf" if medium else "PretendardJP-Regular.otf"])


## 손글씨: 나눔손글씨 펜(시오리 노트).
static func hand() -> Font:
	return _font("hand", ["NanumPenScript-Regular.ttf", "ShipporiMincho-Regular-JIS.ttf"])


static func _font(key: String, files: Array) -> Font:
	if _fonts.has(key):
		return _fonts[key]
	var main: FontFile = null
	var fallbacks: Array[Font] = []
	for f: String in files:
		var p := DIR + "fonts/" + f
		if not ResourceLoader.exists(p) and not FileAccess.file_exists(p):
			continue
		var ff := FontFile.new()
		if ff.load_dynamic_font(p) != OK:
			continue
		if main == null:
			main = ff
		else:
			fallbacks.append(ff)
	var out: Font
	if main == null:
		var sf := SystemFont.new()
		sf.font_names = PackedStringArray(["Apple SD Gothic Neo", "Malgun Gothic", "Noto Sans CJK KR", "Hiragino Sans"])
		out = sf
	else:
		main.fallbacks = fallbacks
		out = main
	_fonts[key] = out
	return out


static var _texs: Dictionary = {}


static func tex(name: String) -> Texture2D:
	if _texs.has(name):
		return _texs[name]
	var t := _tex(name)
	_texs[name] = t
	return t


## UI 그림을 미리 다 불러 둠. _draw 안에서 처음 불러오면 호환(GL) 렌더러에서 흰 판으로 남는 일이 있어서
## 화면을 그리기 전에(Menus·UiScreen 의 _ready) 부름. 다 합쳐 약 6 MB.
static func preload_all() -> void:
	for sub in ["", "glyphs/"]:
		var d := DirAccess.open(TEX + sub)
		if d == null:
			continue
		for f in d.get_files():
			var n := f.trim_suffix(".import").trim_suffix(".remap")
			if n.get_extension() in ["png", "jpg"]:
				tex(sub + n)


static func _tex(name: String) -> Texture2D:
	var p := TEX + name
	if ResourceLoader.exists(p):
		return load(p)
	if FileAccess.file_exists(p):   # 가져오기 전(헤드리스 검사)에도 보이게
		var img := Image.load_from_file(ProjectSettings.globalize_path(p))
		return ImageTexture.create_from_image(img) if img else null
	return null


## 번역 글자. 키가 번역표에 없으면 한국어 원문.
static func t(key: String, ko: String) -> String:
	var s := TranslationServer.translate(key)
	return ko if s == key else s


## 감독(Director10.shared) — 뼈대 스레드 코드가 없어도 UI 가 혼자 열리게 동적으로 찾음.
static func director() -> Object:
	return _shared("res://modules/story/Director10.gd")


static func player() -> Object:
	return _shared("res://modules/story/Player10.gd")


static func _shared(path: String) -> Object:
	if not ResourceLoader.exists(path):
		return null
	var s: Script = load(path)
	if s == null:
		return null
	var v: Variant = s.get("shared")
	return v if v is Object and is_instance_valid(v) else null


static func label(text: String, font: Font, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
