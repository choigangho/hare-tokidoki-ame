class_name HarePeek extends Node3D
## 유리문 너머로 들여다보기만 하는 가게 안. tools/rooms 로 만든 모형을 벽 뒤에 두고 문으로 보이는 만큼만 그린다.
const SHADER := preload("res://shaders/ShopPeek.gdshader")
# 재질 이름: [무늬, 윤기]. 적지 않은 것은 윤기 없는 칠
const LOOKS := {
	wood=[1,.5],tile=[2,1.],tilew=[3,1.],pic=[4,0.],tube0=[5,0.],lantern=[6,0.],
	gloss=[0,.8],steel=[0,2.2],iron=[0,1.],vinyl=[0,.8],drink=[0,.6],food=[0,.5],
}

static func picture(file: String,mips := false) -> ImageTexture:
	return ImageTexture.create_from_image(HareRoom.load_picture(file,mips))

## 문의 왼쪽 아래가 원점이고 +z 가 길 쪽이다. size 는 유리문의 폭과 높이, lamps 는 천장 등 [x, 높이, z, 길이의 절반].
func build(key: String,size: Vector2,lamps: PackedVector4Array) -> bool:
	var base := HareRoom.FOLDER+key
	var state := GLTFState.new()
	if GLTFDocument.new().append_from_file(ProjectSettings.globalize_path(base+".glb"),state)!=OK:
		push_error("[peek] 모형 읽기 실패 "+key)
		return false
	var facts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(base+".json"))
	var shared := {art=picture(base+"_art.jpg",true),grain=picture(HareRoom.GRAIN,true),
			map_day=picture(base+"_day.png"),map_tube=picture(base+"_tube.png"),
			range=Vector3(facts.range[0],facts.range[1],facts.range[2]),door=Vector3(size.x,size.y,.03),tubes=lamps}
	for source: GLTFMesh in state.get_meshes():
		var node := MeshInstance3D.new()
		node.mesh = source.mesh.get_mesh()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# 집 벽에 가려진 자리에 있으므로 가림 셈에서 뺀다.
		node.ignore_occlusion_culling = true
		for i in node.mesh.get_surface_count():
			var look: Array = LOOKS.get(node.mesh.surface_get_material(i).resource_name,[0,0.])
			var mat := ShaderMaterial.new()
			mat.shader = SHADER
			mat.set_shader_parameter("kind",look[0])
			mat.set_shader_parameter("gloss",look[1])
			for item: String in shared:
				mat.set_shader_parameter(item,shared[item])
			node.mesh.surface_set_material(i,mat)
		add_child(node)
	return true
