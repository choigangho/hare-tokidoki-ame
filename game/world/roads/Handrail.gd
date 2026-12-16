extends RefCounted
## 계단 손잡이. 한 굽이의 앞뒤 토막은 같은 단면을 공유하며 양 끝에만 뚜껑을 붙인다.
var surface := SurfaceTool.new()
var profile := PackedVector2Array()
var rise: float
var spans := 0

func _init(h: float,w: float,d: float,bevel: float) -> void:
	rise = h
	var x := w*.5
	var y := d*.5
	if bevel>0.:
		profile = PackedVector2Array([Vector2(-x+bevel,y),Vector2(x-bevel,y),
			Vector2(x,y-bevel),Vector2(x,-y+bevel),Vector2(x-bevel,-y),
			Vector2(-x+bevel,-y),Vector2(-x,-y+bevel),Vector2(-x,y-bevel)])
	else:
		profile = PackedVector2Array([Vector2(-x,y),Vector2(x,y),Vector2(x,-y),Vector2(-x,-y)])
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)

func section(path: PackedVector3Array,i: int) -> PackedVector3Array:
	var p := path[i]
	var incoming := path[maxi(i-1,0)].direction_to(p)
	var outgoing := p.direction_to(path[mini(i+1,path.size()-1)])
	var tangent := (incoming+outgoing).normalized()
	var side := Vector3.UP.cross(tangent).normalized()
	var top := tangent.cross(side)
	# 안쪽에서 단면이 좁아지지 않도록 굽어지는 방향만 늘린다.
	var turn := outgoing-incoming
	var stretch := 0.
	if i>0 and i<path.size()-1:
		stretch = 1./maxf(.55,tangent.dot(incoming))-1.
		turn = turn.normalized()
	var ring := PackedVector3Array()
	for uv in profile:
		var offset := side*uv.x+top*uv.y
		ring.append(p+Vector3.UP*rise+offset+turn*(stretch*offset.dot(turn)))
	return ring

func cap(ring: PackedVector3Array) -> void:
	for j in range(1,ring.size()-1):
		surface.add_vertex(ring[0])
		surface.add_vertex(ring[j])
		surface.add_vertex(ring[j+1])

func run(path: PackedVector3Array) -> void:
	if path.size()<2:
		return
	var prev := section(path,0)
	var start := prev.duplicate()
	start.reverse()
	cap(start)
	for i in range(1,path.size()):
		var ring := section(path,i)
		for j in ring.size():
			var k := (j+1)%ring.size()
			for pt: Vector3 in [prev[j],prev[k],ring[k],prev[j],ring[k],ring[j]]:
				surface.add_vertex(pt)
		prev = ring
		spans += 1
	cap(prev)

func finish(parent: Node3D,material: Material) -> void:
	if not spans:
		return
	surface.generate_normals()
	surface.index()
	var node := MeshInstance3D.new()
	node.mesh = surface.commit()
	node.material_override = material
	parent.add_child(node)
	surface = null
