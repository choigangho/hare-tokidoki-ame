extends Node3D
## Core test bed: ground, a few blocks, a door, interactables, a short scripted beat.

func _ready() -> void:
	var sky := preload("res://env/Sky.gd").new()
	add_child(sky)
	_box(Vector3(0, -0.5, 0), Vector3(80, 1, 80), Color(0.45, 0.46, 0.44), "asphalt")
	_box(Vector3(6, 1.5, -8), Vector3(6, 3, 4), Color(0.78, 0.74, 0.66))
	_box(Vector3(-5, 0.15, -4), Vector3(2, 0.3, 3), Color(0.6, 0.6, 0.6))
	for i in 6:
		_box(Vector3(-3 + i * 0.6, 0.1 + i * 0.2, 4), Vector3(0.6, 0.2 + i * 0.4, 2), Color(0.55, 0.55, 0.55))
	var it := Interactable.new()
	it.id = "post"; it.label = "우체통 살펴보기"; it.position = Vector3(3, 1.1, -3)
	add_child(it)
	_box(Vector3(3, 0.6, -3), Vector3(0.5, 1.2, 0.5), Color(0.75, 0.1, 0.08))
	var a := Anchor.new()
	a.anchor_name = "start"; a.position = Vector3(0, 0, 6)
	add_child(a)
	var pl: Node3D = preload("res://player/Player.tscn").instantiate()
	add_child(pl)
	Game.set_scene({"era": "2026", "season": "spring", "hour": 15.5, "weather": "clear"})
	Story.place("start", Vector3(3, 0, -3))
	_run.call_deferred()

func _run() -> void:
	UI.caption("테스트 — 2026년 4월 3일", 4)
	UI.hint("[W A S D] 걷기 · [Shift] 빠르게 · [E] 살펴보기", 6)
	var id := await Story.explore({"post": "둥근 빨간 우체통."}, [], [{"where": Vector3(6, 0, -4), "r": 2.0, "id": "house"}], "건물 쪽으로")
	await UI.say("시오리", "……왔네. (" + id + ")")

func _box(p: Vector3, s: Vector3, c: Color, surface := "concrete") -> void:
	var body := StaticBody3D.new()
	body.position = p
	body.set_meta("surface", surface)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = s
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.85
	bm.material = m
	mi.mesh = bm
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new(); sh.size = s
	cs.shape = sh
	body.add_child(cs)
	add_child(body)
