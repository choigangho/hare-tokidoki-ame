class_name ShioriCurl10
extends Node3D
## 방공호에서 웅크린 시오리. 놓고 쓰면 됨(앞 = +z, 원점 = 엉덩이 밑 바닥):
##   var s := ShioriCurl10.new(); add_child(s); s.global_position = 바닥 자리
##   s.sob() / s.still()          흐느낌 / 숨만
##   s.raise(camera)              1초 만에 고개 들고 camera 를 빤히 봄(눈빛 없음·깜빡임 없음). raise(camera, 1.2) = 더 빠르게
##   s.talk(0.0~1.0)              입 벌림(목소리 크기)
##   s.lower()                    다시 묻기 3초
const BODY := "res://game10/chars/shiori_film/shiori.vrm"
const LIB := "res://game10/anim/shiori/crouch.res"
const HAIR_PULL := 0.8          # 머리카락을 아래로 당기는 힘
var model: Node3D
var ap: AnimationPlayer
var face: MeshInstance3D
var look: Look

class Look extends SkeletonModifier3D:      # 고개는 애니 그대로(반쯤 숙임), 눈알만 target 을 치켜봄
	var target: Node3D
	var w := 0.0
	var tilt := 0.0      # 고개를 더 숙임(도)
	var trim := 0.72     # 눈 앞 가닥을 이만큼 짧게(올려다볼 때만)
	var part := Vector2(8.0, 0.0)
	var lim := 9.0      # 눈알이 돌아갈 수 있는 각도(크면 눈동자가 눈꺼풀 밑으로 숨음)
	var _ids := {}
	func _process_modification_with_delta(_dt: float) -> void:
		var sk := get_skeleton()
		if sk == null or target == null or w < 0.001: return
		# 눈을 덮던 앞머리 두 가닥을 미간 쪽으로 모아 눈이 사이로 보이게
		var hb := sk.find_bone("Head"); var hg := sk.get_bone_global_pose(hb)
		if tilt != 0.0: hg.basis = Basis((hg.basis * sk.get_bone_global_rest(hb).basis.inverse() * Vector3.RIGHT).normalized(), deg_to_rad(tilt) * w) * hg.basis; sk.set_bone_global_pose(hb, hg)
		var ax0 := (hg.basis * sk.get_bone_global_rest(hb).basis.inverse() * Vector3(0, 0, 1)).normalized()
		for q: Array in [["J_Sec_Hair1_01", -part.x], ["J_Sec_Hair1_03", part.x], ["J_Sec_Hair1_06", part.y], ["J_Sec_Hair1_02", -part.y], ["J_Sec_Hair1_05", 0.0]]:
			var hi := sk.find_bone(q[0])
			if hi < 0: continue
			var pr := sk.get_bone_parent(hi); var g := sk.get_bone_global_pose(pr) * sk.get_bone_rest(hi)
			sk.set_bone_global_pose(hi, Transform3D((Basis(ax0, deg_to_rad(q[1]) * w) * g.basis).scaled_local(Vector3.ONE * (1.0 - trim * w)), g.origin))
		for b: Array in [["LeftEye", 1.0, lim], ["RightEye", 1.0, lim - 2.0]]:
			if not _ids.has(b[0]): _ids[b[0]] = sk.find_bone(b[0])
			var i: int = _ids[b[0]]
			if i < 0: continue
			var g := sk.get_bone_global_pose(i)
			var fwd := (g.basis * sk.get_bone_global_rest(i).basis.inverse() * Vector3(0, 0, 1)).normalized()      # 쉬는 자세의 앞(+z)
			var eye := g.origin + (Vector3(0, 0.06, 0) if b[0] in ["Neck", "Head"] else Vector3.ZERO)
			var to := (sk.global_transform.affine_inverse() * target.global_position - eye).normalized()
			var ax := fwd.cross(to)
			if ax.length() < 0.0005: continue
			var an := minf(fwd.angle_to(to) * float(b[1]), deg_to_rad(b[2])) * w
			sk.set_bone_global_pose(i, Transform3D(Basis(ax.normalized(), an) * g.basis, g.origin))

func _ready() -> void:
	model = (load(BODY) as PackedScene).instantiate()
	var sec := model.get_node_or_null("secondary")
	if sec: _hair(sec)
	add_child(model)
	if sec: sec.set("springbone_add_force", Vector3(0, -HAIR_PULL, 0))
	for c in model.find_children("SkirtKeep", "", true, false): c.set("sit", 1.0)
	face = model.find_child("Face", true, false) as MeshInstance3D
	look = Look.new(); (model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D).add_child(look)
	look.get_parent().move_child(look, 0)
	ap = AnimationPlayer.new(); model.add_child(ap); ap.root_node = ap.get_path_to(model)
	ap.add_animation_library("b", load(LIB)); ap.play("b/crouch_still")

## 긴 머리가 구부린 등을 뚫지 않게: 등·가슴 부딪힘 공을 옷 두께만큼 키우고 빠진 자리를 채움
func _hair(sec: Node) -> void:
	var seen := {}
	var keep: Array = sec.get("spring_bones").duplicate(); keep.clear()
	for sb in sec.get("spring_bones"):      # 눈 앞 가닥은 흔들림에서 빼고 Look 이 맡음
		if sb and sb.joint_nodes.size() and sb.joint_nodes[0] in ["J_Sec_Hair1_01", "J_Sec_Hair1_03", "J_Sec_Hair1_06", "J_Sec_Hair1_02", "J_Sec_Hair1_05"]: continue
		keep.append(sb)
	sec.set("spring_bones", keep)
	if model.get("spring_bones") != null: model.set("spring_bones", keep)
	for sb in sec.get("spring_bones"):
		if sb == null: continue
		if sb.comment == "Hair" or (sb.joint_nodes.size() and "Hair" in sb.joint_nodes[0]): sb.drag_force_scale = 1.9      # 출렁임 줄임(0.4 → 0.76)
		for gp in sb.collider_groups:
			if seen.has(gp) or gp.has_meta("thick"): continue
			seen[gp] = true; gp.set_meta("thick", true)
			var extra := false
			for c in gp.colliders:
				if c.bone in ["Spine", "UpperChest"]: c.radius *= 1.28
				if c.bone == "Spine": extra = true
			if extra:
				for q: Array in [["Chest", Vector3(0, 0.0, 0.0), 0.135], ["Chest", Vector3(0.05, 0.07, 0.01), 0.125], ["Chest", Vector3(-0.05, 0.07, 0.01), 0.125], ["UpperChest", Vector3(0, 0.07, 0.0), 0.115]]:
					var c: Resource = gp.colliders[0].duplicate(); c.bone = q[0]; c.offset = q[1]; c.radius = q[2]; gp.colliders.append(c)

func _shape(n: String, v: float) -> void:
	if face == null: return
	var i := face.find_blend_shape_by_name("Fcl_" + n)
	if i >= 0: face.set_blend_shape_value(i, v)

## 미친 듯이 크게 뜬 눈: 작은 눈동자 둘레로 흰자, 눈가 핏줄, 빛 없음, 눈썹은 위로
const GLARE := {"EYE_Highlight_Hide": 1.0, "EYE_Surprised": 0.1, "EYE_Spread": 1.0, "EYE_Angry": -0.5, "BRW_Surprised": 2.0}
var glare_over := {}
var _mats := {}
func _glare(on: bool) -> void:
	for k: String in GLARE: _shape(k, float(glare_over.get(k, GLARE[k])) if on else 0.0)
	for s in face.mesh.get_surface_count():
		var m := face.get_active_material(s) as StandardMaterial3D
		if m == null: continue
		for q: Array in [["EyeIris", "glare_iris"], ["EyeWhite", "glare_white"]]:
			if not m.resource_name.containsn(q[0]): continue
			if not _mats.has(s): _mats[s] = m
			if on:
				var d := (_mats[s] as StandardMaterial3D).duplicate() as StandardMaterial3D
				d.albedo_texture = load("res://game10/chars/shiori/eye/%s.png" % q[1])
				if q[0] == "EyeIris": d.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; d.alpha_scissor_threshold = 0.4
				d.roughness = 1.0; d.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
				face.set_surface_override_material(s, d)
			else: face.set_surface_override_material(s, _mats[s])

func sob() -> void: ap.play("b/crouch_sob", 0.4)
func still() -> void: ap.play("b/crouch_still", 0.4)

func raise(target: Node3D, speed := 1.0) -> void:
	look.target = target
	_glare(true)
	ap.play("b/crouch_raise", 0.1, speed)
	create_tween().tween_property(look, "w", 1.0, 0.25 / speed).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await ap.animation_finished
	ap.play("b/crouch_stare")

func lower(speed := 1.0) -> void:
	create_tween().tween_property(look, "w", 0.0, 2.0 / speed)
	ap.play("b/crouch_lower", 0.2, speed); await ap.animation_finished
	_glare(false); still()

func talk(v: float) -> void: _shape("MTH_A", clampf(v, 0.0, 1.0) * 0.6)
