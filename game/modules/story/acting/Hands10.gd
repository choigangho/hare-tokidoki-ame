class_name Hands10
extends Node3D
## 1인칭 손·교복 소매(언리얼 AsaHands 이식). 카메라에 붙음. 감독이 {"t":"hands","pose":"umbrella"} 로 부름.
## 자세가 바뀌면 손을 화면 아래로 내렸다가 새 자세로 올림(W 0↔1, 초당 4). 2026 = 흰 셔츠 소매, 2036 = 어두운 코트 소매.
## 좌표는 언리얼 카메라 기준 cm(X 앞, Y 오른쪽, Z 위) 그대로 적고 U.bv 로 바꿈.

const SKIN := Color(0.86, 0.69, 0.58)
const HER_SKIN := Color(0.88, 0.72, 0.62)
const SHIRT := Color(0.9, 0.9, 0.88)
const COAT := Color(0.11, 0.11, 0.13)
enum { H_UMB = 1, H_BAG = 2, H_CAM = 4, H_PHONE = 8, H_NOTE = 16, H_LANTERN = 32, H_KEY = 64, H_CARD = 128, H_PENCIL = 256, H_CANS = 512, H_HER_WRIST = 1024, H_HER_FINGERS = 2048, H_CAM_LOW = 4096, H_UMB_SH = 8192 }

const RIG := "res://assets/characters/hands/SM_HandRig_%s.glb"     # 뼈대 있는 손(tools/chars/blender/hand_rig.py). 없으면 도형 손

static var POSES := {}
static var ACTS := {}


static func _arm(loc: Vector3, rot := Vector3(30, 0, 0), flat := false) -> Dictionary:
	return {"show": true, "loc": loc, "rot": rot, "flat": flat}


static func _tables() -> void:
	if not POSES.is_empty(): return
	var off := {"show": false}
	var add := func(n: String, l: Dictionary, r: Dictionary, props := 0, wob := 0) -> void:
		POSES[n] = {"L": l, "R": r, "props": props, "wob": wob}
	add.call("none", off, off)
	add.call("umbrella", off, _arm(Vector3(26, 16, -16), Vector3(5, -10, -90)), H_UMB)     # 손바닥이 왼쪽, 손가락이 손잡이를 감쌈(뼈대 손 기준)
	add.call("bag_head", _arm(Vector3(26, -18, 17), Vector3(70, 15, 0)), _arm(Vector3(26, 18, 17), Vector3(70, -15, 0)), H_BAG)
	add.call("camera", _arm(Vector3(26, -9, -13), Vector3(20, 25, 0)), _arm(Vector3(26, 9, -13), Vector3(20, -25, 0)), H_CAM)
	add.call("camera_low", _arm(Vector3(26, -9, -31), Vector3(5, 25, 0)), _arm(Vector3(26, 9, -31), Vector3(5, -25, 0)), H_CAM_LOW)
	add.call("phone", off, _arm(Vector3(30, 6, -17), Vector3(25, -15, 0)), H_PHONE)
	add.call("phone_low", off, _arm(Vector3(28, 9, -30), Vector3(10, -10, 0)), H_PHONE)
	add.call("notebook", _arm(Vector3(28, -12, -17), Vector3(25, 20, 0)), _arm(Vector3(28, 12, -17), Vector3(25, -20, 0)), H_NOTE)
	add.call("lantern", off, _arm(Vector3(32, 10, -14), Vector3(15, -10, 0)), H_LANTERN)
	add.call("wrist_held", _arm(Vector3(42, -2, -16), Vector3(5, 8, 0)), off, H_HER_WRIST)
	add.call("rub_wrist", _arm(Vector3(30, -6, -19), Vector3(15, 30, 0)), _arm(Vector3(30, -1, -16), Vector3(10, -40, 0), true), 0, 1)
	add.call("palm_wall", off, _arm(Vector3(40, 8, -4), Vector3(70, 0, 0), true))
	add.call("palm_wall_stop", off, _arm(Vector3(30, 9, -7), Vector3(65, 0, 0), true), 0, 2)
	add.call("hold_fingers", _arm(Vector3(27, -15, -30), Vector3(-5, 15, 0)), off, H_HER_FINGERS)
	add.call("pocket", off, _arm(Vector3(28, 13, -27), Vector3(10, -15, 0), true))
	add.call("key", _arm(Vector3(34, -4, -16), Vector3(0, 10, 0), true), off, H_KEY)
	add.call("card", _arm(Vector3(30, -8, -15), Vector3(20, 20, 0)), _arm(Vector3(30, 8, -15), Vector3(20, -20, 0)), H_CARD | H_PENCIL)
	add.call("umbrella_shoulder", off, off, H_UMB_SH)
	add.call("phone_type", off, _arm(Vector3(30, 6, -17), Vector3(25, -15, 0)), H_PHONE, 3)
	add.call("cans", _arm(Vector3(30, -11, -17), Vector3(20, 15, 0)), _arm(Vector3(30, 11, -17), Vector3(20, -15, 0)), H_CANS)
	# 한 번 하는 손동작(오른손). 화면 아래 바깥(-40)에서 들어와 다시 나감. 키: [t, loc, rot, flat, prop]
	var o := Vector3(26, 14, -40)
	var k := func(t: float, l: Vector3, r := Vector3(20, -10, 0), flat := false, prop := false) -> Array: return [t, l, r, flat, prop]
	ACTS["take"] = {"prop": "thing", "keys": [k.call(0, o), k.call(0.35, Vector3(48, 6, -22), Vector3(-10, -5, 0), true), k.call(0.45, Vector3(47, 6, -22), Vector3(-5, -5, 0), false, true), k.call(0.8, Vector3(30, 10, -24), Vector3(20, -15, 0), false, true), k.call(1.05, o, Vector3(20, -15, 0), false, true)]}
	ACTS["place"] = {"prop": "thing", "keys": [k.call(0, o, Vector3(20, -15, 0), false, true), k.call(0.4, Vector3(46, 4, -30), Vector3(-15, -5, 0), false, true), k.call(0.55, Vector3(46, 4, -31), Vector3(-15, -5, 0), true), k.call(0.9, o)]}
	ACTS["reach"] = {"prop": "", "keys": [k.call(0, o), k.call(0.3, Vector3(50, 10, -8), Vector3(70, 0, 0), true), k.call(0.55, Vector3(53, 10, -8), Vector3(70, 0, 0), true), k.call(0.85, o)]}
	ACTS["key_turn"] = {"prop": "key", "keys": [k.call(0, o, Vector3(0, -5, 0), false, true), k.call(0.35, Vector3(44, 2, -14), Vector3.ZERO, false, true), k.call(0.6, Vector3(46, 2, -14), Vector3(0, 0, 70), false, true), k.call(0.8, Vector3(46, 2, -14), Vector3.ZERO, false, true), k.call(1.05, Vector3(46, 2, -14), Vector3(0, 0, 80), false, true), k.call(1.3, Vector3(45, 2, -14), Vector3(0, 0, 80), false, true), k.call(1.65, o)]}
	ACTS["open_box"] = {"prop": "lid", "keys": [k.call(0, o), k.call(0.35, Vector3(44, 0, -30), Vector3(-10, 0, 0), true), k.call(0.45, Vector3(44, 0, -30), Vector3(-10, 0, 0), false, true), k.call(0.95, Vector3(40, 10, -14), Vector3(40, -20, 0), false, true), k.call(1.3, o, Vector3(40, -20, 0), false, true)]}
	ACTS["flip"] = {"prop": "", "keys": [k.call(0, Vector3(28, 12, -17), Vector3(25, -20, 0)), k.call(0.2, Vector3(31, 9, -14), Vector3(25, -20, 0), true), k.call(0.5, Vector3(31, -5, -13), Vector3(30, 20, -40), true), k.call(0.75, Vector3(28, 12, -17), Vector3(25, -20, 0))]}
	ACTS["faucet"] = {"prop": "", "keys": [k.call(0, o), k.call(0.3, Vector3(46, 8, -10), Vector3.ZERO), k.call(0.6, Vector3(46, 8, -10), Vector3(0, 0, -70)), k.call(0.75, Vector3(46, 8, -10), Vector3(0, 0, -70)), k.call(1.05, o)]}
	ACTS["pour"] = {"prop": "bottle", "keys": [k.call(0, o, Vector3(10, 0, 0), false, true), k.call(0.4, Vector3(40, 6, -12), Vector3(10, 0, 0), false, true), k.call(0.7, Vector3(42, 4, -10), Vector3(10, 0, -105), false, true), k.call(1.7, Vector3(42, 4, -10), Vector3(10, 0, -105), false, true), k.call(2.0, Vector3(40, 6, -12), Vector3(10, 0, 0), false, true), k.call(2.35, o, Vector3(10, 0, 0), false, true)]}
	ACTS["tank_invert"] = {"prop": "tank", "keys": [k.call(0, o, Vector3.ZERO, false, true), k.call(0.35, Vector3(36, 2, -18), Vector3.ZERO, false, true), k.call(0.75, Vector3(36, 2, -16), Vector3(0, 0, 180), false, true), k.call(1.15, Vector3(36, 2, -18), Vector3.ZERO, false, true), k.call(1.55, Vector3(36, 2, -16), Vector3(0, 0, 180), false, true), k.call(1.95, Vector3(36, 2, -18), Vector3.ZERO, false, true), k.call(2.3, o, Vector3.ZERO, false, true)]}
	ACTS["clip_print"] = {"prop": "sheet", "keys": [k.call(0, o, Vector3(20, 0, 0), false, true), k.call(0.45, Vector3(36, 4, -16), Vector3(20, 0, 0), false, true), k.call(0.9, Vector3(46, 2, 8), Vector3(60, 0, 0), false, true), k.call(1.2, Vector3(46, 2, 8), Vector3(60, 0, 0), true), k.call(1.55, o)]}
	ACTS["label"] = {"prop": "tape", "keys": [k.call(0, o, Vector3.ZERO, true, true), k.call(0.35, Vector3(40, -6, -22), Vector3.ZERO, true, true), k.call(0.75, Vector3(40, 6, -22), Vector3.ZERO, true, true), k.call(0.9, Vector3(40, 6, -22), Vector3.ZERO, true), k.call(1.2, o)]}


var cur := "none"
var target := "none"
var w := 0.0
var auto_off_t := 0.0
var clock := 0.0
var coat := false
var raise := 0.0
var raise_in := 0.0
var raise_stamp := -1.0
var act_name := ""
var act_t := 0.0
var umb_open := 1.0
var auto_poses := true

var rig_l: Node3D
var rig_r: Node3D
var wrist_l: Node3D
var wrist_r: Node3D
var hand_l: MeshInstance3D
var hand_r: MeshInstance3D
var sleeves: Array[MeshInstance3D] = []
var cuffs: Array[MeshInstance3D] = []
var props := {}        # 비트 → Node3D
var act_props := {}    # 이름 → Node3D
var umb_mats: Array[StandardMaterial3D] = []
var sleeve_mat: StandardMaterial3D
var anims: Array[AnimationPlayer] = []     # [왼, 오른] 손가락 자세(open·relaxed·grip·fist·point)
var finger := ["", ""]
var canopy: MeshInstance3D
var lamp: OmniLight3D


func _ready() -> void:
	_tables()
	add_to_group("hide_in_photo")
	add_to_group("hands")              # UI FilmCamera 가 그룹 「hands」 로 set_camera_raise 를 부름(눈에 대면 우산을 어깨로)
	rig_l = U.pivot(self); rig_r = U.pivot(self)
	wrist_l = U.pivot(rig_l); wrist_r = U.pivot(rig_r)
	sleeve_mat = StandardMaterial3D.new(); sleeve_mat.albedo_color = SHIRT
	hand_l = _arm_parts(wrist_l, "L")
	hand_r = _arm_parts(wrist_r, "R")
	var u := _prop(H_UMB, rig_r)
	U.part(u, "Cylinder", Vector3(33, 12, 14), Vector3(1.6, 1.6, 62), Color(0.15, 0.15, 0.15), Vector3.ZERO, false)
	canopy = U.part(u, "Cone", Vector3(33, 12, 46), Vector3(112, 112, 24), COAT, Vector3.ZERO, false)
	_own_mat(canopy)
	U.part(u, "Cylinder", Vector3(33, 12, -15), Vector3(2.6, 2.6, 7), Color(0.1, 0.08, 0.06), Vector3.ZERO, false)
	u = _prop(H_UMB_SH, rig_r)
	U.part(u, "Cylinder", Vector3(18, -4, 4), Vector3(1.6, 1.6, 70), Color(0.15, 0.15, 0.15), Vector3(0, 0, -38), false)
	_own_mat(U.part(u, "Cone", Vector3(22, -26, 34), Vector3(112, 112, 24), COAT, Vector3(0, 0, -38), false))
	U.part(_prop(H_BAG, rig_r), "Cube", Vector3(22, 0, 32), Vector3(30, 42, 11), Color(0.1, 0.11, 0.18), Vector3.ZERO, false)
	var c := _prop(H_CAM, rig_r)
	U.part(c, "Cube", Vector3(30, 0, -8), Vector3(7, 14, 8.5), Color(0.06, 0.06, 0.06), Vector3.ZERO, false)
	U.part(c, "Cylinder", Vector3(35, 0, -8), Vector3(5, 5, 4), Color(0.12, 0.12, 0.12), Vector3(90, 0, 0), false)
	U.part(c, "Cube", Vector3(30, 0, -3.3), Vector3(5, 12.6, 1), Color(0.65, 0.65, 0.63), Vector3.ZERO, false)
	c = _prop(H_CAM_LOW, rig_r)
	U.part(c, "Cube", Vector3(29, 0, -27), Vector3(7, 14, 8.5), Color(0.06, 0.06, 0.06), Vector3(-25, 0, 0), false)
	U.part(c, "Cylinder", Vector3(33, 0, -25), Vector3(5, 5, 4), Color(0.12, 0.12, 0.12), Vector3(65, 0, 0), false)
	U.part(_prop(H_PHONE, rig_r), "Cube", Vector3(33, 6, -12), Vector3(0.9, 7, 14.5), Color(0.05, 0.05, 0.06), Vector3(-20, 15, 0), false)
	U.part(_prop(H_NOTE, rig_r), "Cube", Vector3(31, 0, -12), Vector3(15, 22, 1), Color(0.93, 0.91, 0.84), Vector3(35, 0, 0), false)
	var lb := U.part(_prop(H_LANTERN, rig_r), "Cylinder", Vector3(33, 10, -23), Vector3(8, 8, 13), Color(0.9, 0.78, 0.5), Vector3.ZERO, false)
	lamp = OmniLight3D.new()
	lamp.light_color = Color(1, 0.72, 0.42); lamp.light_energy = 1.2; lamp.omni_range = 6.0; lamp.shadow_enabled = false
	lamp.position = lb.position
	lb.get_parent().add_child(lamp)
	var kk := _prop(H_KEY, rig_l)
	U.part(kk, "Cube", Vector3(37, -4, -13), Vector3(5, 1.4, 0.5), Color(0.75, 0.72, 0.65), Vector3.ZERO, false)
	U.part(kk, "Cube", Vector3(40, -2, -13), Vector3(3.5, 2.5, 0.3), Color(0.9, 0.78, 0.1), Vector3.ZERO, false)
	U.part(_prop(H_CARD, rig_l), "Cube", Vector3(32, -6, -11), Vector3(10, 7, 0.4), Color(0.96, 0.95, 0.88), Vector3(30, 0, 0), false)
	U.part(_prop(H_PENCIL, rig_r), "Cylinder", Vector3(33, 5, -12), Vector3(0.8, 0.8, 7), Color(0.75, 0.6, 0.2), Vector3(40, 0, 60), false)
	c = _prop(H_CANS, rig_r)
	U.part(c, "Cylinder", Vector3(34, 11, -12), Vector3(6.5, 6.5, 12), Color(0.75, 0.2, 0.18), Vector3.ZERO, false)
	U.part(c, "Cylinder", Vector3(34, -11, -12), Vector3(6.5, 6.5, 12), Color(0.2, 0.4, 0.7), Vector3.ZERO, false)
	c = _prop(H_HER_WRIST, rig_l)
	U.part(c, "Cube", Vector3(46, -2, -15), Vector3(8, 9, 7), HER_SKIN, Vector3.ZERO, false)
	U.part(c, "Cylinder", Vector3(60, -2, -13), Vector3(5.5, 5.5, 24), HER_SKIN, Vector3(80, 0, 0), false)
	c = _prop(H_HER_FINGERS, rig_l)
	U.part(c, "Cube", Vector3(31, -10, -30), Vector3(7, 8, 6), HER_SKIN, Vector3.ZERO, false)
	U.part(c, "Cylinder", Vector3(31, 2, -36), Vector3(5.5, 5.5, 22), HER_SKIN, Vector3(0, 0, 70), false)
	for pr in [["thing", "Cube", Vector3(9, 0, 2), Vector3(6, 9, 1), Color(0.8, 0.78, 0.72)], ["key", "Cube", Vector3(12, 0, 0), Vector3(5, 1.2, 0.5), Color(0.75, 0.72, 0.65)],
			["lid", "Cube", Vector3(10, 0, 3), Vector3(24, 32, 2), Color(0.42, 0.36, 0.28)], ["bottle", "Cylinder", Vector3(7, 0, 5), Vector3(6, 6, 16), Color(0.28, 0.18, 0.08)],
			["tank", "Cylinder", Vector3(7, 0, 6), Vector3(9, 9, 13), Color(0.1, 0.1, 0.1)], ["sheet", "Cube", Vector3(12, 0, 4), Vector3(13, 18, 0.3), Color(0.93, 0.93, 0.9)],
			["tape", "Cube", Vector3(9, 0, -2), Vector3(4, 2, 0.3), Color(0.95, 0.92, 0.75)]]:
		var s := U.pivot(wrist_r)
		U.part(s, pr[1], pr[2], pr[3], pr[4], Vector3.ZERO, false)
		s.visible = false
		act_props[pr[0]] = s
	for p in props.values(): p.visible = false
	visible_parts(false)


func _arm_parts(wr: Node3D, side: String) -> MeshInstance3D:
	var arm := U.part(wr, "Cylinder", Vector3(-20, 0, 0), Vector3(6.5, 6.5, 40), SKIN, Vector3(90, 0, 0), false)
	var s := U.part(wr, "Cylinder", Vector3(-34, 0, 0), Vector3(8.5, 8.5, 26), SHIRT, Vector3(90, 0, 0), false)
	var cf := U.part(wr, "Cylinder", Vector3(-21, 0, 0), Vector3(9.2, 9.2, 3), SHIRT, Vector3(90, 0, 0), false)
	s.material_override = sleeve_mat; cf.material_override = sleeve_mat
	sleeves.append(s); cuffs.append(cf)
	var h := U.part(wr, "Cube", Vector3(5, 0, 0), Vector3(9, 8, 6), SKIN, Vector3.ZERO, false)
	var thumb := U.part(h, "Cube", Vector3.ZERO, Vector3(45, 25, 30), SKIN, Vector3.ZERO, false)
	thumb.position = Vector3(0.55, 0.1, 0.1)       # 손 비율 기준(언리얼 (-10, 55, 10) / 100)
	# 뼈대 손이 있으면 도형 손·팔은 숨기고 그걸 씀(원점 = 손목, 손가락 앞 -Z, 손등 위 +Y)
	if ResourceLoader.exists(RIG % side):
		var rig: Node3D = (load(RIG % side) as PackedScene).instantiate()
		wr.add_child(rig)
		for mi in rig.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var sm := StandardMaterial3D.new()
			sm.vertex_color_use_as_albedo = true
			sm.roughness = 0.55
			m.material_override = sm
		var ap := rig.find_children("*", "AnimationPlayer", true, false)
		if ap.size():
			anims.append(ap[0] as AnimationPlayer)
		arm.visible = false; h.visible = false
	return h


func _prop(id: int, rig: Node3D) -> Node3D:
	var n := U.pivot(rig)
	props[id] = n
	return n


func _own_mat(mi: MeshInstance3D) -> void:
	var m := (mi.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
	mi.material_override = m
	umb_mats.append(m)


func visible_parts(b: bool) -> void:
	rig_l.visible = b; rig_r.visible = b


func set_sleeve(kind: String) -> void:
	coat = kind == "coat"
	sleeve_mat.albedo_color = COAT if coat else SHIRT
	for s in sleeves:
		s.position = U.b(-17.0 if coat else -34.0, 0, 0)
		var sz := Vector3(9, 9, 30) if coat else Vector3(8.5, 8.5, 26)
		s.scale = Vector3(sz.y, sz.z, sz.x) / 100.0
	for c in cuffs: c.position = U.b(-3.0 if coat else -21.0, 0, 0)


func set_umbrella_color(c: Color) -> void:
	for m in umb_mats: m.albedo_color = c


func set_pose(p: String, sec := 0.0) -> bool:
	_tables()
	if not POSES.has(p):
		push_warning("[asa] 모르는 손 자세 " + p)
		return false
	target = p
	auto_off_t = sec
	return true


func play_action(a: String) -> bool:
	_tables()
	if not ACTS.has(a):
		push_warning("[asa] 모르는 손동작 " + a)
		return false
	act_name = a
	act_t = 0.0
	return true


func is_acting() -> bool:
	return act_name != ""


func set_camera_raise(a: float) -> void:
	raise_in = clampf(a, 0.0, 1.0)
	raise_stamp = clock


func _auto_pose() -> String:
	var want := target
	var d := Director10.shared
	if auto_poses and d and target != "umbrella":
		if d.notebook_open: want = "notebook"
		elif d.phone_a > 0.3 and target != "phone_low": want = "phone_type"
	if raise > 0.3 and (want == "umbrella" or target == "umbrella"): want = "umbrella_shoulder"
	return want


func _apply(right: bool, p: Dictionary, dt: float, snap: bool) -> void:
	if not p.get("show", false): return
	var wr := wrist_r if right else wrist_l
	var h := hand_r if right else hand_l
	var to_l := U.bv(p["loc"])
	var r: Vector3 = p["rot"]
	var to_r := U.rot_ue(r.x, r.y, r.z)
	wr.position = to_l if snap else U.interp_v(wr.position, to_l, dt, 10.0)
	wr.rotation = to_r if snap else wr.rotation.lerp(to_r, clampf(dt * 10.0, 0, 1))
	var sz := Vector3(10, 8.5, 2.6) if p["flat"] else Vector3(9, 8, 6)
	h.scale = Vector3(sz.y, sz.z, sz.x) / 100.0
	_fingers(right, "open" if p["flat"] else ("grip" if int(POSES[cur]["props"]) != 0 else "relaxed"))


## 손가락 자세(뼈대 손일 때만). 같은 자세면 그대로, 바뀌면 0.15 초 섞어 넘어감
func _fingers(right: bool, pose: String) -> void:
	var i := 1 if right else 0
	if anims.size() < 2 or finger[i] == pose: return
	var ap := anims[i]
	if not ap.has_animation(pose): return
	finger[i] = pose
	ap.play(pose, 0.15)


func _process(dt: float) -> void:
	clock += dt
	if auto_off_t > 0.0:
		auto_off_t -= dt
		if auto_off_t <= 0.0: target = "none"
	var rin := raise_in if (raise_stamp >= 0.0 and clock - raise_stamp < 0.25) else 0.0
	var d := Director10.shared
	if d and d.viewfinder: rin = maxf(rin, 1.0)
	raise = U.approach(raise, rin, dt, 1.0 / 0.18)
	var pl := Player10.shared
	if pl and rin > 0.0 and raise_stamp < 0.0: pl.set_camera_raise(rin)
	var want := _auto_pose()
	var switching := cur != want
	w = U.approach(w, 0.0 if (switching or cur == "none") else 1.0, dt, 4.0)
	var snap := false
	if switching and w <= 0.0:
		if want == "umbrella" and cur != "umbrella_shoulder": umb_open = 0.0
		cur = want
		snap = true
	var p: Dictionary = POSES[cur]
	_apply(false, p["L"], dt, snap)
	_apply(true, p["R"], dt, snap)
	var rs: bool = p["R"].get("show", false)
	if p["wob"] == 1 and rs: wrist_r.position += U.b(0, sin(clock * 9.0) * 1.6, 0)
	if p["wob"] == 2 and rs: wrist_r.position += U.b(sin(clock * 23.0) * 0.25, 0, sin(clock * 17.0) * 0.2)
	if p["wob"] == 3 and rs: wrist_r.rotation.x += deg_to_rad(maxf(0.0, sin(clock * 11.0)) * 4.0)
	umb_open = U.approach(umb_open, 1.0, dt, 1.0 / 0.6)
	var o := U.smooth01(umb_open)
	var cs := Vector3(lerpf(22, 112, o), lerpf(22, 112, o), lerpf(62, 24, o))
	canopy.scale = Vector3(cs.y, cs.z, cs.x) / 100.0
	canopy.position = U.b(33, 12, lerpf(40, 46, o))
	var sway := Vector3(0, 0, sin(clock * 1.7) * 0.35)
	if pl:
		var sp := clampf(Vector2(pl.velocity.x, pl.velocity.z).length() / maxf(0.1, pl.walk_speed), 0.0, 1.6)
		sway += Vector3(0, sin(pl.bob) * 0.7, -absf(cos(pl.bob)) * 0.8) * sp
	var e := U.smooth01(w)
	var low := 0.0 if cur == "umbrella_shoulder" else 45.0 * U.smooth01(raise)
	var rig_off := Vector3(0, 0, -40.0 * (1.0 - e) - low) + sway
	var vis := w > 0.01 and low < 40.0
	var show_l: bool = vis and p["L"].get("show", false)
	var show_r: bool = vis and rs
	var rig_off_r := rig_off
	var show_act := ""
	if act_name != "":
		var ac: Dictionary = ACTS[act_name]
		var keys: Array = ac["keys"]
		act_t += dt
		if act_t >= float(keys[-1][0]) or raise > 0.5:
			act_name = ""
		else:
			var i := 0
			while i + 1 < keys.size() and float(keys[i + 1][0]) <= act_t: i += 1
			var k0: Array = keys[i]
			var k1: Array = keys[mini(i + 1, keys.size() - 1)]
			var uu := U.smooth01((act_t - float(k0[0])) / maxf(0.01, float(k1[0]) - float(k0[0])))
			wrist_r.position = U.bv((k0[1] as Vector3).lerp(k1[1], uu))
			var rr := (k0[2] as Vector3).lerp(k1[2], uu)
			wrist_r.rotation = U.rot_ue(rr.x, rr.y, rr.z)
			var fl: bool = k0[3] if uu < 0.5 else k1[3]
			var sz := Vector3(10, 8.5, 2.6) if fl else Vector3(9, 8, 6)
			hand_r.scale = Vector3(sz.y, sz.z, sz.x) / 100.0
			_fingers(true, "open" if fl else ("grip" if (k0[4] if uu < 0.5 else k1[4]) else "relaxed"))
			rig_off_r = sway
			show_r = true
			if (k0[4] if uu < 0.5 else k1[4]): show_act = String(ac["prop"])
	rig_l.position = U.bv(rig_off)
	rig_r.position = U.bv(rig_off_r)
	wrist_l.visible = show_l
	wrist_r.visible = show_r
	rig_l.visible = true; rig_r.visible = true
	var acting := act_name != ""
	for id: int in props:
		var n: Node3D = props[id]
		var on_right := n.get_parent() == rig_r
		n.visible = w > 0.01 and (cur == "umbrella_shoulder" or low < 40.0) and (int(p["props"]) & id) != 0 and not (acting and on_right and id != H_UMB and id != H_UMB_SH) \
			and not (id == H_UMB_SH and raise > 0.8)    # 파인더를 눈에 대면 어깨 우산대가 화면을 가로지름 → 숨김
	lamp.visible = props[H_LANTERN].visible
	for k: String in act_props: act_props[k].visible = show_r and k == show_act
