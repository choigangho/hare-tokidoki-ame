class_name HareStory extends Node
## 새 게임을 처음부터 끝까지 잇는다. 순서는 LIST 하나이고, 장면이 finished 를 내면 다음으로 넘기며 저장한다.
##     godot --path game res://story/flow/Story.tscn
##     ... -- --from daily      그 장면부터(저장은 건드리지 않는다)
##     ... -- --tour            장면마다 켜 보고 약속(finished)을 지키는지만 본다. --from 이름 이면 그것만, --snap 폴더 면 그림도 남긴다
##     ... -- --rush            건너뛰기(Enter)와 1번 답만 눌러 끝까지 간다. 이음새와 건너뛰기가 막히지 않는지 본다. --from 과 함께 쓸 수 있다
##     ... -- --walk            정해 둔 키를 눌러 처음부터 끝까지 걷는다(tests/StoryWalk.gd)
const SAVE := "user://story.json"
## [이름, 고르는 화면의 글, 장면, part, 파일이 없을 때 대신 보일 글]
const LIST := [
	["strike","1  산길","res://story/scenes/strike/Strike.tscn","",""],
	["drive","2  터널","res://story/scenes/drive/Drive.tscn","",""],
	["dawn","3  새벽 산","res://story/mountain/Dawn.tscn","",""],
	["home","4  집","res://story/scenes/home/Home.tscn","","집에 돌아와 손을 씻었다."],
	["daily","5  회사","res://story/daily/Daily.tscn","","회사에 갔다. 이상하게 일이 잘 풀렸다."],
	["family","6  휴가","res://story/scenes/family/Family.tscn","","휴가를 받아 가족과 리조트로 갔다. 아는 길이었다."],
	["day","7  리조트","res://story/resort/tale/Tale.tscn","day","가족은 리조트에서 놀고, 나는 혼자 산으로 갔다."],
	["again","8  다시 산","res://story/again/Again.tscn","","아내에게서 전화가 왔다. 애가 없어졌다."],
	["lost","9  놀이방","res://story/resort/tale/Tale.tscn","lost","놀이방 통로로 기어 들어갔다."],
	["below","10  아래","res://story/below/Below.tscn","","아래에 마을이 있었다."],
	["shrine","11  신사","res://story/scenes/shrine/Shrine.tscn","","숨어서 다 보았다."],
	["dig","12  흙","res://story/below/Dig.tscn","","사람들이 떠난 뒤 손으로 팠다."],
	["buried","13  끝","res://story/scenes/buried/Buried.tscn","","끝"]]
var tell := HareStoryTell.new()
var scene: Node
var at := -1
## 다음 장면에 넘길 말(예: 지하로 들어간 길)
var how := ""
var saves := true
var changing := false
var kept := ""
var cover: Control
## 걸어 보는 도구(tests/BodyPlay.gd)가 지금 장면의 것을 읽는다.
var body: HareBody:
	get: return scene.get("body") as HareBody if is_instance_valid(scene) else null
var guide: Object:
	get: return scene.get("guide") if is_instance_valid(scene) else null

func mark(what: String) -> Vector3:
	return scene.call("mark",what)

func _ready() -> void:
	add_child(tell)
	tell.extra = ["이 장면 처음부터","화면 거칠기 바꾸기","첫 화면으로"]
	tell.menu_picked.connect(chosen)
	var kept_all := read()
	HareStoryRetro.lines = int(kept_all.get("lines",300))
	HareStoryRetro.of(self).fit()
	var words := OS.get_cmdline_user_args()
	if "--tour" in words:
		saves = false
		tour(words)
	elif "--rush" in words:
		saves = false
		rush()
		go(find(words[words.find("--from")+1]) if "--from" in words else 0)
	elif "--walk" in words:
		saves = false
		go(find(words[words.find("--from")+1]) if "--from" in words else 0)
	elif "--from" in words:
		saves = false
		go(find(words[words.find("--from")+1]))
	else:
		front()

static func find(name_: String) -> int:
	for i in LIST.size():
		if LIST[i][0]==name_:
			return i
	return 0

static func read() -> Dictionary:
	var found: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE)) if FileAccess.file_exists(SAVE) else null
	return found if found is Dictionary else {}

func write(more: Dictionary) -> void:
	if not saves:
		return
	var all := read()
	all.merge(more,true)
	var file := FileAccess.open(SAVE,FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(all))

# --- 첫 화면 ---

func front() -> void:
	drop()
	at = -1
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	cover = ColorRect.new()
	(cover as ColorRect).color = Color(.025,.027,.032)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cover)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation",8)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.add_child(middle)
	middle.add_child(rows)
	var title := tell.label(46,HORIZONTAL_ALIGNMENT_LEFT,rows)
	title.add_theme_font_override("font",HareFonts.of(HareFonts.MINCHO))
	title.text = "제목 미정"
	var under := tell.label(16,HORIZONTAL_ALIGNMENT_LEFT,rows)
	under.text = "소리를 켜고 하세요.\n"
	var all := read()
	var last: int = find(all.get("at",""))
	var first: Button
	if all.has("at"):
		first = row(rows,"이어하기   "+str(LIST[last][1]).substr(2).strip_edges(),func() -> void: go(last,all.get("checkpoint",""),all.get("how","")))
	var fresh := row(rows,"처음부터",func() -> void: start())
	row(rows,"장면 고르기",func() -> void: chapters(rows))
	row(rows,"끝내기",func() -> void: get_tree().quit())
	(first if first else fresh).grab_focus.call_deferred()

## 새로 시작하면 주머니를 비운다. 본 끝은 남긴다.
func start() -> void:
	HareStoryBag.load_(null)
	write({"bags":{}})
	go(0,"","",true)

func row(home: Node,text: String,act: Callable) -> Button:
	var made := HareStoryTell.button(text)
	made.pressed.connect(act)
	home.add_child(made)
	return made

func chapters(rows: Node) -> void:
	for one in rows.get_children():
		one.queue_free()
	var grid := GridContainer.new()
	grid.columns = 2
	rows.add_child(grid)
	for i in LIST.size():
		row(grid,LIST[i][1],func() -> void: go(i))
	row(grid,"뒤로",front)

func chosen(what: String) -> void:
	if what=="첫 화면으로":
		front()
	elif what=="이 장면 처음부터":
		go(at)
	elif what=="화면 거칠기 바꾸기":
		HareStoryRetro.lines = {300:220,220:420}.get(HareStoryRetro.lines,300)
		HareStoryRetro.of(self).fit()
		write({"lines":HareStoryRetro.lines})

# --- 넘기기 ---

func drop() -> void:
	if is_instance_valid(cover):
		cover.queue_free()
	cover = null
	tell.scene = null
	tell.hush()
	if is_instance_valid(scene):
		scene.queue_free()
	scene = null

## fresh 는 앞 장면을 마치고 넘어온 것. 아니면 저장된 때의 주머니로 되돌린다.
func go(to: int,checkpoint := "",with := "",fresh := false) -> void:
	if changing:
		return
	changing = true
	at = to
	how = with
	if testing():
		print("[이어 하기] %.0f초 %s %s"%[Time.get_ticks_msec()/1000.,LIST[at][0],how])
		var words := OS.get_cmdline_user_args()
		if "--until" in words and words[words.find("--until")+1]==LIST[at][0]:
			print("[이어 하기] 여기까지")
			get_tree().quit()
			return
	kept = checkpoint
	# 장면마다 들어설 때의 주머니를 남겨, 장면을 골라 들어가도 그때 가지고 있던 것 그대로 시작한다.
	var bags: Dictionary = read().get("bags",{})
	if fresh:
		bags[LIST[at][0]] = HareStoryBag.save()
	else:
		HareStoryBag.load_(bags.get(LIST[at][0]+":"+checkpoint,bags.get(LIST[at][0])))
	write({"at":LIST[at][0],"checkpoint":checkpoint,"how":how,"bags":bags})
	await tell.dark(.4)
	drop()
	tell.veil_words.text = ""
	# 앞 장면이 다 비워진 다음에 불러온다(램 8GB).
	for i in 4:
		await get_tree().process_frame
	var spec: Array = LIST[at]
	if not ResourceLoader.exists(spec[2]):
		await tell.light(.01)
		await tell.card(spec[4],2.6)
		changing = false
		next(how)
		return
	scene = (load(spec[2]) as PackedScene).instantiate()
	for pair: Array in [["part",how if how!="" and spec[3]=="" else spec[3]],["checkpoint",checkpoint]]:
		if pair[1]!="" and scene.get(pair[0])!=null:
			scene.set(pair[0],pair[1])
	scene.connect("finished",next)
	add_child(scene)
	tell.scene = scene
	for i in 3:
		await get_tree().process_frame
	tell.light(.8)
	changing = false
	pilot()

func next(said := "") -> void:
	if changing:
		return
	if at+1>=LIST.size():
		if testing():
			print("[이어 하기] 끝까지 감 · %.0f초"%(Time.get_ticks_msec()/1000.))
			get_tree().quit()
			return
		write({"done":true,"at":LIST[0][0],"checkpoint":""})
		# 숨소리가 끊긴 뒤의 고요를 그대로 둔다.
		changing = true
		await tell.dark(.01)
		drop()
		tell.veil_words.text = ""
		await get_tree().create_timer(3.).timeout
		changing = false
		front()
		tell.light(1.)
		return
	go(at+1,"",said,true)

func _process(_dt: float) -> void:
	if is_instance_valid(scene) and not changing:
		var now: Variant = scene.get("checkpoint")
		if now is String and now!=kept:
			kept = now
			var bags: Dictionary = read().get("bags",{})
			bags[LIST[at][0]+":"+kept] = HareStoryBag.save()
			write({"checkpoint":kept,"bags":bags})

# 장면마다 켜서 3초 두고, finished 를 대신 내서 다음으로 넘긴다.
func tour(words: PackedStringArray) -> void:
	var bad := 0
	var only := words[words.find("--from")+1] if "--from" in words else ""
	for i in LIST.size():
		if only!="" and LIST[i][0]!=only:
			continue
		var spec: Array = LIST[i]
		if not ResourceLoader.exists(spec[2]):
			print("[tour] %s 아직 없음"%spec[0])
			continue
		drop()
		await get_tree().process_frame
		var since := Time.get_ticks_msec()
		scene = (load(spec[2]) as PackedScene).instantiate()
		if spec[3]!="" and scene.get("part")!=null:
			scene.set("part",spec[3])
		add_child(scene)
		tell.scene = scene
		var good := scene.has_signal("finished")
		bad += int(not good)
		await get_tree().create_timer(3.).timeout
		if "--snap" in words:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(words[words.find("--snap")+1].path_join(spec[0]+".png"))
		print("[tour] %s %s · 켜는 데 %.1f초 · 할 일 '%s' · 건너뛰기 %s · 램 %dMB"%[spec[0],"됨" if good else "finished 없음",(Time.get_ticks_msec()-since)/1000.-3.,tell.goal,tell.can_skip(),OS.get_static_memory_usage()/1048576])
	drop()
	print("[tour] 문제 %d"%bad)
	get_tree().quit(bad)

static func press(key: Key,down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)

func rush() -> void:
	var said := ""
	while true:
		for row: Array in [[KEY_ENTER,1.2],[KEY_1,.05],[KEY_E,.05]]:
			press(row[0],true)
			await get_tree().create_timer(row[1],true).timeout
			press(row[0],false)
			await get_tree().create_timer(.1,true).timeout
		if tell.goal!=said:
			said = tell.goal
			print("[rush]      할 일: ",said)

static func testing() -> bool:
	var words := OS.get_cmdline_user_args()
	return "--rush" in words or "--walk" in words

func pilot() -> void:
	var words := OS.get_cmdline_user_args()
	if not "--walk" in words:
		return
	var name_: String = LIST[at][0]
	# 리조트는 할 일을 보고 스스로 길을 고르는 도구가 이미 있다.
	var tale := name_ in ["day","lost"]
	var keys: Node = load("res://story/resort/tale/Pilot.gd" if tale else "res://tests/StoryWalk.gd").new()
	keys.set("yard",scene)
	if not tale:
		keys.set("name_",name_)
	scene.add_child(keys)
