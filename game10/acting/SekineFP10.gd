class_name SekineFP10
extends Node3D
## 2036 세키네 1인칭 몸(코트·바지·구두 + 뼈대 손 + 손전등). 영화용.
##   var fp := SekineFP10.new(); add_child(fp); fp.setup(camera)       camera = 눈. 바닥은 floor_y(안 주면 눈 - 1.56)
##   fp.hold_torch() / fp.rummage() / fp.hands_down()                  손 자세(자연스럽게 넘어감)
##   fp.walk(속도 m/s)                                                  0 이면 서 있음
##   fp.light (SpotLight3D) · fp.switch_on(true/false)                  깜빡임은 밖에서 light.light_energy 를 만지면 됨
##   fp.sway (Vector3, m)                                               손 떨림·흔들림을 밖에서 더하는 곳
const BODY := "res://assets/chars_v10/sekine/SK_SekineFP.glb"
const HAND := "res://assets/chars_v10/hands/SM_HandRig_%s.glb"
const TORCH := "res://assets/props_v10/SM_Flashlight.glb"
var cam: Camera3D
var floor_y = null
var body: Node3D
var sk: Skeleton3D
var ap: AnimationPlayer
var torch: Node3D
var light: SpotLight3D
var sway := Vector3.ZERO
var torch_aim := Vector3.ZERO    # 손전등만 더 돌리기(도: 위아래, 좌우, 0)
var ik: ArmIK
var hands := {}
var body_yaw := 0.0
var _pose := "torch"
var _t := 0.0
var _pp := {}                    # 지금 손 자세(부드럽게 따라감)
const BULB_E := 1.7
var aim_dist := 3.0               # 빛이 시선과 만나는 거리(0 이면 손전등이 향한 그대로)
var spill: OmniLight3D            # 손에 번지는 약한 빛

class ArmIK extends SkeletonModifier3D:
	var want := {}               # "Right"/"Left" -> {pos, fwd(팔이 안 닿아도 됨), pole} 뼈대 공간
	var out := {}
	func _process_modification_with_delta(_d: float) -> void:
		var s := get_skeleton()
		for side: String in want:
			var w: Dictionary = want[side]
			var u := s.find_bone(side + "UpperArm"); var l := s.find_bone(side + "LowerArm"); var h := s.find_bone(side + "Hand")
			var a := s.get_bone_global_pose(u).origin
			var l1 := a.distance_to(s.get_bone_global_pose(l).origin); var l2 := s.get_bone_global_pose(l).origin.distance_to(s.get_bone_global_pose(h).origin)
			var d: Vector3 = w.pos - a; var dl := clampf(d.length(), 0.15, l1 + l2 - 0.004); d = d.normalized()
			var ca := clampf((l1 * l1 + dl * dl - l2 * l2) / (2.0 * l1 * dl), -1, 1)
			var pole: Vector3 = (w.pole - d * d.dot(w.pole)).normalized()
			var el := a + (d * ca + pole * sqrt(1.0 - ca * ca)) * l1
			var tip := a + d * dl
			_aim(s, u, el); _aim(s, l, tip)
			out[side] = {"elbow": el, "wrist": tip}
	func _aim(s: Skeleton3D, b: int, to: Vector3) -> void:      # 뼈의 +y 가 to 를 보게
		var g := s.get_bone_global_pose(b); var f := g.basis.y.normalized(); var t := (to - g.origin).normalized()
		var ax := f.cross(t)
		if ax.length() > 0.0001: s.set_bone_global_pose(b, Transform3D(Basis(ax.normalized(), f.angle_to(t)) * g.basis, g.origin))

func setup(camera: Camera3D) -> void:
	cam = camera
	body = (load(BODY) as PackedScene).instantiate(); add_child(body)
	sk = body.find_children("*", "Skeleton3D", true, false)[0]
	ap = AnimationPlayer.new(); body.add_child(ap); ap.root_node = ap.get_path_to(sk.get_parent())
	if ResourceLoader.exists("res://game10/anim/ual.res"): ap.add_animation_library("", load("res://game10/anim/ual.res"))
	ik = ArmIK.new(); sk.add_child(ik)
	ik.modification_processed.connect(_place_hands)
	for m in body.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D; mi.extra_cull_margin = 2.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # 머리 없는 그림자 안 보이게
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i).duplicate() as StandardMaterial3D
			if sm.resource_name in ["SK_Coat", "SK_Pants"] or sm.metallic < 0.01 and sm.roughness > 0.9:
				var n := FastNoiseLite.new(); n.frequency = 0.16; n.fractal_octaves = 3      # 모직 결
				var nt := NoiseTexture2D.new(); nt.noise = n; nt.seamless = true; nt.as_normal_map = true; nt.bump_strength = 5.0; nt.width = 256; nt.height = 256
				sm.uv1_triplanar = true; sm.uv1_scale = Vector3.ONE * 16.0; sm.normal_enabled = true; sm.normal_texture = nt; sm.normal_scale = 0.4
				sm.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.set_surface_override_material(i, sm)
	for side in ["Right", "Left"]:
		var rig: Node3D = (load(HAND % side[0]) as PackedScene).instantiate(); add_child(rig)
		for mi in rig.find_children("*", "MeshInstance3D", true, false):
			var sm := StandardMaterial3D.new(); sm.vertex_color_use_as_albedo = true; sm.roughness = 0.62; (mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; sm.albedo_color = Color(0.93, 0.90, 0.88); (mi as MeshInstance3D).material_override = sm
			(mi as MeshInstance3D).scale *= 1.0
		hands[side] = {"rig": rig, "sk": rig.find_children("*", "Skeleton3D", true, false)[0], "ap": rig.find_children("*", "AnimationPlayer", true, false)[0], "g": {}}
		_load_grips(hands[side])
	torch = (load(TORCH) as PackedScene).instantiate(); add_child(torch)
	light = SpotLight3D.new(); light.light_color = Color(1.0, 0.86, 0.66); light.light_energy = BULB_E; light.spot_range = 16.0; light.spot_angle = 27.0; light.spot_angle_attenuation = 1.6; light.spot_attenuation = 0.8; light.shadow_enabled = true; light.light_volumetric_fog_energy = 2.0
	for m in torch.find_children("*", "MeshInstance3D", true, false): (m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	torch.add_child(light); light.position = Vector3(0, 0, -0.112)
	spill = OmniLight3D.new(); spill.light_color = light.light_color; spill.light_energy = 0.12; spill.omni_range = 1.6; spill.shadow_enabled = false; torch.add_child(spill); spill.position = Vector3(0, 0.05, -0.16)
	hold_torch(); _pp = _pose_now(); walk(0.0)

## 손가락 자세 다섯 개를 뼈 회전으로 읽어 둠
func _load_grips(h: Dictionary) -> void:
	for a: String in (h.ap as AnimationPlayer).get_animation_list():
		h.ap.play(a); h.ap.seek(0.0, true)
		var q := {}
		for i in (h.sk as Skeleton3D).get_bone_count(): q[i] = h.sk.get_bone_pose_rotation(i)
		h.g[a.get_file()] = q
	h.ap.stop(); h.ap.active = false

func fingers(side: String, a: String, b: String, w: float) -> void:
	var h: Dictionary = hands[side]
	for i: int in h.g[a]:
		var n: String = h.sk.get_bone_name(i)
		if n.ends_with("Hand") or n.ends_with("LowerArm"): continue
		h.sk.set_bone_pose_rotation(i, (h.g[a][i] as Quaternion).slerp(h.g[b][i], w))

func hold_torch() -> void: _pose = "torch"
func rummage() -> void: _pose = "rummage"; _t = 0.0
func hands_down() -> void: _pose = "down"
func switch_on(v: bool) -> void:
	light.visible = v; spill.visible = v
	var s := torch.find_child("Switch", true, false) as Node3D
	if s: s.position.z = -0.0385 - (0.003 if v else 0.0)
	for m in torch.find_children("Bulb", "MeshInstance3D", true, false):
		var sm := (m as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
		sm.emission_energy_multiplier = 6.0 if v else 0.0
func walk(speed: float) -> void:
	if ap == null: return
	var n := "Walk_F" if speed > 0.1 and ap.has_animation("Walk_F") else "Idle_Loop" if ap.has_animation("Idle_Loop") else ""
	for c in ["Walk_Loop", "Walk"] if speed > 0.1 else ["Idle_Loop", "Idle"]:
		if n == "" and ap.has_animation(c): n = c
	if n != "": ap.play(n, 0.25, clampf(speed / 1.2, 0.5, 1.6) if speed > 0.1 else 1.0)

## 자세: 손목 자리(카메라 공간 m: x 오른쪽, y 위, z 뒤), 손 방향 f(손가락)·n(손등), 손가락
func _pose_now() -> Dictionary:
	var br := sin(_t * 1.5) * 0.004
	match _pose:
		"torch":
			return {"Right": [Vector3(0.17, -0.215 + br, -0.38), Vector3(-0.10, -0.55, -0.83), Vector3(0.97, 0.10, -0.18), "grip", 0.80],
				"Left": [Vector3(-0.26, -0.62, -0.08), Vector3(0.1, -0.75, -0.66), Vector3(-0.9, 0.3, -0.4), "relaxed", 1.0]}
		"rummage":
			var r := sin(_t * 5.2); var r2 := sin(_t * 3.1 + 1.0); var l := sin(_t * 4.6 + 2.0); var l2 := cos(_t * 2.7)
			return {"Right": [Vector3(0.13 + 0.05 * r2, -0.17 + 0.03 * r, -0.42 - 0.05 * r), Vector3(-0.35 + 0.2 * r2, -0.62, -0.70), Vector3(0.25, 0.74, -0.62), "grip", 0.35 + 0.30 * r],
				"Left": [Vector3(-0.14 + 0.05 * l2, -0.18 + 0.03 * l, -0.41 - 0.05 * l), Vector3(0.35 + 0.2 * l2, -0.62, -0.70), Vector3(-0.25, 0.74, -0.62), "grip", 0.35 + 0.30 * l]}
	return {"Right": [Vector3(0.26, -0.66, -0.06), Vector3(-0.1, -0.85, -0.5), Vector3(0.9, 0.2, -0.4), "relaxed", 1.0],
		"Left": [Vector3(-0.26, -0.66, -0.06), Vector3(0.1, -0.85, -0.5), Vector3(-0.9, 0.2, -0.4), "relaxed", 1.0]}

func _process(dt: float) -> void:
	if cam == null or not is_instance_valid(cam): return
	_t += dt
	var want := _pose_now(); var k := 1.0 - exp(-dt * 7.0)
	var ct := cam.global_transform.orthonormalized()
	var f := -ct.basis.z; var up := ct.basis.y
	var flat := Vector3(f.x, 0, f.z) if absf(f.y) < 0.9 else Vector3(up.x, 0, up.z) * signf(-f.y)
	var yaw := atan2(flat.x, flat.z)                            # 몸 앞 = +z
	body_yaw = lerp_angle(body_yaw, yaw, 1.0 - exp(-dt * 10.0)) if body.position != Vector3.ZERO else yaw
	var fy: float = floor_y if floor_y != null else ct.origin.y - 1.56
	fy = minf(fy, ct.origin.y - 1.50)                          # 쪼그려 눈이 낮아지면 어깨도 같이 내려감(발은 바닥 밑)
	var dir := Vector3(sin(body_yaw), 0, cos(body_yaw))
	var down := smoothstep(0.3, 1.2, -asin(clampf(f.y, -1, 1)))      # 내려다보면 몸을 뒤로 물려 배·다리까지 보이게
	body.global_transform = Transform3D(Basis(Vector3.UP, body_yaw).scaled(Vector3.ONE * 0.96), Vector3(ct.origin.x, fy, ct.origin.z) - dir * lerpf(0.11, 0.19, down))
	var inv := sk.global_transform.affine_inverse()
	# 손은 시선을 따르되 아래를 볼 때는 덜 따라감(턱 밑으로 파고들지 않게)
	var pitch := asin(clampf(f.y, -1, 1)); var hp := clampf(pitch, -0.45, 0.7)
	var hb := Basis(Vector3.UP, body_yaw + PI) * Basis(Vector3.RIGHT, hp)
	for side: String in want:
		for i in 3: _pp[side][i] = (_pp[side][i] as Vector3).lerp(want[side][i], k)
		_pp[side][4] = lerpf(_pp[side][4], want[side][4], k); _pp[side][3] = want[side][3]
		var sx := 1.0 if side == "Right" else -1.0
		ik.want[side] = {"pos": inv * (ct.origin + hb * (_pp[side][0] + sway)), "pole": inv.basis * (Basis(Vector3.UP, body_yaw + PI) * Vector3(0.38 * sx, -1.0, 0.1))}
		hands[side]["b"] = hb
		fingers(side, "relaxed" if _pp[side][3] == "relaxed" else "open", _pp[side][3], _pp[side][4])

func _place_hands() -> void:
	for side: String in hands:
		if not ik.out.has(side) or not hands[side].has("b"): continue
		var h: Dictionary = hands[side]; var o: Dictionary = ik.out[side]
		var wr := sk.global_transform * (o.wrist as Vector3); var el := sk.global_transform * (o.elbow as Vector3)
		var hf: Vector3 = ((h.b as Basis) * (_pp[side][1] as Vector3)).normalized(); var hn: Vector3 = (h.b as Basis) * (_pp[side][2] as Vector3)
		var arm := (wr - el).normalized()
		var hand_b := _basis(hf, hn); var arm_b := _basis(arm, hn)      # 아래팔 살은 소매 방향, 손만 손목에서 꺾음
		(h.rig as Node3D).global_transform = Transform3D(arm_b, wr)
		var bi: int = h.sk.find_bone(side + "Hand")
		var rest: Transform3D = h.sk.get_bone_global_rest(bi); var pr: Transform3D = h.sk.get_bone_global_rest(h.sk.get_bone_parent(bi))
		var rel := arm_b.inverse() * hand_b
		h.sk.set_bone_pose_rotation(bi, (pr.basis.inverse() * rel * rest.basis).get_rotation_quaternion())
		if side == "Right":
			var on := _pose == "torch"
			torch.visible = on
			if on:
				var tb := hand_b * Basis(Vector3.UP, deg_to_rad(GRIP_YAW)) * Basis(Vector3(0, 0, 1), deg_to_rad(90)) * Basis.from_euler(Vector3(deg_to_rad(torch_aim.x), deg_to_rad(torch_aim.y), 0))
				torch.global_transform = Transform3D(tb, wr + hand_b * GRIP_POS)
				spill.light_energy = 0.12 * light.light_energy / BULB_E
				if aim_dist > 0.0:
					var ct := cam.global_transform.orthonormalized(); var p := ct.origin - ct.basis.z * aim_dist + sway * 12.0
					light.global_basis = Basis.looking_at(p - light.global_position, ct.basis.y)
const GRIP_YAW := 48.0                              # 손바닥에 비스듬히
const GRIP_POS := Vector3(-0.012, -0.032, -0.078)

func _basis(fwd: Vector3, n: Vector3) -> Basis:      # -Z = fwd, +Y ≈ n
	var z := -fwd.normalized(); var x := n.cross(z).normalized()
	return Basis(x, z.cross(x), z)
