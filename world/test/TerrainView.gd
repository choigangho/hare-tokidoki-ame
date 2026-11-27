extends Node3D
## Look at the valley from the school rooftop height / shrine viewpoint.

func _ready() -> void:
	add_child(preload("res://env/Sky.gd").new())
	add_child(Terrain.new())
	var pl: Node3D = preload("res://player/Player.tscn").instantiate()
	add_child(pl)
	Game.set_scene({"era": "2026", "season": "autumn", "hour": 16.0, "weather": "clear"})
	pl.place(Vector3(40, Terrain.h(40, -250) + 0.2, -250), 0.0)
	pl.yaw = PI   # look south over the town
	pl.pitch = -0.18
