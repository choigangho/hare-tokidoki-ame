class_name HareLook extends Node3D
## 재질과 조명의 새 기준. 지금은 골목 한 곳(학교 옹벽 앞, E03 N117~N130)에서만 시험한다.
## 켜면 하늘빛이 방향을 갖고, 골목을 비추는 반사 상자가 생기고, 그 안의 재질에 공통 마감을 덧입힌다.
const TRIAL := AABB(Vector3(243,10,-184),Vector3(50,24,40))
# 하늘빛 비율, 하늘빛 세기, 한 색 하늘빛, 햇빛 배수, 바닥 되비침 배수, 노출 배수, 대비, 채도, 젖음, 넓은 그늘
static var AIR := [
	[.25,1.0,"e0d8c8",1.50,2.4,.97,1.07,1.03,0.,2.4],
	[.45,.95,"d3d6d8",1.0,1.4,1.0,1.05,1.0,.12,1.5],
	[.50,1.0,"bccad6",1.0,1.0,1.02,1.07,.97,1.,1.5],
	[.40,.75,"cfd9da",1.12,1.7,1.0,1.05,1.03,.62,1.6],
	[.45,.72,"c8bdcf",1.08,1.6,1.0,1.06,1.04,0.,1.6],
]
var finish := HareFinish.new()
var probes: Array[ReflectionProbe] = []
var town: Node3D

func build(target: Node3D) -> void:
	town = target
	# 골목 방향으로 세 칸. 유리와 젖은 바닥에 맞은편 담과 하늘이 비친다.
	for spot: Array in [[Vector3(279.5,18.6,-167.0),Vector3(16,16,20)],[Vector3(266.5,18.4,-162.4),Vector3(16,16,20)],[Vector3(252.5,18.0,-156.6),Vector3(18,16,20)]]:
		var probe := ReflectionProbe.new()
		probe.position = spot[0]
		probe.size = spot[1]
		probe.box_projection = true
		probe.enable_shadows = false
		probe.max_distance = 90.
		probe.blend_distance = 2.5
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		# 하늘빛은 환경에서 그대로 받고 비침만 이 상자가 맡는다.
		probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		add_child(probe)
		probes.append(probe)
	var count := finish.apply(target,TRIAL)
	print("[look] 재질 ",count,"곳을 공통 마감 ",finish.coated.size(),"종으로 바꿈")

func set_weather(index: int) -> void:
	town.set_air(index)
	var a: Array = AIR[index]
	var env: Environment = town.camera.environment
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = a[0]
	env.ambient_light_energy = a[1]
	env.ambient_light_color = Color(a[2])
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.sky.sky_material.set_shader_parameter("ground_light",1.)
	town.sunlight.light_energy *= a[3]
	town.bounce.light_energy *= a[4]
	env.tonemap_exposure *= a[5]
	env.adjustment_contrast = a[6]
	env.adjustment_saturation = a[7]
	finish.set_wet(a[8])
	for probe in probes:
		probe.update_mode = ReflectionProbe.UPDATE_ALWAYS
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
	town.contact_material.set_shader_parameter("wide_shade",a[9])

func leave() -> void:
	finish.undo()
	var env: Environment = town.camera.environment
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution = 1.
	env.sky.sky_material.set_shader_parameter("ground_light",0.)
	town.contact_material.set_shader_parameter("wide_shade",0.)
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.03
	town.set_air(town.air_index)
	queue_free()
