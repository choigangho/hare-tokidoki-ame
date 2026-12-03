class_name Train
extends Node3D
## A two-car local EMU (fictional 朝霧線 rolling stock: cream body, deep green band).
## Car meshes are built once and shared; the train is driven by Railway via `set_head(x)`.

const CAR_LEN := 20.0
const GAP := 0.6
const BOGIE := 6.9          # bogie centre distance from car centre

var dir := 1                # +1 eastbound, -1 westbound
var side := -1              # track side (see RailLine.track_z)
var head_x := 0.0
var cars: Array[Node3D] = []
var _glass_mat: StandardMaterial3D
var _head_lights: Array[SpotLight3D] = []
var _cab_lamps: Array[MeshInstance3D] = []

static var _mesh_front: Mesh
static var _mats := {}

static func _mat(key: String, col: Color, rough := 0.45, metal := 0.0) -> StandardMaterial3D:
	if _mats.has(key): return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	_mats[key] = m
	return m

func length() -> float:
	return CAR_LEN * 2.0 + GAP

func tail_x() -> float:
	return head_x - dir * length()

func _ready() -> void:
	_glass_mat = StandardMaterial3D.new()
	_glass_mat.albedo_color = Color(0.06, 0.08, 0.09)
	_glass_mat.roughness = 0.04
	_glass_mat.metallic = 0.5
	_glass_mat.emission_enabled = true
	_glass_mat.emission = Color(1.0, 0.95, 0.82)
	_glass_mat.emission_energy_multiplier = 0.0
	if _mesh_front == null:
		_mesh_front = _build_car()
	for i in 2:
		var car := Node3D.new()
		var mi := MeshInstance3D.new()
		mi.mesh = _mesh_front
		mi.set_surface_override_material(_glass_surface(mi.mesh), _glass_mat)
		car.add_child(mi)
		# second car faces the other way so both ends of the train have a cab
		if i == 1: mi.rotation.y = PI
		# destination display on the cab front
		var lbl := Label3D.new()
		lbl.text = "普通  汐見" if dir > 0 else "普通  西ヶ原"
		lbl.font_size = 40
		lbl.pixel_size = 0.0035
		lbl.modulate = Color(1.0, 0.72, 0.3)
		lbl.outline_size = 0
		lbl.position = Vector3(10.03, 3.28, 0.0) if i == 0 else Vector3(-10.03, 3.28, 0.0)
		lbl.rotation.y = PI * 0.5 if i == 0 else -PI * 0.5
		car.add_child(lbl)
		# headlights (only switched on at night for cost)
		var sp := SpotLight3D.new()
		sp.light_color = Color(1.0, 0.95, 0.85)
		sp.light_energy = 6.0
		sp.spot_range = 70.0
		sp.spot_angle = 22.0
		sp.shadow_enabled = false
		sp.position = Vector3(10.2, 1.5, 0.0) if i == 0 else Vector3(-10.2, 1.5, 0.0)
		sp.rotation.y = -PI * 0.5 if i == 0 else PI * 0.5
		sp.visible = false
		car.add_child(sp)
		_head_lights.append(sp)
		add_child(car)
		cars.append(car)

func _glass_surface(m: Mesh) -> int:
	for s in m.get_surface_count():
		if m.surface_get_material(s) and m.surface_get_material(s).resource_name == "glass":
			return s
	return 0

## night 0..1: interior glow and headlights
func set_lighting(night: float) -> void:
	_glass_mat.emission_energy_multiplier = 0.9 * night
	for sp in _head_lights: sp.visible = night > 0.3

## Place the train so its leading cab is at x = head_x on its track.
func set_head(x: float) -> void:
	set_head_on(x, func(bx: float) -> float: return RailLine.rail_y(bx),
		func(bx: float) -> float: return RailLine.track_z(bx, side))


## Generic placement on any track curve (used by Town9 as well as RailLine).
func set_head_on(x: float, rail_y_fn: Callable, track_z_fn: Callable) -> void:
	head_x = x
	for i in cars.size():
		var cc := x - dir * (CAR_LEN * 0.5 + i * (CAR_LEN + GAP))   # car centre
		var b0 := cc + dir * BOGIE
		var b1 := cc - dir * BOGIE
		var p0 := Vector3(b0, float(rail_y_fn.call(b0)), float(track_z_fn.call(b0)))
		var p1 := Vector3(b1, float(rail_y_fn.call(b1)), float(track_z_fn.call(b1)))
		var fwd := (p0 - p1).normalized()     # points the way the train is heading
		# car-local +x (cab end of car 0) points forward
		var zx := fwd.cross(Vector3.UP).normalized()
		var basis := Basis(fwd, zx.cross(fwd), zx)
		cars[i].global_transform = Transform3D(basis, (p0 + p1) * 0.5)

# ---------------------------------------------------------------- car mesh
static func _build_car() -> Mesh:
	var A := MeshAcc.new()
	var body := _mat("body", Color(0.86, 0.83, 0.74), 0.38)
	var green := _mat("green", Color(0.08, 0.27, 0.2), 0.35)
	var stainless := _mat("stainless", Color(0.7, 0.71, 0.72), 0.3, 0.85)
	var under := _mat("under", Color(0.09, 0.09, 0.09), 0.8)
	var roofm := _mat("roof", Color(0.42, 0.42, 0.42), 0.7)
	var glass := StandardMaterial3D.new()
	glass.resource_name = "glass"
	glass.albedo_color = Color(0.06, 0.08, 0.09)
	var rubber := _mat("rubber", Color(0.03, 0.03, 0.03), 0.9)
	var lampw := _mat("lamp_w", Color(1, 1, 0.9))
	lampw.emission_enabled = true; lampw.emission = Color(1, 0.97, 0.85); lampw.emission_energy_multiplier = 2.5
	var lampr := _mat("lamp_r", Color(0.5, 0.05, 0.03))
	var L := CAR_LEN * 0.5
	# body shell: extruded cross-section (y, z)
	var prof := PackedVector2Array([
		Vector2(1.08, -1.38), Vector2(1.08, 1.38), Vector2(2.95, 1.46), Vector2(3.42, 1.32),
		Vector2(3.62, 0.95), Vector2(3.70, 0.0), Vector2(3.62, -0.95), Vector2(3.42, -1.32), Vector2(2.95, -1.46)])
	A.extrude_x(prof, -L, L - 0.5, body, true)
	# cab nose: slightly raked front from L-0.5 to L
	var nose := PackedVector2Array([
		Vector2(1.08, -1.36), Vector2(1.08, 1.36), Vector2(2.2, 1.40), Vector2(3.35, 1.24),
		Vector2(3.55, 0.0), Vector2(3.35, -1.24), Vector2(2.2, -1.40)])
	A.extrude_x(nose, L - 0.5, L, body, true)
	# windscreen (raked glass) + black surround
	A.quad(Vector3(L + 0.005, 2.05, -1.15), Vector3(L + 0.005, 2.05, 1.15), Vector3(L - 0.12, 3.12, 1.05), Vector3(L - 0.12, 3.12, -1.05), glass)
	A.box(Vector3(L + 0.01, 3.27, 0.0), Vector3(0.04, 0.22, 1.5), rubber)          # destination box
	# front livery & lamps
	A.box(Vector3(L + 0.02, 1.38, 0.0), Vector3(0.04, 0.32, 2.7), green)
	for zz: float in [-0.95, 0.95]:
		A.box(Vector3(L + 0.04, 1.75, zz), Vector3(0.04, 0.16, 0.34), lampw)       # headlights
		A.box(Vector3(L + 0.04, 1.75, zz * 1.22), Vector3(0.04, 0.12, 0.1), lampr) # tail lights
	A.box(Vector3(L + 0.15, 1.0, 0.0), Vector3(0.3, 0.3, 0.32), under)              # coupler
	A.box(Vector3(L - 0.2, 0.62, 0.0), Vector3(0.12, 0.55, 2.5), under)             # skirt
	# side livery bands, windows, doors (both sides)
	for sgn: float in [-1.0, 1.0]:
		var zs: float = sgn * 1.468
		A.box(Vector3(0, 1.38, zs), Vector3(CAR_LEN - 0.6, 0.30, 0.02), green)
		A.box(Vector3(0, 2.98, sgn * 1.455), Vector3(CAR_LEN - 0.6, 0.06, 0.02), green)
		var doors := [-6.6, 0.0, 6.6]
		for dx: float in doors:
			A.box(Vector3(dx, 2.0, zs + sgn * 0.004), Vector3(1.32, 1.85, 0.02), stainless)
			A.box(Vector3(dx, 2.0, zs + sgn * 0.012), Vector3(0.02, 1.85, 0.02), rubber)
			for wx: float in [-0.33, 0.33]:
				A.box(Vector3(dx + wx, 2.42, zs + sgn * 0.016), Vector3(0.44, 0.78, 0.01), glass)
		# windows between doors
		var spans := [[-L + 1.2, -7.4], [-5.8, -0.8], [0.8, 5.8], [7.4, L - 1.7]]
		for sp: Array in spans:
			var a: float = sp[0]; var b: float = sp[1]
			var n := maxi(1, int(round((b - a) / 1.55)))
			var w := (b - a) / n
			for k in n:
				A.box(Vector3(a + w * (k + 0.5), 2.38, zs + sgn * 0.006), Vector3(w - 0.14, 0.86, 0.02), glass)
		# cab side window
		A.box(Vector3(L - 1.0, 2.4, zs + sgn * 0.006), Vector3(0.7, 0.8, 0.02), glass)
	# roof equipment
	A.box(Vector3(-4.8, 3.86, 0), Vector3(2.6, 0.32, 1.7), roofm)
	A.box(Vector3(4.2, 3.86, 0), Vector3(2.6, 0.32, 1.7), roofm)
	A.box(Vector3(0, 3.72, 0.0), Vector3(CAR_LEN - 1.5, 0.05, 0.5), roofm)        # roof walkway
	# pantograph (front car's mesh is reused for both; one pan per car reads fine)
	var px := L - 3.4
	A.box(Vector3(px, 3.82, 0), Vector3(1.4, 0.12, 1.4), under)
	var top := Vector3(px - 0.2, 5.02, 0)
	for zz: float in [-0.5, 0.5]:
		A.beam(Vector3(px + 0.6, 3.88, zz), Vector3(px - 0.5, 4.45, zz * 0.3), 0.05, 0.05, under)
		A.beam(Vector3(px - 0.5, 4.45, zz * 0.3), top + Vector3(0, 0, zz * 0.2), 0.05, 0.05, under)
	A.box(top, Vector3(0.3, 0.05, 1.8), stainless)
	# underframe equipment & bogies
	A.box(Vector3(0, 0.72, 0), Vector3(CAR_LEN - 5.5, 0.62, 2.3), under)
	for bx: float in [-BOGIE, BOGIE]:
		A.box(Vector3(bx, 0.55, 0), Vector3(2.8, 0.35, 2.1), under)
		for wx: float in [-1.05, 1.05]:
			for wz: float in [-0.75, 0.75]:
				A.cyl(Vector3(bx + wx, 0.43, wz - 0.06), Vector3(bx + wx, 0.43, wz + 0.06), 0.43, rubber, 14)
	# gangway end (rear)
	A.box(Vector3(-L - 0.15, 2.2, 0), Vector3(0.3, 2.2, 1.2), rubber)
	var mi := A.build("car")
	return mi.mesh
