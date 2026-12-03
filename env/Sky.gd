extends Node3D
## Time-of-day / weather environment: sun, sky, fog, ambient. Listens to Game.scene_changed.

var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial

func _ready() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = OS.get_cmdline_user_args().find("--noshadow") < 0
	var sd := 100.0   # 해 그림자: 100 m 까지 2단(140 m·4단보다 그림자 그리기 절반)
	var ss := 2
	for a in OS.get_cmdline_user_args():   # 시험용: --shadow=거리,분할
		if a.begins_with("--shadow="):
			var v := a.substr(9).split(",")
			sd = float(v[0]); ss = int(v[1])
	sun.directional_shadow_max_distance = sd
	sun.directional_shadow_mode = [DirectionalLight3D.SHADOW_ORTHOGONAL, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][ss]
	sun.light_angular_distance = 0.6
	add_child(sun)
	sky_mat = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssil_enabled = false
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.fog_enabled = true
	env.fog_density = 0.0025
	env.fog_sky_affect = 0.15
	env.fog_aerial_perspective = 0.6
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.volumetric_fog_enabled = false
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	Game.scene_changed.connect(apply)
	apply(Game.state)

func apply(s: Dictionary) -> void:
	var h: float = s.get("hour", 15.0)
	# sun path: rises east (+x) at 6, sets west at 18, peaks ~55° in summer, ~32° in winter
	var season: String = s.get("season", "spring")
	var peak: float = {"spring": 52.0, "summer": 62.0, "autumn": 42.0, "winter": 30.0}.get(season, 50.0)
	var k: float = clamp((h - 6.0) / 12.0, -0.2, 1.2)
	var elev: float = sin(k * PI) * peak
	var azim: float = lerp(-80.0, 80.0, k)
	# light travels along -z of the node: yaw 0 = shining north, i.e. sun in the south (northern hemisphere)
	sun.rotation_degrees = Vector3(-max(elev, -8.0), -azim, 0)
	var day: float = clamp(elev / 18.0, 0.0, 1.0)
	var dusk: float = clamp(1.0 - abs(elev - 4.0) / 10.0, 0.0, 1.0)
	var weather: String = s.get("weather", "clear")
	var overcast := 0.0
	match weather:
		"cloud": overcast = 0.6
		"rain": overcast = 0.9
		"snow": overcast = 0.8
		"mist": overcast = 0.7
	var warm := Color(1.0, 0.62, 0.38).lerp(Color(1.0, 0.96, 0.9), day)
	sun.light_color = warm
	sun.light_energy = (0.05 + 1.25 * day + 0.35 * dusk) * (1.0 - 0.75 * overcast)
	sun.shadow_opacity = 1.0 - 0.7 * overcast
	var top := Color(0.24, 0.42, 0.72).lerp(Color(0.5, 0.53, 0.57), overcast)
	var hor := Color(0.72, 0.78, 0.84).lerp(Color(0.62, 0.64, 0.66), overcast)
	hor = hor.lerp(Color(0.95, 0.6, 0.42), dusk * (1.0 - overcast) * 0.8)
	var night: float = clamp(-elev / 8.0, 0.0, 1.0)
	top = top.lerp(Color(0.02, 0.03, 0.07), night)
	hor = hor.lerp(Color(0.05, 0.06, 0.1), night)
	sky_mat.sky_top_color = top
	sky_mat.sky_horizon_color = hor
	sky_mat.ground_horizon_color = hor.darkened(0.1)
	sky_mat.ground_bottom_color = hor.darkened(0.6)
	sky_mat.sun_angle_max = 6.0
	sky_mat.sun_curve = 0.08
	env.ambient_light_energy = 0.55 + 0.35 * day
	env.fog_light_color = hor
	env.fog_density = 0.0008 + 0.01 * overcast + (0.02 if weather == "mist" else 0.0)
	env.glow_intensity = 0.3 + 0.5 * night
