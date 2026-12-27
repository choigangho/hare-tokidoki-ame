class_name HareBodyHaul extends RefCounted
## 무거운 것의 두 끝을 쥐고 끌기. 짐은 실제 물리로 움직이고, 짐이 걸리면 몸도 멈춘다.
## 짐이 갖출 것: grips() 쥐는 두 자리, pull(두 손이 갈 자리, 힘), speed() 빠르기.
## 짐을 보고 있으면 뒷걸음으로, 등지고 보면 앞으로 걸으며 끈다.
const PACE := .95
const HOLD_HIGH := .56
const AHEAD := .4
var body: HareBody
var load: Node3D
## 짐을 등지고 끄는가
var lead := false
## 힘을 주는 박자 0~1 과 그 세기
var beat := 0.
var heave := 0.
## 짐이 버텨 팔이 당겨진 정도
var strain := 0.
var loose := 0.
## 턱에 걸려 꿈쩍 않을 때 두 손을 들어 올린 정도
var hoist := 0.
var flip := 1.

func begin(thing: Node3D) -> bool:
	if body.pose!=HareBody.Pose.STAND or body.depth>.4:
		return false
	load = thing
	var by := middle()-body.global_position
	body.facing = atan2(-by.x,-by.z)
	body.velocity = Vector3.ZERO
	lead = false
	beat = 0.
	strain = 0.
	loose = 0.
	hoist = 0.
	flip = 0.
	body.stride = 0.
	body.sound.step("leaves",.4)
	body.sense.hit(Vector3(0,-.35,-.1),Vector3(-.25,0,.08),.05)
	body.enter(HareBody.Act.HAUL)
	return true

func middle() -> Vector3:
	var two: Array[Vector3] = load.grips()
	return (two[0]+two[1])*.5

func ahead() -> Vector3:
	return Vector3(-sin(body.facing),0,-cos(body.facing))

func drop() -> void:
	body.sound.scrape_goal = 0.
	body.sound.thud("leaves",.22)
	body.sense.hit(Vector3(0,.2,0),Vector3(.12,0,0),0.)
	body.stride = 0.
	load = null
	body.enter(HareBody.Act.WALK)

func step(dt: float) -> void:
	var at := body.global_position
	var by := middle()-at
	by.y = 0.
	if body.tapped(KEY_E) or body.tapped(KEY_C) or by.length()>1.5 or loose>.4:
		drop()
		return
	var toward := by.normalized() if by.length()>.08 else ahead()*(-1. if lead else 1.)
	var seen := Vector3(-sin(body.look.x),0,-cos(body.look.x))
	# 고개만 돌려 뒤를 살필 때는 돌아서지 않는다.
	if body.wish.length()>.2:
		lead = seen.dot(toward)<(-.1 if lead else -.45)
	var goal_way := -toward if lead else toward
	body.facing = lerp_angle(body.facing,atan2(-goal_way.x,-goal_way.z),1.-exp(-5.*dt))
	var way := ahead()
	var side := Vector3(-way.z,0,way.x)
	var goals: Array[Vector3] = []
	var two: Array[Vector3] = load.grips()
	# 왼손 오른손이 서로 엇갈리지 않게 가까운 쪽을 쥔다.
	var apart := (two[0]-two[1]).dot(side)
	if flip==0. or absf(apart)>.1:
		flip = signf(apart) if apart!=0. else 1.
	for k in range(2):
		var s := flip*(1. if k==0 else -1.)
		goals.append(at+way*(AHEAD if not lead else -.3)+side*s*.13+Vector3.UP*(HOLD_HIGH+.5*hoist))
	var gap := Vector2(two[0].x+two[1].x-goals[0].x-goals[1].x,two[0].z+two[1].z-goals[0].z-goals[1].z).length()*.5
	strain = lerpf(strain,clampf((gap-.06)/.3,0.,1.),1.-exp(-10.*dt))
	var asked := body.wish.length()>.1
	hoist = move_toward(hoist,1. if asked and strain>.45 and load.speed()<.3 else 0.,dt*(1.4 if strain>.45 else .7))
	beat = fposmod(beat+dt/lerpf(.82,1.15,strain),1.) if asked else move_toward(beat,0.,dt*2.)
	heave = pow(maxf(0.,sin(beat*PI)),2.) if asked else move_toward(heave,0.,dt*3.)
	load.pull(goals,lerpf(480.,1500.,heave))
	# 짐이 따라온 만큼만 간다.
	var goal := body.wish*PACE*(.3+.95*heave)
	var pulling := -goal.dot(toward)
	if pulling>0.:
		goal += toward*pulling*clampf((gap-.1)/.26,0.,1.)
	elif by.length()<.5:
		goal -= toward*goal.dot(toward)
	var solid := body.feel_ground()
	body.motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	var flat := Vector3(body.velocity.x,0,body.velocity.z).move_toward(goal,5.*dt)
	var under := body.get_floor_normal() if body.is_on_floor() else Vector3.UP
	loose = 0. if solid or body.is_on_floor() else loose+dt
	var fall := body.velocity.y-HareBody.FALLS*dt if loose>.05 else clampf(-(under.x*flat.x+under.z*flat.z)/maxf(under.y,.4),-2.,2.)-.35
	body.velocity = Vector3(flat.x,fall,flat.z)
	body.step_up(flat*dt)
	var from := body.global_position
	body.move_and_slide()
	body.lag.y -= body.global_position.y-from.y
	body.peak = body.global_position.y
	var moved := Vector2(body.global_position.x-at.x,body.global_position.z-at.z).length()
	body.sprint = move_toward(body.sprint,11.,dt*(.55+strain)) if asked else maxf(0.,body.sprint-dt*1.6)
	body.stride += moved/.44
	if body.stride>=1.:
		body.stride -= 1.
		body.foot_side = -body.foot_side
		body.sound.step(body.ground,.42)
		body.sense.hit(Vector3(body.foot_side*.1,-.16,0),Vector3(-.05,0,body.foot_side*.12),0.)
	body.sound.scrape_goal = clampf(load.speed()*.045,0.,.04)
	if strain>.75 and asked:
		body.sense.tremble(.2+.16*heave)

func eye() -> float:
	return 1.4-.1*heave-.04*strain+.1*hoist

func lean() -> Vector3:
	# 짐을 보고 끌 때는 뒤로 버티고, 등지고 끌 때는 앞으로 쏟는다.
	return ahead()*((.06-.2*heave) if not lead else (.14+.14*heave))

func tilt() -> Vector3:
	return Vector3(-.05*heave if lead else .05*heave,0,body.foot_side*sin(body.stride*PI)*.03)

func pose_figure(figure: HareBodyFigure,forth: Vector3,side: Vector3) -> void:
	var walked := (body.stride+(0. if body.foot_side>0. else 1.))*.5
	figure.base("Walk_Loop",walked if lead else 1.-walked)
	var into := figure.space().affine_inverse().basis
	var bent := .5-.34*heave if not lead else .42+.22*heave
	for label: String in ["spine_01","spine_02"]:
		var i: int = figure.bone[label]
		var pose := figure.skeleton.get_bone_global_pose(i)
		figure.skeleton.set_bone_global_pose(i,Transform3D(Basis((into*side).normalized(),-bent*.5)*pose.basis,pose.origin))
	# 허리를 굽혀도 어깨가 눈앞으로 나오지 않게 몸통을 뒤로 물린다. 발은 뒤에서 땅에 맞춘다.
	var shoulders := figure.space()*((figure.where("upperarm_l")+figure.where("upperarm_r"))*.5)
	var goal := body.now.origin-forth*.12+Vector3.DOWN*.27
	var hips: int = figure.bone["pelvis"]
	var moved := figure.skeleton.get_bone_global_pose(hips)
	moved.origin += into*(goal-shoulders).limit_length(.6)
	figure.skeleton.set_bone_global_pose(hips,moved)
	if load==null:
		return
	var two: Array[Vector3] = load.grips()
	if (two[0]-two[1]).dot(side)>0.:
		two.reverse()
	for left in [true,false]:
		var s := -1. if left else 1.
		var spot: Vector3 = two[0 if left else 1]
		var reach := forth if not lead else -forth
		figure.arm(left,spot+side*s*.045+Vector3.UP*.02,(reach*.6+Vector3.DOWN-side*s*.25).normalized(),-side*s,(side*s*.8-forth*.6+Vector3.DOWN*.2),.8)
