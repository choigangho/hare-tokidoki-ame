extends RefCounted
## 세워 둔 오토바이에 씌운 덮개. 여러 구역이 함께 쓴다.

# 오토바이 위로 늘어뜨린 회색 덮개
static func drape(parent: Node3D,place: Transform3D,tint := "9b9ea2") -> void:
	const RINGS := [[-.98,.42,.16],[-.80,.80,.26],[-.55,1.22,.34],[-.30,1.10,.34],[.10,.86,.32],[.55,.92,.32],[.80,.72,.26],[.92,.40,.16]]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 10
	for ring: Array in RINGS:
		for k in N+1:
			var t := PI*k/N
			var wave := 1.+.06*sin(k*2.4+ring[0]*7.)
			tool.set_uv(Vector2(k,ring[0]))
			tool.add_vertex(Vector3(ring[0],maxf(.10,ring[1]*pow(sin(t),.42)*wave),-cos(t)*(ring[2]+.10*(1.-sin(t)))*wave))
	for i in RINGS.size()-1:
		for k in N:
			var p := i*(N+1)+k
			for v: int in [p,p+N+1,p+1,p+1,p+N+1,p+N+2]:
				tool.add_index(v)
	tool.generate_normals()
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(tint)
	cloth.roughness = .7
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.name = "BikeCover"
	node.mesh = tool.commit()
	node.material_override = cloth
	node.transform = place
	parent.add_child(node)
