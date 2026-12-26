class_name HareBodyHold extends Node3D
## 몸이 붙잡고 오르내리는 것. 사다리와 밧줄이 같은 틀을 쓴다. 원점은 맨 아래, +Z 는 몸이 매달리는 쪽이다.
const RUNG := .30
const LINKS := 26
var rope := false
var length := 3.
## 꼭대기에서 넘어갈 바닥(전역 좌표). 비어 있으면 끝까지만 오른다.
var landing := Vector3.INF
## 밧줄을 쥔 자리까지의 길이. 놓으면 음수.
var gripped := -1.
var nodes := PackedVector3Array()
var past := PackedVector3Array()
var strand: MeshInstance3D

static func ladder(at: Vector3,out: Vector3,tall: float,over: Vector3) -> HareBodyHold:
	var hold := HareBodyHold.new()
	hold.length = tall
	hold.landing = over
	hold.transform = Transform3D(Basis.looking_at(-out),at)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(.34,.25,.2)
	iron.roughness = .8
	for side in [-1.,1.]:
		hold.bar(Vector3(side*.2,0,0),Vector3(side*.2,tall,0),.022,iron)
	for i in range(1,int(tall/RUNG)+1):
		hold.bar(Vector3(-.2,i*RUNG,0),Vector3(.2,i*RUNG,0),.014,iron)
	return hold

static func line(top: Vector3,out: Vector3,tall: float,over: Vector3) -> HareBodyHold:
	var hold := HareBodyHold.new()
	hold.rope = true
	hold.length = tall
	hold.landing = over
	hold.transform = Transform3D(Basis.looking_at(-out),top-Vector3.UP*tall)
	for i in range(LINKS+1):
		hold.nodes.append(top-Vector3.UP*(tall*i/LINKS))
	hold.past = hold.nodes.duplicate()
	hold.strand = MeshInstance3D.new()
	hold.strand.mesh = ImmediateMesh.new()
	hold.strand.top_level = true
	var hemp := StandardMaterial3D.new()
	hemp.albedo_color = Color(.55,.45,.3)
	hemp.roughness = 1.
	hold.strand.material_override = hemp
	hold.add_child(hold.strand)
	return hold

func _ready() -> void:
	add_to_group("body_hold")

func bar(a: Vector3,b: Vector3,r: float,paint: Material) -> void:
	var pipe := CylinderMesh.new()
	pipe.top_radius = r
	pipe.bottom_radius = r
	pipe.height = a.distance_to(b)
	pipe.radial_segments = 10
	var shown := MeshInstance3D.new()
	shown.mesh = pipe
	shown.material_override = paint
	var up := (b-a).normalized()
	var side := up.cross(Vector3.BACK).normalized()
	shown.transform = Transform3D(Basis(side,up,side.cross(up)),(a+b)*.5)
	add_child(shown)

func out() -> Vector3:
	return global_basis.z

func foot() -> Vector3:
	return global_position

func top() -> Vector3:
	return global_position+Vector3.UP*length

func at(s: float) -> Vector3:
	return global_position+Vector3.UP*s

## 밧줄은 쥔 자리까지 팽팽하고, 그 아래는 늘어져 흔들린다.
func hang(hand: Vector3,dt: float) -> void:
	if not rope:
		return
	var step := length/LINKS
	var tight := int(gripped/step) if gripped>=0. else 0
	var from := top()
	for i in range(nodes.size()):
		if i<=tight:
			var t := minf(1.,i*step/maxf(gripped,.01)) if gripped>=0. else 0.
			past[i] = nodes[i]
			nodes[i] = from.lerp(hand,t)
			continue
		var now := nodes[i]
		nodes[i] = now+(now-past[i])*.985+Vector3.DOWN*9.8*dt*dt
		past[i] = now
	for turn in range(14):
		for i in range(tight+1,nodes.size()):
			var gap := nodes[i]-nodes[i-1]
			var fix := gap*(1.-step/maxf(gap.length(),.0001))
			if i-1<=tight:
				nodes[i] -= fix
			else:
				nodes[i] -= fix*.5
				nodes[i-1] += fix*.5
	draw_rope()

func draw_rope() -> void:
	var mesh: ImmediateMesh = strand.mesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(nodes.size()-1):
		for k in range(7):
			var ring := Vector3(cos(k*TAU/6.),0,sin(k*TAU/6.))
			for end in [i,i+1]:
				mesh.surface_set_normal(ring)
				mesh.surface_add_vertex(nodes[end]+ring*.019)
	mesh.surface_end()

func _physics_process(dt: float) -> void:
	if rope and gripped<0.:
		hang(Vector3.ZERO,dt)
