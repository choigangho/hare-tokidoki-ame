class_name HareFonts
## 간판 글꼴. 물건마다 따로 읽으면 하나에 10 MB 안팎을 쓰므로 마을 전체가 나눠 쓴다.
const MINCHO := "ShipporiMincho-Regular-JIS.ttf"
const GOTHIC := "PretendardJP-Medium.otf"
static var shelf: Dictionary = {}

static func of(file: String) -> FontFile:
	if not shelf.has(file):
		var font := FontFile.new()
		if font.load_dynamic_font(ProjectSettings.globalize_path("res://assets/fonts/"+file).simplify_path())!=OK:
			push_error("[town] 글꼴을 읽지 못함 "+file)
		shelf[file] = font
	return shelf[file]
