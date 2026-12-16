class_name WalkTune
## 걸음 다듬기 값(modules/story/anim/walk_tune.json)을 걷기 애니에 굽는다.
## WalkTuner.tscn 의 막대와 make_ual_lib.gd 가 같은 함수를 씀.
const PATH := "res://modules/story/anim/walk_tune.json"
const DEFAULT := {"lean": 0.0, "hips": 1.0, "arms": 1.0, "bob": 1.0}
## 막대: [키, 이름, 최소, 최대, 단위]
const SLIDERS := [
	["lean", "허리 숙임(도)", -6.0, 14.0, 0.5],
	["hips", "엉덩이 흔들림(배)", 0.0, 1.5, 0.05],
	["arms", "팔 흔들림(배)", 0.0, 1.5, 0.05],
	["bob", "위아래 출렁임(배)", 0.0, 1.5, 0.05],
]

static func load_values() -> Dictionary:
	var v := DEFAULT.duplicate()
	if FileAccess.file_exists(PATH):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary:
			for k: String in v:
				if (d as Dictionary).has(k):
					v[k] = float(d[k])
	return v

static func save_values(v: Dictionary) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(v, "\t"))

static func apply(src: Animation, v: Dictionary) -> Animation:
	var a := src.duplicate(true) as Animation
	var lean := deg_to_rad(float(v.get("lean", 0.0)))
	for t in a.get_track_count():
		var bone := String(a.track_get_path(t)).get_slice(":", 1)
		var ty := a.track_get_type(t)
		if ty == Animation.TYPE_POSITION_3D and bone == "Hips":
			var m := _mean_v(a, t)
			var kh := float(v.get("hips", 1.0))
			var kb := float(v.get("bob", 1.0))
			for j in a.track_get_key_count(t):
				var p: Vector3 = a.track_get_key_value(t, j)
				a.track_set_key_value(t, j, Vector3(m.x + (p.x - m.x) * kh, m.y + (p.y - m.y) * kb, p.z))
		elif ty == Animation.TYPE_ROTATION_3D:
			var k := 1.0
			var add := 0.0
			match bone:
				"Hips": k = float(v.get("hips", 1.0))
				"Spine": add = lean * 0.6
				"Chest": add = lean * 0.4
				"Neck": add = -lean * 0.6
				"LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm": k = float(v.get("arms", 1.0))
			if is_equal_approx(k, 1.0) and is_zero_approx(add):
				continue
			var mq := _mean_q(a, t)
			var r := Quaternion(Vector3.RIGHT, add)
			for j in a.track_get_key_count(t):
				var q: Quaternion = a.track_get_key_value(t, j)
				a.track_set_key_value(t, j, (r * mq.slerp(q, k)).normalized() if not is_equal_approx(k, 1.0) else (r * q).normalized())
	return a

static func _mean_v(a: Animation, t: int) -> Vector3:
	var s := Vector3.ZERO
	var n := a.track_get_key_count(t)
	for j in n:
		s += a.track_get_key_value(t, j)
	return s / maxf(1.0, n)

static func _mean_q(a: Animation, t: int) -> Quaternion:
	var q0: Quaternion = a.track_get_key_value(t, 0)
	var s := Vector4.ZERO
	for j in a.track_get_key_count(t):
		var q: Quaternion = a.track_get_key_value(t, j)
		if q.dot(q0) < 0.0:
			q = -q
		s += Vector4(q.x, q.y, q.z, q.w)
	s = s.normalized()
	return Quaternion(s.x, s.y, s.z, s.w)
