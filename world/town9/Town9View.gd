extends Node3D
## Walkable block-out of the v9 town plan. Spawns at the station's south exit (start of the school routes).

func _ready() -> void:
	add_child(preload("res://env/Sky.gd").new())
	var town := Town9.new()
	add_child(town)
	var pl: Node3D = preload("res://player/Player.tscn").instantiate()
	add_child(pl)
	Game.set_scene({"era": "2026", "season": "autumn", "hour": 15.5, "weather": "clear"})
	var sp: Array = town.meta.get("spawn", [100.0, 12.0, -53.7])
	pl.place(Vector3(float(sp[0]), Town9.hg(float(sp[0]), float(sp[2])) + 0.6, float(sp[2])), PI)
	if not "--harness" in " ".join(OS.get_cmdline_user_args()):
		UI.hint("WASD 걷기 · Shift 달리기 · 클릭하면 시점 잡기 · Tab 둘러보기 모드 · Esc 마우스 풀기", 8.0)
