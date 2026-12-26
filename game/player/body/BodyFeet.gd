class_name HareBodyFeet extends RefCounted
## 고르지 않은 땅에 두 발을 놓는다.
## 디딘 발만 그 자리에 붙잡고, 옮기는 발은 동작 그대로 두되 지나갈 땅보다 낮아지지 않게만 한다.
## 매 순간 두 발을 땅에 맞추면 돌멩이마다 다리가 떨린다. 그래서 발이 닿는 순간에만 자리를 고른다.
const SOLE := .1
const SLIP := .34
var figure: HareBodyFigure
## 한 발마다: 디뎠는가, 디딘 자리, 그 면의 방향, 지금까지 옮겨 준 만큼, 발밑 높이
var held := [false,false]
var spot := [Vector3.ZERO,Vector3.ZERO]
var normal := [Vector3.UP,Vector3.UP]
var moved := [Vector3.ZERO,Vector3.ZERO]
var under := [0.,0.]
var tilt := [Vector3.UP,Vector3.UP]
var sink := 0.
var known := false

func forget() -> void:
	known = false
	held = [false,false]

func floor_at(p: Vector3,high: float) -> Dictionary:
	return figure.body.ray(Vector3(p.x,high+.55,p.z),Vector3(p.x,high-.65,p.z))

func place(kind: String,dt: float) -> void:
	var body := figure.body
	var space := figure.space()
	var root := figure.global_position.y
	var still := kind in ["idle","crouch_idle","dig"]
	var lifted := .035 if kind in ["walk","crouch"] else .05
	var ankles: Array[Vector3] = []
	var goals: Array[Vector3] = []
	var need := 0.
	for k in range(2):
		var s := "_l" if k==0 else "_r"
		var ankle := space*figure.where("foot"+s)
		var high := ankle.y-root
		var rest_high: float = figure.rest["foot"+s].origin.y
		var hit := floor_at(ankle,root)
		var here: float = hit.position.y if not hit.is_empty() else root
		if not known:
			under[k] = here
			moved[k] = Vector3.ZERO
		var down := still or high<rest_high+lifted
		if held[k]:
			var gap := Vector2(ankle.x-spot[k].x,ankle.z-spot[k].z).length()
			if not down or gap>SLIP or (still and gap>.16):
				held[k] = false
		elif down and not hit.is_empty() and not (still and held[1-k]==false and k==1 and known and moved[0].length()>.2):
			held[k] = true
			spot[k] = hit.position
			normal[k] = hit.normal
		var goal := ankle
		if held[k]:
			under[k] = lerpf(under[k],spot[k].y,1.-exp(-30.*dt))
			goal = Vector3(spot[k].x,spot[k].y+maxf(high,rest_high*.9),spot[k].z)
			tilt[k] = tilt[k].lerp(normal[k],1.-exp(-18.*dt)).normalized()
		else:
			# 다음에 디딜 앞쪽까지 보고 미리 든다.
			var ahead := Vector3(body.velocity.x,0,body.velocity.z)*.09
			var next := floor_at(ankle+ahead,root)
			var clear: float = maxf(here,next.position.y if not next.is_empty() else here)
			under[k] = maxf(lerpf(under[k],clear,1.-exp(-12.*dt)),here)
			goal = Vector3(ankle.x,under[k]+high,ankle.z)
			tilt[k] = tilt[k].lerp(Vector3.UP,1.-exp(-8.*dt)).normalized()
		var by: Vector3 = goal-ankle
		moved[k] = moved[k].lerp(by,1.-exp(-(26. if held[k] else 20.)*dt)) if known else by
		# 옮겨 주는 값이 늦더라도 발바닥이 땅 밑으로 가지는 않는다.
		moved[k].y = maxf(moved[k].y,here+rest_high*.85-ankle.y)
		ankles.append(ankle)
		goals.append(ankle+moved[k])
		if held[k] or still:
			need = minf(need,moved[k].y)
	sink = lerpf(sink,clampf(need,-.42,0.),1.-exp(-9.*dt)) if known else clampf(need,-.42,0.)
	known = true
	# 낮은 쪽 발이 닿을 만큼만 골반을 내린다.
	var into := space.affine_inverse()
	var hips := figure.skeleton.get_bone_global_pose(figure.bone.pelvis)
	hips.origin += into.basis*Vector3.UP*sink
	var toes: Array[Basis] = []
	var knees: Array[Vector3] = []
	for s: String in ["_l","_r"]:
		toes.append(figure.skeleton.get_bone_global_pose(figure.bone["foot"+s]).basis)
		var bend: Vector3 = figure.where("calf"+s)-(figure.where("thigh"+s)+figure.where("foot"+s))*.5
		knees.append(bend+into.basis*figure.global_basis.z*.12)
	figure.skeleton.set_bone_global_pose(figure.bone.pelvis,hips)
	for k in range(2):
		var s := "_l" if k==0 else "_r"
		figure.limb("thigh"+s,"calf"+s,"foot"+s,into*goals[k],knees[k],Vector3.BACK)
		var turned := Quaternion(Vector3.UP,tilt[k])
		if turned.get_angle()>.62:
			turned = Quaternion.IDENTITY.slerp(turned,.62/turned.get_angle())
		var local := into.basis.orthonormalized()*Basis(turned)*space.basis.orthonormalized()
		figure.put("foot"+s,figure.where("foot"+s),local*toes[k])
