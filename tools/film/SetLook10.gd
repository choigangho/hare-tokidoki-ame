extends Node3D
## 단편 세트 검사 사진기: FilmSet10 을 세우고 표식 자리에서 사진을 찍음(영화와 같은 빛: 형광등 하나 + 손전등).
## godot --path . res://tools/film/SetLook10.tscn -- --out=/tmp/setlook [--bright]
## --bright = 둘러보기용 밝은 바탕빛(배치 확인). 결과 out/NN_이름.png

var set_: FilmSet10
var cam: Camera3D
var torch: FilmTorch10
var fluo: OmniLight3D
var env: Environment
var out := "/tmp/setlook"
var bright := false


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a == "--bright": bright = true
	DirAccess.make_dir_recursive_absolute(out)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.55, 0.6)
	env.ambient_light_energy = 0.6 if bright else 0.012
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	set_ = FilmSet10.new()
	add_child(set_)
	cam = Camera3D.new(); cam.fov = 70.0; cam.near = 0.05
	add_child(cam)
	torch = FilmTorch10.new()
	cam.add_child(torch)
	torch.position = Vector3(0.18, -0.22, -0.3)
	fluo = OmniLight3D.new()
	fluo.light_color = Color(0.85, 0.95, 1.0); fluo.omni_range = 3.3; fluo.omni_attenuation = 1.3; fluo.shadow_enabled = true
	add_child(fluo)
	fluo.global_position = (set_.markers["fluo"] as Vector3) + Vector3.DOWN * 0.15
	fluo.light_energy = 1.26
	set_.set_fluo(0.9)
	# 시오리 자리 덩어리(웅크린 키 0.8)
	var blob := MeshInstance3D.new()
	var cm := CapsuleMesh.new(); cm.radius = 0.25; cm.height = 0.8
	blob.mesh = cm
	var bm := StandardMaterial3D.new(); bm.albedo_color = Color(0.15, 0.17, 0.3)
	blob.material_override = bm
	add_child(blob)
	blob.global_position = (set_.markers["shiori"] as Vector3) + Vector3.UP * 0.4
	await get_tree().process_frame
	var m := set_.markers
	var ins: Array = m["inside"]
	var st: Vector3 = m["start"]
	var shelf: Vector3 = m["shelf"]
	var face: Vector3 = m["shelf_face"]
	var her: Vector3 = m["shiori"]
	var shots := [
		["01_enter", st + Vector3.UP * 1.6, (ins[2] as Vector3) + Vector3.UP * 1.2, true],
		["02_switch", st + Vector3.UP * 1.6, m["switch"], true],
		["03_hook", st + Vector3.UP * 1.6, m["torch_hook"], true],
		["04_walk", (ins[1] as Vector3) + Vector3.UP * 1.6, face + Vector3.UP * 0.2, true],
		["05_crouch", shelf + Vector3.UP * 0.92, face + Vector3.DOWN * 0.6, false],
		["06_side", shelf + Vector3(0.7, 0.92, 0), face + Vector3(0.7, -0.6, 0), false],
		["07_turn_her", shelf + Vector3(0.7, 0.92, 0), her + Vector3.UP * 0.5, true],
		["08_near_her", her + (shelf - her).normalized() * 1.6 + Vector3.UP * 1.55, her + Vector3.UP * 0.4, true],
		["09_from_window", (m["window"] as Vector3) + Vector3(-0.6, 1.0, -0.8), m["door"] + Vector3.UP * 1.0, true],
		["10_boiler", set_.to_global(set_.M(193.5, 54.6, 1.6)), set_.to_global(set_.M(187.5, 59.5, 1.2)), true],
		["11_cellar", set_.to_global(set_.M(190.5, 58.0, 1.6)), (m["cellar"] as Vector3) + Vector3.UP * 0.9, true],
		["13_header", set_.to_global(set_.M(189.6, 55.0, 1.6)), set_.to_global(set_.M(186.4, 57.6, 1.6)), true],
		["14_pumps", set_.to_global(set_.M(190.3, 56.2, 1.5)), set_.to_global(set_.M(187.6, 59.2, 0.5)), true],
		["15_corner_up", set_.to_global(set_.M(196.6, 61.2, 1.9)), set_.to_global(set_.M(194.8, 62.7, 2.9)), true],
		["12_east", set_.to_global(set_.M(196.0, 55.0, 1.6)), set_.to_global(set_.M(203.5, 59.0, 1.0)), true],
	]
	for s: Array in shots:
		cam.global_position = s[1]
		cam.look_at(s[2] as Vector3, Vector3.UP)
		torch.visible = bool(s[3])
		torch.set_on(bool(s[3]))
		for i in 30: await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png(out + "/" + String(s[0]) + ".png")
		print("[setlook] ", s[0])
	get_tree().quit()
