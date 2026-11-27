extends Node3D
## Valley + railway test view. Use --pos/--yaw/--pitch and --rail_t to frame shots.

func _ready() -> void:
	add_child(preload("res://env/Sky.gd").new())
	add_child(Terrain.new())
	add_child(Railway.new())
	add_child(Forest.new())
	add_child(Station.new())
	add_child(Plaza.new())
	add_child(Arcade.new())
	add_child(Studio.new())
	add_child(Kendo.new())
	add_child(KendoEnds.new())
	add_child(Ekimae.new())
	add_child(Uradori.new())
	add_child(Nishikoji.new())
	add_child(Endo.new())
	add_child(Minami.new())
	add_child(Kyukaido.new())
	var pl: Node3D = preload("res://player/Player.tscn").instantiate()
	add_child(pl)
	Game.set_scene({"era": "2026", "season": "autumn", "hour": 15.5, "weather": "clear"})
	pl.place(Vector3(-30, Terrain.hg(-30, -10) + 0.1, -10), 0.0)
