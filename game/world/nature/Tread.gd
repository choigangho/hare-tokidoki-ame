class_name HareTread extends Node
## 걸으면 발밑의 풀이 밀려 눕고, 지나가면 천천히 일어선다. 자리만 정하고 눕히는 일은 Breeze.gdshaderinc 의 tread 가 한다.
## 견줄 때는 --no-tread 로 끈다.
static var on := "--no-tread" not in OS.get_cmdline_user_args()
const NAMES: Array[StringName] = [&"wx_tread_a",&"wx_tread_b",&"wx_tread_c",&"wx_tread_d"]
# 지나온 자리를 남기는 간격(m)과 풀이 일어서기 시작하는 때, 다 일어서는 때(초)
const STRIDE := .8
const REST := .25
const RISE := 2.0
var town: Node3D
# 새 자리부터 [자리, 떠난 지 지난 시간]
var trail: Array[Array] = []
var sent := false

func build(target: Node3D) -> void:
	town = target

func _process(delta: float) -> void:
	if not town.preview:
		advance(Vector3(town.walker.eye.x,town.walker.foot_y,town.walker.eye.z),delta,not town.rooms or not town.rooms.inside())

func advance(foot: Vector3,delta: float,outdoors := true) -> void:
	if not on or not outdoors:
		if sent:
			clear()
		return
	# 옮겨 놓은 자리까지 길게 눕지 않게 한다.
	if trail.is_empty() or foot.distance_to(trail[0][0])>STRIDE*2.5:
		trail.clear()
		for i in 3:
			trail.append([foot,RISE])
	for spot in trail:
		spot[1] += delta
	if Vector2(foot.x-trail[0][0].x,foot.z-trail[0][0].z).length()<.05:
		trail[0][1] = 0.
	elif foot.distance_to(trail[0][0])>STRIDE:
		trail.push_front([foot,0.])
		trail.pop_back()
	# 가장 오래된 자리는 버려지기 전에 다 일어서 있어야 풀이 튀지 않는다.
	var part := clampf(foot.distance_to(trail[0][0])/STRIDE,0.,1.)
	var kept := [1.,lerpf(1.,.7,part),lerpf(.7,0.,part)]
	put(0,foot,1.)
	for i in 3:
		put(i+1,trail[i][0],pressed(trail[i][1])*kept[i])
	sent = true

## 떠난 지 t 초 된 풀이 누운 정도. 다 일어선 뒤 반대로 조금 넘어갔다 멎는다.
static func pressed(t: float) -> float:
	return 1.-smoothstep(REST,RISE*.7,t)-.10*sin(clampf((t-RISE*.55)/(RISE*.45),0.,1.)*PI)

func put(i: int,at: Vector3,amount: float) -> void:
	RenderingServer.global_shader_parameter_set(NAMES[i],Vector4(at.x,at.y,at.z,amount))

func clear() -> void:
	trail.clear()
	sent = false
	for i in 4:
		put(i,Vector3(0,-1000,0),0.)

func _exit_tree() -> void:
	clear()
