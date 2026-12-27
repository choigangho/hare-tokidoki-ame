extends "res://tests/BodyPlay.gd"
## 이야기를 키만으로 처음부터 끝까지 해 보는 도구. 할 일(goal)이 바뀔 때마다 아래 길을 따라 걷는다.
## 실행: godot --headless --path game --fixed-fps 60 res://story/resort/tale/Tale.tscn -- --part day --tour 폴더 [--pick 2] [--fast] [--leap] [--way basement|flee]
##   --fast 장면을 Enter 로 건너뛴다, --leap 할 일도 막힌 셈 치고 건너뛴다. 화면이 있으면 카메라가 바뀔 때마다 찍는다.
const DOWN := "go:15.,-11.8 go:16.5,-13 go:16.5,-19.9 go:14.9,-19.9 go:14.9,-12.6 go:15,-6.6"
const WAYS := {
	"안내대에서":"go:0,-19.6 go:-4,-17.4 go:-11,-16.4,.5 aim:-12;1;-16.4 E:.1","아들을 따라":"go:4.6,-6.8 go:3.6,-8.4 go:3.4,-9",
	"놀이방에서 아들":"go:-.6,-13 crouch go:-.6,-15.5 go:-1.8,-15.48 go:-3,-15.48 go:-4.2,-15.48 go:-5.4,-15.48 go:-6.4,-15.6",
	"더 위에 숨은":"go:-5.4,-15.6 go:-4.2,-15.6 go:-3.,-16.68 go:-4.6,-16.68 go:-5.4,-16.7 go:-4.2,-17.88 go:-3,-17.88 go:-1.8,-17.88 go:-.7,-17.88 lie wait:.5 go:.1,-17.88 go:.95,-18.2 go:1.3,-19.08 go:.95,-19.95 go:.1,-20.28",
	"차로":"go:0,-9.6 go:2.8,-12 go:.6,-16 go:0,-20 go:0,-25 go:-3.2,-26.2,.4 aim:-3.4;1;-28.2 E:.1",
	"아내에게":"go:0,-23 go:0,-19.6 go:-1.4,-14.6 go:-2.6,-15.2","CCTV":"go:-17.4,-11.2,.4 aim:-19.6;1.2;-11 E:.1",
	"놀이방으로 간다":"go:4,-6.8 go:3.6,-8.4 go:3.6,-9.2","전화를":"wait:.5 E:.1",
	"정원에서":"go:-15.6,10 go:-17.6,13.4 go:-17.9,16.2","수영장으로":"go:-17.9,13.6 aim:-19.6;-4.8;12.5 E:.1 wait:3 go:-15.6,10.2 go:-12.2,10.4",
	"하루를 받아":"go:.9,18.2 aim:1;-4.2;20.7 E:.1 wait:.5 snap wait:1 snap wait:3 E:.1 wait:7 E:.1 wait:7 E:.1 wait:5 E:.1","저녁을 담아":"go:11.4,-1.4 aim:12.5;-4.6;-1.9 E:.1 wait:4","가족에게":"go:6,-1.6 go:-3.4,-1.6 go:-5.9,1.9",
	"탬버린":"E:.1 wait:.4 E:.1 wait:.4 E:.1 wait:.4 E:.1 wait:.4 E:.1 wait:.4 E:.1 wait:.4 E:.1 wait:.4 E:.1 wait:.4 E:.1 wait:.4 E:.1 wait:.4 E:.1 wait:.4 E:.1","막대 불꽃에":"wait:1 E:.1","막대 불꽃을":"wait:3 snap wait:6 snap wait:3 snap wait:3 snap wait:2 snap wait:2 snap",
	"침대 밑":"aim:30.5;7.95;-6.7 wait:.3 E:.1","복도":"go:29.35,-8 go:29.35,-11.3 go:47,-11.1,.4 aim:47.4;8.9;-11.4 E:.1","방으로":"go:42,-11.3 snap go:37,-11.3 snap go:33.4,-11.3 wait:.7 snap wait:6 go:29.35,-11.3 go:29.35,-9",
	"하루에게 인형":"go:17.2,-1 go:18.0,1.0 aim:18.7;-4.6;1.2 E:.1","집게를":"wait:.5 D:1.65 W:1.08 E:.1 wait:6",
	"마을 모형":"go:-15,-3.4 go:-17.4,-3.3 aim:-18.05;.83;-4.085 E:.1 wait:.6 aim:-17.63;.83;-4.085 E:.1 wait:.6 aim:-17.21;.83;-4.085 E:.1 wait:.6 aim:-16.79;.83;-4.085 E:.1 wait:.6 aim:-15.95;.83;-4.085 E:.1","벽에 적힌":"go:-18.7,-3.4 aim:-19.7;1.5;-3.4 E:.1",
	"맨 밑":"go:-4.2,-14.2 crouch go:-4.2,-15.4 go:-3.1,-15.48 go:-3,-16.68 go:-4.2,-16.9 go:-4.2,-17.75 lie go:-4.2,-19.08 go:-5.4,-19.08",
	"발을":"wait:1.2 snap E:.1 wait:.3 E:.1 wait:.3 E:.1 wait:.3 E:.1","통으로 도망":"lie go:3.,-19.08 go:1.8,-19.08 go:1.8,-20.28 go:.6,-20.28 go:.6,-19.08 go:-.6,-19.08 go:-1.8,-19.08 go:-1.8,-20.28 go:-3,-20.28 go:-4.2,-20.28 go:-4.2,-19.08 go:-5.4,-19.08 go:-6.6,-19.08 go:-6.6,-20.1 lie wait:.4 go:-6.6,-21.9 go:-6.3,-22.9 go:-5.65,-23.75 go:-4.88,-24.5 go:-3.2,-26.1 go:-1.75,-28. go:-.6,-30.1",
	"놀이방의 통":"aim:30.05;8.25;-3.35 E:.1 wait:.4 aim:29.35;9.3;-6 +Shift go:29.35,-6. go:29.35,-11.3 snap go:20.5,-11.3 -Shift go:18.,-11.3 "+DOWN+" "+DOWN+" "+DOWN+" +Shift go:12,-6.6 snap go:10.4,-6.6 aim:7.;-4.4;-1.6 wait:.5 snap go:4,-6.8 go:3.6,-9 -Shift go:3.3,-14.6 go:3.3,-16.4 Space:.1 wait:.5 W:.5 go:3.6,-18.3 go:3.,-19.08",
}
## --way 이름 을 주면 밤에 관 대신 이리로 간다.
const OTHER := {
	"basement":"go:29.35,-6. go:29.35,-11.3 go:18.,-11.3 "+DOWN+" "+DOWN+" "+DOWN+" "+DOWN+" go:12.4,-6.8 go:4.4,-6.8,.3 aim:4.4;-8.3;-7.86 E:.1 wait:1 E:.1 go:-4.25,-6.7,.3 aim:-4.25;-9;-7.75 E:.1 wait:6 E:.1 go:-12.8,-6.8 go:-12.8,-18.8,.4 aim:-12.8;-8.7;-19.8 E:.1",
	"flee":"aim:30.05;8.25;-3.35 E:.1 wait:.4 go:29.35,-6. go:29.35,-11.3 go:18.,-11.3 "+DOWN+" "+DOWN+" go:15.4,-12 go:10,-12 go:2.6,-16 go:0,-20 go:0,-25.6 aim:0;1;-28 E:.1",
}
var last_goal := ""
var last_shot := {}
var snap_in := 0
var fast := false
var leaping := false
var pick := "1"
var quiet := 0
var page := 0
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
		if is_inside_tree() and get_tree().current_scene==yard:
			get_tree().quit())

func say(line: String) -> void:
	print(line)

func _process(_dt: float) -> void:
	pass

func _physics_process(dt: float) -> void:
	# 펼친 종이는 잠깐 보고 덮는다. 그동안 놀이는 멈춰 있다.
	if yard.tell.sheet_back.visible:
		page += 1
		if page%40==39:
			OS.delay_msec(270)
			key("E",true)
			key("E",false)
		return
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
	var words := OS.get_cmdline_user_args()
	if "--way" in words and last_goal.begins_with("놀이방의 통"):
		for word: String in OTHER[words[words.find("--way")+1]].split(" ",false):
			queue.append(word)
		return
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
