extends Node
## 방공호 장면 시오리 동작 → game10/anim/shiori/crouch.res
##   crouch_sob 흐느낌(되풀이 4초) · crouch_still 숨만(되풀이) · crouch_raise 고개 들기 1초 · crouch_stare 든 채 멈춤 · crouch_lower 다시 묻기 3초
## 뼈가 향할 쪽을 몸 좌표(앞 +z, 위 +y, m)로 적으면 회전으로 바꿈. 팔·다리는 두 뼈 IK.
const BODY := "res://game10/chars/shiori_film/shiori.vrm"
var sk: Skeleton3D
var G := {}      # 뼈 이름 → 이번 자세의 전역 변환
func gr(n: String) -> Transform3D: return sk.get_bone_global_rest(sk.find_bone(n))
func par(n: String) -> String: return sk.get_bone_name(sk.get_bone_parent(sk.find_bone(n)))
func base(n: String) -> Transform3D:      # 부모가 움직인 만큼만 따라간 자리
	var p := par(n)
	return (G[p] if G.has(p) else gr(p)) * sk.get_bone_rest(sk.find_bone(n))
func turn(n: String, e: Vector3) -> void:      # 부모 좌표가 아니라 몸 좌표로 e(도) 만큼 더 돌림
	var t := base(n)
	var pb: Basis = (G[par(n)] as Transform3D).basis * gr(par(n)).basis.inverse() if G.has(par(n)) else Basis()
	t.basis = pb * Basis.from_euler(e * PI / 180.0) * pb.inverse() * t.basis
	G[n] = t
func aim(n: String, child: String, to: Vector3, pole: Vector3) -> void:      # n→child 축을 to 로, 굽는 쪽을 pole 로
	var t := base(n); var rest := gr(n)
	var d0 := (gr(child).origin - rest.origin).normalized()
	var p0 := Vector3(0, 0, 1)                       # 쉬는 자세에서 무릎 앞(+z) / 팔꿈치는 뒤(-z)
	if n.contains("Arm"): p0 = Vector3(0, 0, -1)
	var f := func(d: Vector3, p: Vector3) -> Basis:
		var x := d.normalized(); var z := (p - x * p.dot(x)).normalized(); return Basis(x, z.cross(x), z)
	t.basis = (f.call((to - t.origin), pole) as Basis) * (f.call(d0, p0) as Basis).inverse() * rest.basis
	G[n] = t
func limb(a: String, b: String, c: String, goal: Vector3, pole: Vector3) -> void:
	var o := base(a).origin
	var l1 := gr(a).origin.distance_to(gr(b).origin); var l2 := gr(b).origin.distance_to(gr(c).origin)
	var d := goal - o; var L := clampf(d.length(), absf(l1 - l2) + 0.005, l1 + l2 - 0.002); var u := d.normalized()
	var x := (l1 * l1 - l2 * l2 + L * L) / (2.0 * L); var h := sqrt(maxf(l1 * l1 - x * x, 0.0))
	var pp := (pole - o); pp = (pp - u * pp.dot(u)).normalized()
	var el := o + u * x + pp * h
	var k := pp if not a.contains("Arm") else pp
	aim(a, b, el, k); aim(b, c, o + u * L, k)
## up 0 묻음 ~ 1 반쯤 들어 올려다봄(허리는 거의 그대로) · br 등으로 쉬는 숨(도) · sh 어깨 들썩임(도) · rl 고개 갸웃(도) · lead 목이 머리보다 먼저(0~1)
func pose(up: float, br: float, sh := 0.0, rl := 0.0, head := -1.0) -> Dictionary:
	if head < 0.0: head = up
	G.clear()
	var hips := gr("Hips"); hips.origin = Vector3(0, 0.150, -0.01); hips.basis = Basis.from_euler(Vector3(deg_to_rad(-8), 0, 0)) * hips.basis; G["Hips"] = hips
	turn("Spine", Vector3(22 - br * 0.2, 0, 0)); turn("Chest", Vector3(18 - br * 0.4, 0, 0)); turn("UpperChest", Vector3(14 - br * 0.4, 0, 0))
	for s in ["Left", "Right"]:
		var g := 1.0 if s == "Left" else -1.0
		limb(s + "UpperLeg", s + "LowerLeg", s + "Foot", Vector3(0.060 * g, 0.107, 0.415), Vector3(0.055 * g, 0.9, 0.5))
		var ft := base(s + "Foot"); ft.basis = Basis.from_euler(Vector3(0, deg_to_rad(4 * g), 0)) * gr(s + "Foot").basis; G[s + "Foot"] = ft
		turn(s + "Shoulder", Vector3(0, -16 * g, (-5 + sh) * g))
		var y := 0.470 + (0.018 if s == "Left" else -0.012)
		limb(s + "UpperArm", s + "LowerArm", s + "Hand", Vector3(-0.060 * g, y, 0.300 + (0.012 if s == "Left" else -0.015)), Vector3(0.42 * g, 0.33, 0.20))
		turn(s + "Hand", Vector3(0, 8 * g, -32 * g))
		for fi in ["Index", "Middle", "Ring", "Little"]:
			for j in ["Proximal", "Intermediate", "Distal"]: turn(s + fi + j, Vector3(0, 0, -g * [18.0, 24.0, 16.0][["Proximal", "Intermediate", "Distal"].find(j)]))
	turn("Neck", Vector3(lerpf(22, 35, up) + br * 0.6, 0, rl * 0.4))      # 이마는 팔에 얹혀 있으니 등이 움직인 만큼 목이 되돌림
	turn("Head", Vector3(lerpf(28, -52, head) + br * 0.4, 0, 4 + rl * 0.6))
	return G.duplicate()
func write(lib: AnimationLibrary, nm: String, ln: float, loop: bool, f: Callable) -> void:
	var a := Animation.new(); a.length = ln; a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var n := int(ln * 30.0); var tr := {}
	for i in n + 1:
		var t := ln * i / n; var P: Dictionary = f.call(t)
		for b: String in P:
			if not tr.has(b): tr[b] = a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(tr[b], NodePath("%GeneralSkeleton:" + b))
			var pa := par(b); var pt: Transform3D = P[pa] if P.has(pa) else gr(pa)
			a.rotation_track_insert_key(tr[b], t, (pt.affine_inverse() * P[b]).basis.get_rotation_quaternion())
		if not tr.has("@"): tr["@"] = a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(tr["@"], NodePath("%GeneralSkeleton:Hips"))
		a.position_track_insert_key(tr["@"], t, (gr(par("Hips")).affine_inverse() * P["Hips"]).origin)
	lib.add_animation(nm, a)
func _ready() -> void:
	var m := (load(BODY) as PackedScene).instantiate(); add_child(m); sk = m.find_children("*", "Skeleton3D", true, false)[0]
	var lib := AnimationLibrary.new()
	var br := func(t: float) -> float: return 1.6 * sin(t / 4.0 * TAU)
	write(lib, "crouch_still", 4.0, true, func(t): return pose(0.0, br.call(t)))
	# 8초에 흐느낌 두 번. 끊어 들이쉬며 어깨·등만 들썩(올라가기 0.12초, 내려오기 0.3초), 길게 내쉼. 고개는 팔에 붙어 거의 안 움직임
	var hits := [[0.4, 0.9], [0.85, 0.7], [1.25, 1.0], [4.9, 0.6], [5.4, 0.9]]
	write(lib, "crouch_sob", 8.0, true, func(t):
		var s := 0.0
		for q: Array in hits:
			var d: float = t - q[0]
			s += q[1] * (smoothstep(-0.16, 0.0, d) if d < 0.0 else 1.0 - smoothstep(0.0, 0.42, d))
		var deep := smoothstep(0.2, 1.4, t) * (1.0 - smoothstep(1.5, 3.8, t)) + 0.8 * smoothstep(4.6, 5.6, t) * (1.0 - smoothstep(5.7, 7.8, t))
		return pose(0.0, deep * 3.0 + s * 1.5, s * 4.0 + deep * 2.5))
	write(lib, "crouch_raise", 0.6, false, func(t):      # 몸은 그대로, 목·머리만 0.3초에 훅. 끝에서 살짝 지나쳤다 멎음
		var f := func(x: float) -> float: x = clampf(x, 0.0, 1.0); return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)
		var e: float = f.call(t / 0.32) + 0.05 * sin(clampf((t - 0.26) / 0.28, 0.0, 1.0) * PI)
		return pose(e, 0.0, 0.0, 3.0 * e))
	write(lib, "crouch_stare", 4.0, true, func(_t): return pose(1.0, 0.0, 0.0, 3.0))
	write(lib, "crouch_lower", 3.0, false, func(t): return pose(1.0 - smoothstep(0.1, 2.8, t), 0.0, 0.0, 3.0 * (1.0 - smoothstep(0.1, 2.8, t))))
	print("[bunker] 저장 ", ResourceSaver.save(lib, "res://game10/anim/shiori/crouch.res"))
	get_tree().quit()
