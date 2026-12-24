extends Node3D
## 시오리 걸음 다듬기: 왼쪽 원래, 오른쪽 다듬은 걸음. 막대를 움직이면 바로 바뀜, "저장"이 walk_tune.json 에 씀.
## 열기: godot --path . res://modules/animation_tools/WalkTuner.tscn
var orig: AnimationPlayer
var tuned: AnimationPlayer
var lib := AnimationLibrary.new()
var base: Animation
var vals := WalkTune.load_values()
var cam: Camera3D
var view := 0
var info: Label
var t := 0.0
var speed := 1.0
var figs: Array[Node3D] = []
var tags: Array[Label3D] = []
const VIEWS := [["옆", Vector3(5.2, 1.0, 0.0)], ["비스듬", Vector3(3.7, 1.2, 3.7)], ["앞", Vector3(0.0, 1.0, 5.2)], ["뒤", Vector3(0.0, 1.2, -5.2)]]

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.72, 0.75, 0.78)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.85)
	e.ambient_light_energy = 0.4
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	g.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.55, 0.55, 0.53)
	g.material_override = gm
	add_child(g)
	var ual := MoveLibrary.open()
	# 로컬 Mixamo 동작이 없으면 UAL 걸음을 다듬는다.
	var walk := &"Mx_Walk" if ual.has_animation(&"Mx_Walk") else &"Walk_Loop_F"
	base = ual.get_animation(walk)
	orig = _figure(Vector3(-0.0, 0, -0.7), "원래", ual)
	tuned = _figure(Vector3(0.0, 0, 0.7), "다듬은 걸음", null)
	orig.play(StringName("ual/" + walk))
	_rebuild()
	cam = Camera3D.new()
	cam.fov = 32
	add_child(cam)
	cam.current = true
	_ui()

func _figure(pos: Vector3, label: String, ual: AnimationLibrary) -> AnimationPlayer:
	var m := (load("res://modules/story/chars/shiori/shiori.vrm") as PackedScene).instantiate() as Node3D
	m.position = pos
	add_child(m)
	var ap := AnimationPlayer.new()
	m.add_child(ap)
	ap.root_node = ap.get_path_to(m)
	if ual:
		ap.add_animation_library(&"ual", ual)
	else:
		ap.add_animation_library(&"tune", lib)
	var l := Label3D.new()
	l.text = label
	l.font_size = 32
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = pos + Vector3(0, 1.85, 0)
	add_child(l)
	figs.append(m); tags.append(l)
	return ap

func _rebuild() -> void:
	var pos := tuned.current_animation_position if tuned.is_playing() else 0.0
	if lib.has_animation(&"walk"):
		lib.remove_animation(&"walk")
	lib.add_animation(&"walk", WalkTune.apply(base, vals))
	tuned.play(&"tune/walk")
	tuned.seek(orig.current_animation_position if orig.is_playing() else pos, true)

func _ui() -> void:
	var c := CanvasLayer.new()
	add_child(c)
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 48)
	c.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(340, 0)
	panel.add_child(box)
	for s: Array in WalkTune.SLIDERS:
		var lb := Label.new()
		box.add_child(lb)
		var sl := HSlider.new()
		sl.min_value = s[2]; sl.max_value = s[3]; sl.step = s[4]
		sl.value = vals[s[0]]
		box.add_child(sl)
		var key: String = s[0]
		var name: String = s[1]
		lb.text = "%s: %.2f" % [name, vals[key]]
		sl.value_changed.connect(func(x: float) -> void:
			vals[key] = x
			lb.text = "%s: %.2f" % [name, x]
			_rebuild())
	var row := HBoxContainer.new()
	box.add_child(row)
	for i in VIEWS.size():
		var b := Button.new()
		b.text = VIEWS[i][0]
		var ii := i
		b.pressed.connect(func() -> void: view = ii)
		row.add_child(b)
	var row2 := HBoxContainer.new()
	box.add_child(row2)
	var slow := CheckBox.new()
	slow.text = "느리게(0.5배)"
	slow.toggled.connect(func(on: bool) -> void:
		speed = 0.5 if on else 1.0
		orig.speed_scale = speed; tuned.speed_scale = speed)
	row2.add_child(slow)
	var save := Button.new()
	save.text = "저장"
	save.pressed.connect(func() -> void:
		WalkTune.save_values(vals)
		info.text = "저장함: " + JSON.stringify(vals))
	row2.add_child(save)
	var reset := Button.new()
	reset.text = "처음 값"
	reset.pressed.connect(func() -> void:
		vals = WalkTune.DEFAULT.duplicate()
		get_tree().reload_current_scene())
	row2.add_child(reset)
	info = Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD
	info.text = "막대를 움직여 오른쪽 걸음을 맞추고 저장을 누르세요."
	box.add_child(info)

func _process(dt: float) -> void:
	t += dt
	var target: Vector3 = VIEWS[view][1]
	cam.position = cam.position.lerp(target, minf(1.0, dt * 5.0)) if t > 0.1 else target
	cam.look_at(Vector3(0, 0.85, 0))
	var right := cam.global_basis.x
	right.y = 0.0
	right = right.normalized()
	for i in figs.size():
		var p := right * (-0.55 if i == 0 else 0.55)
		figs[i].position = p
		tags[i].position = p + Vector3(0, 1.85, 0)
