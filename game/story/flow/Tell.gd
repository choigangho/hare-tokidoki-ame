class_name HareStoryTell extends CanvasLayer
## 이야기 장면이 함께 쓰는 화면 글자: 할 일, 갈 데 표시, 자막, 선택지, 검은 화면 글자, 막혔을 때 건너뛰기, Esc 메뉴.
## 이름을 적은 대사에는 웅얼거림(Murmur.gd)이 난다. 이름을 비우면 소리 없는 혼잣말이다.
## 장면 루트에 있으면 읽는 것: goal(할 일 한 줄), beacon(갈 데. 없으면 Vector3.INF), skip()(막힌 대목을 건너 다음 자리로).
##     var tell := HareStoryTell.of(self)
##     tell.say("대사", 3., "과장"); await tell.quiet()
##     var pick: int = await tell.ask("들어가 볼까?",["들어가 본다","아니요"])
##     await tell.card("이튿날")
signal answered(which: int)
## 펴 둔 문서를 덮었을 때
signal shut
signal menu_picked(what: String)
## 할 일이 이만큼 그대로면 건너뛰기를 권한다(초).
const STUCK := 90.
const HOLD := .9
const CREAM := Color(.95,.93,.87)
const ACCENT := Color(.96,.78,.36)
var scene: Node
var goal := ""
var stuck := 0.
var holding := 0.
var queue: Array[Array] = []
var speaking := 0.
var asking := false
var choices: Array[Button] = []
var paused_by_me := false
## 메뉴에 더 넣을 줄. 이어 하는 틀(Story.gd)이 채운다.
var extra: Array[String] = []
var menu: Control
var task_box: PanelContainer
var task: Label
var talk: RichTextLabel
var mark: Label
var tip: Label
var ring: ProgressBar
var veil: ColorRect
var veil_words: Label
var panel: VBoxContainer
var panel_back: ColorRect
var question: Label
## 할 일 밑의 까닭 한 줄
var why: Label
var sheet_back: ColorRect
var sheet_since := 0
## 주머니를 보는 중이면 지금 편 것의 차례
var pocket := -1
var ding: AudioStreamPlayer
var hum := HareStoryMurmur.new()
var was_mouse := Input.MOUSE_MODE_CAPTURED

static func of(root: Node) -> HareStoryTell:
	var found := root.get_tree().get_first_node_in_group("story_tell") as HareStoryTell if root.is_inside_tree() else null
	if not found:
		found = HareStoryTell.new()
		found.scene = root
		found.add_to_group("story_tell")
		root.add_child(found)
	return found

func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("story_tell")
	# 창이 크든 작든 글자가 화면에서 차지하는 크기를 같게 한다. 3D 의 거칠기는 Retro 가 따로 맞춘다.
	var window := get_tree().root
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	window.content_scale_size = Vector2i(1152,648)
	mark = label(17,HORIZONTAL_ALIGNMENT_CENTER)
	mark.add_theme_color_override("font_color",ACCENT)
	mark.size = Vector2(120,44)
	task_box = PanelContainer.new()
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color(.04,.04,.05,.62)
	skin.border_color = ACCENT
	skin.border_width_left = 4
	skin.set_content_margin_all(9)
	skin.content_margin_left = 14
	skin.content_margin_right = 16
	task_box.add_theme_stylebox_override("panel",skin)
	task_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(task_box)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation",1)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	task_box.add_child(lines)
	task = label(19,HORIZONTAL_ALIGNMENT_LEFT,lines)
	why = label(15,HORIZONTAL_ALIGNMENT_LEFT,lines)
	why.modulate.a = .72
	task_box.position = Vector2(26,24)
	task_box.visible = false
	talk = RichTextLabel.new()
	talk.bbcode_enabled = true
	talk.fit_content = true
	talk.scroll_active = false
	talk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	talk.add_theme_font_override("normal_font",HareFonts.of(HareFonts.GOTHIC))
	talk.add_theme_font_size_override("normal_font_size",25)
	talk.add_theme_color_override("default_color",CREAM)
	talk.add_theme_color_override("font_shadow_color",Color(0,0,0,.9))
	talk.add_theme_constant_override("shadow_outline_size",7)
	talk.add_theme_constant_override("shadow_offset_x",0)
	talk.add_theme_constant_override("shadow_offset_y",1)
	add_child(talk)
	talk.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	talk.offset_top = -214
	talk.offset_bottom = -140
	tip = label(16,HORIZONTAL_ALIGNMENT_RIGHT)
	tip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tip.offset_left = -420
	tip.offset_right = -26
	tip.offset_top = 26
	ring = ProgressBar.new()
	ring.show_percentage = false
	ring.max_value = 1.
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ring)
	ring.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	ring.offset_left = -186
	ring.offset_right = -26
	ring.offset_top = 54
	ring.offset_bottom = 60
	ring.visible = false
	veil = ColorRect.new()
	veil.color = Color.BLACK
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.visible = false
	add_child(veil)
	veil_words = label(27,HORIZONTAL_ALIGNMENT_CENTER,veil)
	veil_words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel_back = ColorRect.new()
	panel_back.color = Color(0,0,0,.55)
	panel_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel_back.visible = false
	add_child(panel_back)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel_back.add_child(middle)
	panel = VBoxContainer.new()
	panel.add_theme_constant_override("separation",10)
	middle.add_child(panel)
	question = label(24,HORIZONTAL_ALIGNMENT_CENTER,panel)
	question.custom_minimum_size = Vector2(460,56)
	question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sheet_back = ColorRect.new()
	sheet_back.color = Color(0,0,0,.6)
	sheet_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet_back.visible = false
	add_child(sheet_back)
	ding = AudioStreamPlayer.new()
	ding.stream = chime()
	ding.volume_db = -20.
	add_child(ding)
	add_child(hum)
	HareStoryRetro.of(self)

func label(points: int,side: HorizontalAlignment,home: Node = self) -> Label:
	var made := Label.new()
	made.add_theme_font_override("font",HareFonts.of(HareFonts.GOTHIC))
	made.add_theme_font_size_override("font_size",points)
	made.add_theme_color_override("font_color",CREAM)
	made.add_theme_color_override("font_shadow_color",Color(0,0,0,.8))
	made.horizontal_alignment = side
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home.add_child(made)
	return made

## 할 일이 바뀔 때 나는 짧은 두 음
static func chime() -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(22050)
	for i in 11025:
		var t := i/22050.
		var v := sin(TAU*(660. if t<.11 else 880.)*t)*exp(-(t if t<.11 else t-.11)*14.)*.5
		data.encode_s16(i*2,int(v*32000.))
	var made := AudioStreamWAV.new()
	made.format = AudioStreamWAV.FORMAT_16_BITS
	made.mix_rate = 22050
	made.data = data
	return made

# --- 장면이 부르는 것 ---

func say(text: String,seconds := 0.,who := "") -> void:
	queue.append([text,seconds if seconds>0. else 1.3+text.length()*.085,who])

## 자막이 다 끝날 때까지 기다린다.
func quiet() -> void:
	while speaking>0. or not queue.is_empty():
		await get_tree().process_frame

func hush() -> void:
	queue.clear()
	speaking = 0.
	talk.text = ""
	hum.hush()

func ask(text: String,answers: Array) -> int:
	await quiet()
	open_panel(text,answers)
	asking = true
	var which: int = await answered
	asking = false
	close_panel()
	return which

## 검은 화면에 글자. 나타났다 사라질 때까지 기다린다.
func card(text: String,seconds := 2.4) -> void:
	await dark(.5,text)
	await get_tree().create_timer(seconds,true).timeout
	await light(.7)

## 검게 덮고 그대로 둔다. 그동안 장면을 바꿔 놓고 light() 로 걷는다.
func dark(seconds := .5,text := "") -> void:
	veil_words.text = text
	veil.visible = true
	var from := veil.modulate.a if veil.modulate.a<1. else 0.
	veil.modulate.a = from
	var move := create_tween()
	move.tween_property(veil,"modulate:a",1.,maxf(.01,seconds))
	await move.finished

func light(seconds := .7) -> void:
	var move := create_tween()
	move.tween_property(veil,"modulate:a",0.,maxf(.01,seconds))
	await move.finished
	veil.visible = false

# --- 문서와 주머니 ---

## 주운 것을 펴 보이고 주머니에 넣는다. 덮을 때까지 기다린다. look 은 paper(종이), note(손글씨), thing(물건)
func found(id: String,name_: String,text: String,look := "paper") -> void:
	var fresh := not HareStoryBag.has(id)
	HareStoryBag.put(id,name_,text,look)
	await show_sheet(name_,text,look,"주머니에 넣었다  ·  Tab 으로 다시 보기" if fresh else "")

## 가져가지 않고 읽기만 하는 것
func read_sheet(name_: String,text: String,look := "paper") -> void:
	await show_sheet(name_,text,look,"")

func show_sheet(name_: String,text: String,look: String,foot: String) -> void:
	lay_sheet(name_,text,look,foot)
	await shut

func lay_sheet(name_: String,text: String,look: String,foot: String) -> void:
	if sheet_back.get_child_count()>0:
		for one in sheet_back.get_children():
			sheet_back.remove_child(one)
			one.queue_free()
	var ink := Color(.13,.12,.11)
	var skin := StyleBoxFlat.new()
	skin.bg_color = {"note":Color(.86,.82,.70),"thing":Color(.07,.07,.08,.96)}.get(look,Color(.84,.84,.80))
	skin.set_content_margin_all(34)
	skin.set_expand_margin_all(0)
	skin.border_color = ACCENT if look=="thing" else Color(0,0,0,.35)
	skin.border_width_bottom = 5
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel",skin)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet_back.add_child(middle)
	middle.add_child(frame)
	var rows := VBoxContainer.new()
	rows.custom_minimum_size = Vector2(580,0)
	rows.add_theme_constant_override("separation",16)
	frame.add_child(rows)
	var font := HareFonts.of(HareFonts.MINCHO if look=="paper" else HareFonts.GOTHIC)
	for row: Array in [[name_,27],[text,20]]:
		var made := Label.new()
		made.text = row[0]
		made.custom_minimum_size.x = 580
		made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		made.add_theme_font_override("font",font)
		made.add_theme_font_size_override("font_size",row[1])
		made.add_theme_constant_override("line_spacing",7)
		made.add_theme_color_override("font_color",CREAM if look=="thing" else ink)
		rows.add_child(made)
	var under := label(16,HORIZONTAL_ALIGNMENT_CENTER,sheet_back)
	under.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	under.offset_top = -48
	under.text = "E  덮기"+("     "+foot if foot!="" else "")
	sheet_back.visible = true
	sheet_since = Engine.get_process_frames()
	get_tree().paused = true

func close_sheet() -> void:
	sheet_back.visible = false
	get_tree().paused = false
	pocket = -1
	shut.emit()

## 주머니를 연다. 좌우로 넘긴다.
func open_pocket(at := -1) -> void:
	var all := HareStoryBag.things
	if all.is_empty():
		say("주머니가 비었다.",1.6)
		return
	pocket = wrapi(all.size()-1 if at==-1 else at,0,all.size())
	var one: Dictionary = all[pocket]
	lay_sheet(one.name,one.text,one.look,"%d / %d     A D  넘기기"%[pocket+1,all.size()])

func sheet_key(key: Key) -> void:
	if Engine.get_process_frames()-sheet_since<15:
		return
	if pocket>=0 and key in [KEY_A,KEY_LEFT]:
		open_pocket(wrapi(pocket-1,0,HareStoryBag.things.size()))
	elif pocket>=0 and key in [KEY_D,KEY_RIGHT]:
		open_pocket(wrapi(pocket+1,0,HareStoryBag.things.size()))
	elif key in [KEY_E,KEY_TAB,KEY_ESCAPE,KEY_ENTER,KEY_SPACE]:
		close_sheet()

# --- 선택지와 메뉴 ---

func open_panel(text: String,answers: Array) -> void:
	was_mouse = Input.mouse_mode if not paused_by_me else was_mouse
	paused_by_me = true
	get_tree().paused = true
	question.text = text
	for one in choices:
		one.queue_free()
	choices.clear()
	for i in answers.size():
		var made := button("%d   %s"%[i+1,answers[i]])
		made.pressed.connect(pick.bind(i))
		panel.add_child(made)
		choices.append(made)
	panel_back.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	choices[0].grab_focus.call_deferred()

static func button(text: String) -> Button:
	var made := Button.new()
	made.text = text
	made.alignment = HORIZONTAL_ALIGNMENT_LEFT
	made.custom_minimum_size = Vector2(460,46)
	made.add_theme_font_override("font",HareFonts.of(HareFonts.GOTHIC))
	made.add_theme_font_size_override("font_size",20)
	made.add_theme_color_override("font_color",CREAM)
	for state: String in ["normal","hover","pressed","focus"]:
		var skin := StyleBoxFlat.new()
		skin.bg_color = Color(.10,.10,.12,.92) if state=="normal" else Color(.24,.20,.12,.95)
		skin.set_content_margin_all(10)
		skin.content_margin_left = 18
		if state!="normal":
			skin.border_color = ACCENT
			skin.border_width_left = 4
		made.add_theme_stylebox_override(state,skin)
	return made

func close_panel() -> void:
	panel_back.visible = false
	paused_by_me = false
	get_tree().paused = false
	Input.mouse_mode = was_mouse

func pick(which: int) -> void:
	if not panel_back.visible:
		return
	if asking:
		answered.emit(which)
		return
	var what: String = choices[which].get_meta("what")
	close_panel()
	if what=="skip":
		scene.call("skip")
		stuck = 0.
	elif what=="quit":
		get_tree().quit()
	elif what!="":
		menu_picked.emit(what)

func open_menu() -> void:
	var rows := ["계속하기"]
	var kinds := [""]
	if can_skip():
		rows.append("이 대목 건너뛰기")
		kinds.append("skip")
	for one in extra:
		rows.append(one)
		kinds.append(one)
	rows.append("끝내기")
	kinds.append("quit")
	open_panel("잠깐 멈춤",rows)
	for i in rows.size():
		choices[i].set_meta("what",kinds[i])

func can_skip() -> bool:
	return is_instance_valid(scene) and scene.has_method("skip")

func _input(event: InputEvent) -> void:
	var down: bool = event is InputEventKey and event.pressed and not event.echo
	if sheet_back.visible:
		if down or event is InputEventMouseButton and event.pressed:
			get_viewport().set_input_as_handled()
			sheet_key(event.physical_keycode if down else KEY_E)
		return
	if panel_back.visible:
		if down and event.physical_keycode>=KEY_1 and event.physical_keycode<KEY_1+choices.size():
			get_viewport().set_input_as_handled()
			pick(event.physical_keycode-KEY_1)
		elif down and event.physical_keycode==KEY_ESCAPE and not asking:
			get_viewport().set_input_as_handled()
			close_panel()
		return
	if (down and event.physical_keycode==KEY_ESCAPE or event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_START) and is_instance_valid(scene) and not get_tree().paused:
		was_mouse = Input.mouse_mode
		get_viewport().set_input_as_handled()
		open_menu()
	elif down and event.physical_keycode==KEY_TAB and is_instance_valid(scene) and scene.get("body")!=null and not get_tree().paused:
		get_viewport().set_input_as_handled()
		open_pocket()
	elif event is InputEventMouseButton and event.pressed and speaking>.0 and speaking_for>.35:
		speaking = 0.
		hum.hush()

# --- 매 순간 ---
var speaking_for := 0.
var typing := 0.

func _process(dt: float) -> void:
	if get_tree().paused:
		return
	talk_on(dt)
	var now := ""
	var at := Vector3.INF
	if is_instance_valid(scene):
		var said: Variant = scene.get("goal")
		now = said if said is String else ""
		var there: Variant = scene.get("beacon")
		at = there if there is Vector3 else Vector3.INF
		var because: Variant = scene.get("why")
		why.text = because if because is String else ""
		why.visible = why.text!=""
	if now!=goal:
		goal = now
		stuck = 0.
		task.text = goal
		task_box.reset_size()
		task_box.visible = goal!=""
		if goal!="":
			ding.play()
			task_box.position.x = -60
			task_box.modulate.a = 0.
			var move := create_tween().set_parallel()
			move.tween_property(task_box,"position:x",26.,.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
			move.tween_property(task_box,"modulate:a",1.,.3)
	task_box.visible = goal!="" and not veil.visible
	point_to(at)
	skip_on(dt)

func talk_on(dt: float) -> void:
	if speaking>0.:
		speaking -= dt
		speaking_for += dt
	if speaking<=0.:
		if queue.is_empty():
			talk.text = ""
		else:
			var row: Array = queue.pop_front()
			speaking = row[1]
			speaking_for = 0.
			var who := "[color=#f5c75c]%s[/color]   "%row[2] if row[2]!="" else ""
			talk.text = "[center][bgcolor=#0000008c] %s%s [/bgcolor][/center]"%[who,row[0]]
			# 소리가 나는 동안 글자가 한 자씩 나온다. 혼잣말(이름 없음)은 소리 없이 바로 보인다.
			typing = minf(row[1]*.75,row[0].length()*.075) if row[2]!="" else 0.
			if typing>0.:
				hum.talk(row[0],row[2],typing)
	talk.visible_ratio = clampf(speaking_for/typing,0.,1.) if typing>0. else 1.

func point_to(at: Vector3) -> void:
	var eye := get_viewport().get_camera_3d()
	# 눈높이와 같은 면에 있는 자리는 화면으로 옮길 수 없어(0 으로 나눔) 그 순간은 감춘다.
	mark.visible = at.is_finite() and eye!=null and not veil.visible and absf((eye.global_transform.affine_inverse()*at).z)>.01
	if not mark.visible:
		return
	var far := eye.global_position.distance_to(at)
	var view := get_viewport().get_visible_rect().size
	var spot := eye.unproject_position(at)
	# 뒤에 있으면 가까운 쪽 가장자리에 붙인다.
	if eye.is_position_behind(at):
		spot = Vector2(26. if (eye.global_transform.affine_inverse()*at).x<0. else view.x-26.,view.y*.5)
	spot = spot.clamp(Vector2(40,70),view-Vector2(40,150))
	mark.text = "◆" if far<2.5 else "◆\n%dm"%roundi(far)
	mark.position = spot-Vector2(60,14)
	mark.modulate.a = clampf((far-1.)/1.2,0.,.85)

## 장면이 patience 를 적어 두면 그만큼 기다렸다가 권한다.
func limit() -> float:
	var own: Variant = scene.get("patience")
	return float(own) if own!=null else STUCK

func skip_on(dt: float) -> void:
	# 할 일을 감춘 채 읽게 하는 화면은 장면이 reading 을 켜 둔다.
	var able: bool = can_skip() and (goal!="" or scene.get("reading")==true)
	stuck = stuck+dt if able else 0.
	var press: bool = able and (Input.is_physical_key_pressed(KEY_ENTER) or Input.is_joy_button_pressed(0,JOY_BUTTON_BACK))
	holding = holding+dt if press else 0.
	tip.text = "막혔으면 Enter 를 길게 눌러 건너뛰기" if able and (stuck>limit() or press) else ""
	ring.visible = holding>.05
	ring.value = holding/HOLD
	if holding>=HOLD:
		holding = -1.5
		stuck = 0.
		scene.call("skip")
