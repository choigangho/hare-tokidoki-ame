class_name FilmSet10
extends Node3D
## 단편 영화 임시 방공호 세트(마을 밑 멀리 따로 지음). 방공호 건물 작업이 멈춘 동안 장면을 끝까지 돌려 보려는 것.
## 철문 안쪽 → 곧은 굴(폭 1.5 m) → 창고(3.4 × 4.2 m, 높이 2.2 m). 선반은 창고 안쪽 벽, 시오리 자리는 선반 등 뒤 구석.
## 자리를 정하면 표식(markers)만 진짜 방공호 것으로 바꾸면 됨. 원점 = 철문 안쪽 바닥 가운데, -Z = 안쪽.

const W_TUN := 1.5
const L_TUN := 6.0
const H := 2.2
const ROOM_W := 3.4
const ROOM_D := 4.2

var markers := {}             # 이름 → Vector3(전역)
var conc: StandardMaterial3D
var conc_floor: StandardMaterial3D


func _ready() -> void:
	conc = _conc_mat(Color(0.42, 0.41, 0.39), 0.0)
	conc_floor = _conc_mat(Color(0.33, 0.32, 0.3), 0.15)
	var z1 := -L_TUN
	var z2 := z1 - ROOM_D
	# 굴: 바닥·천장·양 벽, 문 쪽 벽(문짝 자리)
	_box(Vector3(0, -0.1, z1 * 0.5), Vector3(W_TUN + 0.4, 0.2, L_TUN), conc_floor)
	_box(Vector3(0, H + 0.1, z1 * 0.5), Vector3(W_TUN + 0.4, 0.2, L_TUN), conc)
	_box(Vector3(-W_TUN * 0.5 - 0.1, H * 0.5, z1 * 0.5), Vector3(0.2, H, L_TUN), conc)
	_box(Vector3(W_TUN * 0.5 + 0.1, H * 0.5, z1 * 0.5), Vector3(0.2, H, L_TUN), conc)
	_box(Vector3(0, H * 0.5, 0.15), Vector3(W_TUN + 0.4, H, 0.1), _metal_mat())       # 닫힌 철문(안쪽 면)
	# 창고: 굴 끝에서 넓어짐
	var cx := 0.6
	_box(Vector3(cx, -0.1, (z1 + z2) * 0.5), Vector3(ROOM_W + 0.4, 0.2, ROOM_D), conc_floor)
	_box(Vector3(cx, H + 0.1, (z1 + z2) * 0.5), Vector3(ROOM_W + 0.4, 0.2, ROOM_D), conc)
	_box(Vector3(cx - ROOM_W * 0.5 - 0.1, H * 0.5, (z1 + z2) * 0.5), Vector3(0.2, H, ROOM_D), conc)
	_box(Vector3(cx + ROOM_W * 0.5 + 0.1, H * 0.5, (z1 + z2) * 0.5), Vector3(0.2, H, ROOM_D), conc)
	_box(Vector3(cx, H * 0.5, z2 - 0.1), Vector3(ROOM_W + 0.4, H, 0.2), conc)
	# 굴 → 창고 입구 양옆 벽(굴보다 넓은 쪽 막음)
	var left_end := cx - ROOM_W * 0.5
	var right_end := cx + ROOM_W * 0.5
	_box(Vector3((left_end - W_TUN * 0.5) * 0.5, H * 0.5, z1 + 0.1), Vector3(absf(left_end + W_TUN * 0.5), H, 0.2), conc)
	_box(Vector3((right_end + W_TUN * 0.5) * 0.5, H * 0.5, z1 + 0.1), Vector3(absf(right_end - W_TUN * 0.5), H, 0.2), conc)
	# 천장 형광등 기구(안 켜짐)
	_box(Vector3(cx, H - 0.05, (z1 + z2) * 0.5), Vector3(0.12, 0.08, 1.2), _plain(Color(0.8, 0.8, 0.78)), false)
	# 스위치(문 오른쪽 벽)·손전등 고리(왼쪽 벽)
	var sw := Vector3(W_TUN * 0.5 - 0.01, 1.25, -0.6)
	_box(sw, Vector3(0.03, 0.12, 0.08), _plain(Color(0.75, 0.72, 0.66)), false)
	var hook := Vector3(-W_TUN * 0.5 + 0.03, 1.35, -0.7)
	_box(hook, Vector3(0.05, 0.02, 0.02), _metal_mat(), false)
	# 선반(창고 안쪽 벽 = z2 쪽), 철제 3단 + 물자
	var sh := Vector3(cx + 0.3, 0, z2 + 0.32)
	for lv in 4:
		_box(sh + Vector3(0, 0.15 + lv * 0.55, 0), Vector3(1.8, 0.03, 0.45), _metal_mat(), lv == 0)
	for px in [-0.88, 0.88]:
		for pz in [-0.2, 0.2]:
			_box(sh + Vector3(px, 0.95, pz), Vector3(0.035, 1.9, 0.035), _metal_mat(), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for lv in 3:
		var x := -0.8
		while x < 0.7:
			var kind := rng.randi() % 3
			var y0 := 0.17 + lv * 0.55
			if kind == 0:    # 종이 상자
				var s := Vector3(rng.randf_range(0.28, 0.42), rng.randf_range(0.2, 0.32), 0.34)
				_box(sh + Vector3(x + s.x * 0.5, y0 + s.y * 0.5, 0), s, _plain(Color(0.5, 0.41, 0.3).darkened(rng.randf() * 0.25)), false)
				x += s.x + 0.04
			elif kind == 1:  # 비상식 깡통 줄
				for k in 3:
					_cyl(sh + Vector3(x + 0.05 + k * 0.1, y0 + 0.07, rng.randf_range(-0.1, 0.1)), 0.045, 0.14, _plain(Color(0.6, 0.58, 0.5)))
				x += 0.34
			else:            # 물통
				_box(sh + Vector3(x + 0.15, y0 + 0.17, 0), Vector3(0.3, 0.34, 0.2), _plain(Color(0.3, 0.45, 0.6)), false)
				x += 0.36
	# 천문부 삼각대(구석에 기대 둠)
	var tp := Vector3(cx + ROOM_W * 0.5 - 0.35, 0, z1 - 0.5)
	for a in 3:
		var leg := _box(tp + Vector3(0, 0.6, 0), Vector3(0.03, 1.3, 0.03), _metal_mat(), false)
		leg.rotation = Vector3(deg_to_rad(12), a * TAU / 3.0, 0)
	# 표식
	var shiori := Vector3(cx - ROOM_W * 0.5 + 0.38, 0, z1 - 0.55)        # 선반 등 뒤, 입구 쪽 구석
	markers = {
		"switch": to_global(sw), "torch_hook": to_global(hook),
		"inside": [to_global(Vector3(0, 0, -0.9)), to_global(Vector3(0, 0, -3.5)), to_global(Vector3(0.2, 0, z1 - 0.6))],
		"shelf": to_global(sh + Vector3(0, 0, 0.85)), "shelf_face": to_global(sh + Vector3(0, 1.0, 0)),
		"shiori": to_global(shiori), "shiori_face": to_global(shiori + Vector3(1.2, 0, -0.9)),
		"box": to_global(shiori + Vector3(0.55, 0, -0.35)),
		"start": to_global(Vector3(0, 0, -0.45)),
	}


func _conc_mat(c: Color, wet: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var nt := NoiseTexture2D.new()
	var n := FastNoiseLite.new(); n.frequency = 0.03; n.fractal_octaves = 5
	nt.noise = n; nt.width = 256; nt.height = 256; nt.seamless = true
	var gr := Gradient.new()
	gr.set_color(0, c.darkened(0.25)); gr.set_color(1, c.lightened(0.12))
	nt.color_ramp = gr
	m.albedo_texture = nt
	var nn := NoiseTexture2D.new()
	nn.noise = n; nn.width = 256; nn.height = 256; nn.seamless = true; nn.as_normal_map = true; nn.bump_strength = 6.0
	m.normal_enabled = true; m.normal_texture = nn
	m.uv1_triplanar = true; m.uv1_scale = Vector3(0.6, 0.6, 0.6)
	m.roughness = 0.9 - wet * 2.0
	return m


func _metal_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.25, 0.2, 0.17); m.metallic = 0.6; m.roughness = 0.7
	return m


func _plain(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c; m.roughness = 0.85
	return m


func _box(at: Vector3, sz: Vector3, mat: Material, solid := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = mat
	mi.position = at
	add_child(mi)
	if solid:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new(); bs.size = sz
		cs.shape = bs
		sb.add_child(cs)
		mi.add_child(sb)
		sb.set_meta("surface", "concrete")
	return mi


func _cyl(at: Vector3, r: float, h: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = r; cm.bottom_radius = r; cm.height = h
	mi.mesh = cm; mi.material_override = mat
	mi.position = at
	add_child(mi)
