extends RefCounted
## 경사면에 마름모꼴로 물린 돌을 쌓는다. 조각마다 모서리를 깎고 깊이를 달리한다.
var surface := SurfaceTool.new()
var front := Vector3.ZERO
var rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.seed = 288
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func triangle(a: Vector3,b: Vector3,c: Vector3,color: Color) -> void:
	var normal := (c-a).cross(b-a).normalized()
	if normal.is_zero_approx():
		return
	if normal.dot(front)<0.:
		normal = -normal
	surface.set_color(color)
	surface.set_normal(normal)
	for v: Vector3 in [a,b,c]:
		surface.set_uv(Vector2(v.x+v.z,v.y))
		surface.add_vertex(v)

func face(start: Vector3,end: Vector3,height: float) -> void:
	var length := start.distance_to(end)
	var axis := (end-start)/length
	var outward := axis.cross(Vector3.UP)
	front = outward
	var shape := PackedVector2Array([Vector2(0,-.42),Vector2(length,-.42),Vector2(length,height),Vector2(0,height)])
	var half := .225
	for row in range(-2,ceili(height/half)+1):
		for column in range(-1,ceili(length/(half*2.))+1):
			var center := Vector2((column*2+absi(row)%2)*half,row*half)
			var diamond := PackedVector2Array()
			for d: Vector2 in [Vector2.LEFT,Vector2.DOWN,Vector2.RIGHT,Vector2.UP]:
				diamond.append(center+d*half)
			for poly in Geometry2D.intersect_polygons(shape,diamond):
				var pivot := Vector2.ZERO
				for pt: Vector2 in poly:
					pivot += pt
				pivot /= poly.size()
				var tint := Color(rng.randf_range(.14,.87),rng.randf(),1.)
				var depth := rng.randf_range(.012,.024)
				var rim := PackedVector3Array()
				var toe := PackedVector3Array()
				for j in poly.size():
					for t: float in [.036,.22,.55,.81,.964]:
						var p: Vector2 = poly[j].lerp(poly[(j+1)%poly.size()],t)
						toe.append(start+axis*p.x+Vector3.UP*p.y-outward*.007)
						var chip := rng.randf_range(.13,.25) if rng.randf()<.12 else rng.randf_range(.027,.072)
						p = p.lerp(pivot,chip)
						rim.append(start+axis*p.x+Vector3.UP*p.y+outward*(depth+rng.randf_range(-.014,.008)))
				var crown := start+axis*pivot.x+Vector3.UP*pivot.y+outward*(depth+.009)
				var seam := Color(tint.r,tint.g,.42)
				for j in rim.size():
					triangle(crown,rim[j-1],rim[j],tint)
					triangle(rim[j-1],toe[j-1],rim[j],seam)
					triangle(toe[j-1],toe[j],rim[j],seam)

func finish(parent: Node3D,rock: Texture2D,cement: Texture2D) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ForkStone.gdshader")
	mat.set_shader_parameter("rock",rock)
	mat.set_shader_parameter("cement",cement)
	var node := MeshInstance3D.new()
	node.mesh = surface.commit()
	node.material_override = mat
	node.visibility_range_end = 34.
	parent.add_child(node)
