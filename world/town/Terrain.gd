class_name Terrain
extends Node3D
## The valley: northern mountain (shrine), river bending south past the town, flat town, school terrace to the south.
## `Terrain.h(x, z)` is the single source of truth for ground height — every builder uses it.

const X0 := -700.0
const X1 := 700.0
const Z0 := -520.0
const Z1 := 560.0
const STEP := 2.0
const CHUNK := 64          # cells per chunk side
const RIVER_W := 24.0
const RIVER_Y := -1.6
const LEVEE_Y := 2.5

static var _noise: FastNoiseLite

static func _n() -> FastNoiseLite:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 7
		_noise.frequency = 0.004
		_noise.fractal_octaves = 4
	return _noise

## 朝霧川: comes in from the west under the shrine mountain, bends south past the east end of the town
## (rail bridge), and leaves through a ravine in the south-east rim. Control points (x, z), smoothed.
const RIVER_CTRL := [
	Vector2(-760, -150), Vector2(-560, -152), Vector2(-420, -140), Vector2(-300, -128), Vector2(-190, -112),
	Vector2(-80, -102), Vector2(30, -104), Vector2(110, -100), Vector2(165, -80), Vector2(198, -40),
	Vector2(212, 20), Vector2(210, 90), Vector2(206, 160), Vector2(218, 230), Vector2(240, 300),
	Vector2(262, 380), Vector2(290, 470), Vector2(320, 580),
]
## foot of the river-terrace scarp south of 旧街道 (x, z); the school terrace rises behind it
const SCARP := [
	Vector2(-760, 250), Vector2(-400, 252), Vector2(-215, 250), Vector2(-150, 262), Vector2(-105, 272),
	Vector2(-48, 276), Vector2(6, 274), Vector2(52, 280), Vector2(98, 288), Vector2(142, 292),
	Vector2(200, 296), Vector2(320, 300), Vector2(760, 300),
]
const SCARP_W := 14.0       # horizontal run of the scarp slope
const TERRACE_Y := 10.0     # terrace top at the scarp edge

static var _river: PackedVector2Array
static var _rbuck := {}     # Vector2i(cell) -> PackedInt32Array of segment indices
const RB := 32.0

static func _catmull(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t; var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)

## dense smoothed river centre line
static func river_line() -> PackedVector2Array:
	if _river.size() > 0: return _river
	var c := RIVER_CTRL
	for i in c.size() - 1:
		var p0: Vector2 = c[maxi(i - 1, 0)]; var p1: Vector2 = c[i]
		var p2: Vector2 = c[i + 1]; var p3: Vector2 = c[mini(i + 2, c.size() - 1)]
		var n := maxi(2, int(p1.distance_to(p2) / 8.0))
		for k in n:
			_river.append(_catmull(p0, p1, p2, p3, float(k) / n))
	_river.append(c[c.size() - 1])
	# bucket segments by 32 m cell (padded by the 48 m influence radius)
	for i in _river.size() - 1:
		var a := _river[i]; var b := _river[i + 1]
		var x0 := int(floor((minf(a.x, b.x) - 48.0) / RB)); var x1 := int(floor((maxf(a.x, b.x) + 48.0) / RB))
		var z0 := int(floor((minf(a.y, b.y) - 48.0) / RB)); var z1 := int(floor((maxf(a.y, b.y) + 48.0) / RB))
		for cx in range(x0, x1 + 1):
			for cz in range(z0, z1 + 1):
				var k := Vector2i(cx, cz)
				if not _rbuck.has(k): _rbuck[k] = PackedInt32Array()
				_rbuck[k].append(i)
	return _river

## distance to the river centre line (INF beyond ~48 m)
static func river_d(x: float, z: float) -> float:
	var L := river_line()
	var k := Vector2i(int(floor(x / RB)), int(floor(z / RB)))
	if not _rbuck.has(k): return INF
	var q := Vector2(x, z)
	var best := INF
	for i: int in _rbuck[k]:
		var a := L[i]; var ab := L[i + 1] - a
		var t := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		best = minf(best, q.distance_squared_to(a + ab * t))
	return sqrt(best)

## centre-line z where the river crosses a north-south line (west reach only; kept for old callers)
static func river_z(x: float) -> float:
	var L := river_line()
	for i in L.size() - 1:
		if (L[i].x - x) * (L[i + 1].x - x) <= 0.0 and L[i].x != L[i + 1].x:
			return lerpf(L[i].y, L[i + 1].y, (x - L[i].x) / (L[i + 1].x - L[i].x))
	return L[L.size() - 1].y

## z of the scarp foot at x
static func scarp_z(x: float) -> float:
	for i in SCARP.size() - 1:
		var a: Vector2 = SCARP[i]; var b: Vector2 = SCARP[i + 1]
		if x <= b.x: return lerpf(a.y, b.y, clampf((x - a.x) / (b.x - a.x), 0.0, 1.0))
	return SCARP[SCARP.size() - 1].y

## 0 below the scarp, 1 on the terrace
static func terrace_k(x: float, z: float) -> float:
	var zs := scarp_z(x)
	return smoothstep(zs, zs + SCARP_W, z)

static func _smooth(a: float, b: float, t: float) -> float:
	return smoothstep(a, b, t)

## final ground height (natural terrain + earthworks)
static func h(x: float, z: float) -> float:
	return Takebayashi.carve(x, z, Gakkozaka.carve(x, z, Grounds.pad(x, z, Shinkan.pad(x, z, School.pad(x, z, RailLine.carve(x, z, TownPlan.pad(x, z, h_raw(x, z))))))))

## natural terrain before earthworks
static func h_raw(x: float, z: float) -> float:
	var n := _n()
	# base town plain, very gentle rise to the south
	var y := 0.6 + z * 0.002
	# northern mountain: steep rise beyond z -180 with ridged noise
	var m := _smooth(-175.0, -330.0, z)
	var ridge := 70.0 + n.get_noise_2d(x * 0.6, 0.0) * 18.0
	y = lerp(y, ridge, m * m * (3.0 - 2.0 * m) * 0.98)
	# shrine terraces cut into the slope around x 30
	var sx := absf(x - 30.0)
	if sx < 70.0:
		var w := 1.0 - _smooth(40.0, 70.0, sx)
		if z < -180.0 and z > -200.0: y = lerp(y, 6.0, w)
		elif z < -235.0 and z > -262.0: y = lerp(y, 26.0, w * 0.85)
		elif z < -285.0 and z > -320.0: y = lerp(y, 46.0, w)
	# river terrace south of 旧街道: scarp slope then a gently rising top (school, 団地, orchards)
	var tk := terrace_k(x, z)
	if tk > 0.0:
		var top := TERRACE_Y + maxf(0.0, z - scarp_z(x) - SCARP_W) * 0.012
		y = lerp(y, top, tk)
	# surrounding hills close the valley so every horizon has a skyline
	var rim := maxf(_smooth(470.0, 700.0, absf(x)), _smooth(470.0, 560.0, z))
	if rim > 0.0:
		var rh := 34.0 + n.get_noise_2d(x * 0.8 + 300.0, z * 0.8) * 22.0
		y = lerp(y, maxf(y, rh), rim)
	# subtle micro relief outside the built-up core
	var core := (1.0 - _smooth(160.0, 260.0, absf(x))) * (1.0 - _smooth(240.0, 300.0, z)) * _smooth(-170.0, -140.0, z)
	y += n.get_noise_2d(x * 3.0, z * 3.0) * 1.2 * (1.0 - core) * (1.0 - tk * 0.7)
	# river last, so it cuts a ravine through the terrace and the south-east rim
	var dz := river_d(x, z)
	if dz < 48.0:
		var levee := _smooth(32.0, 18.0, dz) * (1.0 - _smooth(14.0, 12.0, dz))
		y = maxf(y, lerp(y, LEVEE_Y, levee))
		var bank := _smooth(12.0, 20.0, dz) if y < 4.0 else _smooth(10.0, 40.0, dz)
		y = minf(y, lerpf(RIVER_Y - 1.2, y, bank))
		var bed := 1.0 - _smooth(RIVER_W * 0.5 - 2.0, RIVER_W * 0.5 + 3.0, dz)
		y = lerp(y, RIVER_Y - 1.2, bed)
	return y

## 0 = flat ground, 1 = steep slope
static func slope(x: float, z: float) -> float:
	var e := 1.5
	var dx := h(x + e, z) - h(x - e, z)
	var dz := h(x, z + e) - h(x, z - e)
	return clampf(Vector2(dx, dz).length() / (2.0 * e) / 1.2, 0.0, 1.0)

var mat: ShaderMaterial

static var grid := PackedFloat32Array()
static var gnx := 0
static var gnz := 0

static func build_grid() -> void:
	if grid.size() > 0: return
	var t0 := Time.get_ticks_msec()
	gnx = int((X1 - X0) / STEP)
	gnz = int((Z1 - Z0) / STEP)
	grid.resize((gnx + 1) * (gnz + 1))
	for j in gnz + 1:
		var z := Z0 + j * STEP
		for i in gnx + 1:
			grid[j * (gnx + 1) + i] = h(X0 + i * STEP, z)
	print("terrain grid %dx%d in %d ms" % [gnx + 1, gnz + 1, Time.get_ticks_msec() - t0])

static func _g(i: int, j: int) -> float:
	return grid[clampi(j, 0, gnz) * (gnx + 1) + clampi(i, 0, gnx)]

## height of the rendered surface (bilinear over the grid, matches the mesh triangles closely)
static func hg(x: float, z: float) -> float:
	build_grid()
	var fx := (x - X0) / STEP
	var fz := (z - Z0) / STEP
	var i := int(floor(fx)); var j := int(floor(fz))
	var tx := fx - i; var tz := fz - j
	return lerpf(lerpf(_g(i, j), _g(i + 1, j), tx), lerpf(_g(i, j + 1), _g(i + 1, j + 1), tx), tz)

func _ready() -> void:
	mat = ShaderMaterial.new()
	mat.shader = preload("res://world/town/terrain.gdshader")
	build_grid()
	var t0 := Time.get_ticks_msec()
	var nx := gnx
	var nz := gnz
	var cx := 0
	while cx < nx:
		var cz := 0
		while cz < nz:
			_build_chunk(cx, cz, mini(CHUNK, nx - cx), mini(CHUNK, nz - cz))
			cz += CHUNK
		cx += CHUNK
	_build_collision(nx, nz)
	_build_water()
	print("terrain meshes in %d ms" % (Time.get_ticks_msec() - t0))

func _build_chunk(cx: int, cz: int, w: int, d: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in d + 1:
		for i in w + 1:
			var gi := cx + i
			var gj := cz + j
			var x := X0 + gi * STEP
			var z := Z0 + gj * STEP
			var y := _g(gi, gj)
			var nrm := Vector3(_g(gi - 1, gj) - _g(gi + 1, gj), 2.0 * STEP, _g(gi, gj - 1) - _g(gi, gj + 1)).normalized()
			st.set_normal(nrm)
			st.set_uv(Vector2(x, z))
			st.set_color(Color(clampf((1.0 - nrm.y) * 3.2, 0.0, 1.0), Forest.density(x, z), 0))
			st.add_vertex(Vector3(x, y, z))
	for j in d:
		for i in w:
			var a := j * (w + 1) + i
			var b := a + 1
			var c := a + (w + 1)
			var dd := c + 1
			st.add_index(a); st.add_index(b); st.add_index(c)
			st.add_index(b); st.add_index(dd); st.add_index(c)
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	im.generate_lods(25.0, 60.0, [])
	var mi := MeshInstance3D.new()
	mi.mesh = im.get_mesh()
	mi.material_override = mat
	mi.name = "TerrainChunk_%d_%d" % [cx, cz]
	add_child(mi)

func _build_collision(nx: int, nz: int) -> void:
	var hm := HeightMapShape3D.new()
	hm.map_width = nx + 1
	hm.map_depth = nz + 1
	var data := PackedFloat32Array()
	data.resize((nx + 1) * (nz + 1))
	for j in nz + 1:
		for i in nx + 1:
			data[j * (nx + 1) + i] = _g(i, j)
	hm.map_data = data
	var body := StaticBody3D.new()
	body.set_meta("surface", "grass")
	var cs := CollisionShape3D.new()
	cs.shape = hm
	# HeightMapShape3D is centred and spaced 1 unit: scale it to STEP
	cs.scale = Vector3(STEP, 1.0, STEP)
	cs.position = Vector3((X0 + X1) * 0.5, 0.0, (Z0 + Z1) * 0.5)
	body.add_child(cs)
	body.name = "TerrainCollision"
	add_child(body)

func _build_water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var L: Array = Array(river_line())
	var hw := RIVER_W * 0.5 + 3.0
	var lft := Streets.offset(L, -hw)
	var rgt := Streets.offset(L, hw)
	for i in L.size() - 1:
		var a0 := Vector3(lft[i].x, RIVER_Y, lft[i].y); var a1 := Vector3(lft[i + 1].x, RIVER_Y, lft[i + 1].y)
		var b0 := Vector3(rgt[i].x, RIVER_Y, rgt[i].y); var b1 := Vector3(rgt[i + 1].x, RIVER_Y, rgt[i + 1].y)
		for v: Vector3 in [a0, b0, a1, b0, b1, a1]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v.x, v.z))
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var wm := ShaderMaterial.new()
	wm.shader = preload("res://world/town/water.gdshader")
	mi.material_override = wm
	mi.name = "River"
	add_child(mi)
