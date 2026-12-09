extends SceneTree
## 연필 지도 사진: xvfb-run -a godot --path . --rendering-method gl_compatibility --script tools/ui/map_shot.gd -- /tmp/map
var out := "/tmp/map"
var step := 0
var pm: PencilMap
var t := 0.0

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1920, 1080)
	var bg := ColorRect.new(); bg.color = Color("#2d3a40"); bg.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(bg)
	pm = PencilMap.shared(self)
	pm.persist = false
	pm.fill_demo()
	pm.unlock_shiori()

func _process(dt: float) -> bool:
	t += dt
	match step:
		0:
			pm.open_mine(); step = 1; t = 0.0
		1:
			if t > 1.0: _snap("1_mine"); pm.close(); step = 2; t = 0.0
		2:
			if t > 0.3: pm.open_overlay(); step = 3; t = 0.0
		3:
			if t > 0.9: _snap("2_sliding"); step = 4
		4:
			if t > 4.0: _snap("3_drawing"); step = 5
		5:
			if t > 8.5: _snap("4_done"); print("FOUND ", pm.found, " new ", pm.new_extras().size()); quit()
	return false

func _snap(n: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("snap ", n)
