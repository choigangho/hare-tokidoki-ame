extends RefCounted
## 옛 선로 메시의 가는 관은 구역 경계에서 삼각형별로 나뉜다.
## 경계 양쪽 자료를 다 모아 단면 중심을 잇고, 원래 굵기는 그림자에도 쓴다.
var samples := {}
var centers := PackedVector3Array()
var counts := PackedInt32Array()
var links := {}
var surface := SurfaceTool.new()
var vertex_count := 0
var shadow := HareStructure.new()

func _init() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func ring(p: Vector3) -> int:
	if samples.has(p):
		return samples[p]
	# 기존 선의 가장 굵은 지름은 28 mm, 가장 짧은 토막은 93 mm다.
	for i in centers.size():
		if p.distance_squared_to(centers[i])<.034*.034:
			counts[i] += 1
			centers[i] += (p-centers[i])/counts[i]
			samples[p] = i
			return i
	samples[p] = centers.size()
	centers.append(p)
	counts.append(1)
	return centers.size()-1

func collect(data: Array) -> void:
	var pts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	for i in range(0,indices.size(),3):
		var a := pts[indices[i]]
		var b := pts[indices[i+1]]
		var c := pts[indices[i+2]]
		var u := ring(a)
		var v := ring(b)
		var w := ring(c)
		if u==v:
			if v==w:
				continue
			v = w
		var edge := Vector2i(mini(u,v),maxi(u,v))
		var chord := sqrt(minf(a.distance_squared_to(b),minf(b.distance_squared_to(c),c.distance_squared_to(a))))
		# 철길의 수직 연결선만 사각 단면, 나머지는 오각 단면이다.
		links[edge] = chord/sin(PI/(4. if chord<.005 else 5.))

# 이어진 전선 한 줄의 양 끝을 찾아, 마디마다 그 사이 직선에서 얼마나 처졌는지 잰다. 바람에 흔들리는 폭이 된다.
func hangs(neighbors: Dictionary) -> PackedFloat32Array:
	var deep := PackedFloat32Array()
	deep.resize(centers.size())
	for start: int in neighbors:
		for first: int in neighbors[start]:
			if onward(start,first,neighbors)>=0:
				continue
			# first 는 끝이다. 거기서 start 쪽으로 다른 끝까지 걸어간다.
			var chain := [first,start]
			while chain.size()<200:
				var next := onward(chain[-2],chain[-1],neighbors)
				if next<0:
					break
				chain.append(next)
			var a := centers[chain[0]]
			var b := centers[chain[-1]]
			var flat := Vector2(b.x-a.x,b.z-a.z)
			if flat.length()<3.:
				continue
			for i: int in chain:
				var t := clampf(Vector2(centers[i].x-a.x,centers[i].z-a.z).dot(flat)/flat.length_squared(),0.,1.)
				deep[i] = maxf(deep[i],lerpf(a.y,b.y,t)-centers[i].y)
	return deep

# from 에서 at 으로 온 줄이 곧게 이어지는 다음 마디. 없으면 -1
func onward(from: int,at: int,neighbors: Dictionary) -> int:
	var way := centers[from].direction_to(centers[at])
	for other: int in neighbors[at]:
		if other!=from and centers[at].direction_to(centers[other]).dot(way)>.82:
			return other
	return -1

func original() -> void:
	var neighbors := {}
	for key: Vector2i in links:
		for i: int in [key.x,key.y]:
			if not neighbors.has(i):
				neighbors[i] = []
			neighbors[i].append(key.x+key.y-i)
	var deep := hangs(neighbors)
	for key: Vector2i in links:
		var a := centers[key.x]
		var b := centers[key.y]
		var axis := a.direction_to(b)
		segment(a,b,links[key],tangent(axis,key.x,neighbors),tangent(axis,key.y,neighbors),Vector2(deep[key.x],deep[key.y]))

func tangent(axis: Vector3,index: int,neighbors: Dictionary) -> Vector3:
	var result := Vector3.ZERO
	for other: int in neighbors[index]:
		var d := centers[index].direction_to(centers[other])
		var dot := d.dot(axis)
		if absf(dot)>.82:
			result += d*signf(dot)
	return result.normalized()

func segment(a: Vector3,b: Vector3,width: float,start:=Vector3.ZERO,end:=Vector3.ZERO,hang:=Vector2.ZERO) -> void:
	var axis := a.direction_to(b)
	var steps := maxi(1,ceili(a.distance_to(b)/1.6))
	for i in steps+1:
		var along := axis
		if i==0 and start!=Vector3.ZERO:
			along = start
		elif i==steps and end!=Vector3.ZERO:
			along = end
		var at := a.lerp(b,float(i)/steps)
		for side: float in [-1.,1.]:
			surface.set_normal(along)
			surface.set_uv(Vector2(side,width))
			surface.set_uv2(Vector2(lerpf(hang.x,hang.y,float(i)/steps),0.))
			surface.add_vertex(at)
		if i>0:
			var j := vertex_count-2
			for idx: int in [j,j+1,j+2,j+2,j+1,j+3]:
				surface.add_index(idx)
		vertex_count += 2
	# 수직 연결선은 시선 방향과 위쪽 축이 겹치지 않게 기준축을 바꾼다.
	var up := Vector3.RIGHT if absf(axis.y)>.999 else Vector3.UP
	shadow.piece((a+b)*.5,Vector3(width,width,a.distance_to(b)+.006),"383b3b",Basis.looking_at(axis,up))

func finish(parent: Node3D) -> void:
	if vertex_count==0:
		shadow.free()
		return
	var lines := MeshInstance3D.new()
	lines.mesh = surface.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Cable.gdshader")
	lines.material_override = mat
	lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lines.extra_cull_margin = .65
	lines.name = "RailWires"
	lines.set_meta("original_spans",links.size())
	parent.add_child(lines)
	shadow.finish_parts()
	for node: GeometryInstance3D in shadow.get_children():
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	parent.add_child(shadow)
