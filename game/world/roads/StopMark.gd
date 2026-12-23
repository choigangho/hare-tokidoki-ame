extends "res://world/buildings/Shop.gd"
## 지선에서 큰길을 바라볼 때 +Z는 차가 오는 방향, 왼쪽 차로는 -X.
const RED := "c6352c"
const WHITE := "f5f2de"
const BACK := "828b89"
const STEEL := "717a78"

# 자리와 글꼴만 잡는다. 표지는 구역 파일이 따로 세우고 노면 글자만 그릴 때 쓴다.
func stand(at: Vector3,axis: Vector3) -> void:
	position = at
	basis = Basis(Vector3.UP.cross(axis),Vector3.UP,axis)
	var font_path := ProjectSettings.globalize_path("res://assets/fonts/PretendardJP-Medium.otf").simplify_path()
	if typeface.load_dynamic_font(font_path)!=OK:
		load_type()

func build(at: Vector3,axis: Vector3) -> void:
	stand(at,axis)
	var pipe := CylinderMesh.new()
	pipe.height = 2.71
	pipe.top_radius = .036
	pipe.bottom_radius = .036
	pipe.radial_segments = 12
	pipe.rings = 1
	pipe.material = part_material("cdcec4")
	var post := MeshInstance3D.new()
	post.position.y = 1.29
	post.mesh = pipe
	add_child(post)
	piece(Vector3(0,.025,0),Vector3(.165,.08,.165),"88847a")
	# 중앙에서 모서리로 향하는 두 변을 조금씩 잘라 모서리를 둥글게 한다.
	var rim := PackedVector2Array()
	var corners := [Vector2(-.45,.26),Vector2(0,-.52),Vector2(.45,.26)]
	for i in range(3):
		var p: Vector2 = corners[i]
		var a := p.lerp(corners[(i+2)%3],.075)
		var b := p.lerp(corners[(i+1)%3],.075)
		for j in range(6):
			var f := j*.2
			rim.append(a.lerp(p,f).lerp(p.lerp(b,f),f))
	var plate := CSGPolygon3D.new()
	plate.polygon = rim
	plate.depth = .024
	plate.position = Vector3(0,2.44,.104)
	plate.material = part_material(BACK)
	add_child(plate)
	for i in range(2):
		var face := MeshInstance3D.new()
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_normal(Vector3.BACK)
		for j in range(rim.size()):
			surface.add_vertex(Vector3.ZERO)
			for k: int in [j,(j+1)%rim.size()]:
				var point := rim[k]*(.982 if i==0 else .89)
				surface.add_vertex(Vector3(point.x,point.y,0))
		face.mesh = surface.commit()
		var mat := part_material(WHITE if i==0 else RED) as StandardMaterial3D
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		face.material_override = mat
		face.position = Vector3(0,2.44,.106+i*.003)
		add_child(face)
	for h: float in [2.34,2.59]:
		piece(Vector3(0,h,.063),Vector3(.078,.051,.084),STEEL)
		piece(Vector3(0,h,.033),Vector3(.1,.057,.116),BACK)
		piece(Vector3(0,h,.063),Vector3(.18 if h<2.5 else .48,.047,.026),"a6aaa2")
	letter("止まれ",Vector3(0,2.53,.114),.148,WHITE)
	letter("STOP",Vector3(0,2.396,.114),.086,WHITE)
	finish_parts()

func paint_glyph(glyph: String,center: Vector3,paint: Material,ground: Callable) -> void:
	# 글꼴의 실제 외곽선을 길게 늘여 놓고 각 꼭짓점을 경사진 차도에 투영한다.
	var text := TextMesh.new()
	text.font = typeface
	text.font_size = 160
	text.pixel_size = .00625
	text.depth = 0
	text.text = glyph
	var data := text.surface_get_arrays(0)
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var bounds := text.get_aabb()
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	for i in range(vertices.size()):
		var offset := vertices[i]-bounds.get_center()
		var p := center+global_basis.x*(offset.x/bounds.size.x*1.04)-global_basis.z*(offset.y/bounds.size.y*1.77)
		p.y = ground.call(Vector2(p.x,p.z))+.018
		vertices[i] = to_local(p)
		normals[i] = Vector3.UP
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	var letters := ArrayMesh.new()
	letters.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var mark := MeshInstance3D.new()
	mark.mesh = letters
	mark.material_override = paint
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mark)
