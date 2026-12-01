class_name Forest
extends Node3D
## Mountain and rim-hill forest: cedar plantations low on the slopes, mixed broadleaf higher up and on
## the rim hills. Instanced per 128 m chunk with a near (detailed) and far (low-poly) MultiMesh each,
## switched by visibility range so the whole valley can be forested at 60 fps.

const CHUNK := 128.0
const NEAR_END := 260.0
const SPACING := 5.5

static var _meshes := {}
var _foliage_mats: Array[ShaderMaterial] = []

## 0..1 forest cover at (x, z)
static func density(x: float, z: float) -> float:
	var mtn := smoothstep(-168.0, -200.0, z)
	var rim := maxf(smoothstep(470.0, 540.0, absf(x)), smoothstep(470.0, 520.0, z))
	var d := maxf(mtn, rim)
	# 斜面林: the terrace scarp stays wooded (a dark band behind 旧街道, bright crowns on the edge)
	var zs := Terrain.scarp_z(x)
	if z > zs + 1.0 and z < zs + Terrain.SCARP_W + 4.0 and Terrain.river_d(x, z) > 26.0:
		d = maxf(d, 0.95)
	if d <= 0.0: return 0.0
	# shrine approach & precinct flats stay open
	var sx := absf(x - 30.0)
	if z < -170.0 and sx < 9.0: return 0.0
	if sx < 38.0 and ((z < -180.0 and z > -200.0) or (z < -235.0 and z > -262.0) or (z < -285.0 and z > -320.0)):
		return 0.0
	# cleared view below the shrine lookout
	if x > -5.0 and x < 85.0 and z > -236.0 and z < -196.0: return 0.0
	# river, rail cuttings
	if Terrain.river_d(x, z) < 22.0: return 0.0
	if absf(z - RailLine.cz(x)) < 18.0 and absf(x) > 300.0: return 0.0
	# the 学校坂 cutting
	if Gakkozaka.near(x, z, 1.0): return 0.0
	# the 旧館 wing on pilotis over the old road
	if SchoolWing.near(x, z, 3.0): return 0.0
	# school grounds on the terrace
	if Grounds.near(x, z, 6.0): return 0.0
	# the bamboo grove and its stair on the scarp west of the 旧館
	if Takebayashi.near(x, z): return 0.0
	if x > -140.0 and x < 150.0 and z > 280.0 and z < 440.0: return 0.0
	return d

static func _mat_foliage(broad: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/common/tree.gdshader")
	m.set_shader_parameter("is_broadleaf", 1.0 if broad else 0.0)
	m.set_shader_parameter("base_col", Color(0.22, 0.32, 0.15) if broad else Color(0.11, 0.19, 0.12))
	return m

static var _tex := {}

## Procedural leaf-cluster / needle-spray texture (white-ish, tinted by the shader), alpha cut-out.
static func leaf_tex(kind: String) -> ImageTexture:
	if _tex.has(kind): return _tex[kind]
	var S := 256
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 if kind == "broad" else 91
	if kind == "broad":
		for k in 260:
			var cx := rng.randf_range(18, S - 18); var cy := rng.randf_range(18, S - 18)
			# keep the cluster roughly round
			if Vector2(cx - S * 0.5, cy - S * 0.5).length() > S * 0.47: continue
			var a := rng.randf() * TAU
			var rl := rng.randf_range(7.0, 12.0); var rw := rl * rng.randf_range(0.4, 0.55)
			var shade := rng.randf_range(0.55, 1.0)
			var ca := cos(a); var sa := sin(a)
			for y in range(int(cy - rl) - 1, int(cy + rl) + 2):
				for x in range(int(cx - rl) - 1, int(cx + rl) + 2):
					if x < 0 or y < 0 or x >= S or y >= S: continue
					var dx := x - cx; var dy := y - cy
					var u := (dx * ca + dy * sa) / rl
					var v := (-dx * sa + dy * ca) / rw
					var e := u * u + v * v
					if e < 1.0:
						var g := shade * (0.85 + 0.15 * (1.0 - e)) * (0.9 + 0.1 * u)
						img.set_pixel(x, y, Color(g, g, g, 1.0))
	else:
		# cedar spray: a central twig with many short needles
		for k in 9:
			var x0 := rng.randf_range(30, S - 30)
			var y0 := S - 4.0
			var ang := -PI * 0.5 + rng.randf_range(-0.5, 0.5)
			var L := rng.randf_range(S * 0.55, S * 0.9)
			var steps := int(L / 2.0)
			for i in steps:
				var px := x0 + cos(ang) * i * 2.0
				var py := y0 + sin(ang) * i * 2.0
				for side: float in [-1.0, 1.0]:
					var na := ang + side * rng.randf_range(0.6, 1.1)
					var nl := rng.randf_range(6.0, 13.0) * (1.0 - float(i) / steps * 0.6)
					var shade := rng.randf_range(0.6, 1.0)
					for t in int(nl):
						var qx := int(px + cos(na) * t); var qy := int(py + sin(na) * t)
						if qx >= 0 and qy >= 0 and qx < S and qy < S:
							img.set_pixel(qx, qy, Color(shade, shade, shade, 1.0))
							if qx + 1 < S: img.set_pixel(qx + 1, qy, Color(shade * 0.9, shade * 0.9, shade * 0.9, 1.0))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex[kind] = tex
	return tex

static func _mat_cards(broad: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/common/tree_cards.gdshader")
	m.set_shader_parameter("is_broadleaf", 1.0 if broad else 0.0)
	m.set_shader_parameter("base_col", Color(0.24, 0.34, 0.16) if broad else Color(0.12, 0.21, 0.13))
	m.set_shader_parameter("leaf_tex", leaf_tex("broad" if broad else "cedar"))
	return m

## Leaf cards scattered over an ellipsoid canopy; normals point away from the canopy centre.
static func _cards(A: MeshAcc, c: Vector3, r: Vector3, n: int, size: float, mat: Material, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for k in n:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 1), rng.randf_range(-1, 1)).normalized()
		var p := c + d * r * rng.randf_range(0.75, 1.02)
		var t1 := d.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))).normalized()
		var t2 := d.cross(t1).normalized()
		var h := size * rng.randf_range(0.75, 1.2) * 0.5
		A.card(p - t1 * h - t2 * h, p + t1 * h - t2 * h, p + t1 * h + t2 * h, p - t1 * h + t2 * h, d, mat)

static func _bark() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.28, 0.2, 0.15)
	m.roughness = 0.95
	return m

## lumpy sphere for broadleaf canopy clumps
static func _blob(A: MeshAcc, c: Vector3, r: Vector3, mat: Material, seg := 7, ring := 5, seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var pts := []
	for i in ring + 1:
		var row := []
		var v := PI * i / ring
		for j in seg:
			var u := TAU * j / seg
			var dirv := Vector3(sin(v) * cos(u), cos(v), sin(v) * sin(u))
			var k := 1.0 + rng.randf_range(-0.18, 0.18) if (i > 0 and i < ring) else 1.0
			row.append(dirv * r * k)
		pts.append(row)
	for i in ring:
		for j in seg:
			var a: Vector3 = pts[i][j]; var b: Vector3 = pts[i][(j + 1) % seg]
			var cc: Vector3 = pts[i + 1][(j + 1) % seg]; var d: Vector3 = pts[i + 1][j]
			var na := (a / r).normalized(); var nb := (b / r).normalized()
			var nc := (cc / r).normalized(); var nd := (d / r).normalized()
			A.tri(c + a, c + b, c + cc, na, nb, nc, mat)
			A.tri(c + a, c + cc, c + d, na, nc, nd, mat)
	return

static func _mesh(kind: String) -> Mesh:
	if _meshes.has(kind): return _meshes[kind]
	var A := MeshAcc.new()
	var bark := _bark()
	var fol: Material
	match kind:
		"cedar":
			fol = _mat_foliage(false)
			A.cyl(Vector3(0, -1.0, 0), Vector3(0, 20.0, 0), 0.32, bark, 7, false, 0.08)
			var tiers := 6
			for i in tiers:
				var y0 := 5.0 + i * 2.6
				var r := lerpf(2.6, 0.9, float(i) / (tiers - 1))
				_cone(A, Vector3(0, y0, 0), r, 3.8, fol, 9)
			_cone(A, Vector3(0, 5.0 + tiers * 2.6, 0), 0.7, 2.4, fol, 7)
			# drooping needle sprays around each tier
			var cm := _mat_cards(false)
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			for i in tiers:
				var y0 := 5.0 + i * 2.6
				var r := lerpf(2.6, 0.9, float(i) / (tiers - 1))
				var nn := 9 - i
				for j in nn:
					var u := TAU * (j + rng.randf() * 0.5) / nn
					var out := Vector3(cos(u), 0, sin(u))
					var side := Vector3(-sin(u), 0, cos(u))
					var root := Vector3(0, y0 + 2.2, 0) + out * r * 0.25
					var tip := Vector3(0, y0 - 0.2, 0) + out * (r + 0.5)
					var w := 0.9 + r * 0.25
					A.card(root - side * w * 0.3, root + side * w * 0.3, tip + side * w * 0.6, tip - side * w * 0.6, (out + Vector3.UP * 0.6).normalized(), cm)
		"cedar_far":
			fol = _mat_foliage(false)
			_cone(A, Vector3(0, 3.0, 0), 2.6, 19.0, fol, 6)
		"broad":
			fol = _mat_foliage(true)
			A.cyl(Vector3(0, -0.8, 0), Vector3(0, 6.5, 0), 0.3, bark, 7, false, 0.16)
			A.beam(Vector3(0, 4.0, 0), Vector3(1.6, 7.0, 0.4), 0.16, 0.16, bark)
			A.beam(Vector3(0, 4.5, 0), Vector3(-1.4, 7.5, -0.6), 0.14, 0.14, bark)
			_blob(A, Vector3(0, 9.0, 0), Vector3(3.6, 2.9, 3.4), fol, 8, 5, 1)
			_blob(A, Vector3(2.0, 7.6, 0.8), Vector3(2.3, 2.0, 2.1), fol, 7, 4, 2)
			_blob(A, Vector3(-2.2, 8.0, -0.6), Vector3(2.1, 1.9, 2.4), fol, 7, 4, 3)
			_blob(A, Vector3(0.4, 11.2, -0.4), Vector3(2.0, 1.7, 2.0), fol, 7, 4, 4)
			var cm := _mat_cards(true)
			_cards(A, Vector3(0, 9.0, 0), Vector3(4.3, 3.5, 4.1), 44, 2.6, cm, 11)
			_cards(A, Vector3(2.0, 7.6, 0.8), Vector3(2.9, 2.5, 2.7), 18, 2.2, cm, 12)
			_cards(A, Vector3(-2.2, 8.0, -0.6), Vector3(2.7, 2.4, 3.0), 18, 2.2, cm, 13)
			_cards(A, Vector3(0.4, 11.2, -0.4), Vector3(2.5, 2.1, 2.5), 14, 2.0, cm, 14)
		"broad_far":
			fol = _mat_foliage(true)
			_blob(A, Vector3(0, 8.8, 0), Vector3(4.6, 4.2, 4.6), fol, 6, 3, 5)
	var mesh := A.build(kind).mesh
	_meshes[kind] = mesh
	return mesh

static func _cone(A: MeshAcc, base: Vector3, r: float, h: float, mat: Material, seg: int) -> void:
	var tip := base + Vector3(0, h, 0)
	for j in seg:
		var u0 := TAU * j / seg
		var u1 := TAU * (j + 1) / seg
		var p0 := base + Vector3(cos(u0) * r, 0, sin(u0) * r)
		var p1 := base + Vector3(cos(u1) * r, 0, sin(u1) * r)
		# droop the skirt slightly between ribs
		var um := (u0 + u1) * 0.5
		var pm := base + Vector3(cos(um) * r * 0.82, 0.35, sin(um) * r * 0.82)
		var k := r / h
		var n0 := Vector3(cos(u0), k, sin(u0)).normalized()
		var n1 := Vector3(cos(u1), k, sin(u1)).normalized()
		var nm := Vector3(cos(um), k, sin(um)).normalized()
		A.tri(p0, pm, tip, n0, nm, Vector3.UP, mat)
		A.tri(pm, p1, tip, nm, n1, Vector3.UP, mat)
		var under := base + Vector3(0, 0.6, 0)
		A.tri(p1, p0, under, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, mat)

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var chunks := {}
	var x := Terrain.X0 + 2.0
	var count := 0
	while x < Terrain.X1 - 2.0:
		var z := Terrain.Z0 + 2.0
		while z < Terrain.Z1 - 2.0:
			var px := x + rng.randf_range(-2.4, 2.4)
			var pz := z + rng.randf_range(-2.4, 2.4)
			var d := density(px, pz)
			if d > 0.0 and rng.randf() < d * 0.92:
				var y := Terrain.hg(px, pz)
				# cedar plantations on the lower mountain, broadleaf above and on the rims
				var cedar_p := 0.75 * smoothstep(80.0, 20.0, y) if pz < -150.0 else 0.25
				cedar_p *= 0.6 + 0.8 * Terrain._n().get_noise_2d(px * 2.0, pz * 2.0 + 99.0)
				var kind := "cedar" if rng.randf() < cedar_p else "broad"
				var key := Vector2i(int(floor(px / CHUNK)), int(floor(pz / CHUNK)))
				if not chunks.has(key): chunks[key] = {"cedar": [], "broad": []}
				var s := rng.randf_range(0.75, 1.25)
				var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.15), s)), Vector3(px, y, pz))
				var cust := Color(rng.randf(), rng.randf(), rng.randf_range(0.3, 1.0), rng.randf())
				chunks[key][kind].append([xf, cust])
				count += 1
			z += SPACING
		x += SPACING
	for key in chunks:
		var c := Vector3((key.x + 0.5) * CHUNK, 0, (key.y + 0.5) * CHUNK)
		for kind in ["cedar", "broad"]:
			var list: Array = chunks[key][kind]
			if list.is_empty(): continue
			_add_mm(list, _mesh(kind), c, 0.0, NEAR_END, true)
			_add_mm(list, _mesh(kind + "_far"), c, NEAR_END, 0.0, false)
	print("forest: %d trees in %d chunks, %d ms" % [count, chunks.size(), Time.get_ticks_msec() - t0])
	for kind in ["cedar", "broad", "cedar_far", "broad_far"]:
		var m: Mesh = _mesh(kind)
		for s in m.get_surface_count():
			var mat := m.surface_get_material(s)
			if mat is ShaderMaterial and not _foliage_mats.has(mat): _foliage_mats.append(mat)
	Game.scene_changed.connect(_apply_season)
	_apply_season(Game.state)

func _add_mm(list: Array, mesh: Mesh, centre: Vector3, vis_begin: float, vis_end: float, shadows: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		var xf: Transform3D = list[i][0]
		mm.set_instance_transform(i, Transform3D(xf.basis, xf.origin - centre))
		mm.set_instance_custom_data(i, list[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.position = centre
	mi.visibility_range_begin = vis_begin
	mi.visibility_range_end = vis_end
	mi.visibility_range_begin_margin = 20.0 if vis_begin > 0.0 else 0.0
	mi.visibility_range_end_margin = 20.0 if vis_end > 0.0 else 0.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _apply_season(s: Dictionary) -> void:
	var season: String = s.get("season", "spring")
	for m in _foliage_mats:
		m.set_shader_parameter("season_autumn", 1.0 if season == "autumn" else 0.0)
		m.set_shader_parameter("season_winter", 1.0 if season == "winter" else 0.0)
		m.set_shader_parameter("wind", 0.6 if s.get("weather", "clear") in ["rain", "snow"] else 0.3)
