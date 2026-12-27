class_name HareTaleMate extends RefCounted
## 리조트 이야기의 인물 하나. 걷기, 동작, 보기, 말하기를 시키면 HareStoryActing 이 그 순간의 자세를 만든다.
## 때는 이야기 시계(now)를 쓴다. 앞은 +Z 이고 각도는 도(度)다.
## 손님. 제 몸(guest_이름)이 아직 없으면 있는 몸으로 대신 세운다: [몸, 머리 색, 키]
const GUESTS := {
	"judge":["bucho",Color("8d8a84"),1.02],"judge2":["kacho",Color("55504a"),.97],"reporter":["husband",Color("3a2416"),1.02],"lady":["clerk",Color("2b1c15"),1.],
	"lady2":["mother",Color("6a5a4a"),.98],"oldman":["bucho",Color("cfccc4"),.94],"young":["husband",Color("20140f"),1.],"lady3":["clerk",Color("120d0b"),1.03],"drunk":["bucho",Color("1a1613"),.99]}
var who: HareStoryPerson
var acting: HareStoryActing
var now := 0.
## 이때까지 입을 움직인다
var talking := -1.
var rest := "Idle_Loop"
var arrive := 0.
var block: StaticBody3D
## 세우거나 숨길 때마다 바뀐다. 하던 일을 되풀이하는 roam 이 이것을 보고 그친다.
var turn_no := 0
## 누운 자리(발끝 쪽 자리와 각도). 비우면 선다.
var bed: Variant = null

func _init(home: Node3D,name_: String) -> void:
	who = cast(name_)
	home.add_child(who)
	acting = HareStoryActing.new(who)
	# 옆을 지나가지 못하게 서 있는 동안만 막는다.
	block = StaticBody3D.new()
	var form := CollisionShape3D.new()
	var pill := CapsuleShape3D.new()
	pill.radius = .2
	pill.height = 1.5
	form.shape = pill
	form.position.y = .8
	block.add_child(form)
	block.set_meta("surface","vinyl")
	home.add_child(block)
	stand(Vector3.ZERO,0.)
	hide()

## 아직 없는 인물은 있는 몸으로 대신 세운다.
static func cast(name_: String) -> HareStoryPerson:
	if HareStoryPerson.LOOKS.has("guest_"+name_):
		return HareStoryPerson.make("guest_"+name_)
	if GUESTS.has(name_):
		var row: Array = GUESTS[name_]
		var guest := HareStoryPerson.make(row[0])
		guest.scale *= row[2]
		guest.materials.hair.set_shader_parameter("tone",row[1])
		return guest
	if HareStoryPerson.LOOKS.has(name_) and FileAccess.file_exists(HareStoryPerson.FOLDER+name_+".glb"):
		return HareStoryPerson.make(name_)
	push_warning("[tale] 아직 없는 인물: "+name_)
	return HareStoryPerson.make("husband")

func stand(at: Vector3,yaw := 0.,clip := "Idle_Loop",solid := false) -> HareTaleMate:
	turn_no += 1
	bed = null
	acting.path = [[now,at,yaw]]
	acting.clips = [[now-dice_shift(),clip,0.,1.,0.]]
	rest = clip
	arrive = now
	who.visible = true
	block.position = at
	block.process_mode = Node.PROCESS_MODE_INHERIT if solid else Node.PROCESS_MODE_DISABLED
	(block.get_child(0) as CollisionShape3D).disabled = not solid
	return self

# 여럿이 똑같이 숨 쉬지 않게 저마다 다른 데서 시작한다.
## 등을 대고 눕는다. feet 는 발바닥 자리, toward 는 머리 쪽 각도, side 는 옆으로 돌아누운 각도다.
func lie(feet: Vector3,toward: float,side := 0.) -> HareTaleMate:
	stand(feet,toward)
	bed = Transform3D(Basis(Vector3.UP,deg_to_rad(toward))*Basis(Vector3.RIGHT,PI*.5)*Basis(Vector3.UP,PI+deg_to_rad(side)),feet)
	return self

static func dressed(name_: String) -> bool:
	return HareStoryPerson.LOOKS.has("guest_"+name_) or HareStoryPerson.LOOKS.has(name_)

func dice_shift() -> float:
	return float(absi(hash(who.name))%200)*.01

func hide() -> void:
	turn_no += 1
	who.visible = false
	(block.get_child(0) as CollisionShape3D).disabled = true

func at() -> Vector3:
	return acting.place(now).origin

func yaw() -> float:
	return rad_to_deg(acting.place(now).basis.get_euler().y)

func play(clip: String,speed := 1.,blend := .3) -> HareTaleMate:
	if acting.clips[-1][1]!=clip:
		acting.clips.append([now,clip,0.,speed,blend])
	return self

## 점들을 차례로 걸어간다. 걸리는 시간을 돌려준다.
func go(points: Array,run := false,end_yaw := INF) -> float:
	(block.get_child(0) as CollisionShape3D).disabled = true
	var pace := (2.9 if run else 1.3)*clampf(who.scale.x,.75,1.)
	var from := at()
	var turn := yaw()
	acting.path = [[now,from,turn]]
	acting.clips = [acting.clips[-1]]
	play("Jog_Fwd_Loop" if run else "Walk_Loop",1.25 if who.scale.x<.8 else 1.,.25)
	var t := now
	for p: Vector3 in points:
		var gap := p-from
		if gap.length()<.05:
			continue
		var next := rad_to_deg(atan2(gap.x,gap.z)) if Vector2(gap.x,gap.z).length()>.05 else turn
		var long := gap.length()/pace
		acting.path.append([t+minf(.22,long*.5),from.lerp(p,minf(.22,long*.5)/long),next])
		t += long
		acting.path.append([t,p,next])
		from = p
		turn = next
	if end_yaw!=INF:
		t += .3
		acting.path.append([t,from,end_yaw])
	acting.clips.append([t,rest,0.,1.,.3])
	arrive = t
	return t-now

## 바라볼 자리를 주는 함수. 비우면 앞을 본다.
func watch(what := Callable()) -> HareTaleMate:
	acting.look = [[now,INF,.35,func(_t: float) -> Vector3: return what.call()]] if what.is_valid() else []
	return self

func turn_to(p: Vector3) -> HareTaleMate:
	var from := at()
	var old := yaw()
	acting.path = [[now,from,old],[now+.35,from,rad_to_deg(atan2(p.x-from.x,p.z-from.z))]]
	return self

func eyes() -> Vector3:
	return at()+Vector3.UP*1.62*who.scale.x

func step(clock: float) -> void:
	now = clock
	if not who.visible:
		return
	acting.pose(now)
	if bed is Transform3D:
		who.transform = Transform3D((bed as Transform3D).basis.scaled_local(who.scale),(bed as Transform3D).origin)
	who.face(clampf(.12+.2*sin(now*17.)*sin(now*7.3+1.)+.09*sin(now*29.),0.,.35) if now<talking else 0.,1. if fposmod(now+dice_shift(),3.7)<.11 else 0.)
