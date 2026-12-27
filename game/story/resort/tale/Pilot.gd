extends "res://tests/BodyPlay.gd"
## 이야기를 키만으로 처음부터 끝까지 해 보는 도구. 할 일(goal)이 바뀔 때마다 아래 길을 따라 걷는다.
## 실행: godot --headless --path game --fixed-fps 60 res://story/resort/tale/Tale.tscn -- --part day --tour 폴더 [--pick 2] [--fast] [--leap]
##   --fast 장면을 Enter 로 건너뛴다, --leap 할 일도 막힌 셈 치고 건너뛴다. 화면이 있으면 카메라가 바뀔 때마다 찍는다.
const DOWN := "go:15,-11.8 go:16.5,-13 go:16.5,-19.9 go:14.9,-19.9 go:14.9,-12.6 go:15,-6.6"
const WAYS := {
	"안내대에서":"go:0,-19.6 go:-4,-17.4 go:-11,-16.4,.5 E:.1","아들을 따라":"go:4.6,-6.8 go:3.6,-8.4 go:3.4,-9","놀이방에서 아들":"go:-.6,-13 crouch go:-.6,-15.5 go:-1.8,-15.48 go:-3,-15.48 go:-4.2,-15.48 go:-5.4,-15.48 go:-6.4,-15.6",
	"차로":"go:0,-9.6 go:2.8,-12 go:.6,-16 go:0,-20 go:0,-25 go:-3.2,-26.2,.4 wait:.3 E:.1",
	"아내에게":"go:0,-23 go:0,-19.6 go:-4,-17.4 go:-9.4,-15.6","CCTV":"go:-17.4,-11.2,.4 wait:.2 E:.1","아들이 놀이방에 들어간":"D:1.75 wait:.2 E:.1","아들이 나온":"D:16",
	"더 위에 숨은":"go:-5.4,-15.6 go:-4.2,-15.6 go:-4.2,-16.68 wait:.2 Space:.1 wait:.5 Space:.1 wait:1.6 go:-4.2,-17.88 go:-3,-17.88 go:-1.8,-17.88 go:-.7,-17.88 lie wait:.5 go:.1,-17.88 go:.95,-18.2 go:1.3,-19.08 go:.95,-19.95 go:.1,-20.28",
	"아들이 처음 숨":"go:3.6,-8.4 go:-.6,-11.7 go:-.6,-13 crouch go:-.6,-15.5 go:-1.8,-15.48 go:-3,-15.48 go:-4.2,-15.6 go:-5.4,-15.6 go:-6.3,-15.7",
	"두 번째로 숨었던 자리로":"go:-5.4,-15.6 go:-4.2,-15.6 go:-4.2,-16.68 wait:.2 Space:.1 wait:.5 Space:.1 wait:1.6 go:-4.2,-17.88",
	"두 번째로 숨었던 자리를":"go:-3,-17.88 go:-1.8,-17.88 go:-.7,-17.88 lie wait:.5 go:.1,-17.88 go:.95,-18.2 go:1.3,-19.08 go:.95,-19.95 go:.1,-20.28 go:-.6,-20.28",
	"‘맨 밑":"crouch go:-1.8,-20.3 go:-2.9,-20.28 lie wait:.3 go:-4.4,-20.28 go:-5.5,-20.25 go:-6.4,-20.28",
	"맨 밑으로":"go:-6.6,-20.28 go:-6.6,-19.05 wait:.8 lie wait:.3 go:-6.6,-20.28 go:-5.5,-20.28 go:-4.4,-20.28 go:-4.2,-19.08 go:-3,-19.08 wait:1",
	"아이가 말한":"go:-3,-20.28 go:-4.2,-20.28 go:-4.2,-19.08 go:-5.4,-19.08 go:-6.6,-19.08","통을 따라":"go:-6.6,-20.1 lie wait:.5 go:-6.6,-21.7 go:-6.25,-22.9 go:-5.4,-24.3 go:-4.2,-25.7 go:-2.6,-26.2 go:-1.2,-27.2 go:-.5,-28.8 go:-.6,-29.6",
	"전화를":"wait:.5 E:.1","아내를 찾":"go:9,-11.4 go:2.8,-10.6 go:-3,-10.4 go:-7.6,-13,.4 wait:.2 E:.1","연락을":"wait:1 E:.1","놀이방으로 가 본다":"go:29.35,-7.4 go:29.35,-9.6,.4 wait:.2 E:.1",
	"놀이방으로 간다":"go:4,-6.8 go:3.6,-8.4 go:3.6,-9.2","통로 끝":"go:-6.6,-21.7 go:-6.25,-22.9 go:-5.4,-24.3 go:-4.2,-25.7 go:-2.6,-26.2 go:-1.2,-27.2 go:-.5,-28.8 go:-.6,-30.6 go:-1.5,-32.2 go:-2.9,-33.5 go:-4.4,-34.4",
	"직원 전용 층":"go:13.4,-6.5 "+"go:15,-6.6 go:15,-11.8 go:16.5,-13 go:16.5,-19.9 go:14.9,-19.9 go:14.9,-12.6 go:15,-6.7","직원 층을":"go:12.4,-6.8 go:-5.6,-6.8","복도 끝":"go:-12.8,-6.8 go:-12.8,-18.8,.4 wait:.2 E:.1",
}
var last_goal := ""
var last_shot := {}
var snap_in := 0
var fast := false
var leaping := false
var pick := "1"
var quiet := 0
var tried := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -100
	yard.body.led = true
	var words := OS.get_cmdline_user_args()
	folder = words[words.find("--tour")+1] if "--tour" in words else "user://"
	fast = "--fast" in words
	leaping = "--leap" in words
	if "--pick" in words:
		pick = words[words.find("--pick")+1]
	busy = true
	film = true
	if DisplayServer.get_name()!="headless":
		drawing(false)
	yard.finished.connect(func(how: String) -> void:
		print("[tour] 끝: ",how," 걸린 때 %.0f초" % yard.clock)
		# 이어진 이야기 안에서는 다음 장면으로 넘어간다.
		if get_tree().current_scene==yard:
			get_tree().quit())

func say(line: String) -> void:
	print(line)

func _process(_dt: float) -> void:
	pass

func _physics_process(dt: float) -> void:
	quiet += 1
	if snap_in>0:
		snap_in -= 1
		if snap_in==0:
			snap()
	if yard.goal!=last_goal:
		last_goal = yard.goal
		quiet = 0
		tried = 0
		print("[%.1f] 할 일: %s" % [yard.clock,last_goal])
		stop_all()
		if last_goal!="":
			snap_in = 40
			if leaping:
				quiet = -40
			else:
				give()
	if leaping and last_goal!="" and quiet==0:
		yard.skip()
		quiet = -150
	if yard.filming:
		if yard.shot_now!=last_shot:
			last_shot = yard.shot_now
			snap_in = 35
		if fast and frame%60==0:
			key("Enter",true)
		elif fast and frame%60==50:
			key("Enter",false)
		if last_goal=="":
			frame += 1
			if frame%60==30:
				key(pick,true)
			elif frame%60==33:
				key(pick,false)
			return
	if queue.is_empty() and left==0 and target==Vector2.INF and not leaping:
		frame += 1
		if last_goal!="" and quiet>60*9:
			quiet = 0
			tried += 1
			print("[tour] 막힘? ",last_goal," ",report())
			if tried>2:
				print("[tour] 포기")
				get_tree().quit(1)
			give()
		return
	if leaping:
		frame += 1
		return
	super(dt)

func stop_all() -> void:
	queue.clear()
	left = 0
	target = Vector2.INF
	held_now = ""
	drag = Vector2.ZERO
	for one: String in holding.keys():
		key(one,false)

func give() -> void:
	for start: String in WAYS:
		if last_goal.begins_with(start):
			for word: String in WAYS[start].split(" ",false):
				queue.append(word)
			queue.append("wait:.1")
			return

func run(word: String) -> void:
	quiet = 0
	# 지금 자세를 보고 필요할 때만 누른다. 같은 키를 또 누르면 거꾸로 일어난다.
	if word in ["crouch","lie"]:
		var want := HareBody.Pose.CROUCH if word=="crouch" else HareBody.Pose.LIE
		if yard.body.pose==want:
			return
		word = "C:.1" if word=="crouch" else "Z:.1"
	super(word)
