extends RefCounted
## 말에 따라 조금 달라지는 가게의 공기. 귓속말에는 둘레 소리가 물러나고 말하는 사람 뒤가 살짝 흐려진다. 외침 뒤에는 잠깐 조용해진다.
## 화면에 덧씌우는 것은 없다. power 하나로 세기를 정하고 0이면 꺼진다(-- --air 0). 말풍선이 옅어지는 만큼 함께 돌아온다.
const QUIET := 13.      # 귓속말에 둘레 소리가 물러나는 크기(dB)
const HUSHED := 9.      # 외친 뒤의 고요(dB)
const BLUR := .038
const DIM := .07        # 귓속말에 어두워지는 정도
var power := 1.
var near := 0.          # 지금 귓속말에 든 정도
var after := 0.         # 외친 뒤 고요의 정도
var shouted := -99.
var lens: CameraAttributesPractical

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if "--air" in args: power = float(args[args.find("--air")+1])

func tick(speech: Node3D,eye: Camera3D,delta: float,now: float) -> void:
	var goal := 0.
	var deep := 2.
	for b: RefCounted in speech.all:
		if b.loud>1.5 and b.since>shouted: shouted = b.since
		if b.mood!="hide" or b.to!="me": continue
		var u: float = speech.pale(b)*speech.plain(b)*smoothstep(b.stay,b.stay-.6,now-b.since)
		if u>goal:
			goal = u
			deep = b.deep
	near = move_toward(near,goal,delta*(1.1 if goal>near else .8))
	var t := now-shouted
	after = smoothstep(.5,.9,t)*(1.-smoothstep(1.6,3.4,t))
	var u := smoothstep(0.,1.,near)*power
	for title: String in ["Shop","Hush"]:
		var bus := AudioServer.get_bus_index(title)
		if bus>=0: AudioServer.set_bus_volume_db(bus,-QUIET*u-HUSHED*after*power)
	if not eye or eye.attributes!=null and eye.attributes!=lens: return      # 컷이 제 렌즈를 쓰는 동안에는 두고 본다
	if u<.004:
		eye.attributes = null
		return
	if not lens:
		lens = CameraAttributesPractical.new()
		lens.dof_blur_far_enabled = true
	if goal>0.: lens.dof_blur_far_distance = deep+.35
	lens.dof_blur_far_transition = 1.6
	lens.dof_blur_amount = BLUR*u
	lens.exposure_multiplier = 1.-DIM*u
	eye.attributes = lens
