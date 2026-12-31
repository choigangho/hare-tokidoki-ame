extends RefCounted
# 동상 뒤 철길을 지나가는 두 칸짜리 은색 전철. 모형과 움직임은 본편의 것(world/buildings/Local.gd)이고 겉만 도트로 입힌다.
# 부르는 법: town.village.train.call_at(시각) — 거리의 시계(town.clock)가 그 시각일 때 전철 머리가 동상 뒤(x -37)를 지난다.
#           call_at(시각, 빠르기) 로 빠르기(m/초)도 정한다. hush() 는 부르지 않은 것으로 되돌린다.
# 부르지 않으면 놀 때는 108초마다 한 번 스스로 지나가고, 찍을 때(--reel, --shots, --film)는 오지 않는다. 명령으로는 --train=시각.
const Car := preload("res://world/buildings/Local.gd")
const SPEED := 11.5
const PERIOD := 108.
const STATUE := -37.
const LIT := {"lining":1.25,"cloth":.9,"floor":.7,"strap":.9,"grip":1.,"poster_a":1.2,"poster_b":1.2,"cover":.9,"console":.2,"arm":.7,"plate":.5,"light":2.2,"white":3.,"warm":3.,"tail":2.4,"digits":1.8,"amber":1.6,"sign_front":1.3,"sign_dest":1.3,"sign_side":1.2,"red":.3}
var town: Control
var line := Curve3D.new()
var cars: Array = []
var lamps: Array = []
var root: Node3D
var middle := 0.
var when := INF
var pace := SPEED
var alone := false
var coats := {}

func build(town_in: Control,track: Array) -> void:
	town = town_in
	# 본편 선로(w741234082)를 도트 거리의 자리로 옮긴 점. 도트 철길이 있는 데는 그 레일 위로 간다
	var far: Array = JSON.parse_string(FileAccess.get_file_as_string("res://pixel/train_line.json"))
	var west: Vector3 = track[0]
	var east: Vector3 = track[-1]
	var gap := func(at: Vector3) -> Vector3:      # 끝에서 본편 선로와 어긋난 만큼
		var best: Vector3 = Vector3.INF
		for k: Array in far:
			var o := Vector3(k[0],k[1],k[2])
			if best==Vector3.INF or absf(o.x-at.x)<absf(best.x-at.x): best = o
		return at-Vector3(at.x,best.y,best.z)
	var dw: Vector3 = gap.call(west)
	var de: Vector3 = gap.call(east)
	for k: Array in far:
		var o := Vector3(k[0],k[1],k[2])
		if o.x<west.x-2.: line.add_point(o+dw*maxf(0.,1.-(west.x-o.x)/60.))
	for o: Vector3 in track: line.add_point(o)
	for k: Array in far:
		var o := Vector3(k[0],k[1],k[2])
		if o.x>east.x+2.: line.add_point(o+de*maxf(0.,1.-(o.x-east.x)/60.))
	line.bake_interval = .25
	middle = 0.
	for i in int(line.get_baked_length()):
		if line.sample_baked(i).x<=STATUE: middle = i
	root = Node3D.new()
	root.name = "train"
	town.street.add_child(root)
	for i in 2:
		var car: Node3D = Car.new()
		root.add_child(car)
		car.build(i==0)
		dress(car)
		cars.append(car)
		for x: float in [-6.,0.,6.]:      # 창에서 새어 나와 젖은 길과 풀을 스치는 빛
			var l := OmniLight3D.new()
			l.position = Vector3(x,1.7,2.3)
			l.light_color = Color("ffd49a")
			l.light_energy = 1.5
			l.omni_range = 7.5
			l.omni_attenuation = 1.2
			l.light_volumetric_fog_energy = .6
			l.light_cull_mask = 7
			car.add_child(l)
			lamps.append(l)
	var head := SpotLight3D.new()
	head.position = Vector3(9.9,1.5,0)
	head.rotation = Vector3(-.05,-PI*.5,0)
	head.light_color = Color("fff0d0")
	head.light_energy = 7.
	head.spot_range = 34.
	head.spot_angle = 24.
	head.light_volumetric_fog_energy = 2.5
	head.light_cull_mask = 7
	cars[0].add_child(head)
	root.visible = false
	var args := OS.get_cmdline_user_args()
	alone = not ("--reel" in args or "--shots" in args or "--film" in args)
	for k: String in args:
		if k.begins_with("--train="): call_at(float(k.trim_prefix("--train=")))

func dress(car: Node3D) -> void:
	for node: MeshInstance3D in car.find_children("*","MeshInstance3D",true,false):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.layers = 1<<3      # 제 창에서 나온 빛과 거리의 등은 차 벽에 얼룩을 만들지 않게 받지 않는다
		for i in node.mesh.get_surface_count(): node.set_surface_override_material(i,coat(node.mesh.surface_get_material(i)))

func coat(old: Material) -> Material:
	if old in coats: return coats[old]
	var title := old.resource_name
	if title in ["pane","cab_pane"]:      # 유리는 얇게 비치기만 한다
		var g := StandardMaterial3D.new()
		g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		g.albedo_color = Color(.16,.13,.14,.62) if title=="cab_pane" else Color(.75,.5,.32,.07)
		coats[old] = g
		return g
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/train.gdshader")
	var tint := Color.WHITE
	var skin: Texture2D = null
	if old is ShaderMaterial:
		tint = old.get_shader_parameter("tint")
		skin = old.get_shader_parameter("skin")
	elif old is BaseMaterial3D:
		tint = old.albedo_color
		skin = old.albedo_texture
	mat.set_shader_parameter("tint",tint)
	mat.set_shader_parameter("skinned",skin!=null)
	mat.set_shader_parameter("skin",skin)
	mat.set_shader_parameter("steel",1. if title in ["side_skin","tail_wall"] else 0.)
	mat.set_shader_parameter("glow",LIT.get(title,0.))
	mat.set_shader_parameter("glow_tint",Color("ff3a24") if title=="tail" else Color("ffd9a4") if title not in ["digits","amber"] else Color("ffb04a"))
	coats[old] = mat
	return mat

func call_at(clock: float,pace_in := SPEED) -> void:
	when = clock
	pace = pace_in
	alone = false

func hush() -> void:
	when = INF

# 거리의 시계가 clock 일 때의 자리에 세운다. 시계만 보므로 앞뒤로 건너뛰며 찍어도 같은 그림이 나온다
func run(clock: float) -> void:
	var t := clock-when
	if alone: t = fposmod(clock-40.+PERIOD*.5,PERIOD)-PERIOD*.5
	var at := middle+t*pace if is_finite(t) else -1.
	root.visible = at>Car.LENGTH*2.+4. and at<line.get_baked_length()-14.
	if not root.visible: return
	for i in 2:
		var here := at-9.7-Car.LENGTH*i
		var a := line.sample_baked(here-Car.BOGIE)
		var b := line.sample_baked(here+Car.BOGIE)
		var along := a.direction_to(b)
		var side := along.cross(Vector3.UP).normalized()
		cars[i].transform = Transform3D(Basis(along,side.cross(along),side),(a+b)*.5)
		cars[i].roll(line,here)
