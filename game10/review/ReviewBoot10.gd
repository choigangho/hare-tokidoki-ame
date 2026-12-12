extends Node
## 지적 게임 시작 장면(res://game10/review/Review.tscn). 본편 시작 장면(Main.tscn)을 그대로 띄우고 그 위에 지적 게임만 얹음.
## 실행: godot --path . res://game10/review/Review.tscn   (tools/review/play.sh). 기본 = 새 마을(v11), 옛 마을은 -- --world=v10


func _ready() -> void:
	var old := false
	for a in OS.get_cmdline_user_args():
		if a == "--world=v10": old = true
	if not old: Town10.world = "v11"
	var main := (load("res://game10/Main.tscn") as PackedScene).instantiate()
	add_child(main)
	var rv := Review10.new()
	rv.name = "Review"
	main.add_child(rv)
