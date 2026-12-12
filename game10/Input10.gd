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
	"tab_prev": [KEY_Q], "tab_next": [KEY_E], "ui_reset": [KEY_R],
	"quality_0": [KEY_F5, KEY_8], "quality_1": [KEY_F6, KEY_9], "quality_2": [KEY_F7, KEY_0],   # 맥북은 F 키가 밝기 등이라 숫자 8·9·0 도
}
const MOUSE := {"shutter": MOUSE_BUTTON_LEFT, "camera_raise": MOUSE_BUTTON_RIGHT}
const PAD_BTN := {
	"jump": JOY_BUTTON_A, "interact": JOY_BUTTON_X, "notebook": JOY_BUTTON_Y,
	"skip_line": JOY_BUTTON_B, "run": JOY_BUTTON_LEFT_STICK, "crouch": JOY_BUTTON_RIGHT_STICK,
	"menu": JOY_BUTTON_START, "unstuck": JOY_BUTTON_BACK,
	"tab_prev": JOY_BUTTON_LEFT_SHOULDER, "tab_next": JOY_BUTTON_RIGHT_SHOULDER,
}
# 한 동작에 패드 버튼 둘 이상(방향 패드 = 이동, 어깨 버튼 = 달리기·웅크림)
const PAD_BTN_EXTRA := {
	"move_forward": [JOY_BUTTON_DPAD_UP], "move_back": [JOY_BUTTON_DPAD_DOWN],
	"move_left": [JOY_BUTTON_DPAD_LEFT], "move_right": [JOY_BUTTON_DPAD_RIGHT],
	"run": [JOY_BUTTON_LEFT_SHOULDER], "crouch": [JOY_BUTTON_RIGHT_SHOULDER],
	"ui_reset": [JOY_BUTTON_X], "ui_accept": [JOY_BUTTON_A], "ui_cancel": [JOY_BUTTON_B],
	"ui_up": [JOY_BUTTON_DPAD_UP], "ui_down": [JOY_BUTTON_DPAD_DOWN],
	"ui_left": [JOY_BUTTON_DPAD_LEFT], "ui_right": [JOY_BUTTON_DPAD_RIGHT],
}
# 시선(오른쪽 스틱). Player10 이 데드존·감도를 직접 적용하려고 raw 값으로 읽음.
const PAD_LOOK := {
	"pad_look_left": [JOY_AXIS_RIGHT_X, -1.0], "pad_look_right": [JOY_AXIS_RIGHT_X, 1.0],
	"pad_look_up": [JOY_AXIS_RIGHT_Y, -1.0], "pad_look_down": [JOY_AXIS_RIGHT_Y, 1.0],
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
	for a: String in PAD_BTN_EXTRA:
		_ensure(a)
		for b in PAD_BTN_EXTRA[a]:
			var jb := InputEventJoypadButton.new()
			jb.button_index = b
			_add(a, jb)
	for table: Dictionary in [PAD_AXIS, PAD_LOOK]:
		for a: String in table:
			_ensure(a)
			var x := InputEventJoypadMotion.new()
			x.axis = table[a][0]
			x.axis_value = table[a][1]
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
	for a: String in _BOUND():
		if InputMap.has_action(a) and not a.begins_with("ui_"):    # ui_* 는 메뉴 이동용이라 바꾸지 않음
			cfg.set_value("input", a, InputMap.action_get_events(a))
	cfg.save(CFG)


static func load_bindings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CFG) != OK or not cfg.has_section("input"):
		return
	for a: String in cfg.get_section_keys("input"):
		if a.begins_with("ui_"):
			continue
		var evs = cfg.get_value("input", a, [])
		if not (evs is Array) or evs.is_empty():
			continue
		_ensure(a)
		InputMap.action_erase_events(a)
		for e in evs:
			if e is InputEvent:
				InputMap.action_add_event(a, e)


static func reset_bindings() -> void:
	for a: String in _BOUND():
		if InputMap.has_action(a) and not a.begins_with("ui_"):   # 엔진 기본 ui_* 키는 지우면 안 돌아옴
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


## 설정 「키 설정」 탭에 나오는 동작(위에서 아래 순서). 이동 스틱·시선 스틱·트리거(셔터·카메라 들기)·메뉴는 고정.
const REBIND_KB := ["move_forward", "move_back", "move_left", "move_right", "look_left", "look_right", "run", "jump",
	"crouch", "interact", "shutter", "camera_raise", "notebook", "skip_line", "unstuck"]
const REBIND_PAD := ["jump", "interact", "notebook", "skip_line", "run", "crouch", "unstuck"]
## 같은 화면에서 동시에 쓰는 동작끼리만 겹침을 검사(메뉴 탭 이동 Q·E 는 게임 안의 E 와 겹쳐도 됨).
const MENU_ACTIONS := ["tab_prev", "tab_next"]


static func rebind_actions(pad: bool) -> Array:
	return (REBIND_PAD if pad else REBIND_KB) + MENU_ACTIONS


## 한 동작에 새 사건을 정함. 같은 묶음의 다른 동작이 이미 그 키면 서로 맞바꿈(그 동작에는 이 동작이 쓰던 키가 감).
## 맞바꾼 동작 이름(없으면 "")을 돌려줌. 저장까지 함.
static func assign(action: String, ev: InputEvent) -> String:
	var group: Array = MENU_ACTIONS if action in MENU_ACTIONS else REBIND_KB + REBIND_PAD
	var old: InputEvent = null
	for e in InputMap.action_get_events(action):
		if _same_kind(e, ev):
			if _same(e, ev):
				return ""
			if old == null:
				old = e
	var other := ""
	for b: String in group:
		if b == action or not InputMap.has_action(b) or (b in MENU_ACTIONS) != (action in MENU_ACTIONS):
			continue
		for e in InputMap.action_get_events(b):
			if _same_kind(e, ev) and _same(e, ev):
				InputMap.action_erase_event(b, e)
				if old != null:
					InputMap.action_add_event(b, old)
				other = b
	rebind(action, ev, false)
	save_bindings()
	return other


static func _same(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey:
		return (a as InputEventKey).physical_keycode == (b as InputEventKey).physical_keycode
	if a is InputEventMouseButton or a is InputEventJoypadButton:
		return a.button_index == b.button_index
	return false


## 동작의 사건 중 종류가 맞는 첫 번째(키보드 칸이면 키·마우스 버튼, 패드 칸이면 패드 버튼).
static func first_event(action: String, pad: bool) -> InputEvent:
	if not InputMap.has_action(action):
		return null
	var best: InputEvent = null
	for e in InputMap.action_get_events(action):
		if pad and e is InputEventJoypadButton:
			return e
		if not pad and e is InputEventKey:
			return e
		if not pad and e is InputEventMouseButton and best == null:
			best = e
	return best


## 이 동작의 키보드 칸에 들어갈 수 있는 사건(키·마우스 버튼 2개 이상이면 둘 다 표시).
static func events_text(action: String, pad: bool, ps := false) -> String:
	var out: Array[String] = []
	if not InputMap.has_action(action):
		return ""
	for e in InputMap.action_get_events(action):
		if pad == (e is InputEventJoypadButton) and (pad or e is InputEventKey or e is InputEventMouseButton):
			var t := event_text(e, ps)
			if t != "" and not out.has(t):
				out.append(t)
	return " · ".join(out)


static func event_text(e: InputEvent, ps := false) -> String:
	if e is InputEventKey:
		var kk := e as InputEventKey
		return OS.get_keycode_string(kk.physical_keycode if kk.physical_keycode != 0 else kk.keycode)
	if e is InputEventMouseButton:
		match (e as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT: return UiKit.t("UI_KEYS_MOUSE_L", "마우스 왼쪽")
			MOUSE_BUTTON_RIGHT: return UiKit.t("UI_KEYS_MOUSE_R", "마우스 오른쪽")
			MOUSE_BUTTON_MIDDLE: return UiKit.t("UI_KEYS_MOUSE_M", "마우스 가운데")
		return UiKit.t("UI_KEYS_MOUSE_X", "마우스 옆 버튼")
	if e is InputEventJoypadButton:
		return pad_name((e as InputEventJoypadButton).button_index, ps)
	return ""


## 패드 버튼 이름. ps = true 면 ✕○□△·L1·R1·Options 식.
static func pad_name(b: int, ps := false) -> String:
	match b:
		JOY_BUTTON_A: return "✕" if ps else "A"
		JOY_BUTTON_B: return "○" if ps else "B"
		JOY_BUTTON_X: return "□" if ps else "X"
		JOY_BUTTON_Y: return "△" if ps else "Y"
		JOY_BUTTON_LEFT_SHOULDER: return "L1" if ps else "LB"
		JOY_BUTTON_RIGHT_SHOULDER: return "R1" if ps else "RB"
		JOY_BUTTON_LEFT_STICK: return "L3"
		JOY_BUTTON_RIGHT_STICK: return "R3"
		JOY_BUTTON_START: return "Options" if ps else "Menu"
		JOY_BUTTON_BACK: return "Share" if ps else "View"
		JOY_BUTTON_DPAD_UP: return "↑"
		JOY_BUTTON_DPAD_DOWN: return "↓"
		JOY_BUTTON_DPAD_LEFT: return "←"
		JOY_BUTTON_DPAD_RIGHT: return "→"
	return "#%d" % b


static func _BOUND() -> Array:
	return KEYS.keys() + MOUSE.keys() + PAD_BTN.keys() + PAD_BTN_EXTRA.keys() + PAD_AXIS.keys() + PAD_LOOK.keys()


# ------------------------------------------------------------------ 장치 종류·진동·시선 읽기
enum Pad { NONE, XBOX, PLAYSTATION, DECK, OTHER }


## 첫 번째 패드의 종류. 이름으로 판단(스팀 덱은 "Steam Deck" 또는 스팀 입력이 만든 Xbox 360 으로 보임).
static func pad_kind() -> int:
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		return Pad.NONE
	var n := Input.get_joy_name(pads[0]).to_lower()
	if "steam deck" in n or "neptune" in n or "valve" in n:
		return Pad.DECK
	if "playstation" in n or "ps5" in n or "ps4" in n or "dualsense" in n or "dualshock" in n or "sony" in n:
		return Pad.PLAYSTATION
	if "xbox" in n or "x-box" in n or "xinput" in n or "microsoft" in n:
		return Pad.XBOX
	return Pad.OTHER


## 패드 연결·분리 때 부름: 저장된 선택이 없으면 PS 패드일 때 버튼 그림을 ✕○□△ 로 맞춤(저장은 안 함).
static func auto_glyphs(tree: SceneTree) -> void:
	var s := tree.root.get_node_or_null("UiSettings")
	if s == null:
		return
	var cfg := ConfigFile.new()
	if cfg.load(CFG) == OK and cfg.has_section_key("settings", "pad_glyphs"):
		return            # 사용자가 직접 고른 값 존중
	s.pad_glyphs = 1 if pad_kind() == Pad.PLAYSTATION else 0


## 패드 시선 입력(−1~1 두 축). 원형 데드존(deadzone~1 을 0~1 로 다시 폈음) + 약간 곡선(작은 움직임은 더 정밀).
static func look_vector(deadzone := 0.15) -> Vector2:
	var v := Vector2(
		Input.get_action_raw_strength("pad_look_right") - Input.get_action_raw_strength("pad_look_left"),
		Input.get_action_raw_strength("pad_look_down") - Input.get_action_raw_strength("pad_look_up"))
	var m := v.length()
	if m <= deadzone:
		return Vector2.ZERO
	var k := clampf((m - deadzone) / (1.0 - deadzone), 0.0, 1.0)
	return v / m * pow(k, 1.6)


## 패드 진동(설정에서 껐으면 안 함). 셔터 한 번 = shutter(), 계단·문 같은 데는 짧게 tick().
static func rumble(tree: SceneTree, weak := 0.3, strong := 0.0, sec := 0.12) -> void:
	var s := tree.root.get_node_or_null("UiSettings")
	if s != null and not s.rumble:
		return
	for id in Input.get_connected_joypads():
		Input.start_joy_vibration(id, weak, strong, sec)
