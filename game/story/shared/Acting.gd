class_name HareStoryActing extends RefCounted
## 때(초)만 주면 그 순간의 자세를 만드는 연기 줄. 앞뒤 어디로 건너뛰어도 같은 모습이 나온다.
## 있던 동작(clips)을 바탕에 깔고, 몸 기울이기(bend), 발 디딜 자리(steps), 손 뻗을 자리(hold), 보는 곳(look), 손가락(grip)을 얹는다.
var person: HareStoryPerson
var bones: Skeleton3D
## [시작, 동작, 동작 속 시작, 빠르기, 섞는 시간]
var clips: Array = []
## [때, 자리, 바라보는 각도(도)] 사이는 고르게 잇는다. 넷째 칸이 있으면 부드럽게 시작하고 멈춘다.
var path: Array = []
## 뼈마다 [때, 앞뒤·좌우 돌리기·옆 기울기(도)]
var bend := {}
## 발마다 [디딘 때, 자리, 각도]. 그 0.34초 전부터 발을 든다. plant 는 발을 고정하는 정도 [때, 0~1]
var steps := {"l":[],"r":[]}
var plant: Array = []
## 손마다 [시작, 끝, 섞는 시간, 자리를 주는 함수(때)]. 함수는 Vector3 나 손의 Transform3D 를 준다.
var hold := {"l":[],"r":[]}
## [시작, 끝, 섞는 시간, 자리를 주는 함수(때)]
var look: Array = []
## 손마다 [때, 쥔 정도 0~1.2]
var grip := {"l":[],"r":[]}
## [때, 골반을 옮기는 양]
var sink: Array = []
var id := {}
var rest_turn: Array[Quaternion] = []
var rest_shift: Array[Vector3] = []
static var known := {}
## 있던 몸에 견준 골반 높이
var tall := 1.

func _init(who: HareStoryPerson) -> void:
	person = who
	bones = who.skeleton
	for i in bones.get_bone_count():
		id[bones.get_bone_name(i)] = i
		rest_turn.append(bones.get_bone_rest(i).basis.get_rotation_quaternion())
		rest_shift.append(bones.get_bone_rest(i).origin)
	tall = bones.get_bone_global_rest(id.pelvis).origin.y/.9167

static func ease_in(k: float) -> float:
	k = clampf(k,0.,1.)
	return k*k*(3.-2.*k)

static func curve(keys: Array,t: float,none: Variant = 0.) -> Variant:
	if keys.is_empty():
		return none
	if t<=keys[0][0]:
		return keys[0][1]
	for i in range(1,keys.size()):
		if t<keys[i][0]:
			return lerp(keys[i-1][1],keys[i][1],ease_in((t-keys[i-1][0])/(keys[i][0]-keys[i-1][0])))
	return keys[-1][1]

func place(t: float) -> Transform3D:
	var at: Vector3 = path[-1][1]
	var yaw: float = path[-1][2]
	if t<=path[0][0]:
		at = path[0][1]
		yaw = path[0][2]
	else:
		for i in range(1,path.size()):
			if t<path[i][0]:
				var k: float = (t-path[i-1][0])/(path[i][0]-path[i-1][0])
				if path[i].size()>3:
					k = ease_in(k)
				at = path[i-1][1].lerp(path[i][1],k)
				yaw = rad_to_deg(lerp_angle(deg_to_rad(path[i-1][2]),deg_to_rad(path[i][2]),ease_in(k)))
				break
	return Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)),at)

func tracks_of(name_: String,clip: Animation) -> Array:
	if not known.has(name_):
		var rows := []
		for i in bones.get_bone_count():
			rows.append([-1,-1])
		for k in clip.get_track_count():
			var i: int = id.get(String(clip.track_get_path(k).get_concatenated_subnames()),-1)
			if i>=0:
				match clip.track_get_type(k):
					Animation.TYPE_ROTATION_3D:
						rows[i][0] = k
					Animation.TYPE_POSITION_3D:
						rows[i][1] = k
		known[name_] = rows
	return known[name_]

func sample(row: Array,t: float) -> Array:
	var name_: String = row[1]
	var own := name_=="Idle_Loop"
	var clip := HareStoryPoise.stand(self) if own else person.player.get_animation(name_)
	var at: float = row[2]+(t-row[0])*row[3]
	at = fposmod(at,clip.length) if name_.ends_with("Loop") else clampf(at,0.,clip.length-.001)
	# 재생기를 거치지 않고 줄을 바로 읽는다. 같은 때를 여러 번 물어도 늘 같은 자세가 나온다.
	var turn: Array[Quaternion] = []
	var shift: Array[Vector3] = []
	turn.resize(bones.get_bone_count())
	shift.resize(bones.get_bone_count())
	var rows: Array = tracks_of("Idle "+person.who if own else name_,clip)
	for i in bones.get_bone_count():
		turn[i] = clip.rotation_track_interpolate(rows[i][0],at) if rows[i][0]>=0 else rest_turn[i]
		shift[i] = clip.position_track_interpolate(rows[i][1],at) if rows[i][1]>=0 else rest_shift[i]
	# 다리 길이가 다르면 골반 높이도 그만큼 바꾼다. 뼈 길이는 늘 제 것을 쓴다.
	for i in bones.get_bone_count():
		if i!=id.pelvis and i!=id.root:
			shift[i] = rest_shift[i]
	if not own:
		shift[id.pelvis] *= tall
	return [turn,shift]

func pose(t: float) -> void:
	var where := place(t)
	person.transform = Transform3D(where.basis.scaled(person.scale),where.origin)
	var now := 0
	for i in clips.size():
		if clips[i][0]<=t:
			now = i
	var mix := sample(clips[now],t)
	if now>0 and clips[now][4]>.02 and t-clips[now][0]<clips[now][4]:
		var k := ease_in((t-clips[now][0])/clips[now][4])
		var old := sample(clips[now-1],t)
		for i in bones.get_bone_count():
			mix[0][i] = (old[0][i] as Quaternion).slerp(mix[0][i],k)
			mix[1][i] = (old[1][i] as Vector3).lerp(mix[1][i],k)
	for i in bones.get_bone_count():
		bones.set_bone_pose_rotation(i,mix[0][i])
		bones.set_bone_pose_position(i,mix[1][i])
	stroll(t,now)
	var down: Vector3 = curve(sink,t,Vector3.ZERO)
	if down!=Vector3.ZERO:
		var hips: int = id.pelvis
		var g := bones.get_bone_global_pose(hips)
		g.origin += down
		var up := bones.get_bone_global_pose(bones.get_bone_parent(hips)).affine_inverse()*g
		bones.set_bone_pose_position(hips,up.origin)
	for part in ["pelvis","spine_01","spine_02","spine_03","neck_01","Head"]:
		if bend.has(part):
			var a: Vector3 = curve(bend[part],t,Vector3.ZERO)
			twist(id[part],Basis.from_euler(Vector3(deg_to_rad(a.x),deg_to_rad(a.y),deg_to_rad(a.z))))
	for row: Array in look:
		var w := window(row,t)
		if w>0.:
			face_to(row[3].call(t),w)
	var held: float = curve(plant,t,0.)
	if held>0.:
		for side: String in ["l","r"]:
			put_foot(side,t,held)
	for side: String in ["l","r"]:
		for row: Array in hold[side]:
			var w := window(row,t)
			if w>0.:
				var goal: Variant = row[3].call(t)
				var turn: Variant = null
				if goal is Transform3D:
					turn = (goal as Transform3D).basis
					goal = (goal as Transform3D).origin
				reach("upperarm_"+side,"lowerarm_"+side,"hand_"+side,goal,w,turn)
		if not grip[side].is_empty():
			fingers(side,curve(grip[side],t))
	bones.force_update_all_bone_transforms()

# 걸을 때도 서 있던 등과 손이 남는다.
func stroll(t: float,now: int) -> void:
	var walks := func(i: int) -> float: return 1. if String(clips[i][1]) in ["Walk_Loop","Jog_Fwd_Loop"] else 0.
	var w: float = walks.call(now)
	if now>0 and clips[now][4]>.02:
		w = lerpf(walks.call(now-1),w,ease_in((t-clips[now][0])/clips[now][4]))
	if w<=0.:
		return
	var way := HareStoryPoise.of(person.who)
	# 있던 걸음은 싸우러 가는 듯 숙이고 있어 먼저 조금 세운다.
	twist(id.spine_01,Basis(Vector3.RIGHT,-.10*w))
	for part: String in way.lean:
		twist(id[part],Basis.from_euler(way.lean[part]*PI/180.*.6*w))
	if String(clips[now][1])!="Jog_Fwd_Loop":
		for side: String in way.get("carry",[]):
			HareStoryPoise.carry(self,way,side,bones.get_bone_global_pose(id.pelvis).origin.y,w)

func window(row: Array,t: float) -> float:
	# 섞는 시간이 아주 짧으면 컷이 바뀌는 자리라 바로 바꾼다.
	if row[2]<.02:
		return 1. if t>=row[0] and t<row[1] else 0.
	return ease_in((t-row[0])/row[2])*(1.-ease_in((t-row[1])/row[2]))

func spot(bone: String) -> Vector3:
	return world()*bones.get_bone_global_pose(id[bone]).origin

func frame(bone: String) -> Transform3D:
	var g := world()*bones.get_bone_global_pose(id[bone])
	return Transform3D(g.basis.orthonormalized(),g.origin)

# 몸 기준(앞 +Z)으로 돌린다. x 는 앞으로 숙임
func twist(i: int,by: Basis) -> void:
	var g := bones.get_bone_global_pose(i)
	set_turn(i,by*g.basis)

func set_turn(i: int,turn: Basis) -> void:
	var up := bones.get_bone_global_pose(bones.get_bone_parent(i)).basis
	bones.set_bone_pose_rotation(i,(up.inverse()*turn).get_rotation_quaternion())

func face_to(goal: Vector3,w: float) -> void:
	var local := world().affine_inverse()*goal
	for pair: Array in [["neck_01",.35],["Head",.65]]:
		var i: int = id[pair[0]]
		var head := bones.get_bone_global_pose(id.Head)
		var rest := bones.get_bone_global_rest(id.Head)
		var ahead := (head.basis*rest.basis.inverse())*Vector3(0,0,1)
		var want := (local-head.origin-Vector3(0,.10,0)).normalized()
		var q := Quaternion(ahead.normalized(),want)
		var most := deg_to_rad(65.)
		var angle := q.get_angle()
		if angle<.01:
			continue
		twist(i,Basis(q.get_axis().normalized(),minf(angle,most)*w*(pair[1] if pair[0]=="neck_01" else 1.)))

func reach(a: String,b: String,c: String,goal: Vector3,w: float,turn: Variant = null,pole := Vector3.INF) -> void:
	var back := world().affine_inverse()
	var ga := bones.get_bone_global_pose(id[a])
	var gb := bones.get_bone_global_pose(id[b])
	var gc := bones.get_bone_global_pose(id[c])
	var old_turn := gc.basis
	var to := gc.origin.lerp(back*goal,w)
	var l1 := ga.origin.distance_to(gb.origin)
	var l2 := gb.origin.distance_to(gc.origin)
	var line := to-ga.origin
	var far := clampf(line.length(),absf(l1-l2)+.01,(l1+l2)*.998)
	var axis := line.normalized()
	var out := gb.origin-ga.origin if pole==Vector3.INF else pole
	out = (out-axis*out.dot(axis)).normalized()
	var x := (l1*l1-l2*l2+far*far)/(2.*far)
	var elbow := ga.origin+axis*x+out*sqrt(maxf(l1*l1-x*x,0.))
	var tip := ga.origin+axis*far
	twist(id[a],Basis(Quaternion((gb.origin-ga.origin).normalized(),(elbow-ga.origin).normalized())))
	gb = bones.get_bone_global_pose(id[b])
	gc = bones.get_bone_global_pose(id[c])
	twist(id[b],Basis(Quaternion((gc.origin-gb.origin).normalized(),(tip-gb.origin).normalized())))
	if turn!=null:
		var want := (back.basis.orthonormalized()*(turn as Basis)).get_rotation_quaternion()
		set_turn(id[c],Basis(old_turn.get_rotation_quaternion().slerp(want,w)))

func put_foot(side: String,t: float,w: float) -> void:
	var rows: Array = steps[side]
	if rows.is_empty():
		return
	var at: Vector3 = rows[0][1]
	var yaw: float = rows[0][2]
	var lift := 0.
	for i in range(1,rows.size()):
		var k: float = (t-rows[i][0])/.34+1.
		if at.distance_to(rows[i][1])>1.2:
			# 한 걸음에 갈 수 없는 자리는 컷이 바뀐 것이다.
			k = 1. if t>=rows[i][0] else 0.
		if k>=1.:
			at = rows[i][1]
			yaw = rows[i][2]
		elif k>0.:
			at = at.lerp(rows[i][1],ease_in(k))
			yaw = lerpf(yaw,rows[i][2],ease_in(k))
			lift = sin(k*PI)*.085
			break
		else:
			break
	var s := person.scale.x
	var turn := Basis(Vector3.UP,deg_to_rad(yaw))
	var rest := bones.get_bone_global_rest(id["foot_"+side])
	var ankle := at+Vector3(0,rest.origin.y*s+lift,0)+turn*Vector3(0,0,-.03)
	var pitch := Basis(Vector3.RIGHT,lift*3.)
	var knee := world().basis.inverse()*(turn*Vector3(0,.15,1.))
	reach("thigh_"+side,"calf_"+side,"foot_"+side,ankle,w,turn*pitch*rest.basis.orthonormalized(),knee.normalized())
	# 발끝은 바닥과 나란히
	var i: int = id["ball_"+side]
	var own := bones.get_bone_rest(i).basis.get_rotation_quaternion()
	bones.set_bone_pose_rotation(i,bones.get_bone_pose_rotation(i).slerp(own,w))

func fingers(side: String,much: float) -> void:
	var sign_ := -1. if side=="l" else 1.
	for name_: String in ["index","middle","ring","pinky"]:
		for k in 3:
			curl("%s_0%d_%s" % [name_,k+1,side],Vector3(0,0,sign_),deg_to_rad([58.,72.,48.][k])*much)
	for k in 3:
		curl("thumb_0%d_%s" % [k+1,side],Vector3(0,-sign_*.75,sign_*.35).normalized(),deg_to_rad([14.,26.,34.][k])*much)

func curl(bone: String,axis: Vector3,angle: float) -> void:
	var i: int = id[bone]
	var up := bones.get_bone_global_rest(bones.get_bone_parent(i)).basis.get_rotation_quaternion()
	var own := bones.get_bone_rest(i).basis.get_rotation_quaternion()
	bones.set_bone_pose_rotation(i,up.inverse()*Quaternion(axis,angle)*up*own)

# 아직 장면에 붙지 않았을 때는 뼈대 자리를 그대로 쓴다.
func world() -> Transform3D:
	return bones.global_transform if bones.is_inside_tree() else Transform3D.IDENTITY
