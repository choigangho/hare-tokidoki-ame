extends SceneTree
## 가져온(휴머노이드로 리타깃된) UAL glb 에서 애니만 뽑아 modules/story/anim/ual.res(AnimationLibrary)로 저장.
## 트랙 경로는 VRM 모델 뿌리 기준 "GeneralSkeleton:뼈" 로 맞춤. Skin10 의 MOVE 이름(…_Loop)도 함께 붙임.
const SRC := "res://modules/story/anim/ual/UAL1_Standard.glb"
const OUT := "res://modules/story/anim/ual.res"
const LOOPS := ["Idle", "Idle_Talking", "Walk", "Walk_Formal", "Jog_Fwd", "Sprint", "Crouch_Idle", "Crouch_Fwd", "Sitting_Idle", "Sitting_Talking", "Swim_Idle", "Swim_Fwd"]
const ALIAS := {"Jog_Fwd": "Jog_Fwd_Loop", "Sprint": "Sprint_Loop"}
## UAL 서기·걷기는 몸을 숙인 운동 자세(주먹 쥠) → 시오리용 차분한 판을 따로 만듦.
## 값 = 쉬는 자세(rest)에서 벗어난 정도를 얼마나 남길지(0 = 곧게, 1 = 그대로). 손가락은 살짝만 굽힘.
const CALM := {
	"Idle": ["Idle_Calm", {"Spine": 0.25, "Chest": 0.25, "UpperChest": 0.25, "Neck": 0.2, "Head": 0.2, "Shoulder": 0.4, "LowerArm": 0.5, "Finger": 0.35, "UpperLeg": 0.35, "LowerLeg": 0.35, "Foot": 0.35, "Hips": 0.5, "HipsPos": 0.35}],
	"Walk_Formal": ["Walk_Calm", {"Spine": 0.4, "Chest": 0.4, "UpperChest": 0.4, "Neck": 0.3, "Head": 0.3, "Shoulder": 0.5, "Finger": 0.35}],
}
const CALM_ALIAS := {"Idle_Calm": "Idle_Loop", "Walk_Calm": "Walk_Loop"}
## Mixamo(여자 동작, modules/story/anim/mixamo/*.fbx, mixamo_import.py 로 리타깃) 가 있으면 moves.res 로 따로 저장.
## MoveLibrary 가 UAL 로 만든 _F 판 위에 얹음. 재배포 금지라 fbx 와 moves.res 는 저장소에 올리지 않고 ual.res 에도 섞지 않음.
## 파일 이름 → [라이브러리 이름, 되풀이]
const MIXAMO := {
	"F_Walk": ["Mx_Walk", true], "F_WalkStart": ["Mx_WalkStart", false], "F_WalkStop": ["Mx_WalkStop", false],
	"F_Idle": ["Mx_F_Idle", true], "F_StandIdle": ["Mx_F_StandIdle", true], "BreathIdle": ["Mx_BreathIdle", true],
	"LookAround": ["Mx_LookAround", true], "StandLookAround": ["Mx_StandLookAround", true],
}
## 서기(Idle_Loop_F)는 이 순서로 처음 있는 것
const MIXAMO_IDLE := ["LookAround", "F_StandIdle"]   # StandLookAround 는 팔을 휘둘러 뺌
const FINGERS := ["Thumb", "Index", "Middle", "Ring", "Little"]

func _init() -> void:
	var s: Node = (load(SRC) as PackedScene).instantiate()
	var ap := s.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var lib := AnimationLibrary.new()
	var sk := s.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for nm: StringName in ap.get_animation_list():
		if nm == &"RESET" or nm == &"A_TPose":
			continue
		var a := (ap.get_animation(nm).duplicate(true)) as Animation
		for t in range(a.get_track_count() - 1, -1, -1):
			var p := String(a.track_get_path(t))
			var i := p.find(":")
			var bone := p.substr(i + 1) if i >= 0 else ""
			var ty := a.track_get_type(t)
			# 휴머노이드 밖 뼈(손가락 끝 _leaf 등)·엉덩이 말고 위치·크기 트랙은 버림(몸 비율이 달라 늘어남)
			if i < 0 or bone.contains("_") or ty == Animation.TYPE_SCALE_3D or (ty == Animation.TYPE_POSITION_3D and bone != "Hips"):
				a.remove_track(t)
				continue
			a.track_set_path(t, NodePath("GeneralSkeleton:" + bone))
		a.loop_mode = Animation.LOOP_LINEAR if LOOPS.has(String(nm)) else Animation.LOOP_NONE
		lib.add_animation(nm, a)
		if ALIAS.has(String(nm)):
			lib.add_animation(StringName(ALIAS[String(nm)]), a)
	for src: String in CALM:
		var c := (lib.get_animation(StringName(src)).duplicate(true)) as Animation
		var k: Dictionary = CALM[src][1]
		for t in c.get_track_count():
			var bone := String(c.track_get_path(t)).get_slice(":", 1)
			if c.track_get_type(t) == Animation.TYPE_POSITION_3D and bone == "Hips" and k.has("HipsPos"):
				# 다리를 펴면 엉덩이도 덜 내려가야 발이 땅에 박히지 않음(높이만 쉬는 자세 쪽으로)
				var ry: float = sk.get_bone_rest(sk.find_bone("Hips")).origin.y / sk.motion_scale
				for j in c.track_get_key_count(t):
					var p: Vector3 = c.track_get_key_value(t, j)
					p.y = lerpf(ry, p.y, float(k["HipsPos"]))
					c.track_set_key_value(t, j, p)
				continue
			if c.track_get_type(t) != Animation.TYPE_ROTATION_3D:
				continue
			var f := 1.0
			for key: String in k:
				var hit := bone.ends_with(key) or bone == key
				if key == "Finger":
					hit = FINGERS.any(func(x: String) -> bool: return bone.contains(x))
				if hit and not (key == "Chest" and bone.ends_with("UpperChest")):
					f = float(k[key])
			if f >= 1.0:
				continue
			var rest := sk.get_bone_rest(sk.find_bone(bone)).basis.get_rotation_quaternion()
			for j in c.track_get_key_count(t):
				var q: Quaternion = c.track_get_key_value(t, j)
				c.track_set_key_value(t, j, rest.slerp(q, f))
		c.loop_mode = Animation.LOOP_LINEAR
		lib.add_animation(StringName(CALM[src][0]), c)
		lib.add_animation(StringName(CALM_ALIAS[CALM[src][0]]), c)
	# 인물 결(Skin10.STYLE): _F = 여자(팔을 몸 가까이·작게 흔듦), _Old = 나이 든 사람(등을 조금 굽히고 팔 적게)
	_style(lib, "Walk_Calm", "Idle_Calm", "Walk_Loop_F", {"Shoulder": 0.5, "UpperArm": 0.5, "LowerArm": 0.45, "Hand": 0.5}, {})
	_style(lib, "Idle_Calm", "Idle_Calm", "Idle_Loop_F", {}, {})
	_lookaround(lib, "Idle_Loop_F", 14.0)
	_style(lib, "Walk_Calm", "Idle_Calm", "Walk_Loop_Old", {"Shoulder": 0.6, "UpperArm": 0.6, "LowerArm": 0.6, "Hand": 0.6}, {"Spine": 0.85, "Chest": 0.8, "Neck": 0.6, "Head": 0.5})
	_style(lib, "Idle_Calm", "Idle_Calm", "Idle_Loop_Old", {}, {"Spine": 0.6, "Chest": 0.6, "UpperChest": 0.5, "Neck": 0.4, "Head": 0.3})
	var mx := AnimationLibrary.new()
	_mixamo(mx)
	if not mx.get_animation_list().is_empty():
		print("[anim] mixamo/moves.res 애니 %d 개, 저장 %d" % [mx.get_animation_list().size(), ResourceSaver.save(mx, MoveLibrary.LOCAL, ResourceSaver.FLAG_COMPRESS)])
	print("[anim] ual.res 애니 %d 개, 저장 %d" % [lib.get_animation_list().size(), ResourceSaver.save(lib, OUT, ResourceSaver.FLAG_COMPRESS)])
	var w := lib.get_animation(&"Walk")
	print("[anim] Walk 길이 %.2f, 트랙 %d, 예: %s" % [w.length, w.get_track_count(), w.track_get_path(0)])
	s.free()
	quit()


## src 를 복사해 name 으로: arms 의 뼈는 pose(애니 첫 자세) 쪽으로 당김(값 = src 를 얼마나 남길지),
## keep 의 뼈는 원본 UAL(숙인 자세) 쪽으로 값만큼 되돌림
func _style(lib: AnimationLibrary, src: String, pose: String, name: String, arms: Dictionary, keep: Dictionary) -> void:
	var a := (lib.get_animation(StringName(src)).duplicate(true)) as Animation
	var p := lib.get_animation(StringName(pose))
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_ROTATION_3D:
			continue
		var bone := String(a.track_get_path(t)).get_slice(":", 1)
		var f := 1.0
		var hit := false
		for key: String in arms:
			if _match(bone, key):
				f = float(arms[key]); hit = true
		if hit:
			var pt := p.find_track(a.track_get_path(t), Animation.TYPE_ROTATION_3D)
			if pt < 0:
				continue
			var q0: Quaternion = p.rotation_track_interpolate(pt, 0.0)
			for j in a.track_get_key_count(t):
				a.track_set_key_value(t, j, q0.slerp(a.track_get_key_value(t, j), f))
			continue
		for key: String in keep:
			if _match(bone, key):
				# Calm(곧게) → 원본(숙인 운동 자세) 쪽으로 값만큼 되돌림: 나이 든 사람의 굽은 등
				var o := lib.get_animation(&"Walk_Formal" if src.begins_with("Walk") else &"Idle")
				var ot := o.find_track(a.track_get_path(t), Animation.TYPE_ROTATION_3D)
				if ot < 0:
					continue
				for j in a.track_get_key_count(t):
					var tm := a.track_get_key_time(t, j)
					a.track_set_key_value(t, j, (a.track_get_key_value(t, j) as Quaternion).slerp(o.rotation_track_interpolate(ot, tm), float(keep[key])))
	a.loop_mode = Animation.LOOP_LINEAR
	lib.add_animation(StringName(name), a)

func _match(bone: String, key: String) -> bool:
	if key == "Finger":
		return FINGERS.any(func(x: String) -> bool: return bone.contains(x))
	if key == "Chest" and bone.ends_with("UpperChest"):
		return false
	if key == "Hand" and FINGERS.any(func(x: String) -> bool: return bone.contains(x)):
		return false
	return bone == key or bone.ends_with(key)


## 서 있을 때 가끔 둘러봄: src 를 dur 초 동안 되풀이하며 목·머리를 천천히 좌우·위로 돌리고 몸무게를 옮김
## 키: (초, 좌우 도(+왼쪽), 위아래 도(+숙임))
const LOOK := [[0.0, 0, 0], [2.5, 0, 0], [3.6, 28, -4], [5.6, 30, -6], [6.8, 0, 2], [8.6, 0, 3], [9.8, -22, 6], [11.6, -18, 4], [12.8, 0, 0], [14.0, 0, 0]]
func _lookaround(lib: AnimationLibrary, src: String, dur: float) -> void:
	var s := lib.get_animation(StringName(src))
	var a := Animation.new()
	a.length = dur
	a.loop_mode = Animation.LOOP_LINEAR
	var step := 1.0 / 15.0
	for t in s.get_track_count():
		var path := s.track_get_path(t)
		var ty := s.track_get_type(t)
		if ty != Animation.TYPE_ROTATION_3D and ty != Animation.TYPE_POSITION_3D:
			continue
		var bone := String(path).get_slice(":", 1)
		var nt := a.add_track(ty)
		a.track_set_path(nt, path)
		var share := 0.4 if bone == "Neck" else (0.6 if bone == "Head" else (0.15 if bone == "UpperChest" else 0.0))
		var tm := 0.0
		while tm <= dur + 0.001:
			var st := fmod(tm, s.length)
			if ty == Animation.TYPE_POSITION_3D:
				var v: Vector3 = s.position_track_interpolate(t, st)
				v.x += sin(tm / dur * TAU) * 0.012          # 몸무게를 천천히 좌우로
				a.position_track_insert_key(nt, tm, v)
			else:
				var q: Quaternion = s.rotation_track_interpolate(t, st)
				if share > 0.0:
					var lk := _look_at(tm)
					q = q * Quaternion(Vector3.UP, deg_to_rad(lk.x * share)) * Quaternion(Vector3.RIGHT, deg_to_rad(lk.y * share))
				a.rotation_track_insert_key(nt, tm, q)
			tm += step
	lib.add_animation(StringName(src), a)

func _look_at(tm: float) -> Vector2:
	for i in range(LOOK.size() - 1):
		var k0: Array = LOOK[i]
		var k1: Array = LOOK[i + 1]
		if tm <= float(k1[0]):
			var u := smoothstep(float(k0[0]), float(k1[0]), tm)
			return Vector2(lerpf(float(k0[1]), float(k1[1]), u), lerpf(float(k0[2]), float(k1[2]), u))
	return Vector2.ZERO


func _mixamo(lib: AnimationLibrary) -> void:
	var got := {}
	for f: String in MIXAMO:
		var path := "res://modules/story/anim/mixamo/%s.fbx" % f
		if not ResourceLoader.exists(path):
			continue
		var sc: Node = (load(path) as PackedScene).instantiate()
		var ap := sc.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var a := (ap.get_animation(ap.get_animation_list()[0]).duplicate(true)) as Animation
		for t in range(a.get_track_count() - 1, -1, -1):
			var p := String(a.track_get_path(t))
			var i := p.find(":")
			var bone := p.substr(i + 1) if i >= 0 else ""
			var ty := a.track_get_type(t)
			if i < 0 or bone.contains("_") or ty == Animation.TYPE_SCALE_3D or (ty == Animation.TYPE_POSITION_3D and bone != "Hips"):
				a.remove_track(t)
				continue
			a.track_set_path(t, NodePath("GeneralSkeleton:" + bone))
		var e: Array = MIXAMO[f]
		a.loop_mode = Animation.LOOP_LINEAR if e[1] else Animation.LOOP_NONE
		lib.add_animation(StringName(e[0]), a)
		got[f] = a
		print("[anim] Mixamo %s → %s (%.2f 초, 트랙 %d)" % [f, e[0], a.length, a.get_track_count()])
		sc.free()
	# 걷기: 원본(Mx_Walk)에 걸음 다듬기 값(WalkTuner 에서 정함)을 구움
	if got.has("F_Walk"):
		lib.add_animation(&"Walk_Loop_F", WalkTune.apply(got["F_Walk"], WalkTune.load_values()))
		print("[anim] Walk_Loop_F ← Mx_Walk + ", WalkTune.load_values())
	# 서기: 여자 서기 → 둘러보기를 이어 붙인 한 바퀴(이음매는 0.5 초 사이 보간)
	var parts: Array[Animation] = []
	for f: String in MIXAMO_IDLE:
		if got.has(f):
			parts.append(got[f])
	if not parts.is_empty():
		lib.add_animation(&"Idle_Loop_F", _chain(parts, 0.5))
		print("[anim] Idle_Loop_F ← Mixamo ", MIXAMO_IDLE.filter(func(f): return got.has(f)), " (%.1f 초)" % lib.get_animation(&"Idle_Loop_F").length)


## 여러 동작을 차례로 잇는다. 엉덩이는 각 조각 첫 자리를 기준(xz)으로 맞춰 미끄러지지 않게.
func _chain(parts: Array[Animation], gap: float) -> Animation:
	var out := Animation.new()
	out.loop_mode = Animation.LOOP_LINEAR
	var t0 := 0.0
	for a in parts:
		for t in a.get_track_count():
			var path := a.track_get_path(t)
			var ty := a.track_get_type(t)
			var o := out.find_track(path, ty)
			if o < 0:
				o = out.add_track(ty)
				out.track_set_path(o, path)
			var base := Vector3.ZERO
			if ty == Animation.TYPE_POSITION_3D and a.track_get_key_count(t) > 0:
				var v0: Vector3 = a.track_get_key_value(t, 0)
				base = Vector3(v0.x, 0, v0.z)
			for k in a.track_get_key_count(t):
				var v: Variant = a.track_get_key_value(t, k)
				if ty == Animation.TYPE_POSITION_3D:
					v = (v as Vector3) - base
				out.track_insert_key(o, t0 + a.track_get_key_time(t, k), v)
		t0 += a.length + gap
	out.length = t0
	return out
