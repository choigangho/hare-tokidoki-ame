extends RefCounted
## 첫 건널목의 실제 침목 윗면에서 자갈 그림자와 녹물 자국을 읽는다.
const START := Vector2(148,34)
const EXTENT := Vector2i(60,42)
const SCALE := 24
const KINDS := ["F_ballast~v","H_rail","X_conc_pole~v","X_paint~v","W_kiso~v","X_steel~v","F_line_white~v","R_asphalt_patch~v","F_kerb~v"]
var field := Image.create(EXTENT.x*SCALE,EXTENT.y*SCALE,false,Image.FORMAT_RG8)
var ties := {}
var materials := {}

func apply(node: MeshInstance3D) -> void:
	var mesh := node.mesh as ArrayMesh
	for i in mesh.get_surface_count():
		var key := mesh.surface_get_material(i).resource_name
		var kind := KINDS.find(key)
		if kind<0:
			continue
		if kind==2:
			sample_ties(mesh.surface_get_arrays(i))
		if not materials.has(kind):
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://shaders/RailFinish.gdshader")
			mat.set_shader_parameter("kind",kind)
			materials[kind] = mat
		node.set_surface_override_material(i,materials[kind])

func sample_ties(arrays: Array) -> void:
	var pts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in range(0,indices.size(),3):
		if normals[indices[i]].y<.99:
			continue
		# 2 m 침목의 모서리를 깎고 남은 윗면은 1.97 × .17 m. 대각선 중점은 두 삼각형이 같다.
		for j in 3:
			var a := pts[indices[i+j]]
			var b := pts[indices[i+(j+1)%3]]
			if absf(a.distance_squared_to(b)-3.9098)>.002:
				continue
			var c := pts[indices[i+(j+2)%3]]
			var axis := a-c if a.distance_squared_to(c)>b.distance_squared_to(c) else b-c
			if absf(axis.length()-1.97)>.001:
				continue
			var center := Vector2(a.x+b.x,-a.z-b.z)*.5
			var key := Vector2i((center*100.).round())
			if not ties.has(key):
				ties[key] = true
				stamp(center,Vector2(axis.x,-axis.z).normalized())
			break

func stamp(center: Vector2,across: Vector2) -> void:
	var origin := (center-START)*SCALE-Vector2(.5,.5)
	var along := across.orthogonal()
	var bounds := across.abs()*1.2+along.abs()*.34
	var lo := Vector2i((origin-bounds*SCALE).floor()).max(Vector2i.ZERO)
	var hi := Vector2i((origin+bounds*SCALE).ceil()).min(field.get_size())
	for y in range(lo.y,hi.y):
		for x in range(lo.x,hi.x):
			var delta := (Vector2(x,y)-origin)/SCALE
			var d := absf(delta.dot(across))
			var s := absf(delta.dot(along))
			var edge := maxf(s-.087,d-1.)
			var shade := 1.-smoothstep(-.022,.107,edge)
			var oxide := (1.-smoothstep(.021,.24,absf(d-.5335)))*(1.-smoothstep(.22,.34,s))
			if shade+oxide>.001:
				var old := field.get_pixel(x,y)
				field.set_pixel(x,y,Color(maxf(old.r,shade),maxf(old.g,oxide),0.))

func finish(stones: Texture2D,cement: Texture2D,asphalt: Texture2D) -> void:
	field.generate_mipmaps()
	var stains := ImageTexture.create_from_image(field)
	for mat: ShaderMaterial in materials.values():
		mat.set_shader_parameter("stains",stains)
		mat.set_shader_parameter("bounds",Vector4(START.x,START.y,EXTENT.x,EXTENT.y))
		mat.set_shader_parameter("stones",stones)
		mat.set_shader_parameter("cement",cement)
		if mat.get_shader_parameter("kind")==7:
			mat.set_shader_parameter("repair",asphalt if asphalt else cement)
