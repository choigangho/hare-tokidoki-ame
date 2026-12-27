class_name HareDailySearch extends CanvasLayer
## 밤의 컴퓨터 화면. 낱말 두 개를 골라 찾아 들어가면 횡설수설하는 블로그가 나온다.
## 산속·기와집·흙 가운데 둘 → 뉴스에서 "산사태"를 얻음 → 산사태와 기와집(또는 흙) → 블로그.
signal closed
const INK := Color(.13,.13,.16)
const LINK := Color(.10,.20,.62)
const RECENT := ["사슴 치었을 때 수리비","양복 흙 얼룩 지우는 법","술 마시고 몇 시간 뒤 운전","최근 검색어 지우는 법"]
const WORDS := ["산속","기와집","흙","터널","빈집","삽"]
## 낱말 둘(가나다순) → [제목, 설명] 셋
const FOUND := {
	"기와집+산속":["산사태로 마을 하나 사라져","폭우로 산이 무너져 비탈 마을이 묻혔다. 그날 밤 마을에 있던 사람은 모두…","국내 뉴스"],
	"기와집+흙":["산사태로 마을 하나 사라져","폭우로 산이 무너져 비탈 마을이 묻혔다. 그날 밤 마을에 있던 사람은 모두…","국내 뉴스"],
	"산속+흙":["산사태로 마을 하나 사라져","폭우로 산이 무너져 비탈 마을이 묻혔다. 그날 밤 마을에 있던 사람은 모두…","국내 뉴스"],
	"기와집+빈집":["빈 기와집 무료로 드립니다","조건: 지붕 수리비 2천만 엔은 본인 부담. 귀신 없음(확인함).","중고 장터"],
	"기와집+삽":["마당에서 기와가 나왔어요. 신고해야 하나요?","답변: 유물이면 공사가 3년 멈춥니다. 못 본 걸로 하세요.","묻고 답하기"],
	"기와집+터널":["터널 옆 기와집 카페","별 두 개. 커피에서 흙 맛이 나요.","맛집 후기"],
	"삽+흙":["초보자도 쉬운 구덩이 파기","깊이 1미터는 생각보다 깊습니다. 허리를 조심하세요.","생활 정보"],
	"산속+삽":["산에서 삽질하면 불법인가요?","답변: 무엇을 묻느냐에 따라 다릅니다.","묻고 답하기"],
	"빈집+삽":["빈집 마당 정리 업체","삽 한 자루로 시작한 회사입니다.","광고"],
	"산속+터널":["야간 터널 운전 요령","졸리면 창문을 여세요. 그래도 졸리면 세우세요. 제발.","교통 안전"],
	"빈집+산속":["산속 빈집에서 하룻밤","무서웠어요. 모기가요.","체험단 후기"],
	"빈집+흙":["흙집의 장점 열 가지","여름에 시원하고 겨울에 춥습니다.","생활 정보"],
	"터널+흙":["터널 공사장 흙 무료 나눔","덤프트럭 직접 가져오실 분.","중고 장터"],
	"삽+터널":["숟가락으로 터널을 판 남자","17년 걸렸다. 나오니 옆 감방이었다.","세상에 이런 일이"],
	"빈집+터널":["터널 근처 빈집 급매","조용합니다. 아주 조용합니다.","부동산"]}
const SLIDE_JUNK := ["산사태 때 대피하는 법","먼저 산에서 멀어지세요.","생활 정보"]
const BLOG := [
	["3월 2일","마을이 없어졌다. 산이 내려왔다고 한다.\n산은 다리가 없는데 어떻게 내려오나."],
	["5월 19일","구청에서 새 지도를 줬다. 네무리자와가 없다.\n나는 없는 데서 태어난 사람이 됐다.\n세금은 계속 나온다."],
	["8월 7일","삽을 새로 샀다. 세 번째다. 싼 것은 부러진다.\n이번 것은 튼튼하다. 별 다섯 개."],
	["10월 4일","흙은 셈을 한다. 묻은 만큼 온다. 할머니가 그랬다.\n마을 사람은 다 알았다. 알아서 아무도 안 했다.\n한 명만 했다."],
	["10월 30일","바닷가에 큰 건물이 섰다. 수영장이 있다고 한다.\n우리 집이 그쯤이다.\n딸은 수영을 못 한다."],
	["11월 14일","기와가 나왔다. 우리 집 것은 아니다. 그래도 나왔다.\n오늘 밤에 또 간다.\n거기는 밤에 차가 빨리 다닌다. 조심해야지."]]
var page: VBoxContainer
var box: Label
var chosen: Array[String] = []
var words: Array[String] = []
var known := false
var rows: Array[Button] = []
var at := 0
var tick := AudioStreamPlayer.new()
var state := ""

func _ready() -> void:
	layer = 20
	words.assign(WORDS)
	var back := ColorRect.new()
	back.color = Color(.03,.035,.05)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var frame := PanelContainer.new()
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color(.90,.90,.86)
	skin.border_color = Color(.35,.42,.58)
	skin.set_border_width_all(3)
	skin.border_width_top = 30
	skin.set_content_margin_all(26)
	skin.content_margin_top = 44
	frame.add_theme_stylebox_override("panel",skin)
	back.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 120
	frame.offset_right = -120
	frame.offset_top = 74
	frame.offset_bottom = -90
	page = VBoxContainer.new()
	page.add_theme_constant_override("separation",7)
	frame.add_child(page)
	tick.stream = AudioStreamWAV.load_from_file(ProjectSettings.globalize_path("res://assets/audio/sfx/switch.wav"))
	tick.volume_db = -12.
	add_child(tick)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	home()

func clear() -> void:
	for one in page.get_children():
		page.remove_child(one)
		one.queue_free()
	rows.clear()

func line(text: String,points: int,ink := INK) -> Label:
	var made := Label.new()
	made.text = text
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.add_theme_font_override("font",HareFonts.of(HareFonts.GOTHIC))
	made.add_theme_font_size_override("font_size",points)
	made.add_theme_color_override("font_color",ink)
	page.add_child(made)
	return made

func link(text: String,act: Callable,where: Node = page,points := 19) -> void:
	var made := Button.new()
	made.text = "%d  %s"%[rows.size()+1,text]
	made.alignment = HORIZONTAL_ALIGNMENT_LEFT
	made.add_theme_font_override("font",HareFonts.of(HareFonts.GOTHIC))
	made.add_theme_font_size_override("font_size",points)
	for tone: String in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
		made.add_theme_color_override(tone,LINK if tone=="font_color" else Color(.65,.15,.12))
	for look: String in ["normal","hover","pressed","focus"]:
		var skin := StyleBoxFlat.new()
		skin.bg_color = Color(.82,.84,.86) if look=="normal" else Color(.96,.93,.74)
		skin.set_content_margin_all(6)
		skin.content_margin_left = 10
		skin.content_margin_right = 10
		made.add_theme_stylebox_override(look,skin)
	made.pressed.connect(func() -> void:
		tick.play()
		act.call())
	where.add_child(made)
	rows.append(made)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and not get_tree().paused:
		var n: int = event.physical_keycode-KEY_1
		if n>=0 and n<rows.size():
			get_viewport().set_input_as_handled()
			tick.play()
			(rows[n] as Button).pressed.emit()

func home() -> void:
	state = "home"
	chosen.clear()
	clear()
	line("검색",30)
	box = line("",22)
	show_box()
	line("생각나는 낱말 두 개를 고른다.",15,Color(.4,.4,.42))
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	page.add_child(grid)
	for one in words:
		link(one,choose.bind(one),grid,21)
	line("\n최근 검색어",16,Color(.4,.4,.42))
	for one: String in RECENT:
		line("   "+one,17,Color(.33,.33,.36))

func show_box() -> void:
	box.text = "[ "+("  +  ".join(chosen) if not chosen.is_empty() else "              ")+" ]"

func choose(word: String) -> void:
	if word in chosen:
		chosen.erase(word)
	else:
		chosen.append(word)
	show_box()
	if chosen.size()==2:
		results()

func results() -> void:
	var pair := chosen.duplicate()
	pair.sort()
	var key := "+".join(pair)
	clear()
	line("검색    "+"  +  ".join(chosen),22)
	if "산사태" in pair:
		if "기와집" in pair or "흙" in pair or "산속" in pair:
			state = "found"
			line("결과 1건",15,Color(.4,.4,.42))
			link("잠이 안 온다",blog.bind(0))
			line("네무리자와 살던 사람의 일기. 흙은 셈을 한다…",16)
			line("개인 블로그 · 구독자 0명",14,Color(.4,.4,.42))
		else:
			state = "miss"
			result(SLIDE_JUNK)
	else:
		state = "miss"
		result(FOUND[key])
		if FOUND[key][2]=="국내 뉴스" and not known:
			known = true
			state = "news"
			words.append("산사태")
			line("\n「산사태」를 낱말에 적어 두었다.",17,Color(.62,.12,.10))
	line("",6)
	link("다시 찾기",home)

func result(row: Array) -> void:
	line(row[0],22,LINK)
	line(row[1],17)
	line(row[2],14,Color(.4,.4,.42))

func blog(to: int) -> void:
	state = "blog"
	at = to
	clear()
	line("잠이 안 온다",26,Color(.25,.10,.10))
	line("방문자 오늘 1 · 전체 1",14,Color(.4,.4,.42))
	line("",4)
	line(BLOG[at][0],17,Color(.4,.4,.42))
	var text := line(BLOG[at][1],23)
	text.add_theme_constant_override("line_spacing",9)
	line("",8)
	if at==BLOG.size()-1:
		line("댓글 1",15,Color(.4,.4,.42))
		line("삽 최저가! 무료 배송! 지금 바로 클릭!",16,LINK)
		line("",4)
		link("창 닫기",leave)
	else:
		link("다음 글",blog.bind(at+1))

func leave() -> void:
	closed.emit()

## 막혔을 때: 낱말 찾기는 건너고 블로그를 바로 편다. 읽는 중이면 마지막 글로 간다.
func jump() -> void:
	blog(0 if state!="blog" else BLOG.size()-1)
