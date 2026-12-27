extends Node
## 이어진 이야기를 몇 초마다 한 장씩 남긴다. 사람이 보는 화면(자막과 할 일까지) 그대로다. xvfb 로 켤 때만 쓴다.
## 실행: … res://story/flow/Story.tscn -- --walk --reel 폴더 [--every 초] [--from 이름] [--until 이름]
## words.txt 에는 화면에 나온 글이 차례로 남는다.
var story: Node
var folder := ""
var every := 4.
var clock := 0.
var since := 0.
var shot := 0
var last := ""
var log_: FileAccess
## --only 이름,이름 이면 그 장면만 찍는다. 여럿을 함께 켜서 나눠 찍을 때 쓴다.
var only: PackedStringArray = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000
	var words := OS.get_cmdline_user_args()
	folder = words[words.find("--reel")+1]
	if "--every" in words:
		every = float(words[words.find("--every")+1])
	if "--only" in words:
		only = words[words.find("--only")+1].split(",")
	log_ = FileAccess.open(folder.path_join("words.txt"),FileAccess.WRITE)

func _process(dt: float) -> void:
	# 그 사이에는 3D 를 그리지 않아야 그래픽카드 없는 곳에서 빠르다.
	RenderingServer.render_loop_enabled = false
	get_viewport().disable_3d = true
	clock += dt
	since += dt
	for one: String in [str(story.tell.talk.get_parsed_text()),"[할 일] "+str(story.tell.task.text) if story.tell.task_box.visible else ""]:
		if one.strip_edges()!="" and one!="[할 일] " and not one in last:
			last = (last+one).right(400)
			log_.store_line("%s %04d %s"%[story.LIST[story.at][0] if story.at>=0 else "",int(clock),one.replace("\n"," / ")])
			log_.flush()
	if since<every:
		return
	since = 0.
	if not only.is_empty() and not str(story.LIST[story.at][0]) in only:
		return
	get_viewport().disable_3d = false
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg(folder.path_join("%04d_%s_%04d.jpg"%[shot,story.LIST[story.at][0] if story.at>=0 else "",int(clock)]),.8)
	shot += 1
