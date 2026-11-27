class_name Car
## Generic small-town cars (no real makes): "sedan" (taxi base), "kei" (tall box kei car), "van".
## Meshes are cached per kind+colour; car-local +x is forward, origin at ground centre.

static var _cache := {}

static func _std(c: Color, rough := 0.35, metal := 0.0) -> StandardMaterial3D:
	var k := "car_%s_%.2f_%.2f" % [c.to_html(), rough, metal]
	if _cache.has(k): return _cache[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	_cache[k] = m
	return m

static func _dq(A: MeshAcc, a: Vector3, b: Vector3, c: Vector3, d: Vector3, m: Material) -> void:
	A.quad(a, b, c, d, m)
	A.quad(d, c, b, a, m)

static func mesh(kind: String, paint: Color, taxi := false) -> Mesh:
	var key := "%s_%s_%s" % [kind, paint.to_html(), taxi]
	if _cache.has(key): return _cache[key]
	var A := MeshAcc.new()
	var body := _std(paint, 0.3, 0.15)
	var glass := _std(Color(0.05, 0.07, 0.08), 0.05, 0.4)
	var tyre := _std(Color(0.04, 0.04, 0.04), 0.9)
	var rim := _std(Color(0.6, 0.6, 0.62), 0.35, 0.8)
	var trim := _std(Color(0.08, 0.08, 0.08), 0.6)
	var lampf := _std(Color(1, 0.98, 0.9), 0.2)
	var lampr := _std(Color(0.6, 0.05, 0.04), 0.3)
	var chrome := _std(Color(0.75, 0.75, 0.77), 0.2, 0.9)
	var L: float; var W: float; var H: float; var wb: float; var r := 0.3
	match kind:
		"kei":
			L = 3.39; W = 1.47; H = 1.75; wb = 2.45; r = 0.28
		"van":
			L = 4.69; W = 1.69; H = 1.98; wb = 2.57; r = 0.31
		_:
			L = 4.6; W = 1.69; H = 1.45; wb = 2.68
	var hw := W * 0.5
	var hl := L * 0.5
	var belt := 0.92 if kind == "sedan" else 1.0
	# lower body: rounded section extruded along x
	var lower := PackedVector2Array([
		Vector2(0.22, -hw + 0.06), Vector2(0.22, hw - 0.06), Vector2(0.4, hw), Vector2(belt, hw - 0.02),
		Vector2(belt + 0.04, hw - 0.08), Vector2(belt + 0.04, -hw + 0.08), Vector2(belt, -hw + 0.02), Vector2(0.4, -hw)])
	A.extrude_x(lower, -hl, hl, body, true)
	# cabin (glasshouse) with tumblehome
	var cab := PackedVector2Array([
		Vector2(belt + 0.04, -hw + 0.1), Vector2(belt + 0.04, hw - 0.1), Vector2(H - 0.04, hw - 0.24),
		Vector2(H, hw - 0.3), Vector2(H, -hw + 0.3), Vector2(H - 0.04, -hw + 0.24)])
	var c0: float; var c1: float
	match kind:
		"kei":
			c0 = -hl + 0.15; c1 = hl - 0.75
		"van":
			c0 = -hl + 0.1; c1 = hl - 0.6
		_:
			c0 = -hl + 0.95; c1 = hl - 1.45
	A.extrude_x(cab, c0, c1, body, true)
	# windows: side glass bands, windscreen, rear screen
	for s: float in [-1.0, 1.0]:
		var zs := s * (hw - 0.165)
		A.box(Vector3((c0 + c1) * 0.5, (belt + H) * 0.5 + 0.02, zs + s * 0.0), Vector3(c1 - c0 - 0.25, H - belt - 0.2, 0.06), glass)
		A.box(Vector3((c0 + c1) * 0.5 - 0.1, (belt + H) * 0.5 + 0.02, zs + s * 0.035), Vector3(0.07, H - belt - 0.2, 0.02), body) # B-pillar
		# mirrors, handles, sill trim
		A.box(Vector3(c1 - 0.15, belt + 0.12, s * (hw + 0.08)), Vector3(0.12, 0.09, 0.16), body if not taxi else trim)
		A.box(Vector3(0.0, 0.3, s * (hw + 0.002)), Vector3(L - 1.3, 0.08, 0.01), trim)
	var ws := PackedVector2Array([Vector2(belt + 0.06, -hw + 0.16), Vector2(belt + 0.06, hw - 0.16), Vector2(H - 0.05, hw - 0.32), Vector2(H - 0.05, -hw + 0.32)])
	_dq(A, Vector3(c1 + 0.005, ws[0].x, ws[0].y), Vector3(c1 + 0.005, ws[1].x, ws[1].y), Vector3(c1 - 0.02, ws[2].x, ws[2].y), Vector3(c1 - 0.02, ws[3].x, ws[3].y), glass)
	_dq(A, Vector3(c0 - 0.005, ws[1].x, ws[1].y), Vector3(c0 - 0.005, ws[0].x, ws[0].y), Vector3(c0 + 0.02, ws[3].x, ws[3].y), Vector3(c0 + 0.02, ws[2].x, ws[2].y), glass)
	if kind == "sedan":
		# raked screens: slope fillers from bonnet/boot to cabin
		_dq(A, Vector3(c1 + 0.55, belt + 0.04, -hw + 0.12), Vector3(c1 + 0.55, belt + 0.04, hw - 0.12), Vector3(c1, H - 0.02, hw - 0.3), Vector3(c1, H - 0.02, -hw + 0.3), glass)
		_dq(A, Vector3(c0, H - 0.02, -hw + 0.3), Vector3(c0, H - 0.02, hw - 0.3), Vector3(c0 - 0.35, belt + 0.04, hw - 0.12), Vector3(c0 - 0.35, belt + 0.04, -hw + 0.12), glass)
	# bumpers, grille, lamps, plates
	A.box(Vector3(hl + 0.02, 0.38, 0), Vector3(0.1, 0.2, W - 0.1), trim)
	A.box(Vector3(-hl - 0.02, 0.38, 0), Vector3(0.1, 0.2, W - 0.1), trim)
	A.box(Vector3(hl + 0.005, 0.66, 0), Vector3(0.02, 0.16, 0.6), trim)
	for s: float in [-1.0, 1.0]:
		A.box(Vector3(hl + 0.008, 0.7, s * (hw - 0.22)), Vector3(0.02, 0.12, 0.3), lampf)
		A.box(Vector3(-hl - 0.008, 0.72, s * (hw - 0.18)), Vector3(0.02, 0.16, 0.22), lampr)
	A.box(Vector3(hl + 0.075, 0.42, 0), Vector3(0.01, 0.16, 0.33), _std(Color(0.95, 0.95, 0.9)))
	A.box(Vector3(-hl - 0.075, 0.55, 0), Vector3(0.01, 0.16, 0.33), _std(Color(0.95, 0.95, 0.9)))
	# wheels + arches
	for wx: float in [wb * 0.5, -wb * 0.5]:
		for s: float in [-1.0, 1.0]:
			A.cyl(Vector3(wx, r, s * (hw - 0.2)), Vector3(wx, r, s * (hw - 0.02)), r, tyre, 16)
			A.cyl(Vector3(wx, r, s * (hw - 0.015)), Vector3(wx, r, s * (hw - 0.005)), r * 0.6, rim, 12)
			A.box(Vector3(wx, r + 0.02, s * (hw - 0.03)), Vector3(r * 2.3, 0.04, 0.04), trim)
	if taxi:
		# roof sign (andon): original 朝霧交通 company
		A.box(Vector3((c0 + c1) * 0.5, H + 0.12, 0), Vector3(0.42, 0.22, 0.16), _std(Color(0.98, 0.92, 0.7), 0.4))
		A.box(Vector3((c0 + c1) * 0.5, H + 0.01, 0), Vector3(0.5, 0.02, 0.22), chrome)
		for s: float in [-1.0, 1.0]:
			A.box(Vector3(0.0, 0.62, s * (hw + 0.004)), Vector3(L - 1.6, 0.06, 0.01), _std(Color(0.85, 0.65, 0.15), 0.4))
	var mi := A.build("car_" + kind)
	_cache[key] = mi.mesh
	mi.free()
	return _cache[key]

## Places a car with a box collider. Returns the node.
static func spawn(parent: Node3D, body: StaticBody3D, kind: String, paint: Color, pos: Vector3, yaw: float, taxi := false) -> Node3D:
	var n := Node3D.new()
	n.name = "Car_" + kind
	n.position = pos
	n.rotation.y = yaw
	n.transform = Kit.frame * n.transform
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(kind, paint, taxi)
	n.add_child(mi)
	parent.add_child(n)
	if taxi:
		var l := Label3D.new()
		l.text = "朝霧交通"
		l.font = Kit._sign_font()
		l.font_size = 48
		l.pixel_size = 0.0022
		l.modulate = Color(0.15, 0.1, 0.05)
		l.outline_size = 0
		var hy := 1.57
		for s: float in [-1.0, 1.0]:
			var c := l.duplicate() as Label3D
			c.position = Vector3(-0.2, hy, s * 0.085)
			c.rotation.y = 0.0 if s > 0 else PI
			n.add_child(c)
		l.free()
	if body:
		var L := 3.4 if kind == "kei" else 4.65
		var H := 1.75 if kind == "kei" else (1.98 if kind == "van" else 1.45)
		Kit.add_box_collider(body, pos + Vector3(0, H * 0.5 + 0.05, 0), Vector3(L, H, 1.7), Basis(Vector3.UP, yaw))
	return n
