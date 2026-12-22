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

# 이웃 돌도 같은 격자 꼭짓점을 써서 비뚤어진 줄눈이 벌어지지 않게 한다.
func joint(key: Vector2i) -> Vector2:
	var x := float(key.x)
	var y := float(key.y)
	return Vector2(.238*x+.041*sin(3.73*x+2.11*y)+.028*cos(1.21*y),
			.231*y+.037*cos(1.78*x-3.97*y)+.019*sin(x*.84))

func face(start: Vector3,end: Vector3,height: float) -> void:
	var length := start.distance_to(end)
	var axis := (end-start)/length
	var outward := axis.cross(Vector3.UP)
	front = outward
	var shape := PackedVector2Array([Vector2(0,-.42),Vector2(length,-.42),Vector2(length,height),Vector2(0,height)])
	var half := .23
	for row in range(-2,ceili(height/half)+1):
		for column in range(-1,ceili(length/(half*2.))+1):
			var center := Vector2i(column*2+absi(row)%2,row)
			var diamond := PackedVector2Array()
			for d: Vector2i in [Vector2i.LEFT,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP]:
				diamond.append(joint(center+d))
			for poly in Geometry2D.intersect_polygons(shape,diamond):
				var pivot := Vector2.ZERO
				for pt: Vector2 in poly:
					pivot += pt
				pivot /= poly.size()
				var tint := Color(rng.randf_range(.14,.87),rng.randf(),1.)
				var depth := rng.randf_range(.009,.022)
				var rim := PackedVector3Array()
				var toe := PackedVector3Array()
				for j in poly.size():
					for t: float in [0.,.18,.37,.5,.63,.82]:
						var p: Vector2 = poly[j].lerp(poly[(j+1)%poly.size()],t)
						# 마주 보는 두 변은 같은 위치에서 같은 양만큼 굴곡진다.
						if p.x>.012 and p.x<length-.012 and p.y<height-.012 and p.y>-.408:
							p += Vector2(sin(41.*p.y+23.*p.x),cos(51.*p.x-12.*p.y))*.008
						toe.append(start+axis*p.x+Vector3.UP*p.y-outward*.001)
						var chip := rng.randf_range(.12,.22) if rng.randf()<.14 else rng.randf_range(.027,.095)
						p = p.lerp(pivot,chip)
						rim.append(start+axis*p.x+Vector3.UP*p.y+outward*(depth+rng.randf_range(-.006,.006)))
				var crown := start+axis*pivot.x+Vector3.UP*pivot.y+outward*(depth+.009)
				var seam := Color(tint.r,tint.g,.52)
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
