class_name HareGlint extends RefCounted
## 물결에 되비쳐 안벽과 뱃전에 어른거리는 햇빛의 빛깔과 세기. 그리는 일은 Finish.gdshaderinc 의 finish_glint 가 한다.
## 견줄 때는 --no-glint 로 끈다.
static var on := "--no-glint" not in OS.get_cmdline_user_args()
# 실제 물이 되비추는 몫은 해가 높을 때 2% 안팎이라 거의 보이지 않는다. 눈에 익은 만큼 키운다.
const GAIN := .30

static func publish(town: Node3D) -> void:
	var way := Vector4.ZERO
	var tone := Vector4(0,0,0,town.weather.clock)
	var s: Dictionary = town.sky.state
	if on and not s.is_empty():
		var sun: DirectionalLight3D = town.sunlight
		var clear := (1.-smoothstep(.2,.7,s.overcast))*(1.-s.moon)
		if town.weather.raining():
			clear = 0.
		var ray := -sun.global_basis.z
		# 수면에서 위로 꺾인 빛. 해가 지평선에 붙으면 너무 먼 물을 찾게 되므로 기울기에 끝을 둔다.
		var up := Vector3(ray.x,maxf(-ray.y,.24),ray.z).normalized()
		# 비껴 드는 해일수록 물이 거울처럼 많이 되비춘다.
		var mirror := .75+1.2*pow(1.-up.y,3.)
		var power := sun.light_energy*GAIN*clear*mirror*lively(town.weather.wind)
		if power>.004:
			var c := sun.light_color.srgb_to_linear()*power
			tone = Vector4(c.r,c.g,c.b,town.weather.clock)
			way = Vector4(up.x,up.y,up.z,crisp(town.weather.wind))
	HareWeather.put("wx_glint",way)
	HareWeather.put("wx_glint_tone",tone)

## 바람이 세면 수면이 잘게 부서져 빛이 흩어진다.
static func lively(wind: float) -> float:
	return lerpf(1.,.35,smoothstep(4.5,10.,wind))

## 그물이 또렷한 정도. 바람이 멎으면 물결이 낮아 빛이 덜 모이고, 산들바람에서 가장 또렷하다.
static func crisp(wind: float) -> float:
	return lerpf(.55,1.,smoothstep(.3,2.2,wind))*lerpf(1.,.4,smoothstep(4.5,10.,wind))
