class_name Figure10
extends Node3D
## 사람 자리표시(시오리·소마·다카노): 기본 도형 몸 + 걸음 흔들기(언리얼 AsaFigure 이식). 원점 = 발.
## 몸 기준 좌표는 언리얼 cm 그대로(U.part). VRM 몸은 자식 Skin10 이 입힘(에셋 없으면 도형 그대로).

var id := ""
var body: Node3D
var leg_l: Node3D
var leg_r: Node3D
var arm_l: Node3D
var arm_r: Node3D
var head: MeshInstance3D
var chest_cam: MeshInstance3D
var umbrella_root: Node3D
var acting: Acting10
var phase := 0.0
var scl := 1.0
var cur_speed := 0.0       # m/s
var umbrella := false


func build(fid: String, d: Dictionary) -> void:
	id = fid
	name = "Fig_" + fid
	add_to_group("figures")
	add_to_group(fid)
	var h := U.num(d, "h", 160)
	scl = h / 158.0
	var skirt := U.col3(d, "skirt", Color(0.15, 0.15, 0.3))
	var top := U.col3(d, "top", Color(0.9, 0.9, 0.9))
	var vest := U.col3(d, "vest", Color(0.12, 0.14, 0.26))
	var hair := U.col3(d, "hair", Color(0.06, 0.05, 0.05))
	var skin := Color(0.78, 0.6, 0.5)
	body = Node3D.new(); body.name = "Body"; add_child(body)
	var S := scl
	var leg := func(y: float) -> Node3D:
		var pv := U.pivot(body, Vector3(0, y, 74) * S)
		U.part(pv, "Cylinder", Vector3(0, 0, -34) * S, Vector3(11, 11, 68) * S, skin)
		U.part(pv, "Cylinder", Vector3(0, 0, -60) * S, Vector3(11.5, 11.5, 20) * S, Color(0.9, 0.9, 0.9))
		U.part(pv, "Cube", Vector3(3, 0, -71) * S, Vector3(20, 10, 6) * S, Color(0.12, 0.1, 0.1))
		return pv
	leg_l = leg.call(-7.0); leg_r = leg.call(7.0)
	U.part(body, "Cone", Vector3(0, 0, 80) * S, Vector3(44, 40, 34) * S, skirt)
	U.part(body, "Cylinder", Vector3(0, 0, 112) * S, Vector3(30, 22, 40) * S, top)
	U.part(body, "Cylinder", Vector3(0, 0, 108) * S, Vector3(31, 23, 26) * S, vest)
	U.part(body, "Cylinder", Vector3(0, 0, 134) * S, Vector3(9, 9, 10) * S, skin)
	var arm := func(y: float) -> Node3D:
		var pv := U.pivot(body, Vector3(0, y, 130) * S)
		U.part(pv, "Cylinder", Vector3(0, 0, -10) * S, Vector3(9.5, 9.5, 20) * S, top)
		U.part(pv, "Cylinder", Vector3(0, 0, -34) * S, Vector3(7.5, 7.5, 30) * S, skin)
		return pv
	arm_l = arm.call(-19.0); arm_r = arm.call(19.0)
	head = U.part(body, "Sphere", Vector3(0, 0, 148) * S, Vector3(21, 19, 23) * S, skin)
	U.part(body, "Sphere", Vector3(-2.5, 0, 151) * S, Vector3(22.5, 21, 22) * S, hair)
	if fid == "shiori": U.part(body, "Sphere", Vector3(-12, 0, 139) * S, Vector3(8, 8, 14) * S, hair)
	chest_cam = U.part(body, "Cube", Vector3(13, 6, 112) * S, Vector3(5, 11, 7) * S, Color(0.05, 0.05, 0.05))
	umbrella_root = U.pivot(body, Vector3(4, 6, 0) * S)
	umbrella_root.name = "Umbrella"                                     # Skin10 이 이 밑은 안 숨김
	U.part(umbrella_root, "Cone", Vector3(0, 0, 196) * S, Vector3(108, 108, 26) * S, Color(0.78, 0.84, 0.88, 0.55))
	U.part(umbrella_root, "Cylinder", Vector3(0, 0, 150) * S, Vector3(2, 2, 92) * S, Color(0.2, 0.2, 0.2))
	set_umbrella(false)
	acting = Acting10.new()
	acting.name = "Acting"
	add_child(acting)
	var sk := Skin10.new()                                             # res://modules/story/chars/<id>/<id>.vrm 있으면 진짜 몸
	sk.name = "Skin"
	add_child(sk)


func set_umbrella(b: bool) -> void:
	umbrella = b
	umbrella_root.visible = b


func place_at(feet: Vector3, speed: float, dt: float) -> void:
	global_position = feet
	cur_speed = U.interp(cur_speed, speed, dt, 8.0)


func face_dir(d: Vector3, dt: float, rate := 6.0) -> void:
	if Vector2(d.x, d.z).length() < 0.01: return
	rotation.y = U.interp_angle(rotation.y, U.yaw_of(d), dt, rate)


func face_to(p: Vector3, dt: float, rate := 5.0) -> void:
	face_dir(p - global_position, dt, rate)


func _process(dt: float) -> void:
	# 걸음: 속도에 맞춰 다리·팔 흔들고 몸을 살짝 위아래로. 서 있으면 숨쉬기만.
	var walk := clampf(cur_speed / 1.5, 0.0, 2.2)
	phase += dt * (2.2 + 3.2 * minf(walk, 1.6)) * (1.0 if walk > 0.05 else 0.25)
	var sw := sin(phase) * 28.0 * minf(walk, 1.3)
	U.set_rot(leg_l, sw, 0, 0)
	U.set_rot(leg_r, -sw, 0, 0)
	U.set_rot(arm_l, -sw * (0.2 if umbrella else 0.8), 0, 4)
	if umbrella: U.set_rot(arm_r, 55, 0, -8)
	else: U.set_rot(arm_r, sw * 0.8, 0, -4)
	var bz := absf(sin(phase)) * 2.5 * scl if walk > 0.05 else sin(phase) * 0.6
	body.position = U.b(0, 0, bz)
	body.rotation = Vector3(-deg_to_rad(4.0 * minf(walk, 1.5)), 0, 0)   # 걸을 때 살짝 앞으로(+ = 숙임 → x 음수)
