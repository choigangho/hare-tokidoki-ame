extends Node
## Global world state: era, season, time of day, weather. Worlds and env listen to `scene_changed`.

signal scene_changed(state: Dictionary)

var state := {"era": "2036", "season": "autumn", "hour": 17.0, "weather": "clear", "wind": 0.3, "interior": false}
var flags := {}
var player: Node = null

func _ready() -> void:
	_setup_input()

func set_scene(patch: Dictionary) -> void:
	for k in patch:
		state[k] = patch[k]
	if patch.has("era"):
		for e: String in ["2026", "2036"]:
			for n in get_tree().get_nodes_in_group("era_" + e):
				_apply_era(n)
	scene_changed.emit(state)

## Marks a node as existing only in one era ("2026" or "2036"); hidden nodes also drop out of physics.
func era_tag(n: Node, e: String) -> void:
	n.add_to_group("era_" + e)
	_apply_era(n)

func _apply_era(n: Node) -> void:
	var on: bool = n.is_in_group("era_" + str(state.era))
	if n is Node3D:
		(n as Node3D).visible = on
	n.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED

func era() -> String:
	return state.era

func _setup_input() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"run": [KEY_SHIFT], "interact": [KEY_E], "advance": [KEY_SPACE, KEY_ENTER],
		"menu": [KEY_ESCAPE],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	if not InputMap.has_action("advance_click"):
		InputMap.add_action("advance_click")
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("advance_click", mb)

# ------------------------------------------------------------------ dev: `godot --path . -- --shot=out.png --frames=90 [--pos=x,y,z --yaw=deg --pitch=deg]`
var _shot := ""
var _shot_frames := 90
var _frame := 0
var _fps_acc := 0.0
var _fps_n := 0

func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="): _shot = a.substr(7)
		elif a.begins_with("--frames="): _shot_frames = int(a.substr(9))
		elif a.begins_with("--harness="): add_child.call_deferred(load("res://tools/Harness.gd").new())

# ------------------------------------------------------------------ 자동 해상도: 60 프레임 지키기
## 1초씩 평균을 보고, 57 아래면 3D 해상도를 한 칸(0.05) 내리고, 4초 넘게 60 이면 한 칸 올려 봄.
## 올렸다가 바로 떨어지면 그 칸은 20초 동안 다시 안 올림. --fixed-res 로 끔(성능 비교용).
const RES_MIN := 0.6
var _res_max := 0.85
var _res_t := 0.0
var _res_n := 0
var _res_good := 0
var _res_hold := 0.0
var _res_on := true

func _dyn_res(dt: float) -> void:
	var vp := get_viewport()
	if _res_n == 0 and _res_t == 0.0:
		_res_max = vp.scaling_3d_scale
		_res_on = not "--fixed-res" in OS.get_cmdline_user_args()
	if not _res_on: return
	_res_t += dt; _res_n += 1
	_res_hold = maxf(_res_hold - dt, 0.0)
	if _res_t < 1.0: return
	var fps := _res_n / _res_t
	_res_t = 0.0; _res_n = 0
	if fps < 57.0:
		if _res_good == 0 and vp.scaling_3d_scale < _res_max: _res_hold = 20.0   # 막 올린 칸이 버거움
		vp.scaling_3d_scale = maxf(vp.scaling_3d_scale - 0.05, RES_MIN)
		_res_good = -1
	elif fps >= 59.0:
		_res_good = maxi(_res_good, 0) + 1
		if _res_good >= 4 and _res_hold <= 0.0 and vp.scaling_3d_scale < _res_max - 0.001:
			vp.scaling_3d_scale = minf(vp.scaling_3d_scale + 0.05, _res_max)
			_res_good = 0

func _process(dt: float) -> void:
	_dyn_res(dt)
	if _shot == "":
		return
	_frame += 1
	if _frame > 20:
		_fps_acc += dt; _fps_n += 1
	if _frame == 3 and player:
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--pos="):
				var v := a.substr(6).split(",")
				player.place(Vector3(float(v[0]), float(v[1]), float(v[2])))
			elif a.begins_with("--yaw="): player.yaw = deg_to_rad(float(a.substr(6)))
			elif a.begins_with("--pitch="): player.pitch = deg_to_rad(float(a.substr(8)))
	if _frame == _shot_frames:
		var img := get_viewport().get_texture().get_image()
		img.save_png(_shot)
		print("SHOT %s fps=%.1f" % [_shot, _fps_n / max(_fps_acc, 0.001)])
		get_tree().quit()
