class_name HareSlab
## 옆모습을 옆으로 밀어 만든 덩어리. 좌석의 등받이와 방석처럼 네모가 아닌 것에 쓴다.

## line 은 옆모습(x 앞, y 위), half 는 폭(z)의 절반.
static func mesh(line: PackedVector2Array,half: float,mat: Material) -> ArrayMesh:
	if Geometry2D.is_polygon_clockwise(line):
		line.reverse()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in line.size():
		var a := line[i]
		var b := line[(i+1)%line.size()]
		var out := Vector2(b.y-a.y,a.x-b.x).normalized()
		tool.set_normal(Vector3(out.x,out.y,0))
		for v: Array in [[a,half],[b,-half],[b,half],[a,half],[a,-half],[b,-half]]:
			tool.add_vertex(Vector3(v[0].x,v[0].y,v[1]))
	var fill := Geometry2D.triangulate_polygon(line)
	for side: float in [1.,-1.]:
		tool.set_normal(Vector3(0,0,side))
		for i in range(0,fill.size(),3):
			var turn := (line[fill[i+1]]-line[fill[i]]).cross(line[fill[i+2]]-line[fill[i]])*side<0.
			for k: int in ([0,1,2] if turn else [0,2,1]):
				tool.add_vertex(Vector3(line[fill[i+k]].x,line[fill[i+k]].y,side*half))
	tool.set_material(mat)
	return tool.commit()
