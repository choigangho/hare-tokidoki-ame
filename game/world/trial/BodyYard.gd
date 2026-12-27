class_name HareBodyYard extends Node3D
## 몸을 시험하는 작은 비탈. 형태만 있다. 마을과 이어지지 않는다.
## 윗골목 → 배수로 → 물 찬 지하 → 낮은 구멍 → 벽 틈 → 사다리 → 아랫골목 → 밧줄 → 돌계단 → 윗골목으로 한 바퀴 돈다.
const PAINT := {
	"concrete":Color(.56,.55,.52),"damp":Color(.43,.43,.41),"stone":Color(.44,.43,.4),"moss":Color(.27,.33,.2),"dirt":Color(.42,.33,.24),
	"leaves":Color(.45,.31,.17),"wood":Color(.42,.31,.21),"metal":Color(.33,.33,.34),"plaster":Color(.74,.71,.64),"tile":Color(.17,.18,.2),
}
const LANE_Y := 0.
const LOW_Y := -6.
const FLOOR_Y := -9.6
const WATER_Y := -8.95
const DRAIN_HALF := .27
var tools: Dictionary = {}
var body: HareBody
var grit: Texture2D
var drain := PackedVector3Array()

func _ready() -> void:
	weather()
	grit = make_grit()
	build()
	for kind: String in tools:
		pour(kind)
	body = HareBody.new()
	add_child(body)
	settle_in()
	var guide := HareBodyGuide.new()
	guide.body = body
	add_child(guide)
	if "--play" in OS.get_cmdline_user_args():
		var pilot: Node = load("res://tests/BodyPlay.gd").new()
		pilot.set("yard",self)
		add_child(pilot)
	elif "--check" in OS.get_cmdline_user_args():
		var checker: Node = load("res://tests/CheckBody.gd").new()
		checker.set("yard",self)
		add_child(checker)

func build() -> void:
	upper_lane()
	drain_run()
	tank()
	crawl()
	lower_lane()
	leaf_slope()
	west_climb()

func settle_in() -> void:
	loose_things()
	body.place(Vector3(-15.2,1.28,0.),-PI/2.)

## 마구 누르기 검사가 시작할 자리와 벗어나면 안 되는 범위
func starts() -> Array[Vector3]:
	return [Vector3(-15.2,1.3,0),Vector3(-4,.05,0),Vector3(3.5,.05,0),Vector3(9,-9.5,19),Vector3(1,-8.65,18),Vector3(-3.5,-8.65,18),
		Vector3(-3.5,-8.65,13),Vector3(-8,-5.95,12),Vector3(-12,-5.95,11),Vector3(-12,-2.35,8)]

func room() -> AABB:
	return AABB(Vector3(-20.5,-9.75,-2),Vector3(35.5,15,27))

func weather() -> void:
	var world := WorldEnvironment.new()
	var air := Environment.new()
	air.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var tone := ProceduralSkyMaterial.new()
	tone.sky_top_color = Color(.42,.52,.63)
	tone.sky_horizon_color = Color(.75,.77,.76)
	tone.ground_horizon_color = Color(.6,.62,.6)
	tone.ground_bottom_color = Color(.3,.32,.32)
	sky.sky_material = tone
	air.sky = sky
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(.62,.68,.76)
	air.ambient_light_energy = .42
	air.tonemap_mode = Environment.TONE_MAPPER_AGX
	air.ssao_enabled = true
	air.fog_enabled = true
	air.fog_density = .006
	air.fog_light_color = Color(.62,.66,.68)
	world.environment = air
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52,-38,0)
	sun.light_color = Color(1.,.94,.84)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.
	add_child(sun)

func make_grit() -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = .06
	noise.fractal_octaves = 5
	var picture := Image.create(256,256,true,Image.FORMAT_RGB8)
	for y in range(256):
		for x in range(256):
			# 네 귀를 섞어 이어 붙은 자리가 보이지 않게 한다.
			var u := x/256.
			var v := y/256.
			var a := lerpf(noise.get_noise_2d(x,y),noise.get_noise_2d(x-256,y),u)
			var b := lerpf(noise.get_noise_2d(x,y-256),noise.get_noise_2d(x-256,y-256),u)
			var shade := .93+lerpf(a,b,v)*.36
			picture.set_pixel(x,y,Color(shade,shade,shade))
	picture.generate_mipmaps()
	return ImageTexture.create_from_image(picture)

func paint(kind: String) -> StandardMaterial3D:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = PAINT[kind]
	skin.albedo_texture = grit
	skin.uv1_triplanar = true
	skin.uv1_world_triplanar = true
	skin.uv1_scale = Vector3.ONE*.8
	skin.roughness = .35 if kind=="moss" else .9
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	return skin

func tool(kind: String) -> SurfaceTool:
	if not tools.has(kind):
		var made := SurfaceTool.new()
		made.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[kind] = made
	return tools[kind]

func quad(kind: String,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	var made := tool(kind)
	var facing := (c-a).cross(b-a).normalized()
	for p in [a,b,c,a,c,d]:
		made.set_normal(facing)
		made.add_vertex(p)

func box(kind: String,low: Vector3,high: Vector3) -> void:
	var p := func(x: int,y: int,z: int) -> Vector3:
		return Vector3(high.x if x else low.x,high.y if y else low.y,high.z if z else low.z)
	quad(kind,p.call(0,1,0),p.call(1,1,0),p.call(1,1,1),p.call(0,1,1))
	quad(kind,p.call(0,0,1),p.call(1,0,1),p.call(1,0,0),p.call(0,0,0))
	quad(kind,p.call(0,1,1),p.call(1,1,1),p.call(1,0,1),p.call(0,0,1))
	quad(kind,p.call(1,1,0),p.call(0,1,0),p.call(0,0,0),p.call(1,0,0))
	quad(kind,p.call(1,1,1),p.call(1,1,0),p.call(1,0,0),p.call(1,0,1))
	quad(kind,p.call(0,1,0),p.call(0,1,1),p.call(0,0,1),p.call(0,0,0))

func pour(kind: String) -> void:
	var made: SurfaceTool = tools[kind]
	var solid := StaticBody3D.new()
	solid.name = "Solid_"+kind
	solid.set_meta("surface",kind)
	solid.add_to_group("yard_solid")
	var shown := MeshInstance3D.new()
	shown.mesh = made.commit()
	shown.material_override = paint(kind)
	solid.add_child(shown)
	var hull := ConcavePolygonShape3D.new()
	hull.backface_collision = true
	hull.set_faces(shown.mesh.get_faces())
	var holder := CollisionShape3D.new()
	holder.shape = hull
	solid.add_child(holder)
	add_child(solid)

func water(low: Vector3,high: Vector3) -> void:
	var pool := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(high.x-low.x,high.z-low.z)
	pool.mesh = sheet
	pool.position = Vector3((low.x+high.x)*.5,high.y,(low.z+high.z)*.5)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(.09,.14,.13,.82)
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.roughness = .06
	skin.metallic_specular = .7
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	pool.material_override = skin
	pool.set_meta("pool",AABB(low,high-low))
	pool.add_to_group("body_water")
	add_child(pool)

func glow(at: Vector3,reach: float,power: float,tint := Color(.75,.85,.95)) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.omni_range = reach
	lamp.light_energy = power
	lamp.light_color = tint
	lamp.shadow_enabled = false
	add_child(lamp)

# 서쪽이 높고 돌계단 여덟 단을 내려와 배수로가 있는 동쪽 끝으로 간다.
func upper_lane() -> void:
	box("concrete",Vector3(-19.6,.4,-1.9),Vector3(-10,1.28,1.3))
	for i in range(8):
		var top := 1.28-(i+1)*.16
		box("stone",Vector3(-10+i*.32,top-.5,-1.3),Vector3(-10+(i+1)*.32,top,1.3))
	box("concrete",Vector3(-7.44,-.5,-1.3),Vector3(4.4,0,1.3))
	box("stone",Vector3(-17,-.5,-1.9),Vector3(-7.5,3.6,-1.3))
	box("stone",Vector3(-7.5,-.5,-1.9),Vector3(9.4,2.6,-1.3))
	box("concrete",Vector3(-17,1.2,1.3),Vector3(-15.,2.1,1.5))
	box("concrete",Vector3(-13.2,.4,1.3),Vector3(-9.8,2.1,1.5))
	box("concrete",Vector3(-9.8,-.6,1.3),Vector3(-7.4,1.5,1.5))
	box("concrete",Vector3(-7.4,-.6,1.3),Vector3(-5.6,.8,1.5))
	box("plaster",Vector3(-2.4,-6.2,1.3),Vector3(4.4,3.4,1.9))
	box("stone",Vector3(-19.6,.9,-1.9),Vector3(-17,3.6,-.9))
	box("stone",Vector3(-19.6,.9,.9),Vector3(-17,3.6,1.5))
	box("stone",Vector3(-20.,.4,-1.9),Vector3(-18.6,3.6,1.9))
	# 뛰다가 디디고 넘는 턱과 넘어갈 담
	box("stone",Vector3(-1.2,0,-1.3),Vector3(-.85,.34,.1))
	box("wood",Vector3(1.9,0,.25),Vector3(2.9,.95,1.3))

# 이끼 낀 물받이가 좁은 배수로로 모이고, 배수로는 두 번 굽으며 지하 물탱크로 떨어진다.
func drain_run() -> void:
	quad("moss",Vector3(4.4,0,-1.3),Vector3(7.,-1.05,-.27),Vector3(7.,-1.05,.27),Vector3(4.4,0,1.3))
	quad("moss",Vector3(4.4,3.4,-1.3),Vector3(7.,3.4,-.27),Vector3(7.,-1.05,-.27),Vector3(4.4,0,-1.3))
	quad("moss",Vector3(7.,3.4,.27),Vector3(4.4,3.4,1.3),Vector3(4.4,0,1.3),Vector3(7.,-1.05,.27))
	var knots := PackedVector3Array([Vector3(4.6,0.1,0),Vector3(7,-1.05,0),Vector3(9.2,-2.,.5),Vector3(10.6,-2.75,2.3),
			Vector3(10.6,-3.7,4.7),Vector3(9.4,-4.75,7.),Vector3(8.7,-5.85,9.2),Vector3(8.9,-6.9,11.3),Vector3(9.,-7.65,13.),Vector3(9.,-8.3,14.6)])
	for i in range(1,knots.size()-2):
		for k in range(10):
			drain.append(knots[i].cubic_interpolate(knots[i+1],knots[i-1],knots[i+2],k/10.))
	drain.append(knots[-2])
	seams()
	var before := PackedVector3Array()
	for i in range(drain.size()):
		var ahead := drain[mini(i+1,drain.size()-1)]-drain[maxi(i-1,0)]
		var side := Vector3(-ahead.z,0,ahead.x).normalized()
		var row := PackedVector3Array()
		for q: Vector2 in [Vector2(-1,1),Vector2(-1,.16),Vector2(-.62,0),Vector2(.62,0),Vector2(1,.16),Vector2(1,1)]:
			row.append(drain[i]+side*q.x*DRAIN_HALF+Vector3.UP*(q.y if q.y<1. else 3.2))
		if not before.is_empty():
			for k in range(5):
				quad("moss" if k in [1,2,3] else "concrete",before[k],row[k],row[k+1],before[k+1])
			# 뚜껑은 벽 사이에 끼운다. 뚜껑 위로 올라서도 벽이 막아 바깥으로 나가지 못한다.
			if covered(i):
				var drop := Vector3.UP*(3.2-.66)
				quad("concrete",before[0]-drop,before[5]-drop,row[5]-drop,row[0]-drop)
		before = row
	box("concrete",Vector3(8.4,-7.,12.7),Vector3(9.6,-3.4,13.))
	glow(Vector3(9.6,-3.2,5.6),3.,.5)

# 실제 측구처럼 60cm 토막을 이은 자리. 미끄러지는 빠르기를 눈으로 느끼게 한다.
func seams() -> void:
	var dark := SurfaceTool.new()
	dark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gone := 0.
	for i in range(1,drain.size()-1):
		gone += drain[i].distance_to(drain[i-1])
		if gone<.6:
			continue
		gone = 0.
		var ahead := (drain[i+1]-drain[i-1]).normalized()
		var side := Vector3(-ahead.z,0,ahead.x).normalized()
		var ring := [Vector2(-.99,1.88),Vector2(-.99,.165),Vector2(-.615,.006),Vector2(.615,.006),Vector2(.99,.165),Vector2(.99,1.88)]
		for k in range(5):
			var a: Vector3 = drain[i]+side*ring[k].x*DRAIN_HALF+Vector3.UP*ring[k].y
			var b: Vector3 = drain[i]+side*ring[k+1].x*DRAIN_HALF+Vector3.UP*ring[k+1].y
			for p: Vector3 in [a,b,b+ahead*.022,a,b+ahead*.022,a+ahead*.022]:
				dark.add_vertex(p)
	var shown := MeshInstance3D.new()
	shown.mesh = dark.commit()
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color(.07,.075,.06)
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	shown.material_override = ink
	add_child(shown)

func covered(i: int) -> bool:
	return (i>14 and i<27) or i>41

# 천장이 낮은 물탱크. 빛은 위 격자 구멍 하나로만 들어온다.
func tank() -> void:
	var a := Vector3(4,FLOOR_Y,13)
	var b := Vector3(14,-6.5,24)
	quad("moss",Vector3(a.x,a.y,a.z),Vector3(b.x,a.y,a.z),Vector3(b.x,a.y,b.z),Vector3(a.x,a.y,b.z))
	quad("concrete",Vector3(b.x,a.y,a.z),Vector3(b.x,b.y,a.z),Vector3(b.x,b.y,b.z),Vector3(b.x,a.y,b.z))
	quad("concrete",Vector3(a.x,a.y,b.z),Vector3(a.x,b.y,b.z),Vector3(b.x,b.y,b.z),Vector3(b.x,a.y,b.z))
	# 북벽은 배수로 입, 서벽은 낮은 구멍만 비운다.
	box("concrete",Vector3(4,a.y,12.7),Vector3(9.-DRAIN_HALF,b.y,13))
	box("concrete",Vector3(9.+DRAIN_HALF,a.y,12.7),Vector3(14,b.y,13))
	box("concrete",Vector3(9.-DRAIN_HALF,a.y,12.7),Vector3(9.+DRAIN_HALF,-7.66,13))
	box("concrete",Vector3(9.-DRAIN_HALF,-7.,12.7),Vector3(9.+DRAIN_HALF,b.y,13))
	box("concrete",Vector3(3.7,a.y,13),Vector3(4,b.y,17.65))
	box("concrete",Vector3(3.7,a.y,18.35),Vector3(4,b.y,24))
	box("concrete",Vector3(3.7,a.y,17.65),Vector3(4,-8.7,18.35))
	box("concrete",Vector3(3.7,-8.,17.65),Vector3(4,b.y,18.35))
	# 천장 구멍
	box("concrete",Vector3(4,b.y,13),Vector3(8,b.y+.5,24))
	box("concrete",Vector3(9.4,b.y,13),Vector3(14,b.y+.5,24))
	box("concrete",Vector3(8,b.y,13),Vector3(9.4,b.y+.5,19.3))
	box("concrete",Vector3(8,b.y,20.7),Vector3(9.4,b.y+.5,24))
	for i in range(8):
		box("metal",Vector3(8.06+i*.18,b.y+.42,19.3),Vector3(8.1+i*.18,b.y+.47,20.7))
	for x in [6.6,11.4]:
		for z in [16.2,20.8]:
			box("concrete",Vector3(x-.25,a.y,z-.25),Vector3(x+.25,b.y,z+.25))
	# 물 위로 나온 턱. 구멍 앞에서 올라선다.
	box("concrete",Vector3(4,a.y,17.),Vector3(5.1,-8.7,19.))
	water(Vector3(4,FLOOR_Y,13),Vector3(14,WATER_Y,24))
	var shaft := SpotLight3D.new()
	shaft.position = Vector3(8.7,-4.6,20.)
	shaft.rotation_degrees = Vector3(-84,20,0)
	shaft.spot_range = 8.
	shaft.spot_angle = 26.
	shaft.light_energy = 9.
	shaft.light_color = Color(.86,.93,1.)
	add_child(shaft)
	glow(Vector3(8.7,-7.6,19.5),9.,.75)

# 엎드려야 지나는 네모 관 → 작은 방 → 몸을 돌려야 지나는 틈 → 사다리.
func crawl() -> void:
	var y := -8.7
	box("concrete",Vector3(-2,y-.3,17.65),Vector3(3.7,y,18.35))
	box("concrete",Vector3(-2,y+.7,17.65),Vector3(3.7,y+1.,18.35))
	box("concrete",Vector3(-2,y,17.4),Vector3(3.7,y+.7,17.65))
	box("concrete",Vector3(-2,y,18.35),Vector3(3.7,y+.7,18.6))
	# 작은 방
	box("dirt",Vector3(-5.2,y-.3,16.),Vector3(-2,y,20.))
	box("concrete",Vector3(-5.2,y+2.4,15.8),Vector3(-1.8,y+2.7,20.2))
	box("stone",Vector3(-5.5,y,15.8),Vector3(-5.2,y+2.4,20.2))
	box("stone",Vector3(-5.2,y,20.),Vector3(-1.8,y+2.4,20.3))
	box("stone",Vector3(-2,y,15.8),Vector3(-1.75,y+2.4,17.65))
	box("stone",Vector3(-2,y,18.35),Vector3(-1.75,y+2.4,20.2))
	box("stone",Vector3(-2,y+.7,17.65),Vector3(-1.75,y+2.4,18.35))
	# 틈: 너비 40cm
	box("dirt",Vector3(-3.9,y-.3,14.2),Vector3(-3.1,y,16.))
	box("stone",Vector3(-5.2,y,14.2),Vector3(-3.7,y+2.4,16.))
	box("stone",Vector3(-3.3,y,14.2),Vector3(-1.75,y+2.4,16.))
	box("stone",Vector3(-3.9,y+2.2,14.2),Vector3(-3.1,y+2.5,16.))
	# 사다리 칸
	box("concrete",Vector3(-4.6,y-.3,12.),Vector3(-2.4,y,14.2))
	box("stone",Vector3(-4.8,y,11.8),Vector3(-4.6,-6.3,14.3))
	box("stone",Vector3(-2.4,y,11.8),Vector3(-2.2,-6.3,14.3))
	box("stone",Vector3(-4.8,y,11.6),Vector3(-2.2,-6.3,11.9))
	box("stone",Vector3(-4.8,y+2.2,14.2),Vector3(-2.2,-6.3,14.5))
	add_child(HareBodyHold.ladder(Vector3(-3.5,y,11.98),Vector3.BACK,2.7,Vector3(-3.5,LOW_Y,11.45)))
	glow(Vector3(-3.5,-6.6,13.),4.5,.9)
	glow(Vector3(-3.6,-7.,18.),4.,.32,Color(1.,.8,.55))

# 아랫골목. 바닥에는 사다리 구멍과 지하 격자가 뚫려 있다.
func lower_lane() -> void:
	var y := LOW_Y
	var hole := Rect2(-3.95,11.9,.9,.95)
	box("concrete",Vector3(-15,y-.3,9.5),Vector3(hole.position.x,y,14.5))
	box("concrete",Vector3(hole.end.x,y-.3,9.5),Vector3(8.,y,14.5))
	box("concrete",Vector3(hole.position.x,y-.3,9.5),Vector3(hole.end.x,y,hole.position.y))
	box("concrete",Vector3(hole.position.x,y-.3,hole.end.y),Vector3(hole.end.x,y,14.5))
	box("plaster",Vector3(-15,y-.3,14.5),Vector3(8,y+3.4,15.))
	box("plaster",Vector3(-2.4,y,9.),Vector3(8,y+3.4,9.5))
	box("stone",Vector3(8,y-.3,9.),Vector3(8.4,y+3.4,15.))
	box("stone",Vector3(-10.9,y-.3,9.),Vector3(-6.,y+2.2,9.5))

# 뿌리와 흙이 섞인 비탈. 낙엽이 덮인 가운데는 발이 밀린다.
func leaf_slope() -> void:
	var wave := FastNoiseLite.new()
	wave.seed = 21
	wave.frequency = .22
	var height := func(x: float,z: float) -> float:
		var t := clampf((z-1.3)/8.2,0.,1.)
		var fall := lerpf(0.,LOW_Y,smoothstep(0.,1.,t)*.55+t*.45)
		var ease := sin(t*PI)
		return fall+wave.get_noise_2d(x*2.,z*2.)*.34*ease+absf(x+4.)*.22*ease+.015
	var step := .4
	for i in range(8):
		for k in range(21):
			var x := -5.6+i*step
			var z := 1.3+k*8.2/21.
			var n := z+8.2/21.
			var kind := "leaves" if i>1 and i<6 else "dirt"
			quad(kind,Vector3(x,height.call(x,z),z),Vector3(x+step,height.call(x+step,z),z),
					Vector3(x+step,height.call(x+step,n),n),Vector3(x,height.call(x,n),n))
	box("stone",Vector3(-6.,LOW_Y,1.3),Vector3(-5.6,.8,9.5))
	box("stone",Vector3(-2.4,LOW_Y-.3,1.9),Vector3(-2.,1.4,9.))
	for i in range(3):
		var trunk := Vector3(-5.2+i*1.25,0,3.3+i*1.9)
		trunk.y = height.call(trunk.x,trunk.z)-.3
		box("wood",trunk-Vector3(.14,0,.14),trunk+Vector3(.14,3.2,.14))

	box("dirt",Vector3(-20.,-1.,1.3),Vector3(-15.4,.6,9.))
	box("stone",Vector3(-20.2,-1.,1.3),Vector3(-20.,3.4,9.2))
	box("stone",Vector3(-20.,-1.,9.),Vector3(-15.,3.4,9.2))
	# 난간을 넘으면 내려서는 아랫집 지붕
	box("concrete",Vector3(-10.9,LOW_Y-.3,1.5),Vector3(-6.,-.9,9.))

# 밧줄이 걸린 바위벽과 위 골목으로 돌아가는 돌계단.
func west_climb() -> void:
	box("stone",Vector3(-15.4,LOW_Y-.3,9.),Vector3(-15.,LOW_Y+6.,15.))
	box("stone",Vector3(-15.,LOW_Y-.3,6.4),Vector3(-10.9,-2.4,9.5))
	box("stone",Vector3(-11.2,-2.4,2.),Vector3(-10.9,.4,9.5))
	box("stone",Vector3(-15.4,-2.4,1.5),Vector3(-15.,2.6,9.))
	# 스물세 단 가운데 열여섯 단은 돌, 나머지는 위 골목 난간 틈으로 이어진다.
	var rise := 3.68/23.
	for i in range(23):
		var top := -2.4+(i+1)*rise
		var z := 7.4-i*.27
		box("stone",Vector3(-15.,top-.8,z-.27),Vector3(-13.2,top,z))
	box("stone",Vector3(-13.2,-3.,1.5),Vector3(-12.9,1.7,7.4))
	var over := Vector3(-12.,-2.4,8.95)
	add_child(HareBodyHold.line(Vector3(-12.,-.55,9.78),Vector3.BACK,5.2,over))
	box("stone",Vector3(-12.9,-2.7,6.2),Vector3(-10.9,.4,6.4))
	# 벽에서 벽으로 건너지른 통나무
	box("wood",Vector3(-15.1,-.55,9.7),Vector3(-10.9,-.4,9.86))
	box("stone",Vector3(-11.2,-2.4,9.5),Vector3(-10.9,-.2,9.9))

func loose(size: Vector3,at: Vector3,weight: float,kind: String) -> void:
	var thing := RigidBody3D.new()
	thing.mass = weight
	thing.position = at
	thing.set_meta("surface",kind)
	var shape := BoxShape3D.new()
	shape.size = size
	var holder := CollisionShape3D.new()
	holder.shape = shape
	thing.add_child(holder)
	var shown := MeshInstance3D.new()
	var block := BoxMesh.new()
	block.size = size
	shown.mesh = block
	shown.material_override = paint(kind)
	thing.add_child(shown)
	add_child(thing)

# 발에 채고 물에 뜨지 않는 작은 물건들
func loose_things() -> void:
	loose(Vector3(.28,.3,.28),Vector3(-5.2,.2,-.7),1.2,"metal")
	loose(Vector3(.4,.28,.3),Vector3(-6.2,.2,.8),2.5,"wood")
	loose(Vector3(.4,.28,.3),Vector3(-6.15,.5,.78),2.5,"wood")
	loose(Vector3(.9,.04,.16),Vector3(-4.2,-8.6,19.),1.5,"wood")
	loose(Vector3(.26,.3,.26),Vector3(-8.,-5.8,11.),1.2,"metal")
