class_name HareDailySearch extends CanvasLayer
## 밤의 컴퓨터 화면. 회람판에서 본 마을 이름을 찾는다. 광고, 뉴스, 지도, 묻고 답하기, 블로그가 섞여 나오고 눌러 읽는다.
## 블로그를 끝까지 읽고 새 글이 올라오면 저절로 닫힌다(closed). 숫자 키나 마우스로 고른다.
signal closed
const INK := Color(.13,.13,.16)
const LINK := Color(.10,.20,.62)
const PALE := Color(.42,.42,.44)
const RED := Color(.65,.15,.12)
const RECENT := ["사슴 치었을 때 수리비","양복 흙 얼룩 지우는 법","술 마시고 몇 시간 뒤 운전","최근 검색어 지우는 법"]
## [종류, 제목, 주소, 한 줄, 눌렀을 때 글] 글이 "blog" 면 블로그로 간다.
const FOUND := [
	["광고","카사네 그릇 12종 세트. 겹쳐 쌓으면 한 칸!","kitchen-pile.example","오늘만 반값. 오늘은 매일입니다.","주문이 많아 배송이 늦어지고 있습니다.\n\n후기 1: 겹쳐 놨더니 안 빠져요.\n후기 2: 안 빠지는 게 장점입니다."],
	["뉴스","태풍에 산 무너져… 카사네 마을 통째로 묻혀","지역 신문 · 5년 전 8월 13일","12일 새벽 2시 14분께 비탈이 무너져 예순여섯 집이 흙에 묻혔다. 주민 143명 전원이…",
		"12일 새벽 2시 14분께 카사네 마을 뒷산이 무너져 집 예순여섯 채가 흙에 묻혔다. 그날 마을에 있던 143명은 모두 연락이 닿지 않는다.\n\n시장은 \"예상할 수 없는 자연재해\"라고 말했다. 찾는 일은 3주 만에 끝났다.\n\n공사를 맡았던 모리베 건설은 \"빈 땅을 그냥 두지 않고 주민의 뜻을 잇겠다\"며 땅을 사들였다."],
	["지도","카사네 마을","지도","이 장소는 없어진 곳으로 표시되어 있습니다.","이 장소는 없어진 곳으로 표시되어 있습니다.\n\n가까운 곳: 고갯마루 터널 1.1km, 바닷가 리조트(별 4.6) 0.7km\n\n리조트 후기: \"조용해서 좋아요. 밤에는 너무 조용해요.\""],
	["묻고 답하기","아이 숙제인데 카사네 마을은 왜 이름이 카사네예요?","답변 1","집 위에 집이 겹쳐 있는 것처럼 보여서요.","답변: 비탈이 가팔라서 아랫집 지붕이 윗집 마당 높이였어요. 멀리서 보면 집 위에 집이 겹쳐 있었죠.\n\n질문한 사람: 감사합니다! 견학 갈 수 있나요?\n\n답변: 아니요."],
	["블로그","치사 데리러 가기","개인 블로그 · 이웃 0명","오늘은 두 자 팠다. 아직 지붕도 안 나왔다.","blog"],
	["묻고 답하기","산에서 삽을 든 아저씨를 봤어요. 신고해야 하나요?","답변 3","밤마다 터널로 걸어 들어가요. 인사하니까 인사는 받아 주셨어요.","답변 1: 농사짓는 분입니다.\n답변 2: 밤에요?\n답변 3: 저도 봤어요. 비 오는 날에도 가요."]]
const BLOG := [
	["8월 12일","오늘이 다섯 번째다.\n케이크는 치사가 좋아하던 가게에서 샀다. 아홉 살 초로 샀다.\n초는 해마다 같은 것을 산다."],
	["10월 30일","회사 사람이 또 나를 내려보냈다. 낮에는 이제 못 간다.\n막차를 타고 밤에 걸어서 넘는다.\n삽이 부러졌다. 새것을 사야 한다."],
	["11월 9일","윗마을 첫 집 자리를 찾았다. 우리 집은 그 아래다.\n하나 찾았으니 이제 줄을 맞춰 내려가면 된다.\n조금만 기다려."],
	["11월 13일","새 삽을 샀다. 가볍다.\n오늘 밤에 간다. 터널은 차가 빨리 다녀서 벽에 붙어 걷는다."]]
const LAST := ["11월 16일 · 방금","사흘 안에 제가 지우지 않으면 저절로 올라가게 해 둔 글입니다.\n\n이 글이 보이면 저는 집에 못 돌아온 것입니다.\n고갯마루 터널 위쪽 숲을 찾아봐 주세요.\n제 휴대폰은 켜 두었습니다."]
var page: VBoxContainer
var rows: Array[Button] = []
var at := 0
var tick := AudioStreamPlayer.new()
var state := ""
var read := {}

func _ready() -> void:
	layer = 20
	var back := ColorRect.new()
	back.color = Color(.03,.035,.05)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var frame := PanelContainer.new()
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color(.91,.91,.88)
	skin.border_color = Color(.35,.42,.58)
	skin.set_border_width_all(3)
	skin.border_width_top = 26
	skin.set_content_margin_all(22)
	skin.content_margin_top = 34
	frame.add_theme_stylebox_override("panel",skin)
	back.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 110
	frame.offset_right = -110
	frame.offset_top = 70
	frame.offset_bottom = -34
	page = VBoxContainer.new()
	page.add_theme_constant_override("separation",3)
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

func link(text: String,act: Callable,points := 19,seen := false) -> void:
	var made := Button.new()
	made.text = "%d  %s"%[rows.size()+1,text]
	made.alignment = HORIZONTAL_ALIGNMENT_LEFT
	made.add_theme_font_override("font",HareFonts.of(HareFonts.GOTHIC))
	made.add_theme_font_size_override("font_size",points)
	for tone: String in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
		made.add_theme_color_override(tone,(Color(.40,.20,.50) if seen else LINK) if tone=="font_color" else RED)
	for look: String in ["normal","hover","pressed","focus"]:
		var skin := StyleBoxFlat.new()
		skin.bg_color = Color(0,0,0,0) if look=="normal" else Color(.96,.93,.74)
		skin.set_content_margin_all(2)
		skin.content_margin_left = 6
		skin.content_margin_right = 10
		made.add_theme_stylebox_override(look,skin)
	made.pressed.connect(func() -> void:
		tick.play()
		act.call())
	page.add_child(made)
	rows.append(made)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and not get_tree().paused:
		var n: int = event.physical_keycode-KEY_1
		if event.physical_keycode==KEY_E and rows.size()==1:
			n = 0
		if n>=0 and n<rows.size():
			get_viewport().set_input_as_handled()
			(rows[n] as Button).pressed.emit()

func home() -> void:
	state = "home"
	clear()
	line("검색",28)
	link("카사네 마을",results,24)
	line("\n최근 검색어",16,PALE)
	for one: String in RECENT:
		line("   "+one,17,Color(.33,.33,.36))

func results() -> void:
	state = "results"
	clear()
	line("검색   카사네 마을          결과 6건",17,PALE)
	for i in FOUND.size():
		var row: Array = FOUND[i]
		link(row[1],open.bind(i),19,read.has(i))
		line("      "+row[0]+"  ·  "+row[2],13,PALE)
		line("      "+row[3],15)

func open(i: int) -> void:
	read[i] = true
	if FOUND[i][4]=="blog":
		blog(0)
		return
	state = "page"
	clear()
	line(FOUND[i][0]+"  ·  "+FOUND[i][2],15,PALE)
	line(FOUND[i][1],25)
	line("",6)
	line(FOUND[i][4],19).add_theme_constant_override("line_spacing",6)
	line("",8)
	link("돌아가기",results)

func blog(to: int) -> void:
	state = "blog"
	at = to
	clear()
	line("치사 데리러 가기",26,Color(.20,.16,.14))
	line("오늘 방문 1  ·  전체 1",14,PALE)
	line("",6)
	line(BLOG[at][0],17,PALE)
	line(BLOG[at][1],22).add_theme_constant_override("line_spacing",9)
	line("",10)
	if at==BLOG.size()-1:
		line("마지막 글입니다.",16,PALE)
		link("새로 고침",fresh)
	else:
		link("다음 글",blog.bind(at+1))

## 죽은 사람이 미리 걸어 둔 글이 올라온다.
func fresh() -> void:
	state = "wait"
	clear()
	line("치사 데리러 가기",26,Color(.20,.16,.14))
	line("새 글 1",14,RED)
	await get_tree().create_timer(1.4).timeout
	if state!="wait":
		return
	state = "last"
	line("",6)
	line(LAST[0],17,PALE)
	line(LAST[1],22).add_theme_constant_override("line_spacing",9)
	await get_tree().create_timer(6.5).timeout
	leave()

func leave() -> void:
	if state!="done":
		state = "done"
		closed.emit()

## 막혔을 때: 블로그를 바로 펴고, 읽는 중이면 마지막 글로, 그다음은 닫는다.
func jump() -> void:
	match state:
		"home","results","page": blog(0)
		"blog":
			if at<BLOG.size()-1:
				blog(BLOG.size()-1)
			else:
				fresh()
		_: leave()
