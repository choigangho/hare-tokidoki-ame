class_name Terrain
extends Node3D
## The valley: northern mountain (shrine), river, flat town, south-east school hill.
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

## river centre line z for a given x
static func river_z(x: float) -> float:
	return -110.0 + sin(x * 0.006) * 15.0 + sin(x * 0.017 + 1.3) * 4.0

static func _smooth(a: float, b: float, t: float) -> float:
	return smoothstep(a, b, t)

## final ground height (natural terrain + earthworks)
static func h(x: float, z: float) -> float:
	return RailLine.carve(x, z, TownPlan.pad(x, z, h_raw(x, z)))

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
	# river channel with levees
	var dz := absf(z - river_z(x))
	if dz < 40.0:
		var levee := _smooth(32.0, 18.0, dz) * (1.0 - _smooth(14.0, 12.0, dz))
		y = maxf(y, lerp(y, LEVEE_Y, levee))
		var bed := 1.0 - _smooth(RIVER_W * 0.5 - 2.0, RIVER_W * 0.5 + 3.0, dz)
		y = lerp(y, RIVER_Y - 1.2, bed)
	# school hill (south-east), flat top at y 18
	var hx := _smooth(150.0, 200.0, x) * (1.0 - _smooth(380.0, 440.0, x))
	var hz := _smooth(195.0, 255.0, z) * (1.0 - _smooth(450.0, 520.0, z))
	var hill := hx * hz
	y = lerp(y, 18.0, hill)
	# surrounding hills close the valley so every horizon has a skyline
	var rim := maxf(_smooth(470.0, 700.0, absf(x)), _smooth(470.0, 560.0, z))
	if rim > 0.0:
		var rh := 34.0 + n.get_noise_2d(x * 0.8 + 300.0, z * 0.8) * 22.0
		y = lerp(y, maxf(y, rh), rim)
	# subtle micro relief outside the built-up core
	var core := (1.0 - _smooth(160.0, 260.0, absf(x))) * (1.0 - _smooth(240.0, 300.0, z)) * _smooth(-170.0, -140.0, z)
	y += n.get_noise_2d(x * 3.0, z * 3.0) * 1.2 * (1.0 - core) * (1.0 - hill)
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
	var x := X0
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var first := true
	while x <= X1:
		var zc := river_z(x)
		var l := Vector3(x, RIVER_Y, zc - RIVER_W * 0.5 - 3.0)
		var r := Vector3(x, RIVER_Y, zc + RIVER_W * 0.5 + 3.0)
		if not first:
			for v in [prev_l, prev_r, l, prev_r, r, l]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(v.x, v.z))
				st.add_vertex(v)
		prev_l = l; prev_r = r; first = false
		x += 8.0
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var wm := ShaderMaterial.new()
	wm.shader = preload("res://world/town/water.gdshader")
	mi.material_override = wm
	mi.name = "River"
	add_child(mi)
