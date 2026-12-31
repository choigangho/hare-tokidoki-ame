extends RefCounted
## 중요한 장면에서만 꺼내 쓰는 공기. 다른 자리의 등을 실제로 낮추고 말하는 사람과 그 말이 가리키는 것에만 빛을 남긴다.
## 뒤가 살짝 흐려지고 둘레 소리도 물러난다. 화면에 덧씌우는 것은 없다. 평소 대화에서는 아무 일도 하지 않는다.
##   말과 함께: town.voices().say("할 말",사람,{…,"to":"me","mood":"hide","air":1.,"about":가리키는 자리},town.clock)
##   말 없이:   town.voices().air.hold(빛이 남을 자리,1.)   …   town.voices().air.release()
## power 는 모두에 곱하는 세기다. 0이면 꺼진다(-- --air 0).
const LAMPS := .97      # 멀리 있는 등이 낮아지는 몫
const GLOW := .34       # 말하는 사람 가까운 등에 남는 밝기
const HEAD := 1.9       # 말하는 사람 머리맡에 고이는 빛
const SHADE := .90      # 고르게 퍼진 빛이 낮아지는 몫
const GREY := .12       # 색이 빠지는 몫
const QUIET := 9.       # 둘레 소리가 물러나는 크기(dB)
const BLUR := .038
var power := 1.
var close := 0.         # 등이 가라앉은 정도
var spot := Vector3.ZERO
var lens: CameraAttributesPractical
var base := {}          # 등마다 본디 밝기와 닿는 거리. 손대는 동안에만 갖고 있다
var shade := -1.
var about := Vector3.INF
var pools: Array[OmniLight3D] = []      # 말하는 사람 앞 위에서 얼굴과 어깨에만 닿는 빛, 말이 가리키는 것에 닿는 빛

var held := 0.
var held_at := Vector3.ZERO
var held_on := Vector3.INF

func hold(where: Vector3,much := 1.,what := Vector3.INF) -> void:
	held = much
	held_at = where
	held_on = what
func release() -> void: held = 0.

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if "--air" in args: power = float(args[args.find("--air")+1])

func tick(speech: Node3D,town: Control,eye: Camera3D,delta: float,now: float) -> void:
	var goal := held
	var deep := 2.
	if held>0.:
		spot = held_at
		about = held_on
		if eye: deep = eye.global_position.distance_to(held_at)
	for b: RefCounted in speech.all:
		if b.air<=0.: continue
		var u: float = b.air*speech.pale(b)*speech.plain(b)*smoothstep(b.stay,b.stay-.5,now-b.since)
		if u>goal:
			goal = u
			deep = b.deep
			spot = speech.lips(b)
			about = b.about
	close = lerpf(close,goal,1.-exp(-delta*(2.4 if goal>close else 1.1)))
	for title: String in ["Shop","Hush"]:
		var bus := AudioServer.get_bus_index(title)
		if bus>=0: AudioServer.set_bus_volume_db(bus,-QUIET*close*power)
	if town: lamps(town,close*power)
	if not eye or eye.attributes!=null and eye.attributes!=lens: return      # 컷이 제 렌즈를 쓰는 동안에는 두고 본다
	if close*power<.01:
		eye.attributes = null
		return
	if not lens:
		lens = CameraAttributesPractical.new()
		lens.dof_blur_far_enabled = true
		lens.dof_blur_far_transition = 1.6
	if goal>0.: lens.dof_blur_far_distance = deep+.35
	lens.dof_blur_amount = BLUR*close*power
	eye.attributes = lens

func lamps(town: Control,u: float) -> void:
	if u<.004:
		for pool in pools: pool.visible = false
		for l: OmniLight3D in base:
			if not is_instance_valid(l): continue
			l.light_energy = base[l].x
			l.omni_range = base[l].y
		base.clear()
		if shade>=0.:
			town.mood.ambient_light_energy = shade
			town.mood.adjustment_enabled = false
			shade = -1.
		return
	if shade<0.:
		shade = town.mood.ambient_light_energy
		for l: OmniLight3D in town.lit: if is_instance_valid(l) and l.global_position.distance_to(spot)<16.: base[l] = Vector2(l.light_energy,l.omni_range)
	for l: OmniLight3D in base:
		if not is_instance_valid(l): continue
		var far := Vector2(l.global_position.x-spot.x,l.global_position.z-spot.z).length()
		l.omni_range = base[l].y*lerpf(1.,.80,u)      # 빛이 닿는 데도 좁아진다
		l.light_energy = base[l].x*lerpf(1.,lerpf(GLOW,1.-LAMPS,smoothstep(.8,1.7,far)),u)
	while pools.size()<2:
		var l := OmniLight3D.new()
		l.light_color = Color("ffcf94")
		l.omni_attenuation = .8
		town.street.add_child(l)
		pools.append(l)
	var ahead: Vector3 = ((town.eye.global_position-spot)*Vector3(1,0,1)).normalized()
	pools[0].visible = true
	pools[0].omni_range = 1.25
	pools[0].light_energy = HEAD*u
	pools[0].global_position = spot+ahead*.55+Vector3(0,.50,0)
	pools[1].visible = about!=Vector3.INF
	if about!=Vector3.INF:
		pools[1].omni_range = .62
		pools[1].light_energy = HEAD*.8*u
		pools[1].global_position = about+Vector3(0,.34,0)+ahead*.10
	town.mood.ambient_light_energy = shade*(1.-SHADE*u)
	town.mood.adjustment_enabled = true
	town.mood.adjustment_saturation = 1.-GREY*u
