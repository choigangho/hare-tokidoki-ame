class_name HareStoryPoise extends RefCounted
## 사람마다 서 있는 자세와 버릇. "Idle_Loop" 를 시키면 HareStoryActing 이 저절로 이것을 쓴다. 걸을 때도 등과 손에 조금 남는다.
## 자리는 뼈대 기준(m, 앞 +Z, 왼쪽 +X)이고 높이는 골반에서 잰다. 손은 [자리, 쥔 정도, 손목 돌리기(도)].
## lean 뼈마다 기울기(도), hip 골반 옮김, feet 발 [옆, 앞, 벌린 각도] 왼쪽과 오른쪽, carry 걸으면서도 그대로 두는 손
## keys 되풀이하는 버릇: 무엇을, [때, 더할 양] 목록. long 초마다 처음으로
const LONG := 12.
const FPS := 6.
const WAYS := {
	# 어깨가 처지고 목이 앞으로 나온다. 가끔 뒷목을 문지른다.
	"husband":{"lean":{"spine_01":Vector3(2,0,0),"spine_03":Vector3(9,0,0),"neck_01":Vector3(9,0,0),"Head":Vector3(-9,0,2)},"hip":Vector3(.018,-.006,0),"feet":[.085,.02,9,-.095,-.03,14],
		"l":[Vector3(.262,-.030,.055),.35,Vector3.ZERO],"r":[Vector3(-.262,-.030,.060),.35,Vector3.ZERO],
		"keys":{"r":[[6.,Vector3.ZERO],[7.,Vector3(.150,.590,-.105)],[7.5,Vector3(.165,.565,-.100)],[8.,Vector3(.150,.595,-.105)],[8.6,Vector3(.160,.570,-.105)],[9.7,Vector3.ZERO]],"Head":[[1.,Vector3.ZERO],[2.2,Vector3(3,10,0)],[4.4,Vector3(3,8,0)],[5.6,Vector3.ZERO],[6.8,Vector3(9,-4,3)],[8.6,Vector3(9,-4,3)],[9.8,Vector3.ZERO]]}},
	# 한쪽 다리에 기대 가방끈을 잡고 둘레를 살핀다.
	"mother":{"lean":{"pelvis":Vector3(0,0,-3),"spine_01":Vector3(-1,0,3),"spine_03":Vector3(2,4,1),"neck_01":Vector3(2,0,0),"Head":Vector3(-1,-4,-5)},"hip":Vector3(-.035,-.006,0),"feet":[.075,.07,16,-.060,-.01,8],
		"l":[Vector3(.085,.345,.150),.8,Vector3(0,0,20)],"r":[Vector3(-.245,.035,.075),.4,Vector3.ZERO],"carry":["l"],
		"keys":{"Head":[[.5,Vector3.ZERO],[1.4,Vector3(0,24,3)],[3.6,Vector3(2,20,2)],[4.6,Vector3(2,-16,0)],[6.4,Vector3(0,-14,0)],[7.4,Vector3.ZERO]],"l":[[7.6,Vector3.ZERO],[8.1,Vector3(.01,.035,.01)],[8.6,Vector3.ZERO]],"hip":[[8.5,Vector3.ZERO],[9.6,Vector3(.030,0,0)],[11.,Vector3(.030,0,0)],[12.,Vector3.ZERO]]}},
	# 옷자락을 쥐고 발꿈치로 까딱거린다.
	"child":{"lean":{"spine_01":Vector3(-3,0,0),"spine_03":Vector3(-2,0,0),"Head":Vector3(-4,0,4)},"hip":Vector3(0,-.004,0),"feet":[.075,0,-6,-.075,0,-4],
		"l":[Vector3(.135,.060,.150),1.,Vector3.ZERO],"r":[Vector3(-.135,.060,.150),1.,Vector3.ZERO],
		"keys":{"spine_01":[[0.,Vector3(0,-9,0)],[1.,Vector3(0,9,0)],[2.,Vector3(0,-9,0)],[3.,Vector3(0,9,0)],[4.,Vector3(0,-7,0)],[5.,Vector3(0,0,0)],[8.,Vector3(0,0,0)],[9.,Vector3(0,8,0)],[10.,Vector3(0,-9,0)],[11.,Vector3(0,9,0)],[12.,Vector3(0,-9,0)]],"Head":[[4.6,Vector3.ZERO],[5.4,Vector3(-8,26,6)],[7.4,Vector3(-8,24,6)],[8.2,Vector3.ZERO]],"hip":[[0.,Vector3(.018,0,0)],[1.,Vector3(-.018,0,0)],[2.,Vector3(.018,0,0)],[3.,Vector3(-.018,0,0)],[4.,Vector3(.014,0,0)],[5.,Vector3.ZERO],[9.,Vector3(-.016,0,0)],[10.,Vector3(.018,0,0)],[11.,Vector3(-.018,0,0)],[12.,Vector3(.018,0,0)]]}},
	# 굽은 등, 뒷짐. 혼자 고개를 끄덕인다.
	"boss":{"lean":{"pelvis":Vector3(6,0,0),"spine_01":Vector3(10,0,0),"spine_02":Vector3(5,0,0),"spine_03":Vector3(12,0,0),"neck_01":Vector3(2,0,0),"Head":Vector3(-22,0,0)},"hip":Vector3(0,-.024,-.040),"feet":[.115,.02,20,-.115,-.01,22],
		"l":[Vector3(.020,.075,-.215),.7,Vector3.ZERO],"r":[Vector3(-.035,.050,-.235),.7,Vector3.ZERO],"carry":["l","r"],
		"keys":{"Head":[[2.,Vector3.ZERO],[2.5,Vector3(7,0,0)],[3.,Vector3(1,0,0)],[3.5,Vector3(6,0,0)],[4.2,Vector3.ZERO],[7.,Vector3.ZERO],[8.2,Vector3(9,-16,0)],[10.4,Vector3(9,-14,0)],[11.6,Vector3.ZERO]]}},
	# 두 손을 앞에 모으고 언제든 허리를 굽힐 채비
	"staff":{"lean":{"spine_01":Vector3(3,0,0),"spine_03":Vector3(-2,0,0),"neck_01":Vector3(5,0,0),"Head":Vector3(-2,0,3)},"hip":Vector3(0,-.002,0),"feet":[.052,0,7,-.052,0,7],
		"l":[Vector3(.030,.070,.185),.25,Vector3(0,0,0)],"r":[Vector3(-.045,.085,.205),.25,Vector3(0,0,0)],"carry":["l","r"],
		"keys":{"spine_01":[[7.,Vector3.ZERO],[7.7,Vector3(13,0,0)],[8.3,Vector3(13,0,0)],[9.2,Vector3.ZERO]],"Head":[[1.,Vector3.ZERO],[1.6,Vector3(5,0,2)],[2.2,Vector3.ZERO],[7.,Vector3.ZERO],[7.7,Vector3(6,0,0)],[9.2,Vector3.ZERO]]}},
	# 가슴을 내밀고 한 손은 등 뒤, 한 손은 콧수염
	"keeper":{"lean":{"pelvis":Vector3(-2,0,0),"spine_01":Vector3(-4,0,0),"spine_03":Vector3(-3,0,0),"Head":Vector3(3,0,0)},"hip":Vector3(0,-.002,.010),"feet":[.070,.0,20,-.070,0,20],
		"l":[Vector3(.030,.085,-.165),.6,Vector3.ZERO],"r":[Vector3(-.262,-.010,.050),.35,Vector3.ZERO],"carry":["l"],
		"keys":{"r":[[4.,Vector3.ZERO],[5.,Vector3(.235,.635,.120)],[5.5,Vector3(.215,.630,.115)],[6.,Vector3(.240,.638,.120)],[7.2,Vector3.ZERO]],"Head":[[4.4,Vector3.ZERO],[5.2,Vector3(-6,6,-4)],[6.2,Vector3(-6,6,-4)],[7.4,Vector3.ZERO]]}},
	# 다리를 벌리고 허리띠에 엄지를 건다.
	"officer":{"lean":{"pelvis":Vector3(-4,0,0),"spine_01":Vector3(-5,0,0),"spine_03":Vector3(3,0,0),"neck_01":Vector3(5,0,0),"Head":Vector3(2,0,0)},"hip":Vector3(0,-.012,.030),"feet":[.165,.0,24,-.165,.0,24],
		"l":[Vector3(.225,.075,.120),.9,Vector3(0,30,0)],"r":[Vector3(-.225,.075,.120),.9,Vector3(0,-30,0)],"carry":["l","r"],"out":1.6,
		"keys":{"hip":[[0.,Vector3(.020,0,0)],[2.,Vector3(.020,0,0)],[3.,Vector3(-.022,0,0)],[7.,Vector3(-.022,0,0)],[8.2,Vector3(.020,0,0)]],"Head":[[3.5,Vector3.ZERO],[4.5,Vector3(0,-22,0)],[6.5,Vector3(2,-20,0)],[7.6,Vector3.ZERO]]}},
	# 팔짱을 끼고 한쪽으로 기운다.
	"partner":{"lean":{"pelvis":Vector3(0,0,4),"spine_01":Vector3(-2,0,-4),"spine_03":Vector3(9,0,-1),"neck_01":Vector3(10,0,0),"Head":Vector3(-9,0,5)},"hip":Vector3(.045,-.010,0),"feet":[.060,-.02,8,-.120,.10,24],
		"l":[Vector3(-.120,.300,.140),1.,Vector3(0,-50,0)],"r":[Vector3(.110,.255,.175),1.,Vector3(0,50,0)],"out":1.2,
		"keys":{"Head":[[2.,Vector3.ZERO],[3.,Vector3(-6,18,0)],[5.,Vector3(-6,18,0)],[6.,Vector3.ZERO],[8.,Vector3(10,-6,0)],[10.,Vector3(10,-6,0)],[11.,Vector3.ZERO]]}},
	# 자로 잰 듯 똑바로. 움직이는 것은 안경을 올리는 손뿐이다.
	"kacho":{"lean":{"spine_01":Vector3(-1,0,0),"spine_03":Vector3(-1,0,0),"Head":Vector3(1,0,0)},"hip":Vector3.ZERO,"feet":[.045,0,3,-.045,0,3],"still":1.,
		"l":[Vector3(.232,-.055,.0),.12,Vector3.ZERO],"r":[Vector3(-.232,-.055,.0),.12,Vector3.ZERO],
		"keys":{"r":[[7.,Vector3.ZERO],[7.8,Vector3(.190,.705,.165)],[8.2,Vector3(.190,.715,.160)],[9.1,Vector3.ZERO]],"Head":[[2.,Vector3.ZERO],[2.9,Vector3(0,0,8)],[6.,Vector3(0,0,8)],[6.8,Vector3.ZERO]]}},
	# 한 손은 허리, 한 손은 배
	"bucho":{"lean":{"pelvis":Vector3(-5,0,0),"spine_01":Vector3(-7,0,0),"spine_03":Vector3(4,0,0),"neck_01":Vector3(4,0,0),"Head":Vector3(4,0,0)},"hip":Vector3(0,-.008,.035),"feet":[.130,.02,24,-.130,-.02,26],
		"l":[Vector3(.075,.170,.270),.2,Vector3(0,0,0)],"r":[Vector3(-.215,.115,.020),.9,Vector3.ZERO],"carry":["r"],"out":1.6,
		"keys":{"l":[[0.,Vector3.ZERO],[.8,Vector3(-.05,.03,.01)],[1.6,Vector3(-.05,-.04,0)],[2.4,Vector3.ZERO],[3.2,Vector3(-.05,.03,.01)],[4.,Vector3(-.05,-.04,0)],[4.8,Vector3.ZERO],[8.,Vector3.ZERO],[8.2,Vector3(0,.01,.05)],[8.4,Vector3.ZERO],[8.6,Vector3(0,.01,.05)],[8.8,Vector3.ZERO]],"Head":[[5.,Vector3.ZERO],[6.,Vector3(-9,0,0)],[7.4,Vector3(-9,0,0)],[8.4,Vector3.ZERO]]}},
	# 사원증을 만지작거린다.
	"clerk":{"lean":{"pelvis":Vector3(0,0,3),"spine_01":Vector3(0,0,-3),"spine_03":Vector3(3,-4,0),"Head":Vector3(2,6,5)},"hip":Vector3(.030,-.005,0),"feet":[.050,-.01,6,-.070,.075,14],
		"l":[Vector3(.060,.215,.185),.9,Vector3.ZERO],"r":[Vector3(-.050,.225,.190),.9,Vector3.ZERO],
		"keys":{"r":[[1.,Vector3.ZERO],[1.4,Vector3(0,.02,.02)],[1.8,Vector3.ZERO],[2.2,Vector3(0,.02,.02)],[2.6,Vector3.ZERO]],"Head":[[3.,Vector3.ZERO],[4.,Vector3(-4,-26,-6)],[6.,Vector3(-4,-24,-6)],[7.,Vector3.ZERO],[8.,Vector3(12,0,0)],[10.,Vector3(12,0,0)],[11.,Vector3.ZERO]]}},
	# 웅크리고 팔을 늘어뜨린 채 몸을 흔든다.
	"stranger":{"lean":{"pelvis":Vector3(6,0,0),"spine_01":Vector3(10,0,2),"spine_03":Vector3(14,0,2),"neck_01":Vector3(12,0,0),"Head":Vector3(-18,0,-5)},"hip":Vector3(0,-.040,-.030),"feet":[.120,.05,14,-.125,-.05,20],
		"l":[Vector3(.250,-.045,.190),.6,Vector3.ZERO],"r":[Vector3(-.245,-.030,.200),.6,Vector3.ZERO],
		"keys":{"hip":[[0.,Vector3(.016,0,0)],[1.5,Vector3(-.016,0,0)],[3.,Vector3(.016,0,0)],[4.5,Vector3(-.016,0,0)],[6.,Vector3(.016,0,0)],[7.5,Vector3(-.016,0,0)],[9.,Vector3(.016,0,0)],[10.5,Vector3(-.016,0,0)],[12.,Vector3(.016,0,0)]],"Head":[[3.,Vector3.ZERO],[3.3,Vector3(0,28,0)],[5.,Vector3(0,26,0)],[5.6,Vector3.ZERO]]}},
}
## 버릇을 나눠 쓰는 사람들
const ALIKE := {"father":"husband","father_swim":"husband","guest_girl":"child","village_girl":"child","guest_swim_man":"officer","guest_swim_man2":"bucho","guest_swim_woman":"clerk","guest_swim_woman2":"mother","guest_drunk":"bucho","guest_judge":"keeper","guest_judge2":"boss",
	"guest_reporter":"husband","guest_lady":"clerk","guest_lady2":"mother","guest_lady3":"clerk","guest_oldman":"boss","guest_young":"husband"}
static var made := {}

static func of(who: String) -> Dictionary:
	return WAYS.get(ALIKE.get(who,who),WAYS.husband)

## 되풀이하는 서 있는 동작 하나. 사람마다 한 번만 만들어 둔다.
static func stand(acting: HareStoryActing) -> Animation:
	var who := acting.person.who
	if made.has(who):
		return made[who]
	var bones := acting.bones
	var keep: Array[Transform3D] = []
	for i in bones.get_bone_count():
		keep.append(bones.get_bone_pose(i))
	var clip := Animation.new()
	clip.length = LONG
	clip.loop_mode = Animation.LOOP_LINEAR
	for i in bones.get_bone_count():
		clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(i,NodePath("%s:%s" % ["Skeleton3D",bones.get_bone_name(i)]))
	var hips: int = acting.id.pelvis
	var low := clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(low,NodePath("Skeleton3D:pelvis"))
	var way := of(who)
	var still := 0
	for n in int(LONG*FPS)+1:
		var t := n/FPS
		set_pose(acting,way,fposmod(t,LONG) if n<int(LONG*FPS) else 0.)
		for i in bones.get_bone_count():
			# 손가락과 발끝은 가만히 있으니 처음 것만 적는다.
			if n==0 or not (bones.get_bone_name(i).contains("_0") and not bones.get_bone_name(i).begins_with("spine")):
				clip.rotation_track_insert_key(i,t,bones.get_bone_pose_rotation(i))
		clip.position_track_insert_key(low,t,bones.get_bone_pose_position(hips))
	for i in bones.get_bone_count():
		bones.set_bone_pose(i,keep[i])
	made[who] = clip
	return clip

static func loop_key(keys: Array,t: float) -> Vector3:
	return HareStoryActing.curve(keys,t,Vector3.ZERO)

static func set_pose(a: HareStoryActing,way: Dictionary,t: float) -> void:
	var bones := a.bones
	for i in bones.get_bone_count():
		bones.set_bone_pose_position(i,a.rest_shift[i])
		bones.set_bone_pose_rotation(i,a.rest_turn[i])
	var hips: int = a.id.pelvis
	var keys: Dictionary = way.get("keys",{})
	var breath := sin(t*TAU/4.)*(.35 if way.has("still") else 1.)
	var g := bones.get_bone_global_pose(hips)
	var tall := bones.get_bone_global_rest(hips).origin.y
	g.origin += (way.hip as Vector3)+loop_key(keys.get("hip",[]),t)
	bones.set_bone_pose_position(hips,(bones.get_bone_global_pose(bones.get_bone_parent(hips)).affine_inverse()*g).origin)
	for part: String in ["pelvis","spine_01","spine_02","spine_03","neck_01","Head"]:
		var turn: Vector3 = way.lean.get(part,Vector3.ZERO)+loop_key(keys.get(part,[]),t)
		if part=="spine_03":
			turn.x -= breath*1.2
		a.twist(a.id[part],Basis.from_euler(turn*PI/180.))
	for s: String in ["l","r"]:
		var k := 0 if s=="l" else 3
		var rest := bones.get_bone_global_rest(a.id["foot_"+s])
		var turn := Basis(Vector3.UP,deg_to_rad(way.feet[k+2]*(1. if s=="l" else -1.)))
		a.reach("thigh_"+s,"calf_"+s,"foot_"+s,a.world()*Vector3(way.feet[k],rest.origin.y,way.feet[k+1]-.03),1.,(a.world().basis.orthonormalized())*turn*rest.basis.orthonormalized(),(turn*Vector3(0,.1,1.)).normalized())
		carry(a,way,s,tall,1.,loop_key(keys.get(s,[]),t)+Vector3(0,breath*.004,0))
		a.fingers(s,way[s][1])

## 손 하나를 그 사람다운 자리에 둔다.
static func carry(a: HareStoryActing,way: Dictionary,s: String,tall: float,w: float,more := Vector3.ZERO) -> void:
	var side := 1. if s=="l" else -1.
	var goal: Vector3 = way[s][0]+more
	# 얼굴로 올린 손은 팔꿈치를 몸 앞 아래로 내린다.
	var high := clampf((goal.y-.30)*4.,0.,1.)*float(goal.z>.05)
	var pole := Vector3(side*way.get("out",.55),-.15,-1.).lerp(Vector3(side*.45,-1.,.25),high)
	a.reach("upperarm_"+s,"lowerarm_"+s,"hand_"+s,a.world()*(goal+Vector3(0,tall,0)),w,null,pole.normalized())
	var turn: Vector3 = way[s][2]
	if turn!=Vector3.ZERO:
		a.twist(a.id["hand_"+s],Basis.from_euler(turn*PI/180.*w))
