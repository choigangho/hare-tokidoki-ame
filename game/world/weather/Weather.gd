class_name HareWeather extends Node
## 날씨의 한 상태. 바람, 비, 젖음, 구름의 흐름을 여기서 정하고 전역 셰이더 값(wx_*)과 신호로 내보낸다.
## 풍속과 풍향은 기상청 후쿠야마 관측에서 잡았다(docs/world/WEATHER.md).
signal changed(kind: String)

# air: 하늘과 빛의 번호(Alley.AIR). wind: 풍속(m/s), from: 불어오는 쪽(도, 북 0·동 90), gust: 돌풍의 폭
# pour: 비의 세기(가장 약할 때, 가장 셀 때). 비와 바람은 따로 논다. 장마 폭우에는 바람이 약하고 태풍에는 비가 눕는다.
const KINDS := {
	"clear":{"air":0,"wind":3.0,"from":200.,"gust":.55},
	"cloudy":{"air":1,"wind":1.9,"from":25.,"gust":.45},
	"drizzle":{"air":2,"wind":1.5,"from":30.,"gust":.4,"pour":[.04,.2]},
	"baiu":{"air":2,"wind":2.4,"from":60.,"gust":.7,"pour":[.25,.75]},
	"shower":{"air":5,"wind":4.5,"from":250.,"gust":.8,"pour":[.0,1.]},
	"typhoon":{"air":6,"wind":9.0,"from":90.,"gust":.8,"pour":[.35,1.]},
	"after":{"air":3,"wind":2.6,"from":235.,"gust":.5},
	# 해 질 녘에는 바닷바람과 산바람이 바뀌며 바람이 멎는다(夕凪).
	"dusk":{"air":4,"wind":.8,"from":190.,"gust":.4},
	# 밤과 새벽에는 산에서 바다로 약한 바람이 불고, 아침에 바뀌며 잠깐 멎는다(朝凪).
	"dawn":{"air":7,"wind":1.2,"from":25.,"gust":.4},
	"morning":{"air":8,"wind":1.0,"from":25.,"gust":.4},
	"night":{"air":9,"wind":1.4,"from":20.,"gust":.4},
	# 해무는 바람이 약할 때 남쪽 바다에서 밀려온다.
	"fog":{"air":10,"wind":.5,"from":200.,"gust":.3},
}
# 옛 번호(맑음, 흐림, 비, 갠 뒤, 저녁)로 부를 때의 날씨
const PLAIN := ["clear","cloudy","baiu","after","dusk","shower","typhoon","dawn","morning","night","fog","dusk"]
const RAINS := ["drizzle","baiu","shower","typhoon"]
# 빗방울 무늬가 이어지는 거리. 셰이더의 상자 폭(22m)과 그 절반이 모두 나누어떨어져야 한다.
const WRAP := 44.
const CLOUD_M := 1536.

var town: Node3D
var kind := "clear"
var since := 0.
var pour := .35
## 비의 세기를 붙박으면 날씨의 흐름을 따르지 않는다(F9, --pour).
var steady_pour := false
## 바람을 붙박는다(--wind 풍속@불어오는 쪽).
var steady_wind := Vector2(-1.,0.)
var wind := 3.
var gust := .55
var heading := toward(200.)
## 마을이 젖은 정도. 비를 맞으면 1, 다 마르면 0
var wet := 0.
## 홈통과 도랑에 흐르는 물 0~1. 비보다 늦게 차고 늦게 마른다.
var flow := 0.
var run := Vector2.ZERO
var clock := 0.
var spin := 0.
var fallen := Vector2.ZERO
var cloud := Vector2.ZERO
var started := false

## 불어오는 쪽(도)을 불어 가는 방향(동, 남)으로 바꾼다.
static func toward(from: float) -> Vector2:
	return Vector2(-sin(deg_to_rad(from)),cos(deg_to_rad(from)))

func build(target: Node3D) -> void:
	town = target
	var given := option("--pour")
	if given:
		pour = clampf(float(given),0.,1.)
		steady_pour = true
	given = option("--wind")
	if given:
		steady_wind = Vector2(float(given.get_slice("@",0)),float(given.get_slice("@",1)) if "@" in given else 200.)

static func option(flag: String) -> String:
	var args := OS.get_cmdline_user_args()
	var i := args.find(flag)
	return args[i+1] if i>=0 and i+1<args.size() and not args[i+1].begins_with("--") else ""

func raining() -> bool:
	return kind in RAINS

## 날씨를 바꾼다. 하늘은 부르는 쪽(Town.set_air)이 바꾸고, 바람과 젖음은 여기서 천천히 따라간다.
func start(next: String) -> void:
	if not KINDS.has(next):
		push_error("[weather] 없는 날씨 "+next)
		return
	kind = next
	since = 0.
	# 켠 직후와 정지 화면에서는 이미 그 날씨였던 것으로 친다.
	if not started or town.preview:
		started = true
		settle()
	changed.emit(kind)
	publish()

func settle() -> void:
	var now := course()
	wind = now.wind
	gust = now.gust
	heading = toward(now.from)
	if not steady_pour:
		pour = now.pour if not town.preview else .35
	wet = 1. if raining() else .62 if kind=="after" else .12 if kind=="cloudy" else 0.
	flow = pour if raining() else .12 if kind=="after" else 0.

## 지금 날씨가 흘러가는 자리. 소나기는 돌풍이 먼저 오고, 태풍은 눈이 지나면 바람이 돌아선다.
func course() -> Dictionary:
	var base: Dictionary = KINDS[kind]
	var span: Array = base.get("pour",[0.,0.])
	var now := {"wind":float(base.wind),"from":float(base.from),"gust":float(base.gust),"pour":0.}
	# 두 물결이 어긋나며 오르내려 같은 흐름이 되풀이되지 않는다.
	var drift := clampf(.5+.34*sin(since*.021+.4)+.26*sin(since*.0131+1.),0.,1.)
	now.pour = lerpf(span[0],span[1],drift)
	now.wind *= .85+.3*drift
	if kind=="shower":
		# 9분에 한 차례. 찬 바람이 먼저 내려오고 굵은 비가 쏟아진 뒤 빠르게 잦아든다.
		var t := fposmod(since,540.)
		var front := smoothstep(0.,20.,t)*(1.-smoothstep(60.,240.,t))
		now.pour = maxf(.06,smoothstep(20.,70.,t)*(1.-smoothstep(200.,420.,t)))
		now.wind = 1.6+6.4*front
	elif kind=="typhoon":
		# 14분에 한 차례. 동풍, 잠깐 잔잔한 눈, 남서풍
		var t := fposmod(since,840.)
		var eye := smoothstep(430.,480.,t)*(1.-smoothstep(560.,585.,t))
		var behind := smoothstep(520.,560.,t)*(1.-smoothstep(800.,840.,t))
		now.from = lerpf(90.,230.,behind)
		now.wind = lerpf(now.wind,1.1,eye)
		now.gust = lerpf(now.gust,1.,behind)
		now.pour = lerpf(now.pour,.12+.35*drift,maxf(eye,behind))
	if steady_wind.x>=0.:
		now.wind = steady_wind.x
		now.from = steady_wind.y
	return now

func _process(delta: float) -> void:
	since += delta
	var now := course()
	wind = move_toward(wind,now.wind,delta*maxf(.15,absf(now.wind-wind)*.12))
	gust = move_toward(gust,now.gust,delta*.05)
	heading = heading.slerp(toward(now.from),1.-exp(-delta*.08)).normalized() if heading.dot(toward(now.from))>-.999 else heading.rotated(.01)
	if not steady_pour and not town.preview:
		pour = move_toward(pour,now.pour,delta*.04)
	soak(delta)
	run += heading*wind*delta
	clock += delta*clampf(sqrt(wind/2.5),.55,2.2)
	var here := velocity(town.camera.global_position)
	fallen = Vector2(fposmod(fallen.x+here.x*delta,WRAP),fposmod(fallen.y+here.y*delta,WRAP))
	spin = fposmod(spin+here.length()*1.1*delta,TAU*100.)
	# 하늘 그림은 실제보다 낮게 떠 있어 그만큼 느리게 흐르게 한다.
	var aloft := .5*wind+.9*maxf(0.,wind-3.)
	cloud += heading*maxf(.6,aloft)*delta/CLOUD_M
	cloud = Vector2(fposmod(cloud.x,1.),fposmod(cloud.y,1.))
	publish()

## 비를 맞으면 금세 젖고, 해와 바람이 말린다. 실제로 한 시간쯤 걸리는 일을 볕에서 7분, 흐린 날 15분으로 줄였다.
func soak(delta: float) -> void:
	var fed := pour if raining() else 0.
	if fed>flow or not town.preview:
		flow = move_toward(flow,fed,delta/(25. if fed>flow else 90.))
	if raining():
		wet = move_toward(wet,1.,delta*(.004+.05*pour))
	elif not town.preview:
		var sun := kind in ["clear","after"]
		wet = move_toward(wet,0.,delta/(420. if sun else 900.)*(.7+.12*wind))

func publish() -> void:
	var here := velocity(town.camera.global_position)
	put("wx_wind",Vector4(heading.x,heading.y,wind,gust))
	put("wx_run",Vector4(run.x,run.y,clock,spin))
	put("wx_rain",Vector4(fallen.x,fallen.y,here.x,here.y))
	put("wx_cloud",Vector4(cloud.x,cloud.y,0.,0.))
	put("wx_wet",Vector4(wet,pour if raining() else 0.,1. if raining() else 0.,flow))

static func put(key: StringName,value: Vector4) -> void:
	RenderingServer.global_shader_parameter_set(key,value)

## 셰이더의 gust_wave, wind_speed 와 같은 식. 소리와 비가 눈앞의 나무와 같은 돌풍을 탄다.
func gust_wave(at: Vector2) -> float:
	var q := at-run
	var slow := q.dot(Vector2(.041,-.026))
	var g := .50*sin(slow+1.2*sin(q.dot(Vector2(-.019,-.033))))
	g += .32*sin(q.dot(Vector2(.071,.112))+1.7+.8*sin(slow))
	g += .18*sin(q.dot(Vector2(-.235,.171))+4.1)
	return g+.45*g*absf(g)

func speed_at(p: Vector3) -> float:
	return wind*maxf(.08,1.+gust*gust_wave(Vector2(p.x,p.z)))*lerpf(.72,1.15,smoothstep(4.,60.,p.y))

func velocity(p: Vector3) -> Vector2:
	return heading*speed_at(p)
