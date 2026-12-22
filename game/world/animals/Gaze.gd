extends SkeletonModifier3D
## 동작 위에 얹는 시선. 목덜미와 머리가 나눠 돌고 사람 목처럼 끝까지 꺾이지 않는다.
const LIMIT := .82
var target := Vector3.ZERO
var amount := 0.
var eyes := 0.                 # 눈동자가 따라가는 정도
var tip := 0.                  # 갸웃(라디안)
var glance := Vector2.ZERO     # 눈동자가 쏠린 쪽(오른쪽, 위쪽)

func _process_modification() -> void:
	if amount<.01 and eyes<.01 and absf(tip)<.01:
		glance = Vector2.ZERO
		return
	var frame := get_skeleton()
	var head := frame.find_bone("head")
	var nape := frame.find_bone("nape")
	var skull := frame.get_bone_global_pose(head)
	var now := -skull.basis.z.normalized()
	var want := (frame.global_transform.affine_inverse()*target-skull.origin).normalized()
	var angle := now.angle_to(want)
	if angle<.01 or angle>2.5:
		glance = glance.move_toward(Vector2.ZERO,.02)
		return
	var axis := now.cross(want).normalized()
	var turn := minf(angle,LIMIT)*smoothstep(0.,1.,amount)
	var base := frame.get_bone_global_pose(nape)
	base.basis = Basis(axis,turn*.4)*base.basis
	frame.set_bone_global_pose(nape,base)
	var top := frame.get_bone_global_pose(head)
	top.basis = Basis(axis,turn*.6)*top.basis
	top.basis = Basis(-top.basis.z.normalized(),tip)*top.basis
	var seen := top.basis.orthonormalized().inverse()*want
	glance = Vector2(clampf(seen.x*.55,-.30,.30),clampf(seen.y*.40,-.14,.16))*eyes
	frame.set_bone_global_pose(head,top)
