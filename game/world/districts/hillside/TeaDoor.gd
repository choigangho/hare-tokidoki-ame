extends "res://world/buildings/Shop.gd"
## 금붕어 가게와 자주색 판벽 사이. N306 사진의 줄무늬 차양과 초록 디딤 자리다.
const DOOR := 6.02
const TOP := .40
const HALF := .728
const DEPTH := [.54,.77,1.,1.23]
const RISE := .185
# 금붕어 어항을 들여다보는 붉은 디딤 두 단(N306 H180). 높이는 골목 바닥에서 잰다.
const RED_AT := 3.72
const RED_BASE := -.155
const RED_DEPTH := [.74,1.03]
const WOOD := "734632"
const GLOW := "f2c98d"
const STRIPE_BLUE := "3f6487"
const STRIPE_PALE := "d9d3bd"
const STRIPE_GOLD := "bf9a45"

var concrete: Texture2D
var center: Vector2
var red := Vector2(INF,INF)

func floor_at(flat: Vector2,ground: float) -> float:
	if flat.distance_squared_to(red)<1.3:
		var q := to_local(Vector3(flat.x,position.y,flat.y))
		if absf(q.x-RED_AT)<=.62 and q.z>=.40 and q.z<=RED_DEPTH[1]:
			return position.y+RED_BASE+(.36 if q.z<=RED_DEPTH[0] else .18)
	if flat.distance_squared_to(center)>1.1:
		return ground
	var p := to_local(Vector3(flat.x,position.y,flat.y))
	if absf(p.x-DOOR)<=HALF and p.z>=.29:
		for i in range(DEPTH.size()):
			if p.z<=DEPTH[i]:
				return position.y+TOP-RISE*i
	return ground

func part_material(tint: String) -> Material:
	if timber and tint in [INK,WOOD]:
		return joinery(tint)
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in ["3f5f4d","55806a","8d2a2e","b33a3c"] and concrete:
		mat.albedo_texture = concrete
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
	if tint==GLOW:
		mat.emission_enabled = true
		mat.emission = Color(GLOW)
		mat.emission_energy_multiplier = .41
	return mat

func build(house: Dictionary) -> void:
	var a: Array = house.poly[0]
	var b: Array = house.poly[3]
	position = Vector3(a[0],house.z,-float(a[1]))
	var axis := position.direction_to(Vector3(b[0],position.y,-float(b[1])))
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	var door := to_global(Vector3(DOOR,0,.76))
	center = Vector2(door.x,door.z)
	for i in range(DEPTH.size()):
		var front: float = DEPTH[i]
		var back: float = 0. if i==0 else DEPTH[i-1]
		var y := TOP-RISE*i
		var mid := Vector3(DOOR,y,(front+back)*.5)
		piece(mid-Vector3(0,(y+.33)*.5,.012),Vector3(2.*HALF-.032,y+.19,front-back),"3f5f4d")
		piece(mid-Vector3.UP*.035,Vector3(2.*HALF,.07,front-back),"55806a")
		for d: float in [.038,.055]:
			piece(Vector3(DOOR,y+.001,front-d),Vector3(1.39,.002,.007),"3f5f4d")
	var spot := to_global(Vector3(RED_AT,0,.72))
	red = Vector2(spot.x,spot.z)
	for i in 2:
		var back: float = .43 if i==0 else RED_DEPTH[0]
		var front: float = RED_DEPTH[i]
		var y := RED_BASE+(.36 if i==0 else .18)
		piece(Vector3(RED_AT,(y-.5)*.5-.012,(front+back)*.5-.01),Vector3(1.21,y+.5,front-back),"8d2a2e")
		piece(Vector3(RED_AT,y-.02,(front+back)*.5),Vector3(1.24,.04,front-back+.012),"b33a3c")
	piece(Vector3(DOOR,1.483,.133),Vector3(1.24,2.06,.029),INK)
	for i in range(17):
		piece(Vector3(DOOR+(i-8)*.075,1.483,.168),Vector3(.046 if i%8==0 else .023,2.06,.035),WOOD)
	for y: float in [.505,.846,1.55,2.32]:
		piece(Vector3(DOOR,y,.183),Vector3(1.25,.054,.034),WOOD)
	piece(Vector3(DOOR-.55,1.314,.211),Vector3(.036,.228,.028),"a88a58")
	load_type()
	piece(Vector3(DOOR-.876,1.59,.171),Vector3(.247,.845,.101),INK)
	piece(Vector3(DOOR-.876,1.59,.228),Vector3(.212,.81,.023),GLOW)
	letter("甘\n味\n処",Vector3(DOOR-.876,1.59,.244),.163,INK)
	for x: float in [DOOR-.68,DOOR+.68]:
		piece(Vector3(x,2.486,.127),Vector3(.034,.048,.252),WOOD)
	piece(Vector3(DOOR,2.522,.214),Vector3(1.55,.031,.031),WOOD)
	for i in range(3):
		var cloth := QuadMesh.new()
		cloth.size = Vector2(.419,.425)
		cloth.subdivide_width = 11
		cloth.subdivide_depth = 9
		var dye := ShaderMaterial.new()
		dye.shader = preload("res://shaders/DyedCloth.gdshader")
		dye.set_shader_parameter("panel",float(i))
		dye.set_shader_parameter("sweets",true)
		cloth.material = dye
		var curtain := MeshInstance3D.new()
		curtain.mesh = cloth
		curtain.position = Vector3(DOOR+(i-1)*.433,2.316,.231)
		curtain.extra_cull_margin = .18
		curtain.visibility_range_end = 55.
		add_child(curtain)
	# 파랑과 노랑 줄무늬 차양
	var tilt := Basis(Vector3.RIGHT,.36)
	for i in 15:
		var x := DOOR-1.32+i*.155
		var stripe: String = [STRIPE_BLUE,STRIPE_PALE,STRIPE_GOLD][i%3]
		piece(Vector3(x,2.93,.60),Vector3(.155,.022,.96),stripe,tilt)
		piece(Vector3(x,2.68,1.045),Vector3(.155,.19,.014),stripe)
	for x: float in [DOOR-1.38,DOOR+.90]:
		span(Vector3(x,2.72,.15),Vector3(x,2.75,1.03),.025,.025,INK)
	finish_parts()
