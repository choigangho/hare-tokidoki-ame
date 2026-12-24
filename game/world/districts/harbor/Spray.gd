class_name HareSpray extends MultiMeshInstance3D
## 태풍과 소나기 돌풍 때 안벽에 튀는 물보라. 움직임은 모두 Spray.gdshader 가 셈하고 여기서는 자리만 잡는다.
# 물에 닿는 안벽(부두 좌표). 두 끝과 물 쪽 방향
const WALLS := [[Vector2(-18.,16.12),Vector2(18.,16.12),Vector2(0.,1.)],[Vector2(-29.,18.12),Vector2(-18.,18.12),Vector2(0.,1.)],
	[Vector2(18.,20.12),Vector2(46.,20.12),Vector2(0.,1.)],[Vector2(-28.88,18.5),Vector2(-28.88,42.5),Vector2(1.,0.)],
	[Vector2(45.88,20.5),Vector2(45.88,44.5),Vector2(-1.,0.)]]
const APART := 2.4
const DROPS := 110
const MIST := 28
# 이보다 약한 바람에는 튀지 않는다.
const CALM := 5.
var town: Node3D
var paint := ShaderMaterial.new()

func build(target: Node3D,dock: Node3D,level: float) -> void:
	town = target
	paint.shader = preload("res://shaders/Spray.gdshader")
	var card := QuadMesh.new()
	card.size = Vector2(2,2)
	card.material = paint
	var places: Array[Transform3D] = []
	var bounds := AABB(dock.global_position,Vector3.ZERO)
	for wall: Array in WALLS:
		var a: Vector2 = wall[0]
		var b: Vector2 = wall[1]
		var many := roundi(a.distance_to(b)/APART)
		var sea := Vector3(wall[2].x,0,wall[2].y)
		var frame := dock.global_basis*Basis(Vector3.UP.cross(sea),Vector3.UP,sea)
		for i in many:
			var at := a.lerp(b,(i+.5)/many)
			var foot := dock.to_global(Vector3(at.x,0,at.y))
			foot.y = level
			places.append(Transform3D(frame,foot))
			bounds = bounds.expand(foot)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = card
	multimesh.instance_count = places.size()*(DROPS+MIST)
	var n := 0
	for i in places.size():
		for j in DROPS+MIST:
			multimesh.set_instance_transform(n,places[i])
			multimesh.set_instance_custom_data(n,Color(i,j,1. if j>=DROPS else 0.,APART))
			n += 1
	custom_aabb = bounds.grow(4.)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false

func _process(_delta: float) -> void:
	var afloat := get_parent() as HareAfloat
	visible = afloat.shown>0. and town.weather.wind>CALM
	if visible:
		paint.set_shader_parameter("clock",afloat.clock)
