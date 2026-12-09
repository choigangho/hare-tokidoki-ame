class_name Input10
## 입력 동작(키보드·마우스·게임패드/스팀덱). Main10 이 처음에 한 번 부름.
## 이미 있는 동작(옛 autoload Game 이 만든 것)에는 빠진 키만 더함.

const KEYS := {
	"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A], "move_right": [KEY_D],
	"look_left": [KEY_LEFT], "look_right": [KEY_RIGHT],
	"run": [KEY_SHIFT], "jump": [KEY_SPACE], "crouch": [KEY_C, KEY_CTRL],
	"interact": [KEY_E], "shutter": [KEY_F], "notebook": [KEY_TAB],
	"skip_line": [KEY_ENTER], "unstuck": [KEY_R], "menu": [KEY_ESCAPE],
	"quality_0": [KEY_F5], "quality_1": [KEY_F6], "quality_2": [KEY_F7],
}
const MOUSE := {"shutter": MOUSE_BUTTON_LEFT, "camera_raise": MOUSE_BUTTON_RIGHT}
const PAD_BTN := {
	"jump": JOY_BUTTON_A, "interact": JOY_BUTTON_X, "notebook": JOY_BUTTON_Y,
	"skip_line": JOY_BUTTON_B, "run": JOY_BUTTON_LEFT_STICK, "crouch": JOY_BUTTON_RIGHT_STICK,
	"menu": JOY_BUTTON_START, "unstuck": JOY_BUTTON_BACK,
}
# [축, 방향]
const PAD_AXIS := {
	"move_forward": [JOY_AXIS_LEFT_Y, -1.0], "move_back": [JOY_AXIS_LEFT_Y, 1.0],
	"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
	"shutter": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "camera_raise": [JOY_AXIS_TRIGGER_LEFT, 1.0],
}


static func setup() -> void:
	for a: String in KEYS:
		_ensure(a)
		for k in KEYS[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			_add(a, e)
	for a: String in MOUSE:
		_ensure(a)
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE[a]
		_add(a, m)
	for a: String in PAD_BTN:
		_ensure(a)
		var j := InputEventJoypadButton.new()
		j.button_index = PAD_BTN[a]
		_add(a, j)
	for a: String in PAD_AXIS:
		_ensure(a)
		var x := InputEventJoypadMotion.new()
		x.axis = PAD_AXIS[a][0]
		x.axis_value = PAD_AXIS[a][1]
		_add(a, x)


static func _ensure(a: String) -> void:
	if not InputMap.has_action(a):
		InputMap.add_action(a, 0.25)


static func _add(a: String, e: InputEvent) -> void:
	for old in InputMap.action_get_events(a):
		if old.is_match(e, true):
			return
	InputMap.action_add_event(a, e)


# ------------------------------------------------------------------ 키 바꾸기(설정 화면은 UI 스레드)
## user://settings.cfg [input] 에 동작마다 사건 목록을 저장. 게임 시작 때 load_bindings() 가 덮어씀.
const CFG := "user://settings.cfg"


## 한 동작의 키보드(또는 패드) 키를 바꿈. 같은 종류(키보드/마우스/패드) 사건만 갈아 끼우고 나머지는 둠.
static func rebind(action: String, ev: InputEvent, save := true) -> void:
	_ensure(action)
	for old in InputMap.action_get_events(action):
		if _same_kind(old, ev):
			InputMap.action_erase_event(action, old)
	InputMap.action_add_event(action, ev)
	if save:
		save_bindings()


static func _same_kind(a: InputEvent, b: InputEvent) -> bool:
	return (a is InputEventKey and b is InputEventKey) or (a is InputEventMouseButton and b is InputEventMouseButton) \
		or (a is InputEventJoypadButton and b is InputEventJoypadButton) or (a is InputEventJoypadMotion and b is InputEventJoypadMotion)


static func save_bindings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(CFG)
	for a: String in KEYS.keys() + MOUSE.keys() + PAD_BTN.keys() + PAD_AXIS.keys():
		if InputMap.has_action(a):
			cfg.set_value("input", a, InputMap.action_get_events(a))
	cfg.save(CFG)


static func load_bindings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CFG) != OK or not cfg.has_section("input"):
		return
	for a: String in cfg.get_section_keys("input"):
		var evs = cfg.get_value("input", a, [])
		if not (evs is Array) or evs.is_empty():
			continue
		_ensure(a)
		InputMap.action_erase_events(a)
		for e in evs:
			if e is InputEvent:
				InputMap.action_add_event(a, e)


static func reset_bindings() -> void:
	for a: String in KEYS.keys() + MOUSE.keys() + PAD_BTN.keys() + PAD_AXIS.keys():
		if InputMap.has_action(a):
			InputMap.action_erase_events(a)
	setup()
	var cfg := ConfigFile.new()
	if cfg.load(CFG) == OK and cfg.has_section("input"):
		cfg.erase_section("input")
		cfg.save(CFG)


## 화면에 보일 키 이름(예: "E", "Shift", "패드 X"). 첫 번째 키보드 키 → 없으면 첫 사건.
static func label(action: String, pad := false) -> String:
	if not InputMap.has_action(action):
		return ""
	for e in InputMap.action_get_events(action):
		if pad and (e is InputEventJoypadButton or e is InputEventJoypadMotion):
			return e.as_text()
		if not pad and e is InputEventKey:
			return OS.get_keycode_string((e as InputEventKey).physical_keycode)
		if not pad and e is InputEventMouseButton:
			return e.as_text()
	return ""
