extends Node3D
## 동작 시험에서만 쓰는 이름 없는 오토바이 덩어리. 치수는 tools/pixel/match/ride.py 와 같다. 앞은 +Z, 바닥이 원점이다.

func paint(c: String, glow := 0.) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = Color(c); m.roughness = .5
	if glow > 0.: m.emission_enabled = true; m.emission = Color(c); m.emission_energy_multiplier = glow
	return m

func part(mesh: Mesh, at: Vector3, m: Material, turn := Vector3.ZERO, by := Vector3.ONE, to: Node3D = self) -> void:
	var n := MeshInstance3D.new()
	n.mesh = mesh; n.material_override = m; n.position = at; n.rotation = turn; n.scale = by
	to.add_child(n)

func box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new(); b.size = Vector3(x, y, z); return b

func rod(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = h; c.radial_segments = 14; return c

func pill(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new(); c.radius = r; c.height = h; return c

func _init() -> void:
	var shell := paint("7d868f"); var dark := paint("2b2d33"); var steel := paint("c3c7cb"); var lamp := paint("ffe7a6", 1.6)
	part(pill(.13, .62), Vector3(0, .70, .2), shell, Vector3(PI*.5 - .1, 0, 0), Vector3(1., 1., .9))     # 연료통
	part(pill(.12, .72), Vector3(0, .70, -.42), dark, Vector3(PI*.5 + .16, 0, 0), Vector3(1.05, 1., .5)) # 안장
	part(box(.2, .3, .5), Vector3(0, .42, .02), dark)                                                    # 엔진
	part(pill(.15, .5), Vector3(0, .73, .67), shell, Vector3(PI*.5 + .28, 0, 0), Vector3(1.2, 1., .75))  # 앞가리개
	part(box(.24, .2, .015), Vector3(0, .90, .60), dark, Vector3(-.85, 0, 0))                            # 바람막이
	part(box(.13, .08, .05), Vector3(0, .84, -.78), paint("b23a33", .8))
	for s: float in [-1., 1.]:
		part(box(.09, .05, .05), Vector3(.075*s, .74, .90), lamp)
		part(rod(.018, .3), Vector3(.2*s, .85, .415), dark, Vector3(0, .15*s, PI*.5))
		part(rod(.026, .12), Vector3(.30*s, .855, .40), dark, Vector3(0, .15*s, PI*.5))
		part(rod(.022, .56), Vector3(.075*s, .55, .72), steel, Vector3(-.32, 0, 0))
		part(rod(.016, .16), Vector3(.17*s, .245, -.18), steel, Vector3(0, 0, PI*.5))
		part(box(.03, .05, .5), Vector3(.075*s, .32, -.42), steel)
	for z: float in [.82, -.68]:
		var hub := Node3D.new(); hub.position = Vector3(0, .30, z); add_child(hub)
		var tyre := TorusMesh.new(); tyre.inner_radius = .19; tyre.outer_radius = .30; tyre.rings = 28; tyre.ring_segments = 10
		part(tyre, Vector3.ZERO, dark, Vector3(0, 0, PI*.5), Vector3.ONE, hub)
		for k in 3: part(box(.03, .03, .42), Vector3.ZERO, steel, Vector3(k*PI/3., 0, 0), Vector3.ONE, hub)

func put(row: Array) -> void:
	visible = not row.is_empty()
	if not visible: return
	position = Vector3(row[0], 0, row[1])
	rotation = Vector3(0, row[2], row[3])
