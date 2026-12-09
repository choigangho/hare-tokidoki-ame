extends SceneTree
## 가져온(휴머노이드로 리타깃된) UAL glb 에서 애니만 뽑아 game10/anim/ual.res(AnimationLibrary)로 저장.
## 트랙 경로는 VRM 모델 뿌리 기준 "GeneralSkeleton:뼈" 로 맞춤. Skin10 의 MOVE 이름(…_Loop)도 함께 붙임.
const SRC := "res://game10/anim/ual/UAL1_Standard.glb"
const OUT := "res://game10/anim/ual.res"
const LOOPS := ["Idle", "Idle_Talking", "Walk", "Walk_Formal", "Jog_Fwd", "Sprint", "Crouch_Idle", "Crouch_Fwd", "Sitting_Idle", "Sitting_Talking", "Swim_Idle", "Swim_Fwd"]
const ALIAS := {"Jog_Fwd": "Jog_Fwd_Loop", "Sprint": "Sprint_Loop"}
## UAL 서기·걷기는 몸을 숙인 운동 자세(주먹 쥠) → 시오리용 차분한 판을 따로 만듦.
## 값 = 쉬는 자세(rest)에서 벗어난 정도를 얼마나 남길지(0 = 곧게, 1 = 그대로). 손가락은 살짝만 굽힘.
const CALM := {
	"Idle": ["Idle_Calm", {"Spine": 0.25, "Chest": 0.25, "UpperChest": 0.25, "Neck": 0.2, "Head": 0.2, "Shoulder": 0.4, "LowerArm": 0.5, "Finger": 0.35, "UpperLeg": 0.35, "LowerLeg": 0.35, "Foot": 0.35, "Hips": 0.5, "HipsPos": 0.35}],
	"Walk_Formal": ["Walk_Calm", {"Spine": 0.4, "Chest": 0.4, "UpperChest": 0.4, "Neck": 0.3, "Head": 0.3, "Shoulder": 0.5, "Finger": 0.35}],
}
const CALM_ALIAS := {"Idle_Calm": "Idle_Loop", "Walk_Calm": "Walk_Loop"}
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
	print("[anim] ual.res 애니 %d 개, 저장 %d" % [lib.get_animation_list().size(), ResourceSaver.save(lib, OUT, ResourceSaver.FLAG_COMPRESS)])
	var w := lib.get_animation(&"Walk")
	print("[anim] Walk 길이 %.2f, 트랙 %d, 예: %s" % [w.length, w.get_track_count(), w.track_get_path(0)])
	s.free()
	quit()
