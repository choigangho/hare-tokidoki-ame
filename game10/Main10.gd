extends Node3D
## v10 시작 장면(res://game10/Main.tscn). 마을 → 플레이어 → 감독 순서로 세움.
## 손으로 고친 자리(Overrides.tscn)는 Town10 이 마지막에 얹음.
## 명령줄(시험): godot --path . -- --chapter=2 --auto --quality=0 --tour="x,y,z,yaw,pitch;..." --tour-out=/tmp/tour

var town: Town10
var player: Player10
var director: Director10


func _ready() -> void:
	Input10.setup()
	Input10.load_bindings()
	Input10.auto_glyphs(get_tree())
	Input.joy_connection_changed.connect(func(_id: int, _on: bool) -> void: Input10.auto_glyphs(get_tree()))
	var cfg := ConfigFile.new()                     # 언어: settings.cfg [game] lang(UI 설정 화면), 없으면 한국어
	cfg.load("user://settings.cfg")
	TranslationServer.set_locale(String(cfg.get_value("game", "lang", "ko")))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lang="): TranslationServer.set_locale(a.substr(7))     # 시험: --lang=ja
	Steam10.init()
	director = Director10.new()      # 하늘·빛·비가 먼저 있어야 마을 그림자가 맞음
	director.name = "Director"
	add_child(director)
	var pace := Pace10.new()
	pace.name = "Pace"
	add_child(pace)
	town = Town10.new()
	town.name = "Town"
	add_child(town)
	player = Player10.new()
	player.name = "Player"
	add_child(player)
	var snd := Sound10.new()
	snd.name = "Sound"
	add_child(snd)
	var hud_layer := CanvasLayer.new()
	hud_layer.name = "Hud"
	hud_layer.layer = 5
	add_child(hud_layer)
	hud_layer.add_child(Hud10.new())
	add_child(Mark10.new())             # 개발판: F9 = 걸으며 검수 표시(자리·사진 → review_marks/)
	# UI 스레드 화면(시작·멈춤·설정·카메라)이 있으면 얹음
	if ResourceLoader.exists("res://game10/ui/Ui10.tscn"):
		add_child((load("res://game10/ui/Ui10.tscn") as PackedScene).instantiate())
	player.frozen = true
	await town.build()
	director.begin()
