class_name FilmSet10
extends Node3D
## 단편 영화 세트: 학교 特別棟 반지하(B1) 보일러실(ボイラー室). 보일러를 안 쓰게 된 뒤 동아리·행사 짐 창고가 된 곳.
## 지도 자리 그대로(tools/ue/interiors_spec.py 의 ボイラー室 x 186.1~203.9, y 53.25~62.8, 바닥 z 5.6, 1F 바닥 9.0):
##   서쪽 = 보일러(炉筒煙管, x 187~190.5) + 기름 탱크·펌프·제어반, 가운데 = 中央階段 계단실(x 190.9~194.7, y 56.9~62.8, 북쪽 벽에 붙음),
##   동쪽 = 창고(선반 줄·의자 더미·매트), 북쪽 벽 = 반지하 띠창(바깥 합판으로 막힘, 틈으로 흐린 빛), 그중 x 200.7 한 칸 = SD_window(판 하나 빠짐 + 밑에 작업대),
##   북쪽 벽 x 188~189.6 = SD_cellar 굴 입구(下宿 지하로 이어지는 어두운 구멍, 녹슨 쇠창살 문), 동쪽 벽 y 59 = 配管通路 철문(닫힘).
## 들어오는 문 = 계단실 동쪽 벽 철문(y 57.7). 형광등은 여러 개지만 관이 남은 것은 선반 위 하나뿐(표식 "fluo").
## 시오리 자리 = 계단실 벽과 북쪽 벽이 만나는 입구 쪽 구석(형광등에서 3.5 m 넘게, 선반 앞에서 약 3 m, 사이에 막힘 없음).
##
## 좌표: 이 노드의 원점 = 철문 안쪽 바닥 가운데(지도 194.7, 57.7, z 5.6). 로컬 +X = 지도 북쪽(+y), 로컬 +Z = 지도 동쪽(+x) — 그래서
## Film10 이 선반 앞에서 "전역 x + 0.7" 옆걸음을 하면 선반을 따라 시오리 쪽으로 다가감. 지도에 그대로 놓으려면
## position = U 좌표(194.7, 5.6, -57.7), rotation.y = -PI/2 (FilmSet10.map_transform()).
## markers 키: start·door·door_out·switch·torch_hook·inside[]·shelf·shelf_face·shiori·shiori_face·box·fluo·window·cellar.
## set_fluo(e) = 형광등 관 발광(빛 자체는 Film10 이 fluo 자리 0.15 m 아래에 둠).
## 재질: assets/film/bunker/tex/ (ambientCG CC0 1K, 출처 SOURCES.md).

const TEX := "res://assets/film/bunker/tex/"
const FONT := "res://game10/ui/fonts/PretendardJP-Medium.otf"
const DOOR := Vector2(194.7, 57.7)      # 지도 xy: 철문 안쪽 면 가운데
const FLOOR_Z := 5.6
const H := 3.2                          # 바닥 ~ 천장 슬래브 밑
# 방 테두리(지도)
const X0 := 186.1
const X1 := 203.9
const Y0 := 53.25
const Y1 := 62.8
# 계단실(벽 바깥 면)
const SX0 := 190.9
const SX1 := 194.7
const SY0 := 56.9

var markers := {}
var _st := {}                  # 재질 이름 → SurfaceTool
var _mats := {}                # 재질 이름 → Material
var _col_faces := PackedVector3Array()
var _boxes: Array = []         # [Transform3D, Vector3 size] 부딪힘 상자
var _tube_mat: StandardMaterial3D
var _rng := RandomNumberGenerator.new()


static func map_transform() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(DOOR.x, FLOOR_Z, -DOOR.y))


## 지도 (x, y, 바닥 위 높이) → 이 노드 로컬
func M(x: float, y: float, h: float) -> Vector3:
	return Vector3(y - DOOR.y, h, x - DOOR.x)


func _ready() -> void:
	_rng.seed = 20261211
	_make_mats()
	_shell()
	_stairwell()
	_windows()
	_cellar_hole()
	_east_door()
	_ceiling_bits()
	_boiler()
	_pipes()
	_storage()
	_corner()
	_wet()
	_signs()
	_plant()
	_worn()
	_commit()
	_set_markers()


# ------------------------------------------------------------------ 재질
func _tex_mat(n: String, tint: Color, scale: float, rough := 1.0, metal := 0.0, tri := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX + n + "_Color.jpg")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load(TEX + n + "_NormalGL.jpg")
	m.roughness_texture = load(TEX + n + "_Roughness.jpg")
	m.roughness = rough
	m.metallic = metal
	m.uv1_triplanar = tri
	m.uv1_scale = Vector3(scale, scale, scale)
	return m


func _plain(c: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c; m.roughness = rough; m.metallic = metal
	return m


func _make_mats() -> void:
	_mats["floor"] = _tex_mat("Concrete012", Color(0.62, 0.6, 0.57), 0.32, 0.95)
	_mats["wall"] = _tex_mat("Concrete046", Color(0.72, 0.71, 0.67), 0.28, 1.0)
	_mats["koshi"] = _tex_mat("Concrete046", Color(0.42, 0.5, 0.46), 0.28, 0.8)          # 허리벽 칠(옅은 녹회색)
	_mats["ceil"] = _tex_mat("Concrete046", Color(0.55, 0.54, 0.52), 0.22, 1.0)
	_mats["steel"] = _tex_mat("Metal041B", Color(0.5, 0.56, 0.54), 0.7, 0.85, 0.35)       # 칠한 철문·쇠
	_mats["rust"] = _tex_mat("Metal041B", Color(0.42, 0.3, 0.22), 1.2, 0.9, 0.3)
	_mats["boiler"] = _tex_mat("PaintedMetal012", Color(0.48, 0.55, 0.6), 0.45, 0.8, 0.2)
	_mats["shelf"] = _tex_mat("PaintedMetal012", Color(0.78, 0.78, 0.72), 0.9, 0.7, 0.25)
	_mats["panel"] = _tex_mat("PaintedMetal012", Color(0.62, 0.66, 0.62), 0.6, 0.7, 0.2)
	_mats["card"] = _tex_mat("Cardboard003", Color(0.82, 0.76, 0.7), 1.6, 1.0, 0.0, false)
	_mats["ply"] = _tex_mat("Wood080", Color(0.7, 0.62, 0.5), 0.8, 1.0)
	_mats["wood"] = _tex_mat("Wood036", Color(0.95, 0.85, 0.72), 0.9, 0.9)
	_mats["lag"] = _plain(Color(0.66, 0.66, 0.63), 0.55, 0.6)                               # 보온 감싼 관(알루미늄 ラッキング)
	_mats["pipe"] = _plain(Color(0.2, 0.26, 0.22), 0.7, 0.4)
	_mats["red"] = _plain(Color(0.5, 0.07, 0.05), 0.6, 0.2)
	_mats["frame"] = _plain(Color(0.16, 0.17, 0.17), 0.6, 0.5)
	_mats["fixture"] = _plain(Color(0.8, 0.8, 0.76), 0.5, 0.1)
	_mats["black"] = _plain(Color(0.01, 0.01, 0.01), 1.0)
	_mats["mat_blue"] = _plain(Color(0.12, 0.2, 0.36), 0.95)
	_mats["mat_green"] = _plain(Color(0.16, 0.26, 0.18), 0.95)
	_mats["cloth"] = _plain(Color(0.16, 0.15, 0.17), 1.0)
	_mats["white"] = _plain(Color(0.82, 0.8, 0.74), 0.8)
	var pd := StandardMaterial3D.new()                                                      # 물 고임: 바닥이 비치는 얇은 막(검은 구멍처럼 안 보이게)
	pd.albedo_color = Color(0.1, 0.1, 0.095, 0.45)
	pd.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pd.roughness = 0.03
	pd.metallic_specular = 0.8
	_mats["puddle"] = pd
	var g := StandardMaterial3D.new()                                                       # 먼지 낀 網入り 유리
	g.albedo_color = Color(0.28, 0.3, 0.28, 0.6)
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.roughness = 0.25
	_mats["glass"] = g
	var s := StandardMaterial3D.new()                                                       # 판 틈으로 새는 흐린 바깥빛
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.albedo_color = Color(0.55, 0.6, 0.66)
	_mats["slit"] = s
	_tube_mat = StandardMaterial3D.new()
	_tube_mat.albedo_color = Color(0.85, 0.87, 0.86)
	_tube_mat.emission_enabled = true
	_tube_mat.emission = Color(0.85, 0.95, 1.0)
	_tube_mat.emission_energy_multiplier = 0.0
	_mats["tube"] = _tube_mat
	var dmp := StandardMaterial3D.new()                                                     # 벽 밑 습기 띠(위로 갈수록 옅음)
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(0.05, 0.045, 0.04, 0.55)); gr.set_color(1, Color(0.05, 0.045, 0.04, 0.0))
	gt.gradient = gr; gt.fill_from = Vector2(0, 1); gt.fill_to = Vector2(0, 0); gt.width = 4; gt.height = 64
	dmp.albedo_texture = gt
	dmp.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmp.roughness = 0.6
	_mats["damp"] = dmp
	var stn := StandardMaterial3D.new()                                                     # 창 밑 물때 줄
	var gt2 := GradientTexture2D.new()
	var gr2 := Gradient.new()
	gr2.set_color(0, Color(0.12, 0.1, 0.07, 0.0)); gr2.set_color(1, Color(0.12, 0.1, 0.07, 0.45))
	gr2.add_point(0.5, Color(0.12, 0.1, 0.07, 0.4))
	gt2.gradient = gr2; gt2.fill_from = Vector2(0, 1); gt2.fill_to = Vector2(0, 0); gt2.width = 4; gt2.height = 64
	stn.albedo_texture = gt2
	stn.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stn.roughness = 0.9
	_mats["stain"] = stn


# ------------------------------------------------------------------ 도형 기본
func _s(key: String) -> SurfaceTool:
	if not _st.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[key] = st
	return _st[key]


## 네 꼭짓점(로컬) 면. n = 앞 방향. 감기 순서는 알아서 맞춤. uv 는 m 단위.
func _quad(key: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col := false) -> void:
	var p := [a, b, c, d]
	var w := a.distance_to(b)
	var h := a.distance_to(d)
	var uv := [Vector2(0, h), Vector2(w, h), Vector2(w, 0), Vector2(0, 0)]
	if (b - a).cross(c - a).dot(n) > 0.0:          # Godot 앞면 = 시계 방향
		p = [a, d, c, b]
		uv = [uv[0], uv[3], uv[2], uv[1]]
	var st := _s(key)
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.set_uv(uv[i])
		st.add_vertex(p[i])
	if col:
		_col_faces.append_array([p[0], p[1], p[2], p[0], p[2], p[3]])


## 방향 있는 상자: t = 가운데·축, sz = 크기
func _cube(key: String, t: Transform3D, sz: Vector3, col := false, skip_bottom := false) -> void:
	var hx := sz * 0.5
	var c := func(x: float, y: float, z: float) -> Vector3: return t * Vector3(x * hx.x, y * hx.y, z * hx.z)
	var bx := t.basis.x.normalized()
	var by := t.basis.y.normalized()
	var bz := t.basis.z.normalized()
	_quad(key, c.call(-1, 1, 1), c.call(1, 1, 1), c.call(1, 1, -1), c.call(-1, 1, -1), by)
	if not skip_bottom: _quad(key, c.call(-1, -1, -1), c.call(1, -1, -1), c.call(1, -1, 1), c.call(-1, -1, 1), -by)
	_quad(key, c.call(-1, -1, 1), c.call(1, -1, 1), c.call(1, 1, 1), c.call(-1, 1, 1), bz)
	_quad(key, c.call(1, -1, -1), c.call(-1, -1, -1), c.call(-1, 1, -1), c.call(1, 1, -1), -bz)
	_quad(key, c.call(1, -1, 1), c.call(1, -1, -1), c.call(1, 1, -1), c.call(1, 1, 1), bx)
	_quad(key, c.call(-1, -1, -1), c.call(-1, -1, 1), c.call(-1, 1, 1), c.call(-1, 1, -1), -bx)
	if col: _boxes.append([t, sz])


## 지도 축 상자(x0..x1, y0..y1, 높이 h0..h1)
func _mbox(key: String, x0: float, y0: float, x1: float, y1: float, h0: float, h1: float, col := false) -> void:
	var cen := M((x0 + x1) * 0.5, (y0 + y1) * 0.5, (h0 + h1) * 0.5)
	_cube(key, Transform3D(Basis(), cen), Vector3(absf(y1 - y0), absf(h1 - h0), absf(x1 - x0)), col)


## 원기둥(로컬 a → b, 반지름 r)
func _cyl(key: String, a: Vector3, b: Vector3, r: float, seg := 10, caps := true) -> void:
	var ax := (b - a).normalized()
	var up := Vector3.UP if absf(ax.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var u := ax.cross(up).normalized()
	var v := ax.cross(u).normalized()
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var d0 := (u * cos(a0) + v * sin(a0))
		var d1 := (u * cos(a1) + v * sin(a1))
		var st := _s(key)
		var pts := [a + d0 * r, a + d1 * r, b + d1 * r, b + d0 * r]
		var ns := [d0, d1, d1, d0]
		var ord := [0, 1, 2, 0, 2, 3]
		if (pts[1] - pts[0]).cross(pts[2] - pts[0]).dot((d0 + d1) * 0.5) > 0.0:
			ord = [0, 2, 1, 0, 3, 2]
		for k: int in ord:
			st.set_normal(ns[k]); st.set_uv(Vector2(float(i) / seg, 0.0 if k < 2 else 1.0)); st.add_vertex(pts[k])
		if caps:
			for e in [[a, -ax], [b, ax]]:
				var o: Vector3 = e[0]
				var nn: Vector3 = e[1]
				var tri := [o, o + d0 * r, o + d1 * r]
				if (tri[1] - tri[0]).cross(tri[2] - tri[0]).dot(nn) > 0.0: tri = [o, o + d1 * r, o + d0 * r]
				for q: Vector3 in tri:
					st.set_normal(nn); st.set_uv(Vector2.ZERO); st.add_vertex(q)


## 벽 면: 지도 (ax,ay)→(bx,by), 높이 h0..h1, 안쪽 법선 n(로컬), 구멍 [[s0,s1,t0,t1], ...](s = a 에서 m, t = 높이)
func _wall(key: String, ax: float, ay: float, bx: float, by: float, h0: float, h1: float, n: Vector3, holes: Array = [], col := true) -> void:
	var a := M(ax, ay, 0.0)
	var b := M(bx, by, 0.0)
	var L := a.distance_to(b)
	var dir := (b - a) / L
	var ss := [0.0, L]
	var ts := [h0, h1]
	for hh: Array in holes:
		ss.append_array([clampf(float(hh[0]), 0.0, L), clampf(float(hh[1]), 0.0, L)])
		ts.append_array([clampf(float(hh[2]), h0, h1), clampf(float(hh[3]), h0, h1)])
	ss.sort(); ts.sort()
	for i in ss.size() - 1:
		var s0: float = ss[i]
		var s1: float = ss[i + 1]
		if s1 - s0 < 0.001: continue
		for j in ts.size() - 1:
			var t0: float = ts[j]
			var t1: float = ts[j + 1]
			if t1 - t0 < 0.001: continue
			var sm := (s0 + s1) * 0.5
			var tm := (t0 + t1) * 0.5
			var inside := false
			for hh: Array in holes:
				if sm > float(hh[0]) and sm < float(hh[1]) and tm > float(hh[2]) and tm < float(hh[3]): inside = true
			if inside: continue
			_quad(key, a + dir * s0 + Vector3.UP * t0, a + dir * s1 + Vector3.UP * t0, a + dir * s1 + Vector3.UP * t1, a + dir * s0 + Vector3.UP * t1, n, col)


## 수평 면(지도 사각형, 높이 h, 법선 위/아래)
func _flat(key: String, x0: float, y0: float, x1: float, y1: float, h: float, up: bool, col := false) -> void:
	_quad(key, M(x0, y0, h), M(x1, y0, h), M(x1, y1, h), M(x0, y1, h), Vector3.UP if up else Vector3.DOWN, col)


## 문·창 구멍의 측면(벽 두께 th, 법선 = 구멍 안쪽)
func _reveal(key: String, along_x: bool, at: float, c0: float, c1: float, h0: float, h1: float, th: float) -> void:
	# along_x: 벽이 지도 x 방향(구멍 폭 = x 범위 c0..c1, 벽 y = at..at+th). 아니면 벽이 y 방향(폭 = y 범위, 벽 x = at..at+th)
	if along_x:
		_quad(key, M(c0, at, h0), M(c0, at + th, h0), M(c0, at + th, h1), M(c0, at, h1), (M(1, 0, 0) - M(0, 0, 0)))
		_quad(key, M(c1, at, h0), M(c1, at + th, h0), M(c1, at + th, h1), M(c1, at, h1), (M(-1, 0, 0) - M(0, 0, 0)))
		_quad(key, M(c0, at, h1), M(c1, at, h1), M(c1, at + th, h1), M(c0, at + th, h1), Vector3.DOWN)
		if h0 > 0.01: _quad(key, M(c0, at, h0), M(c1, at, h0), M(c1, at + th, h0), M(c0, at + th, h0), Vector3.UP)
	else:
		_quad(key, M(at, c0, h0), M(at + th, c0, h0), M(at + th, c0, h1), M(at, c0, h1), (M(0, 1, 0) - M(0, 0, 0)))
		_quad(key, M(at, c1, h0), M(at + th, c1, h0), M(at + th, c1, h1), M(at, c1, h1), (M(0, -1, 0) - M(0, 0, 0)))
		_quad(key, M(at, c0, h1), M(at, c1, h1), M(at + th, c1, h1), M(at + th, c0, h1), Vector3.DOWN)
		if h0 > 0.01: _quad(key, M(at, c0, h0), M(at, c1, h0), M(at + th, c1, h0), M(at + th, c0, h0), Vector3.UP)


func _dirx() -> Vector3: return M(1, 0, 0) - M(0, 0, 0)          # 지도 동쪽(+x) = 로컬 +Z
func _diry() -> Vector3: return M(0, 1, 0) - M(0, 0, 0)          # 지도 북쪽(+y) = 로컬 +X


# ------------------------------------------------------------------ 방 껍데기
const WIN_H0 := 0.75     # 띠창 창턱(바깥 뒤뜰 땅 + 0.35)
const WIN_H1 := 2.75
const WIN := [[187.4, 188.0], [189.9, 190.7], [195.4, 197.0], [197.6, 199.2], [199.9, 201.5], [202.1, 203.4]]   # 띠창 칸(지도 x). 199.9~201.5 = SD_window
const CELLAR := [188.15, 189.75, 1.95]   # SD_cellar 굴 입구 x 범위·높이
const EDOOR := [58.55, 59.45, 2.0]       # 配管通路 문(동쪽 벽, y 범위·높이)


func _shell() -> void:
	_flat("floor", X0, Y0, X1, Y1, 0.0, true, true)
	_flat("ceil", X0, Y0, X1, Y1, H, false)
	var holes_n: Array = []
	for w: Array in WIN: holes_n.append([float(w[0]) - X0, float(w[1]) - X0, WIN_H0, WIN_H1])
	holes_n.append([float(CELLAR[0]) - X0, float(CELLAR[1]) - X0, 0.0, float(CELLAR[2])])
	# 북쪽 벽(띠창): 계단실 뒤도 이어짐(계단실 안은 안 보이지만 껍데기는 막음)
	_wall("wall", X0, Y1, X1, Y1, 0.0, H, -_diry(), holes_n)
	_wall("wall", X0, Y0, X1, Y0, 0.0, H, _diry())
	_wall("wall", X0, Y0, X0, Y1, 0.0, H, _dirx())
	_wall("wall", X1, Y0, X1, Y1, 0.0, H, -_dirx(), [[float(EDOOR[0]) - Y0, float(EDOOR[1]) - Y0, 0.0, float(EDOOR[2])]])
	# 허리벽 칠(바닥 ~ 1.2 m, 벽보다 3 mm 안쪽) — 창 아래·문 옆은 구멍대로
	var k := 0.003
	var hn: Array = []
	for w: Array in WIN: hn.append([float(w[0]) - X0, float(w[1]) - X0, WIN_H0, WIN_H1])
	hn.append([float(CELLAR[0]) - X0, float(CELLAR[1]) - X0, 0.0, float(CELLAR[2])])
	_wall("koshi", X0, Y1 - k, X1, Y1 - k, 0.0, 1.2, -_diry(), hn, false)
	_wall("koshi", X0, Y0 + k, X1, Y0 + k, 0.0, 1.2, _diry(), [], false)
	_wall("koshi", X0 + k, Y0, X0 + k, Y1, 0.0, 1.2, _dirx(), [], false)
	_wall("koshi", X1 - k, Y0, X1 - k, Y1, 0.0, 1.2, -_dirx(), [[float(EDOOR[0]) - Y0, float(EDOOR[1]) - Y0, 0.0, float(EDOOR[2])]], false)
	# 허리벽 윗선(칠 경계 띠 2 cm)
	for e: Array in [[X0, Y0 + 0.004, X1, Y0 + 0.004, _diry()], [X0 + 0.004, Y0, X0 + 0.004, Y1, _dirx()], [X1 - 0.004, Y0, X1 - 0.004, Y1, -_dirx()]]:
		_wall("frame", float(e[0]), float(e[1]), float(e[2]), float(e[3]), 1.19, 1.21, e[4] as Vector3, [], false)
	# 벽 밑 습기 띠(0.5 m)
	for e: Array in [[X0, Y0 + 0.006, X1, Y0 + 0.006, _diry()], [X0 + 0.006, Y0, X0 + 0.006, Y1, _dirx()], [X1 - 0.006, Y0, X1 - 0.006, Y1, -_dirx()],
			[X0, Y1 - 0.006, X1, Y1 - 0.006, -_diry()]]:
		_wall("damp", float(e[0]), float(e[1]), float(e[2]), float(e[3]), 0.0, 0.5, e[4] as Vector3, [], false)
	# 벽 기둥(보 끝) — 남북 벽에 붙은 기둥
	for x: float in [190.4, 195.2, 199.6]:
		_mbox("wall", x - 0.25, Y0, x + 0.25, Y0 + 0.22, 0.0, H, true)
		if x > SX1 or x < SX0:
			_mbox("wall", x - 0.25, Y1 - 0.22, x + 0.25, Y1, 0.0, H, true)
	# 걸레받이 아래 줄눈 한 줄(바닥과 벽 사이 어두운 선)
	_wall("black", X0, Y0 + 0.008, X1, Y0 + 0.008, 0.0, 0.012, _diry(), [], false)


func _stairwell() -> void:
	var th := 0.2
	# 계단실 벽(바깥 면 = 보일러실 쪽). 동쪽 벽에 철문
	var dy0 := DOOR.y - 0.45
	var dy1 := DOOR.y + 0.45
	var dh := 2.0
	_wall("wall", SX1, SY0, SX1, Y1, 0.0, H, _dirx(), [[dy0 - SY0, dy1 - SY0, 0.0, dh]])
	_wall("wall", SX0, SY0, SX0, Y1, 0.0, H, -_dirx())
	_wall("wall", SX0, SY0, SX1, SY0, 0.0, H, -_diry())
	var k := 0.003
	_wall("koshi", SX1 + k, SY0, SX1 + k, Y1, 0.0, 1.2, _dirx(), [[dy0 - SY0, dy1 - SY0, 0.0, dh]], false)
	_wall("koshi", SX0 - k, SY0, SX0 - k, Y1, 0.0, 1.2, -_dirx(), [], false)
	_wall("koshi", SX0, SY0 - k, SX1, SY0 - k, 0.0, 1.2, -_diry(), [], false)
	_wall("damp", SX1 + 0.006, SY0, SX1 + 0.006, Y1, 0.0, 0.5, _dirx(), [[dy0 - SY0, dy1 - SY0, 0.0, dh]], false)
	_wall("damp", SX0, SY0 - 0.006, SX1, SY0 - 0.006, 0.0, 0.5, -_diry(), [], false)
	_reveal("wall", false, SX1 - th, dy0, dy1, 0.0, dh, th)
	# 문틀(쇠, 5 cm) + 닫힌 철문(안쪽 면, 문틀보다 3 cm 들어감)
	var fx := SX1
	_mbox("frame", fx - 0.02, dy0 - 0.05, fx + 0.03, dy0, 0.0, dh + 0.05)
	_mbox("frame", fx - 0.02, dy1, fx + 0.03, dy1 + 0.05, 0.0, dh + 0.05)
	_mbox("frame", fx - 0.02, dy0 - 0.05, fx + 0.03, dy1 + 0.05, dh, dh + 0.05)
	_mbox("steel", fx - 0.09, dy0 + 0.004, fx - 0.04, dy1 - 0.004, 0.006, dh - 0.004, true)
	# 문 안쪽 면 보강 띠(가로 3줄)·경첩(북쪽)·레버 손잡이(남쪽)·문 밑 녹
	for h: float in [0.35, 1.0, 1.65]:
		_mbox("steel", fx - 0.04, dy0 + 0.06, fx - 0.025, dy1 - 0.06, h - 0.03, h + 0.03)
	for h: float in [0.25, 1.75]:
		_cyl("frame", M(fx - 0.02, dy1 - 0.01, h - 0.07), M(fx - 0.02, dy1 - 0.01, h + 0.07), 0.018, 8)
	var lh := M(fx - 0.025, dy0 + 0.1, 1.0)
	_cyl("frame", lh, lh + _dirx() * 0.06, 0.012, 8)
	_cyl("frame", lh + _dirx() * 0.06, lh + _dirx() * 0.06 + _diry() * 0.13, 0.011, 8)
	_mbox("frame", fx - 0.03, dy0 + 0.07, fx - 0.024, dy0 + 0.13, 0.9, 1.1)
	_mbox("rust", fx - 0.038, dy0 + 0.01, fx - 0.036, dy1 - 0.01, 0.006, 0.12)
	# 문 둘레 틈(계단실 쪽 희미한 빛) — 아래 틈만 조금
	_mbox("slit", fx - 0.06, dy0 + 0.02, fx - 0.055, dy1 - 0.02, 0.0, 0.006)
	# 계단실 안(문 뒤 바닥) 막음
	_flat("black", SX0, SY0, SX1 - th, Y1, 0.0, true)


func _windows() -> void:
	var th := 0.2
	for w: Array in WIN:
		var a: float = w[0]
		var b: float = w[1]
		_reveal("wall", true, Y1, a, b, WIN_H0, WIN_H1, th)
		# 창턱(안쪽 콘크리트 턱 위 물 자국)
		_mbox("wall", a - 0.05, Y1 - 0.06, b + 0.05, Y1, WIN_H0 - 0.04, WIN_H0)
		# 쇠 새시: 틀 + 가운데 세로살 + 가로살
		var y := Y1 + 0.06
		_mbox("frame", a, y, b, y + 0.05, WIN_H0, WIN_H0 + 0.04)
		_mbox("frame", a, y, b, y + 0.05, WIN_H1 - 0.04, WIN_H1)
		_mbox("frame", a, y, a + 0.04, y + 0.05, WIN_H0, WIN_H1)
		_mbox("frame", b - 0.04, y, b, y + 0.05, WIN_H0, WIN_H1)
		var mid := (a + b) * 0.5
		_mbox("frame", mid - 0.02, y, mid + 0.02, y + 0.05, WIN_H0, WIN_H1)
		_mbox("frame", a, y, b, y + 0.05, 1.72, 1.75)
		var sd := absf(a - 199.9) < 0.01
		# 유리(먼지)
		if not sd:
			_quad("glass", M(a, y + 0.025, WIN_H0), M(b, y + 0.025, WIN_H0), M(b, y + 0.025, WIN_H1), M(a, y + 0.025, WIN_H1), -_diry())
		else:      # SD_window: 아래 한 칸 유리 깨짐(남은 조각만)
			_quad("glass", M(a, y + 0.025, 1.75), M(b, y + 0.025, 1.75), M(b, y + 0.025, WIN_H1), M(a, y + 0.025, WIN_H1), -_diry())
			_quad("glass", M(mid, y + 0.025, WIN_H0), M(b, y + 0.025, WIN_H0), M(b, y + 0.025, 1.4), M(mid + 0.2, y + 0.025, 1.72), -_diry())
		# 바깥 합판(가로 판 3장, 틈 1~2 cm 로 빛)
		var oy := Y1 + th + 0.02
		_quad("slit", M(a, oy + 0.03, WIN_H0), M(b, oy + 0.03, WIN_H0), M(b, oy + 0.03, WIN_H1), M(a, oy + 0.03, WIN_H1), -_diry())
		var hh := WIN_H0
		var boards := 3
		for i in boards:
			var top := WIN_H0 + (WIN_H1 - WIN_H0) * float(i + 1) / boards - _rng.randf_range(0.008, 0.02)
			if sd and i == 0:          # SD_window: 아래 판이 빠져 비스듬히 기대 있음(틈 = 드나드는 자리)
				var t := Transform3D(Basis(_dirx().normalized(), deg_to_rad(-14.0)), M(mid, oy + 0.12, (hh + top) * 0.5 - 0.06))
				_cube("ply", t, Vector3(0.012, top - hh, b - a + 0.1))
			else:
				_mbox("ply", a - 0.05, oy, b + 0.05, oy + 0.012, hh, top)
			hh = top + _rng.randf_range(0.008, 0.018)
		# 창 밑 물때 줄 몇 가닥
		for i in 3:
			var sx := _rng.randf_range(a + 0.1, b - 0.15)
			var sw := _rng.randf_range(0.05, 0.18)
			_quad("stain", M(sx, Y1 - 0.007, WIN_H0 - _rng.randf_range(0.5, 0.75)), M(sx + sw, Y1 - 0.007, WIN_H0 - 0.6), M(sx + sw, Y1 - 0.007, WIN_H0 - 0.04), M(sx, Y1 - 0.007, WIN_H0 - 0.04), -_diry())


func _cellar_hole() -> void:
	var a: float = CELLAR[0]
	var b: float = CELLAR[1]
	var h: float = CELLAR[2]
	_reveal("wall", true, Y1, a, b, 0.0, h, 0.2)
	# 구멍 안: 어둠으로 이어지는 흙·콘크리트 굴(2 m 들어가다 꺾임)
	_mbox("black", a - 0.2, Y1 + 2.4, b + 0.2, Y1 + 2.5, 0.0, h)
	_wall("floor", a, Y1 + 0.2, a, Y1 + 2.4, 0.0, h, _dirx(), [], false)
	_wall("floor", b, Y1 + 0.2, b, Y1 + 2.4, 0.0, h, -_dirx(), [], false)
	_flat("floor", a, Y1 + 0.2, b, Y1 + 2.4, 0.0, true)
	_flat("ceil", a, Y1 + 0.2, b, Y1 + 2.4, h, false)
	# 녹슨 쇠창살 문(살 9개, 가로 두 줄) + 자물쇠 걸쇠, 살짝 열린 채
	var hy := Y1 - 0.04
	var g := Transform3D(Basis(Vector3.UP, deg_to_rad(10.0)), M(a, hy, 0.0))
	var w := b - a - 0.04
	for i in 9:
		var s := 0.06 + i * (w - 0.12) / 8.0
		_cyl("rust", g * Vector3(0, 0.03, s), g * Vector3(0, h - 0.08, s), 0.011, 6, false)
	for hh: float in [0.15, h * 0.5, h - 0.12]:
		_cube("rust", g * Transform3D(Basis(), Vector3(0, hh, w * 0.5)), Vector3(0.012, 0.04, w))
	_mbox("rust", b - 0.03, Y1 - 0.06, b + 0.05, Y1 - 0.02, 1.0, 1.12)


func _east_door() -> void:
	var y0: float = EDOOR[0]
	var y1: float = EDOOR[1]
	var dh: float = EDOOR[2]
	_reveal("wall", false, X1, y0, y1, 0.0, dh, 0.2)
	_mbox("steel", X1 + 0.06, y0, X1 + 0.11, y1, 0.0, dh, true)
	_mbox("frame", X1 - 0.03, y0 - 0.05, X1 + 0.02, y0, 0.0, dh + 0.05)
	_mbox("frame", X1 - 0.03, y1, X1 + 0.02, y1 + 0.05, 0.0, dh + 0.05)
	_mbox("frame", X1 - 0.03, y0 - 0.05, X1 + 0.02, y1 + 0.05, dh, dh + 0.05)
	_mbox("frame", X1 + 0.02, y0 + 0.06, X1 + 0.06, y0 + 0.16, 0.95, 1.05)


func _ceiling_bits() -> void:
	# 큰 보(남북으로 걸침) + 작은 보
	for x: float in [190.4, 195.2, 199.6]:
		_mbox("ceil", x - 0.2, Y0, x + 0.2, Y1, H - 0.55, H)
	# 형광등 기구(逆富士 1등용, 1.25 m, 지도 x 방향). 선반 위 하나만 관이 남음
	for f: Array in [[197.6, 60.0, true], [197.6, 55.6, false], [201.8, 55.6, false], [201.8, 60.0, false], [188.3, 55.4, false], [192.8, 55.4, false]]:
		var x: float = f[0]
		var y: float = f[1]
		var hz := H - 0.06
		_mbox("fixture", x - 0.62, y - 0.075, x + 0.62, y + 0.075, hz, H - 0.005)
		_mbox("fixture", x - 0.6, y - 0.03, x + 0.6, y + 0.03, hz - 0.03, hz)
		_mbox("frame", x - 0.64, y - 0.03, x - 0.6, y + 0.03, hz - 0.05, hz)
		_mbox("frame", x + 0.6, y - 0.03, x + 0.64, y + 0.03, hz - 0.05, hz)
		if bool(f[2]):
			_cyl("tube", M(x - 0.6, y, hz - 0.07), M(x + 0.6, y, hz - 0.07), 0.016, 10)
	# 전선관: 스위치(계단실 동쪽 벽) → 위로 → 천장 따라 동쪽 → 형광등 줄
	var sw := M(SX1 + 0.03, DOOR.y - 0.75, 1.25)
	_cyl("pipe", sw + Vector3.UP * 0.08, M(SX1 + 0.03, DOOR.y - 0.75, H - 0.03), 0.011, 6)
	_cyl("pipe", M(SX1 + 0.03, DOOR.y - 0.75, H - 0.03), M(197.0, DOOR.y - 0.75, H - 0.03), 0.011, 6)
	_cyl("pipe", M(197.0, 55.6, H - 0.03), M(197.0, 60.0, H - 0.03), 0.011, 6)


func _boiler() -> void:
	# 炉筒煙管 보일러(가로 원통, 지름 1.7, 길이 3.0) — 콘크리트 받침 위, 축 = 지도 x. 표 상자 x 187~190.5, y 58.5~61.5
	_mbox("wall", 187.1, 58.7, 190.3, 61.3, 0.0, 0.32, true)
	var c0 := M(187.3, 60.0, 1.22)
	var c1 := M(190.1, 60.0, 1.22)
	_cyl("boiler", c0, c1, 0.85, 20)
	_boxes.append([Transform3D(Basis(), (c0 + c1) * 0.5), Vector3(1.7, 1.8, 2.9)])
	# 띠(보온 판 이음매)
	for x: float in [187.9, 188.6, 189.3, 189.95]:
		_cyl("frame", M(x - 0.015, 60.0, 1.22), M(x + 0.015, 60.0, 1.22), 0.86, 20, false)
	# 앞(동쪽 = 계단실 쪽은 좁으니 앞판은 서쪽): 버너 상자 + 맨홀 뚜껑
	_mbox("boiler", 186.75, 59.55, 187.3, 60.45, 0.7, 1.5)
	_cyl("frame", M(186.75, 60.0, 1.1), M(186.6, 60.0, 1.1), 0.14, 12)
	_cyl("steel", M(188.0, 60.0, 2.05), M(188.0, 60.0, 2.2), 0.22, 12)
	# 연도(煙道): 뒤 위에서 천장으로
	_cyl("rust", M(189.6, 60.0, 2.0), M(189.6, 60.0, H - 0.4), 0.22, 14, false)
	_mbox("rust", 189.3, 59.7, 191.0, 60.3, H - 0.62, H - 0.1)
	# 안전밸브·압력계·수면계
	_cyl("frame", M(188.8, 60.0, 2.05), M(188.8, 60.0, 2.45), 0.05, 8)
	_cyl("red", M(188.8, 60.0, 2.45), M(188.8, 60.0, 2.5), 0.07, 10)
	_cyl("frame", M(187.25, 59.4, 1.75), M(187.25, 59.4, 1.95), 0.012, 6)
	_cyl("white", M(187.22, 59.4, 2.05), M(187.12, 59.4, 2.05), 0.075, 14)
	_cyl("frame", M(187.25, 60.6, 1.2), M(187.25, 60.6, 1.75), 0.03, 8)
	# 기름 서비스 탱크(서쪽 벽) + 防油堤 턱
	_mbox("wall", 186.15, 54.1, 187.6, 55.6, 0.0, 0.18, true)
	_cyl("boiler", M(186.85, 54.85, 0.5), M(186.85, 54.85, 1.55), 0.42, 16)
	for p: Vector2 in [Vector2(186.55, 54.55), Vector2(187.15, 54.55), Vector2(186.55, 55.15), Vector2(187.15, 55.15)]:
		_cyl("frame", M(p.x, p.y, 0.18), M(p.x, p.y, 0.5), 0.025, 6)
	_boxes.append([Transform3D(Basis(), M(186.85, 54.85, 0.8)), Vector3(0.9, 1.6, 0.9)])
	# 급수 펌프 둘(모터 + 받침)
	for y: float in [57.4, 58.1]:
		_mbox("wall", 187.6, y - 0.25, 188.6, y + 0.25, 0.0, 0.15, true)
		_cyl("pipe", M(187.75, y, 0.35), M(188.35, y, 0.35), 0.15, 12)
		_cyl("boiler", M(188.35, y, 0.35), M(188.5, y, 0.35), 0.11, 12)
	# 제어반(남쪽 벽)
	_mbox("panel", 188.0, Y0 + 0.02, 189.3, Y0 + 0.42, 0.0, 1.9, true)
	_mbox("frame", 188.62, Y0 + 0.42, 188.68, Y0 + 0.44, 0.2, 1.75)
	for i in 4:
		_cyl("white", M(188.25 + i * 0.25, Y0 + 0.42, 1.45), M(188.25 + i * 0.25, Y0 + 0.45, 1.45), 0.045, 12)
	_mbox("red", 188.2, Y0 + 0.42, 188.3, Y0 + 0.44, 1.15, 1.2)


func _pipes() -> void:
	# 보온 감싼 관 두 줄: 보일러 위 → 천장 밑 2.75 → 남쪽 통로 위로 동쪽 → 동쪽 벽(配管通路)
	var hz := 2.72
	for e: Array in [[56.2, 0.09], [55.8, 0.07]]:
		var y: float = e[0]
		var r: float = e[1]
		_cyl("lag", M(188.3, 60.0, 2.05), M(188.3, 60.0, hz), r, 12)
		_cyl("lag", M(188.3, 60.0, hz), M(188.3, y, hz), r, 12)
		_cyl("lag", M(188.3, y, hz), M(X1, y, hz), r, 12)
		# 행거(천장에서 매단 둥근 띠) 2.4 m 마다
		var x := 189.5
		while x < X1 - 0.3:
			_cyl("frame", M(x, y, hz + r), M(x, y, H - 0.55 if absf(x - 190.4) < 0.25 or absf(x - 195.2) < 0.25 or absf(x - 199.6) < 0.25 else H), 0.008, 4, false)
			_cyl("frame", M(x - 0.015, y, hz), M(x + 0.015, y, hz), r + 0.01, 10, false)
			x += 2.4
	# 밸브 핸들(빨강) 하나
	_cyl("frame", M(193.5, 56.2, 2.72), M(193.5, 56.2, 2.5), 0.02, 6)
	_cyl("red", M(193.5, 56.2, 2.5), M(193.5, 56.2, 2.48), 0.11, 14)
	# 남쪽 벽 따라 낮은 배수관(녹)
	_cyl("rust", M(X0 + 0.3, Y0 + 0.12, 0.25), M(X1 - 0.3, Y0 + 0.12, 0.25), 0.045, 8)
	for x: float in [188.0, 192.0, 196.0, 200.0]:
		_mbox("rust", x - 0.02, Y0, x + 0.02, Y0 + 0.17, 0.2, 0.3)


# ------------------------------------------------------------------ 창고(동쪽)
func _shelf_unit(x0: float, y0: float, y1: float, face_west: bool) -> void:
	# スチール棚(앵글 4단, 깊이 0.45, 높이 1.8). 지도 y 방향으로 길게
	var d := 0.45
	var xa := x0
	var xb := x0 + d
	for y: float in [y0 + 0.02, y1 - 0.02]:
		for x: float in [xa + 0.02, xb - 0.02]:
			_mbox("shelf", x - 0.02, y - 0.02, x + 0.02, y + 0.02, 0.0, 1.8)
	for h: float in [0.08, 0.6, 1.1, 1.6]:
		_mbox("shelf", xa, y0, xb, y1, h, h + 0.025)
	# 뒤판 대각 보강(X)
	var bx := xb - 0.01 if face_west else xa + 0.01
	var t := Transform3D(Basis(_dirx().normalized(), atan2(1.7, y1 - y0)), M(bx, (y0 + y1) * 0.5, 0.9))
	_cube("shelf", t, Vector3(sqrt(1.7 * 1.7 + (y1 - y0) * (y1 - y0)), 0.02, 0.006))
	t = Transform3D(Basis(_dirx().normalized(), -atan2(1.7, y1 - y0)), M(bx, (y0 + y1) * 0.5, 0.9))
	_cube("shelf", t, Vector3(sqrt(1.7 * 1.7 + (y1 - y0) * (y1 - y0)), 0.02, 0.006))
	_boxes.append([Transform3D(Basis(), M((xa + xb) * 0.5, (y0 + y1) * 0.5, 0.9)), Vector3(absf(y1 - y0), 1.8, d)])


## 판 위에 상자들(지도 x 범위 xa..xb = 깊이, y 범위 = 길이), 몇 개는 이름표
func _fill_shelf(xa: float, xb: float, y0: float, y1: float, h: float, hmax: float, labels: Array) -> void:
	var y := y0 + 0.03
	while y < y1 - 0.15:
		var kind := _rng.randi() % 6
		var lw := 0.0
		if kind <= 2:            # 종이 상자(가끔 뚜껑 열림·주저앉음)
			var w := _rng.randf_range(0.28, 0.48)
			var hh := minf(_rng.randf_range(0.2, 0.36), hmax - 0.03)
			var dd := minf(_rng.randf_range(0.3, 0.42), xb - xa - 0.02)
			if y + w > y1 - 0.02: break
			var cx := xa + 0.02 + dd * 0.5 + _rng.randf_range(0.0, xb - xa - dd - 0.03)
			var t := Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.06, 0.06)), M(cx, y + w * 0.5, h + hh * 0.5))
			_cube("card", t, Vector3(w, hh, dd))
			# 테이프 줄
			_cube("white", t * Transform3D(Basis(), Vector3(0, hh * 0.5 + 0.001, 0)), Vector3(0.05, 0.002, dd + 0.002))
			if labels.size() > 0 and _rng.randf() < 0.6:
				_label(String(labels.pop_front()), t * Vector3(0, 0, 0), t.basis, hh, dd)
			lw = w
		elif kind == 3:          # 一斗缶 / 페인트 깡통
			var r := 0.11
			_cyl("steel", M(xa + 0.22, y + r, h), M(xa + 0.22, y + r, h + minf(0.32, hmax - 0.03)), r, 12)
			lw = r * 2.0
		elif kind == 4:          # 묶은 종이·서류 다발
			var w2 := 0.32
			_mbox("white", xa + 0.06, y, xa + 0.36, y + w2, h, h + _rng.randf_range(0.08, 0.16))
			lw = w2
		else:                    # 말아 둔 포스터·현수막 통
			_cyl("cloth", M(xa + 0.05, y + 0.06, h + 0.06), M(xb - 0.03, y + 0.06, h + 0.06), 0.055, 8)
			_cyl("card", M(xa + 0.05, y + 0.18, h + 0.05), M(xb - 0.03, y + 0.18, h + 0.05), 0.045, 8)
			lw = 0.24
		y += lw + _rng.randf_range(0.02, 0.08)


func _label(text: String, at: Vector3, b: Basis, hh: float, dd: float) -> void:
	# 상자 서쪽(통로 쪽) 면에 매직 글씨
	var nrm := -_dirx().normalized()
	var lb := Label3D.new()
	lb.text = text
	if ResourceLoader.exists(FONT): lb.font = load(FONT)
	lb.font_size = 48
	lb.pixel_size = 0.0011
	lb.modulate = Color(0.1, 0.1, 0.12, 0.9)
	lb.outline_size = 0
	lb.shaded = true
	lb.double_sided = false
	lb.transform = Transform3D(Basis.looking_at(-nrm, Vector3.UP), at + nrm * (dd * 0.5 + 0.002) + Vector3.UP * hh * 0.1)
	add_child(lb)


func _storage() -> void:
	# 선반 줄 A(창고 가운데, 서쪽 = 통로를 봄) — 세키네가 뒤지는 선반. 아래 칸이 상자 가득
	var sa := 197.95
	_shelf_unit(sa, 58.75, 59.95, true)
	_shelf_unit(sa, 59.95, 61.15, true)
	_fill_shelf(sa, sa + 0.45, 58.75, 61.15, 0.105, 0.48, ["文化祭", "体育祭 備品"])
	_fill_shelf(sa, sa + 0.45, 58.75, 61.15, 0.625, 0.45, ["卒業式", "放送部"])
	_fill_shelf(sa, sa + 0.45, 58.75, 61.15, 1.125, 0.45, ["暗幕"])
	_fill_shelf(sa, sa + 0.45, 58.75, 61.15, 1.625, 0.4, [])
	# 선반 앞 바닥에 내려 둔 상자 하나(뒤진 흔적)
	_cube("card", Transform3D(Basis(Vector3.UP, 0.2), M(sa - 0.35, 60.85, 0.15)), Vector3(0.42, 0.3, 0.34))
	# 선반 줄 B(동쪽, 줄 A 와 평행) + C(남쪽 벽)
	_shelf_unit(200.6, 57.3, 58.5, false)
	_shelf_unit(200.6, 58.5, 59.7, false)
	_shelf_unit(200.6, 59.7, 60.9, false)
	_fill_shelf(200.6, 201.05, 57.3, 60.9, 0.105, 0.48, ["演劇部"])
	_fill_shelf(200.6, 201.05, 57.3, 60.9, 0.625, 0.45, ["理科 器具"])
	_fill_shelf(200.6, 201.05, 57.3, 60.9, 1.125, 0.45, [])
	_fill_shelf(200.6, 201.05, 57.3, 60.9, 1.625, 0.4, [])
	# 학교 의자·책상 더미(남동쪽)
	for i in 4:
		for j in 2:
			_desk(200.2 + i * 0.7, 54.0 + j * 0.75, _rng.randf_range(-0.1, 0.1), j == 0 and i % 2 == 0)
	# 접는 긴 책상(벽에 기대 세움, 동쪽 벽)
	for i in 3:
		var t := Transform3D(Basis(_diry().normalized(), deg_to_rad(-8.0 - i * 2.0)), M(X1 - 0.12 - i * 0.06, 61.4 - i * 0.05, 0.9))
		_cube("wood", t, Vector3(1.8, 1.75, 0.03))
	# 체육 매트(말아 둠·포개 둠) + 跳び箱
	_cyl("mat_blue", M(202.3, 56.4, 0.32), M(202.3, 57.85, 0.32), 0.32, 14)
	_cyl("mat_green", M(203.0, 56.4, 0.3), M(203.0, 57.85, 0.3), 0.3, 14)
	_boxes.append([Transform3D(Basis(), M(202.65, 57.1, 0.32)), Vector3(1.5, 0.64, 1.4)])
	var tb := 0.0
	for i in 5:
		var w := 0.9 - i * 0.05
		_mbox("wood", 196.6 - w * 0.5, 54.0 - 0.4 + i * 0.02, 196.6 + w * 0.5, 54.0 + 0.4 - i * 0.02, tb, tb + 0.2)
		tb += 0.2
	_mbox("white", 196.6 - 0.42, 53.65, 196.6 + 0.42, 54.35, tb, tb + 0.08)
	_boxes.append([Transform3D(Basis(), M(196.6, 54.0, 0.55)), Vector3(0.8, 1.1, 0.9)])
	# 석유 난로·드럼통(서쪽 통로 끝)
	_cyl("rust", M(191.4, Y0 + 0.45, 0.0), M(191.4, Y0 + 0.45, 0.88), 0.29, 16)
	_boxes.append([Transform3D(Basis(), M(191.4, Y0 + 0.45, 0.44)), Vector3(0.6, 0.88, 0.6)])
	# SD_window 밑 낡은 작업대(표 자리 그대로) + 바이스·공구 깡통
	_mbox("wood", 200.0, 61.8, 201.4, 62.55, 0.55, 0.6, true)
	for p: Vector2 in [Vector2(200.05, 61.85), Vector2(201.35, 61.85), Vector2(200.05, 62.5), Vector2(201.35, 62.5)]:
		_mbox("frame", p.x - 0.025, p.y - 0.025, p.x + 0.025, p.y + 0.025, 0.0, 0.55)
	_mbox("frame", 200.15, 61.85, 200.35, 62.0, 0.6, 0.72)
	_cyl("steel", M(201.1, 62.2, 0.6), M(201.1, 62.2, 0.78), 0.08, 10)
	# 천문부 삼각대(선반 B 끝에 기대 둠)
	var tp := M(201.3, 61.2, 0.0)
	for a in 3:
		var leg := Transform3D(Basis(Vector3.UP, a * TAU / 3.0) * Basis(Vector3.RIGHT, deg_to_rad(10.0)), tp + Vector3.UP * 0.6)
		_cube("frame", leg, Vector3(0.025, 1.25, 0.025))


func _desk(x: float, y: float, yaw: float, chair_on_top: bool) -> void:
	# 학생 책상(상판 0.6 × 0.45, 높이 0.7, 쇠 다리) — 지도 x·y 는 가운데
	var t := Transform3D(Basis(Vector3.UP, yaw), M(x, y, 0.0))
	_cube("wood", t * Transform3D(Basis(), Vector3(0, 0.69, 0)), Vector3(0.45, 0.025, 0.6))
	_cube("frame", t * Transform3D(Basis(), Vector3(0, 0.6, 0)), Vector3(0.4, 0.12, 0.55))
	for sx: float in [-0.2, 0.2]:
		for sz: float in [-0.27, 0.27]:
			_cube("frame", t * Transform3D(Basis(), Vector3(sx, 0.34, sz)), Vector3(0.022, 0.68, 0.022))
	if chair_on_top:   # 의자를 뒤집어 올림
		var c := t * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0.705 + 0.42, 0))
		_cube("wood", c * Transform3D(Basis(), Vector3(0, 0.42, 0)), Vector3(0.38, 0.02, 0.38))
		for sx: float in [-0.17, 0.17]:
			for sz: float in [-0.17, 0.17]:
				_cube("frame", c * Transform3D(Basis(), Vector3(sx, 0.21, sz)), Vector3(0.02, 0.42, 0.02))
		_cube("wood", c * Transform3D(Basis(), Vector3(0, 0.62, 0.18)), Vector3(0.36, 0.2, 0.02))
	_boxes.append([t * Transform3D(Basis(), Vector3(0, 0.55, 0)), Vector3(0.45, 1.1, 0.6)])


# ------------------------------------------------------------------ 입구 쪽 구석(시오리 자리) — 비워 두고 주변만
func _corner() -> void:
	# 계단실 동쪽 벽 + 북쪽 벽(띠창 밑) 구석. 옆에 개어 둔 暗幕·빈 의자 하나(넘어짐)
	for i in 3:          # 개어 포갠 暗幕 세 겹
		_cube("cloth", Transform3D(Basis(Vector3.UP, 0.1 + i * 0.07), M(196.6, 62.4, 0.025 + i * 0.05)), Vector3(0.7 - i * 0.05, 0.045, 0.48 - i * 0.03))
	var c := Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, PI * 0.5), M(196.2, 61.75, 0.2))
	_cube("wood", c * Transform3D(Basis(), Vector3(0, 0.0, 0)), Vector3(0.38, 0.02, 0.38))
	for sx: float in [-0.17, 0.17]:
		_cube("frame", c * Transform3D(Basis(), Vector3(sx, -0.21, 0.17)), Vector3(0.02, 0.42, 0.02))
		_cube("frame", c * Transform3D(Basis(), Vector3(sx, -0.21, -0.17)), Vector3(0.02, 0.42, 0.02))


func _wet() -> void:
	# SD_window 아래 물 고임(깨진 유리로 들이친 비) + 관 밑 물방울 자리 + 보일러 받침 옆 배수구
	_puddle(200.8, 61.35, 0.95, 0.42)
	_puddle(200.6, 60.75, 0.4, 0.22)
	_puddle(195.3, 55.9, 0.32, 0.25)
	_puddle(193.2, 56.0, 0.45, 0.3)
	_mbox("frame", 190.4, 56.2, 190.8, 56.6, 0.0, 0.004)
	_flat("black", 190.42, 56.22, 190.78, 56.58, 0.002, true)
	for i in 4:
		_mbox("frame", 190.42 + i * 0.09 + 0.03, 56.22, 190.42 + i * 0.09 + 0.05, 56.58, 0.0, 0.005)
	# 바닥 페인트 선(옛 보일러실 통행선, 노란색 바램)
	var yl := _plain(Color(0.45, 0.38, 0.12), 0.9)
	_mats["yellow"] = yl
	_flat("yellow", 186.4, 57.0, 190.4, 57.06, 0.002, true)
	_flat("yellow", 186.4, 57.0, 186.46, 61.8, 0.002, true)


## 고르지 않은 물 고임(지도 가운데·반지름)
func _puddle(cx: float, cy: float, rx: float, ry: float) -> void:
	var n := 18
	var pts: Array = []
	for i in n:
		var a := TAU * i / n
		var k := 0.75 + 0.25 * sin(a * 3.0 + cx) + _rng.randf_range(-0.08, 0.08)
		pts.append(M(cx + cos(a) * rx * k, cy + sin(a) * ry * k, 0.003))
	var st := _s("puddle")
	var c := M(cx, cy, 0.003)
	for i in n:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % n]
		var tri := [c, a, b]
		if (tri[1] - tri[0]).cross(tri[2] - tri[0]).dot(Vector3.UP) > 0.0: tri = [c, b, a]
		for q: Vector3 in tri:
			st.set_normal(Vector3.UP); st.set_uv(Vector2.ZERO); st.add_vertex(q)


func _signs() -> void:
	# 「火気厳禁」 판(보일러 옆 계단실 서쪽 벽), 「非常用」 손전등 판(고리 위), 스위치 상자
	var p := M(SX0 - 0.01, 59.2, 1.75)
	var nrm := -_dirx().normalized()
	_cube("white", Transform3D(Basis.looking_at(nrm, Vector3.UP), p), Vector3(0.3, 0.45, 0.01))
	_sign_text("火気\n厳禁", p + nrm * 0.008, nrm, Color(0.6, 0.06, 0.04), 0.0016)
	# 손전등 고리 판
	var hk := M(SX1 + 0.02, DOOR.y + 0.8, 1.6)
	var n2 := _dirx().normalized()
	_cube("ply", Transform3D(Basis.looking_at(n2, Vector3.UP), hk), Vector3(0.24, 0.12, 0.015))
	_sign_text("非常用", hk + n2 * 0.009, n2, Color(0.12, 0.1, 0.08), 0.0009)
	_cyl("frame", M(SX1 + 0.02, DOOR.y + 0.8, 1.42), M(SX1 + 0.08, DOOR.y + 0.8, 1.42), 0.005, 6)
	_cyl("frame", M(SX1 + 0.08, DOOR.y + 0.8, 1.42), M(SX1 + 0.08, DOOR.y + 0.8, 1.46), 0.005, 6)
	# 소화기(문 옆 바닥, 빨강 + 검은 호스) — 보일러실이면 꼭 있음
	var fe := M(SX1 + 0.14, DOOR.y - 1.15, 0.0)
	_cyl("red", fe + Vector3.UP * 0.02, fe + Vector3.UP * 0.5, 0.075, 14)
	_cyl("frame", fe + Vector3.UP * 0.5, fe + Vector3.UP * 0.58, 0.03, 8)
	_cyl("cloth", fe + Vector3.UP * 0.55 + _dirx() * 0.04, fe + Vector3.UP * 0.2 + _dirx() * 0.09, 0.012, 6)
	_cube("white", Transform3D(Basis.looking_at(-n2, Vector3.UP), fe + Vector3.UP * 0.3 + n2 * 0.074), Vector3(0.08, 0.12, 0.003))
	# 스위치 상자(露出 회색, 토글 둘)
	var sw := M(SX1 + 0.025, DOOR.y - 0.75, 1.25)
	_cube("panel", Transform3D(Basis.looking_at(n2, Vector3.UP), sw), Vector3(0.08, 0.13, 0.045))
	for dz: float in [-0.022, 0.022]:
		_cube("white", Transform3D(Basis.looking_at(n2, Vector3.UP), sw + n2 * 0.025 + _diry().normalized() * dz), Vector3(0.016, 0.03, 0.01))


func _sign_text(text: String, at: Vector3, nrm: Vector3, col: Color, px: float) -> void:
	var lb := Label3D.new()
	lb.text = text
	if ResourceLoader.exists(FONT): lb.font = load(FONT)
	lb.font_size = 96
	lb.pixel_size = px
	lb.modulate = col
	lb.outline_size = 0
	lb.shaded = true
	lb.double_sided = false
	lb.transform = Transform3D(Basis.looking_at(-nrm, Vector3.UP), at)
	add_child(lb)


# ------------------------------------------------------------------ 배관(보일러 둘레)
## 꺾인 관: 지도 점들 [x, y, h], 꺾이는 곳 이음(굵은 토막), every m 마다 플랜지
func _run(key: String, pts: Array, r: float, every := 0.0) -> void:
	for i in pts.size() - 1:
		var a: Array = pts[i]
		var b: Array = pts[i + 1]
		var pa := M(float(a[0]), float(a[1]), float(a[2]))
		var pb := M(float(b[0]), float(b[1]), float(b[2]))
		_cyl(key, pa, pb, r, 10, false)
		if every > 0.0:
			var L := pa.distance_to(pb)
			var dd := (pb - pa) / L
			var t := every * 0.5
			while t < L - 0.1:
				_cyl("frame", pa + dd * (t - 0.012), pa + dd * (t + 0.012), r * 1.6, 12)
				t += every
	for i in range(1, pts.size() - 1):
		var c: Array = pts[i]
		var pc := M(float(c[0]), float(c[1]), float(c[2]))
		_cube(key, Transform3D(Basis(), pc), Vector3.ONE * r * 2.3)


## 바퀴 밸브(관 위 지도 점, 손잡이 방향 = 로컬 축 ax)
func _valve(x: float, y: float, h: float, r: float, ax: Vector3, wheel := "red") -> void:
	var c := M(x, y, h)
	_cube("frame", Transform3D(Basis(), c), Vector3.ONE * r * 3.0)
	_cyl("frame", c, c + ax * (r * 1.5 + 0.12), 0.012, 6)
	_cyl(wheel, c + ax * (r * 1.5 + 0.12), c + ax * (r * 1.5 + 0.14), 0.09, 14)


func _gauge(at: Vector3, nrm: Vector3) -> void:
	_cyl("frame", at, at + nrm * 0.03, 0.06, 14)
	_cyl("white", at + nrm * 0.03, at + nrm * 0.032, 0.052, 14)
	_cube("cloth", Transform3D(Basis.looking_at(-nrm, Vector3.UP) * Basis(Vector3.BACK, 0.6), at + nrm * 0.034), Vector3(0.004, 0.04, 0.002))


func _plant() -> void:
	var up := Vector3.UP
	var e := _dirx().normalized()
	var n := _diry().normalized()
	# 증기 헤더(서쪽 벽, 받침쇠 위 가로 원통) + 갈래 셋(밸브 달고 천장으로)
	var hx := 186.5
	_cyl("lag", M(hx, 55.7, 1.65), M(hx, 57.7, 1.65), 0.13, 16)
	_cyl("frame", M(hx, 55.7, 1.65), M(hx, 55.66, 1.65), 0.15, 16)
	_cyl("frame", M(hx, 57.7, 1.65), M(hx, 57.74, 1.65), 0.15, 16)
	for y: float in [55.95, 57.45]:
		_mbox("frame", X0, y - 0.03, hx + 0.02, y + 0.03, 1.48, 1.52)
	for y: float in [56.1, 56.7, 57.3]:
		_run("pipe", [[hx, y, 1.78], [hx, y, H]], 0.045, 0.6)
		_valve(hx, y, 2.15, 0.045, e)
	_gauge(M(hx, 56.4, 1.85), e)
	_cyl("frame", M(hx, 56.4, 1.78), M(hx, 56.4, 1.85), 0.008, 6)
	_gauge(M(hx + 0.05, 57.0, 1.9), e)
	# 보일러 위 증기 나감 → 헤더
	_run("lag", [[188.0, 60.0, 2.2], [188.0, 60.0, 2.5], [hx, 60.0, 2.5], [hx, 57.7, 2.5], [hx, 57.7, 1.78]], 0.08)
	_valve(188.0, 60.0, 2.38, 0.06, n)
	# 급수 탱크(북서 구석, 다리 위) → 펌프 둘 → 보일러 아래
	_mbox("boiler", 186.2, 61.75, 187.0, 62.7, 0.55, 1.55, true)
	for p: Vector2 in [Vector2(186.25, 61.8), Vector2(186.95, 61.8), Vector2(186.25, 62.65), Vector2(186.95, 62.65)]:
		_mbox("frame", p.x - 0.025, p.y - 0.025, p.x + 0.025, p.y + 0.025, 0.0, 0.55)
	_mbox("frame", 186.2, 61.73, 187.0, 61.75, 0.6, 1.5)
	_cyl("cloth", M(186.6, 61.74, 0.7), M(186.6, 61.74, 1.45), 0.012, 6)        # 수위계 유리관(때 묻음)
	_run("pipe", [[186.6, 61.75, 0.6], [186.6, 61.6, 0.2], [186.6, 57.75, 0.2], [187.6, 57.75, 0.2]], 0.04, 0.9)
	for y: float in [57.4, 58.1]:
		_run("pipe", [[187.6, 57.75, 0.2], [187.6, y, 0.2], [187.6, y, 0.35], [187.75, y, 0.35]], 0.035)
		_run("pipe", [[188.5, y, 0.35], [188.75, y, 0.35], [188.75, y, 0.75], [188.75, 59.25, 0.75]], 0.035)
		_valve(188.75, y, 0.58, 0.035, -e, "red")
	_valve(186.6, 59.5, 0.2, 0.04, up)
	# 기름관(가는 구리, 탱크 → 서쪽 벽 따라 → 버너)
	_run("rust", [[186.85, 55.27, 0.55], [186.3, 55.27, 0.55], [186.3, 59.8, 0.55], [186.3, 59.8, 0.95], [186.75, 59.8, 0.95]], 0.012)
	_valve(186.3, 57.9, 0.55, 0.012, e, "frame")
	# 분출관(보일러 밑 → 배수구) + 밸브
	_run("pipe", [[189.9, 60.0, 0.37], [189.9, 60.0, 0.15], [190.6, 60.0, 0.15], [190.6, 56.45, 0.15], [190.6, 56.45, 0.05]], 0.03)
	_valve(190.2, 60.0, 0.15, 0.03, up)
	# 공기빼기·팽창관(보일러 위 → 천장)
	_run("pipe", [[189.0, 60.0, 2.05], [189.0, 60.0, H]], 0.03)
	# 케이블 받침(ケーブルラック, 남쪽 벽 따라 천장 밑) + 굵은 전선 셋
	var ry := Y0 + 0.35
	_mbox("frame", 188.6, ry - 0.2, X1, ry - 0.18, 2.85, 2.9)
	_mbox("frame", 188.6, ry + 0.18, X1, ry + 0.2, 2.85, 2.9)
	var x := 188.8
	while x < X1:
		_mbox("frame", x - 0.015, ry - 0.2, x + 0.015, ry + 0.2, 2.85, 2.87)
		if absf(x - 190.4) > 0.3 and absf(x - 195.2) > 0.3 and absf(x - 199.6) > 0.3 and int(x * 10) % 2 == 0:
			_cyl("frame", M(x, ry - 0.19, 2.9), M(x, ry - 0.19, H), 0.006, 4, false)
		x += 0.3
	for k in 3:
		_cyl("cloth", M(188.6, ry - 0.1 + k * 0.09, 2.9), M(X1, ry - 0.1 + k * 0.09, 2.9), 0.018, 6, false)
	_run("cloth", [[188.62, ry, 2.9], [188.62, ry, 1.9], [188.62, Y0 + 0.42, 1.9]], 0.02)          # 제어반으로 내려감
	# 동쪽으로 가는 물관(녹색 칠, 보온 관 아래)
	_run("pipe", [[187.5, 56.6, 2.95], [X1, 56.6, 2.95]], 0.035, 3.0)
	_run("pipe", [[187.5, 56.6, 2.95], [187.5, 58.3, 2.95], [187.5, 58.3, 2.0]], 0.035)


# ------------------------------------------------------------------ 낡음(얼룩·물때·벗겨진 칠·거미줄·쓰레기)
func _img_tex(kind: String, sd: int) -> ImageTexture:
	var nz := FastNoiseLite.new()
	nz.seed = sd; nz.frequency = 0.045; nz.fractal_octaves = 4
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for py in sz:
		for px in sz:
			var u := (px + 0.5) / sz
			var v := (py + 0.5) / sz
			var nv := nz.get_noise_2d(px, py) * 0.5 + 0.5
			var a := 0.0
			var c := Color(0.07, 0.06, 0.045)
			if kind == "blot":
				var r := Vector2(u - 0.5, v - 0.5).length() * 2.0
				a = clampf((nv * 1.35 - r * 0.95) * 2.2, 0.0, 1.0) * 0.55
			elif kind == "streak":           # 위(v=0)에서 흘러내림
				var w := 0.12 + 0.1 * nz.get_noise_1d(py * 0.6 + 40.0)
				var dx := (u - 0.5 - 0.06 * nz.get_noise_1d(py * 0.3)) / maxf(w, 0.03)
				a = exp(-dx * dx) * pow(1.0 - v, 0.6) * (0.55 + 0.45 * nv) * 0.6
			elif kind == "efflo":
				var w2 := 0.18 + 0.1 * nz.get_noise_1d(py * 0.5)
				var dx2 := (u - 0.5) / w2
				a = exp(-dx2 * dx2) * pow(1.0 - v, 1.4) * nv * 0.55
				c = Color(0.86, 0.85, 0.8)
			elif kind == "rust":
				var dx3 := (u - 0.5) / (0.1 + 0.05 * nz.get_noise_1d(py * 0.5))
				a = exp(-dx3 * dx3) * pow(1.0 - v, 1.2) * 0.65
				c = Color(0.3, 0.13, 0.04)
			elif kind == "peel":             # 벗겨진 칠 사이로 맨 콘크리트(가장자리 어둡게)
				var r2 := Vector2(u - 0.5, v - 0.5).length() * 2.0
				var f := nv * 1.4 - r2
				if f > 0.42: a = 1.0; c = Color(0.56, 0.55, 0.51)
				elif f > 0.36: a = 0.8; c = Color(0.2, 0.22, 0.2)
			elif kind == "web":              # 구석(0,0)에서 퍼지는 거미줄
				var r3 := Vector2(u, v).length()
				var th := atan2(v, u) / (PI * 0.5)
				var sp := absf(fposmod(th * 7.0 + 0.15 * nz.get_noise_1d(r3 * 50.0), 1.0) - 0.5)
				var line := 1.0 - smoothstep(0.0, 0.05 / maxf(r3, 0.05), 0.5 - sp)
				var rr := absf(fposmod(r3 * 9.0 + 0.25 * sin(th * 44.0), 1.0) - 0.5)
				var ring := 1.0 - smoothstep(0.0, 0.06, 0.5 - rr)
				a = maxf(line, ring * 0.7) * clampf(1.15 - r3 * 1.2, 0.0, 1.0) * (0.55 + 0.45 * nv)
				c = Color(0.8, 0.79, 0.75)
			img.set_pixel(px, py, Color(c.r, c.g, c.b, a))
	return ImageTexture.create_from_image(img)


func _decal_mat(kind: String, sd: int, rough := 0.9) -> String:
	var key := "d_%s_%d" % [kind, sd]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = _img_tex(kind, sd)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = rough
		if kind == "web":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats[key] = m
	return key


## 무늬 판(로컬 가운데 c, 반 크기 벡터 u·v, 앞 n). uv 0..1, v=0 이 c+v 쪽(위)
func _patch(key: String, c: Vector3, u: Vector3, v: Vector3, n: Vector3) -> void:
	var p := [c - u + v, c + u + v, c + u - v, c - u - v]
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var ord := [0, 1, 2, 0, 2, 3]
	if (p[1] - p[0]).cross(p[2] - p[0]).dot(n) > 0.0: ord = [0, 2, 1, 0, 3, 2]
	var st := _s(key)
	for i: int in ord:
		st.set_normal(n); st.set_uv(uv[i]); st.add_vertex(p[i])


## 벽 얼룩: 벽 = "S"(남)·"N"(북)·"W"(서)·"E"(동)·"SW"(계단실 동쪽 면), 가로 자리 s(지도 x 또는 y), 높이 h0..h1, 폭 w
func _wall_mark(kind: String, wall: String, s: float, h0: float, h1: float, w: float, off := 0.008) -> void:
	var key := _decal_mat(kind, _rng.randi_range(1, 3))
	var c: Vector3
	var n: Vector3
	var along: Vector3
	match wall:
		"S": c = M(s, Y0 + off, (h0 + h1) * 0.5); n = _diry().normalized(); along = _dirx().normalized()
		"N": c = M(s, Y1 - off, (h0 + h1) * 0.5); n = -_diry().normalized(); along = _dirx().normalized()
		"W": c = M(X0 + off, s, (h0 + h1) * 0.5); n = _dirx().normalized(); along = _diry().normalized()
		"E": c = M(X1 - off, s, (h0 + h1) * 0.5); n = -_dirx().normalized(); along = _diry().normalized()
		_: c = M(SX1 + off, s, (h0 + h1) * 0.5); n = _dirx().normalized(); along = _diry().normalized()
	_patch(key, c, along * w * 0.5, Vector3.UP * (h1 - h0) * 0.5, n)


func _floor_mark(kind: String, x: float, y: float, rx: float, ry: float) -> void:
	var key := _decal_mat(kind, _rng.randi_range(1, 3))
	var rot := _rng.randf_range(0.0, TAU)
	var u := (_dirx().normalized() * cos(rot) + _diry().normalized() * sin(rot)) * rx
	var v := (_diry().normalized() * cos(rot) - _dirx().normalized() * sin(rot)) * ry
	_patch(key, M(x, y, 0.004), u, v, Vector3.UP)


func _ceil_mark(x: float, y: float, r: float) -> void:
	var key := _decal_mat("blot", _rng.randi_range(1, 3))
	_patch(key, M(x, y, H - 0.006), _dirx().normalized() * r, _diry().normalized() * r * 0.8, Vector3.DOWN)


## 구석 거미줄: 구석 점(지도 x, y, h)에서 세 모서리 방향 d1·d2·d3(로컬 단위)의 점을 잇는 비스듬한 세모. 실은 d3 꼭짓점에서 퍼짐
func _web(x: float, y: float, h: float, d1: Vector3, d2: Vector3, d3: Vector3, sz: float) -> void:
	var key := _decal_mat("web", _rng.randi_range(1, 2), 1.0)
	var o := M(x, y, h)
	var p := [o + d3 * sz * _rng.randf_range(0.6, 1.0), o + d1 * sz, o + d2 * sz * _rng.randf_range(0.7, 1.1)]
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)]
	var n: Vector3 = ((p[1] as Vector3) - (p[0] as Vector3)).cross((p[2] as Vector3) - (p[0] as Vector3)).normalized()
	var st := _s(key)
	for i: int in [0, 1, 2]:
		st.set_normal(n); st.set_uv(uv[i]); st.add_vertex(p[i])


func _worn() -> void:
	var E := _dirx().normalized()
	var Nn := _diry().normalized()
	var D := Vector3.DOWN
	# 천장에서 흘러내린 물때(남쪽 옹벽 쪽이 젖음 — 땅에 묻힌 벽)
	for i in 14:
		var x := _rng.randf_range(X0 + 0.4, X1 - 0.4)
		_wall_mark("streak", "S", x, _rng.randf_range(0.3, 1.6), H - 0.02, _rng.randf_range(0.25, 0.9))
	for i in 5:
		_wall_mark("efflo", "S", _rng.randf_range(X0 + 0.5, X1 - 0.5), _rng.randf_range(1.2, 2.0), H - 0.6, _rng.randf_range(0.3, 0.7), 0.01)
	for i in 4:
		_wall_mark("streak", "W", _rng.randf_range(Y0 + 0.4, Y1 - 0.4), _rng.randf_range(0.4, 1.4), H - 0.02, _rng.randf_range(0.3, 0.8))
		_wall_mark("streak", "E", _rng.randf_range(Y0 + 0.4, 58.3), _rng.randf_range(0.4, 1.4), H - 0.02, _rng.randf_range(0.3, 0.8))
	# 띠창 위 물때(창틀 녹물 포함)
	for w: Array in WIN:
		_wall_mark("rust", "N", float(w[0]) + 0.08, WIN_H0 - 0.55, WIN_H0 - 0.02, 0.12, 0.009)
		_wall_mark("streak", "N", (float(w[0]) + float(w[1])) * 0.5, WIN_H1 + 0.02, H - 0.02, 0.5, 0.009)
	# 벽 아래쪽 때·손때(스위치·문 둘레는 손때로 거뭇)
	for wall: String in ["S", "W", "E"]:
		for i in 6:
			var s := _rng.randf_range(X0 + 0.5, X1 - 0.5) if wall == "S" else _rng.randf_range(Y0 + 0.5, Y1 - 0.5)
			_wall_mark("blot", wall, s, 0.0, _rng.randf_range(0.4, 0.9), _rng.randf_range(0.5, 1.4), 0.01)
	_wall_mark("blot", "SW", DOOR.y - 0.75, 1.05, 1.45, 0.35, 0.012)
	_wall_mark("blot", "SW", DOOR.y - 0.55, 0.85, 1.25, 0.3, 0.012)
	_wall_mark("blot", "SW", DOOR.y + 0.8, 1.2, 1.7, 0.3, 0.012)
	# 허리벽 칠 벗겨짐(맨 콘크리트가 드러남)
	for i in 12:
		var wall: String = ["S", "W", "E", "N", "SW"][i % 5]
		var s := 0.0
		if wall == "S" or wall == "N": s = _rng.randf_range(X0 + 0.3, X1 - 0.3)
		elif wall == "SW": s = _rng.randf_range(SY0 + 0.3, DOOR.y - 0.6) if i % 2 == 0 else _rng.randf_range(DOOR.y + 1.0, Y1 - 0.8)
		else: s = _rng.randf_range(Y0 + 0.3, Y1 - 0.3)
		if wall == "N":
			var bad := false
			for w: Array in WIN:
				if s > float(w[0]) - 0.3 and s < float(w[1]) + 0.3: bad = true
			if bad or (s > float(CELLAR[0]) - 0.3 and s < float(CELLAR[1]) + 0.3) or (s > SX0 and s < SX1): continue
		var hh := _rng.randf_range(0.15, 1.0)
		var sz := _rng.randf_range(0.12, 0.35)
		_wall_mark("peel", wall, s, hh, minf(hh + sz, 1.19), sz * 1.3, 0.006)
	# 천장 얼룩(관 둘레·보 옆)
	for i in 10:
		_ceil_mark(_rng.randf_range(X0 + 0.5, X1 - 0.5), _rng.randf_range(Y0 + 0.4, Y1 - 0.4), _rng.randf_range(0.4, 1.1))
	# 바닥: 벽 밑 먼지·물 마른 자국·기름 얼룩(보일러 둘레)
	for i in 22:
		var x := _rng.randf_range(X0 + 0.3, X1 - 0.3)
		var y := _rng.randf_range(Y0 + 0.3, Y1 - 0.3)
		if x > SX0 - 0.1 and x < SX1 + 0.1 and y > SY0 - 0.1: continue
		_floor_mark("blot", x, y, _rng.randf_range(0.5, 1.4), _rng.randf_range(0.4, 1.0))
	for p: Vector2 in [Vector2(187.0, 58.4), Vector2(188.3, 57.75), Vector2(186.9, 55.9), Vector2(189.6, 61.6)]:
		_floor_mark("blot", p.x, p.y, 0.6, 0.45)
		_floor_mark("blot", p.x + 0.2, p.y - 0.1, 0.35, 0.3)
	# 거미줄: 방 네 구석(천장·바닥), 보와 벽이 만나는 곳, 시오리 구석 위, 굴 입구 위
	var U := Vector3.UP
	var C := [[X0 + 0.01, Y0 + 0.01, E, Nn], [X1 - 0.01, Y0 + 0.01, -E, Nn], [X0 + 0.01, Y1 - 0.01, E, -Nn], [X1 - 0.01, Y1 - 0.01, -E, -Nn],
			[SX1 + 0.01, Y1 - 0.01, E, -Nn]]
	for c: Array in C:
		_web(float(c[0]), float(c[1]), H - 0.01, (c[2] as Vector3), (c[3] as Vector3), D, 0.6)
		_web(float(c[0]), float(c[1]), 0.01, (c[2] as Vector3), (c[3] as Vector3), U, 0.28)
	for x: float in [190.4, 195.2, 199.6]:
		_web(x + 0.21, Y0 + 0.01, H - 0.01, E, Nn, D, 0.4)
		_web(x - 0.21, Y0 + 0.01, H - 0.01, -E, Nn, D, 0.35)
		if x > SX1:
			_web(x + 0.21, Y1 - 0.01, H - 0.01, E, -Nn, D, 0.4)
	_web(float(CELLAR[0]) + 0.01, Y1 + 0.02, float(CELLAR[2]) - 0.01, E, Nn, D, 0.3)
	_web(float(CELLAR[1]) - 0.01, Y1 + 0.02, float(CELLAR[2]) - 0.01, -E, Nn, D, 0.3)
	_web(SX1 + 0.01, SY0 + 0.01, H - 0.01, E, Nn, D, 0.4)
	# 깨진 유리 조각·낙엽(SD_window 밑), 흩어진 종이, 납작해진 상자
	for i in 9:
		var gx := _rng.randf_range(200.0, 201.5)
		var gy := _rng.randf_range(61.0, 62.5)
		var t := Transform3D(Basis(Vector3.UP, _rng.randf_range(0, TAU)), M(gx, gy, 0.004))
		_cube("glass", t, Vector3(_rng.randf_range(0.03, 0.09), 0.004, _rng.randf_range(0.02, 0.07)))
	var leaf := _plain(Color(0.3, 0.2, 0.1), 0.95)
	_mats["leaf"] = leaf
	for i in 26:
		var lx := 200.7 + _rng.randf_range(-1.0, 1.0) * _rng.randf()
		var ly := 62.4 - absf(_rng.randfn(0.0, 0.7))
		var t2 := Transform3D(Basis(Vector3.UP, _rng.randf_range(0, TAU)) * Basis(Vector3.RIGHT, _rng.randf_range(-0.3, 0.3)), M(lx, ly, 0.006 + _rng.randf() * 0.01))
		_cube("leaf", t2, Vector3(0.05, 0.003, 0.08))
	for p: Vector3 in [Vector3(199.3, 57.0, 0.0), Vector3(196.9, 57.6, 0.0), Vector3(192.0, 55.2, 0.0), Vector3(202.6, 59.6, 0.0)]:
		var t3 := Transform3D(Basis(Vector3.UP, _rng.randf_range(0, TAU)) * Basis(Vector3.RIGHT, _rng.randf_range(-0.08, 0.08)), M(p.x, p.y, 0.004))
		_cube("white", t3, Vector3(0.21, 0.002, 0.297))
	_cube("card", Transform3D(Basis(Vector3.UP, 0.4), M(202.4, 59.2, 0.006)), Vector3(0.9, 0.008, 0.6))
	# 부서진 형광등 기구에서 늘어진 전선
	_run("cloth", [[192.8 + 0.5, 55.4, H - 0.09], [192.8 + 0.55, 55.45, H - 0.45], [192.8 + 0.5, 55.42, H - 0.6]], 0.006)
	# 쇠·관 녹 흘러내림(행거 밑 천장·관 밑 벽)
	for x: float in [189.5, 191.9, 194.3, 196.7, 199.1, 201.5]:
		_wall_mark("rust", "S", x, 0.0, 0.25, 0.08, 0.01)


# ------------------------------------------------------------------ 마무리
func _commit() -> void:
	for key: String in _st:
		var st: SurfaceTool = _st[key]
		var mi := MeshInstance3D.new()
		mi.name = "set_" + key
		mi.mesh = st.commit()
		mi.material_override = _mats.get(key, _plain(Color.MAGENTA))
		if key in ["slit", "glass", "damp", "stain", "puddle", "yellow"] or key.begins_with("d_"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif key in ["wall", "ceil", "floor", "koshi"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		add_child(mi)
	# 부딪힘: 껍데기 = 삼각형 한 덩이, 큰 물건 = 상자(512 넘지 않게 나눔)
	var sb := StaticBody3D.new()
	sb.set_meta("surface", "concrete")
	var cs := CollisionShape3D.new()
	var cp := ConcavePolygonShape3D.new()
	cp.backface_collision = true
	cp.set_faces(_col_faces)
	cs.shape = cp
	sb.add_child(cs)
	add_child(sb)
	var body: StaticBody3D = null
	for i in _boxes.size():
		if i % 400 == 0:
			body = StaticBody3D.new()
			body.set_meta("surface", "concrete")
			add_child(body)
		var e: Array = _boxes[i]
		var c := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = e[1]
		c.shape = bs
		c.transform = e[0]
		body.add_child(c)


func set_fluo(e: float) -> void:
	_tube_mat.emission_energy_multiplier = e * 2.5
	_tube_mat.albedo_color = Color(0.85, 0.87, 0.86).lerp(Color(1, 1, 1), clampf(e, 0.0, 1.0))


func _set_markers() -> void:
	var her := M(195.2, 62.3, 0.0)
	markers = {
		"door": to_global(M(SX1 - 0.06, DOOR.y, 0.0)),
		"door_out": to_global(M(SX1 - 1.2, DOOR.y, 0.0)),
		"start": to_global(M(SX1 + 0.45, DOOR.y, 0.0)),
		"switch": to_global(M(SX1 + 0.05, DOOR.y - 0.75, 1.25)),
		"torch_hook": to_global(M(SX1 + 0.08, DOOR.y + 0.8, 1.42)),
		"inside": [to_global(M(SX1 + 0.45, DOOR.y, 0.0)), to_global(M(195.9, 58.2, 0.0)), to_global(M(196.8, 59.3, 0.0))],
		"shelf": to_global(M(197.3, 59.55, 0.0)),
		"shelf_face": to_global(M(sa_face(), 59.55, 1.0)),
		"shiori": to_global(her),
		"shiori_face": to_global(M(196.6, 60.6, 0.0)),
		"box": to_global(M(195.85, 62.45, 0.0)),
		"fluo": to_global(M(197.6, 60.0, H - 0.06)),
		"window": to_global(M(200.7, Y1, WIN_H0)),
		"cellar": to_global(M(188.95, Y1, 0.0)),
	}


func sa_face() -> float:
	return 197.95 + 0.2
