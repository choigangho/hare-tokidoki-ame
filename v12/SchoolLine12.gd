extends "res://Structure12.gd"
## 학교 서쪽 비탈. 차도 안쪽의 기초와 골목 쪽 인입점은 각각 포장과 외벽에 맞춘다.
const POSTS := [
	Vector3(176.69,25.30,-155.80),Vector3(175.50,27.19,-173.55),
	Vector3(174.64,27.60,-190.35),Vector3(179.84,27.47,-204.15),
	Vector3(195.10,27.27,-219.45)]
const HOMES := [
	Vector3(175.01,30.15,-158.31),Vector3(173.85,31.31,-171.84),
	Vector3(173.81,30.39,-191.2),Vector3(178.31,33.78,-204.70),
	Vector3(192.82,32.52,-219.61)]
# 목욕탕에서 아랫마을로 내려가는 도로 남쪽. 삼거리 진입부는 비운다.
const LOWER_POSTS := [
	Vector3(203.51,17.8,-120.67),Vector3(215.79,14.87,-128.27),
	Vector3(225.30,12.68,-128.58),Vector3(233.64,11.36,-125.90)]
const LOWER_HOMES := [
	Vector3(204.33,20.15,-119.36),Vector3(213.2,20.15,-124.94),
	Vector3(225.65,17.80,-125.81),Vector3(231.21,17.80,-123.81)]
const STEEL := "586165"
const CORD := "333539"
const PALE := "c7c5b4"
const YELLOW := "e5ae41"
var rings: Dictionary = {}

func round_part(at: Vector3,radius: float,length: float,tint: String) -> void:
	if not rings.has(tint):
		rings[tint] = []
	rings[tint].append(Transform3D(Basis.from_scale(Vector3(radius,length,radius)),at))

func finish_rounds() -> void:
	for tint: String in rings:
		var pipe := CylinderMesh.new()
		pipe.radial_segments = 14
		pipe.rings = 1
		pipe.height = 1.
		pipe.top_radius = .61 if tint=="99978e" else 1.
		pipe.bottom_radius = 1.
		pipe.material = part_material(tint)
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = pipe
		batch.instance_count = rings[tint].size()
		for i in range(batch.instance_count):
			batch.set_instance_transform(i,rings[tint][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		add_child(node)
	rings.clear()

func cable(a: Vector3,b: Vector3,slack: float,width: float) -> void:
	var last := a
	var steps := maxi(5,ceili(a.distance_to(b)/1.45))
	for i in range(1,steps+1):
		var t := float(i)/steps
		var next := a.lerp(b,t)-Vector3.UP*(4.*slack*t*(1.-t))
		span(last,next,width,width,CORD)
		last = next

func build(posts: Array = POSTS,homes: Array = HOMES) -> void:
	var previous := PackedVector3Array()
	for i in range(posts.size()):
		var foot: Vector3 = posts[i]
		var ahead: Vector3 = posts[mini(i+1,posts.size()-1)]-posts[maxi(0,i-1)]
		ahead.y = 0
		var frame := Basis.looking_at(ahead)
		var across := frame.x
		round_part(foot+Vector3.UP*4.29,.166,9.36,"99978e")
		round_part(foot+Vector3.UP*.035,.215,.22,STEEL)
		round_part(foot+Vector3.UP*.86,.169,1.34,CORD)
		for y: float in [.265,.53,1.38,1.485]:
			round_part(foot+Vector3.UP*y,.171,.066,YELLOW)
		for j in range(8):
			var angle := TAU*j/8.
			var side := Basis(Vector3.UP,angle)
			piece(foot+side*Vector3(0,.939,.17),Vector3(.046,.61,.01),YELLOW,side)
		for y: float in [1.72,2.34,5.49,6.11,7.24,8.31]:
			round_part(foot+Vector3.UP*y,.173-.006*y,.058,STEEL)
		var arm := foot+Vector3.UP*8.35
		piece(arm,Vector3(1.94,.09,.115),STEEL,frame)
		for sign_x: float in [-1,1]:
			span(arm-Vector3.UP*.64,arm+across*.70*sign_x,.045,.045,STEEL)
		var points := PackedVector3Array()
		for x: float in [-.82,.24,.82]:
			var pin := arm+across*x
			round_part(pin+Vector3.UP*.144,.045,.23,STEEL)
			for y: float in [.11,.164,.218]:
				round_part(pin+Vector3.UP*y,.077,.031,PALE)
			points.append(pin+Vector3.UP*.257)
		for y: float in [6.11,5.49]:
			piece(foot+Vector3.UP*y+across*.18,Vector3(.41,.073,.082),STEEL,frame)
			points.append(foot+Vector3.UP*y+across*.354)
		if not previous.is_empty():
			for j in range(points.size()):
				var sag := (.36+.045*j if j<3 else .55+.16*(j-3))
				cable(previous[j],points[j],sag,.021 if j<3 else .037)
		previous = points
		if i%2==0:
			var tank := foot+across*.48+Vector3.UP*7.04
			piece(tank-across*.22-Vector3.UP*.43,Vector3(.89,.08,.41),STEEL,frame)
			round_part(tank,.239,.816,"838b87")
			for y: float in [-.37,.31,.41]:
				round_part(tank+Vector3.UP*y,.26,.047,STEEL)
			cable(tank+Vector3.UP*.42,points[2],.28,.029)
			cable(tank-Vector3.UP*.4,points[3],.24,.031)
		else:
			var lamp := foot+Vector3.UP*4.6
			span(lamp,lamp+across*.81+Vector3.UP*.21,.054,.054,STEEL)
			piece(lamp+across*.87+Vector3.UP*.205,Vector3(.52,.097,.185),STEEL,frame)
			piece(lamp+across*.87+Vector3.UP*.143,Vector3(.44,.053,.147),PALE,frame)
		var hook: Vector3 = homes[i]
		piece(hook,Vector3(.14,.22,.15),STEEL)
		cable(foot+Vector3.UP*5.49-across*.11,hook,.19,.022)
	finish_rounds()
	finish_parts()
