extends "res://world/buildings/RooftopHome.gd"
## 학교 뒤 고개 아래 B2073. 문턱 높이를 기준으로 타일 그림은 낮은 길 눈높이에 맞춘다.
func build(boards: Texture2D) -> void:
	timber = boards
	var along := Vector3(-12.79,0,2.96).normalized()
	transform = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),Vector3(250.92,34.19,-259.86))
	piece(Vector3(2,-.25,.14),Vector3(1.14,.54,.37),"89867c")
	hood(1.75,2.32,2.15,.68)
	piece(Vector3(1.88,2.135,.08),Vector3(.39,.096,.18),FRAME)
	piece(Vector3(1.88,2.075,.09),Vector3(.345,.042,.135),"fff1cd")
	piece(Vector3(2.56,1.26,.033),Vector3(.086,.148,.074),FRAME)
	piece(Vector3(2.56,1.235,.073),Vector3(.041,.032,.012),"fff1cd")

	var panel := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(3.15,.99)
	var glaze := ShaderMaterial.new()
	glaze.shader = preload("res://shaders/ChannelTiles.gdshader")
	quad.material = glaze
	panel.mesh = quad
	panel.position = Vector3(9.25,.56,.057)
	add_child(panel)
	piece(Vector3(9.25,.56,.02),Vector3(3.21,1.05,.07),FRAME)
	finish_parts()
