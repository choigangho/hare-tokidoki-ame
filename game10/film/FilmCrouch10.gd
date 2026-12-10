class_name FilmCrouch10
extends SkeletonModifier3D
## 시오리 웅크림(体育座り): 벽에 등 대고 바닥에 앉아 무릎을 세우고, 팔을 무릎 위에 포개고 이마를 팔에 묻음.
## 블렌더 동작(game10/anim/shiori/crouch.glb)이 오기 전 임시: 뼈를 휴머노이드 이름으로 직접 돌림.
## 각 뼈의 "쉬는 자세 전역 방향"에 몸 기준 회전(앞숙임 pitch·좌우 yaw·기울기 roll, 도)을 곱해서 정함 → 모델이 바뀌어도 그대로.
## raise(0~1) = 고개 들어 정면 응시, sob(0~1) = 흐느낌 어깨 들썩임 세기, look_at = 들었을 때 볼 곳(전역).

## 뼈 → [pitch, yaw, roll] 몸 기준(도). pitch + = 앞으로(아래로 늘어진 팔다리는 앞으로 들림, 선 몸통은 앞으로 숙음).
## L/R 은 거울(yaw·roll 부호 뒤집음).
const CROUCH := {
	"Hips": [8.0, 0, 0],
	"Spine": [26.0, 0, 0],
	"Chest": [40.0, 0, 0],
	"UpperChest": [48.0, 0, 0],
	"Neck": [70.0, 0, 0],
	"Head": [95.0, 0, 0],
	"UpperLeg": [118.0, 6.0, 0],
	"LowerLeg": [-8.0, 2.0, 0],
	"Foot": [-30.0, 0, 0],
	"Shoulder": [10.0, 0, 0],
	"UpperArm": [52.0, -6.0, 52.0],
	"LowerArm": [96.0, -62.0, 72.0],
	"Hand": [96.0, -70.0, 80.0],
}
## 고개 든 판(몸통이 조금 펴지고 목·머리는 look_at 쪽). 팔다리는 그대로.
const RAISED := {
	"Spine": [18.0, 0, 0],
	"Chest": [24.0, 0, 0],
	"UpperChest": [26.0, 0, 0],
	"Neck": [20.0, 0, 0],
}

@export var hips_height := 0.10        # 바닥에서 엉덩이뼈까지(m)
@export var back_off := 0.0            # 엉덩이를 뒤로(벽 쪽, m)
var raise := 0.0
var sob := 0.0
var breath_t := 0.0
var look_at := Vector3.ZERO
var eye_lock := 0.0                    # 0~1 눈동자를 look_at 에 고정

var _rest_g := {}                      # 뼈 번호 → 쉬는 자세 전역 Basis(스켈레톤 공간)
var _rest_hips := Vector3.ZERO
var _fwd := Vector3.FORWARD            # 몸 앞(스켈레톤 공간)
var _ready_ok := false


func _setup(sk: Skeleton3D) -> void:
	_rest_g.clear()
	for i in sk.get_bone_count():
		_rest_g[i] = sk.get_bone_global_rest(i).basis.orthonormalized()
	var hi := sk.find_bone("Hips")
	if hi >= 0: _rest_hips = sk.get_bone_global_rest(hi).origin
	# 앞 방향: 발끝(Toes) − 발목, 없으면 VRM 1.0 약속(+Z)
	var f := sk.find_bone("LeftFoot")
	var t := sk.find_bone("LeftToes")
	_fwd = Vector3(0, 0, 1)
	if f >= 0 and t >= 0:
		var d := sk.get_bone_global_rest(t).origin - sk.get_bone_global_rest(f).origin
		d.y = 0.0
		if d.length() > 0.01: _fwd = d.normalized()
	_ready_ok = true


func _body_rot(p: float, y: float, r: float) -> Basis:
	# 몸 기준 축: 오른쪽 = up × fwd 의 반대… 스켈레톤 공간에서 right = fwd × up
	var up := Vector3.UP
	var right := _fwd.cross(up).normalized()
	var b := Basis(right, deg_to_rad(p))            # 오른쪽 축으로 돌림: 위 → 앞(숙임)
	b = Basis(up, deg_to_rad(y)) * b
	b = Basis(_fwd, deg_to_rad(r)) * b
	return b


func _set_global(sk: Skeleton3D, bi: int, want: Basis) -> void:
	var pi := sk.get_bone_parent(bi)
	var pg := sk.get_bone_global_pose(pi).basis.orthonormalized() if pi >= 0 else Basis()
	sk.set_bone_pose_rotation(bi, (pg.inverse() * want).get_rotation_quaternion())


func _apply(sk: Skeleton3D, name_: String, rot: Array, mirror: bool) -> void:
	var bi := sk.find_bone(name_)
	if bi < 0 or not _rest_g.has(bi): return
	var y: float = rot[1]; var r: float = rot[2]
	if mirror: y = -y; r = -r
	# pitch 는 앞이 + 가 되도록: 위를 보는 뼈(몸통)는 오른쪽 축 반대로
	var p: float = rot[0]
	_set_global(sk, bi, _body_rot(-p if _up_bone(name_) else p, y, r) * (_rest_g[bi] as Basis))


static func _up_bone(n: String) -> bool:
	return n in ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head"]


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null: return
	if not _ready_ok: _setup(sk)
	breath_t += 1.0 / 60.0
	var hi := sk.find_bone("Hips")
	if hi >= 0:
		var par := sk.get_bone_parent(hi)
		var pb := sk.get_bone_global_rest(par).basis if par >= 0 else Basis()
		var d := Vector3(0, -(_rest_hips.y - hips_height), 0) - _fwd * back_off
		sk.set_bone_pose_position(hi, sk.get_bone_rest(hi).origin + pb.inverse() * d)
	var br := sin(breath_t * TAU / 3.6) * (1.0 - raise)                 # 숨(3.6초)
	var sb := sob * (0.6 * sin(breath_t * TAU * 1.7) + 0.4 * sin(breath_t * TAU * 3.1))
	for n: String in ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head"]:
		if not CROUCH.has(n): continue
		var c: Array = CROUCH[n]
		var p: float = c[0]
		if RAISED.has(n): p = lerpf(p, float(RAISED[n][0]), raise)
		if n == "UpperChest": p += 1.2 * br + 2.5 * sb
		if n == "Chest": p -= 0.8 * br
		_apply(sk, n, [p, c[1], c[2]], false)
	for side: String in ["Left", "Right"]:
		var m := side == "Right"
		for n: String in ["UpperLeg", "LowerLeg", "Foot"]:
			_apply(sk, side + n, CROUCH[n], m)
	# 팔: 무릎을 감싸 안음 — 팔꿈치는 같은 쪽 무릎 바깥 위, 손은 반대쪽 무릎 위(팔이 포개짐). 이마가 그 위에.
	var kl := _pos(sk, "LeftLowerLeg")
	var kr := _pos(sk, "RightLowerLeg")
	var up := Vector3.UP
	var out_l := (kl - kr).normalized()
	for side: String in ["Left", "Right"]:
		var k_same := kl if side == "Left" else kr
		var k_other := kr if side == "Left" else kl
		var o := out_l if side == "Left" else -out_l
		var lift := (3.0 * sb + 1.0 * br) * 0.01
		var elbow := k_same + o * 0.06 + up * (0.02 + lift) - _fwd * 0.04
		var hand := k_other + up * (0.08 + lift) + _fwd * 0.02 + (Vector3(0, 0.03, 0) if side == "Right" else Vector3.ZERO)
		_aim(sk, side + "UpperArm", side + "LowerArm", elbow - _pos(sk, side + "UpperArm"))
		_aim(sk, side + "LowerArm", side + "Hand", hand - _pos(sk, side + "LowerArm"))
	if raise > 0.001: _look(sk)


func _pos(sk: Skeleton3D, n: String) -> Vector3:
	var i := sk.find_bone(n)
	return sk.get_bone_global_pose(i).origin if i >= 0 else Vector3.ZERO


## 뼈 b 를 돌려 b → 자식 c 방향이 want(스켈레톤 공간)를 보게
func _aim(sk: Skeleton3D, b: String, c: String, want: Vector3) -> void:
	var bi := sk.find_bone(b)
	var ci := sk.find_bone(c)
	if bi < 0 or ci < 0 or want.length_squared() < 1e-6: return
	var g := sk.get_bone_global_pose(bi)
	var cur := sk.get_bone_global_pose(ci).origin - g.origin
	if cur.length_squared() < 1e-8: return
	var q := Quaternion(cur.normalized(), want.normalized())
	_set_global(sk, bi, Basis(q) * g.basis.orthonormalized())


## 고개 든 판: 목·머리가 look_at 을 봄(raise 만큼), 눈동자 고정
func _look(sk: Skeleton3D) -> void:
	var to_sk := sk.global_transform.affine_inverse()
	for n: String in ["Neck", "Head"]:
		var bi := sk.find_bone(n)
		if bi < 0: continue
		var org := sk.get_bone_global_pose(bi).origin
		var want := (to_sk * look_at) - org
		if want.length() < 0.01: continue
		var cur := sk.get_bone_global_pose(bi).basis.orthonormalized()
		var aim := Basis.looking_at(want.normalized(), Vector3.UP) * Basis.looking_at(_fwd, Vector3.UP).inverse() * (_rest_g[bi] as Basis)
		var k := raise * (0.45 if n == "Neck" else 1.0)
		var q := cur.get_rotation_quaternion().slerp(aim.get_rotation_quaternion(), k)
		_set_global(sk, bi, Basis(q))
	if eye_lock <= 0.0: return
	for n: String in ["LeftEye", "RightEye"]:
		var bi := sk.find_bone(n)
		if bi < 0: continue
		var org := sk.get_bone_global_pose(bi).origin
		var want := (to_sk * look_at) - org
		var aim := Basis.looking_at(want.normalized(), Vector3.UP) * Basis.looking_at(_fwd, Vector3.UP).inverse() * (_rest_g[bi] as Basis)
		var cur := sk.get_bone_global_pose(bi).basis.orthonormalized()
		_set_global(sk, bi, Basis(cur.get_rotation_quaternion().slerp(aim.get_rotation_quaternion(), eye_lock)))
