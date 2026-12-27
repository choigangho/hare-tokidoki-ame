extends "res://tests/BodyPlay.gd"
## 이어진 이야기(Story.tscn)를 키만으로 걷는 도구. 장면마다 tests/walk/이름.txt 의 명령을 BodyPlay 처럼 누른다.
## 실행: godot --headless --path game --fixed-fps 60 res://story/flow/Story.tscn -- --walk [--from 이름] [--until 이름]
## 명령 파일이 없는 장면(동영상)은 끝날 때까지 기다린다. 오래 안 끝나면 막힌 자리를 적고 1 로 끝낸다.
const PATIENCE := 150.
var name_ := ""
var idle := 0.

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -100
	if yard.get("body") is HareBody:
		(yard.get("body") as HareBody).led = true
	for word in FileAccess.get_file_as_string("res://tests/walk/%s.txt"%name_).replace("\n"," ").split(" ",false):
		queue.append(word)
	busy = not queue.is_empty()

func say(line: String) -> void:
	print("[walk] ",name_,line)

func finish() -> void:
	pass

func snap() -> void:
	say("  %s [%s]"%[report(),yard.guide.hint])

func _process(dt: float) -> void:
	idle = 0. if busy else idle+dt
	if idle>PATIENCE:
		say(" 막힘")
		get_tree().quit(1)

func _exit_tree() -> void:
	for one: String in holding.keys():
		key(one,false)
