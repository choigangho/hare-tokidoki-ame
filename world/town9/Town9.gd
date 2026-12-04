class_name Town9
extends Node3D
## Block-out of the v9 town plan (docs/design/02_town_plan.md), built from data exported by
## tools/plan/export_godot.py: 1 m terrain grid + triangle blocks (roads, buildings, water, expressway,
## lot fills, slope-alley structures, rain covers). Re-export to pick up plan changes; no layout lives here.
## Coordinates: x east, z south (same as the plan).

const VER := "v9z"
const DIR := "res://world/town9/data/"

static var shared: Town9

var meta: Dictionary
var routes: Array = []
var _h := PackedFloat32Array()
var _x0 := 0.0
var _z0 := 0.0
var _nx := 0
var _nz := 0


func _init() -> void:
	shared = self


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	meta = JSON.parse_string(FileAccess.get_file_as_string(DIR + "town_%s.json" % VER))
	var raw := FileAccess.get_file_as_bytes(DIR + "town_%s.bin" % VER)
	routes = meta.get("routes", [])
	var body := StaticBody3D.new()
	body.name = "Body"
	add_child(body)
	var tris := 0
	var ter_a := PackedFloat32Array()
	var ter_b := {}
	var wear: Array[PackedFloat32Array] = []   # 길 꼭짓점들: 길 가 맨흙 자리
	for b: Dictionary in meta["blocks"]:
		var off := int(b["off"])
		var a := raw.slice(off, off + int(b["n"]) * 4).to_float32_array()
		if b["name"] == "terrain":
			ter_a = a
			ter_b = b
		else:
			_block(String(b["name"]), a, b, body)
			tris += a.size() / 9
			if String(b["name"]).begins_with("road_") and String(b["name"]) != "road_8f8a80": wear.append(a)
	_terrain(ter_a, ter_b, body, wear)
	_hero_bodies(body)
	for d: Dictionary in meta.get("doors", []):
		var door := SecretDoor.new()
		door.id = String(d["id"])
		door.width = float(d["w"])
		door.height = float(d["h"])
		door.swing = int(d.get("swing", 1))
		door.position = Vector3(d["pos"][0], d["pos"][1], d["pos"][2])
		door.rotation.y = float(d["yaw"])
		door.name = "Door_" + door.id
		add_child(door)
	for l: Dictionary in meta.get("lights", []):   # 숨은 방 같은 곳의 따뜻한 작은 불빛
		var ol := OmniLight3D.new()
		ol.position = Vector3(l["pos"][0], l["pos"][1], l["pos"][2])
		ol.light_color = Color(String(l["color"]))
		ol.omni_range = float(l["range"])
		ol.light_energy = float(l["energy"])
		ol.shadow_enabled = true
		add_child(ol)
	for l: Dictionary in _hero_data().get("lights", []):   # 손으로 지은 집 불빛(가게 형광등·진열장 등)
		var hl := OmniLight3D.new()
		hl.position = Vector3(l["pos"][0], l["pos"][1], l["pos"][2])
		hl.light_color = Color(String(l["color"]))
		hl.omni_range = float(l["range"])
		hl.light_energy = float(l["energy"])
		hl.shadow_enabled = bool(l.get("shadow", false))
		hl.distance_fade_enabled = true
		hl.distance_fade_begin = 40.0
		hl.distance_fade_length = 10.0
		add_child(hl)
		if l.has("tag"): hl.add_to_group("hl_" + String(l["tag"]))   # 벽 스위치로 켜고 끄는 불빛
		if l.has("tube"):                                                 # 불빛과 함께 켜지고 꺼지는 형광관
			var tm := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(l["tube"][0], l["tube"][1], l["tube"][2])
			tm.mesh = bm
			var em := StandardMaterial3D.new()
			em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			em.albedo_color = Color(0.95, 0.97, 1.0)
			tm.material_override = em
			tm.position = Vector3(0, float(l.get("tube_dy", 0.2)), 0)
			if l.has("t"): tm.basis = Usable.frame(Vector3(l["t"][0], 0, l["t"][2]))
			hl.add_child(tm)
	_hero_uses()
	_detail()
	_school_occluders()
	_mountain_occluders()
	_setup_trains()
	_setup_signals()
	_setup_arcade_aaa()
	_setup_promenade_a()
	print("Town9 %s built in %d ms, %d tris + terrain %dx%d" % [VER, Time.get_ticks_msec() - t0, tris, _nx, _nz])


## 아사기리선 복선(1번선 서행, 2번선 동행)을 달리는 2량 로컬 전철(Train.gd 이식).
## 朝霧駅 승강장에 부드럽게 감속·정차(12초 대기)한 뒤 다시 출발하며 마을을 순환.
var _trains: Array[Dictionary] = []

func _setup_trains() -> void:
	# [dir, track_off_z, initial_phase_sec]
	var specs := [
		{"dir": 1, "oz": 3.40, "t": 18.0},    # 2번선(남쪽 홈, 동행): 시작 시 朝霧駅 정차 상태
		{"dir": -1, "oz": -3.40, "t": 4.0},   # 1번선(북쪽 홈, 서행): 동쪽에서 진입 중
	]
	for sp: Dictionary in specs:
		var tr := Train.new()
		tr.dir = int(sp["dir"])
		tr.side = -1 if int(sp["dir"]) < 0 else 1
		tr.name = "Train_%s" % ("E" if tr.dir > 0 else "W")
		add_child(tr)
		_trains.append({"node": tr, "dir": tr.dir, "oz": float(sp["oz"]), "t": float(sp["t"])})
	_update_trains(0.0)


func _process(delta: float) -> void:
	if not _trains.is_empty():
		_update_trains(delta)
	if not _signals.is_empty():
		_update_signals(delta)
	if not _arcade_lanterns.is_empty():
		_update_arcade_aaa(delta)


## 교차로·押しボタン式 신호등 실시간 점등(24초 주기: phase 0 녹→황→적 ↔ phase 1 적→녹→황).
var _signals: Array[Dictionary] = []
var _sig_t := 2.0

func _setup_signals() -> void:
	var raw: Array = _hero_data().get("signals", [])
	if raw.is_empty(): return
	var grp := Node3D.new()
	grp.name = "TrafficSignals"
	add_child(grp)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.115
	disc.bottom_radius = 0.115
	disc.height = 0.025
	disc.radial_segments = 12
	var pdisc := CylinderMesh.new()
	pdisc.top_radius = 0.095
	pdisc.bottom_radius = 0.095
	pdisc.height = 0.025
	pdisc.radial_segments = 12
	for s: Dictionary in raw:
		var root := Node3D.new()
		root.position = Vector3(float(s["pos"][0]), float(s["pos"][1]), float(s["pos"][2]))
		root.rotation.y = float(s["yaw"])
		grp.add_child(root)
		var kind := String(s["kind"])
		var mats: Array[StandardMaterial3D] = []
		if kind == "veh":
			# 일본 가로형 신호: 좌(-0.38)=청/녹, 중(0)=황, 우(+0.38)=적
			for lx: float in [-0.38, 0.0, 0.38]:
				var mi := MeshInstance3D.new()
				mi.mesh = disc
				mi.position = Vector3(lx, 0.0, 0.0)
				mi.rotation.x = PI * 0.5
				var m := StandardMaterial3D.new()
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mi.material_override = m
				root.add_child(mi)
				mats.append(m)
		else:
			# 보행자 세로형: 위(+0.16)=적, 아래(-0.16)=청/녹
			for ly: float in [0.16, -0.16]:
				var mi := MeshInstance3D.new()
				mi.mesh = pdisc
				mi.position = Vector3(0.0, ly, 0.0)
				mi.rotation.x = PI * 0.5
				var m := StandardMaterial3D.new()
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mi.material_override = m
				root.add_child(mi)
				mats.append(m)
		_signals.append({"kind": kind, "phase": int(s.get("phase", 0)), "mats": mats})
	_update_signals(0.0)


func _update_signals(dt: float) -> void:
	const CYCLE := 24.0
	_sig_t = fposmod(_sig_t + dt, CYCLE)
	const OFF := Color(0.10, 0.11, 0.11)
	const C_GRN := Color(0.16, 0.96, 0.66)   # 일본 청신호 특유의 청록빛
	const C_YEL := Color(0.98, 0.78, 0.14)
	const C_RED := Color(0.98, 0.20, 0.16)
	for rec: Dictionary in _signals:
		var ph: int = int(rec["phase"])
		var t: float = fposmod(_sig_t + (12.0 if ph == 1 else 0.0), CYCLE)
		var mats: Array = rec["mats"]
		if String(rec["kind"]) == "veh":
			# 0..8.5s 녹, 8.5..10.5s 황, 10.5..24s 적
			mats[0].albedo_color = C_GRN if t < 8.5 else OFF
			mats[1].albedo_color = C_YEL if (t >= 8.5 and t < 10.5) else OFF
			mats[2].albedo_color = C_RED if t >= 10.5 else OFF
		else:
			# 보행자: 0..6.5s 녹, 6.5..8.5s 녹 깜빡임, 8.5..24s 적
			var blink := (int(floor(t * 3.5)) % 2) == 0
			var walk := (t < 6.5) or (t < 8.5 and blink)
			mats[0].albedo_color = OFF if walk else C_RED
			mats[1].albedo_color = C_GRN if walk else OFF


## 朝霧駅前商店街アーケード AAA 실시간 분위기 연출:
## ① 천창 볼류메트릭 햇살 광조(God-rays) ② 실시간 회전 이발소 사인폴(理容サインポール)
## ③ 햇살 속 부유 먼지 입자(GPUParticles3D) ④ 쇼와 초롱 미세 온기 호흡
var _arcade_lanterns: Array[Dictionary] = []
var _arcade_t := 0.0

func _setup_arcade_aaa() -> void:
	var aaa: Dictionary = _hero_data().get("arcade_aaa", {})
	if aaa.is_empty(): return
	var grp := Node3D.new()
	grp.name = "ArcadeAAA"
	add_child(grp)

	# 1) 아치 천창을 비스듬히 통과하는 볼류메트릭 햇살 광조(God-rays, 2중 교차 소프트 셰이더)
	var beams: Array = aaa.get("sunbeams", [])
	if not beams.is_empty():
		var sh_ray := Shader.new()
		sh_ray.code = """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;
uniform vec3 tint : source_color = vec3(1.0, 0.90, 0.70);
uniform float intensity = 0.185;
uniform float phase = 0.0;
void fragment() {
	float edge_x = pow(sin(clamp(UV.x, 0.0, 1.0) * 3.14159265), 1.7);
	float fade_top = smoothstep(0.0, 0.20, UV.y);
	float fade_bot = smoothstep(1.0, 0.10, UV.y);
	float streaks = 0.62 + 0.38 * sin(UV.x * 16.0 + phase + UV.y * 1.4);
	float shimmer = 0.92 + 0.08 * sin(UV.y * 5.0 - TIME * 0.45 + phase);
	float fresnel = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 0.55);
	float a = edge_x * fade_top * fade_bot * streaks * shimmer * fresnel * intensity;
	ALBEDO = tint * a;
	ALPHA = a;
}
"""
		var qm := QuadMesh.new()
		qm.size = Vector2(3.8, 6.8)
		for bi in beams.size():
			var b: Dictionary = beams[bi]
			var p: Array = b["pos"]
			var holder := Node3D.new()
			holder.position = Vector3(float(p[0]), float(p[1]), float(p[2]))
			holder.rotation.y = float(b.get("yaw", 0.0))
			# 오후 햇살 각도에 맞춰 천창에서 바닥 쪽으로 비스듬히 기울임
			holder.rotation.z = 0.28
			holder.rotation.x = -0.10
			grp.add_child(holder)
			for rot_y: float in [-0.36, 0.36]:
				var mi := MeshInstance3D.new()
				mi.mesh = qm
				mi.rotation.y = rot_y
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var sm := ShaderMaterial.new()
				sm.shader = sh_ray
				sm.set_shader_parameter("phase", float(bi) * 1.7 + rot_y * 2.0)
				mi.material_override = sm
				holder.add_child(mi)

	# 2) 실시간 회전 이발소 사인폴(理容サインポール: 내부 발광 나선 + 외곽 투명 유리관)
	var poles: Array = aaa.get("barber_poles", [])
	if not poles.is_empty():
		var sh_bp := Shader.new()
		sh_bp.code = """
shader_type spatial;
void fragment() {
	float s = fract(UV.x * 2.0 + UV.y * 2.6 - TIME * 0.48);
	vec3 c_red = vec3(0.86, 0.14, 0.14);
	vec3 c_wht = vec3(0.96, 0.95, 0.92);
	vec3 c_blu = vec3(0.14, 0.34, 0.82);
	vec3 col = c_wht;
	if (s < 0.24) {
		col = c_red;
	} else if (s >= 0.48 && s < 0.72) {
		col = c_blu;
	}
	ALBEDO = col;
	ROUGHNESS = 0.22;
	EMISSION = col * 0.72;
}
"""
		var sm_bp := ShaderMaterial.new()
		sm_bp.shader = sh_bp
		var cm_in := CylinderMesh.new()
		cm_in.top_radius = 0.088; cm_in.bottom_radius = 0.088; cm_in.height = 0.88; cm_in.radial_segments = 20
		var cm_gl := CylinderMesh.new()
		cm_gl.top_radius = 0.106; cm_gl.bottom_radius = 0.106; cm_gl.height = 0.92; cm_gl.radial_segments = 20
		var mat_gl := StandardMaterial3D.new()
		mat_gl.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_gl.albedo_color = Color(0.92, 0.97, 1.0, 0.22)
		mat_gl.roughness = 0.06
		mat_gl.metallic = 0.18
		for p: Array in poles:
			var root := Node3D.new()
			root.position = Vector3(float(p[0]), float(p[1]), float(p[2]))
			grp.add_child(root)
			var inner := MeshInstance3D.new()
			inner.mesh = cm_in
			inner.material_override = sm_bp
			root.add_child(inner)
			var glass := MeshInstance3D.new()
			glass.mesh = cm_gl
			glass.material_override = mat_gl
			glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(glass)

	# 3) 햇살 속을 천천히 떠다니는 금빛 먼지 입자(GPUParticles3D, GPU 전용 경량)
	var dc: Array = aaa.get("dust_center", [])
	if dc.size() == 3:
		var gp := GPUParticles3D.new()
		gp.name = "ArcadeSunDust"
		gp.position = Vector3(float(dc[0]), float(dc[1]), float(dc[2]))
		gp.amount = 72
		gp.lifetime = 7.5
		gp.preprocess = 4.0
		gp.visibility_aabb = AABB(Vector3(-18, -4, -18), Vector3(36, 8, 36))
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(14.5, 2.4, 14.5)
		pm.direction = Vector3(-0.3, 0.25, 0.2)
		pm.spread = 45.0
		pm.gravity = Vector3(0.0, 0.015, 0.0)
		pm.initial_velocity_min = 0.04
		pm.initial_velocity_max = 0.14
		pm.scale_min = 0.65
		pm.scale_max = 1.35
		gp.process_material = pm
		var dq := QuadMesh.new()
		dq.size = Vector2(0.055, 0.055)
		var sh_d := Shader.new()
		sh_d.code = """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	float a = pow(clamp(1.0 - r, 0.0, 1.0), 2.2) * 0.42;
	ALBEDO = vec3(1.0, 0.92, 0.72) * a;
	ALPHA = a;
}
"""
		var sm_d := ShaderMaterial.new()
		sm_d.shader = sh_d
		dq.material = sm_d
		gp.draw_pass_1 = dq
		gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grp.add_child(gp)

	# 4) 쇼와 초롱 미세 온기 호흡 광원(최대 4기, 그림자 꺼서 0.0ms 수준)
	var lans: Array = aaa.get("lanterns", [])
	for li in mini(lans.size(), 4):
		var lp: Array = lans[li]
		var ol := OmniLight3D.new()
		ol.position = Vector3(float(lp[0]), float(lp[1]) - 0.15, float(lp[2]))
		ol.light_color = Color("#ffb668")
		ol.omni_range = 5.5
		ol.light_energy = 0.42
		ol.shadow_enabled = false
		grp.add_child(ol)
		_arcade_lanterns.append({"light": ol, "base": 0.42, "phase": float(li) * 1.55})


func _update_arcade_aaa(dt: float) -> void:
	_arcade_t += dt
	for rec: Dictionary in _arcade_lanterns:
		var ol: OmniLight3D = rec["light"]
		ol.light_energy = float(rec["base"]) * (0.88 + 0.12 * sin(_arcade_t * 2.1 + float(rec["phase"])))


## 朝霧せせらぎ遊歩道(동쪽 계곡 도보로 A급): 계곡 산들바람에 흩날리는 벚꽃잎·햇살 입자(GPUParticles3D)
func _setup_promenade_a() -> void:
	var pr: Dictionary = _hero_data().get("promenade_a", {})
	var centers: Array = pr.get("petals_centers", [])
	if centers.is_empty(): return
	var grp := Node3D.new()
	grp.name = "PromenadeA"
	add_child(grp)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(6.5, 2.2, 24.0)
	pm.direction = Vector3(-0.25, -0.35, -0.65)
	pm.spread = 35.0
	pm.gravity = Vector3(0.0, -0.06, 0.0)
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 0.65
	pm.angular_velocity_min = -45.0
	pm.angular_velocity_max = 45.0
	pm.scale_min = 0.7
	pm.scale_max = 1.35
	var pq := QuadMesh.new()
	pq.size = Vector2(0.075, 0.045)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(0.99, 0.85, 0.90)
	pq.material = mat
	for ci in centers.size():
		var c: Array = centers[ci]
		var gp := GPUParticles3D.new()
		gp.name = "ValleyPetals_%d" % ci
		gp.position = Vector3(float(c[0]), float(c[1]), float(c[2]))
		gp.amount = 42
		gp.lifetime = 8.5
		gp.preprocess = 5.0
		gp.visibility_aabb = AABB(Vector3(-12, -5, -30), Vector3(24, 10, 60))
		gp.process_material = pm
		gp.draw_pass_1 = pq
		gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grp.add_child(gp)


func _update_trains(dt: float) -> void:
	# 순환 주기 46초: 0..16s 역 진입(감속), 16..28s 朝霧駅 정차(12s), 28..46s 출발·통과(가속)
	const PERIOD := 46.0
	const X_MIN := -215.0
	const X_MAX := 195.0
	for rec: Dictionary in _trains:
		var t: float = fposmod(float(rec["t"]) + dt, PERIOD)
		rec["t"] = t
		var d: int = int(rec["dir"])
		var oz: float = float(rec["oz"])
		# 2량 편성(40.6m)이 승강장(x 58..128) 중앙에 서도록 선두 정차 위치 설정
		var x_start := X_MIN if d > 0 else X_MAX
		var x_stop := 112.0 if d > 0 else 73.0
		var x_end := X_MAX if d > 0 else X_MIN
		var hx: float
		if t < 16.0:
			var u := t / 16.0
			var ease_out := 1.0 - pow(1.0 - u, 2.2)
			hx = lerpf(x_start, x_stop, ease_out)
		elif t < 28.0:
			hx = x_stop
		else:
			var u := (t - 28.0) / 18.0
			var ease_in := pow(u, 2.0)
			hx = lerpf(x_stop, x_end, ease_in)
		var tr: Train = rec["node"]
		tr.set_head_on(hx, func(_bx: float) -> float: return 0.90,
			func(bx: float) -> float: return -82.0 + 0.012 * bx + oz)


## 학교 닫힌 외벽·실내 벽체 안에 가벼운 BoxOccluder3D 를 배치해 실내(특히 3F 암실·지학실)에서
## 뒤편 먼 마을 메시를 소프트웨어 오클루전 컬링으로 가림(새로 개방된 본관·관리동·체육관·B동 2F·식당 내부는 절대 침범 안 함!).
func _school_occluders() -> void:
	# 전 건물 1~3F + 지하 전면 개방 → 암실 차광 외벽 2면만 유지
	var boxes := [
		[123.1, 129.9, 34.65, 38.35, 162.08, 162.18],   # A동 3F 암실 북쪽 차광 외벽(v88 정면 마을 컬링!)
		[122.92, 123.06, 34.65, 38.35, 162.2, 172.0],   # A동 3F 암실 서쪽 벽체
	]
	var grp := Node3D.new()
	grp.name = "SchoolOccluders"
	add_child(grp)
	for r: Array in boxes:
		var occ := OccluderInstance3D.new()
		var bo := BoxOccluder3D.new()
		bo.size = Vector3(r[1] - r[0], r[3] - r[2], r[5] - r[4])
		occ.occluder = bo
		occ.position = Vector3((r[0] + r[1]) * 0.5, (r[2] + r[3]) * 0.5, (r[4] + r[5]) * 0.5)
		grp.add_child(occ)


## 朝霧山(裏山) 단단한 산체 내부에 BoxOccluder3D 를 묻어 숲·금족지·동굴 안에서 뒤편 먼 마을 메시를 컬링.
## 모든 상자는 자연 지형보다 2m 이상 아래에 두고 동굴 포켓(x -114..-102, z 164..198)과 터널(z<72)을 완전 회피.
func _mountain_occluders() -> void:
	var boxes := [
		[-210.0, -120.0, 15.0, 41.0, 165.0, 225.0],     # 서쪽 큰 산체(금족지·신사 남쪽)
		[-160.0, -120.0, 40.0, 51.0, 195.0, 225.0],     # 서쪽 상부 능선
		[-98.0, -15.0, 15.0, 40.5, 175.0, 225.0],       # 중앙~동쪽 산체(비밀기지·학교 서쪽)
		[-215.0, -185.0, 12.0, 27.5, 74.0, 145.0],      # 서쪽 터널 능선 북부(고속도로 남쪽)
	]
	var grp := Node3D.new()
	grp.name = "MountainOccluders"
	add_child(grp)
	for r: Array in boxes:
		var occ := OccluderInstance3D.new()
		var bo := BoxOccluder3D.new()
		bo.size = Vector3(r[1] - r[0], r[3] - r[2], r[5] - r[4])
		occ.occluder = bo
		occ.position = Vector3((r[0] + r[1]) * 0.5, (r[2] + r[3]) * 0.5, (r[4] + r[5]) * 0.5)
		grp.add_child(occ)


## 겉모습 층(tools/style/build_town9_detail.py → assets/town9/town9_detail.glb)이 있으면 얹고,
## 그 층이 대신 보여 주는 덩어리(집·석축·손 배치 돌·디딤돌·다리 판)는 감춤. 충돌은 덩어리 그대로.
const DETAIL := "res://assets/town9/town9_detail.glb"
const REPLACED := ["seokchuk", "hand_stone", "hand_step", "hand_deck"]
const NO_SHADOW := ["grass_blade", "worn", "pebble", "wire", "card_leaf", "card_leaf_autumn", "metal_fine", "metal_fine_dark"]
const NEAR_ONLY := {"grass_blade": 70.0, "worn": 50.0, "pebble": 60.0, "card_leaf": 110.0, "card_leaf_autumn": 110.0, "bag": 90.0, "pot": 90.0, "glass": 260.0, "interior": 260.0,
	"metal_light": 150.0, "metal_dark": 150.0, "wire": 120.0, "pipe": 120.0, "cloth": 130.0, "plastic": 130.0,
	"manhole": 80.0, "gravel": 90.0, "conc_broom": 110.0, "metal_fine": 75.0, "metal_fine_dark": 75.0, "metal_gutter": 170.0, "leaf": 160.0}   # 이 거리 넘으면 안 그림(64 m 타일 중심 기준)
var detail: Node3D
# 덩어리 이름 → C 재질. 길 색은 tools/plan/town_3d.py RD_COL(kaido·street·lane·roji·cul·stairs·shotengai·sando·levee·bridge·underpass).
const BLOCK_MAT := {
	"road_b8a888": "asphalt", "road_cfcac0": "asphalt", "road_d8d3c8": "asphalt_old", "road_d3cfc6": "asphalt_old",
	"road_ddd6c6": "pave_conc", "road_9c8f7a": "stone_cut", "road_c9a46a": "paving", "road_c2b48f": "gravel",
	"road_bdb7a8": "dirtpath", "road_8f8a80": "stone_cut", "road_77736b": "concrete",
	"fill_garden": "dirt", "fill_gravel": "gravel", "fill_grass": "grass", "fill_parking": "asphalt",
	"ly_wall": "concrete", "ly_deck": "wood", "ly_post": "wood", "ly_step": "stone_cut", "ly_entry": "concrete",
	"ly_rail": "metal_dark", "ly_over": "concrete", "ly_arcade": "metal_light", "ly_cpost": "metal_gutter", "ly_eave": "tin",
	"ly_canopy": "metal_gutter", "ly_overhang": "concrete", "ly_shelter": "metal_light",
	"water_wall": "concrete", "hw": "concrete", "hand_rail": "metal_dark",
	"prop_wood": "wood", "prop_wood_dark": "wood_dark", "prop_pale": "plaster",
}


func _detail() -> void:
	if not ResourceLoader.exists(DETAIL) or "--no-detail" in OS.get_cmdline_user_args():
		return
	var ps: PackedScene = load(DETAIL)
	detail = ps.instantiate()
	detail.name = "Detail"
	add_child(detail)
	var stack: Array[Node] = [detail]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		var mi := n as MeshInstance3D
		if mi == null: continue
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i)
			var k := sm.resource_name if sm != null else String(mi.name)
			mi.set_surface_override_material(i, StyleC.mat(k))
			if "--perf-noalpha" in OS.get_cmdline_user_args() and k in ["card_leaf", "card_leaf_autumn", "grass_blade", "leaf", "leaf_autumn", "worn", "bag", "glass", "net"]:
				mi.visible = false
			if k in NO_SHADOW: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if NEAR_ONLY.has(k):
				mi.visibility_range_end = NEAR_ONLY[k]
				mi.visibility_range_end_margin = 10.0
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF if k in ["metal_light", "metal_dark", "leaf"] else GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	for c in get_children():
		if c is MeshInstance3D and (String(c.name).begins_with("bld_") or String(c.name) in REPLACED):
			c.visible = false


## Ground height at (x, z), bilinear on the 1 m grid.
static func hg(x: float, z: float) -> float:
	var s := shared
	if s == null or s._nx == 0:
		return 0.0
	var fx := clampf(x - s._x0, 0.0, s._nx - 1.001)
	var fz := clampf(z - s._z0, 0.0, s._nz - 1.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	var h00 := s._h[j * s._nx + i]
	var h10 := s._h[j * s._nx + i + 1]
	var h01 := s._h[(j + 1) * s._nx + i]
	var h11 := s._h[(j + 1) * s._nx + i + 1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


## 지형 섞는 양: 빨강 = 짙은 풀, 초록 = 맨흙, 파랑 = 바위(StyleC.TERRAIN_SH).
static func _terrain_w(n: Vector3, y: float, wear: float, n1: float, n2: float) -> Color:
	var s := 1.0 - n.y                                   # 0 평지 … 0.3 ≈ 45°
	var rock := smoothstep(0.22, 0.42, s)
	if y < -0.5: rock = maxf(rock, 0.55)                 # 물가 바닥: 돌
	var dirt := clampf(minf(wear * 1.6, 0.85) + smoothstep(0.25, 0.6, n2) * 0.55 + smoothstep(0.08, 0.2, s) * 0.35, 0.0, 1.0) * (1.0 - rock)
	var lush := smoothstep(-0.05, 0.35, n1) * (1.0 - dirt) * (1.0 - rock) * (1.0 - smoothstep(0.06, 0.18, s))
	return Color(lush, dirt, rock, 1.0)


func _terrain(a: PackedFloat32Array, b: Dictionary, body: StaticBody3D, wear_src: Array[PackedFloat32Array] = []) -> void:
	_h = a
	_x0 = float(b["x0"])
	_z0 = float(b["z0"])
	_nx = int(b["nx"])
	_nz = int(b["nz"])
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	uvs.resize(_nx * _nz)
	verts.resize(_nx * _nz)
	norms.resize(_nx * _nz)
	cols.resize(_nx * _nz)
	# 길 가 닳은 자리: 길 꼭짓점(가장자리)마다 칸 표시 → 두 번 흐리게
	var wear := PackedFloat32Array()
	wear.resize(_nx * _nz)
	for arr in wear_src:
		for q in range(0, arr.size(), 3):
			var gi := int(round(arr[q] - _x0))
			var gj := int(round(arr[q + 2] - _z0))
			if gi >= 0 and gj >= 0 and gi < _nx and gj < _nz:
				wear[gj * _nx + gi] = 1.0
	for _pass in 2:
		var w2 := PackedFloat32Array()
		w2.resize(_nx * _nz)
		for j in range(1, _nz - 1):
			for i in range(1, _nx - 1):
				var k := j * _nx + i
				w2[k] = (wear[k] * 4.0 + wear[k - 1] + wear[k + 1] + wear[k - _nx] + wear[k + _nx]) / 6.0
		wear = w2
	var fn := FastNoiseLite.new()   # 풀 무더기·흙 얼룩
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.045
	fn.fractal_octaves = 3
	fn.seed = 9
	for j in _nz:
		for i in _nx:
			var k := j * _nx + i
			var y := _h[k]
			verts[k] = Vector3(_x0 + i, y, _z0 + j)
			uvs[k] = Vector2(_x0 + i, _z0 + j)
			var hx := _h[j * _nx + mini(i + 1, _nx - 1)] - _h[j * _nx + maxi(i - 1, 0)]
			var hz := _h[mini(j + 1, _nz - 1) * _nx + i] - _h[maxi(j - 1, 0) * _nx + i]
			var n := Vector3(-hx * 0.5, 1.0, -hz * 0.5).normalized()
			norms[k] = n
			cols[k] = _terrain_w(n, y, wear[k], fn.get_noise_2d(_x0 + i, _z0 + j), fn.get_noise_2d(_x0 + i + 500.0, _z0 + j))
	var tcuts: Array = _hero_data().get("terrain_cuts", [])
	var h_col := _h.duplicate()
	var hole_mask := PackedByteArray()
	if not tcuts.is_empty():
		hole_mask.resize(_nx * _nz)
		for tc: Dictionary in tcuts:
			var cx0 := float(tc["x0"]); var cx1 := float(tc["x1"])
			var cz0 := float(tc["z0"]); var cz1 := float(tc["z1"])
			var drop_y := float(tc.get("drop", -12.0))
			var is_hole := bool(tc.get("hole", false))
			var i0 := maxi(0, int(floor(cx0 - _x0)))
			var i1 := mini(_nx - 1, int(ceil(cx1 - _x0)))
			var j0 := maxi(0, int(floor(cz0 - _z0)))
			var j1 := mini(_nz - 1, int(ceil(cz1 - _z0)))
			for j in range(j0, j1 + 1):
				for i in range(i0, i1 + 1):
					var kk := j * _nx + i
					h_col[kk] = minf(h_col[kk], drop_y)
					if is_hole and _x0 + i + 0.5 >= cx0 and _x0 + i + 0.5 <= cx1 and _z0 + j + 0.5 >= cz0 and _z0 + j + 0.5 <= cz1:
						hole_mask[kk] = 1
	var idx := PackedInt32Array()
	idx.resize((_nx - 1) * (_nz - 1) * 6)
	var w := 0
	for j in _nz - 1:
		for i in _nx - 1:
			var k := j * _nx + i
			if not hole_mask.is_empty() and hole_mask[k] == 1:
				continue
			idx[w] = k; idx[w + 1] = k + 1; idx[w + 2] = k + _nx
			idx[w + 3] = k + 1; idx[w + 4] = k + _nx + 1; idx[w + 5] = k + _nx
			w += 6
	idx.resize(w)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat: Material = StyleC.terrain_mat()
	if "--no-detail" in OS.get_cmdline_user_args():
		mat = StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.95
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = "Terrain"
	mi.mesh = mesh
	add_child(mi)
	# 1 m cells: HeightMapShape3D is centred on its node, one unit per cell.
	var hs := HeightMapShape3D.new()
	hs.map_width = _nx
	hs.map_depth = _nz
	hs.map_data = h_col
	var cs := CollisionShape3D.new()
	cs.name = "TerrainShape"
	cs.shape = hs
	cs.position = Vector3(_x0 + (_nx - 1) * 0.5, 0.0, _z0 + (_nz - 1) * 0.5)
	body.add_child(cs)


## 손으로 지은 집 자리(tools/style/hero_shops.py 가 씀): 설계도 덩어리의 처마·차양은 여기서 뺌.
const HERO_CUT := ["ly_eave", "ly_awning", "ly_canopy", "ly_overhang", "ly_cpost"]   # 차양 기둥도(원래 땅 모서리 → 틈새 한가운데)
var _hero_rects: Array = []

var _hero: Dictionary = {}

## 손으로 쓰는 것들(미닫이·경첩 문·스위치·수도꼭지): hero_<ver>.json 의 "use"
func _hero_uses() -> void:
	for d: Dictionary in _hero_data().get("use", []):
		var u: Usable
		match String(d["type"]):
			"slide":
				var sd := SlideDoor.new()
				sd.w = float(d["w"]); sd.h = float(d["h"]); sd.koshi = float(d.get("koshi", 0.55)); sd.slide = float(d["slide"]); sd.style = String(d.get("style", "glass"))
				u = sd
			"hinge":
				var hd := HingeDoor.new()
				hd.w = float(d["w"]); hd.h = float(d["h"]); hd.thick = float(d.get("thick", 0.06))
				hd.toward = Vector3(d["toward"][0], 0, d["toward"][2])
				hd.mat_key = String(d.get("mat", "porcelain"))
				hd.window = bool(d.get("window", false))
				hd.snd = String(d.get("snd", "wood"))
				hd.angle = float(d.get("angle", 1.65))
				if d.has("open_txt"): hd.label_open = String(d["open_txt"]); hd.label_close = String(d["close_txt"])
				if d.has("col"): hd.color = Color(d["col"][0], d["col"][1], d["col"][2])
				u = hd
			"switch":
				var ls := LightSwitch.new()
				ls.tag = String(d["tag"])
				u = ls
			"bag":
				u = TrashBag.new()
			"bin":
				var tb := TrashBin.new()
				if d.has("col"): tb.color = Color(d["col"][0], d["col"][1], d["col"][2])
				tb.bags = int(d.get("bags", 0))
				u = tb
			"tap":
				var wt := WaterTap.new()
				wt.fall = float(d.get("fall", 0.45))
				u = wt
			_:
				continue
		u.id = String(d["id"])
		u.state = bool(d.get("state", false))
		u.name = "Use_" + u.id
		u.position = Vector3(d["pos"][0], d["pos"][1], d["pos"][2])
		u.basis = Usable.frame(Vector3(d["t"][0], 0, d["t"][2]))
		add_child(u)


func _hero_data() -> Dictionary:
	if _hero.is_empty():
		var f := DIR + "hero_%s.json" % VER
		_hero = {"ok": true}
		if FileAccess.file_exists(f):
			_hero.merge(JSON.parse_string(FileAccess.get_file_as_string(f)) as Dictionary)
	return _hero

## 손으로 지은 집 땅 안의 설계도 집 덩어리(보이지 않는 충돌 상자)를 뺌 → 대신 hero 충돌 상자를 붙임.
func _hero_drop_bld(a: PackedFloat32Array) -> PackedFloat32Array:
	var polys: Array = _hero_data().get("polys", [])
	if polys.is_empty(): return a
	var out := PackedFloat32Array()
	for i in range(0, a.size() - 8, 9):
		var c := Vector2((a[i] + a[i + 3] + a[i + 6]) / 3.0, (a[i + 2] + a[i + 5] + a[i + 8]) / 3.0)
		var inside := false
		for p: Array in polys:
			var pv := PackedVector2Array()
			for q: Array in p: pv.append(Vector2(q[0], q[1]))
			if Geometry2D.is_point_in_polygon(c, pv):
				inside = true
				break
		if not inside:
			out.append_array(a.slice(i, i + 9))
	return out

func _hero_bodies(_body: StaticBody3D) -> void:
	var boxes: Array = _hero_data().get("boxes", [])
	var hb: StaticBody3D = null
	for i in boxes.size():
		if i % 64 == 0:
			hb = StaticBody3D.new()
			hb.name = "HeroBody_%d" % (i / 64)
			add_child(hb)
		var b0 = boxes[i]
		var bx: Array = b0["p"] if b0 is Dictionary else b0       # {"p": 점 8, "s": 바닥 종류} 또는 점 8
		var pts := PackedVector3Array()
		for q: Array in bx: pts.append(Vector3(q[0], q[1], q[2]))
		var sh := ConvexPolygonShape3D.new()
		sh.points = pts
		var cs := CollisionShape3D.new()
		cs.name = "hero_box"
		cs.shape = sh
		if b0 is Dictionary and b0.has("s"): cs.set_meta("surface", String(b0["s"]))
		hb.add_child(cs)

## 손으로 지은 아케이드(hero_city.py arcade_build) 구간: 설계도 판 지붕·기둥을 뺌(겉만 — 둘 다 충돌 없음).
const ARC_CUT := ["ly_arcade", "ly_post", "ly_cpost", "ly_canopy"]
func _arc_cut(a: PackedFloat32Array) -> PackedFloat32Array:
	var polys: Array = _hero_data().get("arc_polys", [])
	if polys.is_empty(): return a
	var pvs: Array[PackedVector2Array] = []
	for p: Array in polys:
		var pv := PackedVector2Array()
		for q: Array in p: pv.append(Vector2(q[0], q[1]))
		pvs.append(pv)
	var out := PackedFloat32Array()
	for i in range(0, a.size() - 8, 9):
		var c := Vector2((a[i] + a[i + 3] + a[i + 6]) / 3.0, (a[i + 2] + a[i + 5] + a[i + 8]) / 3.0)
		var inside := false
		for pv in pvs:
			if Geometry2D.is_point_in_polygon(c, pv):
				inside = true
				break
		if not inside:
			out.append_array(a.slice(i, i + 9))
	return out

func _hero_cut(a: PackedFloat32Array) -> PackedFloat32Array:
	if _hero_rects.is_empty():
		_hero_rects = _hero_data().get("rects", [[]])
		if _hero_rects.is_empty(): _hero_rects = [[]]
	var out := PackedFloat32Array()
	for i in range(0, a.size() - 8, 9):
		# 가운데점 + 세 변 위 점들: 설계도에 길게 잘못 뻗은 처마(긴 삼각형)도 hero 땅에 걸치면 뺌
		var xs := [a[i], a[i + 3], a[i + 6]]
		var zs := [a[i + 2], a[i + 5], a[i + 8]]
		var pts: Array[Vector2] = [Vector2((xs[0] + xs[1] + xs[2]) / 3.0, (zs[0] + zs[1] + zs[2]) / 3.0)]
		var e_len := maxf(absf(xs[0] - xs[1]) + absf(zs[0] - zs[1]), absf(xs[1] - xs[2]) + absf(zs[1] - zs[2]))
		var ns := 1 if e_len < 3.0 else 12                                   # 짧은 삼각형은 꼭짓점만, 긴 것은 변을 따라 12 점
		for k in 3:
			for s in ns:
				var t := float(s) / ns
				pts.append(Vector2(lerpf(xs[k], xs[(k + 1) % 3], t), lerpf(zs[k], zs[(k + 1) % 3], t)))
		var inside := false
		for r in _hero_rects:
			if r.size() != 4: continue
			for p in pts:
				if p.x > r[0] and p.x < r[2] and p.y > r[1] and p.y < r[3]:
					inside = true
					break
			if inside: break
		if not inside:
			out.append_array(a.slice(i, i + 9))
	return out


func _block(name_: String, a: PackedFloat32Array, b: Dictionary, body: StaticBody3D) -> void:
	if name_ in ARC_CUT:
		a = _arc_cut(a)
	if name_ in HERO_CUT:
		a = _hero_cut(a)
	elif name_.begins_with("bld_") or name_ == "fence":
		a = _hero_drop_bld(a)
	var n := a.size() / 3
	if n < 3:
		return
	var faces := PackedVector3Array()
	faces.resize(n)
	for i in n:
		faces[i] = Vector3(a[i * 3], a[i * 3 + 1], a[i * 3 + 2])
	if float(b.get("alpha", 1.0)) <= 0.0:   # collision-only block (raised stair/landing surfaces)
		_collide(name_, faces, body)
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, n - 2, 3):
		# Data winding is mixed (ribbons, extrusions); emit both sides' normals via a double-sided material.
		var fn := (faces[i + 1] - faces[i]).cross(faces[i + 2] - faces[i]).abs()
		for v: Vector3 in [faces[i], faces[i + 2], faces[i + 1]]:
			var uv := _box_uv(v, fn)   # 상자 투영 UV(1 = 1 m): 재질이 세 방향 투영 없이 한 번만 읽음
			st.set_uv(uv)
			st.set_uv2(uv)
			st.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()
	var kk: String = BLOCK_MAT.get(name_, "")
	if kk != "" and not "--no-detail" in OS.get_cmdline_user_args():   # 덩어리에도 C 재질(길 종류별 바닥 등)
		var cm: BaseMaterial3D = StyleC.mat(kk).duplicate()
		if name_.begins_with("road_") or name_.begins_with("fill_"):
			cm.render_priority = 1
		mesh.surface_set_material(0, cm)
		var mi2 := MeshInstance3D.new()
		mi2.name = name_
		mi2.mesh = mesh
		add_child(mi2)
		if bool(b.get("collide", true)):
			_collide(name_, faces, body)
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(String(b["color"]))
	mat.roughness = 0.9
	if bool(b.get("double", true)):
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var alpha := float(b.get("alpha", 1.0))
	if alpha < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a = alpha
	if name_.begins_with("road_") or name_.begins_with("fill_"):
		mat.render_priority = 1   # draw over the terrain where ribbons graze it
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = name_
	mi.mesh = mesh
	if alpha < 1.0:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if bool(b.get("collide", true)):
		_collide(name_, faces, body)


static func _box_uv(v: Vector3, fn: Vector3) -> Vector2:
	if fn.y >= fn.x and fn.y >= fn.z: return Vector2(v.x, v.z)
	if fn.x >= fn.z: return Vector2(v.z, -v.y)
	return Vector2(v.x, -v.y)


func _collide(name_: String, faces: PackedVector3Array, body: StaticBody3D) -> void:
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var cs := CollisionShape3D.new()
	cs.name = name_
	cs.shape = shape
	body.add_child(cs)
