extends SceneTree
func _init() -> void:
	Input10.setup()
	var ok := true
	var k := func(c: int) -> InputEventKey:
		var e := InputEventKey.new(); e.physical_keycode = c; return e
	# E 는 interact 와 tab_next 둘 다. interact 를 G 로 → 겹침 없음
	print("swap none:", Input10.assign("interact", k.call(KEY_G)))
	print("interact:", Input10.events_text("interact", false), " tab_next:", Input10.events_text("tab_next", false))
	# jump 를 F(셔터)로 → shutter 와 맞바꿈, shutter 는 Space
	print("swap:", Input10.assign("jump", k.call(KEY_F)))
	print("jump:", Input10.events_text("jump", false), " shutter:", Input10.events_text("shutter", false))
	# 메뉴 탭 키 E 를 Q 로 → tab_prev 와 맞바꿈
	print("menu swap:", Input10.assign("tab_next", k.call(KEY_Q)), " ", Input10.events_text("tab_prev", false), "/", Input10.events_text("tab_next", false))
	# 패드: jump(A) → X 로 → interact? interact 는 G 키+X패드 → 맞바꿈
	var j := InputEventJoypadButton.new(); j.button_index = JOY_BUTTON_X
	print("pad swap:", Input10.assign("jump", j), " jump:", Input10.events_text("jump", true), " interact:", Input10.events_text("interact", true))
	print("ui_accept after:", Input10.events_text("ui_accept", false), "|", Input10.events_text("ui_accept", true))
	# 다시 켠 것처럼: 동작표를 처음부터 → 저장된 것 불러오기
	for a in ["jump", "shutter", "interact", "tab_prev", "tab_next"]:
		InputMap.action_erase_events(a)
	Input10.setup()
	print("fresh jump:", Input10.events_text("jump", false))
	Input10.load_bindings()
	print("loaded jump:", Input10.events_text("jump", false), "/", Input10.events_text("jump", true), " shutter:", Input10.events_text("shutter", false),
		" tab_next:", Input10.events_text("tab_next", false), " ui_accept:", Input10.events_text("ui_accept", false))
	Input10.reset_bindings()
	print("reset jump:", Input10.events_text("jump", false), "/", Input10.events_text("jump", true), " ui_accept:", Input10.events_text("ui_accept", false))
	quit()
