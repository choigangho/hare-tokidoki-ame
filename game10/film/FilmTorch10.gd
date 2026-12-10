class_name FilmTorch10
extends Node3D
## 단편 영화 손전등: 도형 몸 + 스포트라이트(가운데 밝고 가장자리 고리 진 빛 무늬). -Z 가 빛 방향.
## 블렌더 모델(assets/props_v10/SM_Flashlight.glb, 노드 Lens)이 있으면 그걸 씀.
## shake(0~1) = 손 떨림, flicker(초) = 접촉 불량 깜빡임, set_on(켜기).

const GLB := "res://assets/props_v10/SM_Flashlight.glb"

var spot: SpotLight3D
var fill: OmniLight3D
var lens_mat: StandardMaterial3D
var body: Node3D
var on := false
var energy := 7.0
var shake := 0.0           # 0 고요 … 1 크게 떨림
var flick_left := 0.0      # 남은 깜빡임 초
var dead_left := 0.0       # 남은 꺼짐 초(사라지는 순간)
var _t := 0.0
var _noise := FastNoiseLite.new()
var _lvl := 1.0
var aim = null             # Vector3(전역) 이면 매 프레임 그쪽을 봄(손에 들었을 때 = 시선 끝)
var base_rot := Vector3.ZERO


func _ready() -> void:
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 1.0
	_noise.seed = 7
	body = Node3D.new()
	add_child(body)
	var lens_at := Vector3(0, 0, -0.105)
	if ResourceLoader.exists(GLB):
		var m := (load(GLB) as PackedScene).instantiate() as Node3D
		body.add_child(m)
		var ln := m.find_child("Lens", true, false) as Node3D
		if ln: lens_at = body.to_local(ln.global_position) if ln.is_inside_tree() else ln.position
	else:
		_part("Cylinder", Vector3(0, 0, 0.01), Vector3(0.032, 0.17, 0.032), Color(0.16, 0.17, 0.18), 0.35, 0.55)
		_part("Cylinder", Vector3(0, 0, -0.085), Vector3(0.046, 0.045, 0.046), Color(0.2, 0.21, 0.22), 0.3, 0.6)
		_part("Cube", Vector3(0, 0.018, 0.0), Vector3(0.012, 0.006, 0.02), Color(0.05, 0.05, 0.05), 0.8, 0.0)
		var lens := _part("Cylinder", Vector3(0, 0, -0.108), Vector3(0.04, 0.003, 0.04), Color(1, 0.95, 0.82), 0.1, 0.0)
		lens_mat = lens.material_override as StandardMaterial3D
		lens_mat.emission_enabled = true
		lens_mat.emission = Color(1.0, 0.9, 0.7)
	spot = SpotLight3D.new()
	spot.position = lens_at + Vector3(0, 0, -0.01)
	spot.light_color = Color(1.0, 0.9, 0.74)     # 낡은 백열 전구 쪽
	spot.spot_range = 18.0
	spot.spot_angle = 26.0
	spot.spot_angle_attenuation = 0.6
	spot.spot_attenuation = 1.2
	spot.shadow_enabled = true
	spot.shadow_bias = 0.03
	spot.light_projector = _cookie()
	spot.light_specular = 0.35
	add_child(spot)
	fill = OmniLight3D.new()                      # 렌즈 앞 아주 약한 번짐(손·소매가 새까맣지 않게)
	fill.position = lens_at + Vector3(0, 0, -0.25)
	fill.light_color = spot.light_color
	fill.omni_range = 1.6
	fill.light_energy = 0.0
	fill.shadow_enabled = false
	add_child(fill)
	set_on(false)


func _part(kind: String, at: Vector3, sz: Vector3, c: Color, rough: float, metal: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if kind == "Cylinder":
		var cm := CylinderMesh.new()
		cm.top_radius = sz.x * 0.5; cm.bottom_radius = sz.z * 0.5; cm.height = sz.y
		cm.radial_segments = 20
		mi.mesh = cm
		mi.rotation_degrees.x = 90.0
	else:
		var bm := BoxMesh.new(); bm.size = sz
		mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = c; m.roughness = rough; m.metallic = metal
	mi.material_override = m
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	return mi


## 손전등 빛 무늬: 가운데 밝은 점 + 바깥 고리 + 흐린 번짐(반사경 자국)
func _cookie() -> Texture2D:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_L8)
	for y in n:
		for x in n:
			var r := Vector2(x - n * 0.5 + 0.5, y - n * 0.5 + 0.5).length() / (n * 0.5)
			var v := 0.0
			if r < 1.0:
				v = 0.22 * (1.0 - r)                                    # 번짐
				v += 0.78 * exp(-pow(r / 0.42, 2.0))                    # 가운데
				v += 0.35 * exp(-pow((r - 0.55) / 0.05, 2.0))           # 반사경 고리
				v -= 0.12 * exp(-pow((r - 0.2) / 0.04, 2.0))            # 필라멘트 그림자 고리
				v *= 1.0 - smoothstep(0.85, 1.0, r)
			img.set_pixel(x, y, Color(v, v, v))
	return ImageTexture.create_from_image(img)


func set_on(b: bool) -> void:
	on = b


func flicker(sec: float) -> void:
	flick_left = maxf(flick_left, sec)


func cut(sec: float) -> void:
	dead_left = sec


func _process(dt: float) -> void:
	_t += dt
	# 떨림: 느린 흔들림 + 빠른 잔떨림(세기의 제곱으로 빨라짐)
	var s := shake
	var slow := 1.2 * s
	var fast := 2.2 * s * s
	var rx := _noise.get_noise_2d(_t * (1.3 + 5.0 * s), 0.0) * slow + _noise.get_noise_2d(_t * 23.0, 50.0) * fast
	var ry := _noise.get_noise_2d(_t * (1.1 + 5.0 * s), 100.0) * slow + _noise.get_noise_2d(_t * 27.0, 150.0) * fast
	var rz := _noise.get_noise_2d(_t * 2.0, 200.0) * 1.5 * s
	if aim is Vector3 and is_inside_tree() and global_position.distance_to(aim) > 0.1:
		look_at(aim, Vector3.UP)
	else:
		rotation = base_rot
	rotate_object_local(Vector3.RIGHT, deg_to_rad(rx))
	rotate_object_local(Vector3.UP, deg_to_rad(ry))
	rotate_object_local(Vector3.FORWARD, deg_to_rad(rz))
	# 밝기: 켜짐·깜빡임·꺼짐
	var lvl := 1.0 if on else 0.0
	if on and flick_left > 0.0:
		flick_left -= dt
		var k := _noise.get_noise_2d(_t * 31.0, 300.0)
		if k > 0.1: lvl = 0.0
		elif k > -0.15: lvl = 0.35
	if dead_left > 0.0:
		dead_left -= dt
		lvl = 0.0
	_lvl = lvl
	spot.light_energy = energy * lvl
	spot.visible = lvl > 0.0
	fill.light_energy = 0.25 * lvl
	if lens_mat:
		lens_mat.emission_energy_multiplier = 3.0 * lvl
		lens_mat.albedo_color = Color(1, 0.95, 0.82) if lvl > 0.0 else Color(0.35, 0.33, 0.3)


func is_lit() -> bool:
	return _lvl > 0.0
