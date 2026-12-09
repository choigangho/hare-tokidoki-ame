extends SceneTree
## 키 설정 탭 사진. xvfb-run -a godot --path . --rendering-method gl_compatibility --resolution 1280x720 -s tools/godot10/shot_keys.gd -- /tmp/keys
var out := "/tmp/keys"
var scr: Control
func _init() -> void:
	for a in OS.get_cmdline_user_args():
		out = a
	DirAccess.make_dir_recursive_absolute(out)
	Input10.setup()
	DisplayServer.window_set_size(Vector2i(1280, 800))
	root.size = Vector2i(1280, 800)
	var bg := ColorRect.new()
	bg.color = Color("#2b3138")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	scr = load("res://game10/ui/scripts/SettingsScreen.gd").new()
	root.add_child(scr)
	_run()
func _wait(n := 6) -> void:
	for i in n:
		await process_frame
func _snap(name: String) -> void:
	await _wait()
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
func _key(c: int) -> void:
	var e := InputEventKey.new(); e.physical_keycode = c; e.keycode = c; e.pressed = true
	scr._unhandled_input(e)
	await _wait(2)
func _pad(b: int) -> void:
	var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = true
	scr._unhandled_input(e)
	await _wait(2)
func _run() -> void:
	await _wait(20)
	await _key(KEY_E); await _key(KEY_E); await _key(KEY_E)
	await _snap("1_kb")
	await _key(KEY_DOWN); await _key(KEY_DOWN)  # 앞으로 → 뒤로 줄
	await _key(KEY_ENTER)
	await _snap("2_listen")
	await _key(KEY_A)                          # move_back 에 A → move_left 와 맞바꿈
	await _snap("3_swapped")
	scr._row = 0
	await _key(KEY_ENTER)                       # 장치 → 패드
	await _snap("4_pad")
	await _key(KEY_DOWN); await _key(KEY_ENTER)
	await _snap("5_pad_listen")
	await _pad(JOY_BUTTON_Y)
	await _snap("6_pad_done")
	await _key(KEY_R)
	await _snap("7_reset")
	scr._dev = 0; scr._row = 14
	await _wait(2)
	await _snap("8_scrolled")
	quit()
