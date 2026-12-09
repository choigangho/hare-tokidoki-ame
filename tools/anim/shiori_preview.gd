extends Node3D
## 시오리(VRM) + UAL 걷기·서기 미리보기. 영상: godot --path . --write-movie out.avi --fixed-fps 30 --resolution 1280x720 res://tools/anim/ShioriPreview.tscn
const LEN := 13.0
var model: Node3D
var ap: AnimationPlayer
var cam: Camera3D
var t := 0.0
var stage := -1

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.72, 0.75, 0.78)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.85)
	e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	add_child(sun)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	g.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.55, 0.55, 0.53)
	g.material_override = gm
	add_child(g)
	# 줄눈(걸음 속도가 보이게) 1 m 마다
	for i in range(-2, 12):
		var l := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.03, 0.005, 3.0)
		l.mesh = bm
		l.position = Vector3(i, 0.0, 0)
		var lm := StandardMaterial3D.new()
		lm.albedo_color = Color(0.4, 0.4, 0.4)
		l.material_override = lm
		add_child(l)
	model = (load("res://game10/chars/shiori/shiori.vrm") as PackedScene).instantiate() as Node3D
	add_child(model)
	ap = AnimationPlayer.new()
	model.add_child(ap)
	ap.root_node = ap.get_path_to(model)
	ap.add_animation_library(&"ual", load("res://game10/anim/ual.res"))
	cam = Camera3D.new()
	cam.fov = 35
	add_child(cam)
	cam.current = true
	for mi: Node in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		print("[anim] ", m.name, " 재질 ", m.get_active_material(0).get_class() if m.get_active_material(0) else "없음")

func _process(dt: float) -> void:
	t += dt
	var s := 0 if t < 3.5 else (1 if t < 9.5 else 2)
	if s != stage:
		stage = s
		print("stage ", s, " t ", t)
		ap.play(&"ual/Idle_Calm" if s != 1 else &"ual/Walk_Calm", 0.35)
	var x := clampf(t - 3.5, 0.0, 6.0) * 0.91
	if s == 0:
		model.rotation.y = 0.0
		model.position.x = 0.0
		_look(Vector3(0.3, 1.0, 4.8), Vector3(0, 0.82, 0))
	elif s == 1:
		model.rotation.y = lerp_angle(model.rotation.y, PI / 2, minf(1.0, dt * 6))
		model.position.x = x
		_look(Vector3(x - 0.6, 0.95, 5.0), Vector3(x, 0.8, 0))
	else:
		model.position.x = 5.46
		model.rotation.y = lerp_angle(model.rotation.y, 0.0, minf(1.0, dt * 2.5))
		var k := clampf((t - 9.5) / 2.0, 0.0, 1.0)
		_look(Vector3(5.46 - 0.6, 0.95, 5.0).lerp(Vector3(5.46 + 2.4, 1.1, 3.6), k), Vector3(5.46, 0.82, 0))
	if Engine.get_process_frames() % 30 == 0: print("t ", t, " pos ", ap.current_animation, " ", ap.current_animation_position)
	if t >= LEN:
		get_tree().quit()

func _look(p: Vector3, at: Vector3) -> void:
	cam.position = p
	cam.look_at(at)
