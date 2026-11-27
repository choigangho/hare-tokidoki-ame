extends Node3D
## HouseKit catalogue street: every type on a flat 8 m street, south side west→east, north side east→west.

const SOUTH := ["machiya", "machiya", "showa", "nagaya", "mortar", "narrow3", "shophouse", "prefab", "kura"]
const NORTH := ["shophouse", "bunka", "vacant", "mansion", "showa", "vacant", "noka", "tera"]

func _ready() -> void:
	add_child(preload("res://env/Sky.gd").new())
	var B := Kit.Batch.new()
	var body := Kit.make_body(self, "concrete", "HouseViewBody")
	B.add_box("grass", Vector3(60, -0.5, 0), Vector3(1600, 1.0, 1600))
	Kit.add_box_collider(body, Vector3(60, -0.5, 0), Vector3(1600, 1.0, 1600))
	B.add_box("asphalt", Vector3(60, 0.01, 0), Vector3(400, 0.04, 7.6))
	var x := -20.0
	var i := 0
	for t: String in SOUTH:
		var L: Array = HouseKit.LOT[t]
		var r := RandomNumberGenerator.new(); r.seed = 11 + i
		var w := r.randf_range(L[0], L[1]); var d := r.randf_range(L[2], L[3])
		HouseKit.build(B, body, self, t, Vector3(x, 0, 4.0), Vector3.RIGHT, w, d, 100 + i)
		x += w + 0.6
		i += 1
	x = 230.0
	for t: String in NORTH:
		var L: Array = HouseKit.LOT[t]
		var r := RandomNumberGenerator.new(); r.seed = 31 + i
		var w := r.randf_range(L[0], L[1]); var d := r.randf_range(L[2], L[3])
		HouseKit.build(B, body, self, t, Vector3(x, 0, -4.0), Vector3.LEFT, w, d, 200 + i)
		print("north %s x %.1f..%.1f" % [t, x - w, x])
		x -= w + 0.6
		i += 1
	B.commit(self, "Houses")
	var pl: Node3D = preload("res://player/Player.tscn").instantiate()
	add_child(pl)
	Game.set_scene({"era": "2026", "season": "autumn", "hour": 15.5, "weather": "clear"})
	pl.place(Vector3(-25, 0.1, 0), -PI * 0.5)
