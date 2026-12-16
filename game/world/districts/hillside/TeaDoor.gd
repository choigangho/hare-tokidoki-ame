extends "res://world/buildings/Shop.gd"
## 금붕어 가게와 염색집 사이. 문지방부터 내려오며 돌을 놓는다.
const DOOR := 8.62
const HALF := .728
const DEPTH := [.54,.77,1.,1.23]
const RISE := .155
const WOOD := "734632"
const GLOW := "f2c98d"

var concrete: Texture2D
var center: Vector2

func floor_at(flat: Vector2,ground: float) -> float:
	if flat.distance_squared_to(center)>1.1:
		return ground
	var p := to_local(Vector3(flat.x,position.y,flat.y))
	if absf(p.x-DOOR)<=HALF and p.z>=.29:
		for i in range(DEPTH.size()):
			if p.z<=DEPTH[i]:
				return position.y+.45-RISE*i
	return ground

func part_material(tint: String) -> Material:
	if timber and tint in [INK,WOOD]:
		return joinery(tint)
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in ["827a70","a8a095"] and concrete:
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
		var y := .45-RISE*i
		var mid := Vector3(DOOR,y,(front+back)*.5)
		piece(mid-Vector3(0,(y+.33)*.5,.012),Vector3(2.*HALF-.032,y+.19,front-back),"827a70")
		piece(mid-Vector3.UP*.035,Vector3(2.*HALF,.07,front-back),"a8a095")
		for d: float in [.038,.055]:
			piece(Vector3(DOOR,y+.001,front-d),Vector3(1.39,.002,.007),"827a70")
	# 腰窓 아래 판벽은 남기고 창살 뒤로 종이빛을 비춘다.
	piece(Vector3(6.31,1.62,.091),Vector3(2.51,1.19,.065),INK)
	piece(Vector3(6.31,1.62,.13),Vector3(2.39,1.08,.018),GLOW)
	for i in range(33):
		piece(Vector3(5.11+i*.075,1.62,.157),Vector3(.048 if i%8==0 else .019,1.12,.033),WOOD)
	for y: float in [1.086,1.337,1.893,2.154]:
		piece(Vector3(6.31,y,.165),Vector3(2.45,.032,.036),WOOD)
	piece(Vector3(6.31,1.032,.147),Vector3(2.6,.063,.245),WOOD)
	piece(Vector3(DOOR,1.483,.083),Vector3(1.24,2.06,.029),INK)
	for i in range(17):
		piece(Vector3(DOOR+(i-8)*.075,1.483,.118),Vector3(.046 if i%8==0 else .023,2.06,.035),WOOD)
	for y: float in [.505,.846,1.55,2.32]:
		piece(Vector3(DOOR,y,.133),Vector3(1.25,.054,.034),WOOD)
	piece(Vector3(8.07,1.314,.161),Vector3(.036,.228,.028),"a88a58")
	load_type()
	piece(Vector3(7.744,1.59,.121),Vector3(.247,.845,.101),INK)
	piece(Vector3(7.744,1.59,.178),Vector3(.212,.81,.023),GLOW)
	letter("甘\n味\n処",Vector3(7.744,1.59,.194),.163,INK)
	for x: float in [7.94,9.30]:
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
	finish_parts()
