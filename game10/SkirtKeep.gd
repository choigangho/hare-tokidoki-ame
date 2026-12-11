class_name SkirtKeep
extends SkeletonModifier3D
## VRoid 치마 뼈는 허벅지에 붙어 있어 걸을 때 치마 앞이 허벅지째 들림.
## → 골반에 붙은 자리와 허벅지에 붙은 자리를 섞어, 다리가 치마를 미는 쪽만 조금 따라가게.
const PUSH := 0.95          # 다리가 미는 쪽(앞으로 나간 다리의 앞치마, 뒤로 간 다리의 뒤치마)
const REST := 0.15         # 안 미는 쪽
const SIDE := 0.5
const OUT_SIDE := 0.035    # 옆으로 디딜 때 옆판을 바깥으로 밀어 내는 m
const LIFT := 0.5         # 붙은 자리가 다리를 따라 올라가는 정도
const OUT := 0.045         # 다리를 크게 들 때 앞으로 밀어 내는 m
const SOFT := 45.0         # 천이 늦게 따라오는 정도(클수록 빨리)

## 앉기·웅크리기 0~1: 치마가 허벅지를 감싸 덮음(방공호 장면)
@export_range(0.0, 1.0) var sit := 0.0
var _list: Array = []      # [치마 뼈, 허벅지 뼈, 골반 뼈, 앞(1) 뒤(-1) 옆(0)]
var _last := {}

func _setup(sk: Skeleton3D) -> void:
	for b in sk.get_bone_count():
		var n := sk.get_bone_name(b)
		if not (n.begins_with("J_Sec_") and n.contains("_Skirt") and n.ends_with("_01") and not n.contains("_end")):
			continue
		var leg := sk.get_bone_parent(b)
		var dir := 1.0 if n.contains("Front") else (-1.0 if n.contains("Back") else 0.0)
		_list.append([b, leg, sk.get_bone_parent(leg), dir])

func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null: return
	if _list.is_empty(): _setup(sk)
	for e: Array in _list:
		var hips := sk.get_bone_global_pose(e[2])
		var leg := sk.get_bone_global_pose(e[1])
		var leg0 := hips * sk.get_bone_rest(e[1])          # 다리를 안 움직였을 때
		var rest := sk.get_bone_rest(e[0])
		var knee0 := sk.get_bone_global_rest(e[1])         # 쉬는 자세에서 다리 아래 방향
		var down := knee0.basis.inverse() * Vector3.DOWN
		var fwd: float = (hips.basis.inverse() * (leg.basis.orthonormalized() * down)).z
		var w := SIDE
		var sg := signf((leg0 * rest).origin.dot(hips.basis.x) - leg0.origin.dot(hips.basis.x)) if e[3] == 0.0 else 0.0   # 골반 기준 바깥쪽
		var lat: float = (hips.basis.inverse() * (leg.basis.orthonormalized() * down)).x * sg
		if e[3] != 0.0:
			w = lerpf(REST, PUSH, smoothstep(-0.15, 0.1, fwd * e[3]))
		w = lerpf(w, 1.0, sit)
		var g := (leg0 * rest).interpolate_with(leg * rest, w)
		g.origin = (leg0 * rest).origin.lerp((leg * rest).origin, w * lerpf(LIFT, 1.0, sit))      # 붙은 자리는 골반에 두고 방향만 다리를 따름(자리째 올라가던 것)
		var loc := hips.affine_inverse() * g
		loc.origin.z += (1.0 - sit) * e[3] * OUT * smoothstep(0.15, 0.6, fwd * e[3])      # 허벅지가 뚫지 않게 바깥으로
		loc.origin.x += (1.0 - sit) * sg * OUT_SIDE * smoothstep(-0.05, 0.2, absf(lat) + 0.5 * absf(fwd))
		loc.basis = loc.basis.orthonormalized() * Basis.from_scale(Vector3(1.0, 1.0 + 1.15 * sit, 1.0))      # 무릎 쪽으로 당겨 덮음
		if _last.has(e[0]) and dt > 0.0:
			loc = (_last[e[0]] as Transform3D).interpolate_with(loc, 1.0 - exp(-SOFT * dt))
		_last[e[0]] = loc
		sk.set_bone_global_pose(e[0], hips * loc)
