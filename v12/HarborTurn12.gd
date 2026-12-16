extends RefCounted
## LN011 아랫길에서 목조집 바깥까지. 단 끝의 두 점에서 난간과 보행면도 얻는다.
const CENTER := Vector2(68.4,-88.39)
const RADIUS := 2.08
const HALF := .723
const START := 33.702
const RISE := .178
const STRAIGHT := 10
const TURN := 6
var road_material: Material
var paving := SurfaceTool.new()
var wall := SurfaceTool.new()
var bounds: Array[Rect2] = []
var triangles: Array[PackedVector3Array] = []

static func section(i: int,offset: float) -> Vector2:
	var angle := maxf(0.,i-STRAIGHT)*PI*.5/TURN
	return CENTER+Vector2(mini(0,i-STRAIGHT)*.289,0)+Vector2(sin(angle),cos(angle))*(RADIUS+offset)

static func point(p: Vector2,h: float) -> Vector3:
	return Vector3(p.x,h,p.y)

func floor_at(at: Vector2,ground: float) -> float:
	for i in bounds.size():
		if not bounds[i].has_point(at):
			continue
		var tri := triangles[i]
		var v := Geometry3D.get_triangle_barycentric_coords(Vector3(at.x,0,at.y),tri[0],tri[1],tri[2])
		if v.x>=-.0001 and v.y>=-.0001 and v.z>=-.0001:
			return tri[3].dot(v)
	return ground

func face(tool: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,walk := false) -> void:
	var normal := (c-a).cross(b-a).normalized()
	for p: Vector3 in [a,b,c]:
		if tool==paving:
			tool.set_color(Color("b4aba0").srgb_to_linear())
			tool.set_uv(Vector2(maxf(0.,a.y-p.y),-256.))
		tool.set_normal(normal)
		tool.add_vertex(p)
	if walk:
		var box := Rect2(Vector2(a.x,a.z),Vector2.ZERO)
		bounds.append(box.expand(Vector2(b.x,b.z)).expand(Vector2(c.x,c.z)).grow(.001))
		triangles.append(PackedVector3Array([Vector3(a.x,0,a.z),Vector3(b.x,0,b.z),
			Vector3(c.x,0,c.z),Vector3(a.y,b.y,c.y)]))

func tile(a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	face(paving,a,b,c,true)
	face(paving,a,c,d,true)
	var edge := [a,b,c,d,a]
	for i in 4:
		var p: Vector3 = edge[i]
		var q: Vector3 = edge[i+1]
		var r := p-Vector3.UP*.208
		var s := q-Vector3.UP*.208
		face(paving,p,r,s)
		face(paving,p,s,q)
		if i%2==0:
			face(wall,r,r-Vector3.UP*1.8,s)
			face(wall,s,r-Vector3.UP*1.8,s-Vector3.UP*1.8)

func build(hill: Node3D) -> void:
	paving.begin(Mesh.PRIMITIVE_TRIANGLES)
	wall.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inner := []
	var outer := []
	for i in range(STRAIGHT+TURN+1):
		var a := section(i,-HALF)
		var b := section(i,HALF)
		var h := START+RISE*mini(i+1,STRAIGHT+TURN)
		for sign_side: float in [-1.,1.]:
			var p := section(i,sign_side*(HALF-.065))
			var run := inner if sign_side<0 else outer
			# 아랫길에서 올라오는 보행 폭을 첫 단 옆까지 비운다.
			if i>0 or sign_side<0:
				run.append([p.x,-p.y,h])
		if i==STRAIGHT+TURN:
			break
		var c := section(i+1,-HALF)
		var d := section(i+1,HALF)
		tile(point(a,h),point(c,h),point(d,h),point(b,h))
		var across := a.direction_to(b)
		var advance := Vector2(across.y,-across.x)
		hill.span(point(a+across*.15+advance*.063,h-.009),point(b-across*.15+advance*.063,h-.009),.106,.029,"nosing")
	# 위의 좁은 골목은 집터 바깥을 따라 작은 참으로 돌아 들어간다.
	var rows := [
		Vector4(70.48,88.39,36.55,.723),Vector4(70.48,89.46,36.55,.723),
		Vector4(70.61,90.38,36.55,.7),Vector4(70.77,91.28,36.55,.68),
		Vector4(70.89,92.38,36.55,.68),Vector4(70.89,93.47,36.55,.68),
		Vector4(70.86,94.57,36.55,.68),Vector4(70.77,95.62,36.566,.68),
		Vector4(70.58,96.51,36.596,.685),Vector4(70.25,97.32,36.632,.694),
		Vector4(69.75,97.97,36.664,.694),Vector4(69.23,98.49,36.68,.694)]
	var prev_left := Vector3.ZERO
	var prev_right := Vector3.ZERO
	for i in rows.size():
		var row: Vector4 = rows[i]
		var prev: Vector4 = rows[maxi(0,i-1)]
		var next: Vector4 = rows[mini(rows.size()-1,i+1)]
		var side := Vector2(next.y-prev.y,next.x-prev.x).normalized()
		var center := Vector2(row.x,-row.y)
		var left := point(center-side*row.w,row.z)
		var right := point(center+side*row.w,row.z)
		if i==rows.size()-1:
			left = Vector3(68.75,36.704,-98.83)
			right = Vector3(69.596,36.704,-98.83)
		if i>0:
			tile(prev_left,left,right,prev_right)
			var joint := left.direction_to(right)
			hill.span(left+joint*.048,right-joint*.048,.012,.004,"615953")
		if i>0 and i<=8:
			inner.append([left.x+.067,-left.z,row.z])
		if i>0 and i<=2:
			outer.append([right.x-.067,-right.z,row.z])
		prev_left = left
		prev_right = right
	var mid_left := Vector3(68.69,36.832,-99.43)
	var mid_right := Vector3(69.596,36.853,-99.43)
	tile(prev_left,mid_left,mid_right,prev_right)
	tile(mid_left,Vector3(68.69,36.907,-100.04),Vector3(69.596,36.92,-100.04),mid_right)
	garden(hill)
	hill.fence(inner)
	hill.fence(outer)
	for tool: SurfaceTool in [paving,wall]:
		tool.index()
		var node := MeshInstance3D.new()
		node.mesh = tool.commit()
		node.material_override = road_material if tool==paving else hill.part_material("ridge_stone")
		hill.add_child(node)

func garden(hill: Node3D) -> void:
	var edge := PackedVector3Array([Vector3(71.27,36.5,-90.28),Vector3(71.67,36.5,-92.36),
		Vector3(71.69,36.47,-94.4),Vector3(71.4,36.46,-96.65),Vector3(70.78,36.49,-97.96)])
	for i in range(edge.size()-1,0,-1):
		edge.insert(i,edge[i-1].lerp(edge[i],.5))
	var area := Rect2(Vector2(edge[0].x,edge[0].z),Vector2.ZERO)
	for i in edge.size():
		var a := edge[i]
		area = area.expand(Vector2(a.x,a.z))
		hill.piece(a+Vector3.UP*.31,Vector3(.084,.86,.084),"58483c")
		if i==0:
			continue
		var b := edge[i-1]
		hill.span(a,b,.144,.32,"ridge_stone")
		for y: float in [.26,.61]:
			hill.span(a+Vector3.UP*y,b+Vector3.UP*y,.055,.066,"695649")
		var n := ceili(a.distance_to(b)/.155)
		var out := (a-b).normalized().cross(Vector3.UP)
		for j in n:
			var p := a.lerp(b,(j+.5)/n)-out*.045
			hill.piece(p+Vector3.UP*.45,Vector3(.03,.51,.103),"796557" if j%4 else "715c4c",Basis.looking_at(a-b))
	hill.rails.append(edge)
	hill.limits.append(area.grow(.35))
	hill.tile_beds.append_array([["kaki",68.21,35.63,-92.,.67,1.71],
		["shrub",68.96,35.77,-90.86,.52,.4],["shrub",68.24,35.62,-92.83,.43,2.6],
		["sedge",68.9,35.94,-92.3,.83,1.3],["sedge",69.32,36.09,-93.2,.78,1.9],
		["shrub",72.23,36.32,-94.9,.58,1.6],["shrub",72.18,36.31,-95.7,.42,2.6]])
